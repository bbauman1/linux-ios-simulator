#!/usr/bin/env python3
"""Reads the BUILD files of a Bazel workspace, without Bazel, and prints what its iOS apps are made of as JSON.

  python3 -I read-bazel.py <workspace> [--define name=value]... [label]...

Without a label it starts at every ios_application that isn't for tests. BUILD files are written in Starlark, a part of
Python. They can only name rules here: no imports, no files but through glob, no names that begin with "__".
Rules that a workspace writes itself are listed with their attributes, and nothing of them is run."""
import ast, builtins, glob as globs, json, os, platform, re, sys


class Select:
    """A value that depends on the settings. It is worked out at the end, when every setting is known."""
    def __init__(self, parts): self.parts = parts
    def __add__(self, other): return Select(self.parts + (other.parts if isinstance(other, Select) else [other]))
    def __radd__(self, other): return Select([other] + self.parts)
    __or__, __ror__ = __add__, __radd__


class Anything:
    """Stands for a name from a repository that isn't here, such as the rules for Swift. A call in a BUILD file is a target of that kind."""
    def __init__(self, reader, name): self.reader, self.name = reader, name
    def __getattr__(self, name):
        if name.startswith("__"): raise AttributeError(name)
        return Anything(self.reader, name)
    def __add__(self, other): return other
    def __radd__(self, other): return other
    def __str__(self): return ""
    def __iter__(self): return iter(())
    def __bool__(self): return False
    def __call__(self, *args, **attributes):
        if isinstance(attributes.get("name"), str) and self.reader.package is not None: self.reader.add(self.name, attributes)
        return self


class Reader:
    def __init__(self, root, defines):
        self.root, self.defines, self.targets, self.packages, self.modules = root, defines, {}, {}, {}
        self.package, self.notes = None, []
        self.downloads = {}
        self.repositories = self.local_repositories()

    def local_repositories(self):
        """Repositories that MODULE.bazel names by a path in the workspace. Single files that it downloads go into `downloads`."""
        found, path = {}, os.path.join(self.root, "MODULE.bazel")
        if os.path.exists(path):
            for statement in ast.parse(open(path, encoding="utf-8").read()).body:
                call = getattr(statement, "value", None)
                if isinstance(call, ast.Call) and getattr(call.func, "id", "") in ("local_path_override", "local_repository"):
                    words = {k.arg: k.value.value for k in call.keywords if isinstance(k.value, ast.Constant)}
                    if "path" in words: found[words.get("module_name") or words.get("name")] = os.path.join(self.root, words["path"])
                if isinstance(call, ast.Call) and getattr(call.func, "id", "") == "http_file":
                    try: words = {k.arg: ast.literal_eval(k.value) for k in call.keywords}
                    except ValueError: continue
                    links = words.get("urls") or [words.get("url")]
                    if words.get("name") and links[0]: self.downloads[f"@{words['name']}//file:file"] = {"name": words["name"], "url": links[0], "sha256": words.get("sha256", "")}
        return found

    # MARK: Labels and folders

    def label(self, text, package):
        """Labels in one form: //folder:name, or @repository//folder:name."""
        repository = ""
        if text.startswith("@"):
            repository, _, rest = text.partition("//")
            repository = "@" + repository.lstrip("@")
            if not _: return f"{repository}//:{repository[1:]}"
            text = "//" + rest
        elif package.startswith("@"): repository = package.partition("//")[0]
        if text.startswith("//"):
            folder, colon, name = text[2:].partition(":")
            return f"{repository}//{folder}:{name if colon else folder.rsplit('/', 1)[-1]}"
        return f"{repository}//{package.partition('//')[2] if package.startswith('@') else package}:{text.lstrip(':')}"

    def folder(self, label):
        repository, _, rest = label.partition("//")
        base = self.repositories.get(repository[1:]) if repository else self.root
        return base and os.path.normpath(os.path.join(base, rest.partition(":")[0]))

    # MARK: Running files

    def names(self, package):
        allowed = ("abs all any bool dict enumerate float hash int len list max min range repr reversed sorted str tuple zip True False None print").split()
        def select(choices, no_match_error=""): return Select([choices])
        def fail(*words, **_): raise ValueError(" ".join(map(str, words)))
        def rule(**_): return Anything(self, "?")
        native = Anything(self, "native")
        known = {name: getattr(builtins, name) for name in allowed if hasattr(builtins, name)}
        known.update({"__build_class__": None, "select": select, "fail": fail, "rule": rule, "native": native, "depset": lambda items=(), **_: list(items),
                      "struct": lambda **fields: type("struct", (), fields)(), "print": lambda *_, **__: None,
                      "Label": lambda text: self.label(text, package), "type": lambda value: type(value).__name__.replace("str", "string").replace("NoneType", "None")})
        # A macro sees the files of the package that calls it.
        def here(): return package if self.package is None else self.package
        def folder(): return self.folder((here() if here().startswith("@") else "//" + here()) + ":")
        known.update({"glob": lambda *a, **k: self.glob(folder(), *a, **k), "package_name": here, "repository_name": lambda: "@",
                      "load": None, "exports_files": lambda *_, **__: None, "package": lambda **_: None, "workspace": lambda **_: None, "licenses": lambda *_: None,
                      "existing_rule": lambda name: None, "existing_rules": dict})
        for name in ("glob", "package_name", "existing_rule", "existing_rules"): setattr(native, name, known[name])
        return known

    def run(self, path, package, is_build):
        source = open(path, encoding="utf-8").read()
        tree = ast.parse(source, path)
        scope = self.names(package)
        for node in ast.walk(tree):
            if isinstance(node, (ast.Import, ast.ImportFrom, ast.ClassDef, ast.AsyncFunctionDef, ast.Global, ast.Nonlocal, ast.Try, ast.With, ast.While)):
                raise ValueError(f"{path}:{node.lineno}: not Starlark")
            if isinstance(node, ast.Attribute) and node.attr.startswith("__") or isinstance(node, ast.Name) and node.id.startswith("__"):
                raise ValueError(f"{path}:{node.lineno}: a name that begins with __")
        body = []
        for statement in tree.body:
            call = getattr(statement, "value", None)
            if isinstance(statement, ast.Expr) and isinstance(call, ast.Call) and getattr(call.func, "id", "") == "load":
                file = ast.literal_eval(call.args[0])
                wanted = {ast.literal_eval(a): ast.literal_eval(a) for a in call.args[1:]} | {k.arg: ast.literal_eval(k.value) for k in call.keywords}
                module = self.module(self.label(file, package))
                for name, original in wanted.items():
                    scope[name] = module[original] if module is not None and original in module else Anything(self, original)
            else: body.append(statement)
        class Names(dict):
            def __missing__(names, name):
                if not is_build: raise KeyError(name)
                return Anything(self, name)
        code = compile(ast.Module(body, []), path, "exec")
        scope["__builtins__"] = {}
        # Names that nothing defines are Bazel's own rules, such as filegroup.
        if is_build:
            used = {n.id for s in body for n in ast.walk(s) if isinstance(n, ast.Name)}
            for name in used - set(scope): scope[name] = Anything(self, name)
        else:
            for name in {n.id for s in body for n in ast.walk(s) if isinstance(n, ast.Name)} - set(scope): scope[name] = Anything(self, name)
        exec(code, scope)
        # A rule gets its name when it is assigned.
        for name, value in scope.items():
            if isinstance(value, Anything) and value.name == "?": value.name = name
        return scope

    def module(self, label):
        """A .bzl file, or nothing when its repository isn't here."""
        if label in self.modules: return self.modules[label]
        folder, self.modules[label] = self.folder(label), None
        path = folder and os.path.join(folder, label.partition("//")[2].partition(":")[2])
        if label.startswith("@") and folder and not os.path.exists(path): path = self.example(label) or path
        if path and os.path.exists(path):
            before, self.package = self.package, None
            try: self.modules[label] = self.run(path, label.rpartition(":")[0].removeprefix("//"), False)
            except Exception as problem: self.notes.append(f"cannot read {label}: {problem}")
            self.package = before
        return self.modules[label]

    def example(self, label):
        """Apps often leave out the folder with their own keys and show in an example what belongs in it."""
        repository, name = label.partition("//")[0][1:], label.rpartition(":")[2]
        found = [os.path.join(place, name) for place, folders, files in os.walk(self.root) if name in files and "example" in os.path.relpath(place, self.root).lower()]
        if len(found) != 1: return None
        self.notes.append(f"{self.repositories[repository]} doesn't exist, so the example in {os.path.dirname(found[0])} is used")
        self.repositories[repository] = os.path.dirname(found[0])
        return found[0]

    def read(self, label):
        """The package that a label is in."""
        package = label.rpartition(":")[0].removeprefix("//")
        if package in self.packages: return
        self.packages[package] = True
        folder = self.folder(label)
        path = folder and next((p for p in (os.path.join(folder, n) for n in ("BUILD.bazel", "BUILD")) if os.path.isfile(p)), None)
        if not path: return
        before, self.package = self.package, package
        try: self.run(path, package, True)
        except Exception as problem: self.notes.append(f"cannot read {path}: {type(problem).__name__}: {problem}")
        self.package = before

    def add(self, kind, attributes):
        label = self.label(":" + attributes["name"], self.package)
        self.targets[label] = {"label": label, "kind": kind, "package": self.package, "attributes": attributes}
        out = attributes.get("out")
        for file in [out] if isinstance(out, str) else attributes.get("outs") or []:
            if isinstance(file, str): self.targets.setdefault(self.label(":" + file, self.package), {"label": label, "kind": "output", "package": self.package, "attributes": {"of": label, "file": file}})

    def glob(self, folder, include=(), exclude=(), **_):
        """Files below a folder, without those of packages inside it."""
        if not folder: return []
        def pattern(text):
            text = re.escape(text).replace(r"\*\*/", "(?:.*/)?").replace(r"\*\*", ".*").replace(r"\*", "[^/]*")
            return re.compile(text + r"\Z")
        wanted, unwanted, found = [pattern(p) for p in include], [pattern(p) for p in exclude], []
        bases = {p.split("*")[0].rpartition("/")[0] for p in include}
        bases = [b for b in bases if not any(b != o and (o == "" or b.startswith(o + "/")) for o in bases)]
        for base in bases:
            for place, folders, files in os.walk(os.path.join(folder, base)):
                if place != folder and ("BUILD" in files or "BUILD.bazel" in files): folders[:] = []; continue
                folders.sort()
                for name in files:
                    path = os.path.relpath(os.path.join(place, name), folder)
                    if any(p.match(path) for p in wanted) and not any(p.match(path) for p in unwanted): found.append(path)
        return sorted(found)

    # MARK: Settings

    MACHINE = "arm64" if platform.machine() in ("aarch64", "arm64") else "x86_64"
    CONDITIONS = re.compile(r"ios|simulator|sim_|x86_64|apple|os:ios|debug|dbg")

    def holds(self, condition, package):
        if "conditions:default" in condition: return False
        label = self.label(condition, package)
        name = label.partition("//")[2]
        if label.startswith("@") and label.partition("//")[0][1:] not in self.repositories:
            return name in ("os:ios", "cpu:x86_64", "apple:ios", "apple:ios_x86_64", "apple:ios_sim_arm64", "conditions:ios", "conditions:darwin") or name.endswith(":ios_simulator")
        self.read(label)
        target = self.targets.get(label)
        if not target or target["kind"] != "config_setting": return False
        values = target["attributes"]
        for key, value in (values.get("values") or {}).items():
            if {"compilation_mode": "dbg", "cpu": "ios_sim_arm64", "apple_platform_type": "ios"}.get(key, self.defines.get(key)) != value: return False
        for key, value in (values.get("define_values") or {}).items():
            if self.defines.get(key) != value: return False
        for flag, value in (values.get("flag_values") or {}).items():
            flag = self.label(flag, target["package"]); self.read(flag)
            default = self.targets.get(flag, {"attributes": {}})["attributes"].get("build_setting_default")
            if str(self.defines.get(flag, default)).lower() != str(value).lower(): return False
        return all(self.holds(c, target["package"]) for c in values.get("constraint_values") or [])

    def settle(self, value, package):
        """A value with its selects decided."""
        if isinstance(value, Select):
            result = None
            for part in value.parts:
                if isinstance(part, dict):
                    hit = part
                    if any(":" in str(c) for c in part):  # A simulator is both the ARM one and the Intel one here, so a condition that names this machine's kind wins.
                        hits = sorted((c for c in map(str, part) if self.holds(c, package)), key=lambda c: self.MACHINE not in c)
                        hit = next((v for c, v in part.items() if hits and str(c) == hits[0]), None)
                    if hit is None: hit = next((v for c, v in part.items() if "conditions:default" in str(c)), None)
                    part = hit
                part = self.settle(part, package)
                if part is not None: result = part if result is None else {**result, **part} if isinstance(part, dict) else result + part
            return result
        if isinstance(value, (list, tuple)): return [self.settle(v, package) for v in value]
        if isinstance(value, dict): return {str(k): self.settle(v, package) for k, v in value.items()}
        return value if isinstance(value, (str, int, float, bool, type(None))) else None

    LABELS = ("deps", "private_deps", "srcs", "hdrs", "textual_hdrs", "non_arc_srcs", "frameworks", "extensions", "resources", "data", "infoplists", "strings", "app_icons", "alternate_icons",
              "structured_resources", "runtime_deps", "implementation_deps", "exports", "tools", "src", "entitlements", "watch_application", "sdk", "bundle_imports", "plugins", "launch_storyboard", "additional_compiler_inputs", "swiftc_inputs")

    def closure(self, starts):
        result, waiting = {}, list(starts)
        while waiting:
            label = waiting.pop()
            if label in result: continue
            self.read(label)
            target = self.targets.get(label)
            if label in self.downloads: result[label] = {"kind": "http_file", "attributes": self.downloads[label]}; continue
            if not target:
                folder, name = self.folder(label), label.rpartition(":")[2]
                path = folder and os.path.join(folder, name)
                result[label] = {"kind": "file", "path": path} if path and os.path.exists(path) else {"kind": "missing"}
                continue
            package = target["package"]
            attributes = {k: self.settle(v, package) for k, v in target["attributes"].items() if k not in ("visibility", "tags")}
            for key in self.LABELS:
                value = attributes.get(key)
                if isinstance(value, str): attributes[key] = self.label(value, package); waiting.append(attributes[key])
                elif isinstance(value, list):
                    attributes[key] = [self.label(v, package) for v in value if isinstance(v, str)]; waiting += attributes[key]
            if target["kind"] == "output": waiting.append(attributes["of"])
            result[label] = {"kind": target["kind"], "folder": self.folder(label), "attributes": {k: v for k, v in attributes.items() if v is not None}}
        return result

    def apps(self):
        for place, folders, files in os.walk(self.root):
            folders[:] = [f for f in folders if not f.startswith((".", "bazel-")) and f != "node_modules"]
            name = next((n for n in ("BUILD.bazel", "BUILD") if n in files), None)
            if name and "ios_application" in open(os.path.join(place, name), encoding="utf-8", errors="replace").read():
                folder = os.path.relpath(place, self.root)
                self.read(f"//{'' if folder == '.' else folder}:x")
        return sorted(l for l, t in self.targets.items() if t["kind"] == "ios_application" and not t["attributes"].get("testonly"))


def main():
    words, defines, labels = sys.argv[1:], {}, []
    root = os.path.abspath(words.pop(0))
    while words:
        word = words.pop(0)
        if word == "--define": name, _, value = words.pop(0).partition("="); defines[name] = value
        else: labels.append(word)
    sys.setrecursionlimit(5000)
    reader = Reader(root, defines)
    apps = [reader.label(l, "") for l in labels] or reader.apps()
    json.dump({"apps": apps, "targets": reader.closure(apps), "notes": reader.notes}, sys.stdout, sort_keys=True)


main()
