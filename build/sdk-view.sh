#!/bin/sh
# platform: host-agnostic
#   usage: sdk-view.sh SDK   prints the clang VFS overlay of Recaulk's SDK view of SDK, for the Apple-platform sources
# spec: INGREDIENTS.md "SDK view" -- AppKit, Foundation, CoreAudio and IOKit names newer SDKs declare, from Recaulk, not from a patch
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
[ $# -eq 1 ] || { echo "usage: sdk-view.sh SDK" >&2; exit 2; }
SDK=$1
R="$(sh "$MAVERICKS_ROOT/build/fetch-recaulk.sh")"
ROOT="$(sdl_build_root)"
OUT="$ROOT/sdk-view"
rm -rf "$OUT"
"$R/bin/recaulk-materialize" --sdk "$SDK" --out "$OUT" \
  --recipe appkit-event-v5 \
  --recipe appkit-window-v8 \
  --recipe appkit-application-v6 \
  --recipe appkit-appearance-name-v2 \
  --recipe appkit-cell-properties-v5 \
  --recipe appkit-alert-style-v1 \
  --recipe appkit-menuitem-v2 \
  --recipe appkit-pasteboard-v1 \
  --recipe appkit-statusitem-v1 \
  --recipe appkit-touch-v1 \
  --recipe foundation-array-generics-v2 \
  --recipe foundation-string-contains-v1 \
  --recipe foundation-timer-v3 \
  --recipe coreaudio-types-v1 \
  --recipe iokit-hidkeys-v1 >&2
[ -f "$OUT/overlay.json" ] || { echo "sdk-view: recaulk-materialize wrote no overlay.json" >&2; exit 1; }
printf '%s\n' "$OUT/overlay.json"
