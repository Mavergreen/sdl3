# Provenance

The product builds the official `SDL3-<version>.tar.gz` release archive from
`libsdl-org/SDL`. `components/sdl/sha256` pins and verifies the archive before
it is extracted. `patches/mavericks.patch` contains the complete difference
from pristine upstream source.

The initial Mavericks compatibility work was validated natively on Mac OS X
10.9.5 against SDL 3.4.18, then rebased to the first packaged upstream release.

The patch restores declarations present in later SDKs, removes unsupported
Objective-C lightweight generics at the old Foundation boundary, maps the
modern fullscreen style-mask spelling to Mavericks' equivalent, and avoids
subsystems whose first viable macOS implementation postdates 10.9. It applies
with zero fuzz to a freshly extracted, checksum-verified archive.

The resulting dylib is built against MacOSX10.9.sdk with the declared clang22
product. Its load commands, imports and absolute install name are audited by
Shipyard before packaging. SDL's `@available` checks use clang22's pinned
`librecaulk.a`; those support symbols are hidden and do not become SDL3 ABI.
The package copies the gated prefix byte for byte rather than rebuilding it.
