import Foundation

public struct LoadOptions {
    public var context: SettingsContext
    public var locations: BuildLocations
    public var toolchain: Toolchain
    /// Settings given on the command line, above everything in the project.
    public var overrides: [String: String]
    /// Reading a package runs its manifest, and may download other packages.
    public var readPackages: Bool
    public var updatePackages = false
    /// Whether tests will be built. Packages that only they use are left out otherwise: many need a Mac, and would stop the app.
    public var includesTests = true
    /// The simbuild program. With it, manifests are read as they are on a Mac.
    public var tool: String?

    public init(context: SettingsContext = SettingsContext(), locations: BuildLocations, toolchain: Toolchain = Toolchain(),
                overrides: [String: String] = [:], readPackages: Bool = true) {
        self.context = context
        self.locations = locations
        self.toolchain = toolchain
        self.overrides = overrides
        self.readPackages = readPackages
    }
}

public enum Workspace {
    /// Without the packages that only tests use. One that nothing names stays, because the project may count on it being there.
    static func packagesOfApps(_ packages: [RemotePackage], _ graph: BuildGraph) -> [RemotePackage] {
        func used(byTests tests: Bool) -> [PackageProductReference] {
            graph.allTargets.filter { $0.kind.isTest == tests }.flatMap { $0.packageProducts + $0.pluginProducts }
        }
        let apps = used(byTests: false), products = Set(apps.map(\.product))
        guard !apps.contains(where: { $0.package == nil }) else { return packages }
        let needed = Set(apps.compactMap(\.package))
        let extra = Set(used(byTests: true).filter { !products.contains($0.product) }.compactMap(\.package)).subtracting(needed)
        return packages.filter { !extra.contains(packageIdentity($0.url)) }
    }

    /// Finds what to open in a folder, the way a person would: workspace, then project, then package.
    public static func find(_ path: String) throws -> String {
        let path = absolute(path, relativeTo: FileManager.default.currentDirectoryPath)
        guard Files.exists(path) else { throw SimBuildError("no such file: \(path)") }
        if ["xcodeproj", "xcworkspace"].contains(path.pathExtension) { return path }
        if path.lastPathComponent == "Package.swift" { return path.deletingLastPathComponent }
        var names = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
        if names.contains("Package.swift") {
            // CocoaPods' template for libraries puts a link to the example's pods next to the package, and older versions of SwiftPM made
            // projects from packages. Both are only as good as the last time someone made them.
            names.removeAll { name in
                name == "_Pods.xcodeproj" || (name.pathExtension == "xcodeproj"
                    && readText(path.appending(path: name + "/project.pbxproj"))?.contains("::SwiftPMPackageDescription\"") == true)
            }
        }
        for type in ["xcworkspace", "xcodeproj"] {
            let matches = names.filter { $0.pathExtension == type }.sorted()
            if matches.count == 1 { return path.appending(path: matches[0]) }
            if matches.count > 1 { throw SimBuildError("several candidates in \(path): \(matches.joined(separator: ", "))") }
        }
        if names.contains("Package.swift") || BazelLoader.isWorkspace(path) { return path }
        throw SimBuildError("no workspace, project or Package.swift in \(path)")
    }

    public static func load(_ rawPath: String, options: LoadOptions) throws -> BuildGraph {
        try XcodeGen.generateIfNeeded(for: rawPath, toolchain: options.toolchain)
        let path = try find(rawPath)
        let graph = BuildGraph(diagnostics: Diagnostics())
        let projects = XcodeProjectLoader(graph: graph, options: options)
        let packages = PackageLoader(graph: graph, options: options)
        var local: [String] = []
        var resolved: [String] = []
        var isMissingPackages = false

        switch path.pathExtension {
        case "xcodeproj":
            try projects.load(path)
            // The example of a library often has a project of its own, and only the workspace around both makes Xcode build the library.
            if !projects.missingProducts.isEmpty, let workspace = workspace(around: path) {
                try projects.loadBuilders(from: contents(of: workspace).filter { $0.pathExtension == "xcodeproj" })
            }
        case "xcworkspace":
            resolved.append(path.appending(path: "xcshareddata/swiftpm/Package.resolved"))
            for item in try contents(of: path) {
                if item.pathExtension == "xcodeproj" {
                    if Files.exists(item) { try projects.load(item) }
                    else { graph.diagnostics.warn("project in the workspace is missing: \(item)"
                        + (item.hasSuffix("/Pods/Pods.xcodeproj") ? "; run `pod install`" : ""), path: path) }
                } else if Files.exists(item.appending(path: "Package.swift")) { local.append(item) }
            }
            projects.loadSchemes(path)
        default:
            if !Files.exists(path.appending(path: "Package.swift")) { try BazelLoader(graph: graph, options: options).load(path); break }
            local.append(path)
            resolved.append(path.appending(path: "Package.resolved"))
        }
        projects.resolveProducts()

        try packages.load(local: local + projects.localPackages, remote: options.includesTests ? projects.remotePackages : packagesOfApps(projects.remotePackages, graph),
                          resolvedFiles: resolved + projects.resolvedFiles)
        if options.readPackages {
            for target in graph.allTargets where options.includesTests || !target.kind.isTest || target.package != nil {
                for reference in target.packageProducts {
                    guard let ids = packages.targets(for: reference) else {
                        if let package = reference.package, packages.missing.contains(packageIdentity(package)) { continue }
                        graph.diagnostics.error("\(target.id) needs package product '\(reference.product)', which was not found")
                        isMissingPackages = true
                        continue
                    }
                    for id in ids where graph.targets[id] != nil { target.addDependency(id, link: true) }
                }
                for plugin in target.pluginProducts { packages.connectPlugin(target, named: plugin.product, package: plugin.package) }
            }
        }
        if isMissingPackages, path.pathExtension == "xcodeproj", let workspace = workspace(around: path) {
            graph.diagnostics.warn("a workspace contains this project and perhaps the missing packages. Build that instead: \(workspace)")
        }
        CompiledLibraries.adopt(graph)
        CocoaPods.adapt(graph)
        LinkerFlags.resolve(graph)
        for target in graph.allTargets where !target.buildRulePatterns.isEmpty {
            graph.diagnostics.warn("\(target.id) has custom build rules, which are not run: "
                + target.buildRulePatterns.joined(separator: ", "))
        }
        return graph
    }

    /// A workspace beside a project or up to two folders above it that lists the project.
    private static func workspace(around project: String) -> String? {
        var folder = project.deletingLastPathComponent
        for _ in 0..<3 {
            let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".xcworkspace") }.sorted()
            for name in names where (try? contents(of: folder.appending(path: name)))?.contains(standardize(project)) == true { return folder.appending(path: name) }
            folder = folder.deletingLastPathComponent
        }
        return nil
    }

    private static func contents(of workspace: String) throws -> [String] {
        let file = workspace.appending(path: "contents.xcworkspacedata")
        guard let root = XMLTree.read(file) else { throw SimBuildError("cannot read \(file)") }
        let container = workspace.deletingLastPathComponent
        var result: [String] = []
        func visit(_ node: XMLTree, base: String) {
            for child in node.children {
                let location = child.attributes["location"] ?? ""
                let colon = location.firstIndex(of: ":") ?? location.startIndex
                let kind = location[..<colon]
                let relative = String(location[colon...].dropFirst())
                let path: String
                switch kind {
                case "absolute": path = standardize(relative)
                case "container": path = absolute(relative, relativeTo: container)
                case "self": path = container
                default: path = absolute(relative, relativeTo: base)
                }
                if child.name == "FileRef" { result.append(path) }
                else if child.name == "Group" { visit(child, base: path) }
            }
        }
        visit(root, base: container)
        return result
    }
}
