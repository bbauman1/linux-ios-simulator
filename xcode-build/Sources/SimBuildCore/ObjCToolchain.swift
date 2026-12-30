import Foundation

extension Toolchain {
    /// The toolchain for a build with Objective-C in it, or nil when this one will do. Makes that toolchain first if it isn't there.
    public func forObjectiveC(graph: BuildGraph, roots: [String], extensions: Bool = false) throws -> Toolchain? {
        guard !objcInterop, !objcToolchain.isEmpty, let found = Self.objectiveC(in: graph, roots: roots, extensions: extensions) else { return nil }
        let reason = "\(found.target) contains Objective-C (\(found.file.lastPathComponent))"
        FileHandle.standardError.write(Data("note: \(reason), so the compiler that knows Objective-C is used. --keep-toolchain turns that off\n".utf8))
        if fetchObjcToolchain.isEmpty {
            guard Files.exists(objcToolchain) else { throw SimBuildError("\(reason), but there is no \(objcToolchain)") }
        } else {
            // Its output is shown as it comes, because a download takes a while.
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            process.arguments = fetchObjcToolchain
            process.standardOutput = FileHandle.standardError
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0, Files.exists(objcToolchain) else {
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
            if let file = target.sources.first(where: { isObjectiveC($0.path) }) { return (target.name, file.path) }
            for dependency in target.dependencies where seen.insert(dependency.id).inserted { waiting.append(dependency.id) }
        }
        return nil
    }

    /// Some packages have a `.m` file that is empty or only has C in it. Those build with any compiler.
    private static func isObjectiveC(_ path: String) -> Bool {
        guard ["m", "mm"].contains(path.pathExtension), let text = readText(path) else { return false }
        return text.contains(#/@(implementation|interface|protocol|autoreleasepool|class|selector|import)\b/#)
            || text.contains(#/#import\s*<(Foundation|UIKit)\//#)  // functions that send messages
            || text.contains(#/\bNS[A-Z]\w+ *\*/#)
    }
}
