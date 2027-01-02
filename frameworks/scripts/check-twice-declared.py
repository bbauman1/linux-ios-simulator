#!/usr/bin/env python3
"""Finds public names of our modules that Swift's own Foundation declares too, with the same type. Code that uses such a name doesn't compile.
usage: check-twice-declared.py <folder with the built modules> [modules...]   (all modules, if none are named)"""
import glob, json, os, re, subprocess, sys, tempfile

# Whole types that replace Foundation's on purpose, because its own do nothing or too little. modules/shadow/FoundationShadow.swift says which one apps get.
REPLACED = {"FoundationAdditions": ["NSExpression", "NSComparisonPredicate", "PersonNameComponentsFormatter", "Measurement.FormatStyle"]}
# Marked as disfavored, which the compiler's list of names doesn't say: the words of a DateFormatter as Apple declares them, [String]! instead of [String].
REPLACED["FoundationAdditions"] += ["DateFormatter." + n for n in "amSymbol pmSymbol eraSymbols longEraSymbols".split()]
REPLACED["FoundationAdditions"] += [f"DateFormatter.{form[:1].lower() + form[1:]}Symbols" for kind in ("Month", "Weekday", "Quarter")
                                    for form in (kind, "Short" + kind, "VeryShort" + kind, "Standalone" + kind, "ShortStandalone" + kind, "VeryShortStandalone" + kind)]

lib, wanted = sys.argv[1], sys.argv[2:]
target = json.loads(subprocess.run(["swiftc", "-print-target-info"], capture_output=True, check=True).stdout)["target"]["triple"]

def names(module, folder):
    """{(path, declaration): is it marked as disfavored} of everything a module declares"""
    out = os.path.join(folder, module); os.makedirs(out)
    r = subprocess.run(["swift", "symbolgraph-extract", "-module-name", module, "-target", target, "-I", lib, "-I", lib + "/darwin/os", "-output-dir", out], capture_output=True, text=True)
    files = glob.glob(out + "/*.symbols.json")
    if r.returncode or not files: sys.exit(f"{module} can't be read: {r.stderr[-400:]}")
    found = {}
    for f in files:
        for s in json.load(open(f))["symbols"]:
            if s["accessLevel"] not in ("public", "open") or "::SYNTHESIZED::" in s["identifier"]["precise"]: continue
            text = "".join(p["spelling"] for p in s.get("declarationFragments", []))
            # Attributes and words that don't tell two declarations apart
            plain = re.sub(r"@\w+(\([^)]*\))?\s*|\b(nonisolated|convenience|final|class|static|open|public|override|required|mutating)\b\s*|\{[^}]*\}|= .*$|\bany ", "", text)
            # The names of parameters inside don't count, their labels do.
            plain = re.sub(r"(\w+) \w+:", r"\1:", plain)
            if any(a.get("isUnconditionallyUnavailable") for a in s.get("availability", [])): continue
            # Only functions can share a name.
            if s["kind"]["identifier"].split(".")[-1] not in ("init", "method", "func", "op", "subscript"): plain = ""
            found[(".".join(s["pathComponents"]), re.sub(r"\s+", "", plain))] = "@_disfavoredOverload" in text
    return found

with tempfile.TemporaryDirectory() as folder:
    theirs = {}
    for m in ("Foundation", "FoundationEssentials", "FoundationInternationalization"): theirs.update({k: m for k in names(m, folder)})
    if not wanted:
        wanted = sorted({os.path.basename(p).split(".")[0] for p in glob.glob(lib + "/*.swiftmodule")})
    twice = 0
    for m in wanted:
        for (path, text), disfavored in sorted(names(m, folder).items()):
            if (path, text) in theirs and not disfavored and not any(path == t or path.startswith(t + ".") for t in REPLACED.get(m, [])):
                twice += 1; print(f"{m}: {path} is in {theirs[(path, text)]} too")
    print(f"{len(wanted)} modules, {twice} names declared twice"); sys.exit(twice > 0)
