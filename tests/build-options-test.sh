#!/bin/sh
# platform: host-agnostic
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
grep -q -- '-DCMAKE_TOOLCHAIN_FILE=.*MavericksToolchain.cmake' "$ROOT/build/build.sh" \
  || _a_fail "build does not declare Darwin when cross-compiling on Linux"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
CACHE="$(sdl_build_root)/build/CMakeCache.txt"
a_file_exists "SDL was configured" "$CACHE"
cache() { sed -n "s/^$1:BOOL=//p" "$CACHE"; }
a_eq ON "$(cache SDL_SHARED)" "the product builds the shared library"
a_eq OFF "$(cache SDL_STATIC)" "the product does not build a static library"
for off in SDL_GPU SDL_METAL SDL_VULKAN SDL_HIDAPI_LIBUSB SDL_TEST_LIBRARY; do
  a_eq OFF "$(cache "$off")" "$off is disabled"
done
for on in SDL_AUDIO SDL_VIDEO SDL_RENDER SDL_JOYSTICK SDL_HAPTIC SDL_HIDAPI SDL_POWER SDL_TRAY SDL_OPENGL SDL_CAMERA SDL_DIALOG; do
  a_eq ON "$(cache "$on")" "$on is enabled"
done
case "$(sed -n 's/^CMAKE_OBJC_FLAGS:STRING=//p' "$CACHE")" in
  *"-ivfsoverlay "*/sdk-view/overlay.json*) ;;
  *) _a_fail "the Cocoa sources do not compile through Recaulk's SDK view" ;;
esac
a_done
