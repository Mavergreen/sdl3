#!/bin/sh
# platform: host-agnostic -- cross-builds SDL3 for x86_64 Mac OS X 10.9 with the pinned toolchain and SDK
set -eu
MAVERICKS_ROOT="${MAVERICKS_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"; export MAVERICKS_ROOT
. "$MAVERICKS_ROOT/build/lib.sh"
ROOT="$(sdl_build_root)"
SRC="$(sh "$MAVERICKS_ROOT/build/fetch-sdl.sh")"
PATCH="$MAVERICKS_ROOT/patches/mavericks.patch"
(cd "$SRC" && patch --dry-run -p1 -F 0 < "$PATCH") >/dev/null || exit 1
(cd "$SRC" && patch -p1 -F 0 < "$PATCH") >/dev/null || exit 1
CLANG22="$(sh "$MAVERICKS_ROOT/build/fetch-clang22.sh")"
SDK="$(sh "$SHIPYARD/fetch_sdk.sh")"
SC="$(command -v shipyard-cmake || echo /usr/local/mavergreen/bin/shipyard-cmake)"
SY="$(dirname "$SHIPYARD")"
BUILD="$ROOT/build"
OUT="$ROOT/out"
rm -rf "$BUILD" "$OUT"
COMMON="--no-default-config"
LINK="--ld-path=$CLANG22/bin/ld64.lld -L$CLANG22/lib -Wl,-U,__availability_version_check -Wl,-hidden-lrecaulk -lobjc -framework CoreFoundation -framework Security -framework CoreServices"
"$SC" -S "$SRC" -B "$BUILD" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$SY/MavericksToolchain.cmake" \
  -DMavericksShipyard_DIR="$SY" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$OUT" \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=10.9 \
  -DCMAKE_OSX_SYSROOT="$SDK" \
  -DCMAKE_C_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_C_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_COMPILER_AR="$CLANG22/bin/llvm-ar" \
  -DCMAKE_C_COMPILER_RANLIB="$CLANG22/bin/llvm-ranlib" \
  -DCMAKE_OBJC_COMPILER="$CLANG22/bin/clang" \
  -DCMAKE_OBJC_COMPILER_TARGET=x86_64-apple-macos10.9 \
  -DCMAKE_C_FLAGS="$COMMON" \
  -DCMAKE_OBJC_FLAGS="$COMMON" \
  -DCMAKE_SHARED_LINKER_FLAGS="$LINK" \
  -DCMAKE_EXE_LINKER_FLAGS="$LINK" \
  -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST_LIBRARY=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF \
  -DSDL_CAMERA=OFF -DSDL_DIALOG=OFF -DSDL_GPU=OFF -DSDL_METAL=OFF -DSDL_VULKAN=OFF \
  -DSDL_HIDAPI_LIBUSB=OFF >&2
"$SC" --build "$BUILD" -- -j"$(sysctl -n hw.ncpu 2>/dev/null || echo 2)" >&2
"$SC" --install "$BUILD" >&2
"$CLANG22/bin/llvm-install-name-tool" -id "$SDL3_INSTALL_NAME" "$OUT/lib/libSDL3.0.dylib"
sh "$MAVERICKS_ROOT/build/build-tools.sh" "$BUILD" build > "$OUT/build-tools.txt"
sh "$MAVERICKS_ROOT/build/gate.sh" "$OUT" >&2
printf '%s\n' "$OUT"
