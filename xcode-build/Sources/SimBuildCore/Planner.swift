import Foundation

public struct PlanOptions: Sendable {
    public enum Scripts: String, CaseIterable, Sendable { case auto, all, none }
    /// `auto` runs the scripts that say which files they produce and use nothing that only macOS has.
    public var scripts = Scripts.auto
    /// The simbuild program, which the plan calls for copying, Info.plist files and similar steps.
    public var tool: String

    /// Make test targets into programs that run their tests.
    public var runsTests: Bool

    /// Build the widgets and other extensions inside an app too. The simulator can't start them, so an app is
    /// built without them unless this is set.
    public var extensions: Bool

    public init(tool: String, scripts: Scripts = .auto, runsTests: Bool = false, extensions: Bool = false) {
        self.extensions = extensions
        self.tool = tool
        self.scripts = scripts
        self.runsTests = runsTests
    }
}

/// Turns targets into commands.
public final class Planner {
    /// What a target gives to the targets that use it.
    private struct Output {
        /// Files that must exist before code that imports this target can compile.
        var interface: [String] = []
        /// Flags for clang, and for Swift through `-Xcc`.
        var clangFlags: [String] = []
        /// Flags for clang alone: how Objective-C finds the module of a package's Swift code, which Swift finds by itself.
        var objcFlags: [String] = []
        var objects: [String] = []
        var linkFlags: [String] = []
        /// Files that `linkFlags` name and the build makes.
        var linkInputs: [String] = []
        /// Objects with the short names of Swift classes, for Objective-C code in all that links to this.
        var classNames: [String] = []
        /// Libraries that the linker only looks into for what nothing else has.
        var lastLibraries: [String] = []
        /// Set when the code lives in its own shared library.
        var library: String?
        var frameworkName: String?
        /// Resource bundles that go into the app.
        var bundles: [String] = []
        var macro: (executable: String, module: String)?
        /// Everything that has to be done before the product can be copied somewhere.
        var completion: [String] = []
        var usesCxx = false
        /// Modules from `modulePathsWhenImported` that code using this target has to find as well.
        var extraModules: Set<String> = []
    }

    struct Key: Hashable { var id: String; var host: Bool }

    private let graph: BuildGraph
    /// Plain C++ that Objective-C++ may call, whose functions have the kinds of their numbers in their names.
    private lazy var hasPlainCxx = graph.targets.values.contains { $0.sources.contains { ["cc", "cpp", "cxx", "c++"].contains($0.path.pathExtension) } }
    private let toolchain: Toolchain
    private let simulatorModules: [String]
    private let options: PlanOptions
    private let configuration: String
    private let locations: BuildLocations
    private var outputs: [Key: Output] = [:]
    private var closures: [Key: [Key]] = [:]
    private var plan: BuildPlan
    private var claimedOutputs: Set<String> = []
    /// What the step with this stamp copies into a product
    private var copiedFiles: [String: Set<String>] = [:]
    private var pluginStamps: [String: [String]] = [:]
    private var headerImportsFound: [String: [String]] = [:]
    /// The modules that the headers in a folder of a package `@import`
    private var headerModuleImports: [String: Set<String>] = [:]
    private var targetModuleImports: [String: Set<String>] = [:]
    /// What clang is told about frameworks that are only headers, by module name; nil for those with a map of their own
    private var headerModuleMaps: [String: String?] = [:]
    private var mapModuleNames: [String: [String]] = [:]
    /// Targets that others depend on, such as an app with its unit tests.
    private var usedTargets: Set<String> = []
    private let notes: SourceNotes
    private var largeFiles = LargeFiles()
    private var diagnostics: Diagnostics { graph.diagnostics }

    public init(graph: BuildGraph, load: LoadOptions, options: PlanOptions) {
        self.graph = graph
        self.options = options
        toolchain = load.toolchain
        simulatorModules = Self.swiftModules(in: load.toolchain.moduleSearchPaths)
        locations = load.locations
        configuration = load.context.configuration
        notes = SourceNotes(file: load.locations.intermediates.appending(path: "source-notes.json"), reader: options.tool)
        plan = BuildPlan(configuration: configuration, productsDirectory: load.locations.products(configuration))
    }

    /// What was asked for.
    private var roots: Set<String> = []

    /// The compiler stops at a cached module that was made from other headers. So the cache goes when tapsim's modules are new.
    private func clearOldModuleCache() {
        guard toolchain.objcInterop, let newest = simulatorModules.compactMap({ SourceNotes.lastChange($0) }).max(by: <) else { return }
        let cache = locations.intermediates.appending(path: "ModuleCache"), stamp = cache.appending(path: "made-for"), text = "\(newest.0).\(newest.1)"
        guard readText(stamp) != text else { return }
        try? FileManager.default.removeItem(atPath: cache)
        try? FileManager.default.createDirectory(atPath: cache, withIntermediateDirectories: true)
        try? Data(text.utf8).write(to: URL(fileURLWithPath: stamp))
    }

    public func plan(targets roots: [String]) throws -> BuildPlan {
        self.roots = Set(roots)
        clearOldModuleCache()
        leaveOutWhatCannotStart(roots)
        // Asked for by name, or all there is: building only its packages would look like success.
        let foreign = roots.filter { graph.targets[$0]?.kind == .unsupported }
        for id in foreign {
            let message = "\(id) can't be built, because it isn't made for iOS or is of a kind simbuild doesn't know"
            if foreign.count == roots.count { diagnostics.error(message) } else { diagnostics.warn(message) }
        }
        let roots = roots.filter { !foreign.contains($0) }
        plan.roots = roots
        let targets = try graph.closure(of: roots)
        orderByImports(targets)
        usedTargets = Set(targets.flatMap { $0.dependencies.map(\.id) })
        // Each brings along what it depends on. Programs that only run during the build are not made for the simulator.
        for id in roots {
            if let target = graph.targets[id], target.kind != .macro { try planOnce(target, host: false) }
        }
        notes.save()
        largeFiles.report(diagnostics)
        plan.diagnostics = diagnostics.all
        // A newer simbuild may write something else, so its own steps run again.
        for index in plan.tasks.indices where plan.tasks[index].command.first == options.tool {
            plan.tasks[index].inputs.append(options.tool)
        }
        return plan
    }

    /// Takes extensions and watch apps out of the apps that contain them, with everything only they need.
    private func leaveOutWhatCannotStart(_ roots: [String]) {
        for (id, target) in graph.targets where target.kind == .application {
            graph.targets[id]?.dependencies.removeAll { dependency in
                guard !roots.contains(dependency.id), let kind = graph.targets[dependency.id]?.kind else { return false }
                return kind == .unsupported || (kind == .appExtension && !options.extensions)
            }
        }
    }

    /// A target can import a module of another package without saying that it depends on it. Xcode finds it in the folder of all products,
    /// if that was built before. Here it always is. Linking stays with the targets that name the module.
    private func orderByImports(_ targets: [BuildTarget]) {
        let owners = Dictionary(grouping: targets.filter { [.packageModule, .framework, .staticFramework, .staticLibrary].contains($0.kind) }, by: \.moduleName)
        func leads(_ from: String, _ to: String) -> Bool {
            var seen: Set = [from], next = [from]
            while let id = next.popLast() {
                if id == to { return true }
                next += (graph.targets[id]?.dependencies ?? []).map(\.id).filter { seen.insert($0).inserted }
            }
            return false
        }
        for target in targets where target.kind != .macro && target.kind != .unsupported {
            var imports: [String: String] = [:]
            for file in target.sources where file.path.hasSuffix(".swift") { for name in importedModules(file.path) where imports[name] == nil { imports[name] = file.path } }
            for (name, file) in imports.sorted(by: { $0.key < $1.key }) where name != target.moduleName {
                guard let found = owners[name], found.count == 1, let owner = found.first, !leads(target.id, owner.id), !leads(owner.id, target.id),
                      readText(file)?.contains("canImport(\(name))") == false else { continue }
                target.addDependency(owner.id, link: false)
            }
        }
    }

    // MARK: Dependencies

    private func planOnce(_ target: BuildTarget, host: Bool) throws {
        let key = Key(id: target.id, host: host)
        guard outputs[key] == nil else { return }
        outputs[key] = Output()
        for dependency in dependencies(of: key) where outputs[dependency] == nil {
            if let next = graph.targets[dependency.id] { try planOnce(next, host: dependency.host) }
        }
        outputs[key] = try planTarget(target, key: key)
    }

    /// Macros, and everything they are made of, run on this machine rather than in the simulator.
    private func dependencies(of key: Key) -> [Key] {
        (graph.targets[key.id]?.dependencies ?? []).compactMap { dependency in
            guard let target = graph.targets[dependency.id], target.kind != .unsupported else { return nil }
            // Only what a script runs has to be made for the Mac.
            if target.kind == .commandLineTool, target.package == nil, target.settings.string("EFFECTIVE_PLATFORM_NAME").isEmpty,
               !graph.targets[key.id]!.scripts.contains(where: { ([$0.script] + $0.inputs).contains { $0.contains(target.settings.string("PRODUCT_NAME")) } }) { return nil }
            return Key(id: dependency.id, host: key.host || target.kind == .macro || dependency.host)
        }
    }

    /// All direct and indirect dependencies, not going past a macro's edge.
    private func closure(of key: Key) -> [Key] {
        if let known = closures[key] { return known }
        var result: [Key] = []
        var seen: Set<Key> = [key]
        func visit(_ next: Key) {
            for dependency in dependencies(of: next) where seen.insert(dependency).inserted {
                result.append(dependency)
                if dependency.host == key.host { visit(dependency) }
            }
        }
        visit(key)
        closures[key] = result
        return result
    }

    /// Static code that has to go into this binary, and the shared libraries it uses.
    private func linkClosure(of key: Key) -> (statics: [Key], libraries: [Key]) {
        var statics: [Key] = [], libraries: [Key] = []
        var seen: Set<Key> = [key]
        func visit(_ next: Key) {
            for dependency in graph.targets[next.id]?.dependencies ?? [] where dependency.link {
                guard let target = graph.targets[dependency.id] else { continue }
                let nextKey = Key(id: dependency.id, host: key.host)
                guard target.kind != .macro, seen.insert(nextKey).inserted else { continue }
                if target.kind.isDynamicCode { libraries.append(nextKey) }
                else if target.kind.linksStatically || target.kind == .systemLibrary || target.kind == .binary {
                    statics.append(nextKey)
                    visit(nextKey)
                }
            }
        }
        visit(key)
        return (statics, libraries)
    }

    // MARK: Tasks

    private func add(_ description: String, _ command: [String], inputs: [String], outputs: [String],
                     dependencyFile: String? = nil, always: Bool = false) {
        var fresh: [String] = []
        for output in outputs {
            if claimedOutputs.insert(output).inserted { fresh.append(output) }
            else { diagnostics.warn("two steps produce \(output); only the first is used") }
        }
        guard !fresh.isEmpty else { return }
        var seen: Set<String> = []
        plan.tasks.append(BuildTask(description: description, command: command,
                                    inputs: inputs.filter { seen.insert($0).inserted }, outputs: fresh,
                                    dependencyFile: dependencyFile, always: always))
    }

    private func tool(_ name: String, _ arguments: [String]) -> [String] { [options.tool, "tool", name] + arguments }

    private func write(_ text: String, _ path: String) throws -> String {
        try Files.writeIfChanged(text, to: path)
        return path
    }

    /// Response file with one quoted argument on each line.
    private func responseFile(_ arguments: [String], _ path: String) throws -> String {
        try write(arguments.map { "\"" + $0.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"") + "\"" }.joined(separator: "\n") + "\n", path)
    }

    // MARK: One target

    private struct Layout {
        var products: String
        var modules: String
        var intermediates: String
        var derived: String
        var wrapper: String?
        var binary: String
    }

    private func layout(_ target: BuildTarget, host: Bool) -> Layout {
        let settings = target.settings
        var products = settings.string("TARGET_BUILD_DIR")
        var intermediates = settings.string("TARGET_TEMP_DIR")
        if host {
            products = locations.intermediates.appending(path: "host/products")
            intermediates = locations.intermediates.appending(path: "host/\(target.id.replacingOccurrences(of: ":", with: "_"))")
        } else if let package = target.package {
            intermediates = locations.intermediates.appending(
                path: "\(package.identity).build/\(configuration)-iphonesimulator/\(target.name).build")
        }
        // One folder for all modules, even when a target has a product folder of its own, as pods do.
        let modules = (host ? products : locations.products(configuration)).appending(path: "Modules")
        return Layout(products: products, modules: modules, intermediates: intermediates,
                      derived: intermediates.appending(path: "DerivedSources"),
                      wrapper: target.kind.isWrapper ? products.appending(path: settings.string("WRAPPER_NAME")) : nil,
                      binary: products.appending(path: settings.string("EXECUTABLE_PATH")))
    }

    private func planTarget(_ target: BuildTarget, key: Key) throws -> Output {
        let settings = target.settings
        let layout = layout(target, host: key.host)
        var output = Output()

        if target.kind == .binary { return try planBinary(target, layout, host: key.host) }
        if target.kind == .systemLibrary {
            let map = (target.package?.directory ?? "").appending(path: "module.modulemap")
            output.clangFlags = ["-fmodule-map-file=" + map]
            output.interface = [map]
            return output
        }

        var scriptStamps = try planScripts(target, layout, beforeSources: true, after: [])
        scriptStamps += try planPlugins(target, layout)
        scriptStamps += try planBuildRules(target, layout)
        let generated = Set(plan.tasks.flatMap(\.outputs))
        var sources: [SourceFile] = []
        for source in target.sources {
            var source = source
            source.path = settings.expand(source.path)
            if Files.exists(source.path) || generated.contains(source.path) { sources.append(source) }
            else {
                // Files with keys are often left out of a repository, with a template that says what to put in them.
                let template = ["template", "example", "sample", "dist"].map { source.path + "." + $0 }.first(where: Files.exists)
                diagnostics.error("\(target.id): source file is missing" + (template.map { ". Make it from \($0.lastPathComponent)" } ?? ""), path: source.path)
            }
        }
        var swift = sources.filter { fileRole($0.path) == .swift }.map(\.path)
        var clang = sources.filter { [.clang, .assembly].contains(fileRole($0.path)) }
        let models = sources.map(\.path).filter { ["xcdatamodeld", "xcdatamodel", "xcmappingmodel", "mlmodel", "mlpackage", "intentdefinition"].contains($0.pathExtension) }
        var shaders = sources.map(\.path).filter { fileRole($0) == .metal }
        if !shaders.isEmpty, toolchain.metalCompiler.isEmpty {
            diagnostics.warn("\(target.id): the toolchain file names no \"metalCompiler\", so Metal shaders are left out", path: shaders[0])
            shaders = []
        }
        for source in sources where fileRole(source.path) == .model && !models.contains(source.path) {
            diagnostics.warn("\(source.path.pathExtension) files are not compiled yet", path: source.path)
        }

        // A manifest may name folders that its author never added, and then there is no bundle to copy into the app.
        let hasResources = target.resources.contains { resource in
            let path = target.settings.expand(resource.path)
            return Files.exists(path) || claimedOutputs.contains(path)
        }
        let resourceBundle = key.host || (!hasResources && models.isEmpty && shaders.isEmpty) ? nil
            : target.package.map { "\($0.name)_\(target.name)" }
        if let resourceBundle, !swift.isEmpty {
            swift.append(try write(Templates.bundleAccessor(resourceBundle),
                                   layout.derived.appending(path: "resource_bundle_accessor.swift")))
        } else if target.namesResources, !swift.isEmpty, !key.host {
            // The files are not in git, for example because of their license. The code should build all the same.
            if target.kind != .application { diagnostics.warn("\(target.id) names resources, but there are none") }
            swift.append(try write("import Foundation\n\nextension Foundation.Bundle {\n    nonisolated static var module: Bundle { .main }\n}\n",
                                   layout.derived.appending(path: "resource_bundle_accessor.swift")))
        }

        // Objective-C code of a package asks for its resources with SWIFTPM_MODULE_BUNDLE.
        var bundleHeader: [String] = []
        if let resourceBundle, target.package != nil, clang.contains(where: { ["m", "mm"].contains($0.path.pathExtension) }) {
            let texts = Templates.objcBundleAccessor(resourceBundle)
            bundleHeader = ["-include", try write(texts.header, layout.derived.appending(path: "resource_bundle_accessor.h"))]
            clang.append(SourceFile(path: try write(texts.source, layout.derived.appending(path: "resource_bundle_accessor.m"))))
        }
        // What two modules offer together, such as managedObjectContext in SwiftUI's environment, is seen in every file on Apple,
        // also when no file imports both. One file with the import is enough for members. An import in every file would also
        // bring SwiftUI's own names, which then clash with an app's `List`.
        if !key.host, !swift.isEmpty, !simulatorModules.isEmpty, !settings.bool("SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY") {
            let imports = swift.map { Set(importedModules($0)) }, all = imports.reduce(into: Set()) { $0.formUnion($1) }
            let missing = !all.contains("SwiftUI") ? [] : simulatorModules.compactMap { $0.firstMatch(of: #/\/_(\w+)_SwiftUI\.swiftmodule/#).map { String($0.1) } }
                .filter { name in all.contains(name) && !imports.contains { $0.contains(name) && $0.contains("SwiftUI") } }
            if !missing.isEmpty {
                swift.append(try write(Set(missing).sorted().map { "import _\($0)_SwiftUI\n" }.joined(), layout.derived.appending(path: "shared_modules.swift")))
            }
        }

        if !target.embedded.isEmpty, !swift.isEmpty {
            swift.append(try write(Templates.embedded(target.embedded), layout.derived.appending(path: "embedded_resources.swift")))
        }

        let catalogs = key.host ? [] : target.resources.map { settings.expand($0.path) }.filter { $0.pathExtension == "xcassets" && Files.exists($0) }
        if !catalogs.isEmpty, !swift.isEmpty, settings.bool("ASSETCATALOG_COMPILER_GENERATE_ASSET_SYMBOLS", default: true) {
            let output = layout.derived.appending(path: "GeneratedAssetSymbols.swift")
            var arguments = ["--output", output] + (target.package == nil ? [] : ["--package"])
            if settings.bool("ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS") { arguments.append("--extensions") }
            add("Generate asset names for \(target.name)", tool("asset-symbols", arguments + catalogs),
                inputs: catalogs.flatMap(Files.allFiles), outputs: [output])
            swift.append(output)
        }

        let texts = key.host ? [] : target.resources.filter { !$0.verbatim }.map { settings.expand($0.path) }.filter { $0.pathExtension == "xcstrings" && Files.exists($0) }
        if !texts.isEmpty, !swift.isEmpty, settings.bool("STRING_CATALOG_GENERATE_SYMBOLS", default: target.package != nil) {
            let output = layout.derived.appending(path: "GeneratedStringSymbols.swift")
            add("Generate string names for \(target.name)", tool("string-symbols", ["--output", output] + (target.package == nil ? [] : ["--package"]) + texts), inputs: texts, outputs: [output])
            swift.append(output)
        }

        // Swift takes a file name only once, and the app may have a file for its own part of the class.
        func generatedName(_ path: String) -> String {
            let name = path.lastPathComponent.deletingPathExtension
            return name + (swift.contains { $0.lastPathComponent == name + ".swift" } ? "+Generated" : "") + ".swift"
        }
        let learned = models + target.resources.filter { !$0.verbatim }.map { settings.expand($0.path) }
        for path in learned where ["mlmodel", "mlpackage"].contains(path.pathExtension) && !swift.isEmpty && !key.host {
            guard settings.string("COREML_CODEGEN_LANGUAGE") != "None" else { continue }
            // Some apps keep a copy of the class among their own files.
            let name = path.lastPathComponent.deletingPathExtension + ".swift"
            if swift.contains(where: { $0.lastPathComponent == name }) { continue }
            let output = layout.derived.appending(path: "CoreMLGenerated/" + generatedName(path))
            add("Generate a class for \(path.lastPathComponent)", tool("model-class", (target.package == nil ? [] : ["--package"]) + ["--output", output, path]),
                inputs: [MachineLearningModel.file(path)], outputs: [output])
            swift.append(output)
        }
        // An extension that shares the file with a framework can leave the classes to it, which Xcode calls "No Generated Classes".
        for source in sources where source.path.pathExtension == "intentdefinition" && !source.flags.contains("no_codegen") && !swift.isEmpty && !key.host {
            guard !["None", "Objective-C"].contains(settings.string("INTENTS_CODEGEN_LANGUAGE")) else { continue }
            let output = layout.derived.appending(path: "IntentDefinitionGenerated/" + generatedName(source.path))
            add("Generate classes for \(source.path.lastPathComponent)", tool("intent-classes", ["--output", output, source.path]), inputs: [source.path], outputs: [output])
            swift.append(output)
        }
        for path in models where path.pathExtension.hasPrefix("xcdatamodel") {
            let model: DataModel
            do { model = try DataModel(DataModel.versions(path).current) } catch {
                diagnostics.error("\(target.id): \(error)", path: path)
                continue
            }
            if model.generatesObjectiveC { diagnostics.warn("\(target.id): Objective-C classes are not generated from models yet", path: path) }
            if model.generatesSwift, target.sources.contains(where: { fileRole($0.path) == .swift }) {
                let output = layout.derived.appending(path: path.lastPathComponent.deletingPathExtension + "+CoreDataClasses.swift")
                add("Generate classes for \(path.lastPathComponent)", tool("data-model-classes", (toolchain.objcInterop ? [] : ["--macros"])
                    + (settings.string("SWIFT_DEFAULT_ACTOR_ISOLATION") == "MainActor" ? ["--nonisolated"] : [])
                    + model.identifiable(in: sources.map(\.path).filter { fileRole($0) == .swift }).flatMap { ["--identifiable", $0] } + ["--output", output, path]),
                    inputs: Files.allFiles(path), outputs: [output])
                swift.append(output)
            }
        }

        if !key.host, let host = extensionHost(target) { swift.append(host) }
        // Swift Crypto hands everything to CryptoKit here, so a package that is built as on Linux, such as Vapor, meets our modules through it.
        let seesSimulator = !key.host && !toolchain.objcInterop && isLinuxPackage(target) && closure(of: key).contains { graph.targets[$0.id]?.moduleName == "Crypto" }
        if !key.host, !isLinuxPackage(target) || seesSimulator, !toolchain.foundationSources.isEmpty, usesFoundation(swift) || headersImport("Foundation|UIKit", target) { swift += toolchain.foundationSources }

        let isTestProgram = options.runsTests && target.kind.isTest && !swift.isEmpty
        if isTestProgram {
            let runner = layout.derived.appending(path: "TestRunner.swift")
            let list = try responseFile(swift, layout.intermediates.appending(path: "test-sources.rsp"))
            add("Find tests in \(target.name)",
                tool("find-tests", (target.kind == .uiTestBundle ? ["--ui"] : []) + (hostFunction(of: target).map { ["--host", $0] } ?? []) + conditions(settings).flatMap { ["--condition", $0] } + ["--sources", list, "--output", runner]),
                inputs: swift + [list], outputs: [runner])
            swift.append(runner)
            if clang.contains(where: { ["m", "mm"].contains($0.path.pathExtension) }) {
                diagnostics.warn("\(target.id): tests written in Objective-C are not run")
            }
        }

        let dependencyKeys = closure(of: key)
        if !key.host {
            output.extraModules = dependencyKeys.reduce(into: []) { $0.formUnion(outputs[$1]?.extraModules ?? []) }
            let active = conditions(settings).sorted(), asked = active.joined(separator: " ")
            for name in toolchain.modulePathsWhenImported.keys where !isLinuxPackage(target) && swift.contains(where: { notes.isTrue("needs \(name) with \(asked)", about: $0) { ImportReport.requires(name, $0, conditions: Set(active)) } || name == "Darwin" && asksTheSystem($0) }) {
                output.extraModules.insert(name)
            }
            // Swift reads the headers of an app's own Objective-C too, through its bridging header.
            if toolchain.objcInterop, !swift.isEmpty, target.headers.contains(where: { notes.isTrue("a header that imports Darwin", about: $0.path) { $0.contains("@import Darwin") } }) {
                output.extraModules.insert("Darwin")
            }
            // Code for UIKit that can also be built on Linux: next to Foundation, which brings Darwin's C library along, it can't have Linux's.
            if toolchain.nativePlatformConditions, toolchain.modulePathsWhenImported["Darwin"] != nil, !isLinuxPackage(target), !output.extraModules.contains("Darwin"),
               swift.contains(where: { importedModules($0).contains("UIKit") }), swift.contains(where: { notes.isTrue("chooses a C library", about: $0) { $0.contains("import Darwin") && $0.contains("import Glibc") } }) {
                output.extraModules.insert("Darwin")
            }
        }
        // As in SwiftPM, a target of Swift code has no module of C headers, whatever lies in its folder of public headers.
        let isSwiftOnly = target.package != nil && clang.isEmpty && target.sources.contains { fileRole($0.path) == .swift }
        let headers = isSwiftOnly ? Headers() : try planHeaders(target, layout, hasSwift: !swift.isEmpty)
        output.interface = headers.outputs
        output.clangFlags = headers.exported

        var interface: [String] = scriptStamps + headers.outputs
        var clangFlags = headers.internal
        var objcFlags: [String] = [], macros: [(executable: String, module: String)] = []
        for dependency in dependencyKeys {
            guard let product = outputs[dependency] else { continue }
            if let macro = product.macro, dependency.host != key.host || target.kind != .macro {
                macros.append(macro)
                interface.append(macro.executable)
            }
            if dependency.host != key.host { continue }
            interface += product.interface
            clangFlags += product.clangFlags
            objcFlags += product.objcFlags
        }
        clangFlags = Self.withoutTwinModuleMaps(clangFlags) + (try commonClangFlags(target, layout, host: key.host))

        var swiftHeader: String?
        if !swift.isEmpty {
            // The compiler for iOS leaves out by itself what ended with the app's lowest version.
            let namesBindable = !toolchain.simulatesIOSVersion && (Double(target.settings.string("IPHONEOS_DEPLOYMENT_TARGET").split(separator: ".").first ?? "") ?? 0) >= 17
                && dependencyKeys.contains { graph.targets[$0.id]?.moduleName == "Perception" }
            let result = try planSwift(target, layout, host: key.host, extraModules: output.extraModules, seesSimulator: seesSimulator, namesBindable: namesBindable, sources: swift, inputs: interface,
                                       clangFlags: clangFlags, macros: macros, hasClang: !clang.isEmpty, hasModule: headers.hasModule)
            output.objects += result.objects; output.classNames = result.classNames
            if let module = result.module { output.interface.append(module) }
            swiftHeader = result.header
            // Other targets find a framework's Swift classes through its module, whose map names this header. Objective-C code reads it
            // as <App/App-Swift.h>, in the framework and in others.
            if let header = result.header, headers.hasModule || target.package == nil, target.kind.isFramework, let wrapper = layout.wrapper {
                let copy = planCopy(header, to: wrapper.appending(path: "Headers/" + header.lastPathComponent), layout, inputs: [])
                output.interface.append(copy)
                swiftHeader = copy
            }
            // The headers of a finished library's stand-in may name what its Swift half declares, so for others its module has both, as
            // Apple's frameworks do. The Swift half itself is compiled against the headers alone.
            if let header = result.header, target.package != nil, !key.host, !headers.exported.isEmpty,
               let at = output.clangFlags.firstIndex(where: { $0.hasPrefix("-fmodule-map-file=") }) {
                let plain = String(output.clangFlags[at].dropFirst("-fmodule-map-file=".count)), folder = plain.deletingLastPathComponent
                // In a folder of its own: the compiler also reads the map that lies beside the headers, and the two would clash.
                let whole = layout.intermediates.appending(path: "Whole")
                let map = try write((readText(plain) ?? "") + "\nmodule \(target.moduleName).Swift {\n  header \"\(header)\"\n  requires objc\n  export *\n}\n",
                                    whole.appending(path: "module.modulemap"))
                for name in try FileManager.default.contentsOfDirectory(atPath: folder) where name != "module.modulemap" && !Files.exists(whole.appending(path: name)) {
                    try FileManager.default.createSymbolicLink(atPath: whole.appending(path: name), withDestinationPath: folder.appending(path: name))
                }
                output.clangFlags = ["-I" + whole, "-fmodule-map-file=" + map, "-D\(ForwardEnums.macro(target.moduleName))=1"]
                output.interface.append(header)
            }
            if let header = result.header, target.package != nil, !key.host, clang.isEmpty {
                let map = try write("module \(target.moduleName) {\n  header \"\(header)\"\n  requires objc\n  export *\n}\n",
                                    layout.intermediates.appending(path: "swift.modulemap"))
                output.objcFlags = ["-fmodule-map-file=" + map]
            }
        }
        var ownHeaders: [String] = []
        if !clang.isEmpty, headers.hasModule, let wrapper = layout.wrapper {
            // "A.h" next to a source file and <Name/A.h> in the framework are one header, as with Xcode, or both would be read.
            let files = target.headers.filter { $0.visibility != .project }.map { header in
                ["type": "file", "name": wrapper.appending(path: (header.visibility == .public ? "Headers/" : "PrivateHeaders/") + header.path.lastPathComponent),
                 "external-contents": header.path]
            }
            struct Overlay: Encodable { var version = 0; var roots: [[String: String]] }
            ownHeaders = ["-ivfsoverlay", try write(jsonText(Overlay(roots: files)) + "\n", layout.intermediates.appending(path: "own-headers.yaml"))]
        }
        let sourceFlags = withoutUnusedModuleMaps(clangFlags + objcFlags, clang.map(\.path), target)
        for source in clang {
            let isObjC = ["m", "mm"].contains(source.path.pathExtension)
            output.objects.append(try planClang(source, target, layout, host: key.host, flags: ownHeaders + sourceFlags + (isObjC ? bundleHeader : []),
                                            inputs: interface + (swiftHeader.map { [$0] } ?? [])))
        }
        output.usesCxx = clang.contains { ["mm", "cc", "cpp", "cxx", "c++"].contains($0.path.pathExtension) }
        output.linkFlags = linkFlags(target) + (key.host ? [] : objcRuntime(for: clang))

        // Resources go in before the later scripts, which may change them.
        var completion = scriptStamps
        if let resourceBundle {
            let bundle = layout.products.appending(path: resourceBundle + ".bundle")
            completion += try planResources(target, layout, models: models, into: bundle, infoPlist: false)
            output.bundles = [bundle]
        } else if let wrapper = layout.wrapper {
            completion += try planResources(target, layout, models: models, into: wrapper, infoPlist: true)
        }

        if !shaders.isEmpty, !key.host {
            if let folder = output.bundles.first ?? layout.wrapper { completion.append(planShaders(shaders, of: target, into: folder)) }
            else { diagnostics.warn("\(target.id): a static library has no place for Metal shaders, so they are left out", path: shaders[0]) }
        }

        switch target.kind {
        case .packageModule: completion += output.objects
        case .staticLibrary, .staticFramework:
            if !output.objects.isEmpty {
                let list = try responseFile(output.objects, layout.intermediates.appending(path: "archive.rsp"))
                add("Archive \(target.name)", [toolchain.archiver, "rcs", layout.binary, "@" + list],
                    inputs: output.objects + [list], outputs: [layout.binary])
                completion.append(layout.binary)
            }
        case .aggregate, .bundle: break
        default:
            if output.objects.isEmpty {
                // A sticker pack, or an app that only wraps something else.
                if target.kind == .application { diagnostics.warn("\(target.id) has no code") }
            } else {
                try planLink(target, key, layout, objects: output.objects + output.classNames, usesCxx: output.usesCxx)
                completion.append(layout.binary)
                if target.kind == .macro { output.macro = (layout.binary, target.moduleName) }
                if target.kind.isDynamicCode {
                    output.library = layout.binary
                    output.frameworkName = target.kind == .framework ? settings.string("WRAPPER_NAME") : nil
                }
            }
        }

        if !key.host {
            if let wrapper = layout.wrapper, [.application, .appExtension, .unitTestBundle, .uiTestBundle, .framework].contains(target.kind) {
                for dependency in linkClosure(of: key).statics {
                    for bundle in outputs[dependency]?.bundles ?? [] {
                        completion.append(planCopy(bundle, to: wrapper.appending(path: bundle.lastPathComponent), layout,
                                                   inputs: outputs[dependency]?.completion ?? []))
                    }
                }
            }
            completion += planCopyPhases(target, layout)
            completion += try planScripts(target, layout, beforeSources: false, after: completion)
            plan.products.append(BuiltProduct(
                target: target.id, kind: target.kind, path: layout.wrapper ?? layout.binary,
                executable: output.objects.isEmpty ? nil : layout.binary,
                infoPlist: layout.wrapper?.appending(path: "Info.plist"),
                bundleIdentifier: settings.string("PRODUCT_BUNDLE_IDENTIFIER"), moduleName: target.moduleName))
            if target.kind == .appExtension, InfoPlistSpec(target: target).isForWidgets || extensionHost(target) != nil { plan.products[plan.products.count - 1].showsItself = true }
            if isTestProgram { plan.products[plan.products.count - 1].hostApp = hostApps(of: target).lazy.compactMap { host in
                self.plan.products.first { $0.target == host.id }?.path
            }.first }
            if (target.package != nil && !isTestProgram) || target.kind == .aggregate { plan.products.removeLast() }
        }
        output.completion = completion
        return output
    }

    // MARK: Headers and clang modules

    private struct Headers {
        var outputs: [String] = []
        /// Flags for this target, and for the targets that use it.
        var `internal`: [String] = []
        var exported: [String] = []
        var hasModule = false
    }

    /// The headers of a target that one of them imports, directly or through others.
    private func headersRead(by header: String, among headers: [String]) -> [String] {
        let named = Dictionary(headers.map { ($0.lastPathComponent, $0) }, uniquingKeysWith: { first, _ in first })
        var found: [String] = [], open = [header]
        while let next = open.popLast() {
            for line in (readText(next) ?? "").split(separator: "\n") where line.drop(while: \.isWhitespace).hasPrefix("#") {
                guard let name = line.firstMatch(of: #/#\s*(?:import|include)\s*[<"]([^>"]+)[>"]/#)?.1,
                      let path = named[String(name).lastPathComponent], path != header, !found.contains(path) else { continue }
                found.append(path); open.append(path)
            }
        }
        return found
    }

    /// What every Objective-C file gets with `-include`. A module's headers don't see that, so they get it as their first header.
    private func moduleStart(_ target: BuildTarget, _ layout: Layout) throws -> String? {
        guard toolchain.objcInterop, let place = toolchain.objcFlags.firstIndex(of: "-include"), place + 1 < toolchain.objcFlags.count,
              target.sources.contains(where: { ["m", "mm"].contains($0.path.pathExtension) }) else { return nil }
        return try write("#if defined(__OBJC__) && !defined(__swift__)\n#import \"\(toolchain.objcFlags[place + 1])\"\n#endif\n", layout.intermediates.appending(path: "ModuleStart.h"))
    }

    private func planHeaders(_ target: BuildTarget, _ layout: Layout, hasSwift: Bool) throws -> Headers {
        var result = Headers()
        let settings = target.settings
        if let list = target.headerList {
            let folders = list.folders.map { "-I" + $0 }
            result.internal = folders + ["-iquote" + list.root]
            result.exported = result.internal + list.defines.map { "-D" + $0 }
            guard !list.module.isEmpty else { return result }
            var lines = list.module.map { "  header \"\($0)\"" }
            if let first = try moduleStart(target, layout) { lines.insert("  header \"\(first)\"", at: 0) }
            let map = try write("module \(target.moduleName) {\n\(lines.joined(separator: "\n"))\n  export *\n}\n", layout.intermediates.appending(path: "module.modulemap"))
            result.exported.append("-fmodule-map-file=" + map); result.outputs = [map]
            return result
        }
        if let package = target.package {
            guard let folder = package.publicHeaders, Files.isDirectory(folder) else { return result }
            let custom = folder.appending(path: "module.modulemap")
            let map: String
            if Files.exists(custom) { map = custom } else {
                let headers = target.headers.filter { $0.visibility == .public }.map(\.path)
                let umbrella = [folder.appending(path: target.moduleName + ".h"),
                                folder.appending(path: target.moduleName + "/" + target.moduleName + ".h")]
                    .first(where: headers.contains)
                if headers.isEmpty { return result }
                let first = try moduleStart(target, layout)
                map = try write(Templates.moduleMap(target.moduleName, umbrella: umbrella ?? folder,
                                                    isFolder: umbrella == nil, framework: false, swiftHeader: nil, first: first,
                                                    headers: first == nil ? [] : umbrella.map { headersRead(by: $0, among: headers) } ?? []),
                                layout.intermediates.appending(path: "module.modulemap"))
            }
            result.exported = ["-I" + folder, "-fmodule-map-file=" + map]
            result.internal = ["-I" + folder]
            if package.headersAsFramework {
                let entries = Dictionary(target.headers.filter { $0.visibility == .public }.map { ("\(target.moduleName)/\($0.path.lastPathComponent)", $0.path) },
                                         uniquingKeysWith: { first, _ in first })
                let path = layout.intermediates.appending(path: target.name + ".hmap")
                try Files.writeIfChanged(HeaderMap.data(entries), to: path)
                result.exported.append("-I" + path)
            }
            result.outputs = [map]
            return result
        }

        // Any header in the target can be included by its name alone.
        if settings.bool("USE_HEADERMAP", default: true), !target.headers.isEmpty || !target.projectHeaders.isEmpty {
            var entries: [String: String] = [:]
            let hasModule = target.kind.isFramework && layout.wrapper != nil && settings.bool("DEFINES_MODULE")
            for header in target.headers {
                let name = header.path.lastPathComponent
                if header.visibility != .project, hasModule {
                    // Headers of a framework's module are read from the framework. Next to the original there can be another
                    // module map, and clang would take the header as part of that module.
                    if entries[name] == nil { entries[name] = "\(target.productName)/\(name)" }
                } else {
                    if entries[name] == nil { entries[name] = header.path }
                    entries["\(target.productName)/\(name)"] = header.path  // within the target this finds its private headers too
                }
            }
            for path in target.projectHeaders where entries[path.lastPathComponent] == nil { entries[path.lastPathComponent] = path }
            let path = layout.intermediates.appending(path: target.name + ".hmap")
            // These maps don't tell capital letters apart. The C library asks for <util.h> if there is one, and must not get an app's Util.h.
            let own = entries.filter { Self.cLibraryHeaders.contains($0.key.lowercased()) }
            try Files.writeIfChanged(HeaderMap.data(entries.filter { own[$0.key] == nil }), to: path)
            result.internal.append("-I" + path)
            if !own.isEmpty {
                let quoted = layout.intermediates.appending(path: target.name + "-quoted.hmap")
                try Files.writeIfChanged(HeaderMap.data(own), to: quoted)
                result.internal.append("-iquote" + quoted)
            }
        }
        if let map = target.podModuleMap {
            var text = readText(map.source) ?? ""
            if hasSwift, toolchain.objcInterop {
                let header = layout.derived.appending(path: settings.string("SWIFT_OBJC_INTERFACE_HEADER_NAME"))
                text += "\nmodule \(target.moduleName).Swift {\n  header \"\(header)\"\n  requires objc\n}\n"
            }
            let copy = try write(text, layout.intermediates.appending(path: "pod.modulemap"))
            result.outputs = [planCopy(copy, to: map.destination, layout, inputs: []),
                              planCopy(map.umbrella, to: map.destination.deletingLastPathComponent
                                .appending(path: map.umbrella.lastPathComponent), layout, inputs: [])]
        }
        guard target.kind.isFramework, let wrapper = layout.wrapper else { return result }

        let shared = target.headers.filter { $0.visibility != .project }
        for header in shared {
            let folder = header.visibility == .public ? "Headers" : "PrivateHeaders"
            result.outputs.append(planCopy(header.path, to: wrapper.appending(path: "\(folder)/\(header.path.lastPathComponent)"),
                                           layout, inputs: []))
        }
        result.exported = ["-F" + layout.products]
        // A source includes "Page.h" next to it, and another header <App/Page.h> from the framework. As in Xcode, an overlay tells clang
        // that both are the same file, or #import would bring it twice.
        let root = settings.string("SRCROOT")
        let originals = shared.filter { header in
            var folder = header.path.deletingLastPathComponent
            while folder.count > 1 {  // clang would take the header as part of the module that is described there
                if Files.exists(folder.appending(path: "module.modulemap")) { return false }
                if folder == root { break }
                folder = folder.deletingLastPathComponent
            }
            return true
        }
        if !originals.isEmpty {
            func file(_ header: HeaderFile) -> [String: Any] {
                let folder = header.visibility == .public ? "Headers" : "PrivateHeaders"
                return ["type": "file", "name": wrapper.appending(path: "\(folder)/\(header.path.lastPathComponent)"), "external-contents": header.path]
            }
            let overlay: [String: Any] = ["version": 0, "case-sensitive": "true", "roots": originals.map(file)]
            let data = try JSONSerialization.data(withJSONObject: overlay, options: [.sortedKeys, .withoutEscapingSlashes])
            let path = try write(String(decoding: data, as: UTF8.self), layout.intermediates.appending(path: "headers.yaml"))
            result.exported.append("-ivfsoverlay" + path); result.internal.append("-ivfsoverlay" + path)
        }
        guard settings.bool("DEFINES_MODULE") else { return result }
        let custom = settings.string("MODULEMAP_FILE")
        let map = wrapper.appending(path: "Modules/module.modulemap")
        if !custom.isEmpty {
            result.outputs.append(planCopy(absolute(custom, relativeTo: settings.string("SRCROOT")), to: map, layout, inputs: []))
            result.hasModule = true
        } else if let umbrella = shared.first(where: { $0.visibility == .public && $0.path.lastPathComponent == target.moduleName + ".h" }) {
            let swiftHeader = hasSwift && toolchain.objcInterop ? settings.string("SWIFT_OBJC_INTERFACE_HEADER_NAME") : nil
            let source = try write(Templates.moduleMap(target.moduleName, umbrella: umbrella.path.lastPathComponent,
                                                       isFolder: false, framework: true, swiftHeader: swiftHeader),
                                   layout.intermediates.appending(path: "module.modulemap"))
            result.outputs.append(planCopy(source, to: map, layout, inputs: []))
            result.hasModule = true
        } else if hasSwift, toolchain.objcInterop {
            // Written in Swift alone: Objective-C code finds it with `@import` too.
            let text = "framework module \(target.moduleName) {\n  header \"\(settings.string("SWIFT_OBJC_INTERFACE_HEADER_NAME"))\"\n  requires objc\n}\n"
            result.outputs.append(planCopy(try write(text, layout.intermediates.appending(path: "module.modulemap")), to: map, layout, inputs: []))
        }
        return result
    }

    /// Folders in which a setting says to look, seen from the project's folder. "/**" adds all folders inside.
    private func searchFolders(_ setting: String, _ settings: SettingsScope) -> [String] {
        settings.list(setting).flatMap { entry -> [String] in
            let recursive = entry.hasSuffix("/**")
            let path = absolute(recursive ? String(entry.dropLast(3)) : entry, relativeTo: settings.string("SRCROOT"))
            return recursive ? [path] + Files.subfolders(path) : [path]
        }
    }

    private func commonClangFlags(_ target: BuildTarget, _ layout: Layout, host: Bool) throws -> [String] {
        let settings = target.settings
        var flags = settings.list("GCC_PREPROCESSOR_DEFINITIONS").map { "-D" + $0 }
        flags += searchFolders("USER_HEADER_SEARCH_PATHS", settings).map { "-iquote" + $0 }
        flags += searchFolders("HEADER_SEARCH_PATHS", settings).map { "-I" + $0 }
        flags += searchFolders("FRAMEWORK_SEARCH_PATHS", settings).map { "-F" + $0 }
        if let package = target.package { flags.append("-I" + package.directory) }
        flags.append("-I" + layout.derived)
        if !host {
            if target.package == nil { flags.append("-F" + layout.products) }
            if !isLinuxPackage(target) || toolchain.objcInterop { flags += toolchain.headerSearchPaths.map { "-I" + $0 } }
            flags += toolchain.frameworkSearchPaths.map { "-F" + $0 }
        }
        return flags
    }

    // MARK: Swift

    /// The simulator's own modules. Code compiled against an older one can crash, so everything is compiled again when one changes.
    private static func swiftModules(in folders: [String]) -> [String] {
        folders.flatMap { folder in
            ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".swiftmodule") }.sorted()
                .map { folder.appending(path: $0) }
        }
    }

    private func isLinuxPackage(_ target: BuildTarget) -> Bool {
        target.package.map { toolchain.linuxPackages.contains($0.identity.lowercased()) } ?? false
    }

    private func linuxModulePaths(_ target: BuildTarget) -> [String] {
        target.package.flatMap { toolchain.linuxPackageModulePaths[$0.identity.lowercased()] } ?? []
    }

    private func planSwift(_ target: BuildTarget, _ layout: Layout, host: Bool, extraModules: Set<String>, seesSimulator: Bool, namesBindable: Bool, sources: [String], inputs: [String],
                           clangFlags: [String], macros: [(executable: String, module: String)],
                           hasClang: Bool, hasModule: Bool) throws -> (objects: [String], module: String?, header: String?, classNames: [String]) {
        let settings = target.settings
        let folder = layout.intermediates.appending(path: "Swift")
        let module = layout.modules.appending(path: target.moduleName + ".swiftmodule")
        let optimization = settings.string("SWIFT_OPTIMIZATION_LEVEL")
        let wholeModule = settings.string("SWIFT_COMPILATION_MODE") == "wholemodule" || optimization != "-Onone"

        var names: [String: Int] = [:]
        var map: [String: [String: String]] = [
            "": ["swift-dependencies": folder.appending(path: "module.swiftdeps")],
        ]
        var objects: [String] = []
        for source in sources {
            var name = source.lastPathComponent.deletingPathExtension
            // Two files in different folders can have the same name.
            let count = names[name.lowercased(), default: 0]
            names[name.lowercased()] = count + 1
            if count > 0 { name += "-\(count)" }
            let base = folder.appending(path: name)
            map[source] = ["object": base + ".o", "swiftmodule": base + "~partial.swiftmodule",
                           "swift-dependencies": base + ".swiftdeps", "dependencies": base + ".d",
                           "diagnostics": base + ".dia"]
            objects.append(base + ".o")
        }
        let outputMap = try write(jsonText(map) + "\n", folder.appending(path: "output-file-map.json"))
        let list = try responseFile(sources, folder.appending(path: "sources.rsp"))

        // Writing the module means checking the interfaces of all files again, which takes most of the time after a small change to a
        // large app. Nobody imports an app, except its tests. With full debug information the compiler would still write one.
        let needsModule = ![.application, .appExtension, .unitTestBundle, .uiTestBundle].contains(target.kind)
            || usedTargets.contains(target.id) || (toolchain.objcInterop && !host)
        var arguments = [
            "-module-name", target.moduleName, "-c",
            "-output-file-map", outputMap, "-swift-version", swiftLanguageMode(settings.string("SWIFT_VERSION")),
            optimization, needsModule ? "-g" : "-gline-tables-only", "-j", "4",
        ]
        let simulated = !host && !isLinuxPackage(target)
        // Generated files are left out: on a first build they don't exist yet, and the answer must not change on the next one.
        // The compiler that knows Objective-C leaves it only little, such as casts to and from CTFont.
        let onlyCasts = toolchain.sourceRewriter.contains("--only-casts")
        let rewrites = simulated && !toolchain.sourceRewriter.isEmpty && sources.contains {
            !$0.hasPrefix(layout.derived + "/") && (onlyCasts ? notes.isTrue("needs rewriter with interop or for own names", about: $0, ToolSteps.needsRewriterWithInterop) : notes.isTrue("needs rewriter", about: $0, ToolSteps.needsRewriter))
        }
        arguments += wholeModule ? ["-whole-module-optimization", "-num-threads", "4"] : ["-incremental", "-enable-batch-mode"]
        // Otherwise a lone file is treated as a script.
        if !sources.contains(where: { $0.lastPathComponent == "main.swift" }) { arguments.append("-parse-as-library") }
        if !host, let name = mainFunction(of: target) { arguments += ["-entry-point-function-name", name].flatMap { ["-Xfrontend", $0] } }
        if settings.bool("ENABLE_TESTABILITY") { arguments.append("-enable-testing") }
        let packageName = target.package.map { $0.namesItself ? c99Identifier($0.identity) : "" } ?? settings.string("SWIFT_PACKAGE_NAME")
        if !packageName.isEmpty { arguments += ["-package-name", packageName] }
        arguments += conditions(settings).flatMap { ["-D", $0] }
        // For #bundle, which is Bundle.module where a package has one.
        if sources.contains(where: { $0.hasSuffix("/resource_bundle_accessor.swift") }) { arguments += ["-D", "SWIFT_MODULE_RESOURCE_BUNDLE_AVAILABLE"] }
        // A method in an extension of the module can't be overridden, so then FoundationShadow.swift leaves it out.
        if simulated, sources.contains(where: { notes.isTrue("overrides addOperation", about: $0, ToolSteps.overridesAddOperation) }) { arguments += ["-D", "OVERRIDES_ADD_OPERATION"] }
        if simulated, sources.contains(where: { notes.isTrue("overrides localizedString", about: $0, ToolSteps.overridesLocalizedString) }) { arguments += ["-D", "OVERRIDES_LOCALIZED_STRING"] }
        arguments += SwiftFeatures.flags(settings)
        // Our modules add overloads that Apple's don't have, so long expressions can take more steps here than the compiler allows by default (1,000,000).
        if !host { arguments += ["-Xfrontend", "-solver-scope-threshold=20000000"] }
        arguments += otherSwiftFlags(settings)
        arguments += ["-I", layout.modules]
        // The compiler's shared cache confuses modules of the same name from other builds.
        arguments += ["-module-cache-path", locations.intermediates.appending(path: "ModuleCache")]
        arguments += settings.list("SWIFT_INCLUDE_PATHS")
            .flatMap { ["-I", absolute($0, relativeTo: settings.string("SRCROOT"))] }
        for macro in macros { arguments += ["-load-plugin-executable", "\(macro.executable)#\(macro.module)"] }

        // As in Kingfisher: what fulfils a public protocol has to be public, and only Foundation's own function is.
        if !host, sources.contains(where: { notes.isTrue("gives OperationQueue a protocol", about: $0) { $0.contains("OperationQueue") && $0.contains(#/extension\s+(?:Foundation\.)?OperationQueue\s*:/#) } }) {
            arguments += ["-D", "SIM_OWN_OPERATION_QUEUE"]
        }
        // Swift Syntax brings Foundation along on a Mac, and macros use its members of strings without an import.
        if host, target.kind == .macro, !sources.contains(where: { importedModules($0).contains { $0.hasPrefix("Foundation") } }), sources.contains(where: { usesFoundationsStrings($0) }) {
            arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "Foundation"]
        }
        var prepared: [String] = []
        if !host {
            if !toolchain.targetTriple.isEmpty { arguments += ["-target", toolchain.targetTriple] }
            // With interop, Linux's code gets its Dispatch and Foundation from there too.
            if simulated || toolchain.objcInterop || seesSimulator { arguments += toolchain.moduleSearchPaths.flatMap { ["-I", $0] } }
            if !simulated, !toolchain.objcInterop { arguments += linuxModulePaths(target).flatMap { ["-I", $0] } }
            // Newer versions of Glibc say that a file can't be missing, and ZIPFoundation passes one that can.
            if !simulated, !toolchain.objcInterop, toolchain.implicitImports.contains("FoundationAdditions"), sources.contains(where: { notes.isTrue("seeks in files", about: $0) { $0.contains("fopencookie(") && $0.contains("fseeko(") } }) {
                arguments += toolchain.moduleSearchPaths.flatMap { ["-I", $0] } + ["-Xfrontend", "-import-module", "-Xfrontend", "FoundationAdditions"]
            }
            for name in extraModules.sorted() { arguments += (toolchain.modulePathsWhenImported[name] ?? []).flatMap { ["-I", $0] } }
            arguments += toolchain.frameworkSearchPaths.flatMap { ["-F", $0] }
            if target.package == nil { arguments += ["-F", layout.products] }
            let throughHeaders = simulated && headersImport("Foundation|UIKit", target)
            if throughHeaders { arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "Foundation"] }
            // The program that runs the tests uses Foundation and XCTest. It isn't written yet at a first build.
            let hasRunner = options.runsTests && target.kind.isTest
            if simulated, !toolchain.implicitImports.isEmpty, throughHeaders || hasRunner || usesFoundation(sources) {
                // Foundation brings Security along, for the code that uses it. An import that isn't needed would undo a file's
                // `@preconcurrency import Foundation`, as Swift takes the first import that shows a type.
                let implicit = toolchain.implicitImports.filter { name in
                    name != "Security" || sources.contains { notes.isTrue("uses Security", about: $0, ImportReport.usesSecurity) }
                }
                arguments += implicit.flatMap { ["-Xfrontend", "-import-module", "-Xfrontend", $0] }
                // Code for Linux names what it needs of Foundation one by one, with the networking part from a module of its own.
                // Where Foundation is whole, as in the Objective-C toolchain, that module doesn't exist.
                if !toolchain.implicitImports.contains("FoundationNetworking"), !throughHeaders,
                   sources.contains(where: { notes.isTrue("names FoundationNetworking", about: $0) { $0.contains("FoundationNetworking") } }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "Foundation"]
                }
                // Apple's Foundation and Network bring Darwin, whose SOCK_DGRAM is an Int32. Files that don't name it see it where others do.
                // Without interop it has other types than Glibc, so only files that ask the system get it.
                if extraModules.contains("Darwin"), toolchain.objcInterop || sources.contains(where: asksTheSystem) { arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "Darwin"] }
                let imported = Set(sources.flatMap(importedModules))
                let seesOnlyImports = settings.bool("SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY")
                // The import in shared_modules.swift shows members, but no types. Apps use `@FetchRequest` in files that import only SwiftUI.
                if imported.isSuperset(of: ["CoreData", "SwiftUI"]), simulatorModules.contains(where: { $0.contains("/_CoreData_SwiftUI.swiftmodule") }),
                   sources.contains(where: { notes.isTrue("fetches without Core Data", about: $0) { $0.contains("Fetch") && $0.contains(#/\b(Sectioned)?Fetch(Request|edResults)\b/#.wordBoundaryKind(.simple)) && !$0.contains(#/import\s+CoreData\b/#) } }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "_CoreData_SwiftUI"]
                }
                // A framework's own header is seen in all its Swift files, and so is what it imports. CocoaPods writes one with UIKit for every pod.
                if sources.contains(where: { notes.isTrue("names UIKit", about: $0) { $0.contains("UI") && $0.contains(#/\bUI[A-Z]/#.wordBoundaryKind(.simple)) } }), simulatorModules.contains(where: { $0.contains("/UIKit.swiftmodule") }),
                   // SwiftUI brings it along too, which a file that sees only what it imports has to be told.
                   headersImport("UIKit", target) || seesOnlyImports && imported.contains("SwiftUI") {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "UIKit"]
                }
                if !toolchain.objcInterop {
                    // The same goes for the code that uses the framework: importing it also imports Apple's frameworks that its header names.
                    let used = graph.allTargets.filter { other in other === target || !headerImports(other).isEmpty && imported.contains(other.moduleName) }
                    let brought = Set(used.flatMap { other in headerImports(other).filter { other !== target || $0 != "UIKit" } }).subtracting([target.moduleName])
                    arguments += brought.sorted().flatMap { ["-Xfrontend", "-import-module", "-Xfrontend", $0] }
                }
                // SwiftUI brings UIKit along, and Swift finds members through the imports of a module's other files. So files without
                // either import can use these. A file with Core Text alone gives its functions UIKit's fonts.
                if simulatorModules.contains(where: { $0.contains("/UIKit.swiftmodule") }) {
                    let some = { [notes] (name: String) in sources.contains { notes.isTrue("imports " + name, about: $0) { ImportReport.imports(name, $0) } } }
                    let alone = sources.contains { notes.isTrue("uses UIKit without an import", about: $0) {
                        text in ["uiColor:", "uiImage:", "NSAttributedString.DocumentType", "#Preview"].contains(where: text.contains)
                            && text.contains(#/\bui(Color|Image):|NSAttributedString\.DocumentType|\#Preview[^{]*\{[^{}]*\breturn\b/#) && !ImportReport.imports("UIKit", text) } }
                    let fonts = sources.contains { notes.isTrue("has Core Text without UIKit", about: $0) { ImportReport.imports("CoreText", $0) && !ImportReport.imports("UIKit", $0) } }
                    if alone && some("SwiftUI") || fonts && some("UIKit") { arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "UIKit"] }
                }
                // UIKit and SwiftUI bring Metal along on Apple, through QuartzCore. Only code that uses it has to load it here.
                if sources.contains(where: { notes.isTrue("names Metal", about: $0) { $0.contains("MTL") || $0.contains("CAMetal") } }), simulatorModules.contains(where: { $0.contains("/_Metal_UIKit.swiftmodule") }) {
                    let needsLayer = sources.contains { notes.isTrue("names CAMetal", about: $0) { $0.contains("CAMetal") } }
                    arguments += (["Metal"] + (needsLayer ? ["_Metal_UIKit"] : [])).flatMap { ["-Xfrontend", "-import-module", "-Xfrontend", $0] }
                }
                // UIKit and SwiftUI bring Core Text along too.
                if sources.contains(where: { notes.isTrue("needs CoreText", about: $0) { $0.contains("CT") && $0.contains(#/\bCT(Font|Line|Frame|Run|Paragraph)[A-Z]?/#.wordBoundaryKind(.simple)) && $0.contains(#/import (UIKit|SwiftUI)/#) } }),
                   simulatorModules.contains(where: { $0.contains("/CoreText.swiftmodule") }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "CoreText"]
                }
                // And the notification center, in apps that forget the import in some files.
                if sources.contains(where: { notes.isTrue("needs UserNotifications", about: $0) { $0.contains("UNUserNotificationCenter") && !$0.contains("import UserNotifications") && $0.contains(#/import (UIKit|SwiftUI)/#) } }),
                   simulatorModules.contains(where: { $0.contains("/UserNotifications.swiftmodule") }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "UserNotifications"]
                }
                // Foundation brings CFNetwork along.
                if sources.contains(where: { notes.isTrue("needs CFNetwork", about: $0) { $0.contains("CFNetworkCopy") || $0.contains("kCFErrorDomainCFNetwork") || $0.contains("CFHTTP") && $0.contains(#/\bCFHTTP(?:Message|Authentication)/#) } }), simulatorModules.contains(where: { $0.contains("/CFNetwork.swiftmodule") }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "CFNetwork"]
                }
                // What Linux's XCTest lacks, such as XCTAttachment
                if simulatorModules.contains(where: { $0.contains("/XCTestAdditions.swiftmodule") }), imported.contains("XCTest") || hasRunner {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "XCTestAdditions"]
                }
                // Apple's XCTest brings UIKit along.
                if target.kind.isTest, simulatorModules.contains(where: { $0.contains("/UIKit.swiftmodule") }) {
                    arguments += ["-Xfrontend", "-import-module", "-Xfrontend", "UIKit"]
                }
            }
            let hasCamera = ToolSteps.cameraFile != nil && sources.contains { readText($0).map(ToolSteps.isAboutCamera) == true }
            let hasUIKit = simulatorModules.contains { $0.contains("/UIKit.swiftmodule") }
            // C's names come from other modules than on a Mac, so a package that imports the right one for Linux or Darwin can still miss it.
            if toolchain.objcInterop, target.package != nil, let index = arguments.firstIndex(of: "MemberImportVisibility"), index > 0, arguments[index - 1] == "-enable-upcoming-feature" {
                arguments.removeSubrange(index - 1 ... index)
            }
            let checksMembers = arguments.contains { $0.hasPrefix("MemberImportVisibility") }
            if simulated, !toolchain.nativePlatformConditions || rewrites || hasCamera || sources.contains(where: {
                let text = readText($0) ?? ""
                return ToolSteps.adaptForInterop(text, hasDarwin: extraModules.contains("Darwin"), namesBindable: namesBindable) != nil
                    || ToolSteps.rewriteSubmoduleImports(text) != nil || ToolSteps.holdTimers(text) != nil || ToolSteps.spellOptionals(text) != nil || ToolSteps.freeTokens(text) != nil || ToolSteps.writeKeyPaths(text) != nil
                    || hasUIKit && ToolSteps.importUIKit(text, checksMembers: checksMembers) != nil
            }) {
                let overlay = folder.appending(path: "platform-overlay.yaml")
                add("Prepare \(target.name) sources",
                    tool("prepare-sources", ["--sources", list, "--folder", folder.appending(path: "platform"),
                                             "--overlay", overlay, "--output-map", outputMap]
                                            + (hasCamera ? ["--has-camera"] : toolchain.nativePlatformConditions ? ["--keep-conditions"] + (extraModules.contains("Darwin") ? ["--has-darwin"] : []) : [])
                                            + (toolchain.implicitImports.contains("FoundationNetworking") ? ["--separate-networking"] : [])
                                            + (extraModules.contains("Darwin") ? ["--hide-darwin"] : [])
                                            + (namesBindable ? ["--names-bindable"] : [])
                                            + (hasUIKit ? ["--has-uikit"] + (checksMembers ? ["--checks-members"] : []) : [])
                                            + (swiftLanguageMode(settings.string("SWIFT_VERSION")) == "6" ? [] : ["--is-lenient"])
                                            + (rewrites ? ["--module", target.moduleName, "--"] + toolchain.sourceRewriter
                                                + (arguments.contains("InternalImportsByDefault") ? ["--internal-imports"] : [])
                                                + (arguments.contains("-default-isolation") ? ["--main-actor"] : []) : [])),
                    inputs: sources + inputs.filter { $0.hasSuffix(".stamp") } + [list, outputMap, options.tool]
                        + (rewrites ? toolchain.sourceRewriter.filter { $0.hasPrefix("/") && Files.exists($0) } : []), outputs: [overlay])
                arguments += ["-vfsoverlay", overlay]
                prepared.append(overlay)
            }
            if seesSimulator || !host && !simulated && sources.contains(where: { readText($0).flatMap(ToolSteps.expectFailures) != nil }) {
                let overlay = folder.appending(path: "platform-overlay.yaml")
                add("Prepare \(target.name) sources",
                    tool("prepare-sources", ["--sources", list, "--folder", folder.appending(path: "platform"), "--overlay", overlay, "--output-map", outputMap, "--as-linux"]),
                    inputs: sources + inputs.filter { $0.hasSuffix(".stamp") } + [list, outputMap, options.tool], outputs: [overlay])
                arguments += ["-vfsoverlay", overlay]
                prepared.append(overlay)
            }
            var flags = toolchain.swiftFlags
            if !simulated, let index = flags.firstIndex(of: "-simulate-ios"), index > 0 { flags.removeSubrange(index - 1...index) }
            // A package's own lowest version is often below the app's. It may use its own Bindable, say, where the app has SwiftUI's.
            if simulated, toolchain.simulatesIOSVersion { flags += ["-Xfrontend", "-simulate-ios-version", "-Xfrontend", settings.string("IPHONEOS_DEPLOYMENT_TARGET")] }
            // With it the compiler stops at weak references to a type of 16 or more class protocols.
            if toolchain.objcInterop { flags += ["-Xfrontend", "-disable-large-loadable-types-reg2mem"] }
            arguments += flags
        }
        let bridging = settings.string("SWIFT_OBJC_BRIDGING_HEADER")
        var bridgingInputs: [String] = []
        if !bridging.isEmpty {
            let path = absolute(bridging, relativeTo: settings.string("SRCROOT"))
            arguments += ["-import-objc-header", path]
            bridgingInputs = [path] + target.headers.map(\.path).filter { $0 != path }
            if !toolchain.objcInterop {
                diagnostics.warn("\(target.id) has a bridging header; Objective-C declarations in it need a Swift compiler with interop")
            }
        }
        // Without interop, Swift can still use the target's own C functions.
        let onlyC = hasClang && !target.sources.contains { Toolchain.isObjectiveC($0.path) }
        if target.kind.isFramework, hasClang || target.headers.contains(where: { $0.visibility == .public }),
           settings.bool("DEFINES_MODULE"), toolchain.objcInterop || (onlyC && hasModule) {
            arguments.append("-import-underlying-module")
            // The module that others see includes the header that this very step writes. While compiling the
            // framework itself, its module is read without that part, also when an older header is still there.
            if toolchain.objcInterop, let wrapper = layout.wrapper,
               let umbrella = target.headers.first(where: { $0.visibility == .public && $0.path.lastPathComponent == target.moduleName + ".h" }),
               settings.string("MODULEMAP_FILE").isEmpty {
                let own = try write(Templates.moduleMap(target.moduleName, umbrella: umbrella.path.lastPathComponent,
                                                        isFolder: false, framework: true, swiftHeader: nil),
                                    layout.intermediates.appending(path: "own.modulemap"))
                let entry = "{\"type\": \"file\", \"name\": \(ToolSteps.jsonString(wrapper.appending(path: "Modules/module.modulemap"))), \"external-contents\": \(ToolSteps.jsonString(own))}"
                let overlay = try write("{\"version\": 0, \"use-external-names\": \"false\", \"roots\": [\(entry)]}\n",
                                        layout.intermediates.appending(path: "own-module.yaml"))
                // The definition keeps clang's cache of this version apart from the one that others use.
                for flag in ["-ivfsoverlay", overlay, "-DSIMBUILD_OWN_MODULE_\(target.moduleName)=1"] { arguments += ["-Xcc", flag] }
            }
        }
        var header: String?
        var moduleArguments = needsModule ? ["-emit-module", "-emit-module-path", module] : []
        var moduleOutputs = needsModule ? [module] : []
        if toolchain.objcInterop, !host {
            let path = layout.derived.appending(path: settings.string("SWIFT_OBJC_INTERFACE_HEADER_NAME"))
            moduleArguments += ["-emit-objc-header", "-emit-objc-header-path", path]
            // As Apple's compiler does with -application-extension, for frameworks that extensions use too
            if settings.bool("APPLICATION_EXTENSION_API_ONLY") { moduleArguments += ["-Xfrontend", "-emit-clang-header-min-access", "-Xfrontend", "internal"] }
            moduleOutputs.append(path)
            header = path
        } else if hasClang, target.package == nil {
            diagnostics.warn("\(target.id) mixes Swift with other languages; Objective-C cannot see its Swift code without a compiler that has interop")
        }
        arguments += clangFlags.flatMap { ["-Xcc", $0] }
        // Newer C libraries say which arguments can't be null, and older versions of packages such as swift-log pass an optional there.
        if !host, isLinuxPackage(target), !usesFoundation(sources) { arguments += ["-Xcc", "-D__attribute_nonnull__(x)="] }

        let everyInput = prepared + bridgingInputs + inputs + (simulated ? simulatorModules : host ? [] : Self.swiftModules(in: linuxModulePaths(target)))
        // The compiler with interop has the older driver, which puts the module together from one part for each batch of files. In a large
        // app that fails when a type in one part uses `some View` of another. Written on its own, the module is also there sooner.
        let separately = toolchain.objcInterop && !host && !wholeModule && needsModule
        if separately {
            let perFile: Set = ["-c", "-incremental", "-enable-batch-mode"]
            var shared = arguments.filter { !perFile.contains($0) }
            if let index = shared.firstIndex(of: "-output-file-map") { shared.removeSubrange(index...index + 1) }
            let file = try responseFile(shared + moduleArguments + [
                "-whole-module-optimization", "-Xfrontend", "-experimental-skip-non-inlinable-function-bodies-without-types",
            ], folder.appending(path: "module-arguments.rsp"))
            add("Write Swift module \(target.moduleName)", [toolchain.swiftc, "@" + file, "@" + list],
                inputs: sources + [file, list] + everyInput, outputs: moduleOutputs)
        }

        let argumentFile = try responseFile(arguments + (separately ? [] : moduleArguments), folder.appending(path: "arguments.rsp"))
        let compile = [host ? toolchain.hostSwiftc : toolchain.swiftc, "@" + argumentFile, "@" + list]
        add("Compile Swift module \(target.moduleName)" + (host ? " (for the build)" : ""),
            wholeModule ? compile : tool("compile-swift", ["--output-map", outputMap, "--"] + compile),
            inputs: sources + [argumentFile, list, outputMap] + everyInput, outputs: (separately ? [] : moduleOutputs) + objects)
        if let header {
            let names = folder.appending(path: "class-names.o")
            add("Name \(target.moduleName)'s classes for Objective-C", tool("name-classes", [header, toolchain.clang, names]), inputs: [header], outputs: [names])
            return (objects, needsModule ? module : nil, header, [names])
        }
        return (objects, needsModule ? module : nil, header, [])
    }

    /// Whether a target imports Foundation, itself or through one of Apple's frameworks. The modules that stand in for parts
    /// of Foundation are not shown to other code, because they can clash with it.
    private func usesFoundation(_ sources: [String]) -> Bool {
        let independent: Set = ["Swift", "CRT", "ucrt", "WinSDK", "WASILibc", "Musl", "Android", "Bionic", "Builtin", "SwiftShims", "Synchronization", "Darwin", "Glibc", "Dispatch", "RegexBuilder", "Observation", "Distributed", "simd", "Testing"]
        let provided = Set(graph.allTargets.map(\.moduleName))
        return sources.contains { importedModules($0).contains { !$0.hasPrefix("_") && !independent.contains($0) && !provided.contains($0) } }
    }

    /// The modules that a Swift file imports. Generated files do not exist yet and have none.
    private func importedModules(_ path: String) -> [String] {
        let imports = notes.answer("imports", about: path) { text in
            Set(text.utf8.split(separator: UInt8(ascii: "\n")).compactMap { let line = Substring($0); return line.contains("import") ? ImportReport.swiftImport(line) : nil }).sorted().joined(separator: " ")
        }
        return imports?.split(separator: " ").map(String.init) ?? []
    }

    private func asksTheSystem(_ path: String) -> Bool {
        notes.isTrue("asks the system", about: path) { text in ["CTL_KERN", "CTL_HW", "kinfo_proc"].contains(where: text.contains) }
    }

    private static let cLibraryHeaders: Set<String> = Set("""
        aio alloca assert byteswap complex cpio ctype dirent dlfcn endian err errno error execinfo fcntl features fenv float fmtmsg fnmatch ftw glob grp iconv ifaddrs inttypes iso646 langinfo \
        libgen libutil limits link locale malloc math memory monetary netdb nl_types poll pthread pthread_np pty pwd regex sched search semaphore setjmp \
        signal spawn stdalign stdarg stdatomic stdbool stddef stdint stdio stdlib stdnoreturn string strings syslog tar termios tgmath threads time uchar ulimit unistd util utime utmp \
        wait wchar wctype wordexp
        """.split(separator: " ").map { $0 + ".h" })

    private func usesFoundationsStrings(_ path: String) -> Bool {
        notes.isTrue("foundation-strings", about: path) { text in
            [".capitalized", ".trimmingCharacters(in", ".components(separatedBy", ".replacingOccurrences(of", ".range(of: \"", "String(format:"].contains(where: text.contains)
        }
    }

    /// Whether the public headers of a framework or pod import one of these frameworks. All its Swift files see that then.
    private func headersImport(_ names: String, _ target: BuildTarget) -> Bool {
        guard target.kind.isFramework || target.podModuleMap != nil else { return false }
        return ([target.podModuleMap?.umbrella].compactMap { $0 } + target.headers.filter { $0.visibility == .public }.map(\.path)).contains {
            readText($0)?.range(of: "[#@]import\\s+(<(\(names))/|(\(names));)", options: .regularExpression) != nil
        }
    }

    /// Apple's frameworks that the public headers of a framework or pod import, as far as they exist here
    private func headerImports(_ target: BuildTarget) -> [String] {
        if let known = headerImportsFound[target.id] { return known }
        var found: Set<String> = []
        if target.kind.isFramework || target.podModuleMap != nil {
            for path in [target.podModuleMap?.umbrella].compactMap({ $0 }) + target.headers.filter({ $0.visibility == .public }).map(\.path) {
                guard let text = readText(path) else { continue }
                for line in text.split(separator: "\n") where line.contains("import") || line.contains("include") { if let name = ImportReport.clangImport(line) { found.insert(name) } }
            }
            found = found.filter { name in !["Foundation", "CoreFoundation"].contains(name) && simulatorModules.contains { $0.contains("/\(name).swiftmodule") } }
        }
        headerImportsFound[target.id] = found.sorted()
        return found.sorted()
    }

    private func conditions(_ settings: SettingsScope) -> [String] {
        var seen: Set<String> = []
        return settings.list("SWIFT_ACTIVE_COMPILATION_CONDITIONS").filter { seen.insert($0).inserted }
    }

    private func swiftLanguageMode(_ version: String) -> String {
        if version.hasPrefix("4.2") { return "4.2" }
        return version.split(separator: ".").first.map(String.init) ?? "5"
    }

    private func otherSwiftFlags(_ settings: SettingsScope) -> [String] {
        var result: [String] = []
        var words = settings.list("OTHER_SWIFT_FLAGS")[...]
        while let word = words.popFirst() {
            // These belong to the macOS linker or to Xcode's own bookkeeping.
            if word == "-framework" || word == "-weak_framework" { _ = words.popFirst(); continue }
            // The simulator's modules cause warnings that Apple's don't
            if word == "-warnings-as-errors" { continue }
            result.append(word)
        }
        return result
    }

    // MARK: C, C++ and Objective-C

    /// Apple's compiler defines these for the iOS simulator, whether or not a file includes `TargetConditionals.h`. Plain C does
    /// not get them here, because packages that support Linux use them to find Apple's systems. `TARGET_OS_MAC` is left out: Linux's
    /// own dispatch headers would look for Apple's.
    private static let platformMacros = ["IPHONE", "IOS", "SIMULATOR"].map { "-DTARGET_OS_\($0)=1" }
        + ["OSX", "TV", "WATCH", "VISION", "MACCATALYST", "UIKITFORMAC", "DRIVERKIT", "EMBEDDED"].map { "-DTARGET_OS_\($0)=0" }
        + ["-DTARGET_IPHONE_SIMULATOR=1"]
        // Older spellings that it also defines. `__nonnull` means something else in glibc.
        + ["-D__nullable=_Nullable", "-D__null_unspecified=_Null_unspecified"]

    /// Two copies of a package, such as an app's own of ZIPFoundation next to another, can each bring the same small module. Clang takes
    /// a module's name only once.
    static func withoutTwinModuleMaps(_ flags: [String]) -> [String] {
        let option = "-fmodule-map-file="
        var seen: Set<String> = [], kept: [String: Bool] = [:]
        return flags.filter { flag in
            guard flag.hasPrefix(option) else { return true }
            if let known = kept[flag] { return known }
            let isFirst = readText(String(flag.dropFirst(option.count))).map { seen.insert($0).inserted } ?? true
            kept[flag] = isFirst
            return isFirst
        }
    }

    /// A module is compiled without what SIMFoundation.h brings, and headers written for Apple's Foundation miss Core Foundation's types
    /// then. So Objective-C reads the headers of a package as text, and as a module only when something says `@import`.
    func withoutUnusedModuleMaps(_ flags: [String], _ sources: [String], _ target: BuildTarget) -> [String] {
        let option = "-fmodule-map-file="
        guard toolchain.objcInterop, flags.contains(where: { $0.hasPrefix(option) }) else { return flags }
        var used: Set<String> = []
        for path in sources { used.formUnion(moduleImports(path)) }
        used.formUnion(projectModuleImports(target))
        for flag in flags where flag.hasPrefix("-I") {
            let folder = String(flag.dropFirst(2))
            guard folder.contains("/checkouts/") else { continue }
            if headerModuleImports[folder] == nil {
                headerModuleImports[folder] = Files.allFiles(folder).filter { $0.pathExtension == "h" }.reduce(into: []) { $0.formUnion(moduleImports($1)) }
            }
            used.formUnion(headerModuleImports[folder] ?? [])
        }
        return flags.filter { flag in
            guard flag.hasPrefix(option), let names = moduleNames(inMap: String(flag.dropFirst(option.count))) else { return true }
            return names.isEmpty || names.contains(where: used.contains)
        }
    }
    /// The modules that a module map declares. A large app names the same maps for hundreds of targets.
    private func moduleNames(inMap path: String) -> [String]? {
        if let known = mapModuleNames[path] { return known }
        guard let text = readText(path) else { return nil }
        let names = text.matches(of: #/\bmodule\s+"?([\w.]+)/#).map { String($0.1) }
        mapModuleNames[path] = names
        return names
    }
    /// What the headers of a project's own target and of those it builds on import. The header of their Swift classes imports
    /// the modules that the Swift code does.
    private func projectModuleImports(_ target: BuildTarget) -> Set<String> {
        if let known = targetModuleImports[target.id] { return known }
        targetModuleImports[target.id] = [] // for circles
        guard target.package == nil else { return [] }
        var found = Set((target.headers.map(\.path) + target.projectHeaders).flatMap(moduleImports))
        for source in target.sources where source.path.pathExtension == "swift" {
            found.formUnion(importedModules(source.path))
        }
        for dependency in target.dependencies { if let other = graph.targets[dependency.id] { found.formUnion(projectModuleImports(other)) } }
        targetModuleImports[target.id] = found
        return found
    }

    private func moduleImports(_ path: String) -> [String] {
        guard let text = readText(path), text.contains("@import") else { return [] }
        return text.matches(of: #/@import\s+(\w+)/#).map { String($0.1) }
    }

    /// A framework for Objective-C can be a folder of headers without a module map, and then only `#import` finds it. This writes a
    /// map for each one that the file, or a header it may read, names with `@import`.
    private func headerModules(_ source: SourceFile, _ target: BuildTarget) throws -> [String] {
        let names = Set(moduleImports(source.path)).union(target.package == nil ? projectModuleImports(target) : Set(target.headers.map(\.path).flatMap(moduleImports)))
        return try names.sorted().compactMap { name in
            if let known = headerModuleMaps[name] { return known }
            let folders = toolchain.headerSearchPaths
            let hasMap = folders.contains { folder in
                Files.exists(folder.appending(path: name + "/module.modulemap"))
                    || readText(folder.appending(path: "module.modulemap"))?.contains(try! Regex("(?m)^\\s*(?:framework\\s+)?module\\s+\(name)\\b")) == true
            }
            var flag: String?
            if !hasMap, let header = folders.map({ $0.appending(path: "\(name)/\(name).h") }).first(where: Files.exists) {
                flag = "-fmodule-map-file=" + (try write("module \(name) [system] {\n  header \"\(header)\"\n  export *\n}\n",
                                                         locations.intermediates.appending(path: "HeaderModules/\(name).modulemap")))
            }
            headerModuleMaps[name] = .some(flag)
            return flag
        }
    }

    private func planClang(_ source: SourceFile, _ target: BuildTarget, _ layout: Layout, host: Bool,
                           flags: [String], inputs: [String]) throws -> String {
        let settings = target.settings
        let type = source.path.pathExtension
        let isObjC = type == "m" || type == "mm"
        let isCxx = ["mm", "cc", "cpp", "cxx", "c++"].contains(type)
        let base = layout.intermediates.appending(
            path: "Clang/\(source.path.lastPathComponent)-\(stableHash(Data(source.path.utf8)).prefix(6))")
        var arguments = [isCxx ? toolchain.clangxx : toolchain.clang, "-c", source.path, "-o", base + ".o",
                         "-MMD", "-MF", base + ".d", "-fPIC", "-g"]
        if !host, !toolchain.targetTriple.isEmpty { arguments += ["-target", toolchain.targetTriple] }
        let level = settings.string("GCC_OPTIMIZATION_LEVEL")
        arguments.append("-O" + (level.isEmpty ? "s" : level))
        let standard = settings.string(isCxx ? "CLANG_CXX_LANGUAGE_STANDARD" : "GCC_C_LANGUAGE_STANDARD")
        if !standard.isEmpty, standard != "compiler-default" {
            arguments.append("-std=" + standard)
            // Plain C hides strdup, arc4random and the like in Linux's headers, never in Apple's.
            if !host, !isCxx, !standard.hasPrefix("gnu") { arguments.append("-D_DEFAULT_SOURCE") }
        }
        if isObjC {
            if !host { arguments += Self.platformMacros }
            arguments += toolchain.objcFlags
            if settings.bool("CLANG_ENABLE_OBJC_ARC") { arguments.append("-fobjc-arc") }
            if settings.bool("CLANG_ENABLE_OBJC_WEAK") { arguments.append("-fobjc-weak") }
            // Without the compiler that knows Objective-C, these files are C and C++ with blocks, such as an audio unit's signal
            // processing. They get the headers of Apple's kernel, and Dispatch as Linux has it: its queues are no objects.
            if !host { arguments += (toolchain.modulePathsWhenImported["Darwin"] ?? []).map { "-I" + $0 } }
            if !host, !toolchain.objcInterop {
                arguments += ["-I" + toolchain.swiftc.deletingLastPathComponent.deletingLastPathComponent.appending(path: "lib/swift"), "-DOS_OBJECT_USE_OBJC=0"]
            }
            // Clang reads the changed text in place of the file, so paths, lines and what it includes stay the same.
            if !host, let text = readText(source.path), let changed = SelectorComparison.rewrite(text) {
                let copy = try write(changed, base + "." + type)
                let entry = "{\"type\": \"file\", \"name\": \(ToolSteps.jsonString(source.path)), \"external-contents\": \(ToolSteps.jsonString(copy))}"
                arguments += ["-ivfsoverlay", try write("{\"version\": 0, \"use-external-names\": \"false\", \"roots\": [\(entry)]}\n", base + ".yaml")]
            }
        }
        // As with Apple's compiler, C++ has modules only when it is told so.
        if isObjC, settings.bool("CLANG_ENABLE_MODULES"),
           !isCxx || (settings.list("OTHER_CPLUSPLUSFLAGS") + settings.list("OTHER_CFLAGS")).contains("-fcxx-modules") {
            arguments += ["-fmodules", "-fmodule-name=" + target.moduleName,
                          "-fmodules-cache-path=" + locations.intermediates.appending(path: "ModuleCache")]
        }
        // Realm's database asks for Apple's systems everywhere, also in the part that is plain C++. This header makes it one.
        let realm = !host && isCxx && toolchain.objcInterop
            && ["realm-core", "realm-cocoa", "realm-swift"].contains(target.package?.identity.lowercased() ?? "")
        if realm { arguments.insert(contentsOf: ["-include", "SIMAppleCxx.h"], at: 1) }
        let prefix = settings.string("GCC_PREFIX_HEADER")
        if !prefix.isEmpty { arguments += ["-include", absolute(prefix, relativeTo: settings.string("SRCROOT"))] }
        // Without -fmodules a module map only gets in the way: Clang refuses headers that abseil includes inside a namespace.
        arguments += arguments.contains("-fmodules") ? flags : flags.filter { !$0.hasPrefix("-fmodule-map-file=") }
        if !host, arguments.contains("-fmodules") { arguments += try headerModules(source, target) }
        if !host { arguments += toolchain.clangFlags }
        // C++ next to Objective-C++ is written for Apple's systems, and has to agree with it on what it calls. SIMFoundation.h defines
        // __APPLE__ for Objective-C++. The version lets such code use all of the C++ library.
        if realm {
            arguments += ["-fblocks", "-D__ENVIRONMENT_IPHONE_OS_VERSION_MIN_REQUIRED__=180000"]
            // It reads two variables inside of NSRegularExpression.
            if source.path.hasSuffix("/RLMBSON.mm") { arguments.append("-DSIM_REGULAR_EXPRESSION_IVARS=1") }
        } else if !host, isCxx, toolchain.objcInterop, target.sources.contains(where: { $0.path.pathExtension == "mm" }) {
            arguments += [type == "mm" ? "-DSIM_APPLE_CXX=1" : "-D__APPLE__=1", "-fblocks", "-D__ENVIRONMENT_IPHONE_OS_VERSION_MIN_REQUIRED__=180000",
                          "-DGPR_ABSEIL_SYNC=1"] // gRPC is built for Linux, and its locks have another size there than on Apple's systems.
        }
        if !host, type == "mm", toolchain.objcInterop, !hasPlainCxx { arguments.append("-DSIM_APPLE_INT64=1") } // see bits/stdint-uintn.h
        // The C++ library of Apple's systems brings the functions of math.h along with nearly every header.
        // Apple's C++ library brings uint32_t along with most of its headers, and libraries such as GEOS forget to ask for it.
        if !host, isCxx { arguments += ["-include", "cstdint"] }
        if !host, isCxx, !toolchain.objcInterop, target.sources.contains(where: { $0.path.pathExtension == "mm" }) { arguments += ["-include", "cmath"] }
        // abseil itself is built for Linux, but the C++ above expects this destructor outside of the header, as on Apple's systems.
        if isCxx, toolchain.objcInterop, source.path.hasSuffix("/absl/synchronization/mutex.cc") { arguments.append("-DABSL_BUILD_DLL=1") }
        // CocoaPods turned this off for apps from before iOS 6. Queues are always objects here, and the other frameworks' headers rely on it.
        arguments += settings.list("OTHER_CFLAGS").filter { !["-ObjC", "$(inherited)", "-DOS_OBJECT_USE_OBJC=0"].contains($0) }
        if isCxx { arguments += settings.list("OTHER_CPLUSPLUSFLAGS").filter { !settings.list("OTHER_CFLAGS").contains($0) } }
        arguments += source.flags.filter { $0 != "-DOS_OBJECT_USE_OBJC=0" }
        add("Compile \(source.path.lastPathComponent)", arguments, inputs: [source.path] + inputs, outputs: [base + ".o"],
            dependencyFile: base + ".d")
        return base + ".o"
    }

    // MARK: Linking

    /// Counting references to blocks and catching exceptions needs the runtime of Objective-C, which UIKit runs on here in any case.
    private func objcRuntime(for sources: [SourceFile]) -> [String] {
        guard !toolchain.objcInterop, sources.contains(where: { ["m", "mm"].contains($0.path.pathExtension) }),
              let folder = toolchain.runtimeLibraryPaths.first(where: { Files.exists($0.appending(path: "libobjc.so.4.6")) }) else { return [] }
        return ["-L" + folder, "-l:libobjc.so.4.6"]
    }

    private func linkFlags(_ target: BuildTarget) -> [String] {
        var result: [String] = []
        var words = target.settings.list("OTHER_LDFLAGS")[...]
        while let word = words.popFirst() {
            switch word {
            // Which framework to link is recorded in the module that was imported.
            case "-framework", "-weak_framework", "-force_load", "-weak-lx", "-Xlinker": _ = words.popFirst()
            default: if word.hasPrefix("-l") || LinuxLibrary.isPlace(word) { result.append(word) }
            }
        }
        for name in target.systemFrameworks where name.hasPrefix("lib") { result.append("-l" + name.dropFirst(3)) }
        // glibc has most of these itself.
        let builtIn: Set<String> = ["-lc++", "-lobjc", "-lSystem", "-lc", "-lresolv", "-liconv", "-lstdc++"]
        // These are linked as dependencies.
        let built = Set(target.dependencies.compactMap { graph.targets[$0.id] }.flatMap { $0.kind == .binary ? [$0.name + ".a", "lib\($0.name).a"] : [$0.settings.string("FULL_PRODUCT_NAME")] })
        return result.filter { flag in
            // Swift's own parts, such as libswiftCoreGraphics, come with the modules
            !builtIn.contains(flag) && !flag.hasPrefix("-lswift") && !built.contains("lib\(flag.dropFirst(2)).a") && !built.contains("lib\(flag.dropFirst(2)).dylib")
        }
    }

    private func hostApps(of target: BuildTarget) -> [Key] {
        let apps = target.dependencies.map(\.id).filter { graph.targets[$0]?.kind == .application }
        // UI tests can name another one than the first that they depend on.
        let named = target.kind == .uiTestBundle ? graph.testedApp(of: target)?.id : nil
        return ([named].compactMap { $0 } + apps.filter { $0 != named }).map { Key(id: $0, host: false) }
    }

    /// What an app's main function is called when its tests are built. They are in the same program and have a main of their own.
    private func mainFunction(of target: BuildTarget) -> String? {
        guard options.runsTests, target.kind == .application else { return nil }
        let marks = ["@main", "@UIApplicationMain", "@NSApplicationMain"]
        let paths = target.sources.map { target.settings.expand($0.path) }.filter { $0.hasSuffix(".swift") }
        guard paths.contains(where: { path in
            path.lastPathComponent == "main.swift" || notes.isTrue("starts the app", about: path) { text in marks.contains { text.contains($0) } }
        }) else { return nil }
        return "simbuild_\(target.moduleName)_main"
    }
    /// The source of the app that shows an extension for the share sheet, if that is what is built. It is compiled into the extension.
    private func extensionHost(_ target: BuildTarget) -> String? {
        guard target.kind == .appExtension, roots.contains(target.id), InfoPlistSpec(target: target).isForSharing else { return nil }
        return toolchain.moduleSearchPaths.lazy.map { $0.appending(path: "shadow/ExtensionHost.swift") }.first(where: Files.exists)
    }
    /// The same of the app that unit tests run in, if the project says that they do.
    private func hostFunction(of target: BuildTarget) -> String? {
        guard target.kind == .unitTestBundle, !target.settings.string("TEST_HOST").isEmpty,
              simulatorModules.contains(where: { $0.contains("/XCTestAdditions.swiftmodule") }) else { return nil }
        return hostApps(of: target).first.flatMap { graph.targets[$0.id] }.flatMap(mainFunction)
    }

    private func planLink(_ target: BuildTarget, _ key: Key, _ layout: Layout, objects: [String], usesCxx: Bool) throws {
        let settings = target.settings
        var links = linkClosure(of: key)
        let isTestProgram = options.runsTests && target.kind.isTest
        // Unit tests of an app use its code, so the app goes into the program too. UI tests start the app.
        for host in isTestProgram && target.kind == .unitTestBundle ? hostApps(of: target) : [] {
            links.statics.append(host)
            let more = linkClosure(of: host)
            links.statics += more.statics.filter { !links.statics.contains($0) }
            links.libraries += more.libraries.filter { !links.libraries.contains($0) }
        }
        // Importing a framework links it, even if the project does not list it. It is among the dependencies of something listed.
        let unlisted = closure(of: key).filter { dependency in
            dependency.host == key.host && [.framework, .staticFramework].contains(graph.targets[dependency.id]?.kind) && !links.statics.contains(dependency) && !links.libraries.contains(dependency)
        }
        if !unlisted.isEmpty {
            let texts = ([key] + links.statics).flatMap { graph.targets[$0.id]?.sources ?? [] }.compactMap { readText(settings.expand($0.path)) }
            for dependency in unlisted {
                guard let framework = graph.targets[dependency.id], texts.contains(where: { ImportReport.imports(framework.moduleName, $0) }) else { continue }
                if framework.kind == .framework { links.libraries.append(dependency) } else { links.statics.append(dependency) }
            }
        }
        var allLibraries = links.libraries
        // A library's own libraries have to be found at run time too.
        for library in links.libraries {
            for next in closure(of: library) where graph.targets[next.id]?.kind.isDynamicCode == true && !allLibraries.contains(next) {
                allLibraries.append(next)
            }
        }
        // A package that a framework of the app contains is used from there. A second copy would have classes of the same names.
        var contained: Set<Key> = []
        for library in allLibraries {
            let inside = linkClosure(of: library).statics.filter { links.statics.contains($0) }
            guard !inside.isEmpty else { continue }
            contained.formUnion(inside)
            if !links.libraries.contains(library) { links.libraries.append(library) }
        }
        var allObjects = objects
        var flags: [String] = linkFlags(target)
        var needsCxx = usesCxx, made: [String] = [], last: [String] = []
        for dependency in links.statics {
            guard let product = outputs[dependency] else { continue }
            if !contained.contains(dependency) { allObjects += product.objects }
            flags += product.linkFlags
            made += product.linkInputs + product.lastLibraries
            last += product.lastLibraries
            needsCxx = needsCxx || product.usesCxx
        }
        for library in target.prebuiltLibraries {
            diagnostics.warn("\(target.id) links a prebuilt library that cannot run on Linux", path: library)
        }
        // Extensions and tests are loaded by a host process, so they are libraries here. Widgets show themselves: see WidgetKit in frameworks/README.md.
        // One for the share sheet gets a small app around it when it's what is built.
        let isLibrary = target.kind.isDynamicCode || (target.kind.isTest && !isTestProgram) || (target.kind == .appExtension && !InfoPlistSpec(target: target).isForWidgets && extensionHost(target) == nil)
        var arguments = ["-o", layout.binary, "-g"]
        if isLibrary { arguments += ["-emit-library", "-Xlinker", "-soname=" + settings.string("EXECUTABLE_NAME")] }
        if isTestProgram {
            // The app has a main function as well. The first one is used, and the tests' objects come first.
            arguments += ["-lXCTest", "-lTesting", "-Xlinker", "--allow-multiple-definition"]
            // Packages look up what their test support has by name, as in Apple's test bundles. Only Swift's names, so that no C library of an app
            // takes the place of the system's.
            arguments += ["-Xlinker", "--export-dynamic-symbol=$s*"]
        } else if target.kind.isTest { arguments += ["-Xlinker", "--unresolved-symbols=ignore-all"] }
        if !key.host, let name = mainFunction(of: target) { arguments += ["-Xlinker", "--defsym=main=\(name)"] }
        // The compiler gives a class its short name only within the library that has the class. Library and app may have one each of the same name.
        for dependency in links.statics + allLibraries.flatMap({ [$0] + linkClosure(of: $0).statics }) where !key.host { allObjects += (outputs[dependency]?.classNames ?? []).filter { !allObjects.contains($0) } }
        var inputs = allObjects + made
        var searched: Set<String> = []
        for dependency in allLibraries {
            guard let product = outputs[dependency], let library = product.library else { continue }
            // Through the linker flag, so that the Swift driver does not search the library for more flags.
            if links.libraries.contains(dependency) { arguments += ["-Xlinker", library] }
            inputs.append(library)
            let folder = product.frameworkName.map { "/" + $0 } ?? ""
            for path in ["$ORIGIN/Frameworks\(folder)", "$ORIGIN/..\(folder)", "$ORIGIN/../../Frameworks\(folder)", library.deletingLastPathComponent]
            where searched.insert(path).inserted {
                arguments += ["-Xlinker", "-rpath", "-Xlinker", path]
            }
        }
        if !key.host {
            if !toolchain.targetTriple.isEmpty { arguments += ["-target", toolchain.targetTriple] }
            arguments += toolchain.linkFlags
            for path in toolchain.librarySearchPaths { arguments += ["-L", path, "-Xlinker", "-rpath", "-Xlinker", path] }
            // Apple's linker finds these in libSystem. Swift's objects ask for them by themselves, but an app in Objective-C has none.
            if toolchain.objcInterop { arguments += ["-ldispatch", "-lm"] }
        }
        for place in Set(flags.filter(LinuxLibrary.isPlace)).sorted() { arguments += ["-Xlinker", "-rpath", "-Xlinker", String(place.dropFirst(2))] }
        // A module can name a library that a framework here already holds. Apple's linker shrugs when it can't find one; ours has to find it.
        flags += allLibraries.flatMap { linkClosure(of: $0).statics }.flatMap { outputs[$0]?.linkFlags.filter { $0.hasPrefix("-L") } ?? [] }
        var seen: Set<String> = []
        arguments += flags.filter { seen.insert($0).inserted }
        if needsCxx { arguments.append("-lstdc++") }
        arguments += last.flatMap { ["-Xlinker", $0] }
        let objectList = try responseFile(allObjects, layout.intermediates.appending(path: "link-objects.rsp"))
        let argumentFile = try responseFile(arguments, layout.intermediates.appending(path: "link-arguments.rsp"))
        add("Link \(target.name)" + (key.host ? " (for the build)" : ""),
            tool("link", ["--", key.host ? toolchain.hostSwiftc : toolchain.swiftc, "@" + argumentFile, "@" + objectList]),
            inputs: inputs + [objectList, argumentFile], outputs: [layout.binary])
    }

    /// A library that a package only offers compiled. Linux can use it after conversion, if it is a static one for Intel simulators.
    private func planBinary(_ target: BuildTarget, _ layout: Layout, host: Bool) throws -> Output {
        var output = Output()
        if toolchain.modulePathsWhenImported[target.name] != nil { return output }  // The toolchain has a stand-in.
        let path = target.prebuiltLibraries.first ?? target.name
        if !host, let own = OwnLibrary(at: path) {
            output.clangFlags = own.clangFlags
            output.interface = own.moduleMap.map { [$0] } ?? []
            output.linkFlags = ["-L" + path] + own.archives  // Its module map may name the library too
            output.linkInputs = own.archives
            return output
        }
        do {
            guard !host, let path = target.prebuiltLibraries.first else { throw SimBuildError("it has not been downloaded") }
            #if !arch(x86_64)
            throw SimBuildError("compiled libraries only work on Intel and AMD processors")
            #endif
            guard !toolchain.compiledLibrarySupport.isEmpty else { throw SimBuildError("the toolchain file names no \"compiledLibrarySupport\"") }
            let library = try BinaryLibrary.find(in: path)
            try library.check()
            let archive = layout.intermediates.appending(path: "lib\(target.name).a"), missing = BinaryLibrary.missingLibrary(for: archive)
            add("Convert \(target.name)", tool("convert-library", [library.archive, archive, toolchain.compiledLibrarySupport, toolchain.clang, toolchain.archiver]),
                inputs: [library.archive, toolchain.compiledLibrarySupport], outputs: [archive, missing])
            output.clangFlags = library.clangFlags
            output.interface = library.moduleMap.map { [$0] } ?? []
            output.linkFlags = [archive, "-ldispatch"]
            output.linkInputs = [archive]
            output.lastLibraries = [missing]
            output.completion = [archive, missing]
        } catch let error as SimBuildError {
            diagnostics.warn("'\(target.name)' is only available compiled and needs a stand-in: \(error)", path: path)
        }
        return output
    }

    // MARK: Resources, copying and scripts

    /// All of a target's shaders become one library, because they may call each other's functions.
    private func planShaders(_ shaders: [String], of target: BuildTarget, into folder: String) -> String {
        let settings = target.settings, output = folder.appending(path: "default.metallib")
        let options = searchFolders("MTL_HEADER_SEARCH_PATHS", settings).flatMap { ["-I", $0] } + settings.list("MTL_PREPROCESSOR_DEFINITIONS").flatMap { ["-D", $0] }
            + (settings.list("MTL_COMPILER_FLAGS").contains("-fcikernel") ? ["-fcikernel"] : [])  // Core Image's kernels ask for it with #if
        // Shaders and the app's own code often share headers.
        let headers = target.headers.map { settings.expand($0.path) }.filter(Files.exists)
        add("Compile Metal shaders of \(target.name)", toolchain.metalCompiler + options + ["-o", output] + shaders,
            inputs: shaders + headers + toolchain.metalCompiler.filter { $0.hasPrefix("/") && Files.exists($0) }, outputs: [output])
        return output
    }

    private func planCopy(_ source: String, to destination: String, _ layout: Layout, inputs: [String]) -> String {
        let stamp = layout.intermediates.appending(
            path: "Copy/\(destination.lastPathComponent)-\(stableHash(Data(destination.utf8)).prefix(8)).stamp")
        let files = Files.isDirectory(source) ? Files.allFiles(source) : (inputs.isEmpty ? [source] : [])
        add("Copy \(source.lastPathComponent)", tool("copy", ["--stamp", stamp, source, destination]),
            inputs: files + inputs, outputs: [stamp])
        return stamp
    }

    private func planCopyPhases(_ target: BuildTarget, _ layout: Layout) -> [String] {
        var stamps: [String] = []
        for phase in target.copyPhases {
            let destination = standardize(target.settings.expand(phase.destination))
            for item in phase.items {
                switch item {
                case .file(let raw):
                    let path = target.settings.expand(raw)
                    guard Files.exists(path) else {
                        diagnostics.warn("\(target.id): file to copy is missing", path: path)
                        continue
                    }
                    stamps.append(planCopy(path, to: destination.appending(path: path.lastPathComponent), layout, inputs: []))
                case .product(let id):
                    let key = Key(id: id, host: false)
                    guard let product = graph.targets[id], let output = outputs[key], !output.completion.isEmpty else { continue }
                    let path = product.settings.string("TARGET_BUILD_DIR").appending(path: product.settings.string("FULL_PRODUCT_NAME"))
                    stamps.append(planCopy(path, to: destination.appending(path: path.lastPathComponent), layout,
                                           inputs: output.completion))
                }
            }
        }
        return stamps
    }

    private func planResources(_ target: BuildTarget, _ layout: Layout, models: [String], into folder: String, infoPlist: Bool) throws -> [String] {
        var stamps: [String] = []
        let settings = target.settings
        var copies: [ResourceCopy] = []
        var inputs: [String] = []
        var used: [String: String] = [:]
        var catalogs: [String] = []
        for path in models + target.resources.filter({ !$0.verbatim }).map({ settings.expand($0.path) }) where ["mlmodel", "mlpackage"].contains(path.pathExtension) {
            let file = MachineLearningModel.file(path)
            guard Files.exists(file) else { diagnostics.warn("\(target.id): the Core ML model is missing", path: file); continue }
            for copy in MachineLearningModel.copies(path) {
                copies.append(ResourceCopy(source: copy.source, destination: folder.appending(path: copy.destination)))
                inputs.append(copy.source)
            }
        }
        for path in models where path.pathExtension.hasPrefix("xcdatamodel") {
            let name = DataModel.resourceName(path)
            let stamp = layout.intermediates.appending(path: "Models/\(name).stamp")
            add("Compile \(path.lastPathComponent)",
                tool("data-model", ["--module", target.moduleName, "--output", folder.appending(path: name), "--stamp", stamp, path]),
                inputs: Files.allFiles(path), outputs: [stamp])
            stamps.append(stamp)
        }
        for path in models + target.resources.filter({ !$0.verbatim }).map({ settings.expand($0.path) }) where path.pathExtension == "xcmappingmodel" {
            let output = folder.appending(path: MappingModel.resourceName(path))
            add("Compile \(path.lastPathComponent)", tool("mapping-model", ["--module", target.moduleName, "--output", output, path]), inputs: Files.allFiles(path), outputs: [output])
            stamps.append(output)
        }
        let made = Set(target.scripts.filter { scriptRuns($0, settings) }.flatMap { $0.outputPaths(settings) })
        for resource in target.resources {
            let path = settings.expand(resource.path)
            guard Files.exists(path) || claimedOutputs.contains(path) || made.contains(path) else {
                diagnostics.warn("\(target.id): resource is missing", path: path)
                continue
            }
            largeFiles.look(at: path)
            let type = path.pathExtension
            if type == "mlmodel" || type == "mlpackage" || type == "xcmappingmodel", !resource.verbatim { continue }
            if type == "xcassets" || type == "icon", !resource.verbatim {
                catalogs.append(path)
                continue
            }
            if type == "xcstrings", !resource.verbatim {
                let stamp = layout.intermediates.appending(path: "Strings/\(path.lastPathComponent).stamp")
                add("Compile \(path.lastPathComponent)", tool("strings", ["--stamp", stamp, "--output", folder] + (toolchain.pluralStrings ? [] : ["--no-plurals"]) + [path]),
                    inputs: [path], outputs: [stamp])
                stamps.append(stamp)
                continue
            }
            var destination = path.lastPathComponent
            if type == "stringsdict", !toolchain.pluralStrings { destination = destination.deletingPathExtension + ".plurals" }
            if type == "storyboard" || type == "xib", !resource.verbatim {
                let name = path.lastPathComponent.deletingPathExtension
                destination = type == "xib" ? name + ".nib" : name + ".storyboardc/storyboard.json"
                if let region = resource.region { destination = "\(region).lproj/\(destination)" }
                if let other = used.updateValue(path, forKey: destination), other != path {
                    diagnostics.warn("\(target.id): two files are named \(name).\(type); using \(other)", path: path)
                    used[destination] = other
                    continue
                }
                let output = folder.appending(path: destination)
                add("Compile \(path.lastPathComponent)", tool("nib", ["--module", target.moduleName, "--output", output, path]),
                    inputs: [path], outputs: [output])
                stamps.append(output)
                continue
            }
            if let region = resource.region, !resource.verbatim { destination = "\(region).lproj/\(destination)" }
            if let other = used[destination], other != path {
                diagnostics.warn("\(target.id): two resources are named \(destination); using \(other)", path: path)
                continue
            }
            used[destination] = path
            copies.append(ResourceCopy(source: path, destination: folder.appending(path: destination)))
            inputs += Files.isDirectory(path) ? Files.allFiles(path) : [path]
        }
        if !catalogs.isEmpty {
            func name(_ setting: String) -> String? {
                let value = settings.string(setting)
                return value.isEmpty ? nil : value
            }
            let spec = try write(jsonText(AssetSpec(
                catalogs: catalogs, appIcon: name("ASSETCATALOG_COMPILER_APPICON_NAME"),
                accentColor: name("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME"))) + "\n",
                layout.intermediates.appending(path: "assets.json"))
            let index = folder.appending(path: "Assets.simassets/index.json")
            add("Compile asset catalogs for \(target.name)", tool("assets", ["--spec", spec, "--output", index.deletingLastPathComponent]),
                inputs: catalogs.flatMap(Files.allFiles) + [spec], outputs: [index])
            stamps.append(index)
        }
        if !copies.isEmpty {
            let list = try write(jsonText(copies) + "\n", layout.intermediates.appending(path: "resources.json"))
            let stamp = layout.intermediates.appending(path: "resources.stamp")
            add("Copy \(copies.count) resources for \(target.name)",
                tool("copy-resources", ["--list", list, "--stamp", stamp]), inputs: inputs + [list], outputs: [stamp])
            copiedFiles[stamp] = Set(inputs)
            stamps.append(stamp)
        }
        if infoPlist {
            let spec = InfoPlistSpec(target: target, catalogs: catalogs)
            let specPath = try write(jsonText(spec) + "\n", layout.intermediates.appending(path: "info-plist.json"))
            let destination = folder.appending(path: "Info.plist")
            if let missing = spec.missing {
                diagnostics.warn("\(target.id): Info.plist file is missing, so the app gets one with the usual keys. Xcode would stop here", path: missing)
            }
            add("Process Info.plist for \(target.name)", tool("info-plist", ["--spec", specPath, "--output", destination]),
                inputs: [specPath] + (spec.source.map { Files.exists($0) ? [$0] : [] } ?? []), outputs: [destination])
            stamps.append(destination)
            if let spec = InfoPlistSpec(entitlementsOf: target), let source = spec.source {
                let specPath = try write(jsonText(spec) + "\n", layout.intermediates.appending(path: "entitlements.json"))
                let destination = folder.appending(path: "archived-expanded-entitlements.xcent")
                add("Process entitlements for \(target.name)", tool("info-plist", ["--spec", specPath, "--output", destination]), inputs: [specPath, source], outputs: [destination])
                stamps.append(destination)
            }
        }
        return stamps
    }

    /// Asks a package target's build tool plugins what to run, and adds the files that this makes to the target.
    private func planPlugins(_ target: BuildTarget, _ layout: Layout) throws -> [String] {
        // Code that both the app and a program for the build use gets its files once.
        if let known = pluginStamps[target.id] { return known }
        guard !target.plugins.isEmpty else { return [] }
        // Plugins see an app's target as one of a package in the project's folder. Those made for both mostly do the same there.
        let package = target.package.flatMap { graph.packages[$0.identity] } ?? PackageSummary(
            identity: target.container.lastPathComponent.deletingPathExtension.lowercased(), name: target.container.lastPathComponent.deletingPathExtension,
            directory: target.settings.string("SRCROOT"), toolsVersion: "5.9", targets: [target.id])
        let runner = PluginRunner(compiler: toolchain.hostSwiftc, folder: locations.intermediates.appending(path: "Plugins"))
        var stamps: [String] = []
        for plugin in target.plugins.compactMap({ graph.plugins[$0] }) {
            let base = layout.derived.appending(path: "Plugins/" + plugin.name), work = base.appending(path: "outputs")
            var tools: [String: String] = [:]
            let answer: (commands: [PluginCommand], messages: [PluginMessage])
            do {
                for tool in plugin.tools {
                    guard let program = graph.targets[tool.target] else { continue }
                    tools[tool.name] = program.kind == .binary ? try BuildToolProgram.path(of: program, named: tool.name, toolchain: toolchain)
                        : self.layout(program, host: true).binary
                }
                try FileManager.default.createDirectory(atPath: work, withIntermediateDirectories: true)
                guard let message = PluginInput.message(for: target, in: package, graph: graph, workFolder: work, tools: tools,
                                                        toolFolders: [toolchain.hostSwiftc.deletingLastPathComponent, "/usr/bin"].filter { $0.hasPrefix("/") }) else { continue }
                answer = try runner.run(try runner.compile(plugin), message: message, directory: package.directory)
            } catch {
                diagnostics.warn("\(target.package == nil ? "" : "package ")target '\(target.name)' uses a build tool plugin, which is not run: \(plugin.name): \(error)", path: package.directory)
                continue
            }
            for message in answer.messages {
                let text = "\(target.id): \(plugin.name): \(message.text)"
                switch message.severity {
                case "error": diagnostics.error(text)
                case "warning": diagnostics.warn(text)
                default: diagnostics.add(.note, text)
                }
            }
            for (index, command) in answer.commands.enumerated() {
                let directory = command.directory ?? package.directory
                let words = [command.executable] + command.arguments
                if let folder = command.outputFolder {
                    // These run before the build is planned, because nobody knows what they make.
                    let environment = command.environment.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
                    let result = try runProcess(environment + words, directory: directory)
                    if result.status != 0 {
                        let reason = (result.errors + result.output).trimmed
                        diagnostics.error("\(target.id): \(plugin.name): \(command.name ?? command.executable.lastPathComponent) failed: \(reason)")
                    }
                    addMade(Files.walk(folder).map { folder.appending(path: $0) }, to: target)
                    continue
                }
                let file = base.appending(path: "command-\(index)")
                let script = try write("exec " + words.map(shellQuote).joined(separator: " ") + "\n", file + ".sh")
                let spec = try write(jsonText(ScriptSpec(shell: "/bin/sh", script: script, directory: directory,
                                                         environment: command.environment, outputs: command.outputs)) + "\n", file + ".json")
                // SwiftPM doesn't start a program again only because it was built again; its answer could be another one, though.
                add("\(command.name ?? "Run \(command.executable.lastPathComponent)") for \(target.name)",
                    tool("run-script", ["--spec", spec, "--stamp", file + ".stamp"]),
                    inputs: command.inputs + (Files.exists(command.executable) || claimedOutputs.contains(command.executable) ? [command.executable] : []) + [script, spec],
                    outputs: [file + ".stamp"] + command.outputs)
                stamps.append(file + ".stamp")
                addMade(command.outputs, to: target)
            }
        }
        pluginStamps[target.id] = stamps
        return stamps
    }

    private func scriptEnvironment(_ settings: SettingsScope) -> [String: String] {
        var environment: [String: String] = [:]
        for name in settings.names where !name.contains("[") { environment[name] = settings.string(name) }
        return environment
    }

    private func metalTools() throws -> [String]? { toolchain.metalCompiler.isEmpty ? nil : try [options.tool, "tool", "xcrun", jsonText(toolchain.metalCompiler), "--"] }

    /// Gives files to the scripts that the project has for them. What a script makes can be the input of another rule.
    private func planBuildRules(_ target: BuildTarget, _ layout: Layout) throws -> [String] {
        guard !target.buildRules.isEmpty, options.scripts != .none else { return [] }
        let settings = target.settings, root = settings.string("SRCROOT")
        var rules = target.buildRules
        for (index, rule) in rules.enumerated().reversed() {
            let macTools = MacTools.used(in: rule.script, settings: settings)
            guard options.scripts == .auto, !macTools.isEmpty || rule.outputs.isEmpty else { continue }
            diagnostics.warn("\(target.id): the build rule for \(rule.name) was not run; "
                + (macTools.isEmpty ? "it does not say what it produces" : "it uses \(macTools.joined(separator: ", "))"))
            rules.remove(at: index)
        }
        var waiting: [String] = [], stamps: [String] = [], known: Set<String> = []
        func takes(_ path: String) -> Bool {
            guard rules.contains(where: { $0.matches(path) }) else { return false }
            if known.insert(path).inserted { waiting.append(path) }
            return true
        }
        target.sources.removeAll { takes(settings.expand($0.path)) }
        target.resources.removeAll { takes(settings.expand($0.path)) }
        let environment = waiting.isEmpty ? [:] : scriptEnvironment(settings)
        while !waiting.isEmpty {
            let path = waiting.removeFirst()
            guard let rule = rules.first(where: { $0.matches(path) }) else { continue }
            let outputs = rule.outputs(for: path, settings), base = layout.intermediates.appending(path: "Rules/\(path.lastPathComponent)-\(stableHash(Data(path.utf8)).prefix(8))")
            let script = try write(MetalTools.findable(rule.script) + "\n", base + ".sh")
            let inputs = rule.inputs.map { absolute(settings.expand($0), relativeTo: root) }
            var own = environment.merging(BuildRule.environment(for: path)) { $1 }
            own["SCRIPT_INPUT_FILE_COUNT"] = String(inputs.count)
            own["SCRIPT_OUTPUT_FILE_COUNT"] = String(outputs.count)
            for (number, path) in inputs.enumerated() { own["SCRIPT_INPUT_FILE_\(number)"] = path }
            for (number, path) in outputs.enumerated() { own["SCRIPT_OUTPUT_FILE_\(number)"] = path }
            let spec = try write(jsonText(ScriptSpec(shell: "/bin/sh", script: script, directory: root, environment: own, outputs: outputs, metal: metalTools())) + "\n", base + ".json")
            add("Process \(path.lastPathComponent) for \(target.name)", tool("run-script", ["--spec", spec, "--stamp", base + ".stamp"]),
                inputs: [path] + inputs.filter { Files.exists($0) || claimedOutputs.contains($0) } + [script, spec], outputs: [base + ".stamp"] + outputs)
            stamps.append(base + ".stamp")
            // A file that the script puts right into the app is where it belongs.
            addMade(outputs.filter { !takes($0) && !(layout.wrapper.map($0.hasPrefix) ?? false) }, to: target)
            for (number, flags) in rule.flags.enumerated() where number < outputs.count && !flags.isEmpty {
                if let index = target.sources.firstIndex(where: { $0.path == outputs[number] }) { target.sources[index].flags = splitWords(flags) }
            }
        }
        return stamps
    }

    private func addMade(_ files: [String], to target: BuildTarget) {
        for path in files {
            switch fileRole(path) {
            case .swift, .clang, .assembly, .metal, .model:
                if !target.sources.contains(where: { $0.path == path }) { target.sources.append(SourceFile(path: path)) }
            case .header: target.headers.append(HeaderFile(path: path, visibility: .project))
            case .resource: if !target.resources.contains(where: { $0.path == path }) { target.resources.append(ResourceFile(path: path)) }
            case .ignored: break
            }
        }
    }

    private func scriptRuns(_ phase: ScriptPhase, _ settings: SettingsScope) -> Bool {
        switch options.scripts {
        case .none: false
        case .auto: MacTools.used(in: phase.script).isEmpty && !phase.outputPaths(settings).isEmpty
        default: true
        }
    }

    private func planScripts(_ target: BuildTarget, _ layout: Layout, beforeSources: Bool, after: [String]) throws -> [String] {
        var stamps: [String] = []
        let settings = target.settings
        for (index, phase) in target.scripts.enumerated() where phase.beforeSources == beforeSources {
            let root = settings.string("SRCROOT")
            let inputs = phase.inputPaths(settings), outputs = phase.outputPaths(settings)
            let macTools = phase.bringsTools ? [] : MacTools.used(in: phase.script, settings: settings)
            switch options.scripts {
            case .none:
                diagnostics.warn("\(target.id): script '\(phase.name)' was not run")
                continue
            case .auto where !macTools.isEmpty:
                diagnostics.warn("\(target.id): script '\(phase.name)' was not run; it uses \(macTools.joined(separator: ", "))")
                continue
            case .auto where outputs.isEmpty:
                diagnostics.warn("\(target.id): script '\(phase.name)' was not run; it does not say what it produces")
                continue
            default: break
            }
            let base = layout.intermediates.appending(path: "Scripts/script-\(index)")
            let script = try write(MetalTools.findable(phase.script) + "\n", base + ".sh")
            var environment = scriptEnvironment(settings)
            environment["SCRIPT_INPUT_FILE_COUNT"] = String(phase.inputs.count)
            environment["SCRIPT_OUTPUT_FILE_COUNT"] = String(phase.outputs.count)
            for (number, path) in ScriptPhase.paths(phase.inputs, [], settings).enumerated() { environment["SCRIPT_INPUT_FILE_\(number)"] = path }
            for (number, path) in ScriptPhase.paths(phase.outputs, [], settings).enumerated() { environment["SCRIPT_OUTPUT_FILE_\(number)"] = path }
            let spec = try write(jsonText(ScriptSpec(shell: phase.shell, script: script, directory: root,
                                                     environment: environment, outputs: outputs, metal: metalTools())) + "\n", base + ".json")
            let stamp = base + ".stamp"
            // A script often comes last in a project though it makes one of the resources. Then the copying waits for it.
            let makesResource = after.contains { !(copiedFiles[$0] ?? []).isDisjoint(with: outputs) }
            add("Run script '\(phase.name)' for \(target.name)", tool("run-script", ["--spec", spec, "--stamp", stamp]),
                inputs: inputs.filter { Files.exists($0) || claimedOutputs.contains($0) } + [script, spec] + (makesResource ? [] : stamps + after),
                outputs: [stamp] + outputs, always: phase.alwaysOutOfDate)
            stamps.append(stamp)
        }
        return stamps
    }
}

extension Files {
    /// Every file below a folder, including those in opaque folders.
    static func allFiles(_ root: String) -> [String] {
        var result: [String] = []
        for name in ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []).sorted() where name != ".DS_Store" {
            let path = root.appending(path: name)
            if isDirectory(path) { result += allFiles(path) } else { result.append(path) }
        }
        return result
    }

    static func subfolders(_ root: String) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []).sorted()
            .filter { !$0.hasPrefix(".") && !isOpaqueDirectory($0) }
            .map { root.appending(path: $0) }.filter(isDirectory).flatMap { [$0] + subfolders($0) }
    }
}

enum MacTools {
    private static let names = ["xcrun", "xcodebuild", "xcode-select", "osascript", "plutil", "PlistBuddy", "codesign",
                                "dsymutil", "lipo", "agvtool", "sips", "ditto", "defaults", "security", "genstrings",
                                "otool", "install_name_tool", "actool", "ibtool", "momc", "open", "brew"]

    /// Looks into the project's own shell scripts that the script starts, too. Names that are also everyday words don't count there.
    static func used(in script: String, settings: SettingsScope) -> [String] {
        var found = used(in: script)
        let root = settings.string("SRCROOT")
        for word in script.replacingOccurrences(of: "\"", with: "").split(whereSeparator: { $0.isWhitespace || $0 == ";" }) {
            let path = settings.expand(String(word)), file = standardize(path.hasPrefix("/") ? path : root.appending(path: path))
            guard file.hasPrefix(root + "/"), !Files.isDirectory(file), let text = try? String(contentsOfFile: file, encoding: .utf8),
                  file.pathExtension == "sh" || (text.hasPrefix("#!") && text.prefix { $0 != "\n" }.contains("sh")) else { continue }
            found += used(in: text).filter { !["open", "defaults", "security", "brew", "ditto"].contains($0) && !found.contains($0) }
        }
        return found
    }

    static func used(in script: String) -> [String] {
        // Comments and messages often mention a tool without running it. Apple's compiler for Metal has a replacement, `MetalTools`.
        let code = script.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("#") && !$0.hasPrefix("echo ") }.joined(separator: "\n")
            .replacing(#/\bxcrun(\s+--?(sdk|toolchain)\s+\S+)*\s+(metal|metallib)\b/#, with: "")
        let words = Set(code.split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") }).map(String.init))
        return names.filter(words.contains)
    }
}
