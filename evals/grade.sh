#!/usr/bin/env bash
# Blind pairwise grading: for each (case, agent, repeat) the judge sees the rubric and two answers
# labelled A/B in random order (skill vs baseline), scores each 0-10 and picks a winner.
#
# Usage: bash evals/grade.sh <results-dir> [--judge-model <id>] [--only-errors]
#   --only-errors  keep existing scores and re-grade only pairs that are missing or failed to parse
# Judge = Claude Code headless with no tools. Use a strong model and, ideally, a different
# vendor/model than the one being evaluated to reduce self-preference bias.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$HERE/lib/tools.mjs"
DIR="${1:?results dir}"; shift || true
JUDGE_MODEL=""; ONLY_ERRORS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --judge-model) JUDGE_MODEL="$2"; shift 2 ;;
    --only-errors) ONLY_ERRORS=1; shift ;;
    *) echo "unknown arg $1"; exit 1 ;;
  esac
done

SCORES="$DIR/scores.jsonl"
if [ "$ONLY_ERRORS" = 1 ] && [ -f "$SCORES" ]; then
  # drop failed lines, keep good ones
  node -e 'const f=process.argv[1];const L=require("fs").readFileSync(f,"utf8").split(/\r?\n/).filter(Boolean).filter(l=>{try{const s=JSON.parse(l);return Number.isFinite(s.skill_score)&&Number.isFinite(s.baseline_score)}catch{return false}});require("fs").writeFileSync(f,L.join("\n")+(L.length?"\n":""))' "$SCORES"
else
  : > "$SCORES"
fi
already() { grep -q "\"case\":\"$1\",\"agent\":\"$2\",\"rep\":$3," "$SCORES" 2>/dev/null; }
JUDGE_WS="$(mktemp -d 2>/dev/null || mktemp -d -t judge)"

for cdir in "$DIR"/[0-9][0-9]-*/; do
  cid="$(basename "$cdir")"
  rubric="$HERE/cases/$cid/rubric.md"; prompt="$HERE/cases/$cid/prompt.txt"
  [ -f "$rubric" ] || continue
  control=false; [ -f "$HERE/cases/$cid/control" ] && control=true
  for adir in "$cdir"*/; do
    agent="$(basename "$adir")"
    for sk in "$adir"skill-*/; do
      rep="${sk%/}"; rep="${rep##*-}"
      bl="$adir/baseline-$rep"
      [ -f "$sk/answer.md" ] && [ -f "$bl/answer.md" ] || continue
      if [ "$ONLY_ERRORS" = 1 ] && already "$cid" "$agent" "$rep"; then continue; fi
      if [ $((RANDOM % 2)) -eq 0 ]; then A="$sk/answer.md"; B="$bl/answer.md"; amap=skill
      else A="$bl/answer.md"; B="$sk/answer.md"; amap=baseline; fi
      jp="$JUDGE_WS/prompt.txt"
      {
        echo "Bạn là giám khảo kỹ thuật (Unity mobile ads). Chấm 2 câu trả lời cho cùng một yêu cầu theo rubric."
        echo "Chấm độc lập từng câu theo đúng thang điểm rubric (0-10, áp dụng cả điểm trừ red flag, sàn 0)."
        echo "Chỉ tính điều câu trả lời thực sự nói đúng; nói mơ hồ thì không cho điểm. Thông tin sai/bịa phải trừ."
        echo "Độ dài không phải là ưu điểm. Không suy đoán câu nào dùng công cụ gì."
        echo; echo "=== YÊU CẦU CỦA NGƯỜI DÙNG ==="; cat "$prompt"
        echo; echo "=== RUBRIC ==="; cat "$rubric"
        echo; echo "=== CÂU TRẢ LỜI A ==="; cat "$A"
        echo; echo "=== CÂU TRẢ LỜI B ==="; cat "$B"
        echo; echo 'Trả về DUY NHẤT một khối: <json>{"A":{"score":<số>,"hit":["..."],"miss":["..."],"red_flags":["..."]},"B":{...},"winner":"A"|"B"|"tie","reason":"<1-2 câu>"}</json>'
      } > "$jp"
      out="$sk/../judge-$rep.txt"
      ( cd "$JUDGE_WS" && claude -p --output-format text \
          --disallowedTools "Bash,Read,Edit,Write,Grep,Glob,WebFetch,WebSearch,Skill" \
          ${JUDGE_MODEL:+--model "$JUDGE_MODEL"} ) < "$jp" > "$out" 2>/dev/null   # prompt via stdin: answers can exceed the Windows command-line limit
      j="$(node "$TOOLS" parse-judge "$out")"
      node -e '
        const j=JSON.parse(process.argv[1]); const amap=process.argv[2];
        const sA=j.A?.score, sB=j.B?.score;
        const skill = amap==="skill" ? sA : sB, base = amap==="skill" ? sB : sA;
        let w = j.winner==="tie" ? "tie" : ((j.winner==="A") === (amap==="skill") ? "skill" : "baseline");
        if (j.error) w = "error";
        console.log(JSON.stringify({case:process.argv[3],agent:process.argv[4],rep:+process.argv[5],control:process.argv[6]==="true",
          skill_score:skill,baseline_score:base,winner:w,a_is:amap,reason:j.reason||j.error||""}));
      ' "$j" "$amap" "$cid" "$agent" "$rep" "$control" >> "$SCORES"
      echo "graded $cid $agent #$rep -> $(tail -1 "$SCORES")"
    done
  done
done

node "$TOOLS" summarize "$DIR"
