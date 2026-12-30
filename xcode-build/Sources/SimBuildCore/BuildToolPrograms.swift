import Foundation

/// Programs of build tool plugins that packages only give out compiled, in an `.artifactbundle`. When there is none for Linux and it
/// was published with a release on GitHub, the same version is compiled from its source.
enum BuildToolProgram {
    /// Style checkers make nothing that the app needs, and may stop a build that is fine.
    static func isChecker(_ name: String) -> Bool {
        let name = name.lowercased()
        return name.contains("lint") || name.contains("swiftformat") || name.contains("swift-format")
    }

    /// Path of a program that runs here. Compiles it the first time.
    static func path(of target: BuildTarget, named name: String, toolchain: Toolchain) throws -> String {
        if let bundle = target.prebuiltLibraries.first(where: { $0.pathExtension == "artifactbundle" }),
           let program = program(in: bundle, named: name, processor: processor) { return program }
        guard let url = target.binaryAddress, let source = Source(url) else {
            throw SimBuildError("\(name) is only available as a binary for other systems")
        }
        return try source.build(name, toolchain: toolchain)
    }

    private static var processor: String {
        #if arch(arm64)
        "aarch64"
        #else
        "x86_64"
        #endif
    }

    static func program(in bundle: String, named name: String, processor: String) -> String? {
        guard let data = FileManager.default.contents(atPath: bundle.appending(path: "info.json")),
              let info = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let artifacts = info["artifacts"] as? [String: [String: Any]],
              let artifact = artifacts[name] ?? (artifacts.count == 1 ? artifacts.first?.value : nil) else { return nil }
        for variant in artifact["variants"] as? [[String: Any]] ?? [] {
            let triples = variant["supportedTriples"] as? [String] ?? []
            guard triples.contains(where: { $0.hasPrefix(processor + "-") && $0.contains("-linux") }), let path = variant["path"] as? String else { continue }
            let program = bundle.appending(path: path)
            if Files.exists(program) { return program }
        }
        return nil
    }

    /// The repository and version behind `https://github.com/<owner>/<name>/releases/download/<version>/<file>`.
    struct Source: Equatable {
        var owner: String
        var repository: String
        var version: String

        init?(_ address: String) {
            guard let url = URL(string: address), url.scheme == "https", url.host == "github.com" else { return nil }
            let parts = url.path.split(separator: "/").map(String.init)
            guard parts.count >= 6, parts[2] == "releases", parts[3] == "download", !parts.contains(where: { $0.hasPrefix("-") || $0 == ".." }) else { return nil }
            owner = parts[0]
            repository = parts[1]
            version = parts[4..<(parts.count - 1)].joined(separator: "/")
        }

        func build(_ name: String, toolchain: Toolchain) throws -> String {
            let environment = ProcessInfo.processInfo.environment
            let cache = environment["XDG_CACHE_HOME"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? NSHomeDirectory().appending(path: ".cache")
            let tools = cache.appending(path: "tapsim/build-tools"), key = [owner, repository, version].joined(separator: "-").replacingOccurrences(of: "/", with: "-")
            let folder = tools.appending(path: key), program = folder.appending(path: name)
            if Files.exists(program) { return program }
            FileHandle.standardError.write(Data("""
                note: compiling \(name) \(version) from github.com/\(owner)/\(repository), because it is only given out for other systems. \
                This takes some minutes and happens once\n
                """.utf8))
            let work = tools.appending(path: "\(key).new-\(ProcessInfo.processInfo.processIdentifier)"), source = work.appending(path: "source")
            try FileManager.default.createDirectory(atPath: work, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(atPath: work) }
            func failure(_ result: ProcessResult) -> SimBuildError {
                let said = (result.output + result.errors).split(separator: "\n")
                return SimBuildError("\(name) could not be compiled from its source: \(said.first { $0.contains("error:") } ?? said.last ?? "")")
            }
            let clone = try runProcess(["git", "clone", "-q", "--depth", "1", "--branch", version, "--", "https://github.com/\(owner)/\(repository)", source])
            guard clone.status == 0 else { throw failure(clone) }

            let swift = toolchain.hostSwiftc.hasPrefix("/") ? toolchain.hostSwiftc.deletingLastPathComponent.appending(path: "swift") : "swift"
            // Not optimized, which takes much longer to compile than these programs take to run.
            let command = [swift, "build", "--package-path", source, "-c", "debug", "--product", name, "--disable-experimental-prebuilts", "-Xswiftc", "-gnone"]
                + (Files.exists(source.appending(path: "Package.resolved")) ? ["--force-resolved-versions"] : [])
            let simulator = Self.simulatorFlags(toolchain)
            var flags = Self.needsAppleModules(source, toolchain) ? simulator : []
            var result = try runProcess(command + flags)
            for _ in 0..<2 where result.status != 0 {
                if !Self.dropRetroactive(result.output + result.errors, in: source) {
                    guard flags.isEmpty, !simulator.isEmpty else { break }
                    flags = simulator
                }
                result = try runProcess(command + flags)
            }
            let made = source.appending(path: ".build/debug"), ready = work.appending(path: "ready")
            guard result.status == 0 else { throw failure(result) }
            guard Files.exists(made.appending(path: name)) else { throw SimBuildError("the source of \(name) makes no program with that name") }
            // With the resources that it reads, and the simulator's libraries as they are now.
            try FileManager.default.createDirectory(atPath: ready, withIntermediateDirectories: true)
            for file in try FileManager.default.contentsOfDirectory(atPath: made) where file == name || file.pathExtension == "resources" {
                try FileManager.default.copyItem(atPath: made.appending(path: file), toPath: ready.appending(path: file))
            }
            if !flags.isEmpty {
                let folders = toolchain.librarySearchPaths.map { $0 + "/" }
                for word in try runProcess(["ldd", made.appending(path: name)]).output.split(whereSeparator: \.isWhitespace).map(String.init)
                where folders.contains(where: word.hasPrefix) {
                    try FileManager.default.copyItem(atPath: URL(fileURLWithPath: word).resolvingSymlinksInPath().path, toPath: ready.appending(path: word.lastPathComponent))
                }
            }
            // Another build may have been faster.
            if rename(ready, folder) != 0, !Files.exists(program) { throw SimBuildError("cannot write \(folder)") }
            return program
        }

        /// Programs for Macs use Apple's modules. The simulator's versions of those also work without an app.
        private static func simulatorFlags(_ toolchain: Toolchain) -> [String] {
            guard toolchain.moduleSearchPaths.contains(where: { Files.exists($0.appending(path: "FoundationAdditions.swiftmodule")) }) else { return [] }
            return toolchain.moduleSearchPaths.flatMap { ["-Xswiftc", "-I" + $0] }
                + ["-Xfrontend", "-import-module", "-Xfrontend", "FoundationAdditions"].flatMap { ["-Xswiftc", $0] }
                + ["--disable-new-dtags", "-rpath", "$ORIGIN"].flatMap { ["-Xlinker", $0] }
                + toolchain.librarySearchPaths.flatMap { ["-Xlinker", "-L" + $0, "-Xlinker", "-rpath", "-Xlinker", $0] }
        }

        private static func needsAppleModules(_ source: String, _ toolchain: Toolchain) -> Bool {
            let folder = source.appending(path: "Sources")
            return Files.walk(folder).filter { $0.pathExtension == "swift" }.contains { path in
                (readText(folder.appending(path: path)) ?? "").split(separator: "\n").contains { line in
                    guard line.hasPrefix("import ") else { return false }
                    let module = line.dropFirst(7).prefix { $0.isLetter || $0.isNumber || $0 == "_" }
                    return module != "Foundation" && toolchain.moduleSearchPaths.contains { Files.exists($0.appending(path: "\(module).swiftmodule")) }
                }
            }
        }

        /// Newer compilers refuse `@retroactive` where older ones ignored it. True if there was one to take out.
        static func dropRetroactive(_ errors: String, in source: String) -> Bool {
            let files = Set(errors.split(separator: "\n").filter { $0.contains("error: 'retroactive' attribute does not apply") }
                .map { String($0.prefix { $0 != ":" }) }).filter { $0.hasPrefix(source + "/Sources/") }
            for file in files {
                guard let text = readText(file) else { continue }
                try? text.replacingOccurrences(of: "@retroactive ", with: "").write(toFile: file, atomically: true, encoding: .utf8)
            }
            return !files.isEmpty
        }
    }
}
