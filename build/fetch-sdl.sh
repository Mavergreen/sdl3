#!/bin/sh
# platform: host-agnostic
#   usage: fetch-sdl.sh [VERSION]   verifies and freshly extracts SDL's official release archive
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
. "$SHIPYARD/mavericks_fetch.sh"
V="${1:-$(upstream_version)}"
ASSET="SDL3-$V.tar.gz"
EXPECTED="${SDL_SOURCE_SHA256:-$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/sdl/sha256")}"
case "$EXPECTED" in *[!0-9a-f]*|'') echo "fetch-sdl: invalid SHA-256 for $ASSET" >&2; exit 2 ;; esac
[ "${#EXPECTED}" -eq 64 ] || { echo "fetch-sdl: invalid SHA-256 length for $ASSET" >&2; exit 2; }
BASE="${SDL_RELEASE_BASE:-https://github.com/libsdl-org/SDL/releases/download}"
ROOT="$(sdl_build_root)"
DL="$ROOT/dl"
SRCROOT="$ROOT/src"
SRC="$SRCROOT/SDL3-$V"
mkdir -p "$DL"
EXTRACT="$(shipyard_fetch_extract "$BASE/release-$V/$ASSET" "$EXPECTED" "$DL" "$ASSET")"
[ -f "$EXTRACT/SDL3-$V/include/SDL3/SDL.h" ] || {
  rm -rf "$EXTRACT"; echo "fetch-sdl: $ASSET did not contain SDL3-$V" >&2; exit 1; }
rm -rf "$SRCROOT"
mkdir -p "$SRCROOT"
mv "$EXTRACT/SDL3-$V" "$SRC"
rm -rf "$EXTRACT"
printf '%s\n' "$SRC"
