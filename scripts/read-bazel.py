#!/usr/bin/env python3
"""Reads the BUILD files of a Bazel workspace, without Bazel, and prints what its iOS apps are made of as JSON.

  python3 -I read-bazel.py <workspace> [--define name=value]... [label]...
  python3 -I read-bazel.py --run <file>      runs the commands of a workspace's own rule, listed in a file

Without a label it starts at every ios_application that isn't for tests. BUILD files are written in Starlark, a part of
Python. They can only name rules here: no imports, no files but through glob, no names that begin with "__".
Rules that a workspace writes itself run here as well, and give the commands that make their files. Archives that it downloads
are fetched when something needs them, into ~/.cache/tapsim/bazel."""
import ast, builtins, glob as globs, hashlib, json, os, platform, re, shutil, subprocess, sys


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


# MARK: What a workspace's own rules work with

class Fields:
    """A struct. Names with a value only."""
    def __init__(self, **fields): self.__dict__.update(fields)
    def __eq__(self, other): return type(other) is type(self) and self.__dict__ == other.__dict__
    __hash__ = object.__hash__


class Depset(list):
    """Files in order, each once."""
    def __init__(self, direct=(), order="default", transitive=()):
        super().__init__(dict.fromkeys([*(direct or ()), *(x for t in transitive or () for x in t)]))
    def to_list(self): return list(self)


class LabelText(str):
    @property
    def package(self): return self.rpartition(":")[0].partition("//")[2]
    @property
    def name(self): return self.rpartition(":")[2]
    @property
    def repo_name(self): return self.partition("//")[0].lstrip("@")
    workspace_name = repo_name


class File:
    """A file by the path that commands use: below the workspace, or below bazel-out if a command makes it."""
    def __init__(self, path, owner, short=None, folder=False):
        self.path, self.owner, self.is_directory = path, owner, folder
        self.is_source = not path.startswith("bazel-out/")
        self.short_path = short or path.removeprefix("bazel-out/")
        self.root = Fields(path="" if self.is_source else "bazel-out")
        self.basename, self.dirname = os.path.basename(path), os.path.dirname(path)
        self.extension = os.path.splitext(path)[1].removeprefix(".")
    def __eq__(self, other): return isinstance(other, File) and self.path == other.path
    def __hash__(self): return hash(self.path)
    def __str__(self): return self.path


class Provider:
    """A kind of result that rules hand on. With `init` a function fills its fields."""
    def __init__(self, doc="", fields=None, init=None): self.init = init
    def __call__(self, *args, **fields):
        if self.init: fields = self.init(*args, **fields)
        result = Fields(**fields); result.__dict__["provider of"] = self
        return result


class Target:
    """What a rule sees of a target that it depends on."""
    def __init__(self, label, results): self.label, self.results = label, results
    def __contains__(self, provider): return provider in self.results
    def __getitem__(self, provider):
        if provider not in self.results: raise ValueError(f"{self.label} lacks a result that a rule asks for")
        return self.results[provider]
    @property
    def files(self): return self.results[DefaultInfo].files


DefaultInfo, OutputGroupInfo = Provider(), Provider()


class Attribute:
    def __init__(self, kind, default=None, single=False): self.kind, self.default, self.single = kind, default, single


class Attributes:
    """`attr` in a .bzl file."""
    EMPTY = {"string": "", "int": 0, "bool": False, "string_list": [], "int_list": [], "label_list": [], "output_list": [], "string_dict": {}, "string_list_dict": {}, "label_keyed_string_dict": {}, "string_keyed_label_dict": {}}
    def __getattr__(self, kind):
        if kind.startswith("__"): raise AttributeError(kind)
        return lambda default=None, allow_single_file=None, **_: Attribute(kind, self.EMPTY.get(kind) if default is None else default, bool(allow_single_file))


class Arguments:
    """`ctx.actions.args()`"""
    def __init__(self): self.words = []
    def add(self, *words, format=None, **_):
        words = [word(w) for w in words]
        if format: words[-1] = format.replace("%s", words[-1])
        self.words += words; return self
    def add_all(self, *values, before_each=None, format_each=None, map_each=None, omit_if_empty=True, uniquify=False, **_):
        name, items = (word(values[0]), values[1]) if len(values) > 1 else (None, values[0])
        items = self.texts(items, map_each, format_each, uniquify)
        if items or not omit_if_empty: self.words += [name] if name else []
        for item in items: self.words += ([word(before_each)] if before_each else []) + [item]
        return self
    def add_joined(self, *values, join_with, map_each=None, format_each=None, format_joined=None, omit_if_empty=True, uniquify=False, **_):
        name, items = (word(values[0]), values[1]) if len(values) > 1 else (None, values[0])
        items = self.texts(items, map_each, format_each, uniquify)
        if items or not omit_if_empty: self.words += ([name] if name else []) + [(format_joined or "%s").replace("%s", join_with.join(items))]
        return self
    def texts(self, items, change, form, once):
        found = []
        for item in items:
            made = change(item) if change else item
            found += [word(m) for m in (made if isinstance(made, list) else [] if made is None else [made])]
        if form: found = [form.replace("%s", f) for f in found]
        return list(dict.fromkeys(found)) if once else found
    def use_param_file(self, *_, **__): return self
    def set_param_file_format(self, *_, **__): return self


def files_of(tools): return [f for t in tools or () for f in (t.files if isinstance(t, Target) else [t])]


def word(value): return value.path if isinstance(value, File) else str(value)


class Actions:
    """`ctx.actions`: notes the commands instead of running them."""
    def __init__(self, label, package): self.label, self.package, self.done = label, package, []
    def declare_file(self, name, sibling=None):
        return File(f"{sibling.dirname}/{name}" if sibling else os.path.normpath(f"bazel-out/{self.package}/{name}"), self.label)
    def declare_directory(self, name, sibling=None): f = self.declare_file(name, sibling=sibling); f.is_directory = True; return f
    def args(self): return Arguments()
    def note(self, step, outputs, inputs=()):
        inputs = [w for w in map(word, inputs) if not w.startswith("/")]
        self.done.append({**step, "inputs": inputs, "outputs": [o.path for o in outputs], "folders": [o.path for o in outputs if o.is_directory]})
    def words(self, arguments): return [w for a in arguments for w in (a.words if isinstance(a, Arguments) else [word(a)])]
    def run_shell(self, outputs, command, inputs=(), tools=(), arguments=(), env=None, **_):
        self.note({"command": ["/bin/bash", "-c", command, "", *self.words(arguments)], "environment": env or {}}, outputs, [*inputs, *files_of(tools)])
    def run(self, outputs, executable, inputs=(), tools=(), arguments=(), env=None, **_):
        self.note({"command": [word(executable), *self.words(arguments)], "environment": env or {}}, outputs, [executable, *inputs, *files_of(tools)])
    def write(self, output, content, is_executable=False, **_):
        self.note({"text": "\n".join(content.words) + "\n" if isinstance(content, Arguments) else content, "program": is_executable}, [output])
    def expand_template(self, template, output, substitutions={}, is_executable=False, **_):
        self.note({"template": template.path, "changes": [[k, v] for k, v in substitutions.items()], "program": is_executable}, [output], [template])
    def symlink(self, output, target_file=None, target_path=None, **_): self.note({"command": ["cp", "-rL", word(target_file or target_path), output.path], "environment": {}}, [output], [target_file or target_path])
    def do_nothing(self, *_, **__): pass


class Rule(Anything):
    """A rule that the workspace writes itself."""
    def __init__(self, reader, implementation=None, attrs=None, build_setting=None, outputs=None, home="", **_):
        super().__init__(reader, "?")
        self.implementation, self.attrs, self.home = None if build_setting is not None else implementation, attrs if isinstance(attrs, dict) else {}, home
        self.outputs = outputs if isinstance(outputs, dict) else {}
    def __bool__(self): return True
    def __call__(self, *args, **attributes):
        if isinstance(attributes.get("name"), str) and self.reader.package is not None: self.reader.add(self.name, attributes, self)
        return None


class Path(str):
    """A path for a rule that makes a repository."""
    @property
    def dirname(self): return Path(os.path.dirname(self))
    @property
    def basename(self): return os.path.basename(self)
    @property
    def exists(self): return os.path.exists(self)
    def get_child(self, *names): return Path(os.path.join(self, *names))
    def readdir(self): return [self.get_child(n) for n in sorted(os.listdir(self))]


class Reader:
    def __init__(self, root, defines):
        self.root, self.defines, self.targets, self.packages, self.modules = root, defines, {}, {}, {}
        self.package, self.notes = None, []
        self.downloads, self.archives, self.evaluated, self.crates, self.locks = {}, {}, {}, {}, {}
        self.repositories = self.local_repositories()

    def local_repositories(self):
        """Repositories that MODULE.bazel names by a path in the workspace. Single files that it downloads go into `downloads`, archives
        and what the workspace's own rules make into `archives`."""
        found, rules, known, path = {}, {}, {}, os.path.join(self.root, "MODULE.bazel")
        def value(node): return known[node.id] if isinstance(node, ast.Name) and node.id in known else ast.literal_eval(node)
        if os.path.exists(path):
            for statement in ast.parse(open(path, encoding="utf-8").read()).body:
                call = getattr(statement, "value", None)
                name = statement.targets[0].id if isinstance(statement, ast.Assign) and isinstance(statement.targets[0], ast.Name) else None
                kind = getattr(call.func, "id", "") if isinstance(call, ast.Call) else ""
                if kind == "use_repo_rule" and name:
                    rules[name] = [getattr(a, "value", "") for a in call.args]; continue
                if name:
                    try: known[name] = value(call)
                    except ValueError: pass
                if isinstance(call, ast.Call) and isinstance(call.func, ast.Attribute):
                    words = {k.arg: ast.literal_eval(k.value) for k in call.keywords if k.arg and not any(isinstance(n, (ast.Name, ast.Call)) for n in ast.walk(k.value))}
                    if call.func.attr == "spec" and "package" in words:
                        for repository in words.get("repositories") or ["crates"]: self.crates.setdefault(repository, {})[words["package"]] = words
                    elif call.func.attr == "from_specs": self.locks[words.get("name", "crates")] = words.get("cargo_lockfile")
                if not kind: continue
                words = {}
                for k in call.keywords:
                    try: words[k.arg] = value(k.value)
                    except ValueError: pass
                file, original = rules.get(kind, ["", kind])[:2]
                if kind in ("local_path_override", "local_repository"):
                    if "path" in words: found[words.get("module_name") or words.get("name")] = os.path.join(self.root, words["path"])
                elif original == "http_file":
                    links = words.get("urls") or [words.get("url")]
                    if words.get("name") and links[0]: self.downloads[f"@{words['name']}//file:file"] = {"name": words["name"], "url": links[0], "sha256": words.get("sha256", "")}
                elif original in ("http_archive", "new_git_repository") or file and not file.startswith("@"):
                    if words.get("name"): self.archives[words["name"]] = (original, file, words)
        return found

    # MARK: Repositories that are made when something needs them

    CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "tapsim", "bazel")
    MAC = re.compile(r"(?:darwin|macos|macosx|mac|osx)[-_.]?(?:aarch64|arm64|x86_64|x64|amd64|universal|all)|(?:aarch64|arm64|x86_64)[-_](?:apple-darwin|darwin|macos)|darwin|macos", re.I)

    def repository(self, name):
        if name in self.repositories or name not in self.archives: return self.repositories.get(name)
        kind, file, words = self.archives.pop(name)
        try: self.repositories[name] = self.unpack(name, words) if kind == "http_archive" else self.make(name, kind, file, words)
        except Exception as problem: self.notes.append(f"cannot make the repository {name}: {problem}")
        return self.repositories.get(name)

    def place(self, name, words, more=""):
        return os.path.join(self.CACHE, name + "-" + hashlib.sha256((json.dumps(words, sort_keys=True, default=str) + more).encode()).hexdigest()[:16])

    def for_here(self, link):
        """Programs for a Mac don't run on Linux. Projects often publish both under names that differ in this one word."""
        found = self.MAC.search(link)
        if sys.platform != "linux" or not found: return None
        arm = self.MACHINE == "arm64"
        for other in (("linux_aarch64", "linux-aarch64", "linux_arm64", "linux-arm64", "arm64-linux", "aarch64-linux", "aarch64-unknown-linux-gnu") if arm else
                      ("linux", "linux_x86_64", "linux-x86_64", "x86_64-linux", "linux-x64", "linux_x64", "linux-amd64", "linux_amd64", "x86_64-unknown-linux-gnu", "linux64")):
            new = link.replace(found[0], other)
            if subprocess.run(["curl", "-fsIL", "--max-time", "30", "-o", "/dev/null", new]).returncode == 0: return found[0], other, new
        return None

    def unpack(self, name, words):
        home = self.place(name, words, self.MACHINE)
        if os.path.exists(home + "/.complete"): return home
        links, prefix, sums = words.get("urls") or [words["url"]], words.get("strip_prefix", ""), words.get("sha256", "")
        other = self.for_here(links[0])
        if other: links, prefix, sums = [other[2]], prefix.replace(other[0], other[1]), ""
        shutil.rmtree(home, ignore_errors=True); os.makedirs(home)
        archive = os.path.join(home, ".archive-" + os.path.basename(links[0]))
        for link in links:
            if subprocess.run(["curl", "-fsSL", "--retry", "3", "-o", archive, link]).returncode == 0: break
        else: raise ValueError("could not download " + links[0])
        if sums and hashlib.file_digest(open(archive, "rb"), "sha256").hexdigest() != sums: raise ValueError(f"{links[0]} has another checksum than MODULE.bazel says")
        depth = len([p for p in prefix.split("/") if p])
        if archive.endswith((".zip", ".jar", ".aar")):
            subprocess.run(["unzip", "-q", archive, "-d", home + "/.all"], check=True); inside = os.path.join(home, ".all", prefix)
            for n in os.listdir(inside): os.rename(os.path.join(inside, n), os.path.join(home, n))
            shutil.rmtree(home + "/.all")
        else: subprocess.run(["tar", "-xf", archive, "-C", home, *([f"--strip-components={depth}", prefix] if depth else [])], check=True)
        os.remove(archive)
        if words.get("build_file_content"): open(home + "/BUILD.bazel", "w").write(words["build_file_content"])
        elif words.get("build_file"): shutil.copy(self.path(self.label(words["build_file"], "")), home + "/BUILD.bazel")
        open(home + "/.complete", "w").write(f"{links[0]}\n")
        return home

    def path(self, label):
        folder = self.folder(label)
        if not folder: raise ValueError(f"{label} isn't here")
        return os.path.join(folder, label.rpartition(":")[2])

    def make(self, name, kind, file, words):
        """A repository that one of the workspace's own rules writes."""
        rule = (self.module(self.label(file, "")) or {}).get(kind)
        if not isinstance(rule, Rule) or not rule.implementation: raise ValueError(f"{kind} isn't a rule")
        read, home = [], None
        def path(p):
            if isinstance(p, Path): return p
            if str(p).startswith(("//", "@")): found = Path(self.path(p)); read.append(found); return found
            return Path(os.path.join(home, p))
        def sources(): return "".join(hashlib.sha256(open(p, "rb").read()).hexdigest() for p in dict.fromkeys(read) if os.path.isfile(p))
        home = self.place(name, words, self.MACHINE + file)
        if os.path.exists(home + "/.complete"):
            stamp = json.load(open(home + "/.complete")); read[:] = stamp["read"]
            if stamp["sources"] == sources(): return home
            read.clear()
        shutil.rmtree(home, ignore_errors=True); os.makedirs(home)
        def write(target, content="", executable=True, **_):
            target = path(target); os.makedirs(os.path.dirname(target), exist_ok=True); open(target, "w").write(content)
            if executable: os.chmod(target, 0o755)
        def execute(arguments, timeout=600, environment=None, working_directory="", **_):
            r = subprocess.run([str(a) for a in arguments], capture_output=True, text=True, timeout=timeout, env={**os.environ, **(environment or {})}, cwd=os.path.join(home, working_directory))
            return Fields(return_code=r.returncode, stdout=r.stdout, stderr=r.stderr)
        values = {k: words.get(k, a.default) for k, a in rule.attrs.items()}
        rule.implementation(Fields(name=name, attr=Fields(name=name, **values), path=path, file=write, execute=execute, watch=path, watch_tree=lambda *_: None, report_progress=lambda *_: None,
                                   read=lambda p, **_: open(path(p)).read(), which=lambda n: (w := shutil.which(n)) and Path(w), symlink=lambda a, b: os.symlink(path(a), path(b)),
                                   os=Fields(name="linux" if sys.platform == "linux" else "mac os x", arch="aarch64" if self.MACHINE == "arm64" else "amd64", environ=dict(os.environ))))
        json.dump({"read": read, "sources": sources()}, open(home + "/.complete", "w"))
        return home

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
        base = self.repository(repository[1:]) if repository else self.root
        return base and os.path.normpath(os.path.join(base, rest.partition(":")[0]))

    # MARK: Running files

    def names(self, package):
        allowed = ("abs all any bool dict enumerate float hash int len list max min range repr reversed sorted str tuple zip True False None print").split()
        def select(choices, no_match_error=""): return Select([choices])
        def fail(*words, **_): raise ValueError(" ".join(map(str, words)))
        def rule(implementation=None, **words): return Rule(self, implementation, home=package, **words)
        native = Anything(self, "native")
        known = {name: getattr(builtins, name) for name in allowed if hasattr(builtins, name)}
        known.update({"__build_class__": None, "select": select, "fail": fail, "rule": rule, "native": native, "depset": Depset, "attr": Attributes(), "provider": Provider, "repository_rule": rule,
                      "DefaultInfo": DefaultInfo, "OutputGroupInfo": OutputGroupInfo, "struct": lambda **fields: Fields(**fields), "print": lambda *_, **__: None,
                      "Label": lambda text: LabelText(self.label(text, package)), "type": lambda value: type(value).__name__.replace("str", "string").replace("NoneType", "None")})
        # A macro sees the files of the package that calls it.
        def here(): return package if self.package is None else self.package
        def folder(): return self.folder((here() if here().startswith("@") else "//" + here()) + ":")
        known.update({"hasattr": lambda value, name: not name.startswith("__") and hasattr(value, name), "getattr": lambda value, name, *other: getattr(value, name, *other) if not name.startswith("__") else fail(name)})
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

    def add(self, kind, attributes, rule=None):
        label = self.label(":" + attributes["name"], self.package)
        self.targets[label] = {"label": label, "kind": kind, "package": self.package, "attributes": attributes, "rule": rule}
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

    # MARK: The workspace's own rules

    def shown(self, path):
        """A path as commands see it, from the workspace's folder."""
        return os.path.relpath(path, self.root) if path.startswith(self.root + "/") else path

    def results(self, label):
        """What a target hands on to the rules that depend on it."""
        label = LabelText(label)
        if label in self.evaluated:
            if self.evaluated[label] is None: raise ValueError(f"{label} needs itself")
            return self.evaluated[label]
        self.evaluated[label] = None; self.read(label); target = self.targets.get(label); home = f"bazel-out/{label.lstrip('@').replace('//', '/', 1).rpartition(':')[0].lstrip('/')}"
        def files(names): return Depset([f for n in names for f in self.results(self.label(n, target["package"]))[DefaultInfo].files])
        groups = {}
        if label in self.downloads: d = self.downloads[label]; made = [File(f"bazel-out/external/{d['name']}/{d['url'].rpartition('/')[2]}", label)]
        elif not target: made = [File(self.shown(p), label)] if os.path.exists(p := self.path(label)) else []
        else:
            kind, attributes = target["kind"], {k: self.settle(v, target["package"]) for k, v in target["attributes"].items()}
            if target.get("rule") and target["rule"].implementation:
                self.evaluated[label] = self.evaluate(label, target, attributes); return self.evaluated[label]
            if kind in self.RUST: self.evaluated[label] = self.rust(label, target); return self.evaluated[label]
            if kind == "output": made = [File(f"{home}/{attributes['file'].lstrip(':')}", attributes["of"])]
            elif kind == "genrule": made = [File(f"{home}/{o.lstrip(':')}", label) for o in attributes.get("outs") or [attributes["out"]]]
            elif kind in ("filegroup", "apple_resource_group"):
                group = attributes.get("output_group")
                if group: made = [f for n in attributes.get("srcs") or [] for f in getattr(self.results(self.label(n, target["package"])).get(OutputGroupInfo), group, [])]
                else: made = files(attributes.get("srcs") or [])
            elif kind == "cc_library": made = [File(f"{home}/lib{label.name}.a", label)]
            elif kind in ("swift_binary", "cc_binary", "sh_binary", "py_binary"): made = [File(f"{home}/{label.name}", label)]
            else: made = []
        self.evaluated[label] = {DefaultInfo: Fields(files=Depset(made)), **groups}
        return self.evaluated[label]

    RUST = {"rust_static_library": ("lib", "staticlib", "lib{}.a"), "rust_shared_library": ("lib", "cdylib", "lib{}.so"), "rust_binary": ("bin", "", "{}")}

    def cargo(self): return shutil.which("cargo") or (p if os.path.exists(p := os.path.expanduser("~/.cargo/bin/cargo")) else None)

    def rust(self, label, target):
        """Rust is built by cargo, from a manifest that says what the rule says. Crates come from crates.io, in the versions of MODULE.bazel."""
        cargo = self.cargo()
        if not cargo: raise ValueError("it needs Rust (https://rustup.rs), which isn't installed")
        actions, needs, inputs, seen, lock = Actions(label, label.package), [], [], {}, []
        def quoted(value): return json.dumps(value)
        def manifest(label):
            """Writes the manifest of one rule and of the rules that it uses. Gives the folder."""
            if label in seen: return seen[label]
            self.read(label); target = self.targets.get(label)
            if not target: raise ValueError(f"{label} isn't here")
            a = {k: self.settle(v, target["package"]) for k, v in target["attributes"].items()}; kind = self.RUST.get(target["kind"], ("lib", "rlib", ""))
            name = a.get("crate_name") or label.name.replace("-", "_"); seen[label] = (name, f"{label.package}/{label.name}.cargo")
            sources = [self.label(s, target["package"]) for s in [*(a.get("srcs") or []), *(a.get("compile_data") or [])]]; needs.extend(sources)
            files = [f for s in sources for f in self.results(s)[DefaultInfo].files]; inputs.extend(files)
            roots = [self.label(a["crate_root"], target["package"])] if a.get("crate_root") else [s for s in sources if s.endswith(("/lib.rs", ":lib.rs", "/main.rs", ":main.rs"))] or sources[:1]
            root = self.path(roots[0]); flags = a.get("rustc_flags") or []
            text = [f"[package]\nname = {quoted(name)}\nversion = {quoted(a.get('version') or '0.0.0')}\nedition = {quoted(a.get('edition') or '2021')}\n"]
            text.append((f"[lib]\ncrate-type = [{quoted(kind[1])}]\n" if kind[0] == "lib" else "[[bin]]\n") + f"name = {quoted(name)}\npath = {quoted(root)}\n")
            features = a.get("crate_features") or []
            if features: text.append("[features]\ndefault = " + quoted(features) + "\n" + "".join(f"{quoted(f)} = []\n" for f in features))
            used = []
            for d in [*(a.get("deps") or []), *(a.get("proc_macro_deps") or [])]:
                d = LabelText(self.label(d, target["package"])); known = self.crates.get(d.repo_name)
                if known is not None:
                    spec = known.get(d.name)
                    if not spec: raise ValueError(f"MODULE.bazel doesn't say which {d.name} it wants")
                    used.append(f"{quoted(d.name)} = {{ version = {quoted(spec.get('version', '*'))}, default-features = {quoted(spec.get('default_features', True))}, features = {quoted(spec.get('features') or [])} }}\n")
                    if self.locks.get(d.repo_name): lock[:] = [self.path(self.label(self.locks[d.repo_name], ""))]
                else:
                    other, folder = manifest(d); used.append(f"{other} = {{ path = {quoted(os.path.relpath(folder, seen[label][1]))} }}\n")
            if used: text.append("[dependencies]\n" + "".join(used))
            options = dict(re.findall(r"-C\s*([\w-]+)=(\S+)", " ".join(flags)))
            text.append("[profile.release]\n" + "".join(f"{k} = {v if v.isdigit() else quoted(v)}\n" for k, v in options.items() if k in ("opt-level", "codegen-units", "panic")) + "[workspace]\n")
            out = File(f"bazel-out/{seen[label][1]}/Cargo.toml", label); actions.write(out, "\n".join(text)); inputs.append(out)
            return seen[label]
        name, folder = manifest(label); kind = self.RUST[target["kind"]]; made = File(f"bazel-out/{label.package}/{kind[2].format(label.name)}", label)
        environment = {}
        for f in self.settle(target["attributes"].get("rustc_env_files"), target["package"]) or []:
            environment.update(line.strip().replace("${pwd}", self.root).split("=", 1) for line in open(self.path(self.label(f, target["package"]))) if "=" in line)
        script = f'cd "bazel-out/{folder}" || exit 1\n' + (f'[ -e Cargo.lock ] || cp "{lock[0]}" Cargo.lock\n' if lock and os.path.exists(lock[0]) else "") + \
            f'"{cargo}" build --release --quiet --target-dir target || exit 1\ncd "$OLDPWD" && cp "bazel-out/{folder}/target/release/{kind[2].format(name)}" "{made.path}"\nrm -rf "bazel-out/{folder}/target"'
        actions.run_shell(outputs=[made], command=script, inputs=inputs, env=environment)
        target["done"] = {"actions": actions.done, "files": [made.path], "needs": list(dict.fromkeys(needs))}
        return {DefaultInfo: Fields(files=Depset([made]))}

    def evaluate(self, label, target, attributes):
        """Runs a rule's own function and keeps the commands that it asks for."""
        rule, package, values, file, several, needs = target["rule"], target["package"], {"name": label.name}, {}, {}, []
        def seen(text, place):
            name = LabelText(self.label(text, place)); needs.append(name); return Target(name, self.results(name))
        for name, attribute in rule.attrs.items():
            own = attributes.get(name); place = rule.home if own is None else package; value = self.settle(attribute.default, place) if own is None else own
            if callable(attribute.default) and own is None: value = None
            if attribute.kind == "label":
                value = seen(value, place) if value else None; found = value.files.to_list() if value else []
                several[name], file[name] = found, found[0] if len(found) == 1 else None
            elif attribute.kind == "label_list": value = [seen(v, place) for v in value or []]; several[name] = [f for v in value for f in v.files]
            elif attribute.kind == "label_keyed_string_dict": value = {seen(k, place): v for k, v in (value or {}).items()}; several[name] = [f for v in value for f in v.files]
            elif attribute.kind == "output": value = LabelText(self.label(value, package)) if value else None
            values[name] = value
        actions = Actions(label, label.package); program = {k: f for k, f in file.items() if f}
        out = Fields(**{k: actions.declare_file(v.name) for k, v in values.items() if rule.attrs.get(k, Attribute("")).kind == "output" and v},
                     **{k: actions.declare_file(re.sub(r"%\{(\w+)\}", lambda m: str(values.get(m[1], "")), text)) for k, text in rule.outputs.items()})
        got = rule.implementation(Fields(label=label, attr=Fields(**values), file=Fields(**file), files=Fields(**several), executable=Fields(**program), outputs=out, actions=actions, workspace_name="_main",
                                         bin_dir=Fields(path="bazel-out"), genfiles_dir=Fields(path="bazel-out"), var={"BINDIR": "bazel-out", "GENDIR": "bazel-out", "COMPILATION_MODE": "dbg", "TARGET_CPU": "ios_sim_arm64", **self.defines}, features=[], disabled_features=[],
                                         expand_location=lambda text, *_: re.sub(r"\$\((?:location|execpath|rootpath|locations|execpaths) ([^)]*)\)", lambda m: " ".join(f.path for f in self.results(self.label(m[1], package))[DefaultInfo].files), text),
                                         expand_make_variables=lambda _, text, more: text, runfiles=lambda *_, **__: Fields(merge=lambda *_: None)))
        results = {r.__dict__["provider of"]: r for r in (got if isinstance(got, (list, tuple)) else [got] if got else []) if isinstance(r, Fields) and "provider of" in r.__dict__}
        info = results.setdefault(DefaultInfo, DefaultInfo()); info.__dict__["files"] = Depset(getattr(info, "files", None) or out.__dict__.values())
        target["done"] = {"actions": actions.done, "files": [f.path for f in info.files], "needs": list(dict.fromkeys(needs))}
        return results

    LABELS = ("deps", "private_deps", "srcs", "hdrs", "textual_hdrs", "non_arc_srcs", "frameworks", "extensions", "resources", "data", "infoplists", "strings", "app_icons", "alternate_icons",
              "structured_resources", "runtime_deps", "implementation_deps", "exports", "tools", "src", "entitlements", "watch_application", "sdk", "bundle_imports", "plugins", "launch_storyboard", "xcframework_imports", "framework_imports", "additional_compiler_inputs", "swiftc_inputs")

    def closure(self, starts):
        result, waiting = {}, list(starts)
        while waiting:
            label = waiting.pop()
            if label.startswith("@rules_rust//rust/toolchain:current_cargo") and self.cargo():
                # Commands put the workspace's folder in front of its path.
                made = "bazel-out/external/rules_rust/cargo"
                step = {"text": f'#!/bin/sh\nexec "{self.cargo()}" "$@"\n', "program": True, "inputs": [], "outputs": [made], "folders": []}
                result[label] = {"kind": "rule", "folder": self.root, "attributes": {"name": "cargo", "actions": [step], "files": [made], "needs": []}}; continue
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
            group = target["kind"] == "filegroup" and self.settle(target["attributes"].get("output_group"), package)
            if (target.get("rule") and target["rule"].implementation) or group or target["kind"] in self.RUST:
                try:
                    made = self.results(label)
                    done = target.get("done") or {"actions": [], "files": [f.path for f in made[DefaultInfo].files], "needs": [self.label(n, package) for n in self.settle(target["attributes"].get("srcs"), package) or []]}
                    if done["files"] or done["actions"]:
                        result[label] = {"kind": "rule", "folder": self.folder(label), "attributes": {"name": label.rpartition(":")[2], **done}}; waiting += done["needs"]; continue
                except Exception as problem: self.notes.append(f"the rule {target['kind']} failed for {label}: {type(problem).__name__}: {problem}")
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


def run(listing):
    """Runs the commands of a rule in this folder, several at a time, and only those with something new. `listing` is a file with them."""
    from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
    steps = json.load(open(listing)); maker = {o: n for n, step in enumerate(steps) for o in step["outputs"]}; written = listing + ".done"
    old = json.load(open(written)) if os.path.exists(written) else {}; done = {}
    def work(step):
        key = hashlib.sha256(json.dumps(step, sort_keys=True).encode()).hexdigest(); name = step["outputs"][0]
        if old.get(name) == key and all(os.path.exists(o) for o in step["outputs"]):
            made = min(os.path.getmtime(o) for o in step["outputs"])
            if all(os.path.exists(i) and os.path.getmtime(i) <= made for i in step["inputs"]): done[name] = key; return
        for o in step["outputs"]:
            os.makedirs(o if o in step["folders"] else os.path.dirname(o), exist_ok=True)
        if "command" in step:
            r = subprocess.run(step["command"], env={**os.environ, **step["environment"]}, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
            if r.returncode: raise SystemExit(f"{r.stdout.strip()[-6000:]}\nThe command for {name} ended with {r.returncode}")
            missing = [o for o in step["outputs"] if not os.path.exists(o)]
            if missing: raise SystemExit(f"{r.stdout.strip()[-3000:]}\nThe command didn't make {missing[0]}")
            for o in step["outputs"]: os.utime(o)
        else:
            text = step.get("text")
            if text is None:
                text = open(step["template"]).read()
                for a, b in step["changes"]: text = text.replace(a, b)
            open(name, "w").write(text)
            if step["program"]: os.chmod(name, 0o755)
        done[name] = key
    left = {n: {maker[i] for i in step["inputs"] if i in maker and maker[i] != n} for n, step in enumerate(steps)}
    try:
        with ThreadPoolExecutor(os.cpu_count() or 1) as pool:
            running, failure = {}, None
            while left or running:
                ready = [] if failure else [n for n, needs in left.items() if not needs]
                for n in ready: del left[n]; running[pool.submit(work, steps[n])] = n
                if not running: break
                for finished in wait(running, return_when=FIRST_COMPLETED).done:
                    n = running.pop(finished); failure = failure or finished.exception()
                    for needs in left.values(): needs.discard(n)
            if failure: raise failure
            if left: raise SystemExit("commands that need each other: " + steps[next(iter(left))]["outputs"][0])
    finally: json.dump(done, open(written, "w"))


def main():
    if sys.argv[1] == "--run": return run(sys.argv[2])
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
