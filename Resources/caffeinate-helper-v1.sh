#!/bin/zsh
set -eu

usage() {
  print -u2 "usage: caffeinate-helper-v1.sh <parent-pid> [positive-seconds]"
  exit 64
}

[[ $# -eq 1 || $# -eq 2 ]] || usage

case "$1" in
  ''|*[!0-9]*) usage ;;
esac
PARENT_PID="$1"
[[ "$PARENT_PID" -gt 0 ]] || usage

if [[ $# -eq 2 ]]; then
  case "$2" in
    ''|*[!0-9]*) usage ;;
  esac
  DURATION_SECONDS="$2"
  [[ "$DURATION_SECONDS" -gt 0 ]] || usage
fi

if [[ -n "${DURATION_SECONDS:-}" ]]; then
  /usr/bin/caffeinate -i -d -t "$DURATION_SECONDS" &
else
  /usr/bin/caffeinate -i -d &
fi
CAFFEINATE_PID=$!

cleanup() {
  trap - EXIT HUP INT TERM
  if /bin/kill -0 "$CAFFEINATE_PID" 2>/dev/null; then
    /bin/kill "$CAFFEINATE_PID" 2>/dev/null || true
  fi
  wait "$CAFFEINATE_PID" 2>/dev/null || true
}
trap cleanup EXIT HUP INT TERM

while /bin/kill -0 "$CAFFEINATE_PID" 2>/dev/null; do
  if ! /bin/kill -0 "$PARENT_PID" 2>/dev/null; then
    exit 0
  fi
  /bin/sleep 1
done

wait "$CAFFEINATE_PID" 2>/dev/null || true
trap - EXIT
