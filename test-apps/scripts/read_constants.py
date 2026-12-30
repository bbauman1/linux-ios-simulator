#!/usr/bin/env python3
"""Prints the values of the public constants of iOS frameworks: numbers, strings and raw values of enums.

    read_constants.py <names.json> <output.json> [--udid <booted simulator>]

names.json is {"Module": [["name", "Swift expression"], ...]}, made by our generator from the names that frameworks/ has.
Each module becomes small Swift programs, compiled for the simulator and run in it. Names that Apple's SDK doesn't have are
dropped by what the compiler says about their lines, and listed under "missing". Nothing on the Mac or in the simulator changes.
Takes some minutes; what is done is kept in <output.json>, so it can be run again after a stop.
"""
import concurrent.futures, json, os, re, subprocess, sys, tempfile

names = json.load(open(sys.argv[1]))
output = sys.argv[2]
udid = sys.argv[sys.argv.index("--udid") + 1] if "--udid" in sys.argv else "booted"
SIZE = 1200
HEAD = """import Foundation
import {module}
func show<T>(_ index: Int, _ value: @autoclosure () -> T) {{
  guard index >= first else {{ return }}
  let value = value(); let text = (try? JSONSerialization.data(withJSONObject: ["\\(type(of: value))", "\\(value)"])).map {{ String(decoding: $0, as: UTF8.self) }} ?? "[]"
  print("\\(index)\\t\\(text)"); fflush(stdout)
}}
let first = CommandLine.arguments.count > 1 ? Int(CommandLine.arguments[1])! : 0
"""


def run(command, seconds=300):
    try:
        return subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=seconds)
    except subprocess.TimeoutExpired as late:
        return subprocess.CompletedProcess(command, 1, late.stdout or b"", b"")


sdk = run(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-path"]).stdout.decode().strip()
version = os.environ.get("IOS") or run(["xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"]).stdout.decode().strip()
machine = os.uname().machine
print(f"iOS {version} on {machine}, simulator {udid}")


def part(module, items, folder):
    """The values and the missing names of some constants of one module."""
    left, source = list(range(len(items))), os.path.join(folder, "main.swift")
    program = os.path.join(folder, "program")
    for _ in range(12):
        lines = [f"show({i}, {items[i][1]})" for i in left]
        head = HEAD.format(module=module)
        with open(source, "w") as file:
            file.write(head + "\n".join(lines) + "\n")
        made = run(["xcrun", "swiftc", "-sdk", sdk, "-target", f"{machine}-apple-ios{version}-simulator", "-swift-version", "5",
                    "-suppress-warnings", "-Onone", "-Xfrontend", "-continue-building-after-errors", source, "-o", program])
        if made.returncode == 0:
            break
        text = made.stdout.decode(errors="replace")
        start = head.count("\n") + 1
        bad = {int(n) - start for n in re.findall(r"main\.swift:(\d+):\d+: error", text)}
        if any(n < 0 for n in bad) or not bad:
            return {}, [items[i][0] for i in left], text[-400:]
        left = [i for n, i in enumerate(left) if n not in bad]
        if not left:
            return {}, [name for name, _ in items], ""
    else:
        return {}, [name for name, _ in items], "still errors after 12 tries"
    values, first = {}, 0
    for _ in range(40):  # a constant that stops the program is left out, and the rest goes on
        out = run(["xcrun", "simctl", "spawn", udid, program, str(first)], 120).stdout.decode(errors="replace")
        for line in out.split("\n"):
            index, tab, rest = line.partition("\t")
            if tab and index.isdigit():
                try:
                    values[int(index)] = json.loads(rest)
                except ValueError:
                    pass
        later = [i for i in left if i > max(values, default=-1) and i >= first]
        if not later:
            break
        first = later[0] + 1
    gone = [name for i, (name, _) in enumerate(items) if i not in values]
    return {items[i][0]: value for i, value in values.items()}, gone, ""


done = json.load(open(output)) if os.path.exists(output) else {"iOS": version, "values": {}, "missing": {}, "problems": {}}
jobs = [(m, i, names[m][i:i + SIZE]) for m in names if m not in done["values"] for i in range(0, len(names[m]), SIZE)]
with tempfile.TemporaryDirectory() as root, concurrent.futures.ThreadPoolExecutor(4) as pool:
    def one(job):
        module, start, items = job
        folder = os.path.join(root, f"{module}-{start}")
        os.makedirs(folder)
        return module, part(module, items, folder)
    results = {}
    waiting = {m: sum(1 for j in jobs if j[0] == m) for m, _, _ in jobs}
    for finished in concurrent.futures.as_completed([pool.submit(one, job) for job in jobs]):
        module, (values, missing, problem) = finished.result()
        results.setdefault(module, ({}, [], []))
        results[module][0].update(values); results[module][1].extend(missing)
        if problem:
            results[module][2].append(problem)
        waiting[module] -= 1
        if waiting[module] == 0:
            done["values"][module], done["missing"][module], problems = results[module]
            if problems:
                done["problems"][module] = problems
            json.dump(done, open(output + ".new", "w"), indent=0, sort_keys=True)
            os.replace(output + ".new", output)
            print(f"{module}: {len(done['values'][module])} values, {len(done['missing'][module])} missing", flush=True)
