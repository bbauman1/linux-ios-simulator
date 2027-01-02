import Foundation

/// How a target of a Bazel workspace offers its headers: a list of files, and folders that they are found from.
struct HeaderList: Sendable {
    /// The headers of the module that Swift imports. Others are only found by their path.
    var module: [String]
    var folders: [String]
    /// Macros that whoever uses the target gets too.
    var defines: [String]
    /// The workspace's folder: quoted includes name files from there.
    var root: String
}

/// Makes targets of the apps in a Bazel workspace, and of what they consist of. `scripts/read-bazel.py` reads the BUILD files.
///
/// Frameworks that an app only uses to share code with its extensions become part of the app. Rules for other languages than Swift,
/// Objective-C and C aren't known, and neither are those that a workspace writes itself: their targets are reported and left out.
final class BazelLoader {
    private struct Item { var kind: String; var folder: String; var path: String?; var attributes: [String: Any] }

    private let graph: BuildGraph, options: LoadOptions
    private var items: [String: Item] = [:], root = "", leftOut: [String: [String]] = [:]
    /// Commands run in `view`, which shows the workspace, and what they make is in a folder in it.
    private var view: String { options.locations.intermediates.appending(path: "bazel-workspace") }
    private var output: String { view.appending(path: "bazel-out") }

    init(graph: BuildGraph, options: LoadOptions) { (self.graph, self.options) = (graph, options) }

    static func isWorkspace(_ folder: String) -> Bool { ["MODULE.bazel", "WORKSPACE", "WORKSPACE.bazel"].contains { Files.exists(folder.appending(path: $0)) } }

    func load(_ folder: String) throws {
        root = folder
        guard !options.toolchain.bazelReader.isEmpty else { throw SimBuildError("\(folder) is a Bazel workspace, and the toolchain file names no \"bazelReader\"") }
        // Flags of the workspace are given as settings: --set //App:someFlag=True
        let flags = options.overrides.sorted { $0.key < $1.key }.filter { $0.key.contains("//") || $0.key.contains(":") }.flatMap { ["--define", "\($0.key)=\($0.value)"] }
        let result = try runProcess(options.toolchain.bazelReader + [folder] + flags)
        guard result.status == 0, let json = try JSONSerialization.jsonObject(with: Data(result.output.utf8)) as? [String: Any], let targets = json["targets"] as? [String: [String: Any]] else {
            throw SimBuildError("the BUILD files in \(folder) could not be read: \(result.errors.trimmed)")
        }
        for (label, item) in targets {
            items[label] = Item(kind: item["kind"] as? String ?? "missing", folder: item["folder"] as? String ?? folder, path: item["path"] as? String, attributes: item["attributes"] as? [String: Any] ?? [:])
        }
        for note in json["notes"] as? [String] ?? [] { graph.diagnostics.warn(note, path: folder) }
        let apps = json["apps"] as? [String] ?? []
        for app in apps { try addApp(app) }
        for (reason, labels) in leftOut.sorted(by: { $0.key < $1.key }) {
            graph.diagnostics.warn("\(reason), so these are left out: \(labels.sorted().prefix(12).joined(separator: ", "))" + (labels.count > 12 ? " and \(labels.count - 12) more" : ""), path: folder)
        }
    }

    // MARK: Values

    private func texts(_ label: String, _ name: String) -> [String] { items[label]?.attributes[name] as? [String] ?? [] }
    private func text(_ label: String, _ name: String) -> String? { items[label]?.attributes[name] as? String }
    private func isOn(_ label: String, _ name: String) -> Bool { (items[label]?.attributes[name] as? NSNumber)?.boolValue ?? false }

    /// The files that a label stands for.
    private func files(_ label: String) -> [String] {
        guard let item = items[label] else { return [] }
        if item.kind != "file", let own = OwnLibrary.path(for: text(label, "name") ?? ""), let made = OwnLibrary.sources(at: own) { return made }
        switch item.kind {
        case "file": return item.path.map { [$0] } ?? []
        case "filegroup", "apple_resource_group": return ["srcs", "resources", "structured_resources"].flatMap { texts(label, $0) }.flatMap(files)
        case "output": return [made(label)]
        case "archive": return text(label, "of").map(files) ?? []
        case "http_file": return [output.appending(path: "external/\(text(label, "name") ?? "")/\((text(label, "url") ?? "").lastPathComponent)")]
        case "swift_binary": return [output.appending(path: package(label) + "/" + (text(label, "name") ?? "tool"))]
        case "cc_library": return archived(label).isEmpty ? [] : [output.appending(path: package(label) + "/lib\(text(label, "name") ?? "").a")]
        case "genrule": return texts(label, "outs").map { output.appending(path: package(label) + "/" + $0.drop { $0 == ":" }) }
        default: return []
        }
    }
    /// What a library in C consists of, for a command that asks for its archive.
    private func archived(_ label: String) -> [String] { texts(label, "srcs").filter { items[$0]?.kind == "file" }.flatMap(files).filter { [.clang, .assembly].contains(fileRole($0)) } }
    private func package(_ label: String) -> String { String(label.drop { $0 == "@" }.replacingOccurrences(of: "//", with: "/").split(separator: ":")[0].drop { $0 == "/" }) }
    private func made(_ label: String) -> String { output.appending(path: package(label) + "/" + (text(label, "file") ?? "").drop { $0 == ":" }) }

    /// The rules that make files for these labels.
    private func makers(_ labels: [String]) -> Set<String> {
        var found: Set<String> = []
        for label in labels {
            switch items[label]?.kind {
            case "output": if let rule = text(label, "of") { found.insert(rule) }
            case "genrule", "swift_binary", "http_file": found.insert(label)
            case "cc_library": if !archived(label).isEmpty { found.insert(archive(label)) }
            case "filegroup", "apple_resource_group": found.formUnion(makers(["srcs", "resources", "structured_resources"].flatMap { texts(label, $0) }))
            default: break
            }
        }
        return found
    }

    /// Paths in flags start at the workspace, where Bazel runs the compiler.
    private func flags(_ words: [String]) -> [String] {
        var result: [String] = [], isPath = false
        for word in words.flatMap({ $0.contains("\"") && !$0.contains("\\\"") ? [$0] : splitWords($0) }) where !["-Werror", "-warnings-as-errors", "-g"].contains(word) {
            if isPath {
                let path = absolute(word, relativeTo: root)  // `-include stdint.h` names a header of the system's.
                result.append(result.last == "-include" && !FileManager.default.fileExists(atPath: path) ? word : path); isPath = false; continue
            }
            isPath = ["-I", "-isystem", "-iquote", "-include", "-F"].contains(word)
            if let option = ["-I", "-F", "-iquote", "-isystem"].first(where: { word.hasPrefix($0) && word.count > $0.count }) { result.append(option + absolute(String(word.dropFirst(option.count)), relativeTo: root)) }
            else { result.append(word) }
        }
        return result
    }

    // MARK: ARM only
    //
    // Many projects for iOS describe ARM alone, since that is all they ship, although their libraries know Intel too. On an Intel
    // machine such a target loses the flags that say ARM and the files written for it, and gets the Intel files that lie in the same folders.

    static func saysARM(_ flag: String) -> Bool { flag.range(of: "^-D([A-Za-z0-9_]*_)?(ARM64|AARCH64|NEON|NEON64|NEON_AARCH64)(=1)?$", options: .regularExpression) != nil }

    static func forIntel(_ sources: [SourceFile]) -> [SourceFile] {
        func ending(_ path: String) -> Substring { path.lastPathComponent.deletingPathExtension.lowercased().split(separator: "_").last ?? "" }
        let kept = sources.filter { !["neon", "neon64", "arm64", "aarch64"].contains(ending($0.path)) }
        var known = Set(kept.map(\.path)), added: [SourceFile] = []
        for folder in Set(sources.map(\.path.deletingLastPathComponent)).sorted() {
            for name in ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted() where fileRole(name) == .clang {
                let flags: [String]
                switch ending(name) {
                case "sse", "sse2": flags = ["-msse2"]
                case "sse41": flags = ["-msse4.1"]
                case "sse42": flags = ["-msse4.2"]
                case "avx2": flags = ["-mavx2", "-mfma"]
                default: continue
                }
                let path = folder.appending(path: name)
                if known.insert(path).inserted { added.append(SourceFile(path: path, flags: flags)) }
            }
        }
        return kept + added
    }

    // MARK: Targets

    private func settings(_ label: String, _ kind: ProductKind, _ values: [String: String]) -> SettingsScope {
        let name = text(label, "name") ?? label, folder = items[label]?.folder ?? root
        var layer = ["SWIFT_VERSION": "5", "CLANG_ENABLE_OBJC_ARC": "YES", "CLANG_ENABLE_MODULES": "YES", "IPHONEOS_DEPLOYMENT_TARGET": lowestVersion, "DEVELOPMENT_LANGUAGE": "en",
                     "PROJECT_NAME": root.lastPathComponent, "PRODUCT_NAME": name, "USE_HEADERMAP": "NO"]
        if options.context.configuration.lowercased().contains("debug") {
            layer.merge(["SWIFT_OPTIMIZATION_LEVEL": "-Onone", "GCC_OPTIMIZATION_LEVEL": "0", "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "GCC_PREPROCESSOR_DEFINITIONS": "DEBUG=1"]) { $1 }
        }
        layer.merge(values) { $1 }
        let scope = SettingsScope(
            context: options.context,
            layers: [DefaultSettings.platform(options.context), DefaultSettings.product(kind),
                     DefaultSettings.locations(options.locations, container: root, sourceRoot: folder, target: name, context: options.context),
                     SettingsTable(layer), SettingsTable(options.overrides.filter { !$0.key.contains(":") })],
            scalars: DefaultSettings.scalars)
        DefaultSettings.applyPlatformOverrides(to: scope)
        return scope
    }
    private var lowestVersion = "15.0"

    private static let libraries: Set = ["swift_library", "objc_library", "cc_library"]
    private static let silent: Set = ["file", "filegroup", "missing", "output", "swift_interop_hint", "exports_files"]

    /// Adds a library and what it needs. Returns what a user of it has to depend on.
    private func addLibrary(_ label: String) -> [String] {
        if graph.targets[label] != nil { return [label] }
        guard let item = items[label] else { return [] }
        let needed = ["deps", "private_deps", "implementation_deps"].flatMap { texts(label, $0) }
        if let own = OwnLibrary.path(for: text(label, "name") ?? "") {
            let target = BuildTarget(id: label, name: text(label, "name") ?? label, kind: .binary, container: root, settings: settings(label, .binary, [:]))
            target.prebuiltLibraries = [own]; graph.add(target); return [label]
        }
        guard Self.libraries.contains(item.kind) else {
            // A framework or a group of other targets stands for what it consists of.
            if ["ios_framework", "alias", "apple_framework", "swift_library_group"].contains(item.kind) { return (needed + texts(label, "frameworks") + [text(label, "actual")].compactMap { $0 }).flatMap(addLibrary) }
            if !Self.silent.contains(item.kind) { leftOut["rules that simbuild doesn't know (\(item.kind))", default: []].append(label) }
            return []
        }
        let sources = texts(label, "srcs"), separate = texts(label, "non_arc_srcs"), all = sources + separate
        let missing = all.filter { items[$0]?.kind == "missing" }
        if !missing.isEmpty { leftOut["source files are missing, perhaps because a git submodule wasn't fetched", default: []].append(label); return [] }

        let isSwift = item.kind == "swift_library", folder = item.folder, copts = flags(texts(label, "copts"))
        var values: [String: [String]] = [:], onlyForARM = false
        var layer = ["PRODUCT_MODULE_NAME": text(label, "module_name") ?? c99Identifier(label.drop { $0 == "/" }.replacingOccurrences(of: ":", with: "_"))]
        if isSwift {
            var words = copts + texts(label, "defines").map { "-D" + $0 }
            if let place = words.firstIndex(of: "-swift-version"), place + 1 < words.count { layer["SWIFT_VERSION"] = words[place + 1]; words.removeSubrange(place...place + 1) }
            values["OTHER_SWIFT_FLAGS"] = words
        } else {
            var words = copts + (texts(label, "local_defines") + texts(label, "defines")).map { "-D" + $0 }
            #if arch(x86_64)
            onlyForARM = words.contains(where: Self.saysARM)
            words.removeAll(where: Self.saysARM)
            #endif
            values["OTHER_CFLAGS"] = words
            values["OTHER_CPLUSPLUSFLAGS"] = values["OTHER_CFLAGS"]! + flags(texts(label, "cxxopts"))
        }
        var links = texts(label, "linkopts").flatMap(splitWords)
        links.removeAll { $0.hasPrefix("-Wl,") || $0 == "-ObjC" }
        values["OTHER_LDFLAGS"] = links + texts(label, "sdk_dylibs").map { "-l" + ($0.hasPrefix("lib") ? String($0.dropFirst(3)) : $0) }
        for (name, words) in values where !words.isEmpty { layer[name] = words.map(settingQuote).joined(separator: " ") }

        let target = BuildTarget(id: label, name: text(label, "name") ?? label, kind: .packageModule, container: root, settings: settings(label, .packageModule, layer))
        target.package = PackageTargetInfo(identity: c99Identifier(package(label)), name: package(label), directory: folder, namesItself: false)
        target.systemFrameworks = texts(label, "sdk_frameworks") + texts(label, "weak_sdk_frameworks")
        for (labels, flags) in [(sources, [String]()), (separate, ["-fno-objc-arc"])] {
            for path in labels.flatMap(files) {
                switch fileRole(path) {
                case .swift, .clang, .assembly: target.sources.append(SourceFile(path: path, flags: flags))
                case .header: target.headers.append(HeaderFile(path: path, visibility: .project))
                default: break
                }
            }
        }
        if onlyForARM { target.sources = Self.forIntel(target.sources) }
        if !isSwift {
            let headers = texts(label, "hdrs").flatMap(files).filter { fileRole($0) == .header }
            target.headers += headers.map { HeaderFile(path: $0, visibility: .public) }
            let places = texts(label, "includes") + [text(label, "strip_include_prefix")].compactMap { $0 }
            let generated = output.appending(path: package(label))
            target.headerList = HeaderList(module: headers, folders: places.flatMap { [absolute($0, relativeTo: folder), absolute($0, relativeTo: generated)] }, defines: texts(label, "defines"), root: root)
        }
        graph.add(target)
        for maker in makers(all + texts(label, "hdrs") + texts(label, "textual_hdrs")).sorted() { if let id = addMaker(maker) { target.addDependency(id, link: false) } }
        for id in needed.flatMap(addLibrary) { target.addDependency(id, link: true) }
        return [label]
    }

    /// A library can be in the app and given to a command. The command's is a target of its own.
    private func archive(_ label: String) -> String {
        let name = label + ".a"
        if items[name] == nil { items[name] = Item(kind: "archive", folder: items[label]?.folder ?? root, path: nil, attributes: ["name": (text(label, "name") ?? "") + ".a", "of": label]) }
        return name
    }
    private func archiver(_ name: String) -> String? {
        guard items[name]?.kind == "archive", let label = text(name, "of"), let path = files(label).first else { return nil }
        var words: [String] = [], open = [label], seen: Set<String> = []
        while let next = open.popLast() {
            guard seen.insert(next).inserted, let folder = items[next]?.folder else { continue }
            words += texts(next, "includes").flatMap { ["-I" + absolute($0, relativeTo: folder), "-I" + absolute($0, relativeTo: output.appending(path: package(next)))] } + texts(next, "defines").map { "-D" + $0 }
            open += ["deps", "implementation_deps"].flatMap { texts(next, $0) }
        }
        let all = (["-O2", "-fPIC", "-w", "-D_DEFAULT_SOURCE", "-I" + root] + flags(texts(label, "copts")) + words).map(shellQuote).joined(separator: " "), parts = shellQuote(path + "-parts")
        return """
        rm -rf \(parts) && mkdir -p \(parts) || exit 1
        compile() { o=$(printf %s "$1" | tr / _).o; clang \(all) -c "$1" -o \(parts)/"$o"; }; export -f compile
        printf '%s\\0' \(archived(label).map(shellQuote).joined(separator: " ")) | xargs -0 -P "$(nproc)" -I {} bash -c 'compile "$1"' _ {} || exit 1
        rm -f \(shellQuote(path)); ar rcs \(shellQuote(path)) \(parts)/*.o
        """
    }

    /// A command that makes files. It runs where Bazel would run it, in a folder that shows the workspace.
    private func addMaker(_ label: String) -> String? {
        if graph.targets[label] != nil { return label }
        if let script = hostTool(label) ?? download(label) ?? archiver(label) { return addScript(label, script, inputs: texts(label, "srcs").flatMap(files)) }
        guard items[label]?.kind == "genrule", let command = text(label, "cmd_bash") ?? text(label, "cmd") else {
            leftOut["rules that simbuild doesn't know (\(items[label]?.kind ?? "?"))", default: []].append(label); return nil
        }
        let sources = texts(label, "srcs"), outputs = files(label), inputs = (sources + texts(label, "tools")).flatMap(files), place = shown(output.appending(path: package(label)))
        func location(_ name: String) -> [String] {
            let full = name.hasPrefix("//") || name.hasPrefix("@") ? (name.contains(":") ? name : name + ":" + name.lastPathComponent) : "\(label.split(separator: ":")[0]):\(name.drop { $0 == ":" })"
            // Nothing else may mention one of the outputs
            return (items[full] == nil && texts(label, "outs").contains { $0.drop { $0 == ":" } == name.drop { $0 == ":" } } ? [output.appending(path: package(label) + "/" + name.drop { $0 == ":" })] : files(full)).map(shown)
        }
        var text = "", rest = command[...]
        while let dollar = rest.firstIndex(of: "$") {
            text += rest[..<dollar]; rest = rest[rest.index(after: dollar)...]
            if rest.hasPrefix("$") { text += "$"; rest = rest.dropFirst(); continue }
            if rest.hasPrefix("@") { text += outputs.first.map(shown) ?? ""; rest = rest.dropFirst(); continue }
            if rest.hasPrefix("<") { text += inputs.first.map(shown) ?? ""; rest = rest.dropFirst(); continue }
            guard rest.hasPrefix("("), let end = rest.firstIndex(of: ")") else { text += "$"; continue }
            let words = rest[rest.index(after: rest.startIndex)..<end].split(separator: " ", maxSplits: 1).map(String.init)
            rest = rest[rest.index(after: end)...]
            switch words.first {
            case "SRCS": text += sources.flatMap(files).map(shown).map(shellQuote).joined(separator: " ")
            case "OUTS": text += outputs.map(shown).map(shellQuote).joined(separator: " ")
            case "@D": text += outputs.count == 1 ? shown(outputs[0]).deletingLastPathComponent : place
            case "RULEDIR": text += place
            case "GENDIR", "BINDIR": text += "bazel-out"
            case "TARGET_CPU": text += command.contains("\"k8\"") ? "k8" : "ios_sim_arm64"  // A command that can build for Linux does that. Few still know the simulator of an Intel Mac.
            case "COMPILATION_MODE": text += "dbg"
            default: text += words.count == 2 ? location(words[1]).joined(separator: " ") : ""
            }
        }
        text += rest
        return addScript(label, "export PATH=\(shellQuote(macTools))/bin:$PATH\n" + text, inputs: inputs)
    }
    /// Most commands were written for a Mac. scripts/mac-tools.sh stands next to the reader.
    private lazy var macTools: String = {
        let tools = view.appending(path: ".mac-tools"), maker = options.toolchain.bazelReader.last.map { $0.deletingLastPathComponent.appending(path: "mac-tools.sh") } ?? ""
        let result = try? runProcess(["bash", maker, tools])
        if result?.status != 0 { graph.diagnostics.warn("\(maker) could not make stand-ins for a Mac's tools: \(result?.errors.trimmed ?? "")", path: root) }
        return tools
    }()
    /// A file the way a command in Bazel sees it: relative to the folder that it runs in, which some commands put in front themselves.
    private func shown(_ path: String) -> String {
        if path.hasPrefix(output + "/") { return "bazel-out/" + path.dropFirst(output.count + 1) }
        return path.hasPrefix(root + "/") ? String(path.dropFirst(root.count + 1)) : path
    }
    /// A file that the workspace downloads. Programs for the Mac can't run here, and the computer has its own in their place.
    private func download(_ label: String) -> String? {
        guard items[label]?.kind == "http_file", let link = text(label, "url"), let path = files(label).first.map({ shellQuote($0) }) else { return nil }
        if link.lowercased().contains(#/macos|darwin|-mac[.-]/#) { return "command tar -czf \(path) -T /dev/null" }
        let sum = text(label, "sha256") ?? ""
        return "curl -fsSL --retry 3 -o \(path).part \(shellQuote(link)) || exit 1\n" + (sum.isEmpty ? "" : "echo \(shellQuote(sum + "  " + (files(label).first ?? "") + ".part")) | sha256sum -c - > /dev/null || exit 1\n") + "mv \(path).part \(path)"
    }

    /// A program that commands of the build run, for the computer that builds.
    private func hostTool(_ label: String) -> String? {
        guard items[label]?.kind == "swift_binary", let program = files(label).first else { return nil }
        let folder = program + "-parts", compiler = shellQuote(options.toolchain.hostSwiftc)
        // Macs have a module for zlib.
        var script = "mkdir -p \(shellQuote(folder))\n[ ! -e /usr/include/zlib.h ] || echo 'module zlib [system] { header \"/usr/include/zlib.h\" link \"z\" export * }' > \(shellQuote(folder))/module.modulemap\n", done: Set<String> = [], objects: [String] = []
        func compile(_ label: String, isProgram: Bool) {
            guard done.insert(label).inserted, isProgram || items[label]?.kind == "swift_library" else { return }
            for needed in texts(label, "deps") { compile(needed, isProgram: false) }
            let module = text(label, "module_name") ?? c99Identifier(text(label, "name") ?? "tool"), object = folder.appending(path: module + ".o")
            let words = flags(texts(label, "copts")) + texts(label, "defines").map { "-D" + $0 }
            let files = texts(label, "srcs").flatMap(files).filter { fileRole($0) == .swift }
            script += "\(compiler) -O -wmo -module-name \(module) -I \(shellQuote(folder)) " + (words + files).map(shellQuote).joined(separator: " ")
            if isProgram { script += " " + objects.map(shellQuote).joined(separator: " ") + " " + texts(label, "linkopts").map(shellQuote).joined(separator: " ") + " -o \(shellQuote(program)) || exit 1\n" }
            else { script += " -parse-as-library -emit-object -emit-module -emit-module-path \(shellQuote(folder.appending(path: module + ".swiftmodule"))) -o \(shellQuote(object)) || exit 1\n"; objects.append(object) }
        }
        compile(label, isProgram: true)
        return script
    }

    private func addScript(_ label: String, _ text: String, inputs: [String]) -> String {
        let target = BuildTarget(id: label, name: self.text(label, "name") ?? label, kind: .aggregate, container: root, settings: settings(label, .aggregate, [:])), outputs = files(label)
        let folders = Set(outputs.map(\.deletingLastPathComponent)).sorted().map(shellQuote).joined(separator: " ")
        // Bazel gives a command none of the build settings that Xcode's scripts get, and makefiles react to some of their names.
        let start = "[ \"${SIM_CLEAN:-}\" ] || { mapfile -t own < <(env | grep -iE '^[a-z_]*(proxy|ca_bundle|cert_file)='); exec env -i SIM_CLEAN=1 PATH=\"$PATH\" HOME=\"${HOME:-/tmp}\" LANG=C.UTF-8 \"${own[@]}\" /bin/bash \"$0\"; }\nmkdir -p \(folders) \(shellQuote(view)) && ln -sfn \(shellQuote(root))/* \(shellQuote(view))/ && cd \(shellQuote(view)) || exit 1\n"
        target.scripts = [ScriptPhase(name: target.name, shell: "/bin/bash", script: start + text + "\n", inputs: inputs, outputs: outputs, inputFileLists: [], outputFileLists: [], alwaysOutOfDate: false, beforeSources: true, bringsTools: true)]
        graph.add(target)
        for maker in makers(texts(label, "srcs") + texts(label, "tools")).sorted() where maker != label { if let id = addMaker(maker) { target.addDependency(id, link: false) } }
        return label
    }

    // MARK: Apps and resources

    private func addApp(_ label: String) throws {
        lowestVersion = text(label, "minimum_os_version") ?? lowestVersion
        let name = text(label, "bundle_name") ?? text(label, "name") ?? label
        let plist = try writeInfo(label)
        let app = BuildTarget(id: label, name: text(label, "name") ?? label, kind: .application, container: root, settings: settings(label, .application, [
            "PRODUCT_NAME": name, "PRODUCT_MODULE_NAME": c99Identifier(name) + "_app", "PRODUCT_BUNDLE_IDENTIFIER": text(label, "bundle_id") ?? "app." + name, "INFOPLIST_FILE": plist, "GENERATE_INFOPLIST_FILE": "YES",
            "TARGETED_DEVICE_FAMILY": texts(label, "families").map { $0 == "ipad" ? "2" : "1" }.joined(separator: ","), "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon"]))
        let parts = (texts(label, "deps") + texts(label, "frameworks")).flatMap(addLibrary)
        for id in parts { app.addDependency(id, link: true) }
        // An app has no code of its own here, and something has to be linked.
        graph.add(app)
        try Files.writeIfChanged("// The app's code is in its libraries.\nvoid _simbuildApp_\(c99Identifier(name))(void) {}\n", to: output.appending(path: package(label) + "/\(name)-app.c"))
        app.sources.append(SourceFile(path: output.appending(path: package(label) + "/\(name)-app.c")))

        var seen: Set<String> = [], open = texts(label, "deps") + texts(label, "frameworks"), resources = ["resources", "strings", "app_icons"].flatMap { texts(label, $0) }
        while let next = open.popLast() {
            guard seen.insert(next).inserted else { continue }
            resources += texts(next, "data") + texts(next, "resources")
            open += ["deps", "private_deps", "implementation_deps", "frameworks"].flatMap { texts(next, $0) }
        }
        try addResources(resources, to: app)
    }

    private func addResources(_ labels: [String], to target: BuildTarget) throws {
        var bundles: [CopyPhase.Item] = [], seen: Set<String> = [], known: Set<String> = []
        func add(_ label: String) throws {
            guard seen.insert(label).inserted, let item = items[label] else { return }
            switch item.kind {
            case "apple_resource_bundle":
                if graph.targets[label] == nil {
                    let name = text(label, "bundle_name") ?? text(label, "name") ?? label
                    let bundle = BuildTarget(id: label, name: text(label, "name") ?? label, kind: .bundle, container: root, settings: settings(label, .bundle, [
                        "PRODUCT_NAME": name, "PRODUCT_BUNDLE_IDENTIFIER": text(label, "bundle_id") ?? "bundle." + name, "INFOPLIST_FILE": try writeInfo(label)]))
                    graph.add(bundle)
                    try addResources(texts(label, "resources"), to: bundle)
                    addFolders(of: label, to: bundle)
                }
                target.addDependency(label, link: false); bundles.append(.product(label))
            case "filegroup", "apple_resource_group": for part in ["srcs", "resources", "structured_resources"].flatMap({ texts(label, $0) }) { try add(part) }
            case "genrule", "output":
                for maker in makers([label]) { if let id = addMaker(maker) { target.addDependency(id, link: false) } }
                files(label).forEach(place)
            case "file": files(label).forEach(place)
            default: break
            }
        }
        /// Files of a catalog or a bundle are listed one by one, and belong together.
        func place(_ path: String) {
            var whole = path
            let parts = path.split(separator: "/", omittingEmptySubsequences: false)
            if let index = parts.firstIndex(where: { ["xcassets", "bundle", "xcdatamodeld", "alticon", "icon"].contains(String($0).pathExtension) }) { whole = parts[...index].joined(separator: "/") }
            guard known.insert(whole).inserted, whole.pathExtension != "alticon" else { return }
            switch fileRole(whole) {
            case .metal: target.sources.append(SourceFile(path: whole))
            case .header: target.headers.append(HeaderFile(path: whole, visibility: .project))
            case .model: target.sources.append(SourceFile(path: whole))
            case .ignored: break
            default: target.resources.append(ResourceFile(path: whole, region: region(of: whole), verbatim: whole.pathExtension == "bundle"))
            }
        }
        for label in labels { try add(label) }
        if !bundles.isEmpty { target.copyPhases.append(CopyPhase(name: "Bundles", destination: "$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)", items: bundles)) }
    }

    /// Files that keep their folders in the bundle, as they lie below the package or below a prefix that the rule names.
    private func addFolders(of label: String, to target: BuildTarget) {
        let folder = items[label]?.folder ?? root, prefixes = texts(label, "strip_structured_resources_prefixes")
        var places: [String: [CopyPhase.Item]] = [:]
        for path in texts(label, "structured_resources").flatMap(files) where path.hasPrefix(folder + "/") {
            var name = String(path.dropFirst(folder.count + 1))
            if let prefix = prefixes.first(where: { name.hasPrefix($0 + "/") }) { name = String(name.dropFirst(prefix.count + 1)) }
            places[name.contains("/") ? "/" + name.deletingLastPathComponent : "", default: []].append(.file(path))
        }
        for (place, items) in places.sorted(by: { $0.key < $1.key }) {
            target.copyPhases.append(CopyPhase(name: "Folders", destination: "$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)" + place, items: items))
        }
    }

    /// One Info.plist of all the pieces that a target names. A piece is a file, or text that the workspace's own rule puts between the
    /// beginning and the end of one.
    private func writeInfo(_ label: String) throws -> String {
        var values: [String: Any] = [:]
        for piece in texts(label, "infoplists") {
            var data: Data?
            if let template = text(piece, "template") {
                var body = template
                for (name, value) in items[piece]?.attributes["defaults"] as? [String: Any] ?? [:] { body = body.replacingOccurrences(of: "{\(name)}", with: "\(value)") }
                data = Data("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<plist version=\"1.0\">\n<dict>\(body)</dict>\n</plist>\n".utf8)
            } else if items[piece]?.kind == "file" { data = files(piece).first.flatMap { FileManager.default.contents(atPath: $0) } }
            if let data, let found = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] { values.merge(found) { $1 } }
            else { leftOut["pieces of an Info.plist are made while building", default: []].append(piece) }
        }
        let path = output.appending(path: package(label) + "/\(text(label, "name") ?? "app")-Info.plist")
        try Files.writeIfChanged(try PropertyListSerialization.data(fromPropertyList: values, format: .xml, options: 0), to: path)
        return path
    }
}
