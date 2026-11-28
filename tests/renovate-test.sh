#!/bin/sh
# platform: host-agnostic -- validates stable SDL releases and paired source checksum automation
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
PY="$(command -v python3 || command -v python)" || { echo "no python" >&2; exit 77; }
"$PY" - "$HERE/../.github/renovate.json" <<'PYEOF'
import json, re, sys
cfg = json.load(open(sys.argv[1]))
ms = [m for m in cfg.get("customManagers", []) if m.get("depNameTemplate") == "libsdl-org/SDL"]
assert len(ms) == 1, "one libsdl-org/SDL manager"
m = ms[0]
assert m["managerFilePatterns"] == ["/^UPSTREAM_VERSION$/"]
assert m["datasourceTemplate"] == "github-releases"
rx = re.compile(m["extractVersionTemplate"].replace("(?<", "(?P<"))
def full(tag):
    r = rx.match(tag)
    return r and r.end() == len(tag) and r.group("version")
for tag, ver in [("release-3.4.20", "3.4.20"), ("release-4.0.0", "4.0.0")]:
    assert full(tag) == ver, tag
for tag in ["prerelease-3.4.21", "release-3.4.21-rc1", "release-3.4", "preview-4.0.0"]:
    assert not full(tag), tag
rules = [r for r in cfg.get("packageRules", []) if "libsdl-org/SDL" in r.get("matchDepNames", [])]
assert len(rules) == 1, "one SDL package rule"
notes = " ".join(rules[0].get("prBodyNotes", []))
assert "components/sdl/sha256" in notes and "pins-bot.yml" in notes
cm = [m for m in cfg["customManagers"] if m.get("depNameTemplate") == "Mavergreen/clang-22"]
assert len(cm) == 1 and cm[0]["managerFilePatterns"] == ["/^components/clang22/version$/"]
print("renovate OK")
PYEOF
