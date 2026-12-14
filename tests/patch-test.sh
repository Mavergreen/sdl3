#!/bin/sh
# platform: macOS-only -- checks the production patches against the pinned SDL and sdl2-compat releases
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
PATCH="$ROOT/patches/mavericks.patch"
a_file_exists "the Mavericks patch exists" "$PATCH"
SRC="$(MAVERICKS_ROOT="$ROOT" SDL_MODE=mavericks sh "$ROOT/build/fetch-sdl.sh")"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
sh "$SHIPYARD/apply_patches.sh" "$SRC" "$ROOT/patches" >/dev/null
[ ! -e "$SRC/src/video/cocoa/SDL_cocoacompat.h" ] \
  || _a_fail "the patch still adds a Cocoa compatibility header; Recaulk's SDK view declares those names"
! grep -q 'Cocoa_CreateTimer\|Cocoa_SetStatusItem\|kIOHIDTransportUSBValue "USB"\|kAudioChannelLayoutTag_WAVE_6_1 (' \
  "$SRC/src/video/cocoa/SDL_cocoawindow.m" "$SRC/src/tray/cocoa/SDL_tray.m" "$SRC/src/hidapi/mac/hid.c" "$SRC/src/audio/coreaudio/SDL_coreaudio.m" \
  || _a_fail "the patch still carries a back-fill that Recaulk provides"
! grep -q 'MAC_OS_X_VERSION_MAX_ALLOWED >= 101400' "$SRC/src/video/cocoa/SDL_cocoaevents.m" "$SRC/src/video/cocoa/SDL_cocoavideo.m" \
  || _a_fail "the patch still guards effectiveAppearance, which Recaulk provides"
grep -q 'MAC_OS_X_VERSION_MAX_ALLOWED >= 101500' "$SRC/src/camera/coremedia/SDL_camera_coremedia.m" \
  || _a_fail "the camera patch did not guard the 10.15 device discovery"
grep -q 'MAC_OS_X_VERSION_MAX_ALLOWED >= 110000' "$SRC/src/dialog/cocoa/SDL_cocoadialog.m" \
  || _a_fail "the dialog patch did not guard UniformTypeIdentifiers"
grep -q 'NSWindowOcclusionStateVisible' "$SRC/src/video/cocoa/SDL_cocoaopengl.m" \
  || _a_fail "the vsync patch did not keep the display link for windows off screen"
S2C="$(MAVERICKS_ROOT="$ROOT" SDL_MODE=mavericks sh "$ROOT/build/fetch-sdl2-compat.sh")"
sh "$SHIPYARD/apply_patches.sh" "$S2C" "$ROOT/patches-sdl2-compat" >/dev/null
grep -q 'dladdr((const void \*) LoadSDL3Library' "$S2C/src/sdl2_compat.c" \
  || _a_fail "the sdl2-compat patch did not load the SDL3 beside it"
a_done
