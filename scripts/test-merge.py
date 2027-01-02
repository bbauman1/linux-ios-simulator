#!/usr/bin/env python3
"""Tries the merge queue with many machines and a make-believe GitHub: scripts/test-merge.py [--older <an older merge.py, which some of the machines use>] [-v]
Each machine is a process with a clone of its own. A test of the real queue is a line in a file here: it fails if the
checkout has a file named bad-*, or both halves of a pair that only fail together. Nothing leaves this computer. The second try has two machines that test everything for the others."""
import fcntl, importlib.util, json, os, pathlib, random, subprocess, sys, tempfile, time

HERE = pathlib.Path(__file__).resolve().parent

def sh(*command, cwd): return subprocess.run(command, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()

def machine(home, number, few):
    older = os.environ.get("OLDER") if number in (4, 8, 10) and not few else None
    spec = importlib.util.spec_from_file_location("merge", older or HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    m.POLL, m.BEAT, m.DEAD = 0.4, 1, 8
    log = home / "tests.log"
    def github(path, method="GET", **fields):
        """Pull requests are in a file. Those of branches with even numbers were open from the start."""
        with (home / "pulls.lock").open("w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            file = home / "pulls.json"; pulls = json.loads(file.read_text())
            def show(n):
                inside = subprocess.run(["git", "merge-base", "--is-ancestor", pulls[n]["sha"], "main"], cwd=home / "github.git", capture_output=True).returncode == 0
                return {"number": int(n), "merged": inside, "state": "closed" if inside else pulls[n]["state"], "head": {"sha": pulls[n]["sha"]}}
            if method == "POST":
                assert not any(p["branch"] == fields["head"] and show(n)["state"] == "open" for n, p in pulls.items()), "opened twice"
                sha = sh("git", "rev-parse", fields["head"], cwd=home / "github.git")
                if subprocess.run(["git", "merge-base", "--is-ancestor", sha, "main"], cwd=home / "github.git").returncode == 0: raise RuntimeError("No commits between main and this branch")
                n = str(100 + len(pulls)); pulls[n] = {"branch": fields["head"], "sha": sha, "state": "open"}
                file.write_text(json.dumps(pulls))
                # The first machine that opens one vanishes right after.
                if not (home / "vanished").exists(): (home / "vanished").write_text(str(number)); os._exit(1)
            elif "?" in path: return [show(n) for n, p in pulls.items() if path.endswith(f":{p['branch']}") and show(n)["state"] == "open"]
            else:
                n = path.split("/")[1]
                if method == "PATCH": pulls[n]["state"] = fields["state"]; file.write_text(json.dumps(pulls))
            return show(n)
    def test(parts, **more):
        for _ in range(random.randint(8, 14)):
            time.sleep(0.25)
            if getattr(m, "stopped", False): break
        names = {f.name for f in m.TREE.iterdir()}
        # Somebody stops the first two tests that have number 4, wherever they run. Older versions refused it then.
        if "file4" in names and "OLDER" not in os.environ:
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
    shas = json.loads((home / "shas.json").read_text())
    def entry(n): return {"pr": m.OWN if n % 2 else n, "branch": f"b{n}", "sha": shas[str(n)], "title": f"Change {n}", "body": "Text", "since": 1.8e9 + n}
    if few:
        # All wait already, sent by machines that don't test.
        if number == 1: [m.enter(entry(int(n))) for n in shas]
        else: time.sleep(8)
        m.wait_for(); return
    mine = entry(number) if not older else None
    if older: m.change(lambda queue: queue["waiting"].append({"pr": number, "branch": f"b{number}", "sha": shas[str(number)], "title": "Old", "since": 1.8e9 + number}))
    else: m.enter(mine)
    try: m.wait_for(mine["pr"] if mine else number); print(f"RESULT {number} merged", flush=True)
    except m.Refused as problem: print(f"RESULT {number} refused: {str(problem)[:60]} … {str(problem)[-40:]}", flush=True)

def last_suspect():
    """A short train landed before the longer one reported its failure: the one that is left gets tested alone."""
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    now = time.time()
    entry = lambda pr: {"pr": pr, "branch": f"b{pr}", "sha": f"s{pr}", "ok": f"s{pr}", "since": pr}
    run = lambda by, *prs: {"by": by, "kind": "train", "prs": list(prs), "shas": [f"s{pr}" for pr in prs], "since": now, "beat": now}
    queue = {"waiting": [entry(9), entry(10)], "landed": [6, 7, 8], "runs": [], "failed": [{"prs": [6, 7, 8, 9], "shas": ["s6", "s7", "s8", "s9"], "onto": "x", "error": "e"}]}
    kind, chosen = m.choose(queue, 10)
    assert (kind, [e["pr"] for e in chosen]) == ("train", [9]), (kind, chosen)
    queue["runs"] = [run("a", 9)]
    kind, chosen = m.choose(queue, 10)
    assert (kind, [e["pr"] for e in chosen]) == ("train", [10]), ("a second machine tests the others meanwhile", kind, chosen)
    assert not m.pointless(queue, run("a", 9)) and m.pointless(queue, run("b", 9, 10)), "the last suspect must be tested, and nothing longer with it"

def front():
    """A branch that comes back after a conflict is the first in line."""
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    queue = {"waiting": [], "refused": {}}
    m.change = lambda edit: edit(queue)
    entry = lambda branch, sha: {"pr": m.OWN, "branch": branch, "sha": sha, "title": branch, "body": "", "since": 1}
    for branch in "abc": m.enter(entry(branch, "1"))
    m.refuse(queue, {**queue["waiting"][1], "clash": ["x"]}, "it conflicts"); m.refuse(queue, queue["waiting"][0], "it fails")
    for branch in "ab": m.enter(entry(branch, "2"))
    assert [e["branch"] for e in queue["waiting"]] == ["b", "c", "a"] and len({e["pr"] for e in queue["waiting"]}) == 3 and not queue["clashed"], queue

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

    def flow(*pages, end="\n"):
        rows = [page if page.startswith("{") else f'{{ "args": ["-page", "{page}"], "steps": [{{ "shot": "{page}" }}] }}' for page in pages]
        return end.join(['{', '  "scenarios": [', *(f"    {row}{',' if n < len(rows) else ''}" for n, row in enumerate(rows, 1)), "  ]", "}", ""])
    for end in ("\n", "\r\n"):
        assert merge(flow("a", end=end), flow("a", "b", end=end), flow("a", "c", "d", end=end)) == (0, flow("a", "b", "c", "d", end=end))
    assert merge(flow("a", "z"), flow("a", "x", "z", "o"), flow("a", "z", "t", "x")) == (0, flow("a", "x", "z", "o", "t"))
    assert merge(flow("a", "z"), flow("z", "o"), flow("a", "z", "t")) == (0, flow("z", "o", "t"))
    other = '{ "args": ["-page", "b"], "steps": [{ "wait": 1 }] }'
    for case in ((flow("a"), flow("a", "b"), flow("a", other)), (flow("a", "b"), flow("a", other), flow("a", other.replace("1", "2")))):
        status, text = merge(*case)
        assert status == 1 and "<<<<<<<" in text, (case, status, text)

def at_odds():
    """The first in line gets its own train if a later one, with which it clashes, is in the others."""
    spec = importlib.util.spec_from_file_location("merge", HERE / "merge.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    now = time.time()
    entry = lambda pr: {"pr": pr, "branch": f"b{pr}", "sha": str(pr), "ok": str(pr)}
    run = lambda *prs, **more: {"by": str(prs), "kind": "train", "prs": list(prs), "shas": [str(pr) for pr in prs], "since": now, "beat": now, **more}
    queue = {"waiting": [entry(pr) for pr in (1, 2, 3)], "runs": [run(2, 3, clashing=[1]), run(2, clashing=[1])]}
    def next_one():
        chosen = m.choose(queue, None)
        return chosen and [e["pr"] for e in chosen[1]]
    assert next_one() == [1]
    queue["runs"].append(run(1))
    assert next_one() != [1]
    # One that is moved to the front doesn't wait for the trains without it.
    queue.update(runs=[run(1), run(1, 2)])
    assert next_one() == [1, 2, 3]
    m.hurry(queue, "3"); assert [e["pr"] for e in queue["waiting"]] == [3, 1, 2] and next_one() == [3]
    queue["runs"].append(run(3)); assert next_one() == [1, 2, 3]
    queue["waiting"] = [entry(pr) for pr in (1, 2, 3)]
    # 3 lets 1 go first, but only as long as that is the same version, waits, and is earlier in line.
    queue.update(runs=[], behind=[[3, "3", 1, "1"]])
    assert next_one() == [1, 2]
    queue["waiting"].reverse(); assert next_one() == [3, 2, 1]
    queue["waiting"].reverse(); queue["waiting"][0].update(sha="new", ok="new"); assert next_one() == [1, 2, 3]
    queue["waiting"].pop(0); assert next_one() == [2, 3]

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
        # 3 and 9 are broken, 5 and 11 fail only together, 6 and 12 conflict. 13 is on top of 1.
        special = {3: {"bad_3": ""}, 9: {"bad_9": ""}, 5: {"pair_a": ""}, 11: {"pair_b": ""}, 6: {"shared": "6\n"}, 12: {"shared": "12\n"}}
        for n in range(1, count + 1):
            sh("git", "checkout", "-q", "-B", f"b{n}", "b1" if n == 13 else "origin/main", cwd=seed); commit(f"Change {n}", **{f"file{n}": "x", **special.get(n, {})})
            sh("git", "push", "-q", "origin", f"b{n}", cwd=seed); pulls[n] = sh("git", "rev-parse", "HEAD", cwd=seed)
        (home / "shas.json").write_text(json.dumps(pulls))
        (home / "pulls.json").write_text(json.dumps({n: {"branch": f"b{n}", "sha": sha, "state": "open"} for n, sha in pulls.items() if n % 2 == 0}))
        processes = []
        for n in range(1, 3 if few else count + 1):
            clone = home / f"machine{n}"; sh("git", "clone", "-q", hub, clone, cwd=home); (clone / ".sim").mkdir()
            env = {**os.environ, "MERGE_ROOT": str(clone), "MERGE_HERE": "1"}
            processes.append(subprocess.Popen([sys.executable, __file__, "machine", home, str(n), *["few"][:few]], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True))
        started = time.time()
        # Machines that vanish in the middle of a test. Their pull requests stay in the queue, and others go on.
        gone = set() if few else {2, 7}
        time.sleep(6)
        # As people start it, which the machines here don't.
        clone = home / "machine1"; shown = subprocess.run([sys.executable, HERE / "merge.py", "--queue"], env={**os.environ, "MERGE_ROOT": str(clone), "MERGE_HERE": "1"}, capture_output=True, text=True)
        assert not shown.returncode and "Change " in shown.stdout, shown
        def hold(minutes): subprocess.run([sys.executable, HERE / "merge.py", "--hold", minutes, "a release"], env={**os.environ, "MERGE_ROOT": str(clone), "MERGE_HERE": "1"}, check=True)
        if "OLDER" not in os.environ:
            hold("1"); time.sleep(3)  # for what was landing just then
            still = sh("git", "rev-parse", "main", cwd=hub); time.sleep(8)
            assert sh("git", "rev-parse", "main", cwd=hub) == still, "main moved although it was held"
            hold("0")
        [processes[n - 1].kill() for n in gone]
        output = "".join(p.communicate(timeout=300)[0] for p in processes)
        gone.add(int((home / "vanished").read_text()))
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
        queue, opened = json.loads(sh("git", "show", "merge-queue:queue.json", cwd=hub)), json.loads((home / "pulls.json").read_text())
        for n in merged - {1}: assert [p["sha"] for p in opened.values() if p["branch"] == f"b{n}"] == [pulls[n]], f"{n} has no pull request, or more than one: {opened}"
        for n, p in opened.items(): assert int(n) < 100 or int(p["branch"][1:]) in merged, f"{p['branch']} got a pull request but isn't on main"
        if few: assert len(queue["refused"]) == count - len(merged), queue["refused"]
        else: assert set(results) == set(range(1, count + 1)) - gone and all((n in merged) == ("merged" in l) for n, l in results.items()), "a wrong answer"
        print("Everything as it should be")

if sys.argv[1:2] == ["machine"]: machine(pathlib.Path(sys.argv[2]), int(sys.argv[3]), len(sys.argv) > 4)
else:
    if "--older" in sys.argv: os.environ["OLDER"] = os.path.abspath(sys.argv[sys.argv.index("--older") + 1])
    last_suspect(); front(); stopped(); lists(); at_odds()
    for few in (False, True): main(few)
