#!/bin/sh
# platform: host-agnostic
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
t_tmp T
V=9.8.7
REL="$T/releases/release-$V"
mkdir -p "$REL/tree/SDL3-$V/include/SDL3"
printf 'fixture\n' > "$REL/tree/SDL3-$V/include/SDL3/SDL.h"
(cd "$REL/tree" && tar -czf "$REL/SDL3-$V.tar.gz" "SDL3-$V") || exit 1
DIGEST="$(shasum -a 256 "$REL/SDL3-$V.tar.gz" | awk '{print $1}')"

run_fetch() {
  MAVERICKS_ROOT="$ROOT" SDL_MODE=mavericks MAVERICKS_BUILD_ROOT="$T/build" \
    SDL_RELEASE_BASE="file://$T/releases" SDL_SOURCE_SHA256="$DIGEST" \
    sh "$ROOT/build/fetch-sdl.sh" "$V"
}

SRC="$(run_fetch)"
a_file_exists "a verified release extracts" "$SRC/include/SDL3/SDL.h"
printf stale > "$SRC/stale"
SRC="$(run_fetch)"
a_no_file "a fresh extraction removes stale source" "$SRC/stale"

CACHE="$T/build/$(basename "$ROOT")-sdl3-mavericks/dl/SDL3-$V.tar.gz"
printf poisoned > "$CACHE"
if run_fetch >"$T/out" 2>"$T/err"; then _a_fail "a poisoned cache must fail once"; fi
a_contains "$(cat "$T/err")" "not the pinned" "a poisoned cache explains its failure"
a_no_file "a poisoned cache is deleted" "$CACHE"
SRC="$(run_fetch)"
a_file_exists "the next run downloads a clean archive" "$SRC/include/SDL3/SDL.h"

WRONG=0000000000000000000000000000000000000000000000000000000000000000
if MAVERICKS_ROOT="$ROOT" SDL_MODE=mavericks MAVERICKS_BUILD_ROOT="$T/wrong" \
  SDL_RELEASE_BASE="file://$T/releases" SDL_SOURCE_SHA256="$WRONG" \
  sh "$ROOT/build/fetch-sdl.sh" "$V" >"$T/out" 2>"$T/wrong-err"; then
  _a_fail "a wrong declared digest must fail"
fi
a_contains "$(cat "$T/wrong-err")" "not the pinned" "a wrong digest is diagnosed"
a_done
