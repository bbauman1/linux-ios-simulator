import Foundation

/// Libraries that a package offers only as a compiled download, given by the user instead: `SIM_LIBRARIES` names a folder with
/// one item for each binary target. Either
/// - a folder with the target's name that holds a library for Linux (`.a` or `.so`), built from its source, and, if the download has them,
///   `include/` with its headers and a `module.modulemap`; or
/// - an `.xcframework` with the target's name. One that has only headers gets sources that do as little as possible: see `StandIn`; or
/// - for a Bazel workspace, a folder with the name of a rule that simbuild can't run, which holds the source files that the rule makes.
struct OwnLibrary {
    var archives: [String]
    var headers: String?

    static func path(for target: String) -> String? {
        guard let folder = ProcessInfo.processInfo.environment["SIM_LIBRARIES"], !folder.isEmpty else { return nil }
        let place = standardize(folder.hasPrefix("/") ? folder : FileManager.default.currentDirectoryPath.appending(path: folder))
        return [target, target + ".xcframework"].map { place.appending(path: $0) }.first(where: Files.isDirectory)
    }

    static func sources(at path: String) -> [String]? {
        let files = ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []).sorted().map { path.appending(path: $0) }.filter { !Files.isDirectory($0) }
        return files.isEmpty || files.contains { $0.pathExtension == "a" } ? nil : files
    }

    /// Nil for an xcframework and for a folder without a library.
    init?(at path: String) {
        if path.pathExtension == "a" { (archives, headers) = ([path], nil); return }  // Made while building
        guard path.pathExtension != "xcframework", path.pathExtension != "artifactbundle" else { return nil }
        archives = ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []).filter { ["a", "so"].contains($0.pathExtension) }.sorted().map { path.appending(path: $0) }
        if archives.isEmpty { return nil }
        let folder = path.appending(path: "include")
        headers = Files.isDirectory(folder) ? folder : nil
    }

    /// A module map may name the library too.
    var linkFlags: [String] {
        ["-L" + archives[0].deletingLastPathComponent] + archives.map { $0.pathExtension == "so" ? "-l:" + $0.lastPathComponent : $0 }
    }
    /// Where a program looks for shared ones, which stay in their place.
    var runPaths: [String] { archives.contains { $0.pathExtension == "so" } ? [archives[0].deletingLastPathComponent] : [] }
    var moduleMap: String? { headers.map { $0.appending(path: "module.modulemap") }.flatMap { Files.exists($0) ? $0 : nil } }
    var clangFlags: [String] { (headers.map { ["-I" + $0] } ?? []) + (moduleMap.map { ["-fmodule-map-file=" + $0] } ?? []) }
}
