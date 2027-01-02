import Foundation

enum FileRole { case swift, clang, header, resource, model, metal, assembly, ignored }

func fileRole(_ path: String) -> FileRole {
    switch path.pathExtension {
    case "swift": return .swift
    case "m", "mm", "c", "cc", "cpp", "cxx", "c++": return .clang
    case "s", "asm": return .assembly
    case "h", "hh", "hpp", "hxx", "pch", "inc", "ipp", "def": return .header
    case "metal": return .metal
    case "xcdatamodeld", "xcdatamodel", "intentdefinition", "mlmodel", "mlpackage", "xcmappingmodel": return .model
    case "xcconfig", "entitlements", "modulemap", "docc", "apinotes", "xcodeproj", "xcworkspace",
         "xctestplan", "playground", "tbd", "air": return .ignored
    default: return .resource
    }
}

/// Folders that count as one file.
func isOpaqueDirectory(_ path: String) -> Bool {
    ["xcassets", "bundle", "framework", "xcframework", "xcdatamodeld", "xcdatamodel", "docc", "scnassets",
     "xcstickers", "icon", "mlpackage", "mlmodelc", "xcodeproj", "xcworkspace", "playground", "momd",
     "xcmappingmodel", "rkassets", "atlas", "spriteatlas", "app", "xctestplan", "storyboardc"]
        .contains(path.pathExtension)
}

enum Files {
    static func isDirectory(_ path: String) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &directory) && directory.boolValue
    }

    static func exists(_ path: String) -> Bool { FileManager.default.fileExists(atPath: path) }

    /// The path as the disk spells it. A Mac's disk ignores case, so projects get away with `Bucketlist` for `BucketList`.
    static func onDisk(_ path: String) -> String {
        guard path.hasPrefix("/"), !path.contains("$("), !exists(path) else { return path }
        let parent = (path as NSString).deletingLastPathComponent, name = (path as NSString).lastPathComponent
        guard parent != path else { return path }
        let folder = onDisk(parent)
        if exists(folder.appending(path: name)) { return folder.appending(path: name) }
        let match = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted().first { $0.lowercased() == name.lowercased() }
        return match.map { folder.appending(path: $0) } ?? path
    }

    /// Relative paths of the files below `root`, in a stable order. Opaque folders are returned whole.
    static func walk(_ root: String, skip: (String) -> Bool = { _ in false }, entersPackage: (String) -> Bool = { _ in false }) -> [String] {
        var result: [String] = []
        func visit(_ relative: String) {
            let directory = root.appending(path: relative)
            for name in ((try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? []).sorted() {
                if name.hasPrefix(".") { continue }
                let path = relative.isEmpty ? name : relative + "/" + name
                if skip(path) { continue }
                if isDirectory(root.appending(path: path)), !isOpaqueDirectory(name) {
                    // A package inside a project folder is a dependency, not part of the target.
                    if !isPackage(root.appending(path: path)) || entersPackage(path) { visit(path) }
                }
                else { result.append(path) }
            }
        }
        visit("")
        return result
    }

    /// Whether a folder holds a package manifest. An ordinary source file can be called Package.swift too, as in RevenueCat.
    static func isPackage(_ folder: String) -> Bool {
        guard let text = try? String(contentsOfFile: folder.appending(path: "Package.swift"), encoding: .utf8) else { return false }
        return text.contains("swift-tools-version") || text.contains("import PackageDescription")
    }

    /// Folders below `root` that hold a Swift package, without looking inside those packages.
    static func packages(in root: String, depth: Int) -> [String] {
        if isPackage(root) { return [root] }
        guard depth > 0 else { return [] }
        return ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []).sorted()
            .filter { !$0.hasPrefix(".") && !isOpaqueDirectory($0) }
            .map { root.appending(path: $0) }
            .filter(isDirectory)
            .flatMap { packages(in: $0, depth: depth - 1) }
    }

    /// Leaves the file alone when nothing changed, so that nothing downstream is rebuilt.
    @discardableResult
    static func writeIfChanged(_ data: Data, to path: String) throws -> Bool {
        if FileManager.default.contents(atPath: path) == data { return false }
        try FileManager.default.createDirectory(atPath: path.deletingLastPathComponent, withIntermediateDirectories: true)
        try data.write(to: URL(fileURLWithPath: path), options: .atomic)
        return true
    }

    @discardableResult
    static func writeIfChanged(_ text: String, to path: String) throws -> Bool {
        try writeIfChanged(Data(text.utf8), to: path)
    }
}

/// `en` for `Resources/en.lproj/Localizable.strings`.
func region(of path: String) -> String? {
    path.split(separator: "/").dropLast().last { $0.hasSuffix(".lproj") }.map { String($0.dropLast(6)) }
}
