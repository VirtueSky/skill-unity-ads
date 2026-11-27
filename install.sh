#!/usr/bin/env bash
# Install the unity-ads skill for Claude Code and/or Codex.
# Usage:
#   bash install.sh                      # user-level, both Claude Code and Codex
#   bash install.sh claude|codex|all     # choose target
#   bash install.sh all /path/to/unity-project   # project-level (commit it with the project)
set -euo pipefail

TARGET="${1:-all}"
PROJECT="${2:-}"
SRC="$(cd "$(dirname "$0")" && pwd)/unity-ads"
NAME="unity-ads"

[ -f "$SRC/SKILL.md" ] || { echo "SKILL.md not found in $SRC" >&2; exit 1; }

install_to() {
  local dest="$1/$NAME"
  mkdir -p "$1"
  rm -rf "$dest"
  cp -R "$SRC" "$dest"
  chmod +x "$dest/scripts/"*.sh 2>/dev/null || true
  echo "Installed -> $dest"
}

if [ -n "$PROJECT" ]; then
  CLAUDE_DIR="$PROJECT/.claude/skills"
  CODEX_DIR="$PROJECT/.agents/skills"
else
  CLAUDE_DIR="$HOME/.claude/skills"
  CODEX_DIR="${CODEX_HOME:-$HOME/.codex}/skills"
fi

case "$TARGET" in
  claude) install_to "$CLAUDE_DIR" ;;
  codex)  install_to "$CODEX_DIR" ;;
  all)    install_to "$CLAUDE_DIR"; install_to "$CODEX_DIR" ;;
  *) echo "Unknown target '$TARGET' (claude|codex|all)" >&2; exit 1 ;;
esac

echo "Restart Claude Code / Codex so the skill is picked up."
