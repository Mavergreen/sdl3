#!/bin/sh
# platform: macOS-only -- compiles and runs the shipped SDL3 APIs against WindowServer and CoreAudio
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
PREFIX="${1:-$(sdl_build_root)/out}"
CLANG22="$(sh "$ROOT/build/fetch-clang22.sh")"
SDK="$(sh "$SHIPYARD/fetch_sdk.sh")"
SC="$(command -v shipyard-cmake || echo /usr/local/mavergreen/bin/shipyard-cmake)"
BUILD="$(sdl_build_root)/smoke"
rm -rf "$BUILD"
"$SC" -S "$HERE/smoke" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=10.9 -DCMAKE_OSX_SYSROOT="$SDK" \
  -DCMAKE_C_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_C_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_FLAGS=--no-default-config \
  -DCMAKE_EXE_LINKER_FLAGS="--ld-path=$CLANG22/bin/ld64.lld" \
  -DSDL3_DIR="$PREFIX/lib/cmake/SDL3" >/dev/null
"$SC" --build "$BUILD" >/dev/null
OUT="$(DYLD_LIBRARY_PATH="$PREFIX/lib" "$BUILD/sdl3-mavericks-smoke")"
case "$OUT" in
  "PASS video=cocoa audio=coreaudio renderer=opengl OpenGL=3.2 tray=yes dialog=yes camera=coremedia audio_devices="*" joysticks="*" cameras="*" capture="*) ;;
  *) _a_fail "the on-target smoke output is not the expected PASS line: $OUT" ;;
esac
a_eq 1 "$(printf '%s\n' "$OUT" | grep -c '^PASS ')" "the smoke emits one PASS line"
a_eq 0 "$("$CLANG22/bin/llvm-otool" -l "$BUILD/sdl3-mavericks-smoke" | grep -c LC_RPATH || true)" \
  "a program built with SDL3's CMake package has no rpath"
"$CLANG22/bin/clang" --no-default-config --target=x86_64-apple-macos10.9 -mmacosx-version-min=10.9 \
  -isysroot "$SDK" --ld-path="$CLANG22/bin/ld64.lld" -I "$PREFIX/include/SDL2" -D_THREAD_SAFE \
  -o "$BUILD/sdl2-mavericks-smoke" "$HERE/smoke/sdl2-smoke.c" "$PREFIX/lib/libSDL2-2.0.0.dylib"
OUT2="$(DYLD_LIBRARY_PATH="$PREFIX/lib" "$BUILD/sdl2-mavericks-smoke")"
a_eq "PASS sdl2=$(cat "$ROOT/components/sdl2-compat/version") video=cocoa audio=coreaudio" "$OUT2" \
  "SDL2 programs run through sdl2-compat on the product's SDL3"
a_done
