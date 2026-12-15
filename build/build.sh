#!/bin/sh
# platform: host-agnostic -- cross-builds SDL3, and sdl2-compat over it, for x86_64 Mac OS X 10.9 with the pinned toolchain and SDK
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
# spec: INGREDIENTS.md "Build and runtime verification" -- sdl2-compat stamps __DATE__ and __TIME__, which clang takes from SOURCE_DATE_EPOCH
SOURCE_DATE_EPOCH="$(sh "$SHIPYARD/source-date-epoch.sh")"; export SOURCE_DATE_EPOCH
ROOT="$(sdl_build_root)"
SRC="$(sh "$MAVERICKS_ROOT/build/fetch-sdl.sh")"
sh "$SHIPYARD/apply_patches.sh" "$SRC" "$MAVERICKS_ROOT/patches" >&2
CLANG22="$(sh "$MAVERICKS_ROOT/build/fetch-clang22.sh")"
SDK="$(sh "$SHIPYARD/fetch_sdk.sh")"
VIEW="$(sh "$MAVERICKS_ROOT/build/sdk-view.sh" "$SDK")"
RECAULK="$(sh "$MAVERICKS_ROOT/build/fetch-recaulk.sh")"
# spec: INGREDIENTS.md "SDK view" -- the Objective-C methods 10.9 lacks come from Recaulk's providers, one gate and one root per group
OBJC_GROUPS="timer status_item application_windows touch appearance"
PROVIDERS=""; ROOTS=""
for g in $OBJC_GROUPS; do
  PROVIDERS="$PROVIDERS -DRECAULK_OBJC_PROVIDER_$g"
  ROOTS="$ROOTS -Wl,-u,___recaulk_objc_activate_$g"
done
SC="$(command -v shipyard-cmake || echo /usr/local/mavergreen/bin/shipyard-cmake)"
SY="$(dirname "$SHIPYARD")"
BUILD="$ROOT/build"
OUT="$ROOT/out"
rm -rf "$BUILD" "$OUT"
COMMON="--no-default-config"
LINK="--ld-path=$CLANG22/bin/ld64.lld -L$CLANG22/lib -Wl,-hidden-lrecaulk -Wl,-load_hidden,$RECAULK/lib/librecaulk-objc.a$ROOTS -lobjc -framework CoreFoundation -framework Security -framework CoreServices -framework Foundation -framework AppKit"
"$SC" -S "$SRC" -B "$BUILD" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$SY/MavericksToolchain.cmake" \
  -DMavericksShipyard_DIR="$SY" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$OUT" \
  -DSDL_RELOCATABLE=ON \
  -DSDL_RPATH=OFF \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=10.9 \
  -DCMAKE_OSX_SYSROOT="$SDK" \
  -DCMAKE_C_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_C_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_COMPILER_AR="$CLANG22/bin/llvm-ar" \
  -DCMAKE_C_COMPILER_RANLIB="$CLANG22/bin/llvm-ranlib" \
  -DCMAKE_OBJC_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_OBJC_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_FLAGS="$COMMON -ivfsoverlay $VIEW" \
  -DCMAKE_OBJC_FLAGS="$COMMON -ivfsoverlay $VIEW$PROVIDERS" \
  -DCMAKE_SHARED_LINKER_FLAGS="$LINK" \
  -DCMAKE_EXE_LINKER_FLAGS="$LINK" \
  -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST_LIBRARY=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF \
  -DSDL_CAMERA=ON -DSDL_DIALOG=ON -DSDL_GPU=OFF -DSDL_METAL=OFF -DSDL_VULKAN=OFF \
  -DSDL_HIDAPI_LIBUSB=OFF >&2
"$SC" --build "$BUILD" -- -j"${CMAKE_BUILD_PARALLEL_LEVEL:-$(sysctl -n hw.ncpu 2>/dev/null || echo 2)}" >&2
"$SC" --install "$BUILD" >&2
"$CLANG22/bin/llvm-install-name-tool" -id "$SDL3_INSTALL_NAME" "$OUT/lib/libSDL3.0.dylib"
# spec: INGREDIENTS.md "Link notes" -- sdl2-compat is built against this SDL3 and installed beside it
S2C="$(sh "$MAVERICKS_ROOT/build/fetch-sdl2-compat.sh")"
sh "$SHIPYARD/apply_patches.sh" "$S2C" "$MAVERICKS_ROOT/patches-sdl2-compat" >&2
B2C="$ROOT/build-sdl2-compat"
rm -rf "$B2C"
"$SC" -S "$S2C" -B "$B2C" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$SY/MavericksToolchain.cmake" \
  -DMavericksShipyard_DIR="$SY" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$OUT" \
  -DCMAKE_PREFIX_PATH="$OUT" \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=10.9 \
  -DCMAKE_OSX_SYSROOT="$SDK" \
  -DCMAKE_C_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_C_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_OBJC_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_OBJC_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_FLAGS="$COMMON" \
  -DCMAKE_OBJC_FLAGS="$COMMON" \
  -DCMAKE_SHARED_LINKER_FLAGS="$LINK" \
  -DSDL2COMPAT_TESTS=OFF -DSDL2COMPAT_STATIC=OFF -DSDL2COMPAT_X11=OFF >&2
"$SC" --build "$B2C" >&2
"$SC" --install "$B2C" >&2
"$CLANG22/bin/llvm-install-name-tool" -id "$SDL2_INSTALL_NAME" "$OUT/lib/libSDL2-2.0.0.dylib"
# spec: INGREDIENTS.md "Link notes" -- the CMake packages name the library where it was unpacked, never @rpath, so a consumer gains no rpath to the build machine
for t in "$OUT/lib/cmake/SDL3/SDL3sharedTargets-release.cmake" "$OUT/lib/cmake/SDL2/SDL2Targets-release.cmake"; do
  grep -q 'IMPORTED_SONAME_RELEASE "@rpath/' "$t" || { echo "build: $t has no @rpath soname to replace" >&2; exit 1; }
  sed 's|IMPORTED_SONAME_RELEASE "@rpath/|IMPORTED_SONAME_RELEASE "${_IMPORT_PREFIX}/lib/|' "$t" > "$t.new"
  mv "$t.new" "$t"
done
# spec: INGREDIENTS.md "Link notes" -- relocatable SDL2 metadata, and no static libraries
rm -f "$OUT/lib/libSDL2main.a" "$OUT/lib/libSDL2_test.a" \
  "$OUT"/lib/cmake/SDL2/SDL2mainTargets*.cmake "$OUT"/lib/cmake/SDL2/SDL2_testTargets*.cmake
PC="$OUT/lib/pkgconfig/sdl2-compat.pc"
sed -e 's|^prefix=.*|prefix=${pcfiledir}/../..|' -e 's|^libdir=.*|libdir=${prefix}/lib|' \
  -e 's|^includedir=.*|includedir=${prefix}/include|' -e 's| -lSDL2main||' "$PC" > "$PC.new"
mv "$PC.new" "$PC"
ln -sf sdl2-compat.pc "$OUT/lib/pkgconfig/sdl2.pc"
CFG="$OUT/bin/sdl2-config"
awk '/^prefix=/ {
  print "self=$0"
  print "while [ -h \"$self\" ]; do l=$(readlink \"$self\"); case $l in /*) self=$l ;; *) self=$(dirname \"$self\")/$l ;; esac; done"
  print "prefix=$(cd \"$(dirname \"$self\")/..\" && pwd)"; next }
  /^libdir=/ { print "libdir=${prefix}/lib"; next }
  /^includedir=/ { print "includedir=${prefix}/include"; next }
  { sub(/ -lSDL2main/, ""); print }' "$CFG" > "$CFG.new"
mv "$CFG.new" "$CFG"
chmod 755 "$CFG"
! grep -rIl "$OUT" "$OUT" || { echo "build: an installed text file names the build prefix" >&2; exit 1; }
sh "$MAVERICKS_ROOT/build/build-tools.sh" "$BUILD" build > "$OUT/build-tools.txt"
sh "$MAVERICKS_ROOT/build/gate.sh" "$OUT" >&2
printf '%s\n' "$OUT"
