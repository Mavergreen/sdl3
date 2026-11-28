#!/bin/sh
# platform: host-agnostic -- checks that CI builds, tests, packages, signs, exercises and publishes SDL3
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail() { echo "FAIL: $*" >&2; exit 1; }
for f in conventions release reconcile repackage-on-ingredient-bump pins-bot; do
  [ -f "$ROOT/.github/workflows/$f.yml" ] || fail "missing $f.yml"
done
R="$ROOT/.github/workflows/release.yml"
for needle in 'sh build/build.sh' 'sh build/build-updater.sh' 'sh packaging/build-pkg.sh' \
  'run-repo-tests.sh' 'tests/smoke/build.sh' 'tests/on-target.sh' 'sign_and_appcast.sh' \
  '--product sdl3' 'dist/sdl3-$V.pkg' 'dist/sdl3.xml' 'publish-release.yml@v1' \
  'scan-for-key.yml@v1' 'mavericks-vm@v1' 'release-version.sh' 'check-release-version.sh'; do
  grep -q -- "$needle" "$R" || fail "release.yml lacks $needle"
done
grep -q 'needs: \[version-check, build, vm-test, scan\]' "$R" || fail "publish does not wait for version, VM acceptance and key scan"
grep -q 'components/clang22/version' "$ROOT/.github/workflows/repackage-on-ingredient-bump.yml" || fail "clang22 bump is not watched"
grep -q 'MAVERGREEN_CLANG22_CACHE=.*RUNNER_TEMP' "$R" || fail "Linux build does not keep clang22 in its SDK-wirable per-user cache"
grep -q 'aqua-session: true' "$R" || fail "Cocoa smoke test has no Mavericks Aqua session"
grep -q 'own-upstream-paths: UPSTREAM_VERSION' "$ROOT/.github/workflows/repackage-on-ingredient-bump.yml" || fail "upstream is not distinguished from repackage pins"
grep -q 'components/sdl/sha256' "$ROOT/.github/workflows/pins-bot.yml" || fail "pins bot does not commit SDL's checksum"
grep -q 'UPSTREAM_VERSION' "$ROOT/.github/workflows/pins-bot.yml" || fail "pins bot is not coupled to SDL's version"
echo "workflow OK"
