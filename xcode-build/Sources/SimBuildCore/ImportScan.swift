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

    static func imports(_ module: String, _ text: String) -> Bool {
        text.contains(module) && text.split(separator: "\n").contains { swiftImport($0) == module || clangImport($0) == module }
    }
    /// Whether a file uses the Security framework, which Foundation brings along on Apple's systems.
    static func usesSecurity(_ text: String) -> Bool {
        text.hasWord(["Sec", "kSec", "errSec", "SSL", "kSSL", "errSSL", "CMS", "tls"]) { $0.map { (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains($0) } ?? false }
            || text.hasWord(["sec_", "tls_", "SEC_"]) { _ in true } || text.hasWord(["URLCredential", "serverTrust"]) { $0.map { !String.isWord($0) } ?? true }
    }
    /// Whether a file imports a module on iOS, without first asking if it exists or if this is another system.
    /// conditions: the target's own, such as DEBUG. Without them, code behind such a condition doesn't count.
    static func requires(_ module: String, _ text: String, conditions: Set<String>? = nil) -> Bool {
        // Such a file gets the import later, and doesn't have to name the module itself.
        if ["Darwin", "MachO", "UIKit"].contains(module), ToolSteps.showDarwin(text)?.contains("import \(module)") == true { return true }
        guard text.contains(module) else { return false }
        // One entry for each `#if` around the line: whether its current branch is sure to be used.
        var branches: [(isUsed: Bool, noneBefore: Bool)] = []
        func isPlain(_ name: Substring) -> Bool { name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" } }
        func certain(_ line: Substring) -> Bool {
            let condition = line.drop { !$0.isWhitespace }.prefix(while: { $0 != "/" }).filter { !$0.isWhitespace }
            return condition.split(separator: "||").contains { $0.split(separator: "&&").allSatisfy { term in
                let isNegated = term.hasPrefix("!"), name = term.drop { $0 == "!" }
                if name.hasPrefix("os("), name.hasSuffix(")") { return (name == "os(iOS)") != isNegated }
                if let conditions, isPlain(name) { return conditions.contains(String(name)) != isNegated }
                if name == "targetEnvironment(simulator)" { return !isNegated }
                if name == "DEBUG" { return true }  // Either way: an import that a release build doesn't need does no harm.
                return !isNegated && ["UIKit", "SwiftUI", "Foundation", "Network", "CryptoKit"].contains { name == "canImport(\($0))" }
            } }
        }
        /// Whether a condition is about other systems only, so that the branch after it is used.
        func impossible(_ line: Substring) -> Bool {
            let condition = line.drop { !$0.isWhitespace }.prefix(while: { $0 != "/" }).filter { !$0.isWhitespace }
            guard !condition.contains("((") else { return false }
            return condition.split(separator: "||").allSatisfy { $0.split(separator: "&&").contains { term in
                let isNegated = term.hasPrefix("!"), name = term.drop { $0 == "!" }
                if let conditions, isPlain(name) { return conditions.contains(String(name)) == isNegated }
                return name.hasPrefix("os(") && name.hasSuffix(")") && (name == "os(iOS)") == isNegated
            } }
        }
        // What a file imports only where there is no Darwin may be a library that the package leaves out for iOS.
        let everywhere: Set = ["Android", "Bionic", "Dispatch", "Foundation", "FoundationEssentials", "FoundationNetworking", "FoundationXML", "Glibc", "Musl", "WASILibc", "WinSDK", "ucrt"]
        var isElsewhere = false
        for line in text.split(separator: "\n") {
            let start = line.drop { $0 == " " || $0 == "\t" }
            if module == "Darwin" {
                if start.hasPrefix("#") { isElsewhere = start.hasPrefix("#if !canImport(Darwin)") && !start.contains("&&") }
                else if isElsewhere, start.contains("import"), let name = swiftImport(start), !everywhere.contains(name) { return true }
            }
            if start.hasPrefix("#if") { branches.append((certain(start), impossible(start))) }
            else if start.hasPrefix("#elseif") {
                if let b = branches.last { branches[branches.count - 1] = (certain(start), b.noneBefore && impossible(start)) }
            } else if start.hasPrefix("#else") { if let b = branches.last { branches[branches.count - 1].isUsed = b.noneBefore } }
            else if start.hasPrefix("#endif") { _ = branches.popLast() }
            else if branches.allSatisfy(\.isUsed), start.contains("import"), swiftImport(start) == module { return true }
        }
        return false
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
