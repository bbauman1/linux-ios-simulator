import ArgumentParser
import Foundation
import SimBuildCore

@main
struct SimBuild: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "simbuild",
        abstract: "Reads Xcode projects, workspaces and Swift packages on Linux and builds them for the simulator.",
        subcommands: [List.self, Describe.self, Settings.self, Imports.self, SameBuild.self, Plan.self, Build.self, Run.self, Test.self, Tool.self])

    static func main() {
        // The package manager can't read the quoted form that git uses for file names in other alphabets.
        // It removes GIT_CONFIG_COUNT and the like, so this is a file that takes in the user's own.
        if getenv("GIT_CONFIG_GLOBAL") == nil, let home = getenv("HOME").map({ String(cString: $0) }) {
            let xdg = getenv("XDG_CONFIG_HOME").map { String(cString: $0) } ?? home + "/.config"
            let folder = home + "/.cache/tapsim", file = folder + "/gitconfig"
            let text = "[include]\n\tpath = \"\(xdg)/git/config\"\n\tpath = \"\(home)/.gitconfig\"\n[core]\n\tquotePath = false\n"
            if (try? String(contentsOfFile: file, encoding: .utf8)) != text {
                try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
                try? text.write(toFile: file, atomically: true, encoding: .utf8)
            }
            if (try? String(contentsOfFile: file, encoding: .utf8)) == text { setenv("GIT_CONFIG_GLOBAL", file, 1) }
        }
        // The Swift driver starts simbuild in place of swift-autolink-extract, see ToolSteps.link.
        if let tool = ProcessInfo.processInfo.environment[ToolSteps.autolinkVariable] {
            do { Foundation.exit(try ToolSteps.extractAutolink(with: tool, Array(CommandLine.arguments.dropFirst()))) } catch { print(error); Foundation.exit(1) }
        }
        main(nil)
    }
}

struct ProjectOptions: ParsableArguments {
    @Argument(help: "A project, workspace, package, or a folder that holds one.")
    var path = "."

    @Option(name: .shortAndLong, help: "Build configuration. Without it, the one of the scheme, or Debug.")
    var configuration: String?

    @Option(name: .shortAndLong, help: "Folder for everything that is generated.")
    var output = "out"

    @Option(help: "JSON file that says which compilers to use.")
    var toolchain: String?

    @Option(name: .customLong("set"), help: "Override a build setting, as NAME=VALUE.")
    var overrides: [String] = []

    @Flag(name: .customLong("packages"), inversion: .prefixedNo,
          help: "Read Swift packages. This runs their manifests and may download other packages.")
    var packages = true

    @Flag(help: "Resolve packages again even if nothing changed.")
    var updatePackages = false

    func loadOptions() throws -> LoadOptions {
        let current = FileManager.default.currentDirectoryPath
        let root = output.hasPrefix("/") ? output : current + "/" + output
        var settings: [String: String] = [:]
        for item in overrides {
            guard let equals = item.firstIndex(of: "=") else { throw ValidationError("--set needs NAME=VALUE, not '\(item)'") }
            settings[String(item[..<equals])] = String(item[item.index(after: equals)...])
        }
        var options = LoadOptions(
            context: SettingsContext(configuration: configuration ?? "Debug"),
            locations: BuildLocations(root: root),
            toolchain: try toolchain.map(Toolchain.load) ?? Toolchain(),
            overrides: settings, readPackages: packages)
        options.tool = toolPath()
        options.updatePackages = updatePackages
        return options
    }

    func load() throws -> BuildGraph { try Workspace.load(path, options: try loadOptions()) }
}

func report(_ diagnostics: Diagnostics) {
    for diagnostic in diagnostics.all { FileHandle.standardError.write(Data((diagnostic.description + "\n").utf8)) }
}

struct List: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "List targets and schemes.")
    @OptionGroup var project: ProjectOptions

    func run() throws {
        let graph = try project.load()
        report(graph.diagnostics)
        for target in graph.allTargets {
            print("\(target.id)  [\(target.kind.rawValue)]  \(target.sources.count) sources, "
                + "\(target.resources.count) resources, \(target.dependencies.count) dependencies")
        }
        for scheme in graph.schemes { print("scheme \(scheme.name) -> \(scheme.launchTarget ?? "-")") }
    }
}

struct Describe: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Print one target, or all of them, as JSON.")
    @OptionGroup var project: ProjectOptions
    @Option(name: .shortAndLong) var target: String?

    func run() throws {
        let graph = try project.load()
        report(graph.diagnostics)
        let targets = try target.map { [try graph.target(named: $0)] } ?? graph.allTargets
        print(try jsonText(targets.map(TargetDescription.init)))
    }
}

struct Settings: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Print the resolved build settings of a target.")
    @OptionGroup var project: ProjectOptions
    @Option(name: .shortAndLong) var target: String
    @Argument(help: "Only these settings.") var names: [String] = []

    func run() throws {
        let graph = try project.load()
        let scope = try graph.target(named: target).settings
        for name in names.isEmpty ? scope.names : names { print("\(name) = \(scope.string(name))") }
    }
}

struct Imports: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "List the modules a target and its packages import that the project does not contain.")
    @OptionGroup var project: ProjectOptions
    @Option(name: .shortAndLong) var target: [String]
    @Flag(help: "Print JSON with every file and line.") var json = false

    func run() throws {
        let graph = try project.load()
        report(graph.diagnostics)
        let result = try ImportReport.make(graph: graph, roots: try target.map { try graph.target(named: $0).id }, allPlaces: json)
        if json { print(try jsonText(result)) } else {
            for module in result.modules { print("\(module.files)\t\(module.name)\t\(module.targets.count) targets") }
        }
    }
}

struct PlanningOptions: ParsableArguments {
    @OptionGroup var project: ProjectOptions

    @Option(name: .shortAndLong, help: "Target to build. Can be given more than once.")
    var target: [String] = []

    @Option(name: .shortAndLong, help: "Build what this scheme runs.")
    var scheme: String?

    @Option(help: "Which script phases to run: auto, all or none.")
    var scripts = PlanOptions.Scripts.auto

    @Flag(help: "Also build the widgets and other extensions inside an app. The simulator can't start them.")
    var extensions = false

    @Flag(help: "Build the app's widgets instead of the app.")
    var widgets = false

    @Flag(help: "Stay with the toolchain that was given, even if there is Objective-C to build.")
    var keepToolchain = false

    /// Writes plan.json and build.ninja, and returns the folder they are in.
    func makePlan(tests: Bool = false) throws -> (plan: BuildPlan, folder: String, toolchain: Toolchain) {
        var options = try project.loadOptions()
        options.includesTests = tests
        var graph = try Workspace.load(project.path, options: options)
        if !tests, project.configuration == nil, let own = graph.schemes.first(where: { $0.name == scheme })?.configuration, own != "Debug" {
            options.context = SettingsContext(configuration: own)
            graph = try Workspace.load(project.path, options: options)
        }
        if !keepToolchain, let other = try options.toolchain.forObjectiveC(graph: graph, roots: tests ? testTargets(graph) : roots(graph, withApp: true), extensions: extensions) {
            // The packages are read again, because some of them are different for the other compiler.
            options.toolchain = other
            graph = try Workspace.load(project.path, options: options)
        }
        let planner = Planner(graph: graph, load: options, options: PlanOptions(tool: toolPath(), scripts: scripts, runsTests: tests, extensions: extensions))
        var plan: BuildPlan
        do {
            let roots = try tests ? testTargets(graph) : roots(graph)
            plan = try planner.plan(targets: roots)
            if !tests, let app = roots.first { plan.launch = graph.launchSettings(scheme: scheme, target: app) }
        } catch {
            report(graph.diagnostics)
            throw error
        }
        report(graph.diagnostics)
        let folder = options.locations.root
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try (jsonText(plan) + "\n").write(toFile: folder + "/plan.json", atomically: true, encoding: .utf8)
        try plan.ninjaFile().write(toFile: folder + "/build.ninja", atomically: true, encoding: .utf8)
        return (plan, folder, options.toolchain)
    }

    /// UI tests are among them only when simview runs simbuild, because they need a simulator.
    private func testTargets(_ graph: BuildGraph) throws -> [String] {
        let hasSimulator = Test.driver != nil
        var tests: [BuildTarget]
        if !target.isEmpty {
            tests = try target.map { name in
                let found = try graph.target(named: name)
                guard found.kind.isTest else { throw ValidationError("\(found.name) is not a test target") }
                if found.kind == .uiTestBundle, !hasSimulator { throw ValidationError("\(found.name) has UI tests, which need a simulator. Run them with: tapsim test <project>") }
                return found
            }
        } else {
            let path = try Workspace.find(project.path)
            tests = graph.allTargets.filter { ($0.kind == .unitTestBundle || $0.kind == .uiTestBundle) && ($0.package == nil || $0.container == path) }
            if tests.isEmpty { throw ValidationError("there are no test targets") }
            let left = tests.filter { $0.kind == .uiTestBundle && !hasSimulator }
            tests.removeAll { $0.kind == .uiTestBundle && !hasSimulator }
            if tests.isEmpty { throw ValidationError("there are only UI tests, which need a simulator. Run them with: tapsim test <project>") }
            if !left.isEmpty { FileHandle.standardError.write(Data("Leaving out the UI tests in \(left.map(\.name).joined(separator: ", ")). They need a simulator: tapsim test <project>\n".utf8)) }
        }
        // First the apps that UI tests start, which need not be among their dependencies.
        let apps = tests.filter { $0.kind == .uiTestBundle }.compactMap { graph.testedApp(of: $0)?.id }
        var seen: Set<String> = []
        return (apps + tests.map(\.id)).filter { seen.insert($0).inserted }
    }

    /// `withApp` adds the app that widgets belong to. They are built with its compiler, because each of the two Foundations keeps settings
    /// in files of its own, and widgets read what the app has saved.
    private func roots(_ graph: BuildGraph, withApp: Bool = false) throws -> [String] {
        let chosen = try roots(graph, target: target, scheme: scheme)
        guard widgets else { return chosen }
        let own = Set(chosen.flatMap { graph.targets[$0]?.dependencies.map(\.id) ?? [] })
        let all = graph.allTargets.filter { $0.isForWidgets && (own.contains($0.id) || chosen.contains($0.id)) }
        guard !all.isEmpty else { throw ValidationError("this app has no widgets or Live Activities") }
        return [all[0].id] + (withApp ? chosen : [])
    }

    /// What a scheme comes down to, as --target and --configuration. Nothing stands for what is built without any options.
    func withoutScheme() throws -> [String] {
        var options = try project.loadOptions()
        options.readPackages = false
        let graph = try Workspace.load(project.path, options: options), chosen = try roots(graph)
        var result: [String] = []
        if chosen != (try? roots(graph, target: [], scheme: nil)) { result += chosen.flatMap { id in
            let name = graph.targets[id]?.name ?? id
            return ["--target", (try? graph.target(named: name).id) == id ? name : id]
        } }
        let configuration = project.configuration ?? graph.schemes.first { $0.name == scheme }?.configuration ?? "Debug"
        if configuration != "Debug" { result += ["--configuration", configuration] }
        return result
    }

    private func roots(_ graph: BuildGraph, target: [String], scheme: String?) throws -> [String] {
        if !target.isEmpty { return try target.map { try graph.target(named: $0).id } }
        if let scheme {
            guard let found = graph.schemes.first(where: { $0.name == scheme }) else {
                throw ValidationError("no scheme named '\(scheme)'")
            }
            return try (found.launchTarget.map { [$0] } ?? found.buildTargets).map { try graph.target(named: $0).id }
        }
        let applications = graph.startingApps
        if applications.count == 1 { return [applications[0].id] }
        // The app named like its project, as with a second one for a car's screen beside it.
        func plain(_ s: String) -> String { String(s.lowercased().filter { $0.isLetter || $0.isNumber }) }
        if let path = try? Workspace.find(project.path) {
            let named = applications.filter { plain($0.name) == plain((path as NSString).lastPathComponent.components(separatedBy: ".")[0]) }
            if named.count == 1 { return [named[0].id] }
        }
        if applications.isEmpty {
            // For a package, everything in it except its dependencies.
            let path = try Workspace.find(project.path)
            let own = graph.allTargets.filter { $0.container == path && !$0.kind.isTest && $0.kind != .macro }
            if !own.isEmpty { return own.map(\.id) }
        }
        throw ValidationError("choose a target with --target: "
            + (applications.isEmpty ? graph.allTargets.filter { $0.package == nil } : applications).map(\.name).joined(separator: ", "))
    }
}

extension PlanOptions.Scripts: ExpressibleByArgument {}

/// tapsim keeps a folder with the build and the app's data for each app. As in Xcode, schemes that run the same target
/// in the same configuration share it.
struct SameBuild: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "same-build", abstract: "Print the --target and --configuration that stand for a scheme. Prints nothing if the scheme builds what is built without options.")
    @OptionGroup var options: PlanningOptions

    func run() throws { print(try options.withoutScheme().joined(separator: " ")) }
}

struct Plan: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Write plan.json and build.ninja without building.")
    @OptionGroup var options: PlanningOptions

    func run() throws {
        let lock = try FolderLock(options.project.loadOptions().locations.root)
        defer { lock.release() }
        let (plan, folder, _) = try options.makePlan()
        print("\(plan.tasks.count) steps written to \(folder)/plan.json and build.ninja")
        if plan.diagnostics.contains(where: { $0.severity == .error }) { throw ExitCode.failure }
    }
}

struct BuildingOptions: ParsableArguments {
    @OptionGroup var planning: PlanningOptions
    @Option(name: .shortAndLong, help: "How many steps to run at once.") var jobs: Int?
    @Flag(help: "Keep going after a step fails.") var keepGoing = false
    @Flag(name: .shortAndLong, help: "Print each command.") var verbose = false

    /// The output of a failed build without its warnings and without the commands, which can be thousands of characters long.
    static func failures(in output: String) -> String {
        var isShown = true, skipsNext = false, result = ""
        for line in output.split(separator: "\n", omittingEmptySubsequences: false) {
            if skipsNext { skipsNext = false; continue }
            if line.hasPrefix("FAILED: ") { skipsNext = true; isShown = true; continue }
            if line.hasPrefix("[") || line.hasPrefix("ninja: ") { isShown = true }
            else if line.hasPrefix("/"), line.contains(": warning: ") || line.contains(": note: ") { isShown = false }
            else if line.contains(": error: "), !line.hasPrefix(" ") { isShown = true }
            if isShown { result += line + "\n" }
        }
        return result
    }

    /// `quiet` prints the build's output only if it fails.
    func build(quiet: Bool = false, tests: Bool = false) throws -> (plan: BuildPlan, folder: String, toolchain: Toolchain) {
        // Two builds in one folder would replace each other's files.
        let lock = try FolderLock(planning.project.loadOptions().locations.root)
        defer { lock.release() }
        let (plan, folder, toolchain) = try planning.makePlan(tests: tests)
        if !keepGoing, plan.diagnostics.contains(where: { $0.severity == .error }) { throw ExitCode.failure }
        // Keeping going doesn't make up for nothing to build, such as a project that holds only a Mac app.
        if plan.products.isEmpty, plan.diagnostics.contains(where: { $0.severity == .error }) { throw ExitCode.failure }
        var arguments = ["ninja", "-f", folder + "/build.ninja", "-C", folder]
        if let jobs { arguments += ["-j", String(jobs)] }
        if keepGoing { arguments += ["-k", "0"] }
        if verbose { arguments.append("-v") }
        if quiet, !verbose {
            let result = try runProcess(arguments)
            guard result.status == 0 else {
                FileHandle.standardError.write(Data(Self.failures(in: result.output + result.errors).utf8))
                throw ExitCode(result.status)
            }
            return (plan, folder, toolchain)
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = arguments
        let status = try process.runStoppably()
        guard status == 0 else { throw ExitCode(status) }
        return (plan, folder, toolchain)
    }
}

struct Build: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Plan and build.")
    @OptionGroup var options: BuildingOptions

    func run() throws {
        let plan = try options.build().plan
        for product in plan.products { print("\(product.kind.rawValue) \(product.path)") }
    }
}

struct Run: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Build an app and run it with its own home folder.",
        discussion: "Everything after -- goes to the app. The app's data is kept in <output>/Data/<bundle identifier>.")
    @OptionGroup var options: BuildingOptions
    @Option(help: "Use this folder as the app's home instead.") var data: String?
    @Option(help: "With --widgets: the output folder of their app, whose data they share.") var beside: String?
    @Flag(help: "Remove what the app saved in earlier runs.") var reset = false
    @Argument(parsing: .postTerminator, help: "Arguments for the app.") var arguments: [String] = []

    func run() throws {
        let (plan, folder, toolchain) = try options.build(quiet: true)
        var apps = plan.startingApps
        // --target can name an app's widgets or share extension. They run with the app's home folder: its identifier is the first part of theirs.
        if apps.isEmpty {
            apps = plan.products.filter { $0.kind == .appExtension && $0.showsItself == true }.map {
                var widgets = $0
                widgets.kind = .application
                widgets.bundleIdentifier = $0.bundleIdentifier.split(separator: ".").dropLast().joined(separator: ".")
                return widgets
            }
        }
        guard apps.count == 1, let app = apps.first else {
            throw ValidationError(apps.isEmpty ? "there is no app to run" : "choose one app with --target")
        }
        let name = app.bundleIdentifier.isEmpty ? app.moduleName : app.bundleIdentifier
        let current = FileManager.default.currentDirectoryPath
        let home = data.map { $0.hasPrefix("/") ? $0 : current + "/" + $0 } ?? "\(beside ?? folder)/Data/\(name)"
        let launcher = try AppLauncher(product: app, dataFolder: home, toolchain: toolchain)
        try launcher.prepareContainer(reset: reset, shared: beside != nil)
        try launcher.start(arguments: plan.launch.arguments + arguments, scheme: plan.launch)
    }
}

struct Test: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Build tests and run them.",
        discussion: "Runs every test target, or those given with --target. In the simulator of 'simview uitest -- simbuild test ...' unit tests run inside their app, and UI tests start it. Otherwise unit tests run without the app and UI tests are left out.")
    /// Where simview takes requests from UI tests.
    static var driver: String? { ProcessInfo.processInfo.environment["SIMVIEW_DRIVER"].flatMap { $0.isEmpty ? nil : $0 } }
    @OptionGroup var options: BuildingOptions
    @Option(help: "Only run tests whose name, such as CartTests/testTotal, contains this.") var filter: String?

    func run() throws {
        print("Building the tests")
        fflush(stdout)
        let (plan, folder, toolchain) = try options.build(quiet: true, tests: true)
        var failed: [String] = []
        var ran = false
        for product in plan.products where product.kind == .uiTestBundle && product.executable != nil && Self.driver != nil {
            let folder = "\(folder)/TestRuns/\(product.moduleName)"
            var run = product
            run.kind = .application
            run.executable = try TestLauncher(product: product, productsFolder: plan.productsDirectory, hostApp: nil, folder: folder + ".app").prepare()
            let program = try AppLauncher(product: run, dataFolder: folder + "-data", toolchain: toolchain)
            try program.prepareContainer(reset: true)
            let pictures = folder + "-attachments"
            try? FileManager.default.removeItem(atPath: pictures)
            // The app keeps its data from one test to the next, as on a device, but not from one run to the next.
            let apps = try TestedApps(plan.products, target: product.hostApp, data: folder + "-apps", toolchain: toolchain)
            let list = folder + "-apps.json"
            try jsonText(apps).write(toFile: list, atomically: true, encoding: .utf8)
            var extra = ["SIMBUILD_TEST_APPS": list, "SIM_TEST_ATTACHMENTS": pictures]
            extra["SIMBUILD_TEST_FILTER"] = filter
            extra.merge(TestLauncher.environment(for: product)) { $1 }
            print("UI tests of \(product.target)")
            fflush(stdout)
            let code = try program.wait(arguments: ["--simbuild-xctest"], extra: extra)
            if code != 69 { ran = true }
            if code != 0, code != 69 { failed.append(product.target) }
            if FileManager.default.fileExists(atPath: pictures) { print("Screenshots and other attachments: \(pictures)") }
        }
        for product in plan.products where product.kind == .unitTestBundle && product.executable != nil {
            let launcher = TestLauncher(product: product, productsFolder: plan.productsDirectory, hostApp: product.hostApp,
                                        folder: "\(folder)/TestRuns/\(product.moduleName).app")
            var run = product
            run.kind = .application
            run.executable = try launcher.prepare()
            // Every run starts without saved data, so that results can be repeated.
            let app = try AppLauncher(product: run, dataFolder: "\(folder)/TestRuns/\(product.moduleName)-data", toolchain: toolchain)
            try app.prepareContainer(reset: true)
            let nothingToRun: Int32 = 69
            // Tests of an app run inside it if there is a simulator. TestScan.runner looks at this.
            let inApp = Self.driver == nil ? [] : ["--simbuild-in-app"]
            var extra = TestLauncher.environment(for: product)
            extra["SIMBUILD_TEST_FILTER"] = filter
            let first = try app.wait(arguments: ["--simbuild-xctest"] + inApp, extra: extra)
            let report = "\(folder)/TestRuns/\(product.moduleName).xml"
            try? FileManager.default.removeItem(atPath: report)
            var second = try app.wait(arguments: inApp + ["--xunit-output", report]
                + (filter.map { ["--filter", NSRegularExpression.escapedPattern(for: $0)] } ?? []), extra: extra)
            // It also succeeds when the filter matches nothing.
            if second == 0, let text = try? String(contentsOfFile: report, encoding: .utf8), text.contains("tests=\"0\"") { second = nothingToRun }
            if first != nothingToRun || second != nothingToRun { ran = true }
            if [first, second].contains(where: { $0 != 0 && $0 != nothingToRun }) { failed.append(product.target) }
        }
        if !ran { throw ValidationError(filter.map { "no test matches '\($0)'" } ?? "there are no tests to run") }
        if !failed.isEmpty {
            FileHandle.standardError.write(Data("Tests failed in \(failed.joined(separator: ", "))\n".utf8))
            throw ExitCode.failure
        }
    }
}

struct Tool: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Steps that a build plan calls.", shouldDisplay: false,
        subcommands: [Copy.self, CopyResources.self, InfoPlist.self, Assets.self, AssetSymbolNames.self, StringSymbolNames.self, Strings.self, Nib.self, DataModel.self, MappingModel.self, DataModelClasses.self, ModelClass.self, IntentClasses.self, FindTests.self, CompileManifest.self, CompileSwift.self, CompileFile.self, NameClasses.self, Link.self, ConvertLibrary.self,
                      PrepareSources.self, RunScript.self])

    struct Copy: ParsableCommand {
        @Option var stamp: String
        @Argument var source: String
        @Argument var destination: String
        func run() throws { try ToolSteps.copy(source, to: destination, stamp: stamp) }
    }

    struct CopyResources: ParsableCommand {
        @Option var list: String
        @Option var stamp: String
        func run() throws { try ToolSteps.copyResources(list: list, stamp: stamp) }
    }

    struct InfoPlist: ParsableCommand {
        @Option var spec: String
        @Option var output: String
        func run() throws { try ToolSteps.infoPlist(spec: spec, output: output) }
    }

    struct Assets: ParsableCommand {
        @Option var spec: String
        @Option var output: String
        func run() throws { try ToolSteps.assets(spec: spec, output: output) }
    }

    struct AssetSymbolNames: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "asset-symbols")
        @Option var output: String
        @Flag var extensions = false
        @Flag var package = false
        @Argument var catalogs: [String]
        func run() throws { try ToolSteps.assetSymbols(catalogs: catalogs, output: output, extensions: extensions, isPackage: package) }
    }

    struct StringSymbolNames: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "string-symbols")
        @Option var output: String
        @Flag var package = false
        @Argument var catalogs: [String]
        func run() throws { try ToolSteps.stringSymbols(catalogs: catalogs, output: output, isPackage: package) }
    }

    struct Strings: ParsableCommand {
        @Option var stamp: String
        @Option var output: String
        @Flag var noPlurals = false
        @Argument var path: String
        func run() throws { try ToolSteps.strings(path, output: output, stamp: stamp, plurals: !noPlurals) }
    }

    struct Nib: ParsableCommand {
        @Option var output: String
        @Option var module: String
        @Argument var path: String
        func run() throws { try ToolSteps.nib(path, moduleName: module, output: output) }
    }

    struct DataModel: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "data-model")
        @Option var module: String
        @Option var output: String
        @Option var stamp: String
        @Argument var path: String
        func run() throws { try ToolSteps.dataModel(path, moduleName: module, output: output, stamp: stamp) }
    }

    struct MappingModel: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "mapping-model")
        @Option var module: String
        @Option var output: String
        @Argument var path: String
        func run() throws { try ToolSteps.mappingModel(path, moduleName: module, output: output) }
    }

    struct DataModelClasses: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "data-model-classes")
        @Option var output: String
        @Flag var macros = false
        @Flag var nonisolated = false
        @Option var identifiable: [String] = []
        @Argument var path: String
        func run() throws { try ToolSteps.dataModelClasses(path, output: output, macros: macros, nonisolated: nonisolated, identifiable: identifiable) }
    }

    struct ModelClass: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "model-class")
        @Option var output: String
        @Flag var package = false
        @Argument var path: String
        func run() throws { try ToolSteps.modelClass(path, output: output, isPackage: package) }
    }

    struct IntentClasses: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "intent-classes")
        @Option var output: String
        @Argument var path: String
        func run() throws { try ToolSteps.intentClasses(path, output: output) }
    }

    struct CompileManifest: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "compile-manifest")
        @Option var compiler: String
        @Argument(parsing: .captureForPassthrough) var arguments: [String] = []
        func run() throws { throw ExitCode(try ToolSteps.compileManifest(compiler: compiler, arguments: arguments.filter { $0 != "--" })) }
    }

    struct CompileSwift: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "compile-swift")
        @Option var outputMap: String?
        @Option var wholeMap: String?
        @Argument(parsing: .captureForPassthrough) var command: [String] = []
        func run() throws { throw ExitCode(try ToolSteps.compileSwift(outputMap: outputMap, wholeMap: wholeMap, command: command.first == "--" ? Array(command.dropFirst()) : command)) }
    }

    /// The compiler for one file, see ToolSteps.compileFile
    struct CompileFile: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "compile-file")
        @Argument(parsing: .captureForPassthrough) var command: [String] = []
        func run() throws { throw ExitCode(try ToolSteps.compileFile(command.first == "--" ? Array(command.dropFirst()) : command)) }
    }

    struct NameClasses: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "name-classes")
        @Argument var header: String
        @Argument var clang: String
        @Argument var output: String
        func run() throws { try ToolSteps.nameClasses(in: header, clang: clang, output: output) }
    }

    struct Link: ParsableCommand {
        @Argument(parsing: .captureForPassthrough) var command: [String] = []
        func run() throws { try ToolSteps.link(command.first == "--" ? Array(command.dropFirst()) : command) }
    }

    struct ConvertLibrary: ParsableCommand {
        static let configuration = CommandConfiguration(commandName: "convert-library")
        @Argument var library: String
        @Argument var output: String
        @Argument var support: String
        @Argument var clang: String
        @Argument var archiver: String
        func run() throws { try ToolSteps.convertLibrary(library, to: output, support: support, clang: clang, archiver: archiver) }
    }

    struct FindTests: ParsableCommand {
        @Option var sources: String
        @Option var condition: [String] = []
        @Flag var ui = false
        @Option var host: String?
        @Option var output: String
        func run() throws { try ToolSteps.findTests(list: sources, conditions: condition, ui: ui, host: host, output: output) }
    }

    struct PrepareSources: ParsableCommand {
        @Option var sources: String
        @Option var folder: String
        @Option var overlay: String
        @Option var outputMap = ""
        @Flag var keepConditions = false
        @Flag var hasDarwin = false
        @Flag var hasCamera = false
        @Flag var separateNetworking = false
        @Flag var hideDarwin = false
        @Flag(name: .customLong("has-uikit")) var hasUIKit = false
        @Flag var checksMembers = false
        @Flag var isLenient = false
        @Flag var namesBindable = false
        @Flag var asLinux = false
        @Option var module = ""
        @Argument(parsing: .postTerminator) var rewriter: [String] = []
        func run() throws {
            try ToolSteps.prepareSources(list: sources, folder: folder, overlay: overlay, outputMap: outputMap, keepConditions: keepConditions, hasDarwin: hasDarwin, hasCamera: hasCamera, separateNetworking: separateNetworking, hasUIKit: hasUIKit, checksMembers: checksMembers, isLenient: isLenient, hideDarwin: hideDarwin,
                                         namesBindable: namesBindable, asLinux: asLinux, module: module, rewriter: rewriter)
        }
    }

    struct RunScript: ParsableCommand {
        @Option var spec: String
        @Option var stamp: String
        func run() throws { try ToolSteps.runScript(spec: spec, stamp: stamp) }
    }
}

private func toolPath() -> String {
    (try? FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe")) ?? CommandLine.arguments[0]
}
