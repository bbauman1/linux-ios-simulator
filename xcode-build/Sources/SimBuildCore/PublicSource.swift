import Foundation

/// The public source of a library that a package only gives out compiled for Apple's systems, such as Lottie's package for quick
/// builds. Used when the compiled library can't be converted for Linux.
struct PublicSource: Equatable {
    var repository: BuildToolProgram.Source
    var target: String
    /// Replaces the package's default traits.
    var traits: Set<String>?
    /// Targets of the same group that it uses, instead of what its own package says.
    var uses: [String]?
    /// Added for Swift, and for the C headers that it reads.
    var swiftConditions: [String] = []
    var cConditions: [String] = []
    /// Off when the library was not built as a package.
    var isPackage = true

    /// In the order in which they are needed.
    static func parts(of name: String, address: String) -> [PublicSource] {
        guard let release = BuildToolProgram.Source(address) else { return [] }
        if release.owner.lowercased() == "duckduckgo", release.repository == "GRDB.swift", name == "GRDB",
           let database = BuildToolProgram.Source("https://github.com/skiptools/swift-sqlcipher/releases/download/1.9.0/source"),
           let library = BuildToolProgram.Source("https://github.com/groue/GRDB.swift/releases/download/v6.29.3/source") {
            // GRDB with SQLCipher in place of the system's SQLite. The repository has only the recipe, for Xcode.
            return [
                PublicSource(repository: database, target: "SQLCipher", traits: [
                    "THREADSAFE_1", "ENABLE_COLUMN_METADATA", "ENABLE_FTS3", "ENABLE_FTS4", "ENABLE_FTS5", "ENABLE_RTREE", "ENABLE_SNAPSHOT",
                    "ENABLE_MATH_FUNCTIONS", "ENABLE_SESSION", "ENABLE_PREUPDATE_HOOK", "ENABLE_STAT4"],
                    // libsodium has a function of this name too, and both end up in one program here.
                    cConditions: ["blake2b_init=sqlcipher_blake2b_init"]),
                PublicSource(repository: library, target: "GRDB", uses: ["SQLCipher"], swiftConditions: ["GRDBCIPHER", "SQLITE_HAS_CODEC"],
                             cConditions: ["SQLITE_HAS_CODEC"], isPackage: false),
            ]
        }
        return [PublicSource(repository: release, target: name)]
    }

    /// The target and those of the same package that it needs, or nil if the package has no source for it.
    func targets(in manifest: [String: Any]) -> [[String: Any]]? {
        let all = Dictionary((manifest["targets"] as? [[String: Any]] ?? []).compactMap { json in (json["name"] as? String).map { ($0, json) } },
                             uniquingKeysWith: { first, _ in first })
        var found: [[String: Any]] = [], seen: Set<String> = []
        func add(_ name: String) -> Bool {
            guard seen.insert(name).inserted else { return true }
            guard var json = all[name], ["regular", "system"].contains(json["type"] as? String) else { return false }
            if name == target, let uses { json["dependencies"] = uses.map { ["byName": [$0, NSNull()]] } }
            else {
                for dependency in json["dependencies"] as? [[String: Any]] ?? [] {
                    guard let (kind, value) = dependency.first, kind != "product", let next = (value as? [Any])?.first as? String, add(next) else { return false }
                }
            }
            if name == target {
                func setting(_ tool: String, _ kind: String, _ value: Any) -> [String: Any] { ["tool": tool, "kind": [kind: ["_0": value]]] }
                json["settings"] = (json["settings"] as? [[String: Any]] ?? []) + swiftConditions.map { setting("swift", "define", $0) }
                    + cConditions.flatMap { [setting("c", "define", $0), setting("swift", "unsafeFlags", ["-Xcc", "-D" + $0])] }
            }
            found.append(json)
            return true
        }
        return add(target) ? found : nil
    }
}

extension BuildToolProgram.Source {
    /// A folder with the source of this version, downloaded the first time.
    func download() throws -> String {
        let environment = ProcessInfo.processInfo.environment
        let cache = environment["XDG_CACHE_HOME"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? NSHomeDirectory().appending(path: ".cache")
        let sources = cache.appending(path: "tapsim/sources")
        let folder = sources.appending(path: [owner, repository, version].joined(separator: "-").replacingOccurrences(of: "/", with: "-"))
        if Files.exists(folder.appending(path: "Package.swift")) { return folder }
        let work = "\(folder).new-\(ProcessInfo.processInfo.processIdentifier)"
        try FileManager.default.createDirectory(atPath: sources, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: work) }
        let clone = try runProcess(["git", "clone", "-q", "--depth", "1", "--branch", version, "--", "https://github.com/\(owner)/\(repository)", work])
        guard clone.status == 0 else { throw SimBuildError("github.com/\(owner)/\(repository) \(version) could not be downloaded: \(clone.errors.trimmed)") }
        // Another build may have been faster.
        if rename(work, folder) != 0, !Files.exists(folder.appending(path: "Package.swift")) { throw SimBuildError("cannot write \(folder)") }
        return folder
    }
}
