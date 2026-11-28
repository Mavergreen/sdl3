#!/bin/sh
# platform: macOS-only -- inspects the built Sparkle updater app
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
. "$HERE/helpers/assert.sh"
MAVERICKS_ROOT="$ROOT"; export MAVERICKS_ROOT
. "$ROOT/build/lib.sh"
APP="${1:-$(sdl_build_root)/updater/sdl3-updater.app}"
EXE="$APP/Contents/MacOS/sdl3-updater"
PLIST="$APP/Contents/Info.plist"
a_file_exists "the updater executable exists" "$EXE"
a_file_exists "the updater Info.plist exists" "$PLIST"
PB=/usr/libexec/PlistBuddy
a_eq dev.mavergreen.sdl3.updater "$($PB -c 'Print :CFBundleIdentifier' "$PLIST")" "the updater bundle ID derives from the product"
a_eq https://github.com/Mavergreen/sdl3/releases/latest/download/sdl3.xml "$($PB -c 'Print :SUFeedURL' "$PLIST")" "the updater feed derives from the registry"
a_eq "Mavericks SDL3" "$($PB -c 'Print :CFBundleName' "$PLIST")" "the updater names itself in the app-identity register"
a_done
