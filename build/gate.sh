#!/bin/sh
# platform: macOS-only -- validates the built SDL3 Mach-O against the Mavericks contract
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
echo "gate: SDL3 dylib shape clean" >&2
