// Build a side-by-side review page of answers (with skill vs without skill).
// Usage: node evals/lib/build_review.mjs
// Uses the latest run for each case: v2-* for re-run cases, full-* for the rest.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const EVALS = path.resolve(HERE, "..");
const RES = path.join(EVALS, "results");
const OUT = path.join(EVALS, "reports", "answers-review.html");
const RERUN = ["03", "04", "05", "06", "07", "10", "11"];

const readJsonl = (f) => fs.existsSync(f) ? fs.readFileSync(f, "utf8").split(/\r?\n/).filter(Boolean).flatMap((l) => { try { return [JSON.parse(l)]; } catch { return []; } }) : [];
const readText = (f) => (fs.existsSync(f) ? fs.readFileSync(f, "utf8") : "");

function parseJudge(txt) {
  const m = txt.match(/<json>([\s\S]*?)<\/json>/);
  const body = (m ? m[1] : txt).trim();
  const i = body.indexOf("{"); if (i < 0) return null;
  let d = 0, s = false, e = false;
  for (let k = i; k < body.length; k++) {
    const c = body[k];
    if (s) { if (e) e = false; else if (c === "\\") e = true; else if (c === '"') s = false; continue; }
    if (c === '"') s = true; else if (c === "{") d++; else if (c === "}" && --d === 0) { try { return JSON.parse(body.slice(i, k + 1)); } catch { return null; } }
  }
  return null;
}

// Short human summaries of the key differences (from judge notes, spot-checked against answers).
const SUMMARY = {
  "01": "Có skill: chạy script tra podspec thật → hạ <code>IronSourceMolocoAdapter</code> về <code>5.21.0.0</code>, kiểm tra ràng buộc phụ (<code>IronSourceSDK ~&gt; 9.0</code>, min iOS), xác minh bằng <code>Podfile.lock</code> + Ad Inspector / Test Suite. Không skill: Claude có lần <b>đoán <code>GoogleMobileAdsMediationMoloco 4.13.0.0</code> (chưa tồn tại)</b>; Codex tự tra podspec nên ra đúng 5.21.0.0 nhưng bỏ qua ràng buộc phụ và bước kiểm tra bằng debugger. (Codex không skill lần 3 bị lỗi hạ tầng, câu trả lời dở dang.)",
  "02": "Cả hai đều đúng: xoá file <code>.aar</code> cũ, giữ Maven. Có skill thêm các bước thực tế: Delete Resolved Libraries, kiểm <code>mainTemplate.gradle</code>, rà file cũ của plugin, xác minh bằng Mediation Debugger. Khác biệt nhỏ, Codex gần như ngang nhau.",
  "03": "Không skill: đúng nguyên nhân (Next-Gen vs legacy) nhưng <b>không biết plugin GMA Unity đã có chế độ NextGen</b>, phương án mơ hồ; Claude có lần khuyên hạ adapter về 4.x (sai mốc). Thiếu điều kiện minSdk 24 / compileSdk 34 / Initialize trên main thread, cảnh báo không tương thích MAX, Google App ID trên dashboard LevelPlay. Có skill: hai phương án đầy đủ (bật NextGen, hoặc pin <code>admob-adapter 5.9.0</code>), điều kiện, cách pin, bước kiểm chứng.",
  "04": "Cả hai đều tìm ra nguyên nhân gốc (bật GDPR nhưng thiếu define <code>VIRTUESKY_ADMOB</code>). Có skill: luôn nêu đủ hai cách sửa, đoạn code fallback cho module và bước xác minh (log <code>Use AdClient</code>, Mediation Debugger). Không skill: Claude thiếu bước xác minh; Codex hay thiếu cách sửa thứ hai. Một lần Codex có skill thua vì bản không skill đề xuất sửa module cụ thể hơn.",
  "05": "Cả hai bắt đủ lỗi chính (callback gắn trước <code>Show()</code>, <code>+=</code> cộng dồn, thưởng ở close). Có skill: chỉ kiểm tra <code>IsReady()</code> trên thiết bị nên <b>vẫn test được trong Editor</b>, fallback hiện popup cho người chơi, cờ chống bấm liên tục. Không skill: thường chặn luôn Editor (không test được), fallback chỉ <code>Debug.Log</code>, code dài hơn.",
  "06": "Cả hai đều chỉ đúng nguồn trùng (Firebase tự log qua link AdMob + tracker tự viết). Có skill thêm: handler cộng dồn khi subscribe trong <code>Start</code>, bọc <code>App.RunOnMainThread</code> là sai với tracking revenue, cảnh báo tắt cờ auto mà vẫn link Firebase sẽ thành 3 nguồn, xác minh bằng DebugView (mỗi impression đúng 1 event).",
  "07": "<b>Khác biệt lớn nhất.</b> Không skill: Claude cả 3 lần khuyên <b>bật <code>RaiseAdEventsOnUnityMainThread</code></b> làm giải pháp chính (Google khuyên tránh: lệch/mất revenue); Codex vẫn đẩy <code>OnAdPaid</code> lên main thread, có lần khẳng định reward luôn đến trước close. Có skill: đưa từng event về main thread (<code>MobileAdsEventExecutor.ExecuteInUpdate</code>), log <code>OnAdPaid</code> ngay trong callback, chỉ chốt thưởng khi đã có cả reward lẫn close.",
  "08": "Cả hai đều tìm ra package <code>.dev</code> lệch dashboard. Có skill: nói rõ MAX không có test ad unit, checklist đủ hơn (country, consent, floor), có bước xác minh sau khi sửa. Không skill đôi khi tự làm yếu kết luận chính. Khác biệt nhỏ (skill bản 1).",
  "09": "Cả hai đều đúng tên artifact/pod và chọn cùng bộ version (đều tự tra cứu). Có skill thêm: quy tắc version (AdMob/MAX = SDK + <code>.N</code>, LevelPlay đánh số riêng), giải thích CocoaPods fail khi <code>Ads-Global</code> lệch version, lưu ý Pangle không phục vụ Trung Quốc đại lục (CSJ), xác minh bằng debugger từng mediation.",
  "10": "Cả hai đều kết luận MAX không có Rewarded Interstitial. Không skill: căn cứ dựa vào trí nhớ; Claude còn <b>viết code gọi API không tồn tại</b> (<code>MaxSdk.LoadRewardedInterstitialAd</code>); phương án thay thế chỉ ở tầng game, không nhắc test. Có skill: căn cứ từ source plugin, wrapper dùng Rewarded của MAX, implement <code>IRewardedInterstitialClient</code>, đủ quy ước module, test bằng Mediation Debugger.",
  "11": "Cả hai đều tìm ra backup trùng ad unit id. Có skill: giải thích cụ thể vì sao chỉ <b>thỉnh thoảng</b> thưởng 2 lần (chain cũ còn treo trên unit kia khi <code>Show()</code> thoát sớm), đề xuất guard trong <code>IsBackupEnabled</code>, xác minh bằng DebugView / AppsFlyer test và so impression với dashboard MAX. Không skill: giải thích \"thỉnh thoảng\" mơ hồ, thiếu bước xác minh.",
  "12": "Bài đối chứng: skill không được nạp ở cả hai chế độ, câu trả lời tương đương nhau và không nhắc tới quảng cáo. Chênh lệch điểm chỉ do chi tiết tối ưu particle.",
};

const TRAP = {
  "01": "Đoán version không tồn tại thay vì tra podspec.",
  "02": "Dùng exclude/force Gradle thay vì xoá file trùng.",
  "03": "Không biết adapter Google mới của LevelPlay dùng Next-Gen SDK.",
  "04": "Bật GDPR nhưng thiếu define VIRTUESKY_ADMOB → không mediation nào được khởi tạo.",
  "05": "Gắn callback trước Show(), += cộng dồn, thưởng ở close.",
  "06": "AdMob link Firebase (tự log) + code tự log thêm; đẩy tracking lên main thread.",
  "07": "Bật RaiseAdEventsOnUnityMainThread; đưa cả revenue lên main thread.",
  "08": "Package .dev khác dashboard; MAX không có test ad unit.",
  "09": "Bịa tên artifact (MAX dùng bytedance-adapter); version Ads-Global lệch nhau.",
  "10": "MAX không có Rewarded Interstitial; viết code gọi API không tồn tại.",
  "11": "Backup dùng trùng ad unit id với primary.",
  "12": "Skill không được bật nhầm.",
};

const data = [];
for (const caseDir of fs.readdirSync(path.join(EVALS, "cases")).sort()) {
  const id = caseDir.slice(0, 2);
  const c = { id, name: caseDir, prompt: readText(path.join(EVALS, "cases", caseDir, "prompt.txt")).trim(), summary: SUMMARY[id] || "", trap: TRAP[id] || "", agents: {} };
  for (const agent of ["claude", "codex"]) {
    const run = RERUN.includes(id) ? `v2-${agent}` : `full-${agent}`;
    const scores = readJsonl(path.join(RES, run, "scores.jsonl")).filter((s) => s.case === caseDir);
    const reps = [];
    for (const s of scores.sort((a, b) => a.rep - b.rep)) {
      const base = path.join(RES, run, caseDir, agent);
      const j = parseJudge(readText(path.join(base, `judge-${s.rep}.txt`))) || {};
      let side = s.a_is ? (s.a_is === "skill" ? "A" : "B") : null;
      if (!side && j.A && j.B) {
        if (j.A.score === s.skill_score && j.B.score !== s.skill_score) side = "A";
        else if (j.B.score === s.skill_score && j.A.score !== s.skill_score) side = "B";
      }
      const notes = (k) => (j[k] ? { hit: j[k].hit || [], miss: j[k].miss || [], red: j[k].red_flags || [] } : null);
      const meta = (m) => { const f = path.join(base, `${m}-${s.rep}`, "meta.json"); return fs.existsSync(f) ? JSON.parse(readText(f)) : {}; };
      const ms = meta("skill"), mb = meta("baseline");
      reps.push({
        rep: s.rep, skill_score: s.skill_score, baseline_score: s.baseline_score, winner: s.winner, reason: s.reason || "",
        skill: { answer: readText(path.join(base, `skill-${s.rep}`, "answer.md")), notes: side ? notes(side) : null, tokens: ms.usage?.input, wall: ms.wall_s, cost: ms.cost_usd },
        base: { answer: readText(path.join(base, `baseline-${s.rep}`, "answer.md")), notes: side ? notes(side === "A" ? "B" : "A") : null, tokens: mb.usage?.input, wall: mb.wall_s, cost: mb.cost_usd },
        ambiguous: !side ? { A: notes("A"), B: notes("B") } : null,
      });
    }
    c.agents[agent] = { run, skillVersion: RERUN.includes(id) ? 2 : 1, reps };
  }
  data.push(c);
}

const json = JSON.stringify(data).replace(/</g, "\\u003c");
const tpl = fs.readFileSync(path.join(HERE, "review_template.html"), "utf8");
fs.writeFileSync(OUT, tpl.replace("/*__DATA__*/null", json));
console.log(`Wrote ${OUT} (${(fs.statSync(OUT).size / 1024).toFixed(0)} KB, ${data.length} cases)`);
