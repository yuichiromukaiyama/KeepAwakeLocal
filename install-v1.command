#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SOURCE_APP="$ROOT/dist/Keep Awake.app"
DEST_DIR="$HOME/Applications"
DEST_APP="$DEST_DIR/Keep Awake.app"

if [[ ! -d "$SOURCE_APP" ]]; then
  "$ROOT/build-v1.command" --no-open
fi

mkdir -p "$DEST_DIR"
rm -rf "$DEST_APP"
cp -R "$SOURCE_APP" "$DEST_APP"

print "Installed: $DEST_APP"
/usr/bin/open "$DEST_APP"
