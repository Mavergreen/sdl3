#!/bin/sh
# platform: macOS-only -- reads Mach-O load commands produced for Mavericks
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
PREFIX="${1:-$(sdl_build_root)/out}"
DYLIB="$PREFIX/lib/libSDL3.0.dylib"
a_file_exists "the SDL3 dylib exists" "$DYLIB"
CLANG22="$(sh "$ROOT/build/fetch-clang22.sh")"
OTOOL="$CLANG22/bin/llvm-otool"
LIPO="$CLANG22/bin/llvm-lipo"
a_eq x86_64 "$($LIPO -archs "$DYLIB" | xargs)" "the dylib is x86_64 only"
LOADS="$($OTOOL -l "$DYLIB")"
a_contains "$LOADS" "LC_VERSION_MIN_MACOSX" "the dylib uses the legacy minimum-version command"
a_contains "$LOADS" "version 10.9" "the dylib minimum OS is 10.9"
a_contains "$LOADS" "sdk 10.9" "the dylib SDK is 10.9"
a_eq 0 "$(printf '%s\n' "$LOADS" | grep -c LC_BUILD_VERSION || true)" "the dylib has no modern build-version command"
a_eq "$SDL3_INSTALL_NAME" "$($OTOOL -D "$DYLIB" | tail -1)" "the dylib ID is the product path"
BAD="$($OTOOL -L "$DYLIB" | tail -n +2 | awk '{print $1}' | grep -v -E "^($SDL3_INSTALL_NAME|/usr/lib/|/System/Library/Frameworks/)" || true)"
a_eq "" "$BAD" "the dylib depends only on Mavericks system libraries"
a_done
