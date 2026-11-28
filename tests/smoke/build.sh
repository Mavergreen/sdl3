#!/bin/sh
# platform: host-agnostic -- cross-compiles the on-target SDL3 smoke program, and its SDL2 sibling
#   (sdl2-mavericks-smoke, beside OUT), for x86_64 Mavericks
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
[ $# -eq 2 ] || { echo "usage: build.sh PREFIX OUT" >&2; exit 2; }
PREFIX=$1; OUT=$2
[ -f "$PREFIX/include/SDL3/SDL.h" ] || { echo "smoke build: no SDL headers at $PREFIX" >&2; exit 1; }
[ -f "$PREFIX/lib/libSDL3.0.dylib" ] || { echo "smoke build: no SDL dylib at $PREFIX" >&2; exit 1; }
CLANG22="$(sh "$ROOT/build/fetch-clang22.sh")"
SDK="$(sh "$SHIPYARD/fetch_sdk.sh")"
mkdir -p "$(dirname "$OUT")"
"$CLANG22/bin/clang" --no-default-config --target=x86_64-apple-macos10.9 -mmacosx-version-min=10.9 \
  -isysroot "$SDK" --ld-path="$CLANG22/bin/ld64.lld" -I "$PREFIX/include" \
  -o "$OUT" "$HERE/sdl3-smoke.c" "$PREFIX/lib/libSDL3.0.dylib" -lobjc
"$CLANG22/bin/clang" --no-default-config --target=x86_64-apple-macos10.9 -mmacosx-version-min=10.9 \
  -isysroot "$SDK" --ld-path="$CLANG22/bin/ld64.lld" -I "$PREFIX/include/SDL2" -D_THREAD_SAFE \
  -o "$(dirname "$OUT")/sdl2-mavericks-smoke" "$HERE/sdl2-smoke.c" "$PREFIX/lib/libSDL2-2.0.0.dylib"
