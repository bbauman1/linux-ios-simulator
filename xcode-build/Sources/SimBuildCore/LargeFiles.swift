import Foundation

/// Files that Git LFS keeps elsewhere. Without `git lfs pull` a clone has short texts in their place, which no app can read.
struct LargeFiles {
    private var folders: [String: String?] = [:], found: [String: Set<String>] = [:]

    /// The folder, from this one up, whose `.gitattributes` uses Git LFS.
    private mutating func repository(_ folder: String) -> String? {
        if let known = folders[folder] { return known }
        let result: String?
        if readText(folder.appending(path: ".gitattributes"))?.contains("filter=lfs") == true { result = folder }
        else if folder.count < 2 || Files.exists(folder.appending(path: ".git")) { result = nil }
        else { result = repository(folder.deletingLastPathComponent) }
        folders[folder] = .some(result)
        return result
    }
    private static func isLink(_ path: String) -> Bool {
        guard let size = (try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int, size < 300 else { return false }
        return FileManager.default.contents(atPath: path)?.starts(with: Data("version https://git-lfs.github.com/spec/".utf8)) == true
    }
    mutating func look(at path: String) {
        guard let root = repository(path.deletingLastPathComponent) else { return }
        for inside in [path] + (FileManager.default.subpaths(atPath: path) ?? []).map({ path.appending(path: $0) }) where Self.isLink(inside) {
            found[root, default: []].insert(inside)
        }
    }
    func report(_ diagnostics: Diagnostics) {
        for (root, files) in found.sorted(by: { $0.key < $1.key }) {
            let first = files.min()!.lastPathComponent
            diagnostics.warn((files.count == 1 ? "\(first) was" : "\(files.count) files, such as \(first), were")
                + " not downloaded with the project, and the app can't read what is in the place of \(files.count == 1 ? "it" : "them"). Get \(files.count == 1 ? "it" : "them") with 'git lfs pull' in this folder", path: root)
        }
    }
}
