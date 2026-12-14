#!/bin/sh
# platform: host-agnostic -- reads a string from the built Mach-O with clang22's llvm-strings
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
PREFIX="${1:-$(sdl_build_root)/out}"
SDL2="$PREFIX/lib/libSDL2-2.0.0.dylib"
a_file_exists "the sdl2-compat dylib exists" "$SDL2"
CLANG22="$(sh "$ROOT/build/fetch-clang22.sh")"
EPOCH="$(sh "$SHIPYARD/source-date-epoch.sh")"
utc() { LC_ALL=C date -u -r "$EPOCH" "$1" 2>/dev/null || LC_ALL=C date -u -d "@$EPOCH" "$1"; }
a_eq "built on $(utc '+%b %e %Y at %H:%M:%S')," \
  "$("$CLANG22/bin/llvm-strings" "$SDL2" | sed -n 's/^\(built on .*,\) *$/\1/p')" \
  "sdl2-compat stamps the source date, not the build time, so two builds are byte-identical"
a_done
