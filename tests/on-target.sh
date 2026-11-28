#!/bin/sh
# platform: macOS-only -- validates and exercises an installed SDL3 package on Mavericks
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
V="${1:-}"; SMOKE="${2:-}"
[ -n "$V" ] || { echo "no VERSION given: skipping installed-package test"; exit 77; }
[ -n "$SMOKE" ] || fail "usage: on-target.sh VERSION SMOKE"
P=/usr/local/mavergreen/sdl3
[ -f "$P/mavergreen.plist" ] || fail "no SDL3 package is installed"
got="$(/usr/libexec/PlistBuddy -c 'Print :version' "$P/mavergreen.plist")"
[ "$got" = "$V" ] || fail "$P holds $got, not $V"
[ -f "$P/lib/libSDL3.0.dylib" ] || fail "installed dylib is absent"
[ -f "$P/include/SDL3/SDL.h" ] || fail "installed headers are absent"
bad="$(find "$P/include" -type f ! -perm -004)"
[ -z "$bad" ] || fail "installed headers are not world-readable: $bad"
rc=0; out="$("$SMOKE")" || rc=$?
[ "$rc" -eq 0 ] || fail "smoke exited $rc: $out"
case "$out" in
  "PASS video=cocoa audio=coreaudio renderer=opengl OpenGL=3.2 tray=yes dialog=yes camera=coremedia audio_devices="*" joysticks="*" cameras="*" capture="*) ;;
  *) fail "unexpected smoke output: $out" ;;
esac
echo "PASS: on-target ($(sw_vers -productVersion), $V)"
