#!/usr/bin/env python3
"""Tries the merge queue with many machines and a make-believe GitHub: scripts/test-merge.py
Each machine is a process with a clone of its own. A test of the real queue is a line in a file here: it fails if the
checkout has a file named bad-*, or both halves of a pair that only fail together. Nothing leaves this computer. The second try has two machines that test everything for the others."""
import importlib.util, json, os, pathlib, random, subprocess, sys, tempfile, time

HERE = pathlib.Path(__file__).resolve().parent

def sh(*command, cwd): return subprocess.run(command, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()

def machine(home, number, few):
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    m.POLL, m.BEAT, m.DEAD = 0.4, 1, 8
    log = home / "tests.log"
    def github(path, method="GET", **fields):
        pr = int(path.split("/")[1]); sha = json.loads((home / "pulls.json").read_text())[str(pr)]
        inside = subprocess.run(["git", "merge-base", "--is-ancestor", sha, "main"], cwd=home / "github.git", capture_output=True).returncode == 0
        return {"merged": inside, "state": "open", "head": {"sha": sha}}
    def test(parts):
        for _ in range(random.randint(8, 14)):
            time.sleep(0.25)
            if getattr(m, "stopped", False): break
        names = {f.name for f in m.TREE.iterdir()}
        # Somebody stops the first two tests that have number 4, wherever they run.
        if "file4" in names:
            with (home / "stopped.log").open("a+") as f:
                f.seek(0)
                if len(f.readlines()) < 2: f.write("x\n"); f.flush(); return "Building uikit\nscripts/setup.sh: line 88: 4711 Terminated   bash build.sh"
        tree = m.git("rev-parse", "HEAD^{tree}", cwd=m.TREE)
        bad = sorted(n for n in names if n.startswith("bad-")) + (["pair"] if {"pair-a", "pair-b"} <= names else [])
        with log.open("a") as f: f.write(f"{tree} {'failed' if bad else 'passed'}\n")
        return f"broken by {bad}" if bad else None
    m.github, m.test, m.repo = github, test, "someone/github"
    m.check_room = lambda *_: None
    if number > 3: time.sleep(random.random() * 4)
    pulls = json.loads((home / "pulls.json").read_text())
    def entry(n): return {"pr": n, "branch": f"b{n}", "sha": pulls[str(n)], "title": f"Change {n}", "since": 1.8e9 + n}
    if few:
        # All wait already, sent by machines that don't test. An older version of the script is just testing the first.
        def fill(queue):
            if queue["waiting"]: return False
            queue["waiting"] = [entry(int(n)) for n in pulls]
            queue["test"] = {"by": "older", "prs": [1], "since": time.time(), "beat": time.time()}
        m.change(fill); m.wait_for(); return
    m.change(lambda queue: queue["waiting"].append(entry(number)))
    try: m.wait_for(number); print(f"RESULT {number} merged", flush=True)
    except m.Refused as problem: print(f"RESULT {number} refused: {str(problem)[:60]} … {str(problem)[-40:]}", flush=True)

def last_suspect():
    """A short train landed before the longer one reported its failure: the one that is left gets tested alone."""
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    now = time.time()
    entry = lambda pr: {"pr": pr, "sha": f"s{pr}", "ok": f"s{pr}", "since": pr}
    run = lambda by, *prs: {"by": by, "kind": "train", "prs": list(prs), "shas": [f"s{pr}" for pr in prs], "since": now, "beat": now}
    queue = {"waiting": [entry(9), entry(10)], "landed": [6, 7, 8], "runs": [], "failed": [{"prs": [6, 7, 8, 9], "shas": ["s6", "s7", "s8", "s9"], "onto": "x", "error": "e"}]}
    kind, chosen = m.choose(queue, 10)
    assert (kind, [e["pr"] for e in chosen]) == ("train", [9]), (kind, chosen)
    assert not m.pointless(queue, run("a", 9)) and m.pointless(queue, run("b", 9, 10)), "the last suspect must be tested, and nothing longer with it"

def stopped():
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    for text in ("Built simbuild\nTerminated", "x.sh: line 5:  811 Killed   swift build", "./tapsim ended with status -15 and no output"): assert m.was_stopped(text), text
    with tempfile.TemporaryDirectory() as folder:
        m.ROOT = m.TREE = pathlib.Path(folder); (m.ROOT / ".sim").mkdir()
        for end, killed in (("kill -9 $$", True), ("kill $$", True), ("exit 1", False)):
            output = m.run("bash", "-c", f"echo Building uikit; {end}")
            assert output.startswith("Building uikit") and m.was_stopped(output) == killed, output
    for text in ("error: x", "The app was Terminated early", "terminated(1): swiftc", "FAILED: Killed twice"): assert not m.was_stopped(text), text

def lists():
    """What merge-lists.py joins, and what it leaves as a conflict."""
    def merge(base, ours, theirs):
        with tempfile.TemporaryDirectory() as folder:
            files = [pathlib.Path(folder) / name for name in ("base", "ours", "theirs")]
            for file, text in zip(files, (base, ours, theirs)): file.write_bytes(text.encode())
            status = subprocess.run([sys.executable, "-I", HERE / "merge-lists.py", *files]).returncode
            return status, files[1].read_bytes().decode()
    for end in ("\n", "\r\n"):
        lines = lambda *all: end.join(all) + end
        assert merge(lines("| a | b c d |"), lines("| x | b c d |"), lines("| a | b c y |")) == (0, lines("| x | b c y |"))
        assert merge(lines("T", ""), lines("T", "", "- one"), lines("T", "", "- two")) == (0, lines("T", "", "- one", "- two"))
        example = lines("<<<<<<< a", "- one", "||||||| b", "=======", "- two", ">>>>>>> c", "x", "y")
        assert merge("1" + end + example + "2", "3" + end + example + "2", "1" + end + example + "4") == (0, "3" + end + example + "4")
        for case in ((lines("hello"), lines("ours"), lines("theirs")), (lines("| a |"), lines("| b |"), lines("| c |")),
                     (lines("```", "x", "```"), lines("```", "x", "- (int)v;", "```"), lines("```", "x", "- (id)v;", "```"))):
            status, text = merge(*case)
            assert status == 1 and "<<<<<<<" in text, (case, status, text)

def main(few):
    count = 14
    with tempfile.TemporaryDirectory() as folder:
        home = pathlib.Path(folder); hub = home / "github.git"
        sh("git", "init", "-q", "--bare", "-b", "main", hub, cwd=home)
        sh("git", "clone", "-q", hub, "seed", cwd=home); seed = home / "seed"
        def commit(message, **files):
            for name, text in files.items(): (seed / name.replace("_", "-")).write_text(text)
            sh("git", "add", "-A", cwd=seed); sh("git", "-c", "user.name=A", "-c", "user.email=a@example.com", "commit", "-qm", message, cwd=seed)
        (seed / ".gitignore").write_text(".sim\n"); commit("Start", shared="0\n"); sh("git", "push", "-q", "origin", "HEAD:main", cwd=seed)
        pulls = {}
        # 3 and 9 are broken, 5 and 11 fail only together, 6 and 12 conflict.
        special = {3: {"bad_3": ""}, 9: {"bad_9": ""}, 5: {"pair_a": ""}, 11: {"pair_b": ""}, 6: {"shared": "6\n"}, 12: {"shared": "12\n"}}
        for n in range(1, count + 1):
            sh("git", "checkout", "-q", "-B", f"b{n}", "origin/main", cwd=seed); commit(f"Change {n}", **{f"file{n}": "x", **special.get(n, {})})
            sh("git", "push", "-q", "origin", f"b{n}", cwd=seed); pulls[n] = sh("git", "rev-parse", "HEAD", cwd=seed)
        (home / "pulls.json").write_text(json.dumps(pulls))
        processes = []
        for n in range(1, 3 if few else count + 1):
            clone = home / f"machine{n}"; sh("git", "clone", "-q", hub, clone, cwd=home); (clone / ".sim").mkdir()
            env = {**os.environ, "MERGE_ROOT": str(clone), "MERGE_HERE": "1"}
            processes.append(subprocess.Popen([sys.executable, __file__, "machine", home, str(n), *["few"][:few]], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
        started = time.time()
        # Machines that vanish in the middle of a test. Their pull requests stay in the queue, and others go on.
        gone = set() if few else {2, 7}
        time.sleep(6); [processes[n - 1].kill() for n in gone]
        output = "".join(p.communicate(timeout=300)[0] for p in processes)
        if "-v" in sys.argv: print(output)
        results = {int(l.split()[1]): l for l in output.splitlines() if l.startswith("RESULT")}
        for n in sorted(results): print(results[n])
        print(f"{time.time() - started:.0f} seconds, a test takes 2 to 3.5")
        passed = {l.split()[0] for l in (home / "tests.log").read_text().splitlines() if l.endswith("passed")}
        names = set(sh("git", "ls-tree", "--name-only", "main", cwd=hub).split())
        assert "Traceback" not in output, output
        assert not {"bad-3", "bad-9"} & names and not {"pair-a", "pair-b"} <= names, "something broken is on main"
        assert sh("git", "rev-parse", "main^{tree}", cwd=hub) in passed, "main was never tested as it is"
        merged = {n for n in range(1, count + 1) if f"file{n}" in names}
        # Those of machines that are gone are left when nobody else waits any more.
        assert merged >= {1, 2, 4, 7, 8, 10, 13, 14} - gone and len(merged & {5, 11}) == 1 and len(merged & {6, 12}) == 1, merged
        if few: assert set(json.loads(sh("git", "show", "merge-queue:queue.json", cwd=hub))["refused"]) == {str(n) for n in range(1, count + 1) if n not in merged}
        else: assert set(results) == set(range(1, count + 1)) - gone and all((n in merged) == ("merged" in l) for n, l in results.items()), "a wrong answer"
        print("Everything as it should be")

if sys.argv[1:2] == ["machine"]: machine(pathlib.Path(sys.argv[2]), int(sys.argv[3]), len(sys.argv) > 4)
else:
    last_suspect(); stopped(); lists()
    for few in (False, True): main(few)
