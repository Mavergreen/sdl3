#!/bin/sh
# platform: host-agnostic -- validates stable SDL releases and paired source checksum automation
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
PY="$(command -v python3 || command -v python)" || { echo "no python" >&2; exit 77; }
"$PY" - "$HERE/../.github/renovate.json" "$(tr -d ' \t\n' < "$HERE/../UPSTREAM_VERSION")" <<'PYEOF'
import json, re, sys
cfg = json.load(open(sys.argv[1]))
pinned = sys.argv[2]
major, minor, patch = (int(x) for x in pinned.split("."))
next_patch = "%d.%d.%d" % (major, minor, patch + 1)
ms = [m for m in cfg.get("customManagers", []) if m.get("depNameTemplate") == "libsdl-org/SDL"]
assert len(ms) == 1, "one libsdl-org/SDL manager"
m = ms[0]
assert m["managerFilePatterns"] == ["/^UPSTREAM_VERSION$/"]
assert m["datasourceTemplate"] == "github-releases"
rx = re.compile(m["extractVersionTemplate"].replace("(?<", "(?P<"))
def full(tag):
    r = rx.match(tag)
    return r and r.end() == len(tag) and r.group("version")
for tag, ver in [("release-" + pinned, pinned), ("release-4.0.0", "4.0.0")]:
    assert full(tag) == ver, tag
for tag in ["prerelease-" + next_patch, "release-" + next_patch + "-rc1", "release-%d.%d" % (major, minor), "preview-4.0.0"]:
    assert not full(tag), tag
rules = [r for r in cfg.get("packageRules", []) if "libsdl-org/SDL" in r.get("matchDepNames", [])]
assert len(rules) == 1, "one SDL package rule"
notes = " ".join(rules[0].get("prBodyNotes", []))
assert "components/sdl/sha256" in notes and "pins-bot.yml" in notes
cm = [m for m in cfg["customManagers"] if m.get("depNameTemplate") == "Mavergreen/clang-22"]
assert len(cm) == 1 and cm[0]["managerFilePatterns"] == ["/^components/clang22/version$/"]
sm = [m for m in cfg["customManagers"] if m.get("depNameTemplate") == "libsdl-org/sdl2-compat"]
assert len(sm) == 1 and sm[0]["managerFilePatterns"] == ["/^components/sdl2-compat/version$/"]
crx = re.compile(sm[0]["extractVersionTemplate"].replace("(?<", "(?P<"))
assert crx.match("release-2.32.74").group("version") == "2.32.74"
assert not crx.match("prerelease-2.33.0")
crules = [r for r in cfg["packageRules"] if "libsdl-org/sdl2-compat" in r.get("matchDepNames", [])]
assert len(crules) == 1 and "components/sdl2-compat/sha256" in " ".join(crules[0]["prBodyNotes"])
print("renovate OK")
PYEOF
