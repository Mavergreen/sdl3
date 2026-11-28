#!/bin/sh
# platform: host-agnostic -- validates the built SDL3 and sdl2-compat Mach-Os with clang22's llvm tools
set -eu
PREFIX=${1:?usage: gate.sh PREFIX}
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
DYLIB="$PREFIX/lib/libSDL3.0.dylib"
[ -f "$DYLIB" ] || { echo "gate: no $DYLIB" >&2; exit 1; }
CLANG22="$(sh "$ROOT/build/fetch-clang22.sh")"
export OTOOL="$CLANG22/bin/llvm-otool" NM="$CLANG22/bin/llvm-nm"
export LIPO="$CLANG22/bin/llvm-lipo" STRINGS="$CLANG22/bin/llvm-strings"
MAVERICKS_DEVIATIONS_ROOT="$ROOT" sh "$SHIPYARD/assert_binary_compatible.sh" "$DYLIB" >&2
[ "$($OTOOL -D "$DYLIB" | tail -1)" = "$SDL3_INSTALL_NAME" ] || {
  echo "gate: dylib ID is not $SDL3_INSTALL_NAME" >&2; exit 1; }
BAD="$($OTOOL -L "$DYLIB" | tail -n +2 | awk '{print $1}' | grep -v -E "^($SDL3_INSTALL_NAME|/usr/lib/|/System/Library/Frameworks/)" || true)"
[ -z "$BAD" ] || { printf 'gate: non-system dependencies:\n%s\n' "$BAD" >&2; exit 1; }
S2="$PREFIX/lib/libSDL2-2.0.0.dylib"
[ -f "$S2" ] || { echo "gate: no $S2" >&2; exit 1; }
MAVERICKS_DEVIATIONS_ROOT="$ROOT" sh "$SHIPYARD/assert_binary_compatible.sh" "$S2" >&2
[ "$($OTOOL -D "$S2" | tail -1)" = "$SDL2_INSTALL_NAME" ] || {
  echo "gate: sdl2-compat ID is not $SDL2_INSTALL_NAME" >&2; exit 1; }
BAD="$($OTOOL -L "$S2" | tail -n +2 | awk '{print $1}' | grep -v -E "^($SDL2_INSTALL_NAME|/usr/lib/|/System/Library/Frameworks/)" || true)"
[ -z "$BAD" ] || { printf 'gate: sdl2-compat non-system dependencies:\n%s\n' "$BAD" >&2; exit 1; }
for d in "$DYLIB" "$S2"; do
  EXP="$($NM -gU "$d" | awk '{print $NF}' | grep -v -e '^_SDL_' -e '^_JNI_OnLoad$' || true)"
  [ -z "$EXP" ] || { printf 'gate: %s exports more than SDL_ symbols:\n%s\n' "$d" "$EXP" | head -5 >&2; exit 1; }
done
echo "gate: SDL3 and sdl2-compat dylib shape clean" >&2
