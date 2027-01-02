import Foundation

/// A package's build tool plugin: a small program that says which commands make files for a target.
struct BuildToolPlugin {
    var id: String
    var name: String
    var sources: [String]
    /// Version of the package's manifest, which decides what the plugin can use.
    var toolsVersion: String
    /// Programs it can ask for, by name.
    var tools: [(name: String, target: String)] = []
}

/// What plugins are told about a package.
struct PackageSummary {
    var identity: String
    var name: String
    var directory: String
    var toolsVersion: String
    var targets: [String]
}

struct PluginCommand {
    var name: String?
    var executable: String
    var arguments: [String]
    var environment: [String: String]
    var directory: String?
    var inputs: [String] = []
    var outputs: [String] = []
    /// Set for a command that runs before every build and may make any files in this folder.
    var outputFolder: String?
}

struct PluginMessage {
    var severity: String
    var text: String
}

/// Compiles and runs plugins the way SwiftPM does: with its PackagePlugin library, and JSON messages with their length in front.
struct PluginRunner {
    let compiler: String
    /// Where the compiled plugins go.
    let folder: String

    func compile(_ plugin: BuildToolPlugin) throws -> String {
        let library = try Self.library(for: compiler)
        var key = Data((library + plugin.toolsVersion).utf8)
        for source in plugin.sources { key.append(FileManager.default.contents(atPath: source) ?? Data()) }
        let program = folder.appending(path: "\(plugin.name)-\(stableHash(key))")
        if Files.exists(program) { return program }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let language = Int(plugin.toolsVersion.split(separator: ".").first ?? "5") ?? 5
        // Under another name first, so that a build that was stopped leaves nothing that looks finished.
        let unfinished = program + ".new-\(ProcessInfo.processInfo.processIdentifier)"
        let result = try runProcess([compiler, "-I", library, "-L", library, "-lPackagePlugin", "-Xlinker", "-rpath", "-Xlinker", library,
                                     "-swift-version", language >= 6 ? "6" : "5", "-package-description-version", plugin.toolsVersion,
                                     "-parse-as-library", "-module-name", c99Identifier(plugin.name),
                                     "-module-cache-path", folder.appending(path: "ModuleCache"), "-o", unfinished] + plugin.sources)
        guard result.status == 0 else {
            throw SimBuildError((result.errors + result.output).split(separator: "\n").first { $0.contains("error:") }.map(String.init) ?? result.errors.trimmed)
        }
        guard rename(unfinished, program) == 0 else { throw SimBuildError("cannot write \(program)") }
        return program
    }

    /// The folder of SwiftPM's PackagePlugin library, which is part of the toolchain.
    static func library(for compiler: String) throws -> String {
        var path = compiler
        if !path.hasPrefix("/") { path = try runProcess(["sh", "-c", "command -v \"$1\"", "sh", compiler]).output.trimmed }
        // `swiftc` is a link, and the toolchain's folder can be one too.
        let real = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
        for program in [path, real] {
            let library = program.deletingLastPathComponent.deletingLastPathComponent.appending(path: "lib/swift/pm/PluginAPI")
            if Files.exists(library.appending(path: "libPackagePlugin.so")) { return library }
        }
        // Swiftly's `swiftc` is a program that starts the one of the chosen toolchain, which knows where it is itself.
        if let answer = try? runProcess([path, "-print-target-info"]), let json = try? JSONSerialization.jsonObject(with: answer.data) as? [String: Any],
           let resources = (json["paths"] as? [String: Any])?["runtimeResourcePath"] as? String {
            let library = resources.appending(path: "pm/PluginAPI")
            if Files.exists(library.appending(path: "libPackagePlugin.so")) { return library }
        }
        throw SimBuildError("this Swift toolchain has no PackagePlugin library")
    }

    func run(_ program: String, message: [String: Any], directory: String) throws -> (commands: [PluginCommand], messages: [PluginMessage]) {
        let payload = try JSONSerialization.data(withJSONObject: message)
        var input = withUnsafeBytes(of: UInt64(payload.count).littleEndian) { Data($0) }
        input.append(payload)
        // Through a file, because the message can be larger than a pipe holds.
        let file = program + "-\(ProcessInfo.processInfo.processIdentifier).input"
        try input.write(to: URL(fileURLWithPath: file))
        defer { try? FileManager.default.removeItem(atPath: file) }
        let result = try runProcess([program], directory: directory, input: file)
        var commands: [PluginCommand] = [], messages: [PluginMessage] = []
        for reply in Self.split(result.data) {
            guard let json = try JSONSerialization.jsonObject(with: reply) as? [String: Any], let (kind, value) = json.first,
                  let body = value as? [String: Any] else { continue }
            func path(_ value: Any?) -> String? { (value as? String).flatMap { URL(string: $0)?.path } }
            switch kind {
            case "emitDiagnostic":
                messages.append(PluginMessage(severity: body["severity"] as? String ?? "warning", text: body["message"] as? String ?? ""))
            case "defineBuildCommand", "definePrebuildCommand":
                guard let configuration = body["configuration"] as? [String: Any], let executable = path(configuration["executable"]) else { continue }
                commands.append(PluginCommand(
                    name: configuration["displayName"] as? String, executable: executable,
                    arguments: configuration["arguments"] as? [String] ?? [], environment: configuration["environment"] as? [String: String] ?? [:],
                    directory: path(configuration["workingDirectory"]),
                    inputs: (body["inputFiles"] as? [Any] ?? []).compactMap(path), outputs: (body["outputFiles"] as? [Any] ?? []).compactMap(path),
                    outputFolder: path(body["outputFilesDirectory"])))
            default: break
            }
        }
        if result.status != 0, !messages.contains(where: { $0.severity == "error" }) {
            throw SimBuildError(result.errors.trimmed.isEmpty ? "it stopped with status \(result.status)" : result.errors.trimmed)
        }
        return (commands, messages)
    }

    static func split(_ data: Data) -> [Data] {
        var result: [Data] = []
        var rest = data[...]
        while rest.count >= 8 {
            let length = rest.prefix(8).reversed().reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
            rest = rest.dropFirst(8)
            guard length <= UInt64(rest.count) else { break }
            result.append(Data(rest.prefix(Int(length))))
            rest = rest.dropFirst(Int(length))
        }
        return result
    }
}

/// Writes the question that a plugin answers. Paths, targets and packages are numbered, and refer to each other by number.
struct PluginInput {
    private let graph: BuildGraph
    private var paths: [[String: Any]] = []
    private var pathNumbers: [String: Int] = [:]
    private var targets: [[String: Any]] = []
    private var targetNumbers: [String: Int?] = [:]

    init(graph: BuildGraph) { self.graph = graph }

    static func message(for target: BuildTarget, in package: PackageSummary, graph: BuildGraph, workFolder: String,
                        tools: [String: String], toolFolders: [String]) -> [String: Any]? {
        var input = PluginInput(graph: graph)
        guard let number = input.add(target) else { return nil }
        let origin: [String: Any] = ["root": [String: Any]()]
        let version = package.toolsVersion.split(separator: ".").map { Int($0) ?? 0 } + [0, 0, 0]
        let summary: [String: Any] = [
            "identity": package.identity, "displayName": package.name, "directoryId": input.add(package.directory), "origin": origin,
            "toolsVersion": ["major": version[0], "minor": version[1], "patch": version[2]],
            "dependencies": [Any](), "productIds": [Any](),
            "targetIds": package.targets.compactMap { graph.targets[$0] }.compactMap { input.add($0) },
        ]
        let work = input.add(workFolder), folders = toolFolders.map { input.add($0) }
        let programs = tools.mapValues { ["path": input.add($0)] }
        return ["createBuildToolCommands": [
            "context": ["paths": input.paths, "targets": input.targets, "products": [Any](), "packages": [summary],
                        "xcodeTargets": [Any](), "xcodeProjects": [Any](), "pluginWorkDirId": work, "toolSearchDirIds": folders,
                        "accessibleTools": programs] as [String: Any],
            "rootPackageId": 0, "targetId": number, "pluginGeneratedSources": [Any](), "pluginGeneratedResources": [Any](),
        ] as [String: Any]]
    }

    private mutating func add(_ path: String) -> Int {
        if let number = pathNumbers[path] { return number }
        let parent = path.deletingLastPathComponent
        var entry: [String: Any] = ["subpath": path.lastPathComponent]
        if parent != "/", !parent.isEmpty { entry["baseURLId"] = add(parent) }
        paths.append(entry)
        pathNumbers[path] = paths.count - 1
        return paths.count - 1
    }

    /// Nil for targets that plugins don't get to see.
    private mutating func add(_ target: BuildTarget) -> Int? {
        if let known = targetNumbers[target.id] { return known }
        targetNumbers[target.id] = .some(nil)
        let kind: String
        switch target.kind {
        // Plugins such as R.swift's have a module of a package look for its resources in `Bundle.module`, which a project's targets don't have.
        case .packageModule, .application, .framework, .staticFramework, .staticLibrary, .dynamicLibrary, .appExtension: kind = target.package == nil ? "executable" : "generic"
        case .commandLineTool: kind = "executable"
        case .macro: kind = "macro"
        case .unitTestBundle: kind = "test"
        default: return nil
        }
        let directory = target.package?.directory ?? target.settings.string("SRCROOT")
        var dependencies: [Any] = []
        for dependency in target.dependencies where !dependency.host {
            if let next = graph.targets[dependency.id], let number = add(next) { dependencies.append(["target": ["targetId": number]]) }
        }
        var files: [[String: Any]] = []
        func list(_ paths: [String], _ type: String) {
            for path in paths { files.append(["basePathId": add(path.deletingLastPathComponent), "name": path.lastPathComponent, "type": type]) }
        }
        list(target.sources.map { target.settings.expand($0.path) }, "source")
        list(target.resources.map { target.settings.expand($0.path) }, "resource")
        list(target.otherFiles, "unknown")
        let settings = target.settings
        var info: [String: Any] = ["moduleName": target.moduleName, "kind": kind, "linkedLibraries": [Any](), "linkedFrameworks": target.systemFrameworks]
        let isC = target.sources.contains { fileRole($0.path) == .clang } && !target.sources.contains { fileRole($0.path) == .swift }
        if isC {
            list(target.headers.map(\.path), "header")
            info["preprocessorDefinitions"] = settings.list("GCC_PREPROCESSOR_DEFINITIONS")
            info["headerSearchPaths"] = settings.list("HEADER_SEARCH_PATHS")
            if let headers = target.package?.publicHeaders { info["publicHeadersDirId"] = add(headers) }
        } else {
            info["compilationConditions"] = settings.list("SWIFT_ACTIVE_COMPILATION_CONDITIONS")
        }
        info["sourceFiles"] = files
        targets.append(["name": target.name, "directoryId": add(directory), "dependencies": dependencies,
                        "info": [isC ? "clangSourceModuleInfo" : "swiftSourceModuleInfo": info]])
        targetNumbers[target.id] = targets.count - 1
        return targets.count - 1
    }
}
