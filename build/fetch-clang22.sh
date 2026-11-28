#!/bin/sh
# platform: host-agnostic
#   usage: fetch-clang22.sh   prints the verified clang22 prefix for this host
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$ROOT/build/msc.sh"
D="$(sh "$SHIPYARD_SCRIPTS/fetch_clang22.sh" "$ROOT/components/clang22")"
for b in clang clang++ ld64.lld llvm-ar llvm-ranlib llvm-lipo llvm-nm llvm-otool llvm-strings llvm-install-name-tool; do
  [ -x "$D/bin/$b" ] || { echo "fetch-clang22: $D lacks bin/$b" >&2; exit 1; }
done
[ -f "$D/lib/librecaulk.a" ] || { echo "fetch-clang22: $D lacks lib/librecaulk.a" >&2; exit 1; }
printf '%s\n' "$D"
