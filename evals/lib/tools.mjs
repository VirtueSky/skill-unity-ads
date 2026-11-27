// Helpers for the unity-ads skill eval (no dependencies, Node >= 18).
//   node tools.mjs extract-claude <raw.jsonl> <out.md> <meta.json>
//   node tools.mjs extract-codex  <raw.jsonl> <final.md> <meta.json>
//   node tools.mjs parse-judge    <judge.txt>            -> prints JSON {A:{score},B:{score},winner}
//   node tools.mjs summarize      <results-dir>          -> writes summary.md, prints it
import fs from "node:fs";
import path from "node:path";

const [, , cmd, ...args] = process.argv;

function readJsonl(file) {
  if (!fs.existsSync(file)) return [];
  return fs.readFileSync(file, "utf8").split(/\r?\n/).filter(Boolean).flatMap((l) => {
    try { return [JSON.parse(l)]; } catch { return []; }
  });
}

// Skill counts as "used" only if the agent actually loaded it (Skill tool call or reading SKILL.md),
// not merely because the skill name appears in the available-skills list.
// Only the agent's own actions count: Claude tool_use inputs, Codex command strings.
// Tool OUTPUT is ignored, so a file listing that merely shows .claude/skills/unity-ads/... is not a load.
function skillUsed(events) {
  const touches = (s) => /unity-ads/i.test(s) && /(SKILL\.md|references[\\/]|scripts[\\/]|scan_unity_ads|lookup_dep)/i.test(s);
  for (const e of events) {
    if (e.type === "assistant" && Array.isArray(e.message?.content)) {
      for (const m of e.message.content) {
        if (m.type !== "tool_use") continue;
        const inp = JSON.stringify(m.input || {});
        if (m.name === "Skill" && /unity-ads/.test(inp)) return true;
        if (touches(inp)) return true;
      }
    }
    const it = e.item;
    if (it && it.type === "command_execution" && typeof it.command === "string" && touches(it.command)) return true;
  }
  return false;
}

function sumUsage(events) {
  let input = 0, output = 0;
  const walk = (o) => {
    if (!o || typeof o !== "object") return;
    if (typeof o.input_tokens === "number" && typeof o.output_tokens === "number") {
      input += o.input_tokens + (o.cache_read_input_tokens || 0) + (o.cache_creation_input_tokens || 0);
      output += o.output_tokens;
      return;
    }
    for (const v of Object.values(o)) walk(v);
  };
  for (const e of events) if (e.type === "turn.completed" || e.type === "result") walk(e.usage ? { u: e.usage } : e);
  return { input, output };
}

function toolCalls(events) {
  let n = 0;
  for (const e of events) {
    const s = JSON.stringify(e);
    n += (s.match(/"type":"tool_use"/g) || []).length;
    if (e.type === "item.completed" && e.item && /command|tool|function/.test(e.item.type || "")) n++;
  }
  return n;
}

if (cmd === "extract-claude") {
  const [raw, out, meta] = args;
  const ev = readJsonl(raw);
  const res = ev.filter((e) => e.type === "result").pop() || {};
  fs.writeFileSync(out, (res.result || "(no result)") + "\n");
  fs.writeFileSync(meta, JSON.stringify({
    skill_used: skillUsed(ev), cost_usd: res.total_cost_usd ?? null, duration_ms: res.duration_ms ?? null,
    turns: res.num_turns ?? null, tool_calls: toolCalls(ev), usage: res.usage ? sumUsage([{ type: "result", usage: res.usage }]) : sumUsage(ev),
    is_error: !!res.is_error,
  }, null, 2));
} else if (cmd === "extract-codex") {
  const [raw, finalMd, meta] = args;
  const ev = readJsonl(raw);
  if (!fs.existsSync(finalMd) || !fs.readFileSync(finalMd, "utf8").trim()) {
    const last = ev.filter((e) => e.item && e.item.type === "agent_message").pop();
    fs.writeFileSync(finalMd, (last?.item?.text || "(no result)") + "\n");
  }
  fs.writeFileSync(meta, JSON.stringify({
    skill_used: skillUsed(ev), tool_calls: toolCalls(ev), usage: sumUsage(ev),
  }, null, 2));
} else if (cmd === "parse-judge") {
  const txt = fs.readFileSync(args[0], "utf8");
  const m = txt.match(/<json>([\s\S]*?)<\/json>/);
  const body = (m ? m[1] : txt).trim();
  // 1) strict parse; 2) first balanced {...} (judges sometimes add a stray "}" or trailing text);
  // 3) regex fallback for the fields we actually need.
  const balanced = (s) => {
    const i = s.indexOf("{"); if (i < 0) return null;
    let depth = 0, inStr = false, esc = false;
    for (let k = i; k < s.length; k++) {
      const ch = s[k];
      if (inStr) { if (esc) esc = false; else if (ch === "\\") esc = true; else if (ch === '"') inStr = false; continue; }
      if (ch === '"') inStr = true; else if (ch === "{") depth++; else if (ch === "}" && --depth === 0) return s.slice(i, k + 1);
    }
    return null;
  };
  let out = null;
  for (const cand of [body, balanced(body)]) { if (!cand) continue; try { out = JSON.parse(cand); break; } catch {} }
  if (!out) {
    const num = (side) => { const r = body.match(new RegExp(`"${side}"\\s*:\\s*\\{\\s*"score"\\s*:\\s*([0-9.]+)`)); return r ? +r[1] : undefined; };
    const w = body.match(/"winner"\s*:\s*"(A|B|tie)"/);
    const rs = body.match(/"reason"\s*:\s*"([^"]*)"/);
    if (num("A") !== undefined && num("B") !== undefined && w) out = { A: { score: num("A") }, B: { score: num("B") }, winner: w[1], reason: rs ? rs[1] : "", recovered: true };
  }
  console.log(JSON.stringify(out || { error: "unparseable", raw: txt.slice(0, 500) }));
} else if (cmd === "summarize") {
  const dir = args[0];
  const scoresFile = path.join(dir, "scores.jsonl");
  // Keep only successfully graded pairs; for a pair graded more than once keep the last line.
  const byKey = new Map();
  for (const s of readJsonl(scoresFile)) {
    if (!Number.isFinite(s.skill_score) || !Number.isFinite(s.baseline_score)) continue;
    byKey.set(`${s.case}|${s.agent}|${s.rep}`, s);
  }
  const scores = [...byKey.values()];
  const failed = readJsonl(scoresFile).filter((s) => !byKey.has(`${s.case}|${s.agent}|${s.rep}`)).length;
  const metas = [];
  for (const caseId of fs.readdirSync(dir).filter((d) => /^\d\d-/.test(d))) {
    for (const agent of fs.readdirSync(path.join(dir, caseId))) {
      for (const run of fs.readdirSync(path.join(dir, caseId, agent))) {
        const mf = path.join(dir, caseId, agent, run, "meta.json");
        if (!fs.existsSync(mf)) continue;
        const m = JSON.parse(fs.readFileSync(mf, "utf8"));
        const rf = path.join(dir, caseId, agent, run, "raw.jsonl");
        if (fs.existsSync(rf)) m.skill_used = skillUsed(readJsonl(rf)); // re-derive with the current (strict) rule
        metas.push({ caseId, agent, run, ...m });
      }
    }
  }
  const avg = (a) => (a.length ? a.reduce((x, y) => x + y, 0) / a.length : NaN);
  const fmt = (x, d = 1) => (Number.isFinite(x) ? x.toFixed(d) : "-");
  const agents = [...new Set(scores.map((s) => s.agent))];
  const cases = [...new Set(scores.map((s) => s.case))].sort();
  let md = `# Kết quả eval unity-ads skill\n\nThư mục: \`${dir}\`\n\n## Tổng quan\n\n`;
  md += "| Agent | Điểm TB có skill | Điểm TB không skill | Chênh | Pass có skill (>=8) | Pass không skill | Thắng / Hoà / Thua (skill vs baseline) |\n|---|---|---|---|---|---|---|\n";
  for (const a of agents) {
    const s = scores.filter((x) => x.agent === a && !x.control);
    const sk = s.map((x) => x.skill_score), bl = s.map((x) => x.baseline_score);
    const w = s.filter((x) => x.winner === "skill").length, t = s.filter((x) => x.winner === "tie").length, l = s.filter((x) => x.winner === "baseline").length;
    md += `| ${a} | ${fmt(avg(sk))} | ${fmt(avg(bl))} | ${fmt(avg(sk) - avg(bl))} | ${sk.filter((x) => x >= 8).length}/${sk.length} | ${bl.filter((x) => x >= 8).length}/${bl.length} | ${w} / ${t} / ${l} |\n`;
  }
  md += "\n## Điểm theo case (trung bình các lần lặp)\n\n| Case | " + agents.map((a) => `${a} skill | ${a} base`).join(" | ") + " |\n|---|" + agents.map(() => "---|---").join("|") + "|\n";
  for (const c of cases) {
    md += `| ${c} | ` + agents.map((a) => {
      const s = scores.filter((x) => x.agent === a && x.case === c);
      return `${fmt(avg(s.map((x) => x.skill_score)))} | ${fmt(avg(s.map((x) => x.baseline_score)))}`;
    }).join(" | ") + " |\n";
  }
  md += "\n## Kích hoạt skill & chi phí\n\n| Agent | Mode | Runs | Tỉ lệ skill được nạp | Tool calls TB | Tokens in TB | Tokens out TB | Thời gian TB (s) | Cost TB ($) |\n|---|---|---|---|---|---|---|---|---|\n";
  for (const a of [...new Set(metas.map((m) => m.agent))]) {
    for (const mode of ["skill", "baseline"]) {
      const ms = metas.filter((m) => m.agent === a && m.run.startsWith(mode) && !m.caseId.startsWith("12-"));
      if (!ms.length) continue;
      md += `| ${a} | ${mode} | ${ms.length} | ${ms.filter((m) => m.skill_used).length}/${ms.length} | ${fmt(avg(ms.map((m) => m.tool_calls || 0)))} | ${fmt(avg(ms.map((m) => m.usage?.input || 0)), 0)} | ${fmt(avg(ms.map((m) => m.usage?.output || 0)), 0)} | ${fmt(avg(ms.filter((m) => m.duration_ms).map((m) => m.duration_ms / 1000)))} | ${fmt(avg(ms.filter((m) => m.cost_usd != null).map((m) => m.cost_usd)), 3)} |\n`;
    }
  }
  const ctrl = metas.filter((m) => m.caseId.startsWith("12-") && m.run.startsWith("skill"));
  md += `\nControl case 12 (không liên quan quảng cáo): skill bị nạp nhầm ${ctrl.filter((m) => m.skill_used).length}/${ctrl.length} lần (mong muốn 0).\n`;
  const leak = metas.filter((m) => m.run.startsWith("baseline") && m.skill_used);
  md += `Baseline bị lộ skill (phải = 0, nếu khác 0 kết quả không hợp lệ): ${leak.length}.\n`;
  const modified = metas.filter((m) => m.modified_files > 0);
  if (modified.length) md += `\nCảnh báo: ${modified.length} run đã sửa file trong workspace dù prompt yêu cầu không sửa.\n`;
  if (failed) md += `\nCảnh báo: ${failed} cặp chưa chấm được (giám khảo trả về không đọc được) — chạy \`bash evals/grade.sh ${dir} --only-errors\`.\n`;
  fs.writeFileSync(path.join(dir, "summary.md"), md);
  console.log(md);
} else {
  console.error("unknown command"); process.exit(1);
}
