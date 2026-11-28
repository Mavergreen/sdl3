#!/bin/sh
# platform: host-agnostic
#   usage: build-tools.sh BUILD-DIR PREFIX   prints build-info key/value lines
set -eu
D=${1:?usage: build-tools.sh BUILD-DIR PREFIX}
P=${2:?usage: build-tools.sh BUILD-DIR PREFIX}
cached() { sed -n "s/^$1:[A-Z]*=//p" "$D/CMakeCache.txt"; }
line() { "$1" --version | sed -n 1p; }
CM="$(cached CMAKE_COMMAND)"
BT="$(cached CMAKE_MAKE_PROGRAM)"
[ -x "$CM" ] && [ -x "$BT" ] || { echo "build-tools: CMakeCache names no runnable tools" >&2; exit 1; }
printf '%s-cmake=%s\n' "$P" "$(line "$CM")"
printf '%s-build-tool=%s:%s\n' "$P" "$(basename "$BT")" "$(line "$BT")"
