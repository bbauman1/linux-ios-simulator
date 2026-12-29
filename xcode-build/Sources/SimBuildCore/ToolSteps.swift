import Foundation

struct ResourceCopy: Codable {
    var source: String
    var destination: String
}

struct ScriptSpec: Codable {
    var shell: String
    var script: String
    var directory: String
    var environment: [String: String]
    var outputs: [String]
}

/// The steps that a build plan runs through `simbuild tool`.
public enum ToolSteps {
    public static func copy(_ source: String, to destination: String, stamp: String) throws {
        try sync(source, destination)
        try touch(stamp)
    }

    public static func copyResources(list: String, stamp: String) throws {
        let copies = try JSONDecoder().decode([ResourceCopy].self, from: read(list))
        // Take away what an earlier build put here and this one no longer has.
        let record = stamp + ".json"
        if let data = FileManager.default.contents(atPath: record),
           let earlier = try? JSONDecoder().decode([ResourceCopy].self, from: data) {
            let current = Set(copies.map(\.destination))
            for old in earlier where !current.contains(old.destination) {
                try? FileManager.default.removeItem(atPath: old.destination)
            }
        }
        for copy in copies { try sync(copy.source, copy.destination) }
        try Files.writeIfChanged(read(list), to: record)
        try touch(stamp)
    }

    public static func assets(spec: String, output: String) throws {
        let compiler = AssetCatalogCompiler.compile(spec: try JSONDecoder().decode(AssetSpec.self, from: read(spec)))
        for warning in compiler.warnings { print(warning.description) }
        let folder = output.appending(path: "files")
        for name in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [] where compiler.files["files/" + name] == nil {
            try FileManager.default.removeItem(atPath: folder.appending(path: name))
        }
        for (name, source) in compiler.files { try sync(source, output.appending(path: name)) }
        // Always rewritten, because what counts is that the files beside it are now in place.
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        try Data((jsonText(compiler.assets) + "\n").utf8).write(to: URL(fileURLWithPath: output.appending(path: "index.json")))
    }

    public static func assetSymbols(catalogs: [String], output: String, extensions: Bool, isPackage: Bool) throws {
        let compiler = AssetCatalogCompiler()
        catalogs.forEach(compiler.add)
        try Files.writeIfChanged(AssetSymbols.swiftSource(compiler.assets, extensions: extensions, isPackage: isPackage), to: output)
    }

    public static func strings(_ path: String, output: String, stamp: String) throws {
        let files = try StringCatalog.compile(path)
        // Languages that have been taken out of the catalog since the last build.
        let earlier = (readText(stamp) ?? "").split(separator: "\n").map(String.init)
        for name in earlier where files[name] == nil { try? FileManager.default.removeItem(atPath: output.appending(path: name)) }
        for (name, data) in files { try Files.writeIfChanged(data, to: output.appending(path: name)) }
        try touch(stamp)
        try Data(files.keys.sorted().joined(separator: "\n").utf8).write(to: URL(fileURLWithPath: stamp))
    }

    /// A storyboard or XIB. The output always exists afterwards, because the build waits for it.
    public static func nib(_ path: String, moduleName: String, output: String) throws {
        let (compiled, warnings) = try NibCompiler.compile(path, moduleName: moduleName)
        for warning in warnings { print(warning.description) }
        try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data((jsonText(compiled ?? .object(["version": .int(1)])) + "\n").utf8).write(to: URL(fileURLWithPath: output))
    }

    public static func findTests(list: String, conditions: [String], output: String) throws {
        var scan = TestScan(conditions: Set(conditions))
        for path in splitWords(readText(list) ?? "") {
            guard let text = readText(path) else { continue }
            scan.add(rewritePlatformConditions(text) ?? text)
        }
        try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data(TestScan.runner(scan.cases, usesSwiftTesting: scan.usesSwiftTesting).utf8).write(to: URL(fileURLWithPath: output))
    }

    public static func infoPlist(spec: String, output: String) throws {
        try JSONDecoder().decode(InfoPlistSpec.self, from: read(spec)).write(to: output)
    }

    public static func runScript(spec path: String, stamp: String) throws {
        let spec = try JSONDecoder().decode(ScriptSpec.self, from: read(path))
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = splitWords(spec.shell) + [spec.script]
        process.currentDirectoryURL = URL(fileURLWithPath: spec.directory)
        var environment = ProcessInfo.processInfo.environment
        for (name, value) in spec.environment where name != "PATH" && name != "HOME" { environment[name] = value }
        process.environment = environment
        for output in spec.outputs {
            try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        }
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw SimBuildError("script failed with exit code \(process.terminationStatus)")
        }
        for output in spec.outputs where !Files.exists(output) { throw SimBuildError("script did not produce \(output)") }
        try touch(stamp)
    }

    // MARK: Platform conditions

    /// Writes copies of the files that ask about the platform, and an overlay that makes the
    /// compiler read each copy under the original name.
    public static func prepareSources(list: String, folder: String, overlay: String) throws {
        var entries: [String] = []
        for path in splitWords(readText(list) ?? "") {
            guard let text = readText(path), let rewritten = rewritePlatformConditions(text) else { continue }
            let copy = folder.appending(path: "\(stableHash(Data(path.utf8)))-\(path.lastPathComponent)")
            try Files.writeIfChanged(rewritten, to: copy)
            entries.append("""
                {"type": "file", "name": \(jsonString(path)), "external-contents": \(jsonString(copy))}
            """)
        }
        try Files.writeIfChanged("""
        {"version": 0, "case-sensitive": "true", "use-external-names": "false", "roots": [
        \(entries.joined(separator: ",\n"))
        ]}

        """, to: overlay)
    }

    /// Answers `os(...)` and `targetEnvironment(...)` as an iOS simulator would. The replacements
    /// keep each line's length, so error messages still point at the right place. Returns nil when
    /// there is nothing to change.
    static func rewritePlatformConditions(_ text: String) -> String? {
        guard text.contains("os(") || text.contains("targetEnvironment(") else { return nil }
        var changed = false
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line -> String in
            let start = line.drop { $0 == " " || $0 == "\t" }
            guard start.hasPrefix("#if") || start.hasPrefix("#elseif") else { return String(line) }
            var result = String(line)
            for (name, truth) in [("os", "iOS"), ("targetEnvironment", "simulator")] {
                var from = result.startIndex
                while let range = result.range(of: name + "(", range: from..<result.endIndex) {
                    let previous = range.lowerBound > result.startIndex ? result[result.index(before: range.lowerBound)] : " "
                    guard !previous.isLetter, !previous.isNumber, previous != "_",
                          let close = result[range.upperBound...].firstIndex(of: ")") else {
                        from = range.upperBound
                        continue
                    }
                    let argument = String(result[range.upperBound..<close]).trimmed
                    let whole = range.lowerBound..<result.index(after: close)
                    let length = result.distance(from: whole.lowerBound, to: whole.upperBound)
                    let answer = argument == truth ? "true" : "false"
                    let offset = result.distance(from: result.startIndex, to: whole.lowerBound)
                    result.replaceSubrange(whole, with: answer.padding(toLength: max(length, answer.count), withPad: " ", startingAt: 0))
                    from = result.index(result.startIndex, offsetBy: offset + answer.count)
                    changed = true
                }
            }
            return result
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    // MARK: Files

    private static func jsonString(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    private static func read(_ path: String) throws -> Data {
        guard let data = FileManager.default.contents(atPath: path) else { throw SimBuildError("cannot read \(path)") }
        return data
    }

    private static func touch(_ path: String) throws {
        try FileManager.default.createDirectory(atPath: path.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data().write(to: URL(fileURLWithPath: path))
    }

    /// Makes `destination` the same as `source`. Files that already match are left alone.
    static func sync(_ source: String, _ destination: String) throws {
        let manager = FileManager.default
        guard Files.exists(source) else { throw SimBuildError("cannot copy \(source): no such file") }
        if Files.isDirectory(source) {
            if Files.exists(destination), !Files.isDirectory(destination) { try manager.removeItem(atPath: destination) }
            try manager.createDirectory(atPath: destination, withIntermediateDirectories: true)
            let names = try manager.contentsOfDirectory(atPath: source).filter { $0 != ".DS_Store" }
            for name in try manager.contentsOfDirectory(atPath: destination) where !names.contains(name) {
                try manager.removeItem(atPath: destination.appending(path: name))
            }
            for name in names { try sync(source.appending(path: name), destination.appending(path: name)) }
            return
        }
        if manager.contentsEqual(atPath: source, andPath: destination) { return }
        try manager.createDirectory(atPath: destination.deletingLastPathComponent, withIntermediateDirectories: true)
        if Files.exists(destination) { try manager.removeItem(atPath: destination) }
        try manager.copyItem(atPath: URL(fileURLWithPath: source).resolvingSymlinksInPath().path, toPath: destination)
    }
}
