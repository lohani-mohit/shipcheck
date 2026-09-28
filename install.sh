#!/usr/bin/env sh
# shipcheck installer — copies the skill into your Claude Code skills directory.
#
#   ./install.sh            # user scope: ~/.claude/skills (available in every project)
#   ./install.sh --project  # project scope: ./.claude/skills (this repo only)
#
set -eu

SRC_DIR="$(cd "$(dirname "$0")" && pwd)/skills/shipcheck"

if [ ! -d "$SRC_DIR" ]; then
  echo "error: cannot find skill source at $SRC_DIR" >&2
  exit 1
fi

if [ "${1:-}" = "--project" ]; then
  DEST="$(pwd)/.claude/skills"
  SCOPE="project ($(pwd))"
else
  DEST="$HOME/.claude/skills"
  SCOPE="user (all projects)"
fi

mkdir -p "$DEST"
# keep your own team/repo context across reinstalls
LOCAL_CTX="$DEST/shipcheck/references/local-context.md"
TMP_CTX=""
if [ -f "$LOCAL_CTX" ]; then TMP_CTX="$(mktemp)"; cp "$LOCAL_CTX" "$TMP_CTX"; fi
rm -rf "$DEST/shipcheck"
cp -r "$SRC_DIR" "$DEST/shipcheck"
if [ -n "$TMP_CTX" ]; then mv "$TMP_CTX" "$LOCAL_CTX"; echo "   (kept your references/local-context.md)"; fi

echo "✅ Installed shipcheck — scope: $SCOPE"
echo "   → $DEST/shipcheck"
echo
echo "Restart your Claude Code session (or run /skills), then try:"
echo "   \"shipcheck this branch before I merge\""
