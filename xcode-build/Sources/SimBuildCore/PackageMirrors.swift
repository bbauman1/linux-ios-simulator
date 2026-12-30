import Foundation

/// Packages from the internet that ask for newer Swift tools than the installed ones. SwiftPM refuses those before anything can be
/// read, so it gets a copy of the repository in which the manifest of each such version asks for the installed tools.
struct PackageMirrors {
    /// Holds a `mirrors.json` and the copies.
    let folder: String
    let installed: PackageLoader.ToolsVersion
    private var file: String { folder.appending(path: "mirrors.json") }

    /// Options for `swift package`, once there is a copy.
    var arguments: [String] { Files.exists(file) ? ["--config-path", folder] : [] }

    /// The packages that SwiftPM's errors name, for example "'nuke' >= 14.0.0 contains incompatible tools version (6.4.0)". It doesn't
    /// always give the reason, so these may have another problem.
    static func suspects(in errors: String) -> [String] {
        let lines = errors.split(separator: "\n").filter { $0.contains("could not be resolved") || $0.contains("tools version") }
        return Set(lines.flatMap { line in line.split(separator: "'", omittingEmptySubsequences: false).enumerated().filter { $0.offset % 2 == 1 }.map { String($0.element) } }).sorted()
    }

    /// Makes copies of those that ask for newer tools, and gives their names. `scratch` is where SwiftPM keeps its own clones.
    func add(_ suspects: [String], scratch: String) throws -> [String] {
        let clones = scratch.appending(path: "repositories")
        var added: [String] = []
        for name in suspects {
            let copy = folder.appending(path: name + ".git")
            guard !Files.exists(copy), let clone = (try? FileManager.default.contentsOfDirectory(atPath: clones))?
                .first(where: { $0.lowercased().range(of: "^\(NSRegularExpression.escapedPattern(for: name.lowercased()))-[0-9a-f]+$", options: .regularExpression) != nil }),
                let url = try source(of: clones.appending(path: clone)) else { continue }
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            guard try runProcess(["git", "clone", "-q", "--mirror", clones.appending(path: clone), copy]).status == 0 else { continue }
            guard try lower(copy) else { try? FileManager.default.removeItem(atPath: copy); continue }
            try note(url, copy)
            added.append(name)
        }
        return added
    }
    /// SwiftPM clones from its cache, which knows the address.
    private func source(of clone: String) throws -> String? {
        var place = clone, last: String?
        for _ in 0..<3 {
            let url = try runProcess(["git", "-C", place, "config", "remote.origin.url"]).output.trimmed
            guard url.hasPrefix("/") || url.hasPrefix("file:") else { return url.isEmpty ? last : url }
            last = url
            place = url.replacingOccurrences(of: "file://", with: "")
        }
        return last
    }
    private func note(_ url: String, _ copy: String) throws {
        let plain = url.hasSuffix(".git") ? String(url.dropLast(4)) : url
        var entries: [[String: String]] = []
        if let data = FileManager.default.contents(atPath: file), let old = try JSONSerialization.jsonObject(with: data) as? [String: Any] { entries = old["object"] as? [[String: String]] ?? [] }
        entries += [plain, plain + ".git"].map { ["original": $0, "mirror": "file://" + copy] }
        try JSONSerialization.data(withJSONObject: ["object": entries, "version": 1] as [String: Any], options: [.sortedKeys, .prettyPrinted]).write(to: URL(fileURLWithPath: file))
    }
    /// Gives every tag that needs it a commit with the older version in its manifest.
    private func lower(_ copy: String) throws -> Bool {
        func git(_ arguments: String..., index: String? = nil, input: String? = nil) throws -> String? {
            let who = ["GIT_AUTHOR_NAME=simbuild", "GIT_AUTHOR_EMAIL=simbuild@localhost", "GIT_COMMITTER_NAME=simbuild", "GIT_COMMITTER_EMAIL=simbuild@localhost",
                       "GIT_AUTHOR_DATE=2000-01-01T00:00:00Z", "GIT_COMMITTER_DATE=2000-01-01T00:00:00Z"]
            let result = try runProcess(["env"] + who + (index.map { ["GIT_INDEX_FILE=" + $0] } ?? []) + ["git", "-C", copy] + arguments, input: input)
            return result.status == 0 ? result.output : nil
        }
        var commits: [String: String] = [:]
        let scratch = copy.appending(path: "simbuild"), index = scratch + ".index", manifest = scratch + ".swift"
        for tag in (try git("tag") ?? "").split(separator: "\n").map(String.init) {
            guard let old = try git("rev-parse", tag + "^{commit}")?.trimmed, let names = try git("ls-tree", "--name-only", tag), !names.contains("Package@swift-"),
                  let text = try git("show", tag + ":Package.swift"), let wanted = PackageLoader.toolsVersion(text), wanted > installed else { continue }
            try PackageLoader.withToolsVersion(installed, text).write(toFile: manifest, atomically: true, encoding: .utf8)
            guard let blob = try git("hash-object", "-w", manifest)?.trimmed, try git("read-tree", tag, index: index) != nil,
                  try git("update-index", "--cacheinfo", "100644,\(blob),Package.swift", index: index) != nil, let tree = try git("write-tree", index: index)?.trimmed,
                  let commit = try git("commit-tree", tree, "-p", old, "-m", "Ask for the installed Swift tools")?.trimmed,
                  try git("update-ref", "refs/tags/" + tag, commit) != nil else { continue }
            commits[old] = commit
        }
        try JSONEncoder().encode(commits).write(to: URL(fileURLWithPath: scratch + ".json"))
        return !commits.isEmpty
    }

    /// Pinned revisions of the packages with a copy mean the original commits.
    func adapt(_ pins: Data) -> Data {
        guard var text = String(data: pins, encoding: .utf8) else { return pins }
        for copy in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [] where copy.hasSuffix(".git") {
            guard let data = FileManager.default.contents(atPath: folder.appending(path: copy).appending(path: "simbuild.json")), let commits = try? JSONDecoder().decode([String: String].self, from: data) else { continue }
            for (old, new) in commits { text = text.replacingOccurrences(of: old, with: new) }
        }
        return Data(text.utf8)
    }
}
