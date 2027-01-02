import Foundation
import Testing
@testable import SimBuildCore

/// Reads a package through the command, as a project would.
@Suite struct ManifestTests {
    private func targets(_ manifest: String, _ files: [String: String] = [:]) throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("manifest-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for name in ["Mac", "Other", "Atoms"] {
            try FileManager.default.createDirectory(atPath: "\(folder)/Sources/\(name)", withIntermediateDirectories: true)
            try "\(name == "Atoms" ? "import Builtin\n" : "import Foundation\n")let x = 1\n".write(toFile: "\(folder)/Sources/\(name)/File.swift", atomically: true, encoding: .utf8)
        }
        for (path, text) in files {
            try FileManager.default.createDirectory(atPath: ("\(folder)/\(path)" as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            try text.write(toFile: "\(folder)/\(path)", atomically: true, encoding: .utf8)
        }
        try manifest.write(toFile: folder + "/Package.swift", atomically: true, encoding: .utf8)
        try #"{ "implicitImports": ["FoundationNetworking"], "foundationSources": ["Shadow.swift"] }"#.write(toFile: folder + "/toolchain.json", atomically: true, encoding: .utf8)
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", folder, "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
        // Compiler arguments are in files beside the plan.
        let arguments = Files.allFiles(folder + "/out/Intermediates").filter { $0.hasSuffix(".rsp") }.compactMap(readText)
        return try String(contentsOfFile: folder + "/out/plan.json", encoding: .utf8) + arguments.joined(separator: "\n")
    }

    @Test func manifestsSeeMacOS() throws {
        let plan = try targets("""
        // swift-tools-version: 5.9
        import PackageDescription
        #if os(Linux)
        #error("Linux is not supported")
        #endif
        #if os(macOS) && canImport(Darwin)
        let name = "Mac"
        #else
        let name = "Other"
        #endif
        let package = Package(name: "P", targets: [.target(name: name), .target(name: "Atoms")])
        """)
        #expect(plan.contains("Swift module Mac") && !plan.contains("Swift module Other"))
        // Only the target that uses Foundation gets the modules and files that complete it.
        #expect(plan.components(separatedBy: "/Shadow.swift\"\n").count == 2)
        #expect(plan.components(separatedBy: "FoundationNetworking").count == 2)
    }

    /// swift-syntax 600, whose tools version is 5.8, does not compile when its modules know that they are one package.
    @Test(arguments: ["5.8", "5.9", "6.0", "5.10"]) func onlyNewerPackagesNameThemselves(_ version: String) throws {
        let plan = try targets("""
        // swift-tools-version: \(version)
        import PackageDescription
        let package = Package(name: "P", targets: [.target(name: "Mac")])
        """)
        #expect(plan.contains("-package-name") == (version != "5.8"))
    }

    /// Metal libraries leave their shaders out of the target and let a plugin compile them.
    @Test func shadersOfABuildPluginAreCompiled() throws {
        let plan = try targets("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "P", targets: [
          .target(name: "Mac", exclude: ["Shaders"], plugins: [.plugin(name: "Shade")]), .plugin(name: "Shade", capability: .buildTool())])
        """, ["Sources/Mac/Shaders/Lit.metal": "#include <metal_stdlib>\n#include \"Lit.h\"\n", "Sources/Mac/Shaders/Lit.h": "#define LIT 1\n",
              "Tests/MacTests/Other.metal": "#include <metal_stdlib>\n", "Plugins/Shade/plugin.swift": "import PackagePlugin // runs metal\n"])
        #expect(plan.contains("Shaders/Lit.metal") && !plan.contains("Other.metal"))
    }

    /// The plugin's script would have said where they are.
    @Test func headersOfABuildPluginsShaders() throws {
        let folder = NSTemporaryDirectory().appending(path: "shader-headers-\(getpid())"), target = folder.appending(path: "Sources/Kit")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (path, text) in ["Sources/Kit/Shaders/Lit.metal": "#include <metal_stdlib>\n#include \"Lit.h\"\n#include \"Common.h\"\n#include \"math/Wave.h\"\n",
                             "Sources/Kit/Shaders/Lit.h": "", "Sources/Kit/Shared/Common.h": "", "Include/math/Wave.h": ""] { try Files.writeIfChanged(text, to: folder.appending(path: path)) }
        #expect(PackageLoader.shaderHeaderFolders(target: target, package: folder) == [target.appending(path: "Shared"), folder.appending(path: "Include")])
    }

    @Test func aTargetCanBeTheWholePackage() throws {
        let plan = try targets("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "P", targets: [.target(name: "Whole", path: ".")])
        """)
        #expect(plan.contains("/Sources/Mac/File.swift\"") && !plan.contains("/Package.swift\"\n"))
    }

    @Test func fallsBackToLinux() throws {
        let plan = try targets("""
        // swift-tools-version: 5.9
        import PackageDescription
        #if os(macOS)
        import Darwin
        let name = "Mac"
        #else
        import Glibc
        let name = "Other"
        #endif
        let package = Package(name: "P", targets: [.target(name: name)])
        """)
        #expect(plan.contains("Swift module Other"))
    }

    @Test func extraModulesGoToTheirUsers() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("extra-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "P", targets: [
            .target(name: "Low"), .target(name: "Middle", dependencies: ["Low"]), .target(name: "High", dependencies: ["Middle"]), .target(name: "Asks"), .target(name: "Debugs")])
        """, to: folder + "/Package.swift")
        try Files.writeIfChanged("#if DEBUG\nimport Darwin\n#endif\n", to: folder + "/Sources/Debugs/File.swift")
        try Files.writeIfChanged("#if canImport(Darwin)\nimport Darwin\n#endif\n", to: folder + "/Sources/Low/File.swift")
        try Files.writeIfChanged("import Darwin\n", to: folder + "/Sources/Middle/File.swift")
        try Files.writeIfChanged("let x = 1\n", to: folder + "/Sources/High/File.swift")
        try Files.writeIfChanged("import Foundation\nvar boot: [Int32] = [CTL_KERN, KERN_BOOTTIME]\n", to: folder + "/Sources/Asks/File.swift")
        try Files.writeIfChanged(#"{ "modulePathsWhenImported": { "Darwin": ["only-darwin"] } }"#, to: folder + "/toolchain.json")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", folder, "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
        let users = Files.allFiles(folder + "/out/Intermediates").filter { $0.hasSuffix("arguments.rsp") && readText($0)?.contains("only-darwin") == true }
        // Asks uses the system by the C library's names, which Apple's Foundation brings along.
        #expect(users.count == 4 && !users.contains { $0.contains("/Low") }, "\(users)")
        #expect(!Files.allFiles(folder + "/out/Intermediates").contains { readText($0)?.contains("bare-slash") == true }, "packages ask for /regex/ themselves")
    }
}

@Suite struct SubmoduleImportTests {
    @Test func entitiesBelongToNoActor() {
        let mood = "@frozen public enum Mood: String { case a }\nstruct Moody {}", other = "extension Mood: AppEnum {\n}\n@AppEntity(schema: .audio.album)\nstruct Album {\n}\n@AppEnum(schema: .a.b) enum C: String {}\nstruct D: AppEntity {}"
        let changed = Dictionary(uniqueKeysWithValues: ToolSteps.freeEntities([("a", mood), ("b", other), ("c", "struct Plain {}")]))
        #expect(changed["a"] == "@frozen nonisolated public enum Mood: String { case a }\nstruct Moody {}")
        #expect(changed["b"] == "nonisolated extension Mood: AppEnum {\n}\n@AppEntity(schema: .audio.album)\nstruct Album: AppEntity {\n}\n@AppEnum(schema: .a.b) enum C: String, AppEnum {}\nstruct D: AppEntity {}")
        #expect(changed["c"] == nil)
    }

    @Test func importsTheWholeModule() {
        let text = "import UIKit.UIImage // image\n@preconcurrency import Foundation.NSURL\nimport struct Foundation.URL\nimport Darwin.C\nimport os.log\nlet a = UIKit.UIImage()"
        #expect(ToolSteps.rewriteSubmoduleImports(text)
            == "import UIKit         // image\n@preconcurrency import Foundation      \nimport struct Foundation.URL\nimport Darwin.C\nimport os.log\nlet a = UIKit.UIImage()")
        #expect(ToolSteps.rewriteSubmoduleImports("import UIKit\n") == nil)
        #expect(ToolSteps.rewriteSubmoduleImports("import MachO.dyld") == "import MachO     ")
        #expect(ToolSteps.rewriteSubmoduleImports("#if canImport(FoundationNetworking)\nimport FoundationNetworking\n#endif") == nil)
        #expect(ToolSteps.rewriteSubmoduleImports("#if canImport(FoundationNetworking)\nextension URLSession { struct AsyncBytes {} }\n#endif")?.hasPrefix("#if false ") == true)
        #expect(ToolSteps.rewriteSubmoduleImports("internal import CoreImage.CIFilterBuiltins") == "public   import CoreImage                 ")
        #expect(ToolSteps.rewriteSubmoduleImports("import SceneKit.ModelIO") == "import SceneKit; import ModelIO")
        #expect(ToolSteps.writeKeyPaths("a(#keyPath(AVPlayerItem.status), #keyPath(AVPlayer.currentItem.duration), #keyPath(Model.name))")
                == "a(\"status\", \"currentItem.duration\", #keyPath(Model.name))")
        #expect(ToolSteps.writeKeyPaths("#keyPath(Model.name)") == nil)
        #expect(ToolSteps.rewriteSubmoduleImports("import SwiftUICore\n@preconcurrency import SwiftUICore\nimport UIKit.UIImage") == "import SwiftUI\n@preconcurrency import SwiftUI\nimport UIKit        ")
        #expect(ToolSteps.rewriteSubmoduleImports("// import SwiftUICore is an error") == nil)
        #expect(ToolSteps.rewriteSubmoduleImports("#if canImport(CoreML.MLState) && os(iOS)\n#elseif canImport(Foundation.NSTask)")
            == "#if canImport(CoreML) && os(iOS)\n#elseif canImport(Foundation.NSTask)")
        #expect(ToolSteps.rewriteSubmoduleImports("import CoreData.NSFetchRequest") == "import CoreData               ")
        #expect(ToolSteps.qualifyNetworking("let a: Foundation.URLRequest, b: Foundation.URL") == "let a: FoundationNetworking.URLRequest, b: Foundation.URL")
        #expect(ToolSteps.qualifyNetworking("import Foundation") == nil)
        #expect(ToolSteps.nameErrorCodes("URLError.Code(rawValue: 1)") == "URLError.Code(_number: 1)")
        #expect(ToolSteps.importUIKit("import Foundation\n@preconcurrency import StoreKit // shop") == "import Foundation\n@preconcurrency import StoreKit; import UIKit // shop")
        #expect(ToolSteps.importUIKit("import StoreKit\nimport UIKit") == nil)
        #expect(ToolSteps.importUIKit("import StoreKitTest") == nil)
        #expect(ToolSteps.importUIKit("import SwiftUI") == nil)
        #expect(ToolSteps.importUIKit("import SwiftUI", checksMembers: true) == "import SwiftUI; import UIKit")
        #expect(ToolSteps.importUIKit("public import SwiftUI", checksMembers: true) == "public import SwiftUI; public import UIKit")
        let newer = "// swift-tools-version: 6.4\nlet package = Package(name: \"A\", platforms: [.iOS(.v27), .macOS(.v26)])"
        #expect(PackageLoader.withToolsVersion(.init(major: 6, minor: 3), newer) == "// swift-tools-version:6.3\nlet package = Package(name: \"A\", platforms: [.iOS(\"27.0\"), .macOS(.v26)])")
        let helper = "extension Named where Self: NSManagedObject {\n  static func one(in c: Context) -> Self { self.init(context: c) }\n  static func two() -> Self { let a = self.init(context: c); return a }\n  init(x: Int) { self.init(context: c) }\n}"
        #expect(ToolSteps.makeManagedObjects(helper) == helper.replacingOccurrences(of: "Self { self.init", with: "Self { self._made").replacingOccurrences(of: "= self.init", with: "= self._made"))
        #expect(ToolSteps.makeManagedObjects(helper.replacingOccurrences(of: "NSManagedObject", with: "Other")) == nil)
        #expect(ToolSteps.yieldObsolete("  @available(iOS, obsoleted: 15, message: \"Old\")\n  @ViewBuilder public func a() {}\n@available(iOS, obsoleted: 15) struct B {}")
            == "  @_disfavoredOverload @available(iOS, obsoleted: 15, message: \"Old\")\n  @ViewBuilder public func a() {}\n@available(iOS, obsoleted: 15) struct B {}")
        let library = LinuxLibrary("https://example.com/a/pod-archive-onnxruntime-c-1.24.2.zip")
        #expect(library?.version == "1.24.2" && LinuxLibrary("https://example.com/other-1.24.2.zip") == nil)
        #expect(ToolSteps.showNetworking("import Foundation\nlet m: CFHTTPMessage; s.property(forKey: kCFName as Stream.PropertyKey)") == "import Foundation; import CFNetwork\nlet m: CFHTTPMessage; s.property(forKey: Stream.PropertyKey(kCFName))")
        #expect(ToolSteps.showNetworking("import Foundation\nlet m = kCFName as String") == nil)
        let color = ("a.swift", "import Foundation\nimport SwiftUI\nlet c = Color(paint)")
        #expect(ToolSteps.bringUIKit([color])?.1 == "import Foundation\nimport SwiftUI; import UIKit\nlet c = Color(paint)")
        #expect(ToolSteps.bringUIKit([color, ("b.swift", "import SwiftUI\nimport UIKit")]) == nil)
        #expect(ToolSteps.bringUIKit([("a.swift", "public import SwiftUI\nlet c = Color(paint)\nlet d = Color(uiColor: e)")])?.1.hasPrefix("public import SwiftUI; public import UIKit\n") == true)
        #expect(ToolSteps.bringUIKit([("a.swift", "import SwiftUI\nlet c = Color(\"paint\")")]) == nil)
    }

    /// Also where the compiler answers questions about iOS by itself, so files that import only StoreKit see UIKit too.
    @Test(arguments: [false, true]) func importsUIKitForEveryCompiler(keepsConditions: Bool) throws {
        let folder = NSTemporaryDirectory() + "imports-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("import StoreKit", to: folder + "/shop.swift")
        try Files.writeIfChanged(folder + "/shop.swift", to: folder + "/list")
        try ToolSteps.prepareSources(list: folder + "/list", folder: folder + "/copies", overlay: folder + "/overlay", keepConditions: keepsConditions, hasUIKit: true)
        let copies = try FileManager.default.contentsOfDirectory(atPath: folder + "/copies").filter { $0.hasSuffix("shop.swift") }
        #expect(try copies.map { try String(contentsOfFile: folder + "/copies/" + $0, encoding: .utf8) } == ["import StoreKit; import UIKit"])
    }

    /// SwiftPM gives up when a compiled package can't be downloaded. What it found until then is still used.
    @Test func packagesBesideOthersAreFoundAfterAFailedDownload() throws {
        let folder = NSTemporaryDirectory() + "state-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for package in ["scratch/checkouts/Net", "Utils"] { try Files.writeIfChanged("", to: folder + "/\(package)/Package.swift") }
        try Files.writeIfChanged("""
        {"object": {"dependencies": [
            {"packageRef": {"identity": "net", "kind": "remoteSourceControl", "location": "https://example.com/Net"}, "subpath": "Net"},
            {"packageRef": {"identity": "utils", "kind": "fileSystem", "location": "\(folder)/Utils"}, "subpath": "utils"}]}}
        """, to: folder + "/scratch/workspace-state.json")
        #expect(PackageLoader.checkouts(in: folder + "/scratch").map(\.path) == [folder + "/scratch/checkouts/Net", folder + "/Utils"])
        // Plugins that collect licenses find both where Xcode has them, also the second time.
        for _ in 0..<2 { try PackageLoader.showPackages(of: folder + "/scratch", in: folder + "/SourcePackages") }
        #expect(Files.exists(folder + "/SourcePackages/workspace-state.json") && Files.exists(folder + "/SourcePackages/checkouts/Net/Package.swift"))
    }

    @Test func packageComesBeforeProjectsMadeFromIt() throws {
        let folder = NSTemporaryDirectory() + "made-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("{ }", to: folder + "/_Pods.xcodeproj/project.pbxproj")
        #expect(try Workspace.find(folder).hasSuffix("_Pods.xcodeproj"))
        try Files.writeIfChanged("", to: folder + "/Package.swift")
        try Files.writeIfChanged("\"Kit::SwiftPMPackageDescription\" = { }", to: folder + "/Kit.xcodeproj/project.pbxproj")
        #expect(try Workspace.find(folder) == folder)
        try Files.writeIfChanged("{ }", to: folder + "/App.xcodeproj/project.pbxproj")
        #expect(try Workspace.find(folder).hasSuffix("App.xcodeproj"))
    }

    @Test func relaxesActorsForSwift5() {
        #expect(ToolSteps.relaxActors("@MainActor\n@Observable public final class A {\n  @MainActor private(set) var b = 1\n}")
            == "@preconcurrency @MainActor\n@Observable public final class A {\n  @preconcurrency @MainActor private(set) var b = 1\n}")
        #expect(ToolSteps.relaxActors("@preconcurrency @MainActor class A {}\n@MainActor @preconcurrency class B {}") == nil)
        #expect(ToolSteps.relaxActors("@MainActor extension A { func b(_ c: @escaping @MainActor () -> Void) { Task { @MainActor in c() } } }") == nil)
    }

    @Test func findsFoldersInTheWrongCase() throws {
        let folder = NSTemporaryDirectory() + "case-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/Bucketlist", withIntermediateDirectories: true)
        try Files.writeIfChanged("", to: folder + "/Bucketlist/App.swift")
        #expect(Files.onDisk(folder + "/BucketList/app.swift") == folder + "/Bucketlist/App.swift")
        #expect(Files.onDisk(folder + "/Other/App.swift") == folder + "/Other/App.swift")
    }

    @Test func findsDownloadedLibraries() throws {
        let folder = NSTemporaryDirectory() + "binary-\(UUID().uuidString)"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let library = folder + "/.build/artifacts/audiokit/ogg/ogg.xcframework"
        try FileManager.default.createDirectory(atPath: library, withIntermediateDirectories: true)
        #expect(PackageLoader.downloaded("ogg", package: folder + "/.build/checkouts/AudioKit") == library)
        #expect(PackageLoader.downloaded("opus", package: folder + "/.build/checkouts/AudioKit") == nil)
        #expect(PackageLoader.downloaded("ogg", package: "/Projects/Player/AudioKit", project: folder) == library)
    }
    @Test func holdsTimers() {
        let text = """
            private weak var old: DispatchSourceTimer?
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.setEventHandler { [weak self, weak timer] in guard let self, let timer else { return } }
            view.act { [weak view, weak self] in }
            """
        let changed = ToolSteps.holdTimers(text)
        #expect(changed?.contains("private var old: DispatchSourceTimer?") == true)
        #expect(changed?.contains("{ [weak self, timer = Optional(timer)] in") == true)
        #expect(changed?.contains("[weak view, weak self]") == true)
        #expect(ToolSteps.holdTimers("weak var a: B?") == nil)
    }

    /// Linux's takes the empty ending of a backup for the command.
    @Test func changesFilesInPlaceAsOnAMac() throws {
        let folder = NSTemporaryDirectory() + "sed-\(getpid())"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("one two", to: folder + "/a b.txt")
        try Files.writeIfChanged("sed -i '' 's/one/1/' 'a b.txt'; sed -i 's/two/2/' 'a b.txt'; sed -i '' -e 's/1/3/' 'a b.txt'", to: folder + "/edit.sh")
        let spec = ScriptSpec(shell: "/bin/sh", script: folder + "/edit.sh", directory: folder, environment: [:], outputs: [])
        try JSONEncoder().encode(spec).write(to: URL(fileURLWithPath: folder + "/spec.json"))
        try ToolSteps.runScript(spec: folder + "/spec.json", stamp: folder + "/stamp")
        #expect(readText(folder + "/a b.txt") == "3 2")
    }
    @Test func writesOptionalsWithParentheses() {
        let spell = ToolSteps.spellOptionals
        #expect(spell("let a: any Store? = nil, b: [any Box<Int>?]") == "let a: (any Store)? = nil, b: [(any Box<Int>)?]")
        #expect(spell("func f(_ a: any A.B?) -> any Error? { x as? any C? }") == "func f(_ a: (any A.B)?) -> (any Error)? { x as? (any C)? }")
        #expect(spell("let a = \"x\"; let b: any Store?") == "let a = \"x\"; let b: (any Store)?")
        for same in ["let a: (any Store)?", "print(\"Well: any Questions?\")", "// as: any Store?", "let t = \"\"\"\nAnd, any Questions?\n\"\"\"", "let a: any Store"] { #expect(spell(same) == nil) }
    }

    @Test func findsPackagesNamedByAPath() {
        #expect(PackageLoader.neighbours(in: """
            .package(path: "../Radio"), .package(name: "Old", path: "../../Kits/Old"), .package(path: "/opt/Fixed"),
            .package(url: "https://example.com/a.git", from: "1.0.0"), .target(name: "A", path: "Sources"), .package(
                path: "Inner")
            """) == ["../Radio", "../../Kits/Old", "Inner"])
    }

    @Test func readsManifestsForNewerTools() {
        let manifest = "// Copyright\n\n// swift-tools-version: 6.4\nimport PackageDescription"
        #expect(PackageLoader.toolsVersion(manifest) == .init(major: 6, minor: 4))
        #expect(PackageLoader.toolsVersion("// swift-tools-version:5.10.1") == .init(major: 5, minor: 10))
        #expect(PackageLoader.withToolsVersion(.init(major: 6, minor: 3), manifest) == "// Copyright\n\n// swift-tools-version:6.3\nimport PackageDescription")
        #expect(PackageLoader.withToolsVersion(.init(major: 6, minor: 3), "// swift-tools-version:6.4\nplatforms: [.iOS(.v27), .macOS(.v27_1), .tvOS(.v26)]")
            == "// swift-tools-version:6.3\nplatforms: [.iOS(\"27.0\"), .macOS(\"27.1\"), .tvOS(.v26)]")
    }
}

@Suite struct WalkTests {
    /// A folder with another package in it is left out, but a source file may be called Package.swift too.
    @Test func onlyManifestsMarkPackages() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("walk-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("struct Package {}\n", to: folder + "/Shop/Package.swift")
        try Files.writeIfChanged("// swift-tools-version: 6.0\nimport PackageDescription\n", to: folder + "/Vendored/Package.swift")
        try Files.writeIfChanged("let a = 1\n", to: folder + "/Vendored/Sources/A.swift")
        #expect(Files.walk(folder) == ["Shop/Package.swift"])
    }

    @Test func compiledLibrariesWithSource() {
        let found = PackageLoader.libraryRelease("https://github.com/airbnb/lottie-ios/releases/download/4.4.0/Lottie-Xcode-15.2.xcframework.zip")
        #expect(found?.repository == "airbnb/lottie-ios" && found?.tag == "4.4.0")
        #expect(PackageLoader.libraryRelease("https://github.com/other/library/releases/download/1.0/Library.xcframework.zip") == nil)
    }
    @Test func packagesOfTestsAreLeftOut() {
        let graph = BuildGraph(diagnostics: Diagnostics()), app = BuildTarget(id: "P/App", name: "App", kind: .application, container: "", settings: SettingsScope(context: SettingsContext(), layers: [])), tests = BuildTarget(id: "P/Tests", name: "Tests", kind: .unitTestBundle, container: "", settings: SettingsScope(context: SettingsContext(), layers: []))
        graph.add(app); graph.add(tests)
        app.packageProducts = [PackageProductReference(product: "Cards", package: "cards")]
        tests.packageProducts = [PackageProductReference(product: "Cards", package: "cards"), PackageProductReference(product: "Snapshots", package: "snapshots")]
        let packages = ["cards", "snapshots", "unnamed"].map { RemotePackage(url: "https://example.com/\($0).git", requirement: [:]) }
        #expect(Workspace.packagesOfApps(packages, graph).map(\.url) == [packages[0].url, packages[2].url])
        // A product without its package could come from any of them.
        app.packageProducts.append(PackageProductReference(product: "Other", package: nil))
        #expect(Workspace.packagesOfApps(packages, graph).count == 3)
    }
}
