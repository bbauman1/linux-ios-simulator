#!/usr/bin/env python3
"""Merges documents and lists that everybody edits, where git would report a conflict: see .gitattributes and merge.py.

git calls this with the common base, ours and theirs, and takes the result from ours. git's own merge comes first, so this only
looks at what it can't do. There, changes to different lines go together, those to different words of a row in a table, and rows and
items that both sides have added, also scenes in a test app's flow.json. Sentences and code stay a conflict, because joining them can make nonsense."""
import difflib, json, re, subprocess, sys, tempfile

def edits(base, new):
    """What `new` changes in `base`: (start, end, replacement)."""
    return [(a, b, new[c:d]) for tag, a, b, c, d in difflib.SequenceMatcher(None, base, new, autojunk=False).get_opcodes() if tag != "equal"]

def together(base, ours, theirs, add):
    """`base` with the changes of both sides, or None if they are at odds. `add` joins two different insertions at one place."""
    result, at, left, right = [], 0, edits(base, ours), edits(base, theirs)
    while left or right:
        if left and right and left[0] == right[0]: change = left.pop(0); right.pop(0)
        elif left and right and left[0][0] == left[0][1] == right[0][0] == right[0][1]:
            joined = add(left.pop(0)[2], right[0][2])
            if joined is None: return None
            change = (right[0][0], right.pop(0)[1], joined)
        else: change = (left if not right or left and left[0][:2] <= right[0][:2] else right).pop(0)
        if change[0] < at: return None
        result += base[at:change[0]] + change[2]; at = change[1]
    return result + base[at:]

def words(text): return re.findall(r"\s+|\w+|[^\w\s]", text)

def is_item(line): return line.lstrip().startswith(("|", "- ", "* ")) or not line.strip()

def both_lines(ours, theirs):
    if not all(map(is_item, ours + theirs)): return None
    return ours + [line for line in theirs if line not in ours]

def merge_part(base, ours, theirs):
    """One conflict, as lists of lines."""
    lines = together(base, ours, theirs, both_lines)
    if lines is not None: return lines
    if not len(base) == len(ours) == len(theirs): return None
    result = []
    for b, o, t in zip(base, ours, theirs):
        if b == o or o == t: result.append(t); continue
        if b == t: result.append(o); continue
        if not b.startswith("|"): return None
        # Two additions at the same place of a sentence need somebody who reads it.
        line = together(words(b), words(o), words(t), lambda *_: None)
        if line is None: return None
        result.append("".join(line))
    return result

def scenes(path):
    """The scenes of a flow.json: what starts each and what it does. None for other files."""
    try: flow = json.load(open(path, encoding="utf-8"))
    except ValueError: return None
    if not isinstance(flow, dict) or not isinstance(flow.get("scenarios"), list): return None
    return [(json.dumps({k: v for k, v in scene.items() if k != "steps"}, sort_keys=True), json.dumps(scene.get("steps"))) for scene in flow["scenarios"]]

SCENE = re.compile(r"^(\s+\{.*\}),?[ \t]*(\r?\n)", re.M)

def merge_flow(base, ours, theirs):
    """Both sides usually add scenes at the end, where the comma of the last one gets in the way. True if that was all."""
    before, left, right = scenes(base), scenes(ours), scenes(theirs)
    if None in (before, left, right): return False
    with tempfile.TemporaryDirectory() as folder:
        files = [f"{folder}/{name}" for name in ("base", "ours", "theirs")]
        for path, file in zip((base, ours, theirs), files):
            text = open(path, encoding="utf-8", newline="").read()
            open(file, "w", encoding="utf-8", newline="").write(SCENE.sub(r"\1,\2", text))
        text = subprocess.run(["git", "merge-file", "-p", "--zdiff3", files[1], files[0], files[2]], capture_output=True).stdout.decode()
        def solve(match):
            parts = [part.splitlines(True) for part in match.groups()]
            if not all(SCENE.fullmatch(line) for part in parts for line in part): return match[0]
            lines = together(parts[1], parts[0], parts[2], lambda a, b: a + [line for line in b if line not in a])
            return match[0] if lines is None else "".join(lines)
        text = CONFLICT.sub(solve, text)
        # A scene that both sides added at different places is there twice.
        known, seen = set(before), set()
        def once(match):
            try: scene = json.dumps(json.loads(match[1]), sort_keys=True)
            except ValueError: return match[0]
            again = scene in seen; seen.add(scene)
            return "" if again and scene not in old else match[0]
        old = {json.dumps(scene, sort_keys=True) for scene in json.load(open(base, encoding="utf-8"))["scenarios"]}
        text = re.sub(r",([ \t]*\r?\n\s*\])", r"\1", SCENE.sub(once, text))
        open(files[0], "w", encoding="utf-8", newline="").write(text)
        result = scenes(files[0])
        if result is None: return False
        # Everything that one side added, removed or changed has to be in it, and nothing starts the same way with other steps.
        if set(result) != (set(left) & set(right)) | (set(left) - known) | (set(right) - known): return False
        added = [start for start, _ in set(result) - known]
        if len(added) != len(set(added)) or set(added) & {start for start, _ in set(result) & known}: return False
    with open(ours, "w", encoding="utf-8", newline="") as file: file.write(text)
    return True

CONFLICT = re.compile(r"^<<<<<<<[^\n]*\n(.*?)^\|\|\|\|\|\|\|[^\n]*\n(.*?)^=======\r?\n(.*?)^>>>>>>>[^\n]*(?:\n|\Z)", re.S | re.M)

def main(base, ours, theirs):
    merged = subprocess.run(["git", "merge-file", "-p", "--zdiff3", ours, base, theirs], capture_output=True)
    if merged.returncode < 0 or merged.returncode > 127: return 1
    # What looks like a conflict in a clean merge is an example in the document.
    if merged.returncode == 0:
        with open(ours, "wb") as file: file.write(merged.stdout)
        return 0
    if merge_flow(base, ours, theirs): return 0
    text = merged.stdout.decode("utf-8", "surrogateescape")
    solved, code = 0, re.compile(r"^\s*(?:```|~~~)", re.M)
    def solve(match):
        nonlocal solved
        # Code in a document isn't a list, even if its lines start like one.
        inside = len(code.findall(text[:match.start()])) % 2 or code.search(match[0])
        parts = [part.splitlines(True) for part in match.groups()]
        lines = None if inside else merge_part(parts[1], parts[0], parts[2])
        if lines is None: return match[0]
        solved += 1
        return "".join(lines)
    result = CONFLICT.sub(solve, text)
    with open(ours, "w", encoding="utf-8", errors="surrogateescape", newline="") as file: file.write(result)
    # git's number of conflicts. Anything that wasn't recognized above counts as one that is left.
    return 0 if solved == merged.returncode else 1

if __name__ == "__main__": sys.exit(main(*sys.argv[1:4]))
