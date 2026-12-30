import Foundation

/// Projects and pods can link an `.xcframework`, which holds a library that is only given out compiled. Here each of them becomes a
/// target of its own, like the binary targets of packages, so that `BinaryLibrary` can convert it.
enum CompiledLibraries {
    static func adopt(_ graph: BuildGraph) {
        for target in graph.allTargets where target.package == nil {
            for path in target.prebuiltLibraries where path.pathExtension == "xcframework" {
                target.addDependency(add(path, for: target, to: graph), link: true)
            }
            target.prebuiltLibraries.removeAll { $0.pathExtension == "xcframework" }
            // The library is linked into the app, so there is nothing to embed.
            for index in target.copyPhases.indices {
                target.copyPhases[index].items.removeAll { if case .file(let path) = $0 { path.pathExtension == "xcframework" } else { false } }
            }
        }
        adoptPods(graph)
    }

    /// A pod's compiled libraries are only named in a script, which copies them to where the linker finds them.
    private static func adoptPods(_ graph: BuildGraph) {
        var libraries: [String: [String]] = [:]
        for pod in graph.allTargets where pod.package == nil {
            pod.scripts.removeAll { phase in
                guard phase.name == "[CP] Copy XCFrameworks" else { return false }
                libraries[pod.id, default: []] += phase.inputPaths(pod.settings).map(standardize).filter { $0.pathExtension == "xcframework" }
                    .map { add($0, for: pod, to: graph) }
                return true
            }
        }
        for target in graph.allTargets where target.package == nil {
            for id in ([target.id] + target.dependencies.map(\.id)).flatMap({ libraries[$0] ?? [] }) { target.addDependency(id, link: true) }
        }
    }

    private static func add(_ path: String, for user: BuildTarget, to graph: BuildGraph) -> String {
        let id = "library:" + path, name = path.lastPathComponent.deletingPathExtension
        if graph.targets[id] == nil {
            let target = BuildTarget(id: id, name: name, kind: .binary, container: user.container, settings: user.settings)
            target.package = PackageTargetInfo(identity: "library-" + stableHash(Data(path.utf8)).prefix(8), name: name,
                                               directory: path.deletingLastPathComponent, defaultLocalization: nil)
            target.prebuiltLibraries = [path]
            graph.add(target)
        }
        return id
    }
}
