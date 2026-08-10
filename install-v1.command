#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SOURCE_APP="$ROOT/dist/Keep Awake.app"
DEST_DIR="/Applications"
DEST_APP="$DEST_DIR/Keep Awake.app"
LEGACY_LAUNCH_AGENT="$HOME/Library/LaunchAgents/local.keepawake.menu.plist"
LEGACY_APP="$HOME/Applications/Keep Awake.app"

stop_running_app() {
  local app_path="$1"
  local app_pids
  app_pids=$(/usr/bin/pgrep -f "$app_path/Contents/MacOS/KeepAwake" 2>/dev/null || true)
  if [[ -n "$app_pids" ]]; then
    /bin/kill $app_pids
  fi
}

if [[ ! -d "$SOURCE_APP" ]]; then
  "$ROOT/build-v1.command" --no-open
fi

mkdir -p "$DEST_DIR"
/bin/launchctl bootout "gui/$UID/local.keepawake.menu" 2>/dev/null || true
rm -f "$LEGACY_LAUNCH_AGENT"
stop_running_app "$DEST_APP"
if [[ "$LEGACY_APP" != "$DEST_APP" && -d "$LEGACY_APP" ]]; then
  stop_running_app "$LEGACY_APP"
  rm -rf "$LEGACY_APP"
fi
rm -rf "$DEST_APP"
cp -R "$SOURCE_APP" "$DEST_APP"

print "Installed: $DEST_APP"
print "Opening the installed application..."
/usr/bin/open "$DEST_APP"
