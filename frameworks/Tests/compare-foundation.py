#!/usr/bin/env python3
"""Runs test-apps/scripts/foundation-probe.swift with FoundationAdditions and compares with what Apple's Foundation printed.
usage: Tests/compare-foundation.py <lib folder> [group]   -- prints the differences; fails if there are more than are known."""
import json, pathlib, subprocess, sys, tempfile
lib = pathlib.Path(sys.argv[1]).resolve(); root = pathlib.Path(__file__).resolve().parents[2]
known = {"componentsLocale": 2, "detector": 1, "list": 1, "measurement": 1, "relative": 4}   # Arabic marks, newer French, and brackets after an address
with tempfile.TemporaryDirectory() as folder:
    main = pathlib.Path(folder, "main.swift"); main.write_bytes((root / "test-apps/scripts/foundation-probe.swift").read_bytes())
    subprocess.run(["swiftc", "-swift-version", "5", "-suppress-warnings", str(main), str(lib / "shadow/FoundationShadow.swift"), "-Xfrontend", "-import-module", "-Xfrontend", "FoundationAdditions",
                    "-I", str(lib), "-L", str(lib), "-Xlinker", "-rpath", "-Xlinker", str(lib), "-o", folder + "/probe"], check=True)
    ours = json.loads(subprocess.run([folder + "/probe"], check=True, capture_output=True).stdout)
apple = json.loads((root / "test-apps/reference-data/foundation-probe.json").read_text())
failed = False
for group, cases in apple.items():
    wrong = [(name, text, ours.get(group, {}).get(name)) for name, text in cases.items() if text != ours.get(group, {}).get(name)]
    failed |= len(wrong) > known.get(group, 0)
    print(f"{group}: {len(cases) - len(wrong)} of {len(cases)} the same")
    if len(sys.argv) < 3 or sys.argv[2] == group:
        for name, text, got in wrong[:20]: print(f"  {name}: {got!r}, Apple has {text!r}")
sys.exit(failed)
