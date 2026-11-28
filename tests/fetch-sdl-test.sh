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
  MAVERICKS_ROOT="$ROOT" SDL_MODE=native MAVERICKS_BUILD_ROOT="$T/build" \
    SDL_RELEASE_BASE="file://$T/releases" SDL_SOURCE_SHA256="$DIGEST" \
    SHIPYARD_SCRIPTS="$T/shipyard" sh "$ROOT/build/fetch-sdl.sh" "$V"
}
mkdir -p "$T/shipyard"
cat > "$T/shipyard/lib.sh" <<'EOF'
upstream_version() { tr -d ' \t\n' < "$MAVERICKS_ROOT/UPSTREAM_VERSION"; }
EOF

SRC="$(run_fetch)"
a_file_exists "a verified release extracts" "$SRC/include/SDL3/SDL.h"
printf stale > "$SRC/stale"
SRC="$(run_fetch)"
a_no_file "a fresh extraction removes stale source" "$SRC/stale"

CACHE="$T/build/$(basename "$ROOT")-sdl3-native/dl/SDL3-$V.tar.gz"
printf poisoned > "$CACHE"
if run_fetch >"$T/out" 2>"$T/err"; then _a_fail "a poisoned cache must fail once"; fi
a_contains "$(cat "$T/err")" "SHA-256 mismatch" "a poisoned cache explains its failure"
a_no_file "a poisoned cache is deleted" "$CACHE"
SRC="$(run_fetch)"
a_file_exists "the next run downloads a clean archive" "$SRC/include/SDL3/SDL.h"

if MAVERICKS_ROOT="$ROOT" SDL_MODE=native MAVERICKS_BUILD_ROOT="$T/wrong" \
  SDL_RELEASE_BASE="file://$T/releases" SDL_SOURCE_SHA256=0000 \
  SHIPYARD_SCRIPTS="$T/shipyard" sh "$ROOT/build/fetch-sdl.sh" "$V" >"$T/out" 2>"$T/wrong-err"; then
  _a_fail "a wrong declared digest must fail"
fi
a_contains "$(cat "$T/wrong-err")" "SHA-256 mismatch" "a wrong digest is diagnosed"
a_done
