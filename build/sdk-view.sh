#!/bin/sh
# platform: host-agnostic
#   usage: sdk-view.sh SDK   prints the clang VFS overlay of Recaulk's SDK view of SDK, for the Cocoa sources
# spec: INGREDIENTS.md "SDK view" -- AppKit and Foundation names newer SDKs declare, from Recaulk, not from a patch
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
[ $# -eq 1 ] || { echo "usage: sdk-view.sh SDK" >&2; exit 2; }
SDK=$1
V="$(tr -d ' \t\n' < "$MAVERICKS_ROOT/components/recaulk/version")"
case "$V" in ''|*[!0-9.]*) echo "sdk-view: invalid components/recaulk/version" >&2; exit 2 ;; esac
ROOT="$(sdl_build_root)"
mkdir -p "$ROOT"
case "$(uname -s)" in
  Darwin) R="$(sh "$SHIPYARD/fetch_product_pkg.sh" recaulk "$V" "$ROOT/recaulk-$V")" ;;
  *) R="$(sh "$SHIPYARD/fetch_product_tar.sh" recaulk "$V" "$ROOT/recaulk-$V")" ;;
esac
[ -x "$R/bin/recaulk-materialize" ] || { echo "sdk-view: recaulk $V has no bin/recaulk-materialize" >&2; exit 1; }
OUT="$ROOT/sdk-view"
rm -rf "$OUT"
"$R/bin/recaulk-materialize" --sdk "$SDK" --out "$OUT" \
  --recipe appkit-event-v3 \
  --recipe appkit-window-v6 \
  --recipe appkit-cell-properties-v5 \
  --recipe appkit-alert-style-v1 \
  --recipe appkit-menuitem-v2 \
  --recipe foundation-array-generics-v2 >&2
[ -f "$OUT/overlay.json" ] || { echo "sdk-view: recaulk-materialize wrote no overlay.json" >&2; exit 1; }
printf '%s\n' "$OUT/overlay.json"
