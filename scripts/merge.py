#!/usr/bin/env python3
"""Merges the current branch into main, after testing it together with the latest main.

usage: scripts/merge.sh "<title>" <file with the description>    waits until the branch is merged or refused
       scripts/merge.sh --queue                                  shows what is waiting and what is being tested
       scripts/merge.sh --work                                   tests for others until nothing waits
       scripts/merge.sh --first <branch or number>               moves a branch to the front
       scripts/merge.sh --remove <branch or number>              takes your own branch out of the queue
       scripts/merge.sh --hold <minutes up to 90> "<why>"        nothing lands for that long, tests go on. 0 minutes ends it.
                                                                 For a release that should start from the commit that was tested

Several people merge at the same time, and a test takes minutes. So branches wait in a queue, and every
machine that waits also tests, in a checkout of its own (.sim/merge), so you can go on working in yours:
1. A check: main with one branch, each on another machine. One that fails is refused and holds up nobody.
2. A train: main with all that passed their check, in a fixed order. Other machines test shorter and longer trains with
   the same start, so when one fails, the shorter ones have landed already or show which branch is at fault.
Main only gets what a train or a lone check has tested: see land(). The pull request is opened just before that, as a
record, and is merged seconds later. So nothing is open on GitHub while a branch waits, or after it was refused.
The queue is the file queue.json on the branch merge-queue.
If this command is stopped, the branch stays in the queue. Run it again to go on waiting.
"""
import contextlib, fcntl, json, os, pathlib, re, shutil, signal, subprocess, sys, tempfile, threading, time, uuid

ROOT = pathlib.Path(os.environ.get("MERGE_ROOT") or pathlib.Path(__file__).resolve().parent.parent)
TREE = ROOT / ".sim/merge"
QUEUE = "merge-queue"
QUICK_APPS = ("swift-2048", "clean-architecture", "ai-chat", "swiftui-kit", "packages")  # of outside-apps.txt
# Only built in a branch's own check, because they take 30 to 100 seconds each. The many packages of Ice Cubes have types with the names of
# Apple's. In the other two, classes of Foundation and Combine fulfil protocols of a package.
LARGE_APPS = ("icecubes", "GRDB.swift", "kingfisher")
POLL, BEAT, DEAD = 20, 90, 300  # seconds
LONGEST, TRAINS = 12, 4  # branches in a train, trains at the same time
OWN = 1_000_000  # Numbers from here on are the queue's own. Smaller ones are of pull requests that were open before.
NEWER = "a newer version"  # Versions of this script from before 2026-12-30 20:00Z can't land branches without a pull request. While they see a test by this name they only do checks
ME = uuid.uuid4().hex[:8]


class Refused(Exception): pass
class Lost(Exception): """The test has become pointless, or this machine was silent for too long and others went on without it."""
class Full(Exception): """This machine's disk is full, which says nothing about the branches. They go on waiting."""

class Stopped(Exception): """Something outside the test stopped it, such as a machine that ran out of memory. The branches go back in line."""


def call(command, **more):
    """Runs a short command. One that hangs, as a connection sometimes does, counts as failed."""
    try: return subprocess.run(command, capture_output=True, text=True, timeout=150, **more)
    except subprocess.TimeoutExpired: return subprocess.CompletedProcess(command, 124, "", "no answer in 150 seconds")

def git(*args, cwd=ROOT, check=True, **more):
    result = call(["git", *map(str, args)], cwd=cwd, **more)
    if check and result.returncode: raise RuntimeError(f"git {args[0]} failed: {result.stderr.strip()[-600:]}")
    return result.stdout.strip() if check else result

def online(*args):
    """A git command that needs the network, tried a few times."""
    for wait in (2, 5, 15, 0):
        result = git(*args, check=False)
        if not result.returncode: return result.stdout.strip()
        time.sleep(wait)
    raise RuntimeError(f"git {args[0]} failed: {result.stderr.strip()[-600:]}")

def fetch(*refs): online("fetch", "-q", "origin", *refs)

def github(path, method="GET", **fields):
    command = ["gh", "api", "-X", method, f"repos/{repo}/{path}"]
    for key, value in fields.items(): command += ["-f", f"{key}={value}"]
    result = call(command)
    if result.returncode: raise RuntimeError(f"GitHub refused {path}: {(result.stdout + result.stderr).strip()[-500:]}")
    return json.loads(result.stdout or "null")

def say(text): print(time.strftime("%H:%M:%S"), text, flush=True)


# The queue. A change is a commit on top of the last one, and GitHub refuses the push if somebody else was faster.

def read():
    """The queue and the commit it was read from."""
    if online("ls-remote", "origin", f"refs/heads/{QUEUE}") == "": return {"waiting": [], "refused": {}}, None
    fetch(f"+refs/heads/{QUEUE}:refs/remotes/origin/{QUEUE}")
    commit = git("rev-parse", f"refs/remotes/origin/{QUEUE}")
    return json.loads(git("show", f"{commit}:queue.json")), commit

changing = threading.Lock()
def change(edit):
    """Applies `edit` to the newest queue until the result is stored. It returns False to leave the queue as it is."""
    with changing:
        for attempt in range(40):
            queue, parent = read()
            if edit(queue) is False: return queue
            blob = git("hash-object", "-w", "--stdin", input=json.dumps(queue, indent=1))
            tree = git("mktree", input=f"100644 blob {blob}\tqueue.json\n")
            commit = git("commit-tree", tree, "-m", "Update the merge queue", *(["-p", parent] if parent else []))
            result = git("push", "-q", "origin", f"{commit}:refs/heads/{QUEUE}", check=False)
            if not result.returncode: return queue
            error = result.stderr.strip()
            time.sleep(1 + attempt % 5)
        raise RuntimeError(f"The queue can't be changed: {error[-600:]}")

def was_stopped(output):
    """Whether a step of the test was killed, and didn't fail by itself."""
    return bool(re.search(r"^(\S+: line \d+: +\d+ )?(Terminated|Killed)\b|\bended with status -(9|15)\b|\bterminated\((9|15)\)", output, re.M))

def number(entry):
    """Of its pull request, if there is one yet."""
    return entry["pr"] if entry["pr"] < OWN else entry.get("pull")
def label(entry): return f"#{number(entry)}" if number(entry) else entry["branch"]
def names(entries): return ", ".join(map(label, entries))
def names_of(queue, prs):
    waiting = {e["pr"]: e for e in queue["waiting"]}
    return ", ".join(label(waiting[pr]) if pr in waiting else f"#{pr}" if pr < OWN else "one that is gone" for pr in prs)


# Testing

def parts(files):
    """Which parts these files belong to. Folders that are built into one module count as one part."""
    found = set()
    for file in files:
        top = file.split("/")[0]
        if file.endswith(".md") or file.startswith(("test-apps/", "docs/", "viewer/test/", "LICENSE", "THIRD_PARTY")): continue
        found.add({"uikit-bridge": "uikit", "objc-frameworks": "rendering", "scripts": "setup", "contracts": "setup",
                   "tapsim": "setup", "sim": "setup", "install.sh": "setup"}.get(top, top))
    return found

def changed(a, b): return git("diff", "--name-only", a, b).splitlines()

def merge_lists():
    """Lets git merge tables and lists with merge-lists.py in all checkouts of this clone, also when somebody merges by hand."""
    script = git("show", "origin/main:scripts/merge-lists.py", check=False)
    if script.returncode: return
    place = pathlib.Path(git("rev-parse", "--path-format=absolute", "--git-common-dir")) / "merge-lists.py"
    place.write_text(script.stdout)
    git("config", "merge.lists.name", "tables and lists")
    git("config", "merge.lists.driver", f"python3 -I '{place}' %O %A %B")

def prepare_tree():
    """A checkout for tests. The first time, it starts with the downloads of this one, which don't depend on where they are."""
    merge_lists()
    git("worktree", "prune")
    # Git may have forgotten it, for example when .sim was copied from another checkout.
    if (TREE / ".git").exists() and git("rev-parse", "HEAD", cwd=TREE, check=False).returncode == 0: return
    shutil.rmtree(TREE, ignore_errors=True)
    git("worktree", "add", "-q", "--detach", TREE, "origin/main")
    (TREE / ".sim/stamps").mkdir(parents=True)
    for folder in ("swift", "skia"):
        if (ROOT / ".sim" / folder).exists(): subprocess.run(["cp", "-al", ROOT / ".sim" / folder, TREE / ".sim" / folder], check=True)
    if (ROOT / ".sim/stamps/swift").exists(): shutil.copy(ROOT / ".sim/stamps/swift", TREE / ".sim/stamps/swift")

def join(entry):
    """Merges an entry into the test checkout."""
    if git("merge-base", "--is-ancestor", entry["sha"], "HEAD", cwd=TREE, check=False).returncode == 0: return True
    fetch(entry["sha"])
    what = f"pull request #{number(entry)} from {repo.split('/')[0]}/{entry['branch']}" if number(entry) else f"branch {entry['branch']}"
    message = f"Merge {what}\n\n{entry['title']}"
    author, mail = git("log", "-1", "--format=%an%n%ae", entry["sha"]).split("\n")
    # With the same names and time, every machine gets the same commit for the same merge.
    date = f"{int(entry['since'])} +0000"
    who = {**os.environ, "GIT_AUTHOR_DATE": date, "GIT_COMMITTER_DATE": date, "GIT_AUTHOR_NAME": author, "GIT_AUTHOR_EMAIL": mail, "GIT_COMMITTER_NAME": author, "GIT_COMMITTER_EMAIL": mail}
    if git("merge", "-q", "--no-ff", "-m", message, entry["sha"], cwd=TREE, check=False, env=who).returncode == 0: return True
    entry["clash"] = git("diff", "--name-only", "--diff-filter=U", cwd=TREE, check=False).stdout.split()
    git("merge", "--abort", cwd=TREE, check=False)
    return False

def build(entries):
    """Checks out the newest main with these entries. Returns main's commit, those that are in, and those that conflict."""
    fetch("main")
    base = git("rev-parse", "origin/main")
    git("checkout", "-q", "-f", "--detach", base, cwd=TREE)
    joined, clashing = [], []
    for entry in entries: (joined if join(entry) else clashing).append(entry)
    return base, joined, clashing

def at_odds(a, b):
    """Whether two commits conflict. Run in the test checkout, because git takes its rules for lists from there."""
    return git("merge-tree", "--write-tree", "--name-only", a, b, cwd=TREE, check=False).returncode == 1

def make_way(entries):
    """Who of a train has to wait, because an earlier one in the line that isn't in the train conflicts with it.
    Without this, one that touches much and takes long to check finds a new conflict with main each time."""
    ours, result = {e["pr"] for e in entries}, []
    waiting = read()[0]["waiting"]
    last = max((n for n, e in enumerate(waiting) if e["pr"] in ours), default=0)
    earlier = {}
    for n, other in enumerate(waiting[:last]):
        if other["pr"] in ours: continue
        with contextlib.suppress(RuntimeError):
            fetch(other["sha"])
            # One that conflicts with main has to be changed first, so nobody waits for it.
            if not at_odds("origin/main", other["sha"]): earlier[n] = other
    place = {e["pr"]: n for n, e in enumerate(waiting)}
    for entry in entries:
        with contextlib.suppress(RuntimeError):
            if earlier: fetch(entry["sha"])
            before = next((o for n, o in earlier.items() if n < place.get(entry["pr"], 0) and at_odds(o["sha"], entry["sha"])), None)
            if before: result.append([entry["pr"], entry["sha"], before["pr"], before["sha"]])
    return result

running = set()
def run(*command, fine=(0,), log=".sim/merge.log"):
    """Runs a step of the test. Returns the end of its output if it fails."""
    # Made for a test and thrown away, so the modules need no optimizing, which takes most of the time.
    # Settings such as SIMFRAMEWORKS_DIR, left over in the shell, would lead the test to libraries of another build.
    environment = {**{k: v for k, v in os.environ.items() if not k.startswith("SIM")}, "SIM_QUICK_BUILD": "1"}
    with open(ROOT / log, "a+") as log:
        start = log.seek(0, os.SEEK_END)
        step = subprocess.Popen(command, cwd=TREE, stdout=log, stderr=subprocess.STDOUT, env=environment, start_new_session=True)
        running.add(step)
        try: status = step.wait()
        finally: stop_running(step)
        log.seek(start)
        if status in fine: return None
        output, ending = log.read()[-3500:].strip(), f"{command[0]} ended with status {status}"
        # What a step wrote before it was killed doesn't say that it was: see was_stopped().
        return f"{output}\n{ending}" if output and status < 0 else output or f"{ending} and no output"

def stop_running(*steps):
    """Stops these steps, or all."""
    for step in steps or list(running):
        if step.poll() is None:
            with contextlib.suppress(ProcessLookupError): os.killpg(step.pid, signal.SIGKILL)
        running.discard(step)

@contextlib.contextmanager
def beside(*command, **more):
    """Runs a step beside others. Gives a function that waits for its result. When the others are done with an error, it is stopped."""
    result = []
    thread = threading.Thread(target=lambda: result.append(run(*command, **more)), daemon=True)
    before = set(running); thread.start()
    def wait(): thread.join(); return result[0] if result else f"{command[0]} could not be started"
    try: yield wait
    finally:
        while thread.is_alive():
            for step in running - before: stop_running(step)
            thread.join(0.2)

def check_room(gigabytes, output=""):
    free = shutil.disk_usage(TREE).free / 1e9
    if free < gigabytes or "No space left on device" in output:
        raise Full(f"this machine's disk is full ({free:.1f} GB free, a test needs up to 9). The branch stays in the queue. Free some space and run this again")

def match_swift():
    """Takes away the test checkout's Swift if the version to test needs another one. A test of a branch with a newer Swift leaves that behind."""
    wanted = re.search(r"Swift (\d+(?:\.\d+)+) toolchain", (TREE / "scripts/fetch-swift.py").read_text())
    compiler = TREE / ".sim/swift/usr/bin/swiftc"
    if not wanted or not compiler.exists(): return
    found = subprocess.run([compiler, "--version"], capture_output=True, text=True)
    if f"Swift version {wanted[1]} " in found.stdout + found.stderr: return
    shutil.rmtree(TREE / ".sim/swift", ignore_errors=True)
    (TREE / ".sim/stamps/swift").unlink(missing_ok=True)

def test(changed_parts, alone=False, files=()):
    # A first build here makes about 6 GB, later ones replace it.
    check_room(3 if (TREE / ".sim/stamps").exists() else 9)
    git("clean", "-fdq", cwd=TREE)
    match_swift()
    error = run("./tapsim", "setup")
    if error: return error
    # Steps that don't need the others' results can go here, beside the apps: another command in this folder with a log of its own.
    # This one shows shared code that only stock Swift can build. Status 2 means that the compiler couldn't be fetched.
    objc = TREE / "scripts/check-objc-compiler.sh"
    needed = objc.exists() and changed_parts & {"frameworks", "compiler", "xcode-build", "setup", "uikit", "uikit-bridge", "swiftui"}
    needed = needed or objc.exists() and any(f.startswith("objc-frameworks/") for f in files)
    # Compiled there too, with what imports them
    frameworks = sorted({f.split("/")[2] for f in files if f.startswith("frameworks/Sources/") and f.count("/") > 2})
    with beside(*(["env", "CHECK_FRAMEWORKS=" + " ".join(frameworks), str(objc)] if needed else ["true"]), fine=(0, 2), log=".sim/merge-objc.log") as objc_result:
        return test_apps(changed_parts, alone) or objc_result()

def test_apps(changed_parts, alone):
    error = None
    if changed_parts & {"swiftui", "rendering", "symbols"}:
        # The package also builds without frameworks/, with types of its own, which setup doesn't show.
        error = run("env", f"PATH={TREE}/.sim/swift/usr/bin:{os.environ['PATH']}", f"SIMRENDER_DIR={TREE}/.sim/render", f"SIMSYMBOLS_DIR={TREE}/.sim/symbols",
                    "swift", "build", "--package-path", "swiftui", "--scratch-path", ".sim/build/swiftui-package")
    # The small programs that test UIKit and the frameworks from Swift. Left out are the ones that need a web browser or play video.
    slow = {"web", "video", "movies", "system-pages", "signin"}
    names = sorted(f.stem for f in (TREE / "uikit-bridge/Tests").glob("*.swift") if f.stem not in slow)
    sim = TREE / ".sim"
    error = error or run("./tapsim", "test", "01-hello-uikit", "03-contacts-swiftui", "26-saving-swiftui", "26-saving-uikit")
    error = error or run("env", "RETRY=1", f"SWIFT_USR={sim}/swift/usr", f"GNUSTEP={sim}/gnustep", f"RENDERING={sim}/render", f"SYMBOLS={sim}/symbols",
                         "uikit-bridge/scripts/test.sh", ".sim/build/uikit", *names)
    if error or not changed_parts - {"viewer"}: return error
    # Quick open source apps, which use names that the test apps don't. Status 3 means that no app could be downloaded.
    return run("env", "TAPSIM=./tapsim", "OUTSIDE_APPS=.sim/outside-apps", "bash", "-c", 'scripts/try-outside-apps.sh "$@" || [ $? = 3 ]', "apps", *QUICK_APPS, *(LARGE_APPS if alone else ()))


# What to test next. These functions only look at the queue, and run inside change().
#   waiting: pr (its number here, see OWN), branch, sha, title, body, since; pull: its pull request, once that is open; ok: the sha that passed its check; on: with which main
#   runs:    what is being tested: by, kind (check or train), prs, shas, since, beat
#   failed:  trains that failed: prs, shas, onto (what the last one was merged into), error
#   landed:  numbers of the last ones on main
#   behind:  which let an earlier one go first, because they conflict: number, sha, and those of the earlier one
#   clashed: branches that were refused for a conflict. They come back to the front
#   pulls:   the pull requests that were opened for the queue's own numbers

def live(queue): return [run for run in queue.get("runs", []) if time.time() - run["beat"] < DEAD]

def hold_older(queue):
    """Keeps older versions from landing anything new. They change to this one when they find nothing to do."""
    queue["test"] = {"by": NEWER, "prs": [], "since": time.time(), "beat": time.time()}

def still(queue, tested):
    """What of a run or a failed train still waits, in its order. None if one of them has changed or was refused since."""
    waiting, left = {e["pr"]: e for e in queue["waiting"]}, []
    for pr, sha in zip(tested["prs"], tested["shas"]):
        if pr in waiting and waiting[pr]["sha"] == sha: left.append(pr)
        elif pr in waiting or pr not in queue.get("landed", []): return None
    return left

def failures(queue):
    """The pull requests of which one is at fault, for each train that failed. The shortest first."""
    return sorted(filter(None, (still(queue, f) for f in queue.get("failed", []))), key=len)

def held(queue):
    """Those that let an earlier one land first, because the two are at odds: see make_way."""
    order = {e["pr"]: (n, e["sha"]) for n, e in enumerate(queue["waiting"])}
    return {pr for pr, sha, other, theirs in queue.get("behind", [])
            if pr in order and other in order and order[pr][1] == sha and order[other][1] == theirs and order[other][0] < order[pr][0]}

def pointless(queue, run):
    left = still(queue, run)
    if not left: return True
    if run["kind"] != "train": return False
    # The last suspect of a train that failed may be tested alone, which settles it. See land() for when that isn't needed.
    if len(left) > 1 and any(set(bad) <= set(left) for bad in failures(queue)): return True
    # When a shorter train lands, two longer ones can be left with the same pull requests. The one that started first goes on.
    return any(other["kind"] == "train" and (other["since"], other["by"]) < (run["since"], run["by"]) and still(queue, other) == left for other in live(queue))

def choose(queue, own):
    """The next thing for this machine to test: its kind and its entries. None if there is nothing."""
    waiting, runs = {e["pr"]: e for e in queue["waiting"]}, live(queue)
    checking = {pr for run in runs if run["kind"] == "check" for pr in run["prs"]}
    unchecked = [pr for pr, e in waiting.items() if e.get("ok") != e["sha"] and pr not in checking]
    if own in unchecked: return "check", [waiting[own]]
    length = next_train(queue, waiting, runs, unchecked)
    if length: return "train", [waiting[pr] for pr in length]
    if unchecked: return "check", [waiting[unchecked[0]]]

def hurry(queue, wanted):
    """Moves a branch to the front. It doesn't wait for the trains that began before it, either."""
    for entry in queue["waiting"]: entry["hurry"] = wanted in (entry["branch"], str(number(entry)))
    queue["waiting"].sort(key=lambda e: not e["hurry"])

def remove(queue, wanted):
    left = [e for e in queue["waiting"] if wanted not in (e["branch"], str(number(e)))]
    if len(left) == len(queue["waiting"]): raise Refused(f"{wanted} isn't in the queue")
    queue["waiting"] = left

def next_train(queue, waiting, runs, unchecked):
    trains = [left for run in runs if run["kind"] == "train" and (left := still(queue, run)) and not pointless(queue, run)]
    bad = failures(queue)
    behind = held(queue)
    clashing = {pr for run in runs for pr in run.get("clashing", [])} | behind
    # The first in line may be at odds with a later one that is in the trains already. It gets its own, or it would lose every time.
    # So does one that somebody moved to the front.
    first = next((pr for pr, e in waiting.items() if e.get("ok") == e["sha"] and pr not in behind), None)
    if first and (first in clashing or waiting[first].get("hurry")) and not bad and not any(first in train for train in trains): return [first]
    if len(trains) >= TRAINS: return None
    def lengthen(line, left_out):
        ready = [pr for pr, e in waiting.items() if e.get("ok") == e["sha"] and pr not in line and pr not in clashing and pr not in left_out]
        # With few machines, checking all of them first would take longer than testing them together.
        unproven = not line + ready and len(unchecked) > 3 * (len(runs) + 1) and not left_out
        line = (unchecked if unproven else line + ready)[:LONGEST]
        return line, [len(line)] if unproven else [len(line), len(line) // 2, len(line) // 4]
    options = []
    if bad:
        # Halves, quarters and so on, until it is clear which one is at fault.
        options.append((bad[0], [max(1, int(len(bad[0]) / step)) for step in (2, 4, 4 / 3)]))
        # Machines that aren't needed for that test the others, in case the suspect is refused. If it lands first, they are tested again.
        suspects = {pr for line in bad for pr in line}
        options.append(lengthen(max((t for t in trains if not suspects & set(t)), key=len, default=[]), suspects))
    else: options.append(lengthen(max(trains, key=len, default=[]), set()))
    for line, sizes in options:
        for size in sizes:
            if size and line[:size] not in trains: return line[:size]


# Testing and merging

def merged(entry):
    """Whether it is merged already. One that no longer is what was tested is refused."""
    if entry["pr"] >= OWN:
        fetch("main")
        if git("merge-base", "--is-ancestor", entry["sha"], "origin/main", check=False).returncode == 0: return True
        if online("ls-remote", "origin", f"refs/heads/{entry['branch']}").split()[:1] != [entry["sha"]]:
            raise Refused("the branch was deleted or changed while it waited. Run this again")
        return False
    pull = github(f"pulls/{entry['pr']}")
    if pull["merged"]: return True
    if pull["state"] != "open" or pull["head"]["sha"] != entry["sha"]: raise Refused("the pull request was closed or changed while it waited. Run this again")
    return False

def find_pull(branch):
    """The number of the branch's open pull request, if it has one."""
    pulls = github(f"pulls?state=open&base=main&head={repo.split('/')[0]}:{branch}")
    return pulls[0]["number"] if pulls else None

def open_pull(entry):
    """Opens the pull request of a branch that is about to land. A machine that vanished here may have opened it already.
    Returns False if the branch is on main already, by another machine or as a part of another branch. GitHub opens none then."""
    for wait in (5, 15, 0):
        if merged(entry): return False
        try:
            entry["pull"] = find_pull(entry["branch"]) or github("pulls", "POST", title=entry["title"], head=entry["branch"], base="main", body=entry["body"])["number"]
            return True
        except RuntimeError as problem: error = problem
        time.sleep(wait)
    raise Refused(f"its pull request could not be opened. Run this again. {error}")

def merge(entry):
    """Merges one that needs no test."""
    if merged(entry) or not number(entry) and not open_pull(entry): return
    for wait in (3, 5, 10, 20):
        time.sleep(wait)  # GitHub needs a moment to see that a pull request can be merged
        try: return github(f"pulls/{number(entry)}/merge", "PUT", merge_method="merge", sha=entry["sha"])
        except RuntimeError as problem: error = problem
    raise Refused(str(error))

def refuse(queue, entry, reason):
    """Unless a newer version was sent meanwhile."""
    if any(e["pr"] == entry["pr"] and e["sha"] == entry["sha"] for e in queue["waiting"]):
        queue["waiting"] = [e for e in queue["waiting"] if e["pr"] != entry["pr"]]
        queue["refused"][str(entry["pr"])] = reason
        # Large branches would meet a new conflict each time if they had to line up at the end again.
        if "clash" in entry: queue["clashed"] = [*queue.get("clashed", []), entry["branch"]][-50:]

def conflict(entry):
    files = entry.get("clash", [])
    return f"it conflicts with main in {', '.join(files[:8]) or 'some files'}{' and others' if len(files) > 8 else ''}. Merge origin/main into your branch, commit, and run this again"

def fault(onto, error):
    return f"setup or the test apps fail on your branch together with main at {onto[:7]}. If main alone fails too, tell the thread that owns the part. The end of the output:\n{error}"

def wait_for_hold(said=False):
    """While somebody holds main still, what passed waits here. Main doesn't move, so its test stays good."""
    while (hold := read()[0].get("hold")) and hold["until"] > time.time():
        if not said: say(f"It passed. Main is held still until {time.strftime('%H:%M', time.localtime(hold['until']))} at most: {hold['why']}"); said = True
        time.sleep(POLL)

def land(entries, tested):
    """Puts entries that passed on main, by pushing their merges, which GitHub shows as merged pull requests. The push only works
    if main hasn't moved. If main now has something that wasn't in the test, it may only be documents and the like.
    Returns whether it worked."""
    for attempt in range(6):
        wait_for_hold()
        base, joined, clashing = build(entries)
        landing = git("rev-parse", "HEAD", cwd=TREE)
        new = parts(changed(tested, landing))
        if clashing or new:
            say(f"Main changed meanwhile ({', '.join(sorted(new)) or 'a conflict'}), so this is tested again")
            return False
        closed = [e for e in entries if not number(e) and not e.get("inside")]
        if closed and landing != base:
            for entry in closed:
                try: entry["inside"] = not open_pull(entry)
                except Refused as problem: problem.entry = entry; raise
            def note(queue):
                opened = {(e["pr"], e["sha"]): e["pull"] for e in closed if number(e)}
                for e in queue["waiting"]:
                    if (e["pr"], e["sha"]) in opened: e["pull"] = opened[e["pr"], e["sha"]]
                queue["pulls"] = dict([*queue.get("pulls", {}).items(), *((str(e["pr"]), e["pull"]) for e in closed if number(e))][-200:])
            change(note)
            continue  # The merges name the pull requests, and main may have moved.
        if landing == base or not git("push", "-q", "origin", f"{landing}:refs/heads/main", check=False).returncode: break
        time.sleep(2 + attempt)
    else: return False
    for entry in entries:
        for wait in (2, 3, 5, 10, 20, 40):
            with contextlib.suppress(RuntimeError, Refused):
                if not number(entry) or github(f"pulls/{number(entry)}")["merged"]: break
            time.sleep(wait)
        say(f"Merged {label(entry)}")
    def edit(queue):
        gone = {e["pr"]: e["sha"] for e in entries}
        # A newer version of one of them stays in the queue.
        queue["waiting"] = [e for e in queue["waiting"] if gone.get(e["pr"]) != e["sha"]]
        queue["landed"] = (queue.get("landed", []) + list(gone))[-200:]
        for train in queue.get("failed", []):
            left = still(queue, train)
            # What failed was exactly this main with one more.
            if left and len(left) == 1 and train["onto"] in (tested, landing):
                refuse(queue, next(e for e in queue["waiting"] if e["pr"] == left[0]), fault(landing, train["error"]))
    change(edit)
    return True

def work(own):
    """Takes the next test and does it. Returns False if there is none, or if another merge.sh here is testing."""
    with open(ROOT / ".sim/merge.lock", "w") as lock:
        try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError: return False
        return take_next(own)

def take_next(own):
    taken = []
    def take(queue):
        taken.clear()
        queue["runs"] = [run for run in live(queue) if not pointless(queue, run)]
        queue["failed"] = [f for f in queue.get("failed", []) if still(queue, f)]
        chosen = choose(queue, own)
        if not chosen: return False
        kind, entries = chosen
        taken.extend((kind, [dict(e) for e in entries]))
        queue["runs"].append({"by": ME, "kind": kind, "prs": [e["pr"] for e in entries], "shas": [e["sha"] for e in entries], "since": time.time(), "beat": time.time()})
        hold_older(queue)
    # Most of the time there is nothing, and looking is cheaper than changing.
    if not choose(read()[0], own): return False
    change(take)
    if taken: do(*taken)
    return bool(taken)

def do(kind, entries):
    ended, lost = threading.Event(), threading.Event()
    def mine_in(queue): return next((run for run in queue.get("runs", []) if run["by"] == ME), None)
    def beat():
        def edit(queue):
            run = mine_in(queue)
            if not run: return False
            run["beat"] = time.time(); hold_older(queue)
        last = time.time()
        while not ended.wait(POLL):
            with contextlib.suppress(RuntimeError):
                queue = read()[0]
                run = mine_in(queue)
                if not run or pointless(queue, run): lost.set(); stop_running(); return
                if time.time() - last > BEAT: change(edit); last = time.time()
    def end(edit=lambda queue: None):
        """Ends the run and notes its result, unless others have gone on without this machine."""
        def both(queue):
            if not mine_in(queue): raise Lost
            queue["runs"] = [run for run in queue["runs"] if run["by"] != ME]
            edit(queue); hold_older(queue)
        change(both)
    threading.Thread(target=beat, daemon=True).start()
    started = time.time()
    try:
        prepare_tree()
        fetch("main")
        git("checkout", "-q", "-f", "--detach", "origin/main", cwd=TREE)
        # While a fault is being searched, exactly the chosen ones are needed.
        behind = make_way(entries) if kind == "train" and not failures(read()[0]) else []
        if behind:
            say(f"{names([e for e in entries if e['pr'] in {pr for pr, *_ in behind}])} can't join: earlier ones in line that conflict go first")
            entries = [e for e in entries if e["pr"] not in {pr for pr, *_ in behind}]
            def step_back(queue):
                run = mine_in(queue)
                if not run: raise Lost
                there = {e["pr"] for e in queue["waiting"]}
                queue["behind"] = [b for b in queue.get("behind", []) if b[0] in there and b[2] in there and b[0] not in {pr for pr, *_ in behind}] + behind
                if entries: run.update(prs=[e["pr"] for e in entries], shas=[e["sha"] for e in entries])
                else: queue["runs"].remove(run)
                hold_older(queue)
            change(step_back)
            if not entries: return
        base, joined, clashing = build(entries)
        if kind == "check" and clashing:
            return end(lambda queue: refuse(queue, entries[0], conflict(entries[0])))
        if clashing:
            if not joined: return end(lambda queue: refuse(queue, entries[0], conflict(entries[0])))
            # They may only be at odds with one of the others, so they wait for the next round.
            def narrow(queue):
                run = mine_in(queue)
                if not run: raise Lost
                # The first one met only main itself.
                if entries[0] in clashing: refuse(queue, entries[0], conflict(entries[0]))
                run.update(prs=[e["pr"] for e in joined], shas=[e["sha"] for e in joined], clashing=[e["pr"] for e in clashing])
            change(narrow)
        tested = git("rev-parse", "HEAD", cwd=TREE)
        onto = git("rev-parse", "HEAD^1", cwd=TREE) if tested != base else base
        files = changed(base, tested); mine, error = parts(files), None
        # Alone with this main it has passed already.
        known = kind == "train" and len(joined) == 1 and joined[0].get("ok") == joined[0]["sha"] and joined[0].get("on") == base
        if mine and not known:
            say(f"{'Checking' if kind == 'check' else 'Testing'} {names(joined)} with main at {base[:7]} ({', '.join(sorted(mine))}). Output: .sim/merge.log")
            error = test(mine, alone=kind == "check", files=files)
        if lost.is_set(): raise Lost
        minutes = f"{(time.time() - started) / 60:.0f} minutes"
        if error:
            check_room(1, error)
            if was_stopped(error):
                def again(queue):
                    """Three times, because a change can be the reason, for example one that needs too much memory."""
                    mine = [e for e in queue["waiting"] if any((e["pr"], e["sha"]) == (j["pr"], j["sha"]) for j in joined)]
                    if any(e.get("stopped", 0) >= 2 for e in mine): return False
                    for e in mine: e["stopped"] = e.get("stopped", 0) + 1
                    queue["runs"] = [r for r in queue["runs"] if r["by"] != ME]
                    hold_older(queue); gone.append(1)
                gone = []
                change(again)
                if gone: raise Stopped
            say(f"Failed after {minutes}. The end of the output:\n{error[-1500:]}")
            if len(joined) == 1: return end(lambda queue: refuse(queue, joined[0], fault(base, error)))
            return end(lambda queue: queue.setdefault("failed", []).append({"prs": [e["pr"] for e in joined], "shas": [e["sha"] for e in joined], "onto": onto, "error": error}))
        say(f"Passed after {minutes}")
        if kind == "check":
            alone = []
            def passed(queue):
                alone.clear()
                run = mine_in(queue)
                if not run: raise Lost
                for e in queue["waiting"]:
                    if e["pr"] == joined[0]["pr"] and e["sha"] == joined[0]["sha"]: e.update(ok=e["sha"], on=base); e.pop("stopped", None)
                # It lands at once if it is in nobody's way. Otherwise it goes with the next train.
                if any(r["kind"] == "train" for r in live(queue)): queue["runs"].remove(run)
                else: run["kind"] = "train"; alone.append(1)
                hold_older(queue)
            change(passed)
            if not alone: return
        # They were tested together, so if one of them is gone, the others need a new test without it.
        for entry in joined:
            try: merged(entry)
            except Refused as problem: return end(lambda queue: refuse(queue, entry, str(problem)))
        try: land(joined, tested)
        except Refused as problem: return end(lambda queue: refuse(queue, problem.entry, str(problem)))
        end()
    except Lost: say("This test isn't needed any more")
    except Stopped: say("Something stopped this test, so it is done again")
    except BaseException:
        with contextlib.suppress(BaseException): end()
        raise
    finally: ended.set(); stop_running()


def renew(*arguments):
    """Goes on with main's version of this script if that has changed."""
    if os.environ.get("MERGE_HERE"): return
    fetch("main")
    newest = git("show", "origin/main:scripts/merge.py")
    if newest == pathlib.Path(__file__).read_text().strip(): return
    script = ROOT / ".sim/merge.py"
    script.write_text(newest + "\n")
    os.execve(sys.executable, [sys.executable, str(script), *map(str, arguments)], {**os.environ, "MERGE_ROOT": str(ROOT)})

def describe(queue, pr):
    waiting = [e["pr"] for e in queue["waiting"]]
    runs = [run for run in live(queue) if pr in run["prs"]]
    if runs: return f"{names_of(queue, [pr])} is in {'a check' if runs[-1]['kind'] == 'check' else 'a train of ' + str(len(runs[-1]['prs']))}"
    checked = any(e["pr"] == pr and e.get("ok") == e["sha"] for e in queue["waiting"])
    return f"{names_of(queue, [pr])} {'passed its check and ' if checked else ''}waits, number {waiting.index(pr) + 1} of {len(waiting)}"

def wait_for(pr=None):
    """Waits until this one is merged, or without one until nothing waits, and tests meanwhile. Returns its pull request."""
    shown, full = None, False
    while True:
        queue, _ = read()
        if pr:
            reason = queue["refused"].get(str(pr))
            if reason:
                change(lambda q: q["refused"].pop(str(pr), None) and None)
                pull = queue.get("pulls", {}).get(str(pr))  # open if something went wrong while it landed
                if pull and not github(f"pulls/{pull}")["merged"]: github(f"pulls/{pull}", "PATCH", state="closed")
                raise Refused(reason)
            if all(e["pr"] != pr for e in queue["waiting"]):
                if pr >= OWN and pr in queue.get("landed", []): return queue.get("pulls", {}).get(str(pr))
                if pr < OWN and github(f"pulls/{pr}")["merged"]: return pr
                raise Refused("it is no longer in the queue. Run this again")
            status = describe(queue, pr)
            if status != shown: say(status); shown = status
        elif not queue["waiting"]: return
        try:
            if not full and work(pr): continue
        except Full as problem:
            # Others can test it.
            full = True; say(f"This machine only waits: {problem}")
        renew(*(("--wait", pr) if pr else ("--work",)))
        time.sleep(POLL)


def main():
    global repo
    repo = re.sub(r"\.git$", "", re.search(r"([^/:]+/[^/]+)$", git("remote", "get-url", "origin"))[1])
    if sys.argv[1:] == ["--queue"]:
        queue, _ = read()
        for e in queue["waiting"]: print(f"{label(e)}: {e['title']}{'  (passed its check)' if e.get('ok') == e['sha'] else ''}")
        for run in live(queue): print(f"In test for {(time.time() - run['since']) / 60:.0f} minutes, {run['kind']}: {names_of(queue, run['prs'])}")
        if not queue["waiting"]: print("Nothing is waiting")
        if queue.get("hold", {}).get("until", 0) > time.time(): print(f"Nothing lands for {(queue['hold']['until'] - time.time()) / 60:.0f} minutes: {queue['hold']['why']}")
        return
    if sys.argv[1:] == ["--work"]: return wait_for()
    if len(sys.argv) == 3 and sys.argv[1] in ("--wait", "--first", "--remove"):
        if sys.argv[1] == "--first": return change(lambda queue: hurry(queue, sys.argv[2].lstrip("#"))) and None
        if sys.argv[1] == "--remove": return change(lambda queue: remove(queue, sys.argv[2].lstrip("#"))) and None
        return done(wait_for(int(sys.argv[2])))
    if len(sys.argv) == 4 and sys.argv[1] == "--hold" and sys.argv[2].isdigit() and int(sys.argv[2]) <= 90:
        change(lambda queue: queue.update(hold={"until": time.time() + 60 * int(sys.argv[2]), "why": sys.argv[3]}))
        return
    if len(sys.argv) != 3 or sys.argv[1].startswith("-"): sys.exit(__doc__)
    title, body = sys.argv[1], pathlib.Path(sys.argv[2]).read_text().strip()
    branch = git("branch", "--show-current")
    if not body: raise Refused(f"{sys.argv[2]} is empty")
    if branch in ("", "main", QUEUE): raise Refused("switch to a branch of your own first")
    if git("status", "--porcelain"): raise Refused("commit your changes first")
    fetch("main")
    if not git("diff", "--name-only", "origin/main...HEAD"): raise Refused(f"there is nothing new on {branch}")
    merge_lists()
    # One that is waiting already keeps its commit, and so the result of its check.
    if all(e["sha"] != git("rev-parse", "HEAD") for e in read()[0]["waiting"]) and git("merge", "-q", "--no-edit", "origin/main", check=False).returncode:
        git("merge", "--abort", check=False)
        raise Refused("it conflicts with main. Merge origin/main by hand, commit, and run this again")
    online("push", "-q", "-u", "origin", branch)
    sha = git("rev-parse", "HEAD")
    entry = {"pr": OWN, "branch": branch, "sha": sha, "title": title, "body": body, "since": time.time()}
    if all(e["branch"] != branch for e in read()[0]["waiting"]):
        pull = find_pull(branch)
        if pull: github(f"pulls/{pull}", "PATCH", title=title, body=body); entry["pr"] = pull
    if not parts(git("diff", "--name-only", "origin/main", sha).splitlines()):
        say("Only documents or test apps changed, so nothing is tested")
        merge(entry)
        return done(number(entry))
    enter(entry)
    say(f"{label(entry)} is in the queue{'' if number(entry) else '. Its pull request is opened when it lands'}")
    done(wait_for(entry["pr"]))

def enter(entry):
    """Puts a branch in the queue, or a newer version of it in its place, and gives it a number."""
    own = entry["pr"] == OWN
    def edit(queue):
        old = next((e for e in queue["waiting"] if e["branch"] == entry["branch"]), None)
        if old: entry["pr"] = old["pr"]
        elif own: entry["pr"] = queue["last"] = max(queue.get("last", OWN), OWN) + 1
        queue["refused"].pop(str(entry["pr"]), None)
        hold_older(queue)
        if old and old["sha"] == entry["sha"]: return False
        if old: old.update({key: entry[key] for key in ("sha", "title", "body")})
        elif entry["branch"] in queue.get("clashed", []):
            queue["clashed"].remove(entry["branch"])
            queue["waiting"].insert(0, dict(entry))
        else: queue["waiting"].append(dict(entry))
    change(edit)

def done(pull):
    if not pull: return say("Merged, as a part of another branch")
    say(f"Merged as https://github.com/{repo}/pull/{pull}. A review can appear there some minutes later: gh api repos/{repo}/pulls/{pull}/comments --jq '.[].body'")

def terminated(*_): raise KeyboardInterrupt

if __name__ == "__main__":
    for number_of_signal in (signal.SIGTERM, signal.SIGHUP): signal.signal(number_of_signal, terminated)
    try: main()
    except (Refused, Full) as problem: sys.exit(f"Not merged: {problem}")
    except KeyboardInterrupt: sys.exit("Stopped. If the branch was in the queue, it stays there. Run this again to go on waiting")
