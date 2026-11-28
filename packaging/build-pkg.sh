#!/bin/sh
# platform: host-agnostic
#   usage: build-pkg.sh UPDATER-APP PREFIX VERSION OUT-DIR
#          Archives the already-built and tested SDL3 prefix, its license and README as the standalone
#          OUT-DIR/sdl3-VERSION-macos-x86_64.tar.gz, then derives OUT-DIR/sdl3-VERSION.pkg from it and adds
#          the updater. Records both build toolchains in build-info-release.txt.
set -eu
APP=${1:?usage: build-pkg.sh UPDATER-APP PREFIX VERSION OUT-DIR}
PREFIX=${2:?usage: build-pkg.sh UPDATER-APP PREFIX VERSION OUT-DIR}
V=${3:?usage: build-pkg.sh UPDATER-APP PREFIX VERSION OUT-DIR}
OUTDIR=${4:?usage: build-pkg.sh UPDATER-APP PREFIX VERSION OUT-DIR}
REPO=$(cd "$(dirname "$0")/.." && pwd)
MAVERICKS_ROOT=$REPO; export MAVERICKS_ROOT
. "$REPO/build/lib.sh"
[ -f "$PREFIX/lib/libSDL3.0.dylib" ] || { echo "build-pkg: no $PREFIX/lib/libSDL3.0.dylib; run build/build.sh" >&2; exit 1; }
[ -f "$PREFIX/include/SDL3/SDL.h" ] || { echo "build-pkg: no SDL3 headers under $PREFIX; run build/build.sh" >&2; exit 1; }
[ -f "$PREFIX/lib/cmake/SDL3/SDL3Config.cmake" ] || { echo "build-pkg: no SDL3 CMake metadata under $PREFIX" >&2; exit 1; }
[ -f "$PREFIX/lib/pkgconfig/sdl3.pc" ] || { echo "build-pkg: no SDL3 pkg-config metadata under $PREFIX" >&2; exit 1; }
[ -f "$PREFIX/lib/libSDL2-2.0.0.dylib" ] || { echo "build-pkg: no sdl2-compat under $PREFIX; run build/build.sh" >&2; exit 1; }
[ -x "$PREFIX/bin/sdl2-config" ] || { echo "build-pkg: no sdl2-config under $PREFIX" >&2; exit 1; }
[ -f "$PREFIX/share/licenses/SDL3/LICENSE.txt" ] || { echo "build-pkg: no SDL3 license under $PREFIX" >&2; exit 1; }
[ -d "$APP" ] || { echo "build-pkg: $APP does not exist -- run build/build-updater.sh" >&2; exit 1; }
[ -x "$APP/Contents/MacOS/sdl3-updater" ] || { echo "build-pkg: $APP has no executable Contents/MacOS/sdl3-updater" >&2; exit 1; }
for f in "$PREFIX/build-tools.txt" "$(dirname "$APP")/build-tools.txt"; do
  [ -s "$f" ] || { echo "build-pkg: no $f -- the build tools that built what ships must be recorded" >&2; exit 1; }
done
[ "$(find "$PREFIX" -name '*.a' | grep -c . || true)" -eq 0 ] || { echo "build-pkg: static libraries are outside this product's contract" >&2; exit 1; }
rm -f "$OUTDIR"/sdl3-*.pkg "$OUTDIR"/sdl3-*-macos-*.tar.gz
COPYFILE_DISABLE=1; export COPYFILE_DISABLE
work=$(mktemp -d "${TMPDIR:-/tmp}/sdl3-pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
SA=$work/standalone
T=$SA/usr/local/mavergreen/sdl3
install -d "$T/bin" "$T/lib" "$T/include" "$T/share/doc/sdl3"
cp "$PREFIX/bin/sdl2-config" "$T/bin/"
cp -R "$PREFIX/lib/." "$T/lib/"
cp -R "$PREFIX/include/." "$T/include/"
cp "$PREFIX/share/licenses/SDL3/LICENSE.txt" "$T/share/doc/sdl3/LICENSE.txt"
cp "$PREFIX/share/licenses/sdl2-compat/LICENSE.txt" "$T/share/doc/sdl3/LICENSE-sdl2-compat.txt"
install -d "$T/share/aclocal"
cp "$PREFIX/share/aclocal/sdl2.m4" "$T/share/aclocal/"
cp "$REPO/README.md" "$T/share/doc/sdl3/"
find "$SA" -name '._*' -delete
mkdir -p "$OUTDIR"
ARCHIVE=$OUTDIR/sdl3-$V-macos-x86_64.tar.gz
sh "$SHIPYARD/stage_standalone.sh" "$SA" sdl3 "$V" x86_64 "$ARCHIVE" >&2
ROOT=$work/root
sh "$SHIPYARD/stage_pkg_from_archive.sh" --repo "$REPO" "$ARCHIVE" \
  "$REPO/packaging/sdl3.standalone-bundled" "$ROOT" >&2
sh "$SHIPYARD/stage_product.sh" --stage "$ROOT" --product sdl3 --name "SDL3 for Mavericks" --version "$V" \
  --scripts-out "$work/scripts" --updater-app "$APP" >&2
sh "$SHIPYARD/build_component_pkg.sh" --root "$ROOT" --identifier dev.mavergreen.sdl3 \
  --version "$V" --install-location / --scripts "$work/scripts" --out "$work/sdl3-component.pkg" >&2
OUT=$OUTDIR/sdl3-$V.pkg
sh "$SHIPYARD/set_install_floor.sh" --identifier dev.mavergreen.sdl3 --title "SDL3 for Mavericks" \
  --component "$work/sdl3-component.pkg" --out "$OUT" --require-scripts --host-arch x86_64 >&2
set -- variant=release arch=x86_64 prefix=/usr/local/mavergreen/sdl3 pkg="sdl3-$V.pkg" \
  identifier=dev.mavergreen.sdl3 sdl3="$(upstream_version)" clang22="$(tr -d ' \t\n' < "$REPO/components/clang22/version")"
for f in "$PREFIX/build-tools.txt" "$(dirname "$APP")/build-tools.txt"; do
  while IFS= read -r l; do set -- "$@" "$l"; done < "$f"
done
rm -f "$OUTDIR"/build-info-*.txt
sh "$SHIPYARD/build-info.sh" "$OUTDIR/build-info-release.txt" "$@"
echo "$OUT"
