#!/usr/bin/env python3
"""Build the test apps, run each flow.json in Apple's iOS Simulator, and save reference output.

Usage: scripts/capture.py [--device ios27|ios18|ipad27|ipad18] [--app SUBSTRING] [--no-build] [--shot NAME]... [--light] [--rtl | --landscape | --duo [--portrait]]

With --light, dark appearance is left out.

With --shot, only the scenarios that take one of the named shots run, and other captures are kept.

With --rtl, the apps run mirrored, as in a right-to-left language but untranslated, in light appearance and without clips.
The output goes to <app>/reference/<device>-rtl. Fixed positions are mirrored too. After a failed step the next shot is left out.

With --landscape, the apps with a flow-landscape.json run that flow on a simulator that is already turned on its side, in
light appearance and without clips. They are built apart, with a setting that lets them turn. Output: <device>-landscape.

With --duo, the apps with a flow-duo.json run it on a folding iPhone, which has to lie on its side, or upright with
--portrait. Its "hinge" steps need the command that the environment variable HINGE names: it is called with -d, the
simulator's id, --wait and the angle, and with "screenshot" and a path for a picture of the display in use.

The iPads run only the apps whose flow asks for them under "devices". With --device ipad18, an app without such a list runs too.

Each "shot" writes <app>/reference/<device>/<shot>-<light|dark>.png and a matching .json with the
accessibility tree: role, label, identifier, value, frame [x, y, w, h] in points, children.
<app>/reference/<device>/device.json records the device, iOS build, Xcode build and fixed settings.
"""
from concurrent.futures import ThreadPoolExecutor
import argparse, hashlib, json, os, pathlib, signal, subprocess, sys, time

ROOT = pathlib.Path(__file__).resolve().parent.parent
DEVICES = {
    "ios27": ("SimRef iPhone 17 iOS 27.2", "iphone17-ios27.2"),
    "ios18": ("SimRef iPhone 16 iOS 18.0", "iphone16-ios18.0"),
    "ipad27": ("SimRef iPad Pro 11 iOS 27.2", "ipadpro11-ios27.2"),
    "ipad18": ("SimRef iPad Pro 11 iOS 18.0", "ipadpro11-ios18.0"),
    "duo": ("SimRef iPhone Duo iOS 27.1", "iphoneduo-ios27.1"),
}
PHONES = ["ios27", "ios18"]

def run(*cmd, check=True):
    p = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    if check and p.returncode:
        sys.exit(f"FAILED: {' '.join(map(str, cmd))}\n{p.stdout[-3000:]}\n{p.stderr[-3000:]}")
    return p.stdout

def find_device(name):
    data = json.loads(run("xcrun", "simctl", "list", "-j"))
    for runtime_id, devices in data["devices"].items():
        for d in devices:
            if d["name"] == name:
                rt = next(r for r in data["runtimes"] if r["identifier"] == runtime_id)
                return d, rt
    sys.exit(f"No simulator named {name!r}; see README.md for the create commands")

def tree(node):
    """Map AXe's tree to the shared format in contracts: docs/plan.md, contract 6. Frames are screen points."""
    f, label = node["frame"], node["AXLabel"]
    role = node["type"][0].lower() + node["type"][1:]
    children = [tree(c) for c in node["children"]]
    if role == "slider" and (label or "").startswith(("Vertical scroll bar", "Horizontal scroll bar")): role = "scrollIndicator"
    if role == "scrollArea" or any(c["role"] == "scrollIndicator" for c in children): role = "scrollView"
    out = {"role": role, "label": label, "identifier": node["AXUniqueId"], "value": node["AXValue"],
           "frame": [round(f[k], 3) for k in ("x", "y", "width", "height")]}
    if not node["enabled"]: out["enabled"] = False
    out["children"] = children
    return out

class StepFailed(Exception): pass

RTL_ARGS = ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"]

class Runner:
    def __init__(self, udid, rtl=False, still=False, is27=False, folds=False): self.udid, self.clip, self.rtl, self.still, self.is27, self.folds = udid, None, rtl, still, is27, folds
    def sim(self, *a, check=True): return run("xcrun", "simctl", *a, check=check)
    def axe(self, *a): return run("axe", *a, "--udid", self.udid)

    def launch(self, bundle, args):
        self.bundle, self.args = bundle, args
        self.sim("launch", self.udid, bundle, "-AppleLanguages", "(en)", "-AppleLocale", "en_US", *(RTL_ARGS if self.rtl else []), *args)
        time.sleep(1.5)
        for _ in range(20):  # the first screen is ready once an element with an identifier exists
            if '"AXUniqueId" : "' in self.axe("describe-ui"): break
            time.sleep(0.3)
        frame = json.loads(self.axe("describe-ui"))[0]["frame"]
        self.width, self.size = frame["width"], [frame["width"], frame["height"]]

    def x(self, x): return self.width - x if self.rtl else x

    def shot(self, path):
        tmp, last, same = path.with_suffix(".tmp.png"), None, 0
        for _ in range(20):  # wait until three frames in a row are identical
            if self.folds: run(os.environ["HINGE"], "-d", self.udid, "screenshot", tmp)
            else: self.sim("io", self.udid, "screenshot", "--type=png", "--mask=ignored", tmp)
            digest = hashlib.sha256(tmp.read_bytes()).hexdigest()
            same = same + 1 if digest == last else 0
            if same == 2: break
            last = digest
            time.sleep(0.4)
        else:
            print(f"  WARNING: {path.name} never settled")
        tmp.rename(path)
        roots = [tree(n) for n in json.loads(self.axe("describe-ui"))]
        path.with_suffix(".json").write_text(json.dumps(roots[0], ensure_ascii=False, separators=(",", ":")) + "\n")

    def find(self, key, text):
        """The visible match for an identifier or label, preferring controls over plain text."""
        deadline = time.time() + 8
        while True:
            found = []
            def walk(n):
                f = n["frame"]
                # SwiftUI steppers put the row's label first: "Copies: 1, Increment".
                match = n[key] == text or (key == "AXLabel" and (n[key] or "").endswith(", " + text))
                if match and n["enabled"] and f["width"] > 0 and f["height"] > 0: found.append(n)
                for c in n["children"]: walk(c)
            for root in json.loads(self.axe("describe-ui")): walk(root)
            if found: break
            if time.time() > deadline: raise StepFailed(f"nothing on screen with {key} {text!r}")
            time.sleep(0.3)
        order = ["CheckBox", "Switch", "TextField", "SearchField", "Button", "RadioButton", "Tab"]
        return min(found, key=lambda n: order.index(n["type"]) if n["type"] in order else 99)

    def tap(self, key, text):
        n = self.find(key, text)
        f = n["frame"]
        # A SwiftUI toggle's frame is the whole row, but only the switch at its trailing end reacts. It misses some shorter taps.
        toggle = n["type"] in ("CheckBox", "Switch")
        x = f["x"] + ((32 if self.rtl else f["width"] - 32) if toggle else f["width"] / 2)
        self.axe("tap", "-x", round(x, 1), "-y", round(f["y"] + f["height"] / 2, 1),
                 *(["--tap-style", "physical", "--hold", 0.1] if toggle else ["--tap-style", "automatic"]))

    def stop_clip(self):
        clip, self.clip = self.clip, None
        if clip:
            clip.send_signal(signal.SIGINT)
            clip.communicate()

    def step(self, step, out, mode):
        kind, value = next(iter(step.items()))
        if kind == "tap": self.tap("AXUniqueId", value)
        elif kind == "tapLabel": self.tap("AXLabel", value)
        elif kind == "swipeLeft":  # a full swipe across a list row, which triggers its delete action
            f = self.find("AXUniqueId", value)["frame"]
            y = f["y"] + f["height"] / 2
            ends = [f["x"] + f["width"] - 30, f["x"] + 10] if not self.rtl else [f["x"] + 30, f["x"] + f["width"] - 10]
            self.axe("drag", "--start-x", ends[0], "--start-y", y, "--end-x", ends[1], "--end-y", y, "--duration", "0.8")
        elif kind == "longPress":
            f = self.find("AXUniqueId", value)["frame"]
            self.axe("tap", "-x", round(f["x"] + f["width"] / 2, 1), "-y", round(f["y"] + f["height"] / 2, 1), "--hold", 1)
        elif kind == "drag":
            (x0, y0, x1, y1), rest = value[:4], value[4] if len(value) > 4 else 0.2
            self.axe("drag", "--start-x", self.x(x0), "--start-y", y0, "--end-x", self.x(x1), "--end-y", y1, "--duration", "1", "--hold", rest)
        elif kind == "record":  # a clip of the steps up to "stopRecord"; light appearance only
            if mode == "light" and not self.still:
                path = out / f"{value}-light.mp4"
                self.clip = subprocess.Popen(["xcrun", "simctl", "io", self.udid, "recordVideo", "--codec=h264", "--mask=ignored",
                                              "--force", str(path)], stderr=subprocess.PIPE, text=True)
                while "Recording started" not in (line := self.clip.stderr.readline()):
                    if not line: raise StepFailed(f"recording {value} did not start")
        elif kind == "stopRecord": self.stop_clip()
        elif kind == "copyFile":  # a file the app wrote to its Documents folder; light appearance only
            if mode == "light":
                data = pathlib.Path(self.sim("get_app_container", self.udid, self.bundle, "data").strip())
                (out / value).write_bytes((data / "Documents" / value).read_bytes())
        elif kind == "tapAt":
            value = step.get("tapAt27", value) if self.is27 else value
            if value: self.axe("tap", "-x", self.x(value[0]), "-y", value[1])
        elif kind == "doubleTapAt":  # in one session, so that the second tap comes soon enough
            one = f"tap -x {self.x(value[0])} -y {value[1]}"
            self.axe("batch", "--step", one, "--step", "sleep 0.06", "--step", one)
        elif kind == "type": self.axe("type", value)
        elif kind == "keys":  # taps the on-screen keyboard, which "type" would hide
            for key in value: self.tap("AXLabel", {" ": "space", "\n": "return"}.get(key, key))
        elif kind == "swipe":
            x0, y0, x1, y1 = value
            self.axe("swipe", "--start-x", self.x(x0), "--start-y", y0, "--end-x", self.x(x1), "--end-y", y1, "--duration", "0.6")
        elif kind == "relaunch":  # keeps the app's saved data
            self.sim("terminate", self.udid, self.bundle)
            self.launch(self.bundle, self.args)
        elif kind == "wait": time.sleep(value)
        elif kind == "hinge": run(os.environ["HINGE"], "-d", self.udid, "--wait", value)
        elif kind == "shot":
            self.shot(out / f"{value}-{mode}.png"); print(f"  {out.name} {out.parent.parent.name} {value}-{mode}", flush=True)
            return
        else: sys.exit(f"Unknown step {step}")
        time.sleep(0.5)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", choices=DEVICES, action="append")
    ap.add_argument("--app", default="")
    ap.add_argument("--no-build", action="store_true")
    ap.add_argument("--shot", action="append", default=[])
    ap.add_argument("--light", action="store_true")
    turned = ap.add_mutually_exclusive_group()
    turned.add_argument("--rtl", action="store_true")
    turned.add_argument("--landscape", action="store_true")
    turned.add_argument("--ipad", action="store_true")
    turned.add_argument("--phone", action="store_true", help="flow-phone.json: pages of the iPad apps on the iPhones")
    turned.add_argument("--duo", action="store_true", help="flow-duo.json on a folding iPhone")
    ap.add_argument("--portrait", action="store_true")
    args = ap.parse_args()
    if args.duo and "HINGE" not in os.environ: sys.exit("HINGE has to name a command that folds the simulator")
    variant = "-portrait" if args.portrait else "-rtl" if args.rtl else "-landscape" if args.landscape else ""
    flow_name = "flow-landscape.json" if args.landscape else "flow-ipad.json" if args.ipad else "flow-phone.json" if args.phone else "flow-duo.json" if args.duo else "flow.json"
    builds = ROOT / "build" / "landscape" if args.landscape else ROOT / "build"
    turns = ["INFOPLIST_KEY_UISupportedInterfaceOrientations=UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft "
             "UIInterfaceOrientationLandscapeRight"] if args.landscape else []
    usual = ["ipad18", "ipad27"] if args.ipad else ["duo"] if args.duo else PHONES
    apps = [p.parent for p in sorted(ROOT.glob(f"*/{flow_name}")) if args.app in p.parent.name]
    if not args.no_build:
        def build(app):
            proj = next(app.glob("*.xcodeproj"))
            run("xcodebuild", "-project", proj, "-scheme", proj.stem, "-configuration", "Debug",
                "-destination", "generic/platform=iOS Simulator", "-derivedDataPath", builds / app.name,
                "ARCHS=arm64", *turns, "build", "-quiet")
            print("built", app.name, flush=True)
        with ThreadPoolExecutor(3) as pool: list(pool.map(build, apps))
    wanted = {k for a in apps for k in json.loads((a / flow_name).read_text()).get("devices", usual)}
    keys = args.device or [k for k in DEVICES if k in wanted]
    if len(keys) > 1:  # one process per simulator
        procs = [subprocess.Popen([sys.executable, __file__, "--no-build", "--app", args.app, "--device", k,
                                   *(a for s in args.shot for a in ("--shot", s)), *([f"-{variant}"] if variant else []), *(["--ipad"] if args.ipad else []), *(["--phone"] if args.phone else []), *(["--duo"] if args.duo else []), *(["--light"] if args.light else [])]) for k in keys]
        sys.exit(max(p.wait() for p in procs))
    failures = []
    for key in keys:
        name, folder = DEVICES[key]
        dev, rt = find_device(name)
        r = Runner(dev["udid"], args.rtl, bool(variant), "27" in key, key == "duo")
        folder += variant
        if dev["state"] != "Booted": r.sim("boot", r.udid)
        r.sim("bootstatus", r.udid, "-b")
        for line in r.sim("spawn", r.udid, "launchctl", "list").splitlines():
            if "UIKitApplication:dev.simref." in line:  # a running app would add a back link to the next app's status bar
                r.sim("terminate", r.udid, line.split("UIKitApplication:")[1].split("[")[0], check=False)
        r.sim("status_bar", r.udid, "override", "--time", "9:41", "--dataNetwork", "wifi", "--wifiBars", "3",
              "--cellularBars", "4", "--batteryState", "charged", "--batteryLevel", "100")
        r.sim("ui", r.udid, "content_size", "large")
        for app in apps:
            proj = next(app.glob("*.xcodeproj")).stem
            bundle = f"dev.simref.{proj}"
            product = builds / app.name / "Build/Products/Debug-iphonesimulator" / f"{proj}.app"
            flow, out = json.loads((app / flow_name).read_text()), app / "reference" / folder
            if key not in flow.get("devices", args.device or usual): continue
            out.mkdir(parents=True, exist_ok=True)
            scenarios = [s for s in flow["scenarios"] if key in s.get("devices", [key]) and (not args.shot or any(x.get("shot", x.get("record")) in args.shot for x in s["steps"]))]
            if not scenarios: continue
            if not args.shot and not args.ipad:  # an app with pages for the iPad has shots of both kinds
                for old in out.iterdir(): old.unlink()
            print(key, app.name, flush=True)
            for mode in ("light",) if variant or args.light else ("light", "dark"):
                r.sim("ui", r.udid, "appearance", mode)
                for scenario in scenarios:
                    r.sim("uninstall", r.udid, bundle, check=False)  # fresh state every time
                    r.sim("install", r.udid, product)
                    if args.duo: run(os.environ["HINGE"], "-d", r.udid, "--wait", 180)
                    r.launch(bundle, scenario.get("args", []))
                    if args.landscape and r.width < r.size[1]: sys.exit("The app is upright. Turn the simulator on its side first.")
                    try:
                        skip = False
                        for s in scenario["steps"]:
                            if skip:
                                skip = "shot" not in s
                                continue
                            try: r.step(s, out, mode)
                            except StepFailed as e:
                                failures.append(f"{key} {app.name} {mode}: {e}")
                                print("FAILED", failures[-1], flush=True)
                                if not variant: break
                                skip = True
                    finally: r.stop_clip()  # also when a command fails and ends the run
                    r.sim("terminate", r.udid, bundle, check=False)
            xcode = run("xcodebuild", "-version").split("\n")
            (out / "device.json").write_text(json.dumps({
                "device": dev["deviceTypeIdentifier"].split(".")[-1], "iOS": rt["version"], "iOSBuild": rt["buildversion"],
                "xcode": xcode[0], "xcodeBuild": xcode[1].split()[-1], "sizePoints": r.size, "scale": 2 if key.startswith("ipad") else 3,
                "locale": "en_US", **({"launchArguments": RTL_ARGS} if args.rtl else {}), "contentSize": "large",
                "statusBar": "9:41, wifi 3 bars, cellular 4 bars, battery 100% charged",
                "screenshotMask": "ignored (square corners)"}, indent=2) + "\n")
    if failures: sys.exit("\n".join(failures))

main()
