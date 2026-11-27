#!/usr/bin/env bash
# Smoke test for the unity-ads eval harness.
# Runs 1 case x (skill, baseline) on the chosen agents, then checks the results automatically.
#
# Usage:
#   bash evals/smoke/run_smoke.sh                     # case 01, claude + codex
#   bash evals/smoke/run_smoke.sh --agents claude     # only Claude Code
#   bash evals/smoke/run_smoke.sh --case 04           # another case
#   bash evals/smoke/run_smoke.sh --check-only        # re-check the last results without re-running
#   bash evals/smoke/run_smoke.sh --grade             # also run the blind judge on the results
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
EVALS="$(cd "$HERE/.." && pwd)"
AGENTS="claude,codex"; CASE="01"; CHECK_ONLY=0; GRADE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --agents) AGENTS="$2"; shift 2 ;;
    --case) CASE="$2"; shift 2 ;;
    --check-only) CHECK_ONLY=1; shift ;;
    --grade) GRADE=1; shift ;;
    *) echo "unknown arg $1"; exit 1 ;;
  esac
done
# One results folder per case, so smoke runs of different cases don't overwrite each other.
OUT="$HERE/results/case-$CASE"

if [ "$CHECK_ONLY" = 0 ]; then
  rm -rf "$OUT"
  bash "$EVALS/run.sh" --agents "$AGENTS" --cases "$CASE" --out "$OUT" 2>&1 | tee "$HERE/run-case-$CASE.log"
fi

# ---- automatic checks ------------------------------------------------------
pass=0; fail=0
ok()  { echo "  [PASS] $*"; pass=$((pass+1)); }
bad() { echo "  [FAIL] $*"; fail=$((fail+1)); }
json() { node -e 'const m=JSON.parse(require("fs").readFileSync(process.argv[1]));const v=process.argv[2].split(".").reduce((o,k)=>o?.[k],m);console.log(v===undefined?"":v)' "$1" "$2"; }

echo
echo "=== Smoke test checks ($OUT) ==="
cdir=$(ls -d "$OUT"/"$CASE"-*/ 2>/dev/null | head -1)
[ -z "$cdir" ] && { echo "No results found for case $CASE"; exit 1; }

for agent in ${AGENTS//,/ }; do
  echo "-- $agent"
  for mode in skill baseline; do
    d="$cdir$agent/$mode-1"
    if [ ! -f "$d/meta.json" ]; then bad "$mode: no meta.json (run crashed? see $d/stderr.txt)"; continue; fi
    used=$(json "$d/meta.json" skill_used)
    if [ "$mode" = skill ]; then
      [ "$used" = true ] && ok "skill: skill was loaded" || bad "skill: skill NOT loaded (check how $agent discovers project-level skills)"
    else
      [ "$used" = false ] && ok "baseline: skill not visible" || bad "baseline: skill leaked into baseline run"
    fi
    if [ -s "$d/answer.md" ] && ! grep -q '^(no result)' "$d/answer.md"; then
      ok "$mode: answer.md has content ($(wc -c < "$d/answer.md" | tr -d ' ') bytes)"
    else
      bad "$mode: empty answer (see $d/stderr.txt)"
    fi
    mf=$(json "$d/meta.json" modified_files)
    [ "${mf:-0}" = 0 ] && ok "$mode: no files modified" || bad "$mode: agent modified $mf file(s) despite 'do not edit' (see $d/changes.txt)"
    # Ignore noise from the user's own MCP servers failing to connect (rmcp transport), it does not affect the run.
    errs=$(grep -iE 'error|unauthor|denied|ECONNREFUSED' "$d/stderr.txt" 2>/dev/null | grep -v 'rmcp::transport' || true)
    [ -n "$errs" ] && echo "  [WARN] $mode: stderr has errors -> $(printf '%s\n' "$errs" | head -1 | cut -c1-150)"
    noise=$(grep -c 'rmcp::transport' "$d/stderr.txt" 2>/dev/null || true)
    [ "${noise:-0}" != 0 ] && echo "  [info] $mode: $noise MCP connection error(s) from your Codex MCP config (ignored)"
    echo "         tokens in/out: $(json "$d/meta.json" usage.input)/$(json "$d/meta.json" usage.output), wall: $(json "$d/meta.json" wall_s)s, tool calls: $(json "$d/meta.json" tool_calls)"
  done
done

echo
echo "Result: $pass passed, $fail failed"
if [ "$GRADE" = 1 ]; then
  echo; echo "=== Blind grading ==="
  bash "$EVALS/grade.sh" "$OUT"
fi
[ "$fail" = 0 ] && echo "Smoke test OK -> ready for: bash evals/run.sh --agents $AGENTS --repeat 3" || echo "Fix the FAIL items before the full run."
exit "$fail"
