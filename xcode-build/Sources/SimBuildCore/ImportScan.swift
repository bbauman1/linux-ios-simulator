import Foundation

/// Which modules a set of targets imports that nothing in the build provides.
public struct ImportReport: Codable {
    public struct Place: Codable { public var file: String; public var line: Int }
    public struct Module: Codable {
        public var name: String
        public var files: Int
        public var targets: [String]
        /// The first few places, or all of them when asked.
        public var places: [Place]
    }
    public var modules: [Module]

    public static func make(graph: BuildGraph, roots: [String], allPlaces: Bool) throws -> ImportReport {
        let targets = try graph.closure(of: roots).filter { ![.macro, .unsupported].contains($0.kind) }
        // Code that only macros use runs on the build machine.
        var needed: Set<String> = []
        func visit(_ id: String) {
            guard let target = graph.targets[id], target.kind != .macro, needed.insert(id).inserted else { return }
            target.dependencies.forEach { visit($0.id) }
        }
        roots.forEach(visit)
        let provided = Set(targets.map(\.moduleName))
        var places: [String: [Place]] = [:]
        var users: [String: Set<String>] = [:]
        for target in targets where needed.contains(target.id) {
            for source in target.sources {
                let role = fileRole(source.path)
                guard role == .swift || role == .clang, let text = readText(source.path) else { continue }
                var seen: Set<String> = []
                for (number, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                    guard let name = role == .swift ? swiftImport(line) : clangImport(line),
                          !provided.contains(name), seen.insert(name).inserted else { continue }
                    places[name, default: []].append(Place(file: source.path, line: number + 1))
                    users[name, default: []].insert(target.id)
                }
            }
        }
        return ImportReport(modules: places.map { name, all in
            Module(name: name, files: all.count, targets: (users[name] ?? []).sorted(), places: allPlaces ? all : Array(all.prefix(3)))
        }.sorted { ($1.files, $0.name) < ($0.files, $1.name) })
    }

    static func swiftImport(_ line: Substring) -> String? {
        var words = line.prefix { $0 != "/" && $0 != ";" }.split(whereSeparator: \.isWhitespace)[...]
        let modifiers: Set<Substring> = ["public", "internal", "private", "fileprivate", "package"]
        while let first = words.first, first.hasPrefix("@") || modifiers.contains(first) { words = words.dropFirst() }
        guard words.popFirst() == "import", let next = words.popFirst() else { return nil }
        let kinds: Set<Substring> = ["struct", "class", "enum", "protocol", "typealias", "func", "var", "let"]
        guard let path = kinds.contains(next) ? words.first : next else { return nil }
        let name = path.prefix { $0 != "." }
        return name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" } && !name.isEmpty ? String(name) : nil
    }

    static func clangImport(_ line: Substring) -> String? {
        let text = String(line).trimmed
        if text.hasPrefix("@import ") { return String(text.dropFirst(8).prefix { $0.isLetter || $0.isNumber || $0 == "_" }) }
        guard text.hasPrefix("#import") || text.hasPrefix("#include"), let open = text.firstIndex(of: "<"),
              let slash = text[open...].firstIndex(of: "/"), let close = text[open...].firstIndex(of: ">"),
              slash < close else { return nil }
        let folder = String(text[text.index(after: open)..<slash])
        // `<Foo/Foo.h>` is a framework; `<sys/types.h>` is not.
        return folder.first?.isUppercase == true ? folder : nil
    }
}
