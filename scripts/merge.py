#!/usr/bin/env python3
"""Merges the current branch into main through a pull request, after testing it together with the latest main.

usage: scripts/merge.sh "<title>" <file with the description>    waits until the branch is merged or refused
       scripts/merge.sh --queue                                  shows what is waiting

Several people merge at the same time, and a test takes minutes. So pull requests wait in a queue, and one
machine at a time tests all of them together and merges them. If that test fails, smaller groups are tested.
The queue is the file queue.json on the branch merge-queue. Whoever waits also does the testing when it is
their turn, in a checkout of its own (.sim/merge), so you can go on working in yours.
If this command is stopped, the pull request stays in the queue. Run it again to go on waiting.
"""
import contextlib, json, os, pathlib, re, shutil, signal, subprocess, sys, tempfile, threading, time, uuid

ROOT = pathlib.Path(__file__).resolve().parent.parent
TREE = ROOT / ".sim/merge"
QUEUE = "merge-queue"
QUICK_APPS = ("swift-2048", "clean-architecture", "ai-chat", "swiftui-kit")  # of outside-apps.txt
POLL, BEAT, DEAD, PATIENCE = 20, 90, 300, 60  # seconds
ME = uuid.uuid4().hex[:8]


class Refused(Exception): pass
class Lost(Exception): """Another machine took over the test."""
class Full(Exception): """This machine's disk is full, which says nothing about the pull requests. They go on waiting."""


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

def numbers(entries): return ", ".join(f"#{e['pr']}" for e in entries)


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

def prepare_tree():
    """A checkout for tests. The first time, it starts with the downloads of this one, which don't depend on where they are."""
    git("worktree", "prune")
    if (TREE / ".git").exists(): return
    shutil.rmtree(TREE, ignore_errors=True)
    git("worktree", "add", "-q", "--detach", TREE, "origin/main")
    (TREE / ".sim/stamps").mkdir(parents=True)
    for folder in ("swift", "skia"):
        if (ROOT / ".sim" / folder).exists(): subprocess.run(["cp", "-al", ROOT / ".sim" / folder, TREE / ".sim" / folder], check=True)
    if (ROOT / ".sim/stamps/swift").exists(): shutil.copy(ROOT / ".sim/stamps/swift", TREE / ".sim/stamps/swift")

def join(entry):
    """Merges an entry into the test checkout."""
    fetch(entry["sha"])
    message = f"Merge pull request #{entry['pr']} from {repo.split('/')[0]}/{entry['branch']}"
    if git("merge", "-q", "--no-ff", "-m", message, entry["sha"], cwd=TREE, check=False).returncode == 0: return True
    git("merge", "--abort", cwd=TREE, check=False)
    return False

running = None
def run(*command):
    """Runs a step of the test. Returns the end of its output if it fails."""
    global running
    # Made for a test and thrown away, so the modules need no optimizing, which takes most of the time.
    environment = {**os.environ, "SIM_QUICK_BUILD": "1"}
    with open(ROOT / ".sim/merge.log", "a+") as log:
        start = log.seek(0, os.SEEK_END)
        running = subprocess.Popen(command, cwd=TREE, stdout=log, stderr=subprocess.STDOUT, env=environment, start_new_session=True)
        try: status = running.wait()
        finally: stop_running()
        log.seek(start)
        return None if status == 0 else log.read()[-3500:].strip() or f"{command[0]} ended with status {status} and no output"

def stop_running():
    global running
    if running and running.poll() is None:
        with contextlib.suppress(ProcessLookupError): os.killpg(running.pid, signal.SIGKILL)
    running = None

def check_room(gigabytes, output=""):
    free = shutil.disk_usage(TREE).free / 1e9
    if free < gigabytes or "No space left on device" in output:
        raise Full(f"this machine's disk is full ({free:.1f} GB free, a test needs up to 9). The pull request stays in the queue. Free some space and run this again")

def test(changed_parts):
    # A first build here makes about 6 GB, later ones replace it.
    check_room(3 if (TREE / ".sim/stamps").exists() else 9)
    git("clean", "-fdq", cwd=TREE)
    error = run("./tapsim", "setup")
    if not error and changed_parts & {"swiftui", "rendering", "symbols"}:
        # The package also builds without frameworks/, with types of its own, which setup doesn't show.
        error = run("env", f"PATH={TREE}/.sim/swift/usr/bin:{os.environ['PATH']}", f"SIMRENDER_DIR={TREE}/.sim/render", f"SIMSYMBOLS_DIR={TREE}/.sim/symbols",
                    "swift", "build", "--package-path", "swiftui", "--scratch-path", ".sim/build/swiftui-package")
    # The small programs that test UIKit and the frameworks from Swift. Left out are the ones that need a web browser or play video.
    slow = {"web", "video", "movies", "system-pages", "signin"}
    names = sorted(f.stem for f in (TREE / "uikit-bridge/Tests").glob("*.swift") if f.stem not in slow)
    sim = TREE / ".sim"
    error = error or run("./tapsim", "test", "01-hello-uikit", "03-contacts-swiftui")
    error = error or run("env", "RETRY=1", f"SWIFT_USR={sim}/swift/usr", f"GNUSTEP={sim}/gnustep", f"RENDERING={sim}/render", f"SYMBOLS={sim}/symbols",
                         "uikit-bridge/scripts/test.sh", ".sim/build/uikit", *names)
    if error or not changed_parts - {"viewer"}: return error
    # Quick open source apps, which use names that the test apps don't. Status 3 means that no app could be downloaded.
    return run("env", "TAPSIM=./tapsim", "OUTSIDE_APPS=.sim/outside-apps", "bash", "-c", 'scripts/try-outside-apps.sh "$@" || [ $? = 3 ]', "apps", *QUICK_APPS)


# Merging

def merged(entry):
    """Whether it is merged already. One that no longer is what was tested is refused."""
    pull = github(f"pulls/{entry['pr']}")
    if pull["merged"]: return True
    if pull["state"] != "open" or pull["head"]["sha"] != entry["sha"]: raise Refused("the pull request was closed or changed while it waited. Run this again")
    return False

def merge(entry):
    if merged(entry): return
    for wait in (3, 5, 10, 20):
        time.sleep(wait)  # GitHub needs a moment to see that a pull request can be merged
        try: return github(f"pulls/{entry['pr']}/merge", "PUT", merge_method="merge", sha=entry["sha"])
        except RuntimeError as problem: error = problem
    raise Refused(str(error))

def finish(batch, done, refused={}, limit=None):
    """Ends the test. Entries of the batch that are neither done nor refused go on waiting."""
    tested = {e["pr"]: e["sha"] for e in batch}
    def edit(queue):
        if (queue.get("test") or {}).get("by") != ME: raise Lost
        # Somebody may have sent a newer version of a pull request during the test. That one stays, untouched by this result.
        newer = {e["pr"] for e in queue["waiting"] if e["sha"] != tested.get(e["pr"], e["sha"])}
        gone = ({e["pr"] for e in done} | set(refused)) - newer
        queue["waiting"] = [e for e in queue["waiting"] if e["pr"] not in gone]
        queue["refused"].update({str(pr): reason for pr, reason in refused.items() if pr not in newer})
        queue["limit"] = limit
        queue["test"] = None
    change(edit)

def lead(batch):
    """Tests a group of waiting pull requests together and merges them. This machine holds the queue meanwhile."""
    ended, lost = threading.Event(), threading.Event()
    def beat():
        def edit(queue):
            if (queue.get("test") or {}).get("by") != ME: lost.set(); stop_running(); return False
            queue["test"]["beat"] = time.time()
        while not ended.wait(BEAT):
            with contextlib.suppress(RuntimeError): change(edit)
            if lost.is_set(): return
    threading.Thread(target=beat, daemon=True).start()
    try:
        prepare_tree()
        for attempt in range(4):
            fetch("main")
            base = git("rev-parse", "origin/main")
            git("checkout", "-q", "-f", "--detach", base, cwd=TREE)
            joined, refused = [], {}
            for entry in batch:
                if git("merge-base", "--is-ancestor", entry["sha"], base, check=False).returncode == 0: joined.append(entry); continue
                if join(entry): joined.append(entry)
                # It may only be at odds with one of the others, so then it waits for the next round.
                elif not joined: refused[entry["pr"]] = "it conflicts with main. Merge origin/main into your branch, commit, and run this again"
            candidate = git("rev-parse", "HEAD", cwd=TREE)
            mine = parts(changed(base, candidate))
            error = None
            if joined and mine:
                say(f"Testing {numbers(joined)} together with main at {base[:7]} ({', '.join(sorted(mine))}). Output: .sim/merge.log")
                error = test(mine)
            if lost.is_set(): raise Lost
            if error:
                check_room(1, error)
                break
            # Only something that goes around the queue can have changed main meanwhile. That matters if it touches the same part.
            fetch("main")
            both = mine & parts(changed(base, "origin/main"))
            if not both: break
            say(f"Main changed meanwhile in the same part ({', '.join(sorted(both))}), so this is tested again")
        else: return finish(batch, [], limit=len(batch))
        if error and len(joined) > 1:
            say(f"The test failed. Smaller groups are tested next, to find the reason. The end of the output:\n{error[-1500:]}")
            return finish(batch, [], refused, limit=len(joined) // 2)
        if error:
            refused[joined[0]["pr"]] = f"setup or the test apps fail on your branch together with main at {base[:7]}. If main alone fails too, tell the thread that owns the part. The end of the output:\n{error}"
            return finish(batch, [], refused)
        done = []
        # They were tested together, so if one of them is gone, the others need a new test without it.
        for entry in joined:
            try: merged(entry)
            except Refused as problem: refused[entry["pr"]] = str(problem)
        if any(entry["pr"] in refused for entry in joined): return finish(batch, [], refused)
        for entry in joined:
            if lost.is_set(): raise Lost
            try: merge(entry); done.append(entry); say(f"Merged #{entry['pr']}")
            except Refused as problem: refused[entry["pr"]] = str(problem); break
        finish(batch, done, refused)
    except Lost: say("Another machine has taken over this test")
    except BaseException:
        with contextlib.suppress(BaseException): finish(batch, [], limit=len(batch))
        raise
    finally: ended.set(); stop_running()

def wait_for(pr):
    quiet, shown = None, None
    while True:
        queue, _ = read()
        reason = queue["refused"].get(str(pr))
        if reason:
            change(lambda q: q["refused"].pop(str(pr), None) and None)
            raise Refused(reason)
        place = next((i for i, e in enumerate(queue["waiting"]) if e["pr"] == pr), None)
        if place is None:
            if github(f"pulls/{pr}")["merged"]: return
            raise Refused(f"pull request #{pr} is no longer in the queue. Run this again")
        test, now = queue.get("test"), time.time()
        if test and now - test["beat"] < DEAD:
            quiet, status = None, f"#{pr} waits while {', '.join(f'#{n}' for n in test['prs'])} is tested elsewhere (since {time.strftime('%H:%M', time.localtime(test['since']))})"
        else:
            quiet = quiet or now
            # The first in the queue starts. If it is gone, somebody else does.
            if place == 0 or now - quiet > PATIENCE:
                taken = []
                def take(queue):
                    taken.clear()
                    test = queue.get("test")
                    if (test and time.time() - test["beat"] < DEAD) or not queue["waiting"]: return False
                    taken.extend(queue["waiting"][:queue.get("limit") or 8])
                    queue["test"] = {"by": ME, "prs": [e["pr"] for e in taken], "since": time.time(), "beat": time.time()}
                change(take)
                if taken: lead(taken)
                quiet = None
                continue
            status = f"#{pr} is number {place + 1} in the queue"
        if status != shown: say(status); shown = status
        time.sleep(POLL)

def main():
    global repo
    repo = re.sub(r"\.git$", "", re.search(r"([^/:]+/[^/]+)$", git("remote", "get-url", "origin"))[1])
    if sys.argv[1:] == ["--queue"]:
        queue, _ = read()
        test = queue.get("test")
        for e in queue["waiting"]: print(f"#{e['pr']} {e['title']}{'  (in test)' if test and e['pr'] in test['prs'] else ''}")
        if not queue["waiting"]: print("Nothing is waiting")
        return
    if len(sys.argv) != 3 or sys.argv[1].startswith("-"): sys.exit(__doc__)
    title, body = sys.argv[1], pathlib.Path(sys.argv[2]).read_text().strip()
    branch = git("branch", "--show-current")
    if not body: raise Refused(f"{sys.argv[2]} is empty")
    if branch in ("", "main", QUEUE): raise Refused("switch to a branch of your own first")
    if git("status", "--porcelain"): raise Refused("commit your changes first")
    fetch("main")
    if not git("diff", "--name-only", "origin/main...HEAD"): raise Refused(f"there is nothing new on {branch}")
    if git("merge", "-q", "--no-edit", "origin/main", check=False).returncode:
        git("merge", "--abort", check=False)
        raise Refused("it conflicts with main. Merge origin/main by hand, commit, and run this again")
    online("push", "-q", "-u", "origin", branch)
    sha = git("rev-parse", "HEAD")
    pulls = github(f"pulls?state=open&base=main&head={repo.split('/')[0]}:{branch}")
    pull = github(f"pulls/{pulls[0]['number']}", "PATCH", title=title, body=body) if pulls else github("pulls", "POST", title=title, head=branch, base="main", body=body)
    say(f"Opened https://github.com/{repo}/pull/{pull['number']}")
    entry = {"pr": pull["number"], "branch": branch, "sha": sha, "title": title, "since": time.time()}
    if not parts(git("diff", "--name-only", "origin/main", sha).splitlines()):
        say("Only documents or test apps changed, so nothing is tested")
        merge(entry)
    else:
        def enter(queue):
            queue["refused"].pop(str(entry["pr"]), None)
            old = next((e for e in queue["waiting"] if e["pr"] == entry["pr"]), None)
            if old and old["sha"] == sha: return False
            if old: old.update(sha=sha, title=title)
            else: queue["waiting"].append(entry)
        change(enter)
        wait_for(entry["pr"])
    say(f"#{entry['pr']} is merged")

def terminated(*_): raise KeyboardInterrupt

if __name__ == "__main__":
    for name in (signal.SIGTERM, signal.SIGHUP): signal.signal(name, terminated)
    try: main()
    except (Refused, Full) as problem: sys.exit(f"Not merged: {problem}")
    except KeyboardInterrupt: sys.exit("Stopped. If the pull request is open, it stays in the queue. Run this again to go on waiting")
