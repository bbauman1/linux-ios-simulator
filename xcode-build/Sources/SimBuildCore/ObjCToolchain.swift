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
            if let file = plainBytes(in: target) { return (target.name, file) }
            for dependency in target.dependencies where seen.insert(dependency.id).inserted { waiting.append(dependency.id) }
        }
        return nil
    }

    /// Swift that only works with Objective-C's messages behind it: a collection that tells its observers of each change, as in Eureka.
    private static func needsObjectiveC(_ path: String) -> Bool {
        guard path.hasSuffix(".swift"), let data = FileManager.default.contents(atPath: path) else { return false }
        return (["mutableArrayValue(forKey", "mutableSetValue(forKey", "mutableOrderedSetValue(forKey"] as [String]).contains { word in
            data.withUnsafeBytes { memmem($0.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!, $0.count, word, strlen(word)) != nil }
        }
    }

    /// Generic code for `BitwiseCopyable` values that is given points and sizes. They come from a header on Apple's systems, which makes
    /// them such values. Linux's Foundation declares them in Swift and doesn't say so, and nobody else may.
    private static func plainBytes(in target: BuildTarget) -> String? {
        let swift = target.sources.map(\.path).filter { $0.hasSuffix(".swift") }
        func has(_ path: String, _ words: [String]) -> Bool {
            guard let data = FileManager.default.contents(atPath: path) else { return false }
            return words.contains { word in data.withUnsafeBytes { memmem($0.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!, $0.count, word, strlen(word)) != nil } }
        }
        guard let file = swift.first(where: { has($0, [": BitwiseCopyable", "& BitwiseCopyable"]) }) else { return nil }
        return swift.contains { has($0, ["<CGPoint>", "<CGSize>", "<CGRect>", "<CGFloat>", "CGPoint.self", "CGSize.self", "CGRect.self"]) } ? file : nil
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
