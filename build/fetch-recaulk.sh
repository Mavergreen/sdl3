#!/bin/sh
# platform: host-agnostic
#   usage: fetch-recaulk.sh   prints the verified prefix of the pinned Recaulk release
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
V="$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/recaulk/version")"
case "$V" in ''|*[!0-9.]*) echo "fetch-recaulk: invalid components/recaulk/version" >&2; exit 2 ;; esac
ROOT="$(sdl_build_root)"
mkdir -p "$ROOT"
case "$(uname -s)" in
  Darwin) R="$(sh "$SHIPYARD/fetch_product_pkg.sh" recaulk "$V" "$ROOT/recaulk-$V")" ;;
  *) R="$(sh "$SHIPYARD/fetch_product_tar.sh" recaulk "$V" "$ROOT/recaulk-$V")" ;;
esac
[ -x "$R/bin/recaulk-materialize" ] || { echo "fetch-recaulk: recaulk $V has no bin/recaulk-materialize" >&2; exit 1; }
[ -f "$R/lib/librecaulk-objc.a" ] || { echo "fetch-recaulk: recaulk $V has no lib/librecaulk-objc.a" >&2; exit 1; }
printf '%s\n' "$R"
