import ArgumentParser
import Foundation
import SimBuildCore

@main
struct SimBuild: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "simbuild",
        abstract: "Reads Xcode projects, workspaces and Swift packages on Linux and builds them for the simulator.",
        subcommands: [List.self, Describe.self, Settings.self, Imports.self, Plan.self, Build.self, Tool.self])
}

struct ProjectOptions: ParsableArguments {
    @Argument(help: "A project, workspace, package, or a folder that holds one.")
    var path = "."

    @Option(name: .shortAndLong, help: "Build configuration.")
    var configuration = "Debug"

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
            context: SettingsContext(configuration: configuration),
            locations: BuildLocations(root: root),
            toolchain: try toolchain.map(Toolchain.load) ?? Toolchain(),
            overrides: settings, readPackages: packages)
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

    /// Writes plan.json and build.ninja, and returns the folder they are in.
    func makePlan() throws -> (plan: BuildPlan, folder: String) {
        let options = try project.loadOptions()
        let graph = try Workspace.load(project.path, options: options)
        let planner = Planner(graph: graph, load: options, options: PlanOptions(tool: toolPath(), scripts: scripts))
        let plan: BuildPlan
        do { plan = try planner.plan(targets: try roots(graph)) } catch {
            report(graph.diagnostics)
            throw error
        }
        report(graph.diagnostics)
        let folder = options.locations.root
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try (jsonText(plan) + "\n").write(toFile: folder + "/plan.json", atomically: true, encoding: .utf8)
        try plan.ninjaFile().write(toFile: folder + "/build.ninja", atomically: true, encoding: .utf8)
        return (plan, folder)
    }

    private func roots(_ graph: BuildGraph) throws -> [String] {
        if !target.isEmpty { return try target.map { try graph.target(named: $0).id } }
        if let scheme {
            guard let found = graph.schemes.first(where: { $0.name == scheme }) else {
                throw ValidationError("no scheme named '\(scheme)'")
            }
            return try (found.launchTarget.map { [$0] } ?? found.buildTargets).map { try graph.target(named: $0).id }
        }
        let applications = graph.allTargets.filter { $0.kind == .application }
        if applications.count == 1 { return [applications[0].id] }
        if applications.isEmpty {
            // For a package, everything in it except its dependencies.
            let path = try Workspace.find(project.path)
            let own = graph.allTargets.filter { $0.container == path && !$0.kind.isTest && $0.kind != .macro }
            if !own.isEmpty { return own.map(\.id) }
        }
        throw ValidationError("choose a target with --target: "
            + (applications.isEmpty ? graph.allTargets.filter { $0.package == nil } : applications).map(\.name).joined(separator: ", "))
    }

    private func toolPath() -> String {
        (try? FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe")) ?? CommandLine.arguments[0]
    }
}

extension PlanOptions.Scripts: ExpressibleByArgument {}

struct Plan: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Write plan.json and build.ninja without building.")
    @OptionGroup var options: PlanningOptions

    func run() throws {
        let (plan, folder) = try options.makePlan()
        print("\(plan.tasks.count) steps written to \(folder)/plan.json and build.ninja")
        if plan.diagnostics.contains(where: { $0.severity == .error }) { throw ExitCode.failure }
    }
}

struct Build: ParsableCommand {
    static let configuration = CommandConfiguration(abstract: "Plan and build.")
    @OptionGroup var options: PlanningOptions
    @Option(name: .shortAndLong, help: "How many steps to run at once.") var jobs: Int?
    @Flag(help: "Keep going after a step fails.") var keepGoing = false
    @Flag(name: .shortAndLong, help: "Print each command.") var verbose = false

    func run() throws {
        let (plan, folder) = try options.makePlan()
        if !keepGoing, plan.diagnostics.contains(where: { $0.severity == .error }) { throw ExitCode.failure }
        var arguments = ["ninja", "-f", folder + "/build.ninja", "-C", folder]
        if let jobs { arguments += ["-j", String(jobs)] }
        if keepGoing { arguments += ["-k", "0"] }
        if verbose { arguments.append("-v") }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw ExitCode(process.terminationStatus) }
        for product in plan.products { print("\(product.kind.rawValue) \(product.path)") }
    }
}

struct Tool: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "Steps that a build plan calls.", shouldDisplay: false,
        subcommands: [Copy.self, CopyResources.self, InfoPlist.self, Assets.self, AssetSymbolNames.self, Strings.self, Nib.self,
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

    struct Strings: ParsableCommand {
        @Option var stamp: String
        @Option var output: String
        @Argument var path: String
        func run() throws { try ToolSteps.strings(path, output: output, stamp: stamp) }
    }

    struct Nib: ParsableCommand {
        @Option var output: String
        @Option var module: String
        @Argument var path: String
        func run() throws { try ToolSteps.nib(path, moduleName: module, output: output) }
    }

    struct PrepareSources: ParsableCommand {
        @Option var sources: String
        @Option var folder: String
        @Option var overlay: String
        func run() throws { try ToolSteps.prepareSources(list: sources, folder: folder, overlay: overlay) }
    }

    struct RunScript: ParsableCommand {
        @Option var spec: String
        @Option var stamp: String
        func run() throws { try ToolSteps.runScript(spec: spec, stamp: stamp) }
    }
}
