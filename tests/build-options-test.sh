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
for lang in C OBJC; do
  case "$(sed -n "s/^CMAKE_${lang}_FLAGS:STRING=//p" "$CACHE")" in
    *"-ivfsoverlay "*/sdk-view/overlay.json*) ;;
    *) _a_fail "the $lang sources do not compile through Recaulk's SDK view" ;;
  esac
done
OBJC_FLAGS="$(sed -n 's/^CMAKE_OBJC_FLAGS:STRING=//p' "$CACHE")"
LINK_FLAGS="$(sed -n 's/^CMAKE_SHARED_LINKER_FLAGS:STRING=//p' "$CACHE")"
case "$LINK_FLAGS" in
  *"-Wl,-load_hidden,"*/lib/librecaulk-objc.a*) ;;
  *) _a_fail "SDL3 does not link Recaulk's Objective-C providers hidden" ;;
esac
for g in timer status_item application_windows touch appearance; do
  case " $OBJC_FLAGS " in *" -DRECAULK_OBJC_PROVIDER_$g "*) ;; *) _a_fail "the $g provider gate is not defined" ;; esac
  case " $LINK_FLAGS " in *" -Wl,-u,___recaulk_objc_activate_$g "*) ;; *) _a_fail "the $g provider is not rooted" ;; esac
done
a_done
