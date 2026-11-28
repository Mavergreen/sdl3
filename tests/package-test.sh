#!/bin/sh
# platform: host-agnostic -- reads the package and standalone archive with shipyard's pkg_read.sh and tar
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
sh "$SHIPYARD/pkg_read.sh" payload "$PKG" dev.mavergreen.sdl3 "$T/root" >/dev/null
P="$T/root/usr/local/mavergreen/sdl3"
a_file_exists "the dylib is packaged" "$P/lib/libSDL3.0.dylib"
cmp "$P/lib/libSDL3.0.dylib" "$PREFIX/lib/libSDL3.0.dylib" || _a_fail "the packaged dylib differs from the tested dylib"
a_file_exists "public headers are packaged" "$P/include/SDL3/SDL.h"
a_file_exists "CMake metadata is packaged" "$P/lib/cmake/SDL3/SDL3Config.cmake"
a_file_exists "pkg-config metadata is packaged" "$P/lib/pkgconfig/sdl3.pc"
a_file_exists "sdl2-compat is packaged" "$P/lib/libSDL2-2.0.0.dylib"
cmp "$P/lib/libSDL2-2.0.0.dylib" "$PREFIX/lib/libSDL2-2.0.0.dylib" || _a_fail "the packaged sdl2-compat differs from the tested one"
a_file_exists "SDL2 headers are packaged" "$P/include/SDL2/SDL.h"
a_file_exists "SDL2 CMake metadata is packaged" "$P/lib/cmake/SDL2/SDL2Config.cmake"
a_eq 'prefix=${pcfiledir}/../..' "$(sed -n 's/^prefix=/prefix=/p' "$P/lib/pkgconfig/sdl2-compat.pc")" "sdl2's pkg-config names no build path"
a_eq sdl2-compat.pc "$(readlink "$P/lib/pkgconfig/sdl2.pc")" "pkg-config finds sdl2 by its usual name"
[ -x "$P/bin/sdl2-config" ] || _a_fail "sdl2-config is packaged and executable"
! grep -q '^prefix=/' "$P/bin/sdl2-config" || _a_fail "sdl2-config names a fixed prefix"
a_file_exists "the sdl2-compat license is packaged" "$P/share/doc/sdl3/LICENSE-sdl2-compat.txt"
a_eq 'prefix=${pcfiledir}/../..' "$(sed -n 's/^prefix=/prefix=/p' "$P/lib/pkgconfig/sdl3.pc")" "pkg-config finds SDL3 relative to its own file, never a build path"
ARCHIVE="$(dirname "$PKG")/$(basename "$PKG" .pkg)-macos-x86_64.tar.gz"
a_file_exists "the standalone archive sits beside the package" "$ARCHIVE"
TOP="$(basename "$PKG" .pkg)"
mkdir "$T/sa"
tar -xzf "$ARCHIVE" -C "$T/sa"
cmp "$T/sa/$TOP/lib/libSDL3.0.dylib" "$P/lib/libSDL3.0.dylib" || _a_fail "the archive and the package carry different dylibs"
a_no_file "the archive carries no manifest" "$T/sa/$TOP/mavergreen.plist"
a_file_exists "SDL's license is packaged" "$P/share/doc/sdl3/LICENSE.txt"
a_file_exists "the product manifest is packaged" "$P/mavergreen.plist"
a_eq 0 "$(find "$P" -name '*.a' | grep -c . || true)" "no static library is packaged"
a_file_exists "the updater is packaged" "$T/root/Library/Application Support/Mavergreen/sdl3-updater.app/Contents/MacOS/sdl3-updater"
a_file_exists "the update-check LaunchAgent is packaged" "$T/root/Library/LaunchAgents/dev.mavergreen.sdl3-updatecheck.plist"
a_done
