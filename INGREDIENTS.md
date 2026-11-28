# Build ingredients

| Ingredient | Pinned in | Renovate | On a bump |
|---|---|---|---|
| SDL source and public headers (own upstream) | `UPSTREAM_VERSION`, official asset digest in `components/sdl/sha256` | stable `libsdl-org/SDL` GitHub releases; pins bot writes the digest | release `-mavericks.1` |
| MacOSX10.9 SDK, CMake modules, compatibility and packaging guards | `Mavergreen/shipyard@v1` | GitHub Actions tag | follows Shipyard; no local pin moves |
| clang22 toolchain and hidden `librecaulk.a` support | `components/clang22/version` | `Mavergreen/clang-22` releases | packaging-only release because shipped bytes can change |
| Sparkle 1 updater framework | Shipyard's verified framework fetcher | owned by Shipyard | follows Shipyard |

## Versioning

- port

## Declared state

- upstream: UPSTREAM_VERSION
- clang22: components/clang22/version

## Conformance deviations

- standalone-install-name:*/sdl3/lib/libSDL3.0.dylib: programs link SDL3 by its installed path, so an update to the sdl3 product reaches them without a rebuild
- hidden-recaulk: the dylib links librecaulk.a with -hidden-l under --no-default-config, because clang.cfg links it plainly and a shared library would then export Recaulk symbols as part of SDL3's ABI; exit: clang22's clang.cfg links Recaulk hidden when the output is a dylib

## Link notes

SDL's guarded `@available` expressions call clang's
`_availability_version_check` support routine. Mavericks does not provide it,
so the link explicitly uses clang22's pinned `librecaulk.a` with hidden
visibility. No Recaulk symbol becomes part of SDL3's public ABI. The
pkg-config file is relocatable (`SDL_RELOCATABLE`), so it names no build path
and works from the package or the standalone archive alike.

## Build and runtime verification

SDL is configured shared-only for x86_64 with both its deployment target and
SDK load-command version set to 10.9. Metal, Vulkan, SDL_GPU and external
libusb are disabled deliberately. `patches/camera.patch` and
`patches/dialog.patch` compile out SDL's macOS 10.13+ camera formats and
macOS 10.14, 10.15 and 11 branches against the 10.9 SDK, leaving the older
paths SDL already takes on old systems at run time. The compatibility gate
audits the linked dylib before packaging. Release CI installs the exact package
in a Mavericks VM, runs a Cocoa/CoreAudio/OpenGL/controller/tray smoke program
against the installed absolute dylib, which also opens and cancels a file
dialog and lists cameras through CoreMedia, and launches the updater
check-only. On a Mac with a camera, the same program captures a frame.
