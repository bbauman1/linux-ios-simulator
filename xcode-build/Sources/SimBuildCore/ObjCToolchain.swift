import Foundation

extension Toolchain {
    /// The toolchain for a build with Objective-C in it, or nil when this one will do. Makes that toolchain first if it isn't there.
    public func forObjectiveC(graph: BuildGraph, roots: [String], extensions: Bool = false) throws -> Toolchain? {
        guard !objcInterop, !objcToolchain.isEmpty, let found = Self.objectiveC(in: graph, roots: roots, extensions: extensions) else { return nil }
        let reason = "\(found.target) \(found.file.hasSuffix(".swift") ? "needs" : "contains") Objective-C (\(found.file.lastPathComponent))"
        FileHandle.standardError.write(Data("note: \(reason), so the compiler that knows Objective-C is used. --keep-toolchain turns that off\n".utf8))
        if fetchObjcToolchain.isEmpty {
            guard Files.exists(objcToolchain) else { throw SimBuildError("\(reason), but there is no \(objcToolchain)") }
        } else {
            // Its output is shown as it comes, because a download takes a while.
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = fetchObjcToolchain
            process.standardOutput = FileHandle.standardError
            guard try process.runStoppably() == 0, Files.exists(objcToolchain) else {
                throw SimBuildError("\(reason), and the compiler for it could not be set up. If the app can do without that code, try --keep-toolchain")
            }
        }
        return try Toolchain.load(objcToolchain)
    }

    /// The first file with Objective-C among everything that the roots need. Macros run on this machine, so they don't count, and
    /// extensions only do when they are built.
    static func objectiveC(in graph: BuildGraph, roots: [String], extensions: Bool = false) -> (target: String, file: String)? {
        var waiting = Array(roots.reversed()), seen = Set(roots)
        while let id = waiting.popLast() {
            guard let target = graph.targets[id], target.kind != .macro, extensions || roots.contains(id) || target.kind != .appExtension else { continue }
            if let file = target.sources.first(where: { isObjectiveC($0.path) || needsObjectiveC($0.path) }) { return (target.name, file.path) }
            if let file = makesEveryObject(target.sources.map(\.path)) { return (target.name, file) }
            for dependency in target.dependencies where seen.insert(dependency.id).inserted { waiting.append(dependency.id) }
        }
        return nil
    }

    /// Swift that only works with Objective-C's messages behind it: a collection that tells its observers of each change, as in Eureka.
    private static func needsObjectiveC(_ path: String) -> Bool {
        path.hasSuffix(".swift") && (["mutableArrayValue(forKey", "mutableSetValue(forKey", "mutableOrderedSetValue(forKey"] as [String]).contains { contains($0, path) }
    }

    /// `extension NSObject: Creatable {}` with a protocol that asks for `init()`, as in SideMenu. Only Objective-C's classes can all promise that.
    private static func makesEveryObject(_ paths: [String]) -> String? {
        let swift = paths.filter { $0.hasSuffix(".swift") }
        for path in swift where contains("extension NSObject", path) {
            guard let text = readText(path) else { continue }
            for found in text.matches(of: #/\bextension NSObject\s*:\s*([\w\s,.&]+?)\s*\{/#) {
                for name in found.1.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "_" }) {
                    for other in swift where contains("protocol \(name)", other) {
                        guard let text = readText(other), let start = text.firstMatch(of: try! Regex("\\bprotocol \(name)\\b[^{]*\\{"))?.range.upperBound else { continue }
                        if text[start...].prefix(while: { $0 != "}" }).contains(#/\binit\(\)/#) { return path }
                    }
                }
            }
        }
        return nil
    }

    private static func contains(_ word: String, _ path: String) -> Bool {
        guard let data = FileManager.default.contents(atPath: path), !data.isEmpty else { return false }
        return data.withUnsafeBytes { memmem($0.baseAddress!, $0.count, word, word.utf8.count) != nil }
    }

    /// Some packages have a `.m` file that is empty or only has C in it. Those build with any compiler.
    static func isObjectiveC(_ path: String) -> Bool {
        guard ["m", "mm"].contains(path.pathExtension), let text = readText(path) else { return false }
        return text.contains(#/@(implementation|interface|protocol|autoreleasepool|class|selector|import)\b/#)
            || text.contains(#/#import\s*<(Foundation|UIKit)\//#)  // functions that send messages
            || text.contains(#/\b(?:NS(?!Exception\b)|UI)[A-Z]\w+ *\*|\[\w+ (?:alloc|new)\]/#)  // its header may import UIKit
            || text.contains(#/\bNSException *\*/#) && text.contains("[")  // Only catching one, as AudioKitEX does, needs no more than the runtime.
    }
}
