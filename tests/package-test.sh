#!/bin/sh
# platform: macOS-only -- expands the package and checks its exact SDL3 product payload
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
PREFIX="${2:-$(sdl_build_root)/out}"
if [ $# -ge 1 ]; then PKG=$1; else
  set -- "$ROOT"/dist/sdl3-*.pkg
  [ "$#" -eq 1 ] && [ -f "$1" ] || _a_fail "dist must contain exactly one sdl3 package"
  PKG=$1
fi
a_file_exists "the package exists" "$PKG"
t_tmp T
SD="$(sh "$SHIPYARD/fetch_stevedore.sh")"
"$SD" expand "$PKG" "$T/x" >/dev/null
C="$(grep -l 'identifier="dev.mavergreen.sdl3"' "$T"/x/*/PackageInfo | sed 1q)"
[ -n "$C" ] || _a_fail "the archive carries the SDL3 component"
C="$(dirname "$C")"
mkdir "$T/root"
gzip -dc < "$C/Payload" > "$T/payload.cpio"
(cd "$T/root" && cpio -id --quiet < "$T/payload.cpio") || exit 1
P="$T/root/usr/local/mavergreen/sdl3"
a_file_exists "the dylib is packaged" "$P/lib/libSDL3.0.dylib"
cmp "$P/lib/libSDL3.0.dylib" "$PREFIX/lib/libSDL3.0.dylib" || _a_fail "the packaged dylib differs from the tested dylib"
a_file_exists "public headers are packaged" "$P/include/SDL3/SDL.h"
a_file_exists "CMake metadata is packaged" "$P/lib/cmake/SDL3/SDL3Config.cmake"
a_file_exists "pkg-config metadata is packaged" "$P/lib/pkgconfig/sdl3.pc"
a_file_exists "SDL's license is packaged" "$P/share/doc/sdl3/LICENSE.txt"
a_file_exists "the product manifest is packaged" "$P/mavergreen.plist"
a_eq 0 "$(find "$P" -name '*.a' | grep -c . || true)" "no static library is packaged"
a_file_exists "the updater is packaged" "$T/root/Library/Application Support/Mavergreen/sdl3-updater.app/Contents/MacOS/sdl3-updater"
a_file_exists "the update-check LaunchAgent is packaged" "$T/root/Library/LaunchAgents/dev.mavergreen.sdl3-updatecheck.plist"
a_done
