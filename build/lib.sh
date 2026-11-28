#!/bin/sh
# platform: host-agnostic
: "${MAVERICKS_ROOT:=$(cd "$(dirname "$0")/.." 2>/dev/null && pwd || pwd)}"
export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/msc.sh"
. "$SHIPYARD/lib.sh"

SDL3_INSTALL_NAME=/usr/local/mavergreen/sdl3/lib/libSDL3.0.dylib
SDL2_INSTALL_NAME=/usr/local/mavergreen/sdl3/lib/libSDL2-2.0.0.dylib

sdl_mode() {
  case "${SDL_MODE:-}" in
    '') sh "$SHIPYARD/mavericks_mode.sh" ;;
    mavericks|modern) printf '%s\n' "$SDL_MODE" ;;
    *) echo "sdl_mode: SDL_MODE must be mavericks or modern, not '$SDL_MODE'" >&2; exit 2 ;;
  esac
}

sdl_build_root() {
  _sbr_mode="$(sdl_mode)" || return $?
  printf '%s\n' "${MAVERICKS_BUILD_ROOT:-${TMPDIR:-/tmp}/mm-build}/$(basename "$MAVERICKS_ROOT")-sdl3-$_sbr_mode"
}

sdl_source_dir() {
  printf '%s\n' "$(sdl_build_root)/src/SDL3-$(upstream_version)"
}
