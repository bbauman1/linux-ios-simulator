import Foundation

/// Reads `project.pbxproj` straight from its property list, so fields that a typed model would
/// drop are still available. The newer `project.xcproj` is turned into the same objects.
final class XcodeProjectFile {
    typealias Object = [String: PlistValue]

    let path: String
    let sourceRoot: String
    let objects: [String: Object]
    let project: Object
    let mainGroup: String
    /// Absolute path of every file and group in the navigator, by object id.
    private(set) var paths: [String: String] = [:]
    private(set) var synchronizedGroups: [String] = []

    init(path: String) throws {
        self.path = path
        let old = path.appending(path: "project.pbxproj"), new = path.appending(path: "project.xcproj")
        if let data = FileManager.default.contents(atPath: new) {
            let read: JSONProject
            do { read = try JSONProject.read(data, directory: path.deletingLastPathComponent) } catch { throw SimBuildError("\(new): \(error)") }
            (objects, project) = (read.objects, read.project)
        } else {
            guard let data = FileManager.default.contents(atPath: old) else { throw SimBuildError("cannot read \(old)") }
            let root: PlistValue
            do { root = try OpenStepPlistParser.parse(data) } catch { throw SimBuildError("\(old): \(error)") }
            guard let dictionary = root.dictionary,
                  let objects = dictionary["objects"]?.dictionary,
                  let rootID = dictionary["rootObject"]?.string,
                  let project = objects[rootID]?.dictionary
            else { throw SimBuildError("\(old) has no root project object") }
            self.objects = objects.compactMapValues(\.dictionary)
            self.project = project
        }
        let projectDirectory = project["projectDirPath"]?.string ?? ""
        sourceRoot = absolute(projectDirectory, relativeTo: path.deletingLastPathComponent)
        mainGroup = project["mainGroup"]?.string ?? ""
        if let group = self.objects[mainGroup] {
            index(mainGroup, group, parent: sourceRoot)
        }
    }

    private func index(_ id: String, _ object: Object, parent: String) {
        guard paths[id] == nil else { return }
        let relative = object["path"]?.string ?? ""
        let own: String?
        switch object["sourceTree"]?.string ?? "<group>" {
        case "<group>": own = absolute(relative, relativeTo: parent)
        case "SOURCE_ROOT": own = absolute(relative, relativeTo: sourceRoot)
        case "<absolute>": own = standardize(relative)
        case "BUILT_PRODUCTS_DIR", "SDKROOT", "DEVELOPER_DIR": own = nil
        // The folder that a build setting names.
        case let setting: own = "$(\(setting))/\(relative)"
        }
        paths[id] = own ?? ""
        if object["isa"]?.string == "PBXFileSystemSynchronizedRootGroup" { synchronizedGroups.append(id) }
        for child in object["children"]?.strings ?? [] {
            if let childObject = objects[child] { index(child, childObject, parent: own ?? parent) }
        }
    }

    func object(_ id: String?) -> Object? { id.flatMap { objects[$0] } }

    /// All headers in the navigator, whether a target has them or not: those listed one by one, and those in folders that Xcode keeps in step with the disk.
    lazy var headers: [String] = {
        func isHeader(_ path: String) -> Bool { ["h", "hh", "hpp", "pch"].contains(path.pathExtension) }
        let listed = objects.filter { $0.value.isa == "PBXFileReference" && isHeader($0.value.string("path") ?? "") }.compactMap { path(of: $0.key) }
        let inFolders = synchronizedGroups.compactMap { path(of: $0) }.filter(Files.isDirectory).flatMap { root in
            Files.walk(root).filter(isHeader).map { root.appending(path: $0) }
        }
        return Set(listed + inFolders).sorted()
    }()

    func path(of id: String) -> String? {
        guard let path = paths[id], !path.isEmpty else { return nil }
        return Files.onDisk(path)
    }
}

private extension Dictionary where Key == String, Value == PlistValue {
    func string(_ key: String) -> String? { self[key]?.string }
    func strings(_ key: String) -> [String] { self[key]?.strings ?? [] }
    /// Newer projects write a script as a list of its lines.
    func lines(_ key: String) -> String { self[key]?.string ?? strings(key).joined(separator: "\n") }
    func flag(_ key: String) -> Bool { ["1", "YES"].contains(self[key]?.string ?? "") }
    var isa: String { self["isa"]?.string ?? "" }

    /// False when Xcode would leave this out of an iOS build.
    var appliesToIOS: Bool {
        var filters = strings("platformFilters")
        if let one = string("platformFilter") { filters.append(one) }
        return filters.isEmpty || filters.contains("ios")
    }
}

final class XcodeProjectLoader {
    private let graph: BuildGraph
    private let options: LoadOptions
    private var files: [String: XcodeProjectFile] = [:]
    /// Product file name to target id, for links that rely on Xcode finding the target itself.
    private var products: [String: String] = [:]
    private var pendingProducts: [(target: BuildTarget, product: String, link: Bool, copyPhase: Int?)] = []

    private(set) var localPackages: [String] = []
    private(set) var remotePackages: [RemotePackage] = []
    private(set) var resolvedFiles: [String] = []
    private(set) var packageNames: [String: String] = [:]

    init(graph: BuildGraph, options: LoadOptions) {
        self.graph = graph
        self.options = options
    }

    static func targetID(_ project: String, _ target: String) -> String {
        project.lastPathComponent.deletingPathExtension + "/" + target
    }

    @discardableResult
    func load(_ rawPath: String) throws -> XcodeProjectFile {
        let path = standardize(rawPath)
        if let existing = files[path] { return existing }
        let file = try XcodeProjectFile(path: path)
        files[path] = file

        for id in file.project.strings("packageReferences") {
            guard let reference = file.object(id) else { continue }
            if reference.isa == "XCLocalSwiftPackageReference", let relative = reference.string("relativePath") {
                localPackages.append(absolute(relative, relativeTo: file.sourceRoot))
            } else if let url = reference.string("repositoryURL") {
                let requirement = reference["requirement"]?.dictionary ?? [:]
                remotePackages.append(RemotePackage(url: url, requirement: requirement.compactMapValues(\.string)))
            }
        }
        resolvedFiles.append(path.appending(path: "project.xcworkspace/xcshareddata/swiftpm/Package.resolved"))

        // Older projects list a local package as an ordinary folder in the navigator.
        for (id, object) in file.objects where object.isa == "PBXFileReference" {
            let type = object.string("lastKnownFileType") ?? object.string("explicitFileType") ?? ""
            guard type == "wrapper" || type == "folder" || type == "text",
                  let folder = file.path(of: id), Files.exists(folder.appending(path: "Package.swift")) else { continue }
            localPackages.append(folder)
        }

        for id in file.synchronizedGroups {
            guard let root = file.path(of: id) else { continue }
            localPackages += Files.packages(in: root, depth: 3)
        }

        // Projects inside this one come first so that their products can be linked.
        for reference in file.project["projectReferences"]?.array ?? [] {
            guard let id = reference.dictionary?.string("ProjectRef"), let nested = file.path(of: id) else { continue }
            guard Files.exists(nested) else {
                graph.diagnostics.warn("referenced project is missing: \(nested)", path: path)
                continue
            }
            try load(nested)
        }

        for id in file.project.strings("targets") {
            guard let object = file.object(id) else { continue }
            loadTarget(id, object, in: file)
        }
        loadSchemes(path)
        return file
    }

    /// Connects targets linked by product name, once every project has been read.
    func resolveProducts() {
        for pending in pendingProducts {
            if let id = products[pending.product] {
                pending.target.addDependency(id, link: pending.link)
                if let phase = pending.copyPhase { pending.target.copyPhases[phase].items.append(.product(id)) }
            } else if pending.copyPhase == nil {
                graph.diagnostics.warn("\(pending.target.id) links \(pending.product), which no target here builds")
            }
        }
        pendingProducts = []
        // Swift links the frameworks that it imports, also when the target only depends on them.
        for target in graph.targets.values {
            for dependency in target.dependencies where !dependency.link {
                guard let framework = graph.targets[dependency.id], framework.kind == .framework else { continue }
                let module = framework.settings.string("PRODUCT_MODULE_NAME")
                if target.sources.contains(where: { $0.path.hasSuffix(".swift") && ImportReport.imports(module, (try? String(contentsOfFile: $0.path, encoding: .utf8)) ?? "") }) {
                    target.addDependency(dependency.id, link: true)
                }
            }
        }
    }

    // MARK: Targets

    private func configuration(_ listID: String?, in file: XcodeProjectFile) -> XcodeProjectFile.Object? {
        guard let list = file.object(listID) else { return nil }
        let all = list.strings("buildConfigurations").compactMap { file.object($0) }
        if let exact = all.first(where: { $0.string("name") == options.context.configuration }) { return exact }
        let fallback = list.string("defaultConfigurationName")
        return all.first { $0.string("name") == fallback } ?? all.first
    }

    private func layers(for configuration: XcodeProjectFile.Object?, in file: XcodeProjectFile) -> [SettingsTable] {
        guard let configuration else { return [] }
        var result: [SettingsTable] = []
        var base: String?
        if let id = configuration.string("baseConfigurationReference") {
            base = file.path(of: id)
        } else if let anchor = configuration.string("baseConfigurationReferenceAnchor"),
                  let folder = file.path(of: anchor),
                  let relative = configuration.string("baseConfigurationReferenceRelativePath") {
            base = folder.appending(path: relative)
        }
        if let base {
            result.append(XCConfigFile.load(base, projectDirectory: file.sourceRoot, diagnostics: graph.diagnostics))
        }
        let settings = (configuration["buildSettings"]?.dictionary ?? [:]).compactMapValues { value -> String? in
            if let array = value.array { return joinWords(array.compactMap(\.string)) }
            return value.string
        }
        result.append(SettingsTable(settings))
        return result
    }

    private func loadTarget(_ id: String, _ object: XcodeProjectFile.Object, in file: XcodeProjectFile) {
        guard let name = object.string("name") else { return }
        let kind: ProductKind
        switch object.isa {
        case "PBXNativeTarget": kind = ProductKind(productType: object.string("productType") ?? "")
        case "PBXAggregateTarget": kind = .aggregate
        default: kind = .unsupported
        }

        let context = options.context
        let scope = SettingsScope(
            context: context,
            layers: [
                DefaultSettings.platform(context),
                DefaultSettings.product(kind),
                DefaultSettings.locations(options.locations, container: file.path, sourceRoot: file.sourceRoot,
                                          target: name, context: context),
                SettingsTable(["DEVELOPMENT_LANGUAGE": file.project.string("developmentRegion") ?? "en",
                               "PRODUCT_TYPE": object.string("productType") ?? ""]),
            ]
            + layers(for: configuration(file.project.string("buildConfigurationList"), in: file), in: file)
            + layers(for: configuration(object.string("buildConfigurationList"), in: file), in: file)
            + [SettingsTable(options.overrides)],
            scalars: DefaultSettings.scalars
        )
        let targetPlatforms = scope.string("SDKROOT") + " " + scope.string("SUPPORTED_PLATFORMS")
        DefaultSettings.applyPlatformOverrides(to: scope)

        let target = BuildTarget(id: Self.targetID(file.path, name), name: name, kind: kind,
                                 container: file.path, settings: scope)
        if !targetPlatforms.trimmed.isEmpty, !["iphone", "auto"].contains(where: targetPlatforms.lowercased().contains) {
            if kind == .commandLineTool {
                // A tool for the Mac that the app's scripts run while it is built. It goes where Xcode puts what is for the Mac.
                scope.set("EFFECTIVE_PLATFORM_NAME", "")
            } else {
                target.kind = .unsupported
            }
        }
        // Made of a setting that each developer is to fill in. Xcode couldn't install such an app, and it couldn't keep its settings here.
        if target.kind == .application, scope.isDefined("PRODUCT_BUNDLE_IDENTIFIER"), scope.string("PRODUCT_BUNDLE_IDENTIFIER").isEmpty {
            let made = "tapsim." + bundleIdentifierPart(name)
            scope.set("PRODUCT_BUNDLE_IDENTIFIER", made)
            graph.diagnostics.warn("\(name): the project leaves the bundle identifier empty, so it is \(made)", path: file.path)
        }
        graph.add(target)
        if !scope.string("FULL_PRODUCT_NAME").isEmpty, kind != .aggregate, target.kind != .unsupported {
            products[scope.string("FULL_PRODUCT_NAME")] = target.id
            if let reference = file.object(object.string("productReference"))?.string("path"), products[reference] == nil {
                products[reference] = target.id
            }
        }

        // The target's list doesn't say that a product is only linked on the Mac, its entry in a build phase does.
        let uses = object.strings("buildPhases").flatMap { file.object($0)?.strings("files") ?? [] }.compactMap { file.object($0) }
        for product in object.strings("packageProductDependencies") {
            let own = uses.filter { $0.string("productRef") == product }
            if own.isEmpty || own.contains(where: \.appliesToIOS) { addPackageProduct(product, to: target, in: file) }
        }
        for dependency in object.strings("dependencies") { addDependency(dependency, to: target, in: file) }

        var reachedSources = false
        for phaseID in object.strings("buildPhases") {
            guard let phase = file.object(phaseID) else { continue }
            if phase.isa == "PBXSourcesBuildPhase" { reachedSources = true }
            loadPhase(phase, id: phaseID, beforeSources: !reachedSources, into: target, in: file)
        }
        for rule in object.strings("buildRules").compactMap({ file.object($0) }) {
            let type = rule.string("fileType") ?? "pattern.proxy"
            guard let script = rule.string("script"), !script.isEmpty else { target.otherBuildRules.append(rule.string("filePatterns") ?? type); continue }
            target.buildRules.append(BuildRule(patterns: type == "pattern.proxy" ? splitWords(rule.string("filePatterns") ?? "") : [], fileType: type, script: script,
                                               inputs: rule.strings("inputFiles"), outputs: rule.strings("outputFiles"), flags: rule.strings("outputFilesCompilerFlags")))
        }
        loadSynchronizedGroups(targetID: id, object, into: target, in: file)
        Self.leaveOutFiles(of: target)
        target.projectHeaders = file.headers
    }

    /// Apps for several systems keep the files of one in a pattern such as `*+macOS.swift`, and exclude it for the others.
    static func leaveOutFiles(of target: BuildTarget) {
        let excluded = target.settings.list("EXCLUDED_SOURCE_FILE_NAMES"), included = target.settings.list("INCLUDED_SOURCE_FILE_NAMES")
        guard !excluded.isEmpty else { return }
        func matches(_ patterns: [String], _ path: String) -> Bool {
            // A pattern without a folder is for names, any other one for whole paths.
            patterns.contains { fnmatch($0, $0.contains("/") ? path : path.lastPathComponent, 0) == 0 }
        }
        func isLeftOut(_ path: String) -> Bool { matches(excluded, path) && !matches(included, path) }
        target.sources.removeAll { isLeftOut($0.path) }
        target.headers.removeAll { isLeftOut($0.path) }
        target.resources.removeAll { isLeftOut($0.path) }
    }

    private func addPackageProduct(_ id: String, to target: BuildTarget, in file: XcodeProjectFile) {
        guard let object = file.object(id), let product = object.string("productName") else { return }
        let package = file.object(object.string("package"))
        let identity = (package?.string("repositoryURL") ?? package?.string("relativePath")).map(packageIdentity)
        // Build tool plugins are named `plugin:Name`.
        if product.hasPrefix("plugin:") {
            let plugin = PackageProductReference(product: String(product.dropFirst(7)), package: identity)
            if !target.pluginProducts.contains(where: { $0.product == plugin.product }) { target.pluginProducts.append(plugin) }
            return
        }
        let reference = PackageProductReference(product: product, package: identity)
        if let index = target.packageProducts.firstIndex(where: { $0.product == product }) {
            if target.packageProducts[index].package == nil { target.packageProducts[index].package = identity }
        } else {
            target.packageProducts.append(reference)
        }
    }

    private func addDependency(_ id: String, to target: BuildTarget, in file: XcodeProjectFile) {
        guard let object = file.object(id), object.appliesToIOS else { return }
        if let product = object.string("productRef") {
            addPackageProduct(product, to: target, in: file)
        } else if let local = object.string("target") {
            if let name = file.object(local)?.string("name") {
                target.addDependency(Self.targetID(file.path, name), link: false)
            }
        } else if let proxy = file.object(object.string("targetProxy")), let name = proxy.string("remoteInfo"),
                  let container = proxy.string("containerPortal"), let path = file.path(of: container) {
            // The name can be from before the target was renamed.
            let now = files[standardize(path)]?.object(proxy.string("remoteGlobalIDString"))?.string("name")
            target.addDependency(Self.targetID(path, now ?? name), link: false)
        }
    }

    // MARK: Phases

    private func loadPhase(_ phase: XcodeProjectFile.Object, id phaseID: String, beforeSources: Bool,
                           into target: BuildTarget, in file: XcodeProjectFile) {
        let buildFiles = phase.strings("files").compactMap { file.object($0) }.filter(\.appliesToIOS)
        switch phase.isa {
        case "PBXSourcesBuildPhase":
            for buildFile in buildFiles {
                let set = buildFile["settings"]?.dictionary
                let flags = splitWords(set?.string("COMPILER_FLAGS") ?? "") + (set?.strings("ATTRIBUTES") ?? []).filter { $0 == "no_codegen" }
                for path in expandReference(buildFile.string("fileRef"), in: file) {
                    addMember(path.path, region: path.region, flags: flags, to: target)
                }
            }
        case "PBXHeadersBuildPhase":
            for buildFile in buildFiles {
                let attributes = buildFile["settings"]?.dictionary?.strings("ATTRIBUTES") ?? []
                let visibility: HeaderFile.Visibility = attributes.contains("Public") ? .public
                    : attributes.contains("Private") ? .private : .project
                for path in expandReference(buildFile.string("fileRef"), in: file) {
                    target.headers.append(HeaderFile(path: path.path, visibility: visibility))
                }
            }
        case "PBXResourcesBuildPhase":
            for buildFile in buildFiles {
                guard let id = buildFile.string("fileRef") else { continue }
                let isFolder = file.object(id)?.string("lastKnownFileType") == "folder"
                for path in expandReference(id, in: file) {
                    if fileRole(path.path) == .model { target.sources.append(SourceFile(path: path.path)) }
                    else { target.resources.append(ResourceFile(path: path.path, region: path.region, verbatim: isFolder)) }
                }
            }
        case "PBXFrameworksBuildPhase":
            for buildFile in buildFiles {
                if let product = buildFile.string("productRef") { addPackageProduct(product, to: target, in: file) }
                else if let id = buildFile.string("fileRef") { link(id, into: target, in: file) }
            }
        case "PBXCopyFilesBuildPhase":
            loadCopyPhase(phase, id: phaseID, files: buildFiles, into: target, in: file)
        case "PBXShellScriptBuildPhase":
            if phase.flag("runOnlyForDeploymentPostprocessing") { return }
            target.scripts.append(ScriptPhase(
                name: phase.string("name") ?? "Run Script",
                shell: phase.string("shellPath") ?? "/bin/sh",
                script: phase.lines("shellScript"),
                inputs: phase.strings("inputPaths"), outputs: phase.strings("outputPaths"),
                inputFileLists: phase.strings("inputFileListPaths"),
                outputFileLists: phase.strings("outputFileListPaths"),
                alwaysOutOfDate: phase.flag("alwaysOutOfDate"), beforeSources: beforeSources))
        default:
            graph.diagnostics.warn("\(target.id) has an unsupported build phase (\(phase.isa))")
        }
    }

    private func link(_ id: String, into target: BuildTarget, in file: XcodeProjectFile) {
        guard let object = file.object(id) else { return }
        let name = (object.string("path") ?? object.string("name") ?? "").lastPathComponent
        if object.isa == "PBXReferenceProxy" || object.string("sourceTree") == "BUILT_PRODUCTS_DIR" {
            pendingProducts.append((target, name, true, nil))
        } else if let path = file.path(of: id), !["SDKROOT", "DEVELOPER_DIR"].contains(object.string("sourceTree") ?? "") {
            if path.contains("/System/Library/Frameworks/") || path.contains("/usr/lib/") {
                target.systemFrameworks.append(name.deletingPathExtension)
            } else if path.contains("/DerivedData/"), !Files.exists(path) {
                // What another target made on its author's Mac. Xcode finds the library by its name among the products.
                pendingProducts.append((target, name, true, nil))
            } else {
                target.prebuiltLibraries.append(path)
            }
        } else {
            target.systemFrameworks.append(name.deletingPathExtension)
        }
    }

    private func loadCopyPhase(_ phase: XcodeProjectFile.Object, id: String, files buildFiles: [XcodeProjectFile.Object],
                               into target: BuildTarget, in file: XcodeProjectFile) {
        if phase.flag("runOnlyForDeploymentPostprocessing") { return }
        let folder: String
        switch phase.string("dstSubfolderSpec") ?? phase.string("dstSubfolder") ?? "" {
        case "0", "AbsolutePath": folder = ""
        case "1", "Wrapper": folder = "$(TARGET_BUILD_DIR)/$(CONTENTS_FOLDER_PATH)"
        case "6", "Executables": folder = "$(TARGET_BUILD_DIR)/$(EXECUTABLE_FOLDER_PATH)"
        case "7", "Resources": folder = "$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)"
        case "10", "Frameworks": folder = "$(TARGET_BUILD_DIR)/$(FRAMEWORKS_FOLDER_PATH)"
        case "13", "PlugIns": folder = "$(TARGET_BUILD_DIR)/$(PLUGINS_FOLDER_PATH)"
        case "16", "Product", "ProductsDirectory": folder = "$(BUILT_PRODUCTS_DIR)"
        case let other:
            graph.diagnostics.warn("\(target.id) copies files to an unsupported folder (\(other))")
            return
        }
        let subpath = phase.string("dstPath") ?? ""
        let destination = folder.isEmpty ? subpath : folder.appending(path: subpath)
        let index = target.copyPhases.count
        target.copyPhases.append(CopyPhase(name: phase.string("name") ?? "Copy Files", destination: destination, items: []))
        for buildFile in buildFiles {
            // A package product that is embedded is copied when the app is linked.
            guard let id = buildFile.string("fileRef"), let object = file.object(id) else { continue }
            if object.isa == "PBXReferenceProxy" || object.string("sourceTree") == "BUILT_PRODUCTS_DIR" {
                pendingProducts.append((target, (object.string("path") ?? "").lastPathComponent, false, index))
            } else {
                for path in expandReference(id, in: file) { target.copyPhases[index].items.append(.file(path.path)) }
            }
        }
    }

    /// The files behind one reference: every language of a localised file, or the file itself.
    private func expandReference(_ id: String?, in file: XcodeProjectFile) -> [(path: String, region: String?)] {
        guard let id, let object = file.object(id) else { return [] }
        if object.isa == "PBXVariantGroup" {
            return object.strings("children").compactMap { child in
                guard let path = file.path(of: child) else { return nil }
                return (path, region(of: path) ?? file.object(child)?.string("name"))
            }
        }
        guard let path = file.path(of: id) else {
            if object.string("sourceTree") == "BUILT_PRODUCTS_DIR", let name = object.string("path") {
                return [("$(BUILT_PRODUCTS_DIR)/" + name, nil)]
            }
            return []
        }
        return [(path, region(of: path))]
    }

    private func addMember(_ path: String, region: String?, flags: [String] = [], to target: BuildTarget) {
        switch fileRole(path) {
        case .swift, .clang, .assembly, .metal, .model:
            // Xcode skips these too. Projects collect them in merges.
            if target.sources.contains(where: { $0.path == path }) {
                graph.diagnostics.warn("\(target.id) lists this file twice", path: path)
            } else {
                target.sources.append(SourceFile(path: path, flags: fileRole(path) == .model ? flags : flags.filter { $0 != "no_codegen" }))
            }
        case .header: target.headers.append(HeaderFile(path: path, visibility: .project))
        case .resource: target.resources.append(ResourceFile(path: path, region: region))
        case .ignored: break
        }
    }

    // MARK: Folders that Xcode keeps in step with the disk

    private func loadSynchronizedGroups(targetID: String, _ object: XcodeProjectFile.Object,
                                        into target: BuildTarget, in file: XcodeProjectFile) {
        let owned = Set(object.strings("fileSystemSynchronizedGroups"))
        for groupID in file.synchronizedGroups + owned.subtracting(file.synchronizedGroups).sorted() {
            guard let group = file.object(groupID) else { continue }
            let isMember = owned.contains(groupID)
            var listed: Set<String> = []
            var publicHeaders: Set<String> = [], privateHeaders: Set<String> = []
            var flags: [String: String] = [:]
            var filtered: Set<String> = []
            for exception in group.strings("exceptions").compactMap({ file.object($0) }) {
                if exception.isa == "PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet" {
                    addPhaseMembers(exception, group: groupID, targetObject: object, to: target, in: file)
                    continue
                }
                guard exception.string("target") == targetID else { continue }
                listed.formUnion(exception.strings("membershipExceptions"))
                publicHeaders.formUnion(exception.strings("publicHeaders"))
                privateHeaders.formUnion(exception.strings("privateHeaders"))
                for (path, value) in exception["additionalCompilerFlagsByRelativePath"]?.dictionary ?? [:] {
                    flags[path] = value.string
                }
                for (path, value) in exception["platformFiltersByRelativePath"]?.dictionary ?? [:]
                where !value.strings.contains("ios") { filtered.insert(path) }
            }
            // The list names files to leave out of a member target, or to add to any other target.
            if !isMember && listed.isEmpty { continue }
            guard let root = file.path(of: groupID) else { continue }
            guard Files.isDirectory(root) else {
                // Git keeps no empty folders, so a test target without tests has none.
                if !target.kind.isTest { graph.diagnostics.warn("folder is missing: \(root)", path: file.path) }
                continue
            }
            let folders = Set(group.strings("explicitFolders"))
            func isListed(_ path: String) -> Bool {
                if listed.contains(path) { return true }
                // Localised files are listed as "/Localized: Folder/Name.strings".
                guard region(of: path) != nil else { return false }
                var parts = path.split(separator: "/").map(String.init)
                parts.removeAll { $0.hasSuffix(".lproj") }
                return listed.contains("/Localized: " + parts.joined(separator: "/"))
            }
            for relative in Files.walk(root, skip: { folders.contains($0) }) + folders.sorted() {
                if isListed(relative) == isMember || filtered.contains(relative) { continue }
                let path = root.appending(path: relative)
                if folders.contains(relative) {
                    target.resources.append(ResourceFile(path: path, verbatim: true))
                } else if fileRole(relative) == .header {
                    let visibility: HeaderFile.Visibility = publicHeaders.contains(relative) ? .public
                        : privateHeaders.contains(relative) ? .private : .project
                    target.headers.append(HeaderFile(path: path, visibility: visibility))
                } else if relative.lastPathComponent == "Info.plist",
                          target.settings.string("INFOPLIST_FILE").hasSuffix(relative) {
                    continue
                } else {
                    addMember(path, region: region(of: relative), flags: splitWords(flags[relative] ?? ""), to: target)
                }
            }
        }
    }

    private func addPhaseMembers(_ exception: XcodeProjectFile.Object, group: String, targetObject: XcodeProjectFile.Object,
                                 to target: BuildTarget, in file: XcodeProjectFile) {
        guard let phaseID = exception.string("buildPhase"), targetObject.strings("buildPhases").contains(phaseID),
              let phase = file.object(phaseID), phase.isa == "PBXCopyFilesBuildPhase",
              let root = file.path(of: group) else { return }
        loadCopyPhase(phase, id: phaseID, files: [], into: target, in: file)
        guard !target.copyPhases.isEmpty else { return }
        target.copyPhases[target.copyPhases.count - 1].items += exception.strings("membershipExceptions")
            .map { .file(root.appending(path: $0)) }
    }

    // MARK: Schemes

    func loadSchemes(_ container: String) {
        var folders = [container.appending(path: "xcshareddata/xcschemes")]
        let users = container.appending(path: "xcuserdata")
        for user in (try? FileManager.default.contentsOfDirectory(atPath: users)) ?? [] {
            folders.append(users.appending(path: user + "/xcschemes"))
        }
        for folder in folders {
            for name in ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted()
            where name.hasSuffix(".xcscheme") {
                guard let root = XMLTree.read(folder.appending(path: name)) else {
                    graph.diagnostics.warn("cannot read scheme", path: folder.appending(path: name))
                    continue
                }
                func targetID(_ node: XMLTree?) -> String? {
                    guard let node, let blueprint = node.attributes["BlueprintName"] else { return nil }
                    let reference = node.attributes["ReferencedContainer"] ?? ""
                    let project = reference.replacingOccurrences(of: "container:", with: "")
                    return project.hasSuffix(".xcodeproj") ? Self.targetID(project, blueprint) : blueprint
                }
                let entries = root.first("BuildAction")?.all("BuildActionEntry") ?? []
                let launch = root.first("LaunchAction")
                graph.schemes.append(Scheme(
                    name: name.deletingPathExtension,
                    configuration: launch?.attributes["buildConfiguration"] ?? "Debug",
                    launchTarget: targetID(launch?.first("BuildableProductRunnable")?.first("BuildableReference")),
                    buildTargets: entries.filter { $0.attributes["buildForRunning"] != "NO" }
                        .compactMap { targetID($0.first("BuildableReference")) },
                    launch: Self.launchSettings(root, folder: folder, container: container, targetID: targetID)))
            }
        }
    }

    private static func launchSettings(_ root: XMLTree, folder: String, container: String, targetID: (XMLTree?) -> String?) -> LaunchSettings {
        guard let launch = root.first("LaunchAction") else { return LaunchSettings() }
        var result = LaunchSettings()
        func isOn(_ node: XMLTree) -> Bool { node.attributes["isEnabled"] != "NO" }
        for one in launch.first("CommandLineArguments")?.all("CommandLineArgument") ?? [] where isOn(one) { result.arguments.append(one.attributes["argument"] ?? "") }
        for one in launch.first("EnvironmentVariables")?.all("EnvironmentVariable") ?? [] where isOn(one) {
            if let key = one.attributes["key"], !key.isEmpty { result.environment[key] = one.attributes["value"] ?? "" }
        }
        // Xcode has written this path from the scheme's folder, and before that from the project's.
        if let file = launch.first("StoreKitConfigurationFileReference")?.attributes["identifier"], !file.isEmpty {
            result.storeKitFile = [folder, container, container.appending(path: "xcshareddata"), container.deletingLastPathComponent]
                .map { absolute(file, relativeTo: $0) }.first { FileManager.default.fileExists(atPath: $0) }
        }
        result.expansionTarget = targetID(launch.first("MacroExpansion")?.first("BuildableReference") ?? launch.first("BuildableProductRunnable")?.first("BuildableReference"))
        return result
    }
}
