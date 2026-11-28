# SDL3 for Mavericks

**This README has not been read or edited by a human yet.** Its next release waits until
a human has.

Modern [SDL3](https://libsdl.org/) for Mac OS X 10.9 Mavericks.

It installs the SDL3 shared library and development files under
`/usr/local/mavergreen/sdl3`. Applications built against it receive SDL fixes
when this product is updated. Camera, native file dialogs, Metal, Vulkan and
SDL_GPU are unavailable; Cocoa, OpenGL, CoreAudio, tray, HIDAPI/IOKit
controllers and haptics are supported.

This is an unofficial community build and is not affiliated with or endorsed
by the SDL project.

## Using SDL3

For CMake projects, point `CMAKE_PREFIX_PATH` at the product and use SDL's
upstream package target:

```sh
shipyard-cmake -S . -B build \
  -DCMAKE_PREFIX_PATH=/usr/local/mavergreen/sdl3
```

```cmake
find_package(SDL3 CONFIG REQUIRED)
target_link_libraries(my_game PRIVATE SDL3::SDL3-shared)
```

For makefiles or one-off builds, use the installed pkg-config file:

```sh
export PKG_CONFIG_PATH=/usr/local/mavergreen/sdl3/lib/pkgconfig
cc game.c -o game $(pkg-config --cflags --libs sdl3)
```

The library's install name is
`/usr/local/mavergreen/sdl3/lib/libSDL3.0.dylib`. Programs linked this way
therefore require the `sdl3` product at runtime and automatically use its next
compatible Mavergreen update. The package is primarily a platform layer for
games, emulators and multimedia applications: windows and input through
Cocoa, audio through CoreAudio, OpenGL rendering, controllers, haptics and
tray integration.

## Building

The build uses Mavergreen's pinned clang22 and MacOSX10.9 SDK:

```sh
prefix="$(sh build/build.sh)"
version="$(sh build/version.sh local | sed -n 's/^FULL=//p')"
app="$(sh build/build-updater.sh "$version")"
sh packaging/build-pkg.sh "$app" "$prefix" "$version" dist
```

`tests/smoke-test.sh` opens a real Cocoa/OpenGL window and initializes
CoreAudio, so run it in a Mavericks login session with WindowServer access.
All build products are out of tree.

## Releasing

A merged stable `UPSTREAM_VERSION` bump releases `-mavericks.1`. Renovate
matches only SDL tags named `release-X.Y.Z`; the pins bot verifies the matching
official release asset and commits `components/sdl/sha256` to the same branch.
A clang22 bump produces a packaging-only release. Publishing waits for a VM to
install the package and exercise the dylib and updater on Mac OS X 10.9.5.
