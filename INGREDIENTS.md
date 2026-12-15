# Build ingredients

| Ingredient | Pinned in | Renovate | On a bump |
|---|---|---|---|
| SDL source and public headers (own upstream) | `UPSTREAM_VERSION`, official asset digest in `components/sdl/sha256` | stable `libsdl-org/SDL` GitHub releases; pins bot writes the digest | release `-mavericks.1` |
| sdl2-compat source (SDL2's API over this SDL3) | `components/sdl2-compat/version`, official asset digest in `components/sdl2-compat/sha256` | stable `libsdl-org/sdl2-compat` GitHub releases; pins bot writes the digest | packaging-only release |
| MacOSX10.9 SDK, CMake modules, compatibility and packaging guards | `Mavergreen/shipyard@v1` | GitHub Actions tag | follows Shipyard; no local pin moves |
| clang22 toolchain and hidden `librecaulk.a` support | `components/clang22/version` | `Mavergreen/clang-22` releases | packaging-only release because shipped bytes can change |
| Recaulk SDK view (`recaulk-materialize` and its recipes) and Objective-C providers (`librecaulk-objc.a`) | `components/recaulk/version` | `Mavergreen/recaulk` releases, through Shipyard's shared preset | packaging-only release because shipped bytes can change |
| Sparkle 1 updater framework | Shipyard's verified framework fetcher | owned by Shipyard | follows Shipyard |

## Versioning

- port

## Declared state

- upstream: UPSTREAM_VERSION
- clang22: components/clang22/version
- sdl2-compat: components/sdl2-compat/version
- recaulk: components/recaulk/version

## Trust

- trust: none: library; no TLS

## Conformance deviations

- standalone-install-name:*/sdl3/lib/libSDL3.0.dylib: programs link SDL3 by its installed path, so an update to the sdl3 product reaches them without a rebuild
- standalone-install-name:*/sdl3/lib/libSDL2-2.0.0.dylib: SDL2 programs link sdl2-compat by its installed path, so an update to the sdl3 product reaches them without a rebuild
- hidden-recaulk: the dylib links librecaulk.a with -hidden-l under --no-default-config, because clang.cfg links it plainly and a shared library would then export Recaulk symbols as part of SDL3's ABI; exit: clang22's clang.cfg links Recaulk hidden when the output is a dylib

## Link notes

SDL's guarded `@available` expressions call clang's
`_availability_version_check` support routine. Mavericks does not provide it,
so the link explicitly uses clang22's pinned `librecaulk.a` with hidden
visibility. No Recaulk symbol becomes part of SDL3's public ABI. The
pkg-config file is relocatable (`SDL_RELOCATABLE`), so it names no build path
and works from the package or the standalone archive alike.

A library's exported CMake soname says how the library is really loaded, so
consumers inherit no rpath they don't use. SDL3 and sdl2-compat load by their
absolute installed paths, but CMake exports them as `@rpath/...`, and CMake
then gives every consumer an rpath to wherever it found them: a build-machine
path in a shipped binary. So `build/build.sh` rewrites the exported sonames to
`${_IMPORT_PREFIX}/lib/...`, which names no install prefix and keeps the
standalone archive relocatable, and turns off SDL's pkg-config rpath
(`SDL_RPATH=OFF`). A consumer still records the dylib's real install name.
Away from the pkg prefix the exported soname is a placeholder, so
`tests/dylib-shape-test.sh` holds its basename to the dylib's install name.

sdl2-compat is SDL's own SDL2 API layer, which loads SDL3 at run time. It is
built against this SDL3 and installed beside it as
`/usr/local/mavergreen/sdl3/lib/libSDL2-2.0.0.dylib`, so SDL2 programs get this
product's Mavericks fixes and updates. `patches-sdl2-compat/mavericks.patch`
makes it load the `libSDL3.0.dylib` in its own directory first, because 10.9's
`dlopen` does not expand the `@loader_path` upstream tries. Its `sdl2.pc`,
`sdl2-compat.pc` and `sdl2-config` are made relocatable after install, and its
`SDL2main` stub and `SDL2_test` helper are left out like SDL3's static
libraries.

## SDK view

SDL's Apple-platform sources use names the 10.9 SDK lacks: AppKit's
(`NSEventType*`, `NSWindowStyleMask*`, `NSControlStateValue*`, `NSAlertStyle*`,
`NSPointingDeviceType*`, `NSEventButtonMask*`, `NSEventSubtype*`,
`NSPasteboardType`, `NSTouchTypeDirect`, `NSMenuItem.enabled`,
`NSEvent.enteringProximity`, `NSWindow.contentLayoutRect`, `NSAppearance.name`),
Foundation's (`NSArray<...>`, `containsString:`), CoreAudio's (`kAudioChannelLayoutTag_WAVE_6_1` and `_7_1`) and
IOKit's (`kIOHIDTransport*Value`). They come from Recaulk, not from this repo's
patch: `build/sdk-view.sh` runs the pinned Recaulk's `recaulk-materialize` over
the pinned SDK with the recipes listed there, and the C and Objective-C sources
compile through its `-ivfsoverlay`. The recipes declare the newer names with
10.9's values, so code that uses only names compiles to the same instructions.

Five Objective-C methods SDL calls are not on 10.9 at all:
`+[NSTimer timerWithTimeInterval:repeats:block:]`, `-[NSStatusItem button]`,
`-[NSApplication enumerateWindowsWithOptions:usingBlock:]`, `-[NSTouch type]`
and `-[NSApplication effectiveAppearance]`. Recaulk's providers add them when SDL3 loads, only where the
running macOS lacks them. `build/build.sh` defines each group's
`RECAULK_OBJC_PROVIDER_<group>` (`timer`, `status_item`, `application_windows`,
`touch`, `appearance`), roots it with `-Wl,-u,___recaulk_objc_activate_<group>`, and links
`librecaulk-objc.a` hidden, so no Recaulk symbol joins SDL3's ABI. The archive
pins the dylib that links it, so the methods stay valid if a program unloads
SDL3. The smoke test checks on the running Mac that all five methods exist.
A name or method SDL needs that Recaulk lacks goes to Recaulk, not into this
repo's patch.

## Build and runtime verification

SDL is configured shared-only for x86_64 with both its deployment target and
SDK load-command version set to 10.9. Metal, Vulkan, SDL_GPU and external
libusb are disabled deliberately. `patches/camera.patch` and
`patches/dialog.patch` compile out SDL's macOS 10.13+ camera formats and
macOS 10.14, 10.15 and 11 branches against the 10.9 SDK, leaving the older
paths SDL already takes on old systems at run time. `patches/vsync.patch` makes
OpenGL vsync the driver's hardware swap interval while a window is on screen,
which flips on the vblank instead of a few milliseconds after it (the late flip
tears on some drivers, such as NVIDIA's web driver on 10.9); minimized, hidden
or covered, the display link still paces the loop so it does not spin. It
follows Wowfunhappy's SDL2 fix. The build exports `SOURCE_DATE_EPOCH` (Shipyard's
`source-date-epoch.sh`, the commit time), which clang uses for `__DATE__` and
`__TIME__`: sdl2-compat stamps both into its version string, so without it two
builds of one commit differ. The compatibility gate
audits the linked dylib before packaging. Release CI installs the exact package
in a Mavericks VM, runs a Cocoa/CoreAudio/OpenGL/controller/tray smoke program
against the installed absolute dylib, which also opens and cancels a file
dialog and lists cameras through CoreMedia, and launches the updater
check-only. On a Mac with a camera, the same program captures a frame. An SDL2
smoke program then runs through the installed sdl2-compat.
