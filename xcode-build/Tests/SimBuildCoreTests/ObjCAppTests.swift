import Foundation
import Testing
@testable import SimBuildCore

private let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()

/// Plans a UIKit app in Objective-C with the example toolchain. Needs neither UIKit nor GNUstep.
@Suite struct ObjCAppTests {
    @Test func plansTheCompilerFlags() throws {
        let toolchain = try Toolchain.load(folder.appendingPathComponent("../../examples/uikit-objc-toolchain.json").standardized.path)
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("objc-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output), toolchain: toolchain)
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: ["HelloObjC/HelloObjC"])
        #expect(plan.diagnostics.isEmpty)

        let compile = try #require(plan.tasks.first { $0.command.contains { $0.hasSuffix("/CounterViewController.m") } }).command
        #expect(compile.contains("-fobjc-arc"))
        #expect(compile.contains("-DTARGET_OS_IPHONE=1"))
        #expect(compile.contains("-fobjc-runtime=gnustep-2.0"))
        #expect(compile.contains("-DBUTTON_TITLE=\"Tap\""))
        #expect(compile.contains { $0.contains("/uikit/include") })

        // The linker's arguments are in a response file.
        let link = try #require(plan.tasks.first { $0.description == "Link HelloObjC" }).command
        let arguments = try #require(link.first { $0.hasSuffix("link-arguments.rsp") }).dropFirst()
        #expect(try String(contentsOfFile: String(arguments), encoding: .utf8).contains("-lUIKit"))
    }

    /// Wikipedia's sources read CocoaLumberjack only through a header of their framework, and through the one of its Swift classes.
    @Test func keepsTheModuleMapsThatAProjectsHeadersUse() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("maps-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        func file(_ name: String, _ text: String) throws -> String { try text.write(toFile: output + "/" + name, atomically: true, encoding: .utf8); return output + "/" + name }
        var toolchain = try Toolchain.load(folder.appendingPathComponent("../../examples/uikit-objc-toolchain.json").standardized.path)
        toolchain.objcInterop = true
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output), toolchain: toolchain)
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        let framework = BuildTarget(id: "HelloObjC/Kit", name: "Kit", kind: .framework, container: app.container, settings: app.settings)
        framework.headers = [HeaderFile(path: try file("Logging.h", "@import Lumber;\n"), visibility: .public)]
        framework.sources = [SourceFile(path: try file("Kit.swift", "import Foundation\npublic import Pictures\n"))]
        graph.add(framework); app.addDependency(framework.id, link: true)
        // A package whose Swift classes are built on its Objective-C ones
        let settings = try #require(try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load).targets[app.id]).settings
        settings.set("PRODUCT_MODULE_NAME", "Pictures")
        let package = BuildTarget(id: "Pictures/Pictures", name: "Pictures", kind: .packageModule, container: app.container, settings: settings)
        package.package = PackageTargetInfo(identity: "pictures", name: "Pictures", directory: output)
        package.sources = [SourceFile(path: try file("Pictures.swift", "@_exported import PicturesObjC\n"))]
        graph.add(package); framework.addDependency(package.id, link: true)
        let flags = try ["Lumber", "Pictures", "PicturesObjC", "Unused"].map { "-fmodule-map-file=" + (try file($0 + ".modulemap", "module \($0) {\n}\n")) }
        let planner = Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild"))
        #expect(planner.withoutUnusedModuleMaps(flags, app.sources.map(\.path), app) == Array(flags.prefix(3)))
    }

    @Test func namesAPackagesBundleForObjectiveC() {
        let texts = Templates.objcBundleAccessor("My-Kit_My-Kit")
        #expect(texts.header.contains("#define SWIFTPM_MODULE_BUNDLE My_Kit_My_Kit_SWIFTPM_MODULE_BUNDLE()"))
        #expect(texts.source.contains("@\"My-Kit_My-Kit.bundle\""))
    }

    /// An App Clip is part of its app. Only when it is named does it start.
    @Test func startsTheAppAndNotItsClip() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("clip-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"]), clip = BuildTarget(id: "HelloObjC/Clip", name: "Clip", kind: .application, container: app.container, settings: app.settings)
        clip.sources = app.sources
        graph.add(clip); app.addDependency(clip.id, link: false)
        #expect(graph.startingApps.map(\.id) == [app.id])
        for id in [app.id, clip.id] {
            let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [id])
            #expect(plan.startingApps.map(\.target) == [id])
        }
    }

    @Test(arguments: [false, true]) func buildsExtensionsOnlyWhenAsked(extensions: Bool) throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("extension-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        graph.add(BuildTarget(id: "HelloObjC/Widget", name: "Widget", kind: .appExtension, container: app.container, settings: app.settings))
        graph.targets[app.id]?.addDependency("HelloObjC/Widget", link: false)

        func plannedDependencies(_ roots: [String]) throws -> [String] {
            _ = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild", extensions: extensions)).plan(targets: roots)
            return try #require(graph.targets[app.id]).dependencies.map(\.id)
        }
        // Asking for the extension by name always builds it.
        #expect(try plannedDependencies([app.id, "HelloObjC/Widget"]).contains("HelloObjC/Widget"))
        #expect(try plannedDependencies([app.id]).contains("HelloObjC/Widget") == extensions)
    }

    @Test func saysThatAMacAppCannotBeBuilt() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("mac-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        graph.add(BuildTarget(id: "HelloObjC/Mac", name: "Mac", kind: .unsupported, container: app.container, settings: app.settings))
        func problems(_ roots: [String]) throws -> [Diagnostic.Severity] {
            try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: roots)
                .diagnostics.filter { $0.message.contains("HelloObjC/Mac can't be built") }.map(\.severity)
        }
        #expect(try problems([app.id]) == [])
        #expect(try problems(["HelloObjC/Mac"]) == [.error])
    }

    @Test func compilesAllShadersOfATargetTogether() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("metal-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        let shaders = ["A.metal", "B.metal"].map { output + "/" + $0 }
        for shader in shaders { try "".write(toFile: shader, atomically: true, encoding: .utf8) }
        var toolchain = Toolchain()
        func plan() throws -> BuildPlan {
            let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output), toolchain: toolchain)
            let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
            graph.targets["HelloObjC/HelloObjC"]?.sources += shaders.map { SourceFile(path: $0) }
            graph.targets["HelloObjC/HelloObjC"]?.settings.set("MTL_HEADER_SEARCH_PATHS", "Shared/Shaders")
            return try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: ["HelloObjC/HelloObjC"])
        }
        #expect(try plan().diagnostics.count == 1)  // no compiler for them
        toolchain.metalCompiler = ["metalc", "--quiet"]
        let task = try #require(try plan().tasks.first { $0.command.first == "metalc" })
        #expect(task.command.suffix(2) == shaders[...])
        // Seen from the project, as in Xcode, not from where the build runs
        #expect(task.command.contains(folder.appendingPathComponent("Fixtures/HelloObjC/Shared/Shaders").path))
        #expect(task.outputs.count == 1 && task.outputs[0].hasSuffix("HelloObjC.app/default.metallib"))
    }

    /// The app lists only Outer, which uses Inner. Xcode links what is imported.
    @Test(arguments: [false, true]) func linksFrameworksThatAreOnlyImported(imports: Bool) throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("link-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        try "int a;".write(toFile: output + "/Part.m", atomically: true, encoding: .utf8)
        try (imports ? "#import <Inner/Inner.h>" : "int b;").write(toFile: output + "/Use.m", atomically: true, encoding: .utf8)
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        func project() throws -> BuildGraph { try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load) }
        let graph = try project()
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        for name in ["Inner", "Outer"] {
            let settings = try #require(try project().targets[app.id]).settings  // a copy, because settings are shared
            for (key, value) in ["PRODUCT_NAME": name, "PRODUCT_MODULE_NAME": name, "EXECUTABLE_NAME": name, "EXECUTABLE_PATH": "\(name).framework/\(name)", "WRAPPER_NAME": "\(name).framework"] { settings.set(key, value) }
            let target = BuildTarget(id: "HelloObjC/\(name)", name: name, kind: .framework, container: app.container, settings: settings)
            target.sources = [SourceFile(path: output + "/Part.m")]
            graph.add(target)
        }
        graph.targets["HelloObjC/Outer"]?.addDependency("HelloObjC/Inner", link: true)
        app.addDependency("HelloObjC/Outer", link: true)
        app.sources.append(SourceFile(path: output + "/Use.m"))
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [app.id])
        let link = try #require(plan.tasks.first { $0.description == "Link HelloObjC" }).command
        let arguments = try String(contentsOfFile: String(try #require(link.first { $0.hasSuffix("link-arguments.rsp") }).dropFirst()), encoding: .utf8)
        #expect(arguments.contains("Outer.framework/Outer"))
        #expect(arguments.contains("Inner.framework/Inner") == imports)
    }

    /// Firefox has a framework without code. It holds packages, which the app and its other frameworks use from there.
    @Test func linksAFrameworkThatOnlyHoldsPackages() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("holder-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        try "int a;".write(toFile: output + "/Words.m", atomically: true, encoding: .utf8)
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        func project() throws -> BuildGraph { try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load) }
        let graph = try project()
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        for (name, kind) in [("Words", ProductKind.packageModule), ("Holder", .framework)] {
            let settings = try #require(try project().targets[app.id]).settings
            for (key, value) in ["TARGET_NAME": name, "PRODUCT_NAME": name, "PRODUCT_MODULE_NAME": name, "EXECUTABLE_NAME": name, "EXECUTABLE_PATH": "\(name).framework/\(name)", "WRAPPER_NAME": "\(name).framework"] { settings.set(key, value) }
            let target = BuildTarget(id: "HelloObjC/\(name)", name: name, kind: kind, container: app.container, settings: settings)
            if kind != .framework { target.sources = [SourceFile(path: output + "/Words.m")] }
            graph.add(target)
        }
        graph.targets["HelloObjC/Holder"]?.addDependency("HelloObjC/Words", link: true)
        for name in ["Holder", "Words"] { app.addDependency("HelloObjC/" + name, link: true) }
        app.systemFrameworks += ["libxml2.2", "libicucore"]
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [app.id])
        func list(_ target: String, _ name: String) throws -> String {
            let link = try #require(plan.tasks.first { $0.description == "Link " + target }).command
            return try String(contentsOfFile: String(try #require(link.first { $0.hasSuffix(name) }).dropFirst()), encoding: .utf8)
        }
        let held = Set(try list("Holder", "link-objects.rsp").split(separator: "\n").map(String.init)), own = Set(try list("HelloObjC", "link-objects.rsp").split(separator: "\n").map(String.init))
        #expect(!held.isEmpty && !own.isEmpty && held.isDisjoint(with: own), "\(held) \(own)")
        let arguments = try list("HelloObjC", "link-arguments.rsp")
        // The Mac's name of a library has its version in it.
        #expect(arguments.contains("Holder.framework/Holder") && arguments.contains("\"-lxml2\""))
        // Its ICU is one library, here it is two.
        #expect(arguments.contains("\"-licui18n\"") && arguments.contains("\"-licuuc\"") && !arguments.contains("icucore"))
    }

    /// The header that Swift writes for a target names the modules its files import, so Objective-C must find those. Others are left out.
    @Test(arguments: [false, true]) func findsModulesThatSwiftImports(imports: Bool) throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("modules-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        for (file, text) in ["Use.m": "int a;", "Use.swift": imports ? "import Foundation\npublic import Logs\n" : "import Foundation\n",
                             "logs.modulemap": "module Logs { export * }", "other.modulemap": "module Other { export * }"] {
            try text.write(toFile: output + "/" + file, atomically: true, encoding: .utf8)
        }
        var toolchain = try Toolchain.load(folder.appendingPathComponent("../../examples/uikit-objc-toolchain.json").standardized.path)
        toolchain.objcInterop = true
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output), toolchain: toolchain)
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        app.sources = [SourceFile(path: output + "/Use.m"), SourceFile(path: output + "/Use.swift")]
        let maps = ["logs", "other"].map { "-fmodule-map-file=\(output)/\($0).modulemap" }
        let planner = Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild"))
        let kept = planner.withoutUnusedModuleMaps(["-DA=1"] + maps, [output + "/Use.m"], app)
        #expect(kept == ["-DA=1"] + (imports ? [maps[0]] : []))
    }

    /// Xcode finds any header of the project by its name, and knows that a framework's header is the one it was copied from.
    @Test func findsHeadersAsXcodeDoes() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("headers-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        for folder in ["/Kit", "/Mapped"] { try FileManager.default.createDirectory(atPath: output + folder, withIntermediateDirectories: true) }
        for file in ["/Kit/Kit.h", "/Kit/Hidden.h", "/Kit/Elsewhere.h", "/Mapped/Mapped.h", "/Mapped/module.modulemap", "/Kit/Part.m"] { try "".write(toFile: output + file, atomically: true, encoding: .utf8) }
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let settings = try #require(graph.targets["HelloObjC/HelloObjC"]).settings
        for (key, value) in ["PRODUCT_NAME": "Kit", "PRODUCT_MODULE_NAME": "Kit", "EXECUTABLE_NAME": "Kit", "EXECUTABLE_PATH": "Kit.framework/Kit", "WRAPPER_NAME": "Kit.framework", "SRCROOT": output] { settings.set(key, value) }
        let kit = BuildTarget(id: "HelloObjC/Kit", name: "Kit", kind: .framework, container: "HelloObjC", settings: settings)
        kit.sources = [SourceFile(path: output + "/Kit/Part.m")]
        kit.headers = [HeaderFile(path: output + "/Kit/Kit.h", visibility: .public), HeaderFile(path: output + "/Kit/Hidden.h", visibility: .project), HeaderFile(path: output + "/Mapped/Mapped.h", visibility: .public)]
        kit.projectHeaders = [output + "/Kit/Elsewhere.h", output + "/Kit/Util.h", output + "/Kit/Kit.h"]
        graph.add(kit)
        let plan = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [kit.id])
        let compile = try #require(plan.tasks.first { $0.command.contains { $0.hasSuffix("/Part.m") } }).command
        func names(_ prefix: String, _ suffix: String) throws -> String {
            let path = try #require(compile.first { $0.hasPrefix(prefix) && $0.hasSuffix(suffix) }).dropFirst(prefix.count)
            return String(decoding: try Data(contentsOf: URL(fileURLWithPath: String(path))), as: UTF8.self)
        }
        let map = try names("-I", "/Kit.hmap")
        #expect(map.contains("Kit/Hidden.h") && map.contains("Elsewhere.h"))
        // The C library's <util.h> isn't the app's header, which only "Util.h" finds.
        #expect(!map.contains("Util.h"))
        #expect(try names("-iquote", "/Kit-quoted.hmap").contains("Util.h"))
        let overlay = try names("-ivfsoverlay", "/headers.yaml")
        #expect(overlay.contains("Kit.framework/Headers/Kit.h") && overlay.contains(output + "/Kit/Kit.h") && !overlay.contains("Mapped.h"))
    }

    @Test func compilesCxxAsTheProjectAsks() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("cxx-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: output))
        let graph = try Workspace.load(folder.appendingPathComponent("Fixtures/HelloObjC").path, options: load)
        let app = try #require(graph.targets["HelloObjC/HelloObjC"])
        app.settings.set("CLANG_CXX_LANGUAGE_STANDARD", "gnu++20")
        for name in ["/Plain.cpp", "/Mixed.mm"] {
            try "int a;".write(toFile: output + name, atomically: true, encoding: .utf8)
            app.sources.append(SourceFile(path: output + name))
        }
        var toolchain = Toolchain()
        toolchain.objcInterop = true
        let plan = try Planner(graph: graph, load: LoadOptions(context: load.context, locations: load.locations, toolchain: toolchain), options: PlanOptions(tool: "simbuild")).plan(targets: [app.id])
        func command(_ name: String) throws -> [String] { try #require(plan.tasks.first { $0.command.contains(output + name) }).command }
        let plain = try command("/Plain.cpp"), mixed = try command("/Mixed.mm")
        #expect(plain.contains("-std=gnu++20") && mixed.contains("-std=gnu++20"))
        #expect(plain.contains("-D__APPLE__=1") && mixed.contains("-DSIM_APPLE_CXX=1") && !mixed.contains("-DSIM_APPLE_INT64=1"))

        // Realm's database is written for Apple's systems throughout.
        app.package = PackageTargetInfo(identity: "realm-core", name: "realm-core", directory: output)
        let realm = try Planner(graph: graph, load: LoadOptions(context: load.context, locations: load.locations, toolchain: toolchain), options: PlanOptions(tool: "simbuild")).plan(targets: [app.id])
        for name in ["/Plain.cpp", "/Mixed.mm"] {
            let command = try #require(realm.tasks.first { $0.command.contains(output + name) }).command
            #expect(Array(command[1...2]) == ["-include", "SIMAppleCxx.h"] && !command.contains("-D__APPLE__=1") && !command.contains("-DSIM_REGULAR_EXPRESSION_IVARS=1"))
        }
    }
}

/// A framework that only an app's Objective-C imports: its library is named in the object, not in a link flag.
@Test func librariesThatObjectsName() throws {
    let folder = NSTemporaryDirectory() + "linked-" + UUID().uuidString
    try FileManager.default.createDirectory(atPath: folder + "/Gadget", withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: folder) }
    try "void gadget(void);\n".write(toFile: folder + "/Gadget/Gadget.h", atomically: true, encoding: .utf8)
    try "module Gadget { header \"Gadget.h\" link \"swiftGadget\" }\n".write(toFile: folder + "/Gadget/module.modulemap", atomically: true, encoding: .utf8)
    try "#import <Gadget/Gadget.h>\nvoid use(void) { gadget(); }\n".write(toFile: folder + "/use.m", atomically: true, encoding: .utf8)
    try "void nothing(void) {}\n".write(toFile: folder + "/plain.c", atomically: true, encoding: .utf8)
    for (file, object) in [("use.m", "use.o"), ("plain.c", "plain.o")] {
        #expect(try runProcess(["clang", "-fmodules", "-fmodules-cache-path=" + folder, "-I", folder, "-c", folder + "/" + file, "-o", folder + "/" + object]).status == 0)
    }
    #expect(ToolSteps.linkedLibraries(of: folder + "/use.o") == ["swiftGadget"])
    try "\"\(folder)/plain.o\"\n\"\(folder)/use.o\"\n".write(toFile: folder + "/objects.rsp", atomically: true, encoding: .utf8)
    #expect(ToolSteps.librariesForObjectiveC(["swiftc", "@" + folder + "/objects.rsp", "-o", folder + "/app"]) == ["-lswiftGadget"])
    #expect(ToolSteps.linkedLibraries(of: folder + "/plain.o").isEmpty && ToolSteps.linkedLibraries(of: folder + "/use.m").isEmpty)
}

/// Two files with blocks that hold a C++ value of a type of their own, as Realm has.
@Test func blocksWithPrivateValues() throws {
    let folder = NSTemporaryDirectory() + "blocks-" + UUID().uuidString
    try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: folder) }
    for (name, step) in [("one", 1), ("two", 10)] {
        try """
        typedef int (^Work)();
        int run(Work);
        namespace { struct Count { int n; Count(int n) : n(n) {} Count(const Count &o) : n(o.n + \(step)) {} }; }
        int \(name)() { Count count(0); return run(^{ return count.n; }); }

        """.write(toFile: folder + "/\(name).mm", atomically: true, encoding: .utf8)
        #expect(try runProcess(["clang++", "-fblocks", "-fPIC", "-c", folder + "/\(name).mm", "-o", folder + "/\(name).mm.o"]).status == 0)
    }
    func link() throws -> Int32 { try runProcess(["clang++", "-fuse-ld=lld", "-shared", folder + "/one.mm.o", folder + "/two.mm.o", "-o", folder + "/both.so"]).status }
    func changed() throws -> [Date?] { try ["one", "two"].map { try FileManager.default.attributesOfItem(atPath: folder + "/\($0).mm.o")[.modificationDate] as? Date } }
    let times = try changed()
    for name in ["one", "two"] { ToolSteps.keepPrivateGroups(in: folder + "/\(name).mm.o") }
    #expect(try changed() == times, "so that the next build doesn't compile them again")
    #expect(try link() == 0)
}
