import Foundation

/// CocoaPods writes an ordinary Xcode project, except that scripts copy its products into the app. Those scripts need tools that
/// only a Mac has, so what they do is described here as if the project itself said so.
enum CocoaPods {
    static func adapt(_ graph: BuildGraph) {
        var products: [String: String] = [:]
        for target in graph.allTargets where target.package == nil {
            let settings = target.settings
            let name = settings.string("FULL_PRODUCT_NAME")
            if !name.isEmpty { products[standardize(settings.string("TARGET_BUILD_DIR").appending(path: name))] = target.id }
        }
        for target in graph.allTargets where target.package == nil {
            // Files with one empty Objective-C class, which are there because Apple's linker wants every library to have code.
            target.sources.removeAll { $0.path.hasSuffix("-dummy.m") && $0.path.contains("/Target Support Files/") }

            var embedded: [String] = []
            target.scripts.removeAll { phase in
                if phase.name == "Copy generated compatibility header" {
                    let inputs = phase.inputPaths(target.settings)
                    guard let map = inputs.first(where: { $0.pathExtension == "modulemap" }),
                          let umbrella = inputs.first(where: { $0.hasSuffix("-umbrella.h") }),
                          let destination = phase.outputPaths(target.settings).first(where: { $0.pathExtension == "modulemap" })
                    else { return false }
                    target.podModuleMap = (map, umbrella, destination)
                    return true
                }
                guard phase.name.hasPrefix("[CP] ") else { return false }
                if phase.script.contains("-frameworks.sh\"") {
                    embedded += inputs(of: phase, target)
                    return true
                }
                if phase.script.contains("-resources.sh\"") {
                    target.resources += inputs(of: phase, target).map { ResourceFile(path: $0) }
                    return true
                }
                return false
            }
            copy(embedded.compactMap { path in
                if let id = products[path] { return .product(id) }
                if !Files.exists(path) { graph.diagnostics.warn("\(target.id): a framework that a pod needs is missing", path: path) }
                return Files.exists(path) ? .file(path) : nil
            }, "Embed Pods Frameworks", "$(TARGET_BUILD_DIR)/$(FRAMEWORKS_FOLDER_PATH)", target)

            // A resource can be something that another target builds, such as a bundle.
            var built: [CopyPhase.Item] = []
            target.resources.removeAll { resource in
                guard let id = products[standardize(target.settings.expand(resource.path))], id != target.id else { return false }
                built.append(.product(id))
                return true
            }
            copy(built, "Copy built resources", "$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)", target)
        }
    }

    private static func copy(_ items: [CopyPhase.Item], _ name: String, _ destination: String, _ target: BuildTarget) {
        guard !items.isEmpty else { return }
        for case .product(let id) in items { target.addDependency(id, link: false) }
        target.copyPhases.append(CopyPhase(name: name, destination: destination, items: items))
    }

    /// What a script copies, for the configuration that is being built. The script itself is on the list too.
    private static func inputs(of phase: ScriptPhase, _ target: BuildTarget) -> [String] {
        phase.inputPaths(target.settings).map(standardize).filter { $0.pathExtension != "sh" }
    }
}

/// Projects can link what another target builds by naming it in a linker flag, which is how CocoaPods does it. Xcode then finds it
/// by name in the products folder.
enum LinkerFlags {
    static func resolve(_ graph: BuildGraph) {
        var builders: [String: [String]] = [:]
        for target in graph.allTargets where target.package == nil && (target.kind.linksStatically || target.kind.isDynamicCode) {
            builders[target.settings.string("FULL_PRODUCT_NAME"), default: []].append(target.id)
        }
        let binaries = graph.allTargets.filter { $0.id.hasPrefix("library:") }
        for target in graph.allTargets where target.package == nil && target.kind != .aggregate {
            var words = target.settings.list("OTHER_LDFLAGS")[...]
            while let word = words.popFirst() {
                var names: [String] = []
                if word == "-framework" || word == "-weak_framework", let name = words.popFirst() { names = [name + ".framework"] }
                else if word.hasPrefix("-l") { names = ["lib\(word.dropFirst(2)).a", "lib\(word.dropFirst(2)).dylib"] }
                let library = names.first?.deletingPathExtension
                if let id = binaries.first(where: { $0.name == library || "lib" + $0.name == library })?.id {
                    target.addDependency(id, link: true)
                    continue
                }
                guard let ids = names.compactMap({ builders[$0] }).first else { continue }
                // Projects for several platforms have several targets with one product name.
                let known = ids.count == 1 ? ids : ids.filter { reaches($0, from: target.id, graph) }
                if known.count == 1, known[0] != target.id, !reaches(target.id, from: known[0], graph) {
                    target.addDependency(known[0], link: true)
                }
            }
        }
    }

    private static func reaches(_ goal: String, from start: String, _ graph: BuildGraph) -> Bool {
        var seen: Set<String> = [start], waiting = [start]
        while let next = waiting.popLast() {
            for dependency in graph.targets[next]?.dependencies ?? [] {
                if dependency.id == goal { return true }
                if seen.insert(dependency.id).inserted { waiting.append(dependency.id) }
            }
        }
        return false
    }
}

extension ScriptPhase {
    func inputPaths(_ settings: SettingsScope) -> [String] { Self.paths(inputs, inputFileLists, settings) }
    func outputPaths(_ settings: SettingsScope) -> [String] { Self.paths(outputs, outputFileLists, settings) }

    static func paths(_ items: [String], _ lists: [String], _ settings: SettingsScope) -> [String] {
        let root = settings.string("SRCROOT")
        let listed = lists.flatMap { list in
            (readText(absolute(settings.expand(list), relativeTo: root)) ?? "").split(separator: "\n")
                .map { String($0).trimmed }.filter { !$0.isEmpty && !$0.hasPrefix("#") }
        }
        return (items + listed).map { settings.expand($0) }.filter { !$0.isEmpty }.map { absolute($0, relativeTo: root) }
    }
}
