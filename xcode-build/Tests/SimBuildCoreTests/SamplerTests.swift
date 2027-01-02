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

        // The compiler for Objective-C has the older driver, and a script in front of it. That driver can't be told to use another tool.
        try Files.writeIfChanged("#!/bin/sh\nSWIFT_USE_OLD_DRIVER=1 exec '\(real)' -use-ld=lld \"$@\"\n", to: folder + "/old driver/swiftc")
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder + "/old driver/swiftc")
        let old = try runProcess([tool, "tool", "link", "--", folder + "/old driver/swiftc", "-Xlinker", "--trace", "-o", folder + "/three times"] + objects)
        try #require(old.status == 0, "\(old.output)\(old.errors)")
        #expect((old.output + old.errors).split(separator: "\n").filter { $0.hasSuffix("/libFoundation.so") }.count == 1)
        #expect(try runProcess([folder + "/three times"]).output == "true\n")
    }

    /// Such a script often stands at the end of a project.
    @Test func aScriptThatMakesAResourceRunsBeforeTheCopying() throws {
        let folder = temporaryFolder(), output = temporaryFolder()
        defer { for one in [folder, output] { try? FileManager.default.removeItem(atPath: one) } }
        try FileManager.default.copyItem(atPath: fixture, toPath: folder)
        let file = folder + "/Sampler.xcodeproj/project.pbxproj"
        var text = try String(contentsOfFile: file, encoding: .utf8)
        text = text.replacing("A00000000000000000000027, );", with: "A00000000000000000000027, B00000000000000000000004, B00000000000000000000001, );", maxReplacements: 1)
            .replacing("A0000000000000000000002B, A00000000000000000000061, );", with: "A0000000000000000000002B, B00000000000000000000003, A00000000000000000000061, );", maxReplacements: 1)
            .replacing("A00000000000000000000025 = {isa", with: """
                B00000000000000000000001 = {isa = PBXShellScriptBuildPhase; files = (); inputPaths = (); outputPaths = ("$(DERIVED_FILE_DIR)/made.txt", ); shellPath = /bin/sh; shellScript = "echo made > $SCRIPT_OUTPUT_FILE_0"; };
                B00000000000000000000002 = {isa = PBXBuildFile; fileRef = B00000000000000000000003; };
                B00000000000000000000003 = {isa = PBXFileReference; path = "$(DERIVED_FILE_DIR)/made.txt"; sourceTree = "<absolute>"; };
                B00000000000000000000004 = {isa = PBXResourcesBuildPhase; files = (B00000000000000000000002, ); };
                A00000000000000000000025 = {isa
                """, maxReplacements: 1)
        try text.write(toFile: file, atomically: true, encoding: .utf8)
        let load = options(output), graph = try Workspace.load(folder, options: load)
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: ["Sampler/Sampler"])
        let copying = try #require(plan.tasks.first { $0.inputs.contains { $0.hasSuffix("/made.txt") } && $0.outputs.contains { $0.hasSuffix("resources.stamp") } })
        let script = try #require(plan.tasks.first { $0.outputs.contains { $0.hasSuffix("/made.txt") } })
        #expect(Set(script.inputs).isDisjoint(with: copying.outputs))
    }

    /// Firefox makes its list of statistics from files that only such a list names.
    @Test func scriptsGetTheirFileLists() throws {
        let folder = temporaryFolder(), output = temporaryFolder()
        defer { for one in [folder, output] { try? FileManager.default.removeItem(atPath: one) } }
        try FileManager.default.copyItem(atPath: fixture, toPath: folder)
        let file = folder + "/Sampler.xcodeproj/project.pbxproj"
        let text = try String(contentsOfFile: file, encoding: .utf8)
            .replacing("A00000000000000000000027, );", with: "A00000000000000000000027, B00000000000000000000001, );", maxReplacements: 1)
            .replacing("A00000000000000000000025 = {isa", with: """
                B00000000000000000000001 = {isa = PBXShellScriptBuildPhase; files = (); inputFileListPaths = ("$(SRCROOT)/in.xcfilelist", ); inputPaths = (); outputPaths = ("$(DERIVED_FILE_DIR)/made.txt", ); shellPath = /bin/sh; shellScript = "true"; };
                A00000000000000000000025 = {isa
                """, maxReplacements: 1)
        try text.write(toFile: file, atomically: true, encoding: .utf8)
        try "# what it reads\n$(SRCROOT)/one.yaml\n\n$(PROJECT_DIR)/two.yaml\n".write(toFile: folder + "/in.xcfilelist", atomically: true, encoding: .utf8)
        let load = options(output), graph = try Workspace.load(folder, options: load)
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: ["Sampler/Sampler"])
        let script = try #require(plan.tasks.first { $0.outputs.contains { $0.hasSuffix("/made.txt") } })
        let spec = try String(contentsOfFile: try #require(script.inputs.first { $0.hasSuffix(".json") }), encoding: .utf8)
        #expect(spec.contains("\"SCRIPT_INPUT_FILE_LIST_COUNT\" : \"1\"") && spec.contains("\"SCRIPT_OUTPUT_FILE_LIST_COUNT\" : \"0\""))
        let list = try #require(script.inputs.first { $0.hasSuffix(".json") }).dropLast(5) + "-input-0.xcfilelist"
        #expect(try String(contentsOfFile: String(list), encoding: .utf8) == "\(folder)/one.yaml\n\(folder)/two.yaml\n")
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

    /// tapsim gives schemes that come down to the same target and configuration one folder.
    @Test func schemesThatBuildTheSame() throws {
        let folder = NSTemporaryDirectory() + "schemes-" + UUID().uuidString
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.copyItem(atPath: fixture, toPath: folder)
        let schemes = folder + "/Sampler.xcodeproj/xcshareddata/xcschemes/"
        let own = try String(contentsOfFile: schemes + "Sampler.xcscheme", encoding: .utf8)
        try own.write(toFile: schemes + "Shop.xcscheme", atomically: true, encoding: .utf8)
        let launch = try #require(own.range(of: "<LaunchAction"))
        try (own[..<launch.lowerBound] + own[launch.lowerBound...].replacingOccurrences(of: "\"Debug\"", with: "\"Release\""))
            .write(toFile: schemes + "Fast.xcscheme", atomically: true, encoding: .utf8)
        func same(_ options: String...) throws -> String {
            try runProcess([Bundle.main.bundlePath + "/simbuild", "same-build", folder, "-o", folder + "/out"] + options).output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        #expect(try same() == "" && same("--scheme", "Shop") == "")
        #expect(try same("--scheme", "Fast") == "--configuration Release")
        #expect(try same("--scheme", "Fast", "--configuration", "Debug") == "")
        #expect(try same("--target", "SamplerTests") == "--target SamplerTests")
    }

    /// Each scheme had a folder of its own in older releases. The real command runs here, with a viewer and builds that do nothing.
    @Test func dataOfASchemeMovesToTheSharedFolder() throws {
        let home = NSTemporaryDirectory() + "keep-data-" + UUID().uuidString, app = home + "/Sampler", apps = home + "/.sim/apps/"
        defer { try? FileManager.default.removeItem(atPath: home) }
        func write(_ text: String, _ path: String, runs: Bool = false) throws {
            try Files.writeIfChanged(text, to: home + "/" + path)
            if runs { try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: home + "/" + path) }
        }
        try write("", "viewer/src/build.ts"); try write("{}", ".sim/toolchain.json")
        try write("#!/bin/bash\necho \"$3\"\n", "viewer/bin/simview", runs: true)
        try write("#!/bin/bash\nexec '\(Bundle.main.bundlePath)/simbuild' \"$@\"\n", ".sim/build/simbuild/release/simbuild", runs: true)
        try FileManager.default.copyItem(atPath: fixture, toPath: app)
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().path
        try FileManager.default.copyItem(atPath: repo + "/tapsim", toPath: home + "/tapsim")
        /// The name that older releases gave the folder
        func old(_ options: String) throws -> String {
            try apps + "Sampler-" + runProcess(["/bin/bash", "-c", "printf %s \"$(realpath \"$1\") $2\" | sha256sum | cut -c1-8", "-", app, options]).output.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        func run(_ options: String...) throws -> String {
            let ran = try runProcess(["/bin/bash", home + "/tapsim", "run", app] + options)
            return try #require(ran.output.split(separator: "\n").last.map(String.init), "\(ran)")
        }
        func note(in folder: String) -> String? { readText(folder + "/Data/app.sampler/Documents/note") }
        func save(_ text: String, in folder: String, minutesAgo: Double) throws {
            let file = folder + "/Data/app.sampler/Documents/note"
            try Files.writeIfChanged(text, to: file)
            for path in [file, folder + "/Data/app.sampler/Documents", folder + "/Data/app.sampler", folder + "/Data"] {
                try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -60 * minutesAgo)], ofItemAtPath: path)
            }
        }
        // Nothing in the shared folder yet
        try save("from a scheme", in: old("--scheme Sampler"), minutesAgo: 20)
        let shared = try run("--scheme", "Sampler")
        #expect(try shared != old("--scheme Sampler") && note(in: shared) == "from a scheme" && note(in: old("--scheme Sampler")) == nil)
        #expect(try run() == shared && run("--scheme", "Sampler") == shared && note(in: shared) == "from a scheme")
        // What was used longer ago stays where it is, and what was used later comes first. Nothing is deleted.
        try save("older", in: old("--scheme Sampler --configuration Debug"), minutesAgo: 30)
        #expect(try run("--scheme", "Sampler", "--configuration", "Debug") == shared && note(in: shared) == "from a scheme")
        #expect(try note(in: old("--scheme Sampler --configuration Debug")) == "older")
        try save("newer", in: old("--scheme Sampler --configuration Debug"), minutesAgo: 10)
        #expect(try run("--scheme", "Sampler", "--configuration", "Debug") == shared && note(in: shared) == "newer")
        #expect(readText(shared + "/Data.other-scheme/app.sampler/Documents/note") == "from a scheme")
    }

    @Test func namesFilesThatGitLFSKeeps() throws {
        let folder = NSTemporaryDirectory() + "lfs-" + UUID().uuidString
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.copyItem(atPath: fixture, toPath: folder)
        func plan() throws -> String {
            let ran = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", folder, "-o", folder + "/out"])
            return ran.output + ran.errors
        }
        #expect(try !plan().contains("git lfs"))
        let picture = try #require(FileManager.default.subpaths(atPath: folder)?.first { $0.hasSuffix(".png") && $0.contains(".xcassets") })
        try Files.writeIfChanged("version https://git-lfs.github.com/spec/v1\noid sha256:2cec\nsize 731\n", to: folder + "/" + picture)
        try Files.writeIfChanged("*.png filter=lfs diff=lfs merge=lfs -text\n", to: folder + "/.gitattributes")
        let text = try plan()
        #expect(text.contains("\(picture.lastPathComponent) was not downloaded with the project") && text.contains("git lfs pull"), "\(text)")
    }

    @Test func startsWithWhatTheSchemeSays() throws {
        let folder = NSTemporaryDirectory() + "scheme-" + UUID().uuidString
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.copyItem(atPath: fixture, toPath: folder)
        let schemes = folder + "/Sampler.xcodeproj/xcshareddata/xcschemes/"
        let own = try String(contentsOfFile: schemes + "Sampler.xcscheme", encoding: .utf8)
        try "{}".write(toFile: folder + "/Shop.storekit", atomically: true, encoding: .utf8)
        let more = """
            <StoreKitConfigurationFileReference identifier = "../../../Shop.storekit"></StoreKitConfigurationFileReference>
            <CommandLineArguments>
               <CommandLineArgument argument = "-page $(PRODUCT_NAME)" isEnabled = "YES"></CommandLineArgument>
               <CommandLineArgument argument = "-off" isEnabled = "NO"></CommandLineArgument>
            </CommandLineArguments>
            <EnvironmentVariables>
               <EnvironmentVariable key = "SERVER" value = "local &amp; near" isEnabled = "YES"></EnvironmentVariable>
               <EnvironmentVariable key = "OFF" value = "1" isEnabled = "NO"></EnvironmentVariable>
            </EnvironmentVariables>
         </LaunchAction>
         """
        try own.replacingOccurrences(of: "</LaunchAction>", with: more).write(toFile: schemes + "Shop.xcscheme", atomically: true, encoding: .utf8)
        let graph = try Workspace.load(folder, options: LoadOptions(locations: BuildLocations(root: folder + "/out"), toolchain: Toolchain(), readPackages: false))
        let app = try graph.target(named: "Sampler").id
        // Without a name it is the target's own scheme, which says nothing here.
        let nothing = graph.launchSettings(scheme: nil, target: app)
        #expect(nothing.arguments.isEmpty && nothing.environment.isEmpty && nothing.storeKitFile == nil)
        let shop = graph.launchSettings(scheme: "Shop", target: app)
        #expect(shop.arguments == ["-page", "Sampler"])
        #expect(shop.environment == ["SERVER": "local & near"])
        #expect(shop.storeKitFile?.hasSuffix("/Shop.storekit") == true)
        let product = BuiltProduct(target: app, kind: .application, path: folder, executable: folder + "/App", infoPlist: nil, bundleIdentifier: "dev.simulator.app", moduleName: "App")
        let launcher = try AppLauncher(product: product, dataFolder: folder + "/data", toolchain: Toolchain())
        let started = launcher.environment(["SERVER": "mine"], scheme: shop)
        #expect(started["SERVER"] == "mine")
        #expect(started["SIMULATOR_STOREKIT_CONFIG"] == shop.storeKitFile)
    }
}
