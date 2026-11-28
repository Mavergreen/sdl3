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

- no-standalone:sdl3: the shared library keeps its installed identity for downstream packages, so only the package can satisfy its load path

## Link notes

SDL's guarded `@available` expressions call clang's
`_availability_version_check` support routine. Mavericks does not provide it,
so the link explicitly uses clang22's pinned `librecaulk.a` with hidden
visibility. No Recaulk symbol becomes part of SDL3's public ABI.

## Build and runtime verification

SDL is configured shared-only for x86_64 with both its deployment target and
SDK load-command version set to 10.9. Camera, native dialogs, Metal, Vulkan,
SDL_GPU and external libusb are disabled deliberately. The compatibility gate
audits the linked dylib before packaging. Release CI installs the exact package
in a Mavericks VM, runs a Cocoa/CoreAudio/OpenGL/controller/tray smoke program
against the installed absolute dylib, and launches the updater check-only.
