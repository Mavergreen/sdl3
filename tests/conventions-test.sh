#!/bin/sh
# platform: host-agnostic -- runs Shipyard's checked family conventions with the pending registry row
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/msc.sh"
MAVERGREEN_PRODUCT_NAMES="$ROOT/tests/fixtures/product-names"; export MAVERGREEN_PRODUCT_NAMES
GITHUB_REPOSITORY=Mavergreen/sdl3; export GITHUB_REPOSITORY
cd "$ROOT"
[ -f .github/workflows/release.yml ] || { echo "FAIL: no release workflow to check" >&2; exit 1; }
sh "$SHIPYARD/check-family-conventions.sh"
sh "$SHIPYARD/check-ingredient-pins.sh"
