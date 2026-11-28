#!/bin/sh
# platform: macOS-only -- launches the installed SDL3 updater in check-only mode
set -eu
APP="${1:-/Library/Application Support/Mavergreen/sdl3-updater.app}"
exe="$APP/Contents/MacOS/sdl3-updater"
[ -x "$exe" ] || { echo "FAIL: no updater at $exe"; exit 1; }
t="$(mktemp -d "${TMPDIR:-/tmp}/sdl3-launch-updater.XXXXXX")"; trap 'rm -rf "$t"' EXIT INT TERM
"$exe" --background > "$t/log" 2>&1 &
pid=$!
waited=0
while kill -0 "$pid" 2>/dev/null; do
  if [ "$waited" -ge 180 ]; then
    kill "$pid" 2>/dev/null || :
    cat "$t/log"; echo "FAIL: updater still running after ${waited}s"; exit 1
  fi
  sleep 1; waited=$((waited + 1))
done
rc=0; wait "$pid" || rc=$?
cat "$t/log"
[ "$rc" -eq 0 ] || { echo "FAIL: updater exited $rc"; exit 1; }
grep -q 'start: mode=background' "$t/log" || { echo "FAIL: updater did not run its own code"; exit 1; }
grep -q -E 'silent probe|auto-check disabled' "$t/log" || { echo "FAIL: updater did not reach its check"; exit 1; }
echo "PASS: updater launched check-only and exited 0 after ${waited}s"
