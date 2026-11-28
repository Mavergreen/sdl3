#!/bin/sh
# platform: host-agnostic
#   usage: fetch-sdl2-compat.sh   verifies and freshly extracts sdl2-compat's official release archive
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
. "$SHIPYARD/mavericks_fetch.sh"
V="$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/sdl2-compat/version")"
case "$V" in *[!0-9.]*|'') echo "fetch-sdl2-compat: invalid version '$V'" >&2; exit 2 ;; esac
ASSET="sdl2-compat-$V.tar.gz"
EXPECTED="$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/sdl2-compat/sha256")"
case "$EXPECTED" in *[!0-9a-f]*|'') echo "fetch-sdl2-compat: invalid SHA-256 for $ASSET" >&2; exit 2 ;; esac
[ "${#EXPECTED}" -eq 64 ] || { echo "fetch-sdl2-compat: invalid SHA-256 length for $ASSET" >&2; exit 2; }
BASE="${SDL2_COMPAT_RELEASE_BASE:-https://github.com/libsdl-org/sdl2-compat/releases/download}"
ROOT="$(sdl_build_root)"
DL="$ROOT/dl"
SRCROOT="$ROOT/src-sdl2-compat"
mkdir -p "$DL"
EXTRACT="$(shipyard_fetch_extract "$BASE/release-$V/$ASSET" "$EXPECTED" "$DL" "$ASSET")"
[ -f "$EXTRACT/sdl2-compat-$V/src/sdl2_compat.c" ] || {
  rm -rf "$EXTRACT"; echo "fetch-sdl2-compat: $ASSET did not contain sdl2-compat-$V" >&2; exit 1; }
rm -rf "$SRCROOT"
mkdir -p "$SRCROOT"
mv "$EXTRACT/sdl2-compat-$V" "$SRCROOT/"
rm -rf "$EXTRACT"
printf '%s\n' "$SRCROOT/sdl2-compat-$V"
