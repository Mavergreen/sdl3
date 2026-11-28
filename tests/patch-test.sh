#!/bin/sh
# platform: macOS-only -- checks the production patch against the pinned SDL release
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
PATCH="$ROOT/patches/mavericks.patch"
a_file_exists "the Mavericks patch exists" "$PATCH"
SRC="$(MAVERICKS_ROOT="$ROOT" SDL_MODE=native sh "$ROOT/build/fetch-sdl.sh")"
(cd "$SRC" && patch --dry-run -p1 -F 0 < "$PATCH") >/dev/null || exit 1
(cd "$SRC" && patch -p1 -F 0 < "$PATCH") >/dev/null || exit 1
a_file_exists "the patch adds the Cocoa old-SDK compatibility header" "$SRC/src/video/cocoa/SDL_cocoacompat.h"
a_done
