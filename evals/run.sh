#!/usr/bin/env bash
# A/B eval: run every case WITH and WITHOUT the unity-ads skill on Claude Code and/or Codex.
#
# Usage:
#   bash evals/run.sh [--agents claude,codex] [--cases 01,04] [--repeat 3] [--modes skill,baseline]
#                     [--claude-model <id>] [--codex-model <id>] [--out evals/results/<name>]
#
# Each run gets a fresh copy of the case fixture in a temp workspace (a git repo, so edits are detected).
# Skill mode installs the skill project-level (.claude/skills + .agents/skills) in that workspace only.
# Baseline mode has no skill anywhere. The script refuses to run if the skill is installed user-level,
# because then the baseline would also see it.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
SKILL_SRC="$ROOT/unity-ads"
TOOLS="$HERE/lib/tools.mjs"
VENDOR="$HERE/.vendor/Advertising"

AGENTS="claude,codex"; CASES=""; REPEAT=1; MODES="skill,baseline"
CLAUDE_MODEL=""; CODEX_MODEL=""; OUT=""; DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --agents) AGENTS="$2"; shift 2 ;;
    --cases) CASES="$2"; shift 2 ;;
    --repeat) REPEAT="$2"; shift 2 ;;
    --modes) MODES="$2"; shift 2 ;;
    --claude-model) CLAUDE_MODEL="$2"; shift 2 ;;
    --codex-model) CODEX_MODEL="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    *) echo "unknown arg $1"; exit 1 ;;
  esac
done
OUT="${OUT:-$HERE/results/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$OUT"

# ---- preflight -------------------------------------------------------------
for d in "$HOME/.claude/skills/unity-ads" "${CODEX_HOME:-$HOME/.codex}/skills/unity-ads" "$HOME/.agents/skills/unity-ads"; do
  if [ -e "$d" ]; then
    echo "ABORT: skill is installed user-level at $d - baseline runs would see it."
    echo "Temporarily move it away (e.g. mv \"$d\" \"$d.off\") and re-run."
    exit 1
  fi
done
if [ ! -d "$VENDOR" ] || [ ! -d "$HERE/.vendor/Tracking" ]; then
  echo "Fetching VirtueSky Advertising module (needed by some fixtures)..."
  mkdir -p "$HERE/.vendor" && tmp="$HERE/.vendor/sunflower_2"
  rm -rf "$tmp"
  git clone -q --depth 1 --filter=blob:none --sparse https://github.com/VirtueSky/sunflower_2.git "$tmp" &&
    git -C "$tmp" sparse-checkout set Module/Advertising Module/Tracking &&
    rm -rf "$VENDOR" "$HERE/.vendor/Tracking" && cp -R "$tmp/Module/Advertising" "$VENDOR" && cp -R "$tmp/Module/Tracking" "$HERE/.vendor/Tracking" && rm -rf "$tmp" || { echo "Failed to fetch module"; exit 1; }
fi
command -v node >/dev/null || { echo "node is required"; exit 1; }
case ",$AGENTS," in *,claude,*) command -v claude >/dev/null || { echo "claude CLI not found"; exit 1; } ;; esac
case ",$AGENTS," in *,codex,*)  command -v codex  >/dev/null || { echo "codex CLI not found"; exit 1; } ;; esac

WORK_ROOT="$(mktemp -d 2>/dev/null || mktemp -d -t unityads-eval)"
echo "Workspaces: $WORK_ROOT"
echo "Results   : $OUT"
{
  echo "date: $(date '+%Y-%m-%dT%H:%M:%S%z')"; echo "agents: $AGENTS"; echo "modes: $MODES"; echo "repeat: $REPEAT"
  echo "claude: $(claude --version 2>/dev/null) model=${CLAUDE_MODEL:-default}"
  echo "codex: $(codex --version 2>/dev/null) model=${CODEX_MODEL:-default}"
  echo "skill sha: $(cd "$ROOT" && (git rev-parse --short HEAD 2>/dev/null || find unity-ads -type f -exec cat {} + | cksum | cut -d' ' -f1))"
} > "$OUT/run-info.txt"

prepare_ws() { # case_dir mode ws
  local cdir="$1" mode="$2" ws="$3"
  rm -rf "$ws"; mkdir -p "$ws"
  cp -R "$cdir/fixture/." "$ws/"
  if [ -f "$cdir/needs_module" ]; then mkdir -p "$ws/Assets/Sunflower"; cp -R "$VENDOR" "$ws/Assets/Sunflower/Advertising"; cp -R "$HERE/.vendor/Tracking" "$ws/Assets/Sunflower/Tracking"; fi
  if [ "$mode" = "skill" ]; then
    mkdir -p "$ws/.claude/skills" "$ws/.agents/skills"
    cp -R "$SKILL_SRC" "$ws/.claude/skills/unity-ads"
    cp -R "$SKILL_SRC" "$ws/.agents/skills/unity-ads"
  fi
  ( cd "$ws" && git init -q && git config core.autocrlf false && git add -A && git -c user.email=eval@local -c user.name=eval commit -qm fixture )
}

record_changes() { # ws meta.json
  local n; n=$(git -C "$1" status --porcelain | grep -vE '^\?\? \.(claude|codex|agents)/' | wc -l | tr -d ' ')
  git -C "$1" status --porcelain > "$(dirname "$2")/changes.txt"
  node -e 'const f=process.argv[1];const m=JSON.parse(require("fs").readFileSync(f));m.modified_files=+process.argv[2];require("fs").writeFileSync(f,JSON.stringify(m,null,2))' "$2" "$n"
}

run_claude() { # ws prompt outdir
  local ws="$1" prompt="$2" od="$3" start end
  start=$(date +%s)
  ( cd "$ws" && claude -p "$prompt" \
      --output-format stream-json --verbose \
      --permission-mode acceptEdits \
      --allowedTools "Read,Grep,Glob,Bash,WebFetch,WebSearch,Skill" \
      ${CLAUDE_MODEL:+--model "$CLAUDE_MODEL"} ) < /dev/null > "$od/raw.jsonl" 2> "$od/stderr.txt"
  end=$(date +%s)
  node "$TOOLS" extract-claude "$od/raw.jsonl" "$od/answer.md" "$od/meta.json"
  node -e 'const f=process.argv[1];const m=JSON.parse(require("fs").readFileSync(f));m.wall_s=+process.argv[2];require("fs").writeFileSync(f,JSON.stringify(m,null,2))' "$od/meta.json" "$((end-start))"
}

run_codex() { # ws prompt outdir
  local ws="$1" prompt="$2" od="$3" start end
  start=$(date +%s)
  codex exec --skip-git-repo-check -C "$ws" -s workspace-write \
      -c sandbox_workspace_write.network_access=true \
      ${CODEX_MODEL:+-m "$CODEX_MODEL"} \
      --json -o "$od/answer.md" "$prompt" > "$od/raw.jsonl" 2> "$od/stderr.txt" < /dev/null
  end=$(date +%s)
  node "$TOOLS" extract-codex "$od/raw.jsonl" "$od/answer.md" "$od/meta.json"
  node -e 'const f=process.argv[1];const m=JSON.parse(require("fs").readFileSync(f));m.wall_s=+process.argv[2];m.duration_ms=m.wall_s*1000;require("fs").writeFileSync(f,JSON.stringify(m,null,2))' "$od/meta.json" "$((end-start))"
}

total=0
for cdir in "$HERE"/cases/*/; do
  cid="$(basename "$cdir")"
  if [ -n "$CASES" ]; then case ",$CASES," in *",${cid:0:2},"*) ;; *) continue ;; esac; fi
  prompt="$(cat "$cdir/prompt.txt")"
  for agent in ${AGENTS//,/ }; do
    for rep in $(seq 1 "$REPEAT"); do
      for mode in ${MODES//,/ }; do
        od="$OUT/$cid/$agent/$mode-$rep"; mkdir -p "$od"
        ws="$WORK_ROOT/$cid-$agent-$mode-$rep"
        echo "[$(date +%H:%M:%S)] $cid  $agent  $mode  #$rep"
        prepare_ws "$cdir" "$mode" "$ws"
        if [ "$DRY" = 1 ]; then echo "   dry-run: $ws"; continue; fi
        "run_$agent" "$ws" "$prompt" "$od"
        record_changes "$ws" "$od/meta.json"
        total=$((total+1))
      done
    done
  done
done

echo "Done: $total runs. Next: bash evals/grade.sh \"$OUT\""
echo "(Workspaces kept for inspection at $WORK_ROOT)"
