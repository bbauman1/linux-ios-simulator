#!/usr/bin/env python3
"""Save `xcodebuild -showBuildSettings -json` for every app (Debug, iOS Simulator, arm64) without personal details.

Replaced: $REPO (this repository), $HOME, $TMP (per-user temporary folders), user (account name, group and ids),
and $PATH, whose value is this Mac's own shell path.
"""
from concurrent.futures import ThreadPoolExecutor
import getpass, grp, json, os, pathlib, re, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "reference-data/build-settings"
USER, HOME = getpass.getuser(), str(pathlib.Path.home())
FIXED = {"PATH": "$PATH", "UID": "501", "GID": "20", "GROUP": "staff", "INSTALL_GROUP": "staff", "ALTERNATE_GROUP": "staff"}

def scrub(key, value):
    if key in FIXED: return FIXED[key]
    if not isinstance(value, str): return value
    value = value.replace(str(ROOT.parent), "$REPO").replace(HOME, "$HOME")
    value = re.sub(r"(/private)?/var/folders/[^/\s]+/[^/\s]+", "$TMP", value)
    return re.sub(rf"\b{re.escape(USER)}\b", "user", value)

def dump(app):
    proj = next(app.glob("*.xcodeproj"))
    text = subprocess.run(["xcodebuild", "-project", proj, "-scheme", proj.stem, "-configuration", "Debug",
                           "-destination", "generic/platform=iOS Simulator", "-derivedDataPath", ROOT / "build" / app.name,
                           "ARCHS=arm64", "-showBuildSettings", "-json"], capture_output=True, text=True, check=True).stdout
    data = json.loads(text)
    for target in data:
        target["buildSettings"] = {k: scrub(k, v) for k, v in sorted(target["buildSettings"].items())}
    (OUT / f"{app.name}.json").write_text(json.dumps(data, indent=1) + "\n")
    return app.name, len(data[0]["buildSettings"])

OUT.mkdir(parents=True, exist_ok=True)
with ThreadPoolExecutor(4) as pool:
    for name, count in pool.map(dump, sorted(p.parent for p in ROOT.glob("*/flow.json"))): print(name, count)
