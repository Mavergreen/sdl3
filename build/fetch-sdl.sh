#!/bin/sh
# platform: host-agnostic
#   usage: fetch-sdl.sh [VERSION]   verifies and freshly extracts SDL's official release archive
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
V="${1:-$(upstream_version)}"
ASSET="SDL3-$V.tar.gz"
EXPECTED="${SDL_SOURCE_SHA256:-$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/sdl/sha256")}"
case "$EXPECTED" in *[!0-9a-f]*|'') echo "fetch-sdl: invalid SHA-256 for $ASSET" >&2; exit 2 ;; esac
BASE="${SDL_RELEASE_BASE:-https://github.com/libsdl-org/SDL/releases/download}"
ROOT="$(sdl_build_root)"
DL="$ROOT/dl"
ARCHIVE="$DL/$ASSET"
SRCROOT="$ROOT/src"
SRC="$SRCROOT/SDL3-$V"
mkdir -p "$DL"
verify() {
  _got="$(shasum -a 256 "$1" | awk '{print $1}')"
  [ "$_got" = "$EXPECTED" ] || {
    echo "fetch-sdl: $ASSET SHA-256 mismatch: expected $EXPECTED, got $_got" >&2
    return 1
  }
}
if [ -f "$ARCHIVE" ]; then
  verify "$ARCHIVE" || { rm -f "$ARCHIVE"; exit 1; }
else
  TMP="$ARCHIVE.tmp.$$"
  trap 'rm -f "$TMP"' EXIT HUP INT TERM
  curl -fL "$BASE/release-$V/$ASSET" -o "$TMP"
  verify "$TMP" || exit 1
  mv "$TMP" "$ARCHIVE"
  trap - EXIT HUP INT TERM
fi
rm -rf "$SRCROOT"
mkdir -p "$SRCROOT"
tar -xzf "$ARCHIVE" -C "$SRCROOT"
[ -f "$SRC/include/SDL3/SDL.h" ] || { echo "fetch-sdl: $ASSET did not contain SDL3-$V" >&2; exit 1; }
printf '%s\n' "$SRC"
