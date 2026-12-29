#!/usr/bin/env python3
"""Copies OpenCombine (MIT) into Sources/Combine as one module named Combine.
usage: scripts/import-opencombine.py <checkout of https://github.com/OpenCombine/OpenCombine>
Documentation comments are left out, and so are the C++ helpers: Sources/Combine/Locks.swift takes their place."""
import pathlib, re, shutil, sys
source, target = pathlib.Path(sys.argv[1]), pathlib.Path(__file__).resolve().parent.parent / "Sources/Combine"
for part, folder in (("OpenCombine", "Core"), ("OpenCombineDispatch", "Dispatch"), ("OpenCombineFoundation", "Foundation")):
    shutil.rmtree(target / folder, ignore_errors=True)
    for file in sorted((source / "Sources" / part).rglob("*.swift")):
        if file.name == "Locking.swift" or (folder == "Foundation" and file.name == "Violations.swift"): continue
        text = file.read_text()
        text = re.sub(r"^#if canImport\(COpenCombineHelpers\)\nimport COpenCombineHelpers\n#endif\n", "", text, flags=re.M)
        text = re.sub(r"^import OpenCombine\n", "", text, flags=re.M)
        text = re.sub(r"^[ \t]*///.*\n", "", text, flags=re.M)
        text = text.replace("#if !canImport(Combine)", "#if true").replace("OpenCombine.", "Combine.")
        text = text.replace("options ?? .init()", "options ?? SchedulerOptions()")
        # Only Apple's systems need Core Foundation, and frameworks/ has a small module of that name.
        text = text.replace("canImport(CoreFoundation)", "canImport(Darwin)")
        name = file.name if folder == "Core" else folder + "+" + file.name
        out = target / folder / file.relative_to(source / "Sources" / part).parent / name
        out.parent.mkdir(parents=True, exist_ok=True); out.write_text(text)
shutil.copy(source / "LICENSE", target / "LICENSE-OpenCombine")
