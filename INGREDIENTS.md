# Build ingredients

| Ingredient | Pinned in | Renovate | On a bump |
|---|---|---|---|
| SDL source and public headers | `UPSTREAM_VERSION`, `components/sdl/sha256` | stable `libsdl-org/SDL` GitHub releases | release `-mavericks.1` |
| MacOSX10.9 SDK, CMake modules, compatibility and packaging guards | `Mavergreen/shipyard@v1` | GitHub Actions tag | follows Shipyard |
| clang22 toolchain and `librecaulk.a` | `components/clang22/version` | Mavergreen/clang-22 releases | repackage |
| Sparkle updater | Shipyard | owned by Shipyard | follows Shipyard |

## Declared state

- upstream: UPSTREAM_VERSION
- clang22: components/clang22/version

## Conformance deviations

None.

## Link notes

SDL's guarded `@available` expressions call clang's
`_availability_version_check` support routine. Mavericks does not provide it,
so the link explicitly uses clang22's pinned `librecaulk.a` with hidden
visibility. No Recaulk symbol becomes part of SDL3's public ABI.
