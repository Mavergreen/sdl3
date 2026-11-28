# Provenance

The product builds the official `SDL3-<version>.tar.gz` release archive from
`libsdl-org/SDL`. `components/sdl/sha256` pins and verifies the archive before
it is extracted. `patches/mavericks.patch` contains the complete difference
from pristine upstream source.

The initial Mavericks compatibility work was validated natively on Mac OS X
10.9.5 against SDL 3.4.18, then rebased to the first packaged upstream release.
