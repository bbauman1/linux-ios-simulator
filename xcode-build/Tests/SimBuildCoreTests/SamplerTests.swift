import Foundation
import Testing
@testable import SimBuildCore

private let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/Sampler").path

/// Reads, plans, builds and runs a project that has an app, a framework with C code, a local
/// package with resources, a script phase, xcconfig files and an Xcode 16 synchronized folder.
@Suite(.serialized) struct SamplerTests {
    private func options(_ output: String, configuration: String = "Debug") -> LoadOptions {
        LoadOptions(context: SettingsContext(configuration: configuration), locations: BuildLocations(root: output))
    }

    private func temporaryFolder() -> String {
        FileManager.default.temporaryDirectory.appendingPathComponent("sampler-\(UUID().uuidString)").path
    }

    @Test func readsTheProject() throws {
        let output = temporaryFolder()
        defer { try? FileManager.default.removeItem(atPath: output) }
        let graph = try Workspace.load(fixture, options: options(output))
        #expect(graph.diagnostics.all.isEmpty)
        #expect(graph.schemes.map(\.launchTarget) == ["Sampler/Sampler"])

        let app = try graph.target(named: "Sampler")
        #expect(app.kind == .application)
        #expect(Set(app.sources.map(\.path.lastPathComponent)) == ["Main.swift", "RowView.swift", "Generated.swift"])
        #expect(Set(app.resources.map(\.path.lastPathComponent)) == ["words.txt", "Localizable.strings", "Counts.xcstrings", "Assets.xcassets"])
        #expect(app.resources.first { $0.path.hasSuffix(".strings") }?.region == "en")
        #expect(app.settings.string("PRODUCT_BUNDLE_IDENTIFIER") == "dev.simulator.sampler")
        #expect(app.settings.list("SWIFT_ACTIVE_COMPILATION_CONDITIONS") == ["DEBUG", "BASE_FLAG", "DEBUG_FLAG"])
        #expect(Set(app.dependencies.filter(\.link).map(\.id)) == ["Sampler/Kit", "greeter:Greeter"])
        #expect(try graph.target(named: "Kit").sources.first { $0.path.hasSuffix(".c") }?.flags == ["-Wall", "-DKIT=1"])

        let package = try graph.target(named: "greeter:Greeter")
        let conditions = package.settings.list("SWIFT_ACTIVE_COMPILATION_CONDITIONS")
        #expect(conditions.contains("ON_IOS") && !conditions.contains("ON_LINUX"))
    }

    /// swiftc alone misses some of these, because it compares whole seconds.
    @Test func noticesChangesInTheSameSecond() throws {
        let folder = temporaryFolder(), tool = Bundle.main.bundlePath + "/simbuild"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("struct Other { let row = Row() }", to: folder + "/Other.swift")
        let map = Dictionary(uniqueKeysWithValues: ["Row", "Other"].map { name in
            (folder + "/\(name).swift", ["object": folder + "/\(name).o", "swift-dependencies": folder + "/\(name).swiftdeps"])
        }).merging(["": ["swift-dependencies": folder + "/all.priors"]]) { $1 }
        try JSONEncoder().encode(map).write(to: URL(fileURLWithPath: folder + "/map.json"))
        for i in 1...6 {
            try Files.writeIfChanged("struct Row { let title = \"a text that is long enough, number \(i)\" }", to: folder + "/Row.swift")
            let build = try runProcess([tool, "tool", "compile-swift", "--output-map", folder + "/map.json", "--", "swiftc", "-c", "-incremental", "-module-name", "Quick",
                                        "-parse-as-library", "-output-file-map", folder + "/map.json", folder + "/Row.swift", folder + "/Other.swift"])
            try #require(build.status == 0, "\(build.output)\(build.errors)")
            let object = try Data(contentsOf: URL(fileURLWithPath: folder + "/Row.o"))
            #expect(object.range(of: Data("number \(i)".utf8)) != nil, "change \(i)")
        }
    }

    /// Otherwise the linker opens a library once for every object that uses it, and big apps reach Linux's limit of mapped files.
    @Test func namesEachLibraryOnceToTheLinker() throws {
        let folder = temporaryFolder(), tool = Bundle.main.bundlePath + "/simbuild"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let names = (0..<5).map { "File\($0)" }
        for name in names { try Files.writeIfChanged("import Foundation\nfunc make\(name)() -> Date { Date() }", to: folder + "/\(name).swift") }
        try Files.writeIfChanged("print(makeFile0() <= makeFile4())", to: folder + "/main.swift")
        let compile = try runProcess(["swiftc", "-c", "-module-name", "Once"] + (names + ["main"]).map { folder + "/\($0).swift" }, directory: folder)
        try #require(compile.status == 0, "\(compile.output)\(compile.errors)")
        let objects = (names + ["main"]).map { folder + "/\($0).o" }
        let link = try runProcess([tool, "tool", "link", "--", "swiftc", "-use-ld=lld", "-Xlinker", "--trace", "-o", folder + "/once"] + objects)
        try #require(link.status == 0, "\(link.output)\(link.errors)")
        #expect((link.output + link.errors).split(separator: "\n").filter { $0.hasSuffix("/libFoundation.so") }.count == 1)
        #expect(try runProcess([folder + "/once"]).output == "true\n")

        // Swiftly's folder holds links to itself. The tool beside its swiftc must not be used.
        let real = try runProcess(["bash", "-c", "command -v swiftc"]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        try Files.writeIfChanged("#!/bin/sh\ncase \"$0\" in *swiftc) exec '\(real)' \"$@\";; esac\necho 'Circular swiftly proxy invocation' >&2; exit 1\n", to: folder + "/bin/swiftly")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder + "/bin/swiftly")
        for name in ["swiftc", "swift-autolink-extract"] { try FileManager.default.createSymbolicLink(atPath: folder + "/bin/" + name, withDestinationPath: "swiftly") }
        let proxied = try runProcess([tool, "tool", "link", "--", folder + "/bin/swiftc", "-o", folder + "/twice"] + objects)
        #expect(proxied.status == 0, "\(proxied.output)\(proxied.errors)")
    }

    @Test(arguments: ["Debug", "Release"]) func buildsAndRuns(configuration: String) throws {
        let output = temporaryFolder()
        defer { try? FileManager.default.removeItem(atPath: output) }
        let load = options(output, configuration: configuration)
        let graph = try Workspace.load(fixture, options: load)
        let tool = Bundle.main.bundlePath + "/simbuild"
        try #require(FileManager.default.isExecutableFile(atPath: tool), "build the simbuild product first")
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: tool)).plan(targets: ["Sampler/Sampler"])
        #expect(!plan.diagnostics.contains { $0.severity == .error })
        let writesModule = { (plan: BuildPlan) in plan.tasks.contains { $0.outputs.contains { $0.hasSuffix("/Sampler.swiftmodule") } } }
        #expect(!writesModule(plan), "nothing imports the app, and its module takes long to write")
        #expect(writesModule(try Planner(graph: graph, load: load, options: PlanOptions(tool: tool)).plan(targets: ["Sampler/SamplerTests"])), "its tests do")
        try Files.writeIfChanged(plan.ninjaFile(), to: output + "/build.ninja")

        let build = try runProcess(["ninja", "-C", output])
        try #require(build.status == 0, "\(build.output)\(build.errors)")
        let again = try runProcess(["ninja", "-C", output])
        #expect(again.output.contains("no work to do"))

        let app = try #require(plan.products.first { $0.kind == .application })
        let run = try runProcess([try #require(app.executable)])
        #expect(run.output == """
        platform: iOS simulator
        \(configuration == "Debug" ? "conditions: ok\n" : "")kit: Kit 42
        package: Hi Linux 7
        generated: 2 words for Sampler
        view: row
        bundle: dev.simulator.sampler 1.2
        resource: some words
        string: Hello from en
        catalog: Done

        """)

        // Checked as a file: the stock Linux Foundation crashes when it looks up a plural.
        let plural = NSDictionary(contentsOfFile: app.path + "/en.lproj/Counts.stringsdict") as? [String: [String: Any]]
        #expect((plural?["%lld items"]?["value"] as? [String: String])?["one"] == "%lld item")
        #expect(FileManager.default.fileExists(atPath: app.path + "/fr.lproj/Counts.strings"))

        let index = try Data(contentsOf: URL(fileURLWithPath: app.path + "/Assets.simassets/index.json"))
        let assets = try JSONDecoder().decode(CompiledAssets.self, from: index)
        #expect(Set(assets.images.keys) == ["logo", "Icons/star"])
        let logo = try #require(assets.images["logo"])
        #expect(logo.rendering == "template")
        #expect(logo.renditions.map(\.scale) == [2, 2])
        #expect(logo.renditions.map(\.traits.luminosity) == [nil, "dark"])
        #expect(logo.renditions.allSatisfy { FileManager.default.fileExists(atPath: app.path + "/Assets.simassets/" + $0.file) })
        #expect(assets.colors["Accent"]?.map(\.components) == [[0.5, 0.2, 1, 1], nil])
        #expect(assets.colors["Accent"]?.last?.system == "systemBlueColor")
        #expect(assets.accentColor == (configuration == "Debug" ? "Accent" : nil))
    }
}
