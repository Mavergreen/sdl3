#!/bin/sh
# platform: macOS-only -- checks the production patch against the pinned SDL release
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
a_file_exists "the patch adds the Cocoa old-SDK compatibility header" "$SRC/src/video/cocoa/SDL_cocoacompat.h"
grep -q 'MAC_OS_X_VERSION_MAX_ALLOWED >= 101500' "$SRC/src/camera/coremedia/SDL_camera_coremedia.m" \
  || _a_fail "the camera patch did not guard the 10.15 device discovery"
grep -q 'MAC_OS_X_VERSION_MAX_ALLOWED >= 110000' "$SRC/src/dialog/cocoa/SDL_cocoadialog.m" \
  || _a_fail "the dialog patch did not guard UniformTypeIdentifiers"
a_done
