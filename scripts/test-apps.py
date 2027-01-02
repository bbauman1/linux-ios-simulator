#!/usr/bin/env python3
"""Builds the test apps from their Xcode projects, plays their scripts live with real touches, and
compares every shot with Apple's simulator: iOS 18.0, or iOS 27.2 for apps whose flow.json asks for it. Run it through `./tapsim test`.

usage: ./tapsim test [app ...] [--dark] [--write]

Screenshots and logs go to .sim/test/. --write puts the results into STATUS.md.
"""
import argparse, concurrent.futures, json, pathlib, re, shutil, statistics, subprocess, sys
from PIL import Image, ImageChops

root = pathlib.Path(__file__).resolve().parent.parent
sim = root / ".sim"
# By the names that flow.json uses under "devices": our device, whose look to use, and Apple's screenshots.
DEVICES = {"ios18": ("iphone-16", "18", "reference/iphone16-ios18.0"), "ios27": ("iphone-17", "27", "reference/iphone17-ios27.2"),
           "ipad18": ("ipad-pro-11", "18", "reference/ipadpro11-ios18.0"), "ipad27": ("ipad-pro-11", "27", "reference/ipadpro11-ios27.2")}

def difference(mine, theirs):
    """Percent of pixels that differ by more than 16 of 255, without the home indicator."""
    a, b = Image.open(mine).convert("RGB"), Image.open(theirs).convert("RGB")
    # A narrower window: Apple's picture has the gray desktop around it, and its corners are round.
    window = a.width < b.width and a.height == b.height
    if window: b = b.crop(((b.width - a.width) // 2, 0, (b.width + a.width) // 2, b.height))
    if a.size != b.size: return 100.0
    isPad = window or min(a.size) > 1400
    off = ImageChops.difference(a, b).convert("L").crop((0, 0, a.width, a.height - (20 * 2 if isPad else 34 * 3)))
    # Under Apple's clock there can be a link back to the app that was open before.
    if not isPad: off.paste(0, (0, 40 * 3, 130 * 3, 59 * 3))
    if window:
        for x in (0, a.width - 90):
            for y in (0, a.height - 90): off.paste(0, (x, y, x + 90, y + 90))
    counts = off.histogram()
    return sum(counts[17:]) / sum(counts) * 100

def test(app, scheme, sideways=False, pad=""):
    folder, out = root / "test-apps" / app, sim / "test" / (app + "-landscape" * sideways + pad)
    flow = folder / ("flow-landscape.json" if sideways else "flow-ipad.json" if pad else "flow.json")
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)
    build = [sim / "build/simbuild/release/simbuild", "build", folder, "--toolchain", sim / "toolchain.json", "-o", sim / "apps" / f"test-{app}"]
    result = subprocess.run(build, capture_output=True, text=True)
    (out / "build.log").write_text(result.stdout + result.stderr)
    if result.returncode:
        lines = (result.stdout + result.stderr).splitlines()
        errors = [l for l in lines if "error:" in l]
        # The compiler's own messages name a file and line, and say more than those of the tools around it.
        error = next((l for l in errors if re.search(r":\d+:\d+: ", l)), (errors or lines or ["no output"])[0])
        return "does not build", re.sub(r"^.*?error: ", "", error)[:110]
    build[1] = "run"
    names = json.loads(flow.read_text()).get("devices") or ["ios18"]
    if pad: names = [pad]
    device, ios, reference = DEVICES["ios18" if "ios18" in names else names[0]]
    play = [root / "viewer/bin/simview", "play", flow, "--out", out, "--device", device, "--ios", ios, *(["--dark"] if scheme == "dark" else []), *(["--landscape"] if sideways else []),
            "--", *build, "--data", "{home}/data", "--"]
    try:
        result = subprocess.run(play, capture_output=True, text=True, timeout=600)
    except subprocess.TimeoutExpired:
        return "stops", "The script did not finish in 10 minutes"
    (out / "play.log").write_text(result.stdout + result.stderr)
    if result.returncode: return "stops", (result.stderr.strip().splitlines() or ["no output"])[0][:160]
    shots = {p.stem: difference(out / p.name, p) for p in sorted((folder / (reference + "-landscape" * sideways)).glob(f"*-{scheme}.png")) if (out / p.name).exists()}
    if not shots: return "runs", "No Apple screenshots to compare with"
    worst = max(shots, key=shots.get)
    return "works", f"{statistics.median(shots.values()):.1f}% of pixels differ in the middle one of {len(shots)} shots, {shots[worst]:.1f}% in the worst ({worst})"

parser = argparse.ArgumentParser(prog="./tapsim test")
parser.add_argument("apps", nargs="*")
parser.add_argument("--dark", action="store_true")
parser.add_argument("--landscape", action="store_true", help="on its side, for the apps with a flow-landscape.json")
parser.add_argument("--ipad", choices=["18", "27"], help="on an iPad with the look of that iOS, for the apps with a flow-ipad.json")
parser.add_argument("--write", action="store_true")
options = parser.parse_args()
every = sorted(p.parent.name for p in (root / "test-apps").glob("*/flow-landscape.json" if options.landscape else "*/flow-ipad.json" if options.ipad else "*/flow.json"))
if (options.landscape or options.ipad) and options.write: sys.exit("STATUS.md is about iPhones held upright")
apps = [pathlib.Path(a).name for a in options.apps] or every
if unknown := set(apps) - set(every): sys.exit(f"Not a test app: {', '.join(sorted(unknown))}. Choose from {', '.join(every)}")

results = {}
with concurrent.futures.ThreadPoolExecutor(2) as pool:
    jobs = {pool.submit(test, app, "dark" if options.dark else "light", options.landscape, f"ipad{options.ipad}" if options.ipad else ""): app for app in apps}
    for job in concurrent.futures.as_completed(jobs):
        results[jobs[job]] = job.result()
        print(f"{jobs[job]}: {results[jobs[job]][0]}. {results[jobs[job]][1]}", flush=True)
if options.write:
    if set(apps) != set(every): sys.exit("--write needs a run of all apps")
    status = root / "STATUS.md"
    table = "\n".join(["| App | Result | Details |", "| --- | --- | --- |"]
                      + [f"| `{a}` | {results[a][0]} | {results[a][1].replace('|', '/')} |" for a in every])
    text = status.read_text()
    start, end = "<!-- results: written by ./tapsim test --write -->\n", "\n<!-- end of results -->"
    status.write_text(text[:text.index(start) + len(start)] + table + text[text.index(end):])
sys.exit(0 if all(r[0] in ("works", "runs") for r in results.values()) else 1)
