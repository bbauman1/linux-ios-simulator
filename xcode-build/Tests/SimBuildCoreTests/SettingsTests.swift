import Foundation
import Testing
@testable import SimBuildCore

private func scope(_ layers: [[(String, String)]], configuration: String = "Debug") -> SettingsScope {
    SettingsScope(context: SettingsContext(arch: "x86_64", configuration: configuration),
                  layers: layers.map { SettingsTable($0.map { SettingAssignment(key: $0.0, value: $0.1) }) },
                  scalars: ["SRCROOT"])
}

@Suite struct SettingsTests {
    @Test func inheritedUsesTheLayerBelow() {
        let settings = scope([[("FLAGS", "a")], [("FLAGS", "$(inherited) b")], [("FLAGS", "${FLAGS} c")]])
        #expect(settings.string("FLAGS") == "a b c")
        #expect(settings.list("FLAGS") == ["a", "b", "c"])
    }

    @Test func laterLinesInOneFileInheritFromEarlierOnes() {
        #expect(scope([[("FLAGS", "a"), ("FLAGS", "$(inherited) b")]]).list("FLAGS") == ["a", "b"])
    }

    @Test func conditionsSelectSDKArchitectureAndConfiguration() {
        let layer = [("X", "plain"), ("X[sdk=iphoneos*]", "device"), ("X[sdk=iphonesimulator*][arch=x86_64]", "simulator"),
                     ("Y", "plain"), ("Y[config=Release]", "release")]
        #expect(scope([layer]).string("X") == "simulator")
        #expect(scope([layer]).string("Y") == "plain")
        #expect(scope([layer], configuration: "Release").string("Y") == "release")
    }

    @Test func compilerSettingsBecomeFlags() {
        func flags(_ settings: [(String, String)]) -> [String] { Array(SwiftFeatures.flags(scope([settings])).dropLast(2)) }  // without what every module gets
        #expect(flags([("SWIFT_VERSION", "6.0")]).isEmpty)
        #expect(flags([("SWIFT_VERSION", "5.0")]) == ["-enable-bare-slash-regex"], "as in Xcode's own settings")
        let plain = ("SWIFT_ENABLE_BARE_SLASH_REGEX", "NO")
        #expect(flags([("SWIFT_VERSION", "5.0"), plain]).isEmpty)
        #expect(flags([("SWIFT_VERSION", "5.0"), plain, ("SWIFT_OBJC_INTEROP_MODE", "objc")]).isEmpty)
        #expect(flags([("SWIFT_VERSION", "5.0"), plain, ("SWIFT_OBJC_INTEROP_MODE", "objcxx"), ("SWIFT_STRICT_CONCURRENCY", "complete")])
            == ["-strict-concurrency=complete", "-cxx-interoperability-mode=default"])
    }

    @Test func referencesCanBeNested() {
        let settings = scope([[("ID_Debug", "dev.app"), ("CONFIGURATION", "Debug"), ("ID", "$(ID_$(CONFIGURATION))")]])
        #expect(settings.string("ID") == "dev.app")
    }

    @Test func operators() {
        let settings = scope([[("NAME", "My App 2"), ("PATH_", "/a/b/c.txt"), ("EMPTY", "")]])
        #expect(settings.expand("$(NAME:c99extidentifier)") == "My_App_2")
        #expect(settings.expand("$(NAME:rfc1034identifier:lower)") == "my-app-2")
        #expect(settings.expand("$(PATH_:file) $(PATH_:base) $(PATH_:suffix) $(PATH_:dir)") == "c.txt c .txt /a/b/")
        #expect(settings.expand("$(EMPTY:default=x:y)") == "x:y")
        #expect(settings.expand("$(MISSING:default=$(NAME))") == "My App 2")
    }

    @Test func listsKeepQuotedItemsAndPathsWithSpacesTogether() {
        let settings = scope([[("SRCROOT", "/my project")],
                              [("PATHS", #""$(SRCROOT)/a dir" $(SRCROOT)/b -DTEXT=\"x\""#)]])
        #expect(settings.list("PATHS") == ["/my project/a dir", "/my project/b", #"-DTEXT="x""#])
    }

    @Test func settingsThatReferToEachOtherDoNotHang() {
        #expect(scope([[("A", "$(B)"), ("B", "$(A)")]]).string("A") == "")
    }

    @Test func xcconfigFiles() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("xcconfig-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try "BASE = one // comment\nBOTH = base;\n".write(to: folder.appendingPathComponent("Base.xcconfig"), atomically: true, encoding: .utf8)
        try """
        #include "Base.xcconfig"
        #include? "Missing.xcconfig"
        BOTH = top $(inherited)
        URL = https:/$()/example.com
        X[sdk=iphonesimulator*] = yes
        """.write(to: folder.appendingPathComponent("Top.xcconfig"), atomically: true, encoding: .utf8)
        let diagnostics = Diagnostics()
        let table = XCConfigFile.load(folder.appendingPathComponent("Top.xcconfig").path, diagnostics: diagnostics)
        let settings = SettingsScope(context: SettingsContext(), layers: [table])
        #expect(diagnostics.all.isEmpty)
        #expect(settings.string("BASE") == "one")
        #expect(settings.string("BOTH") == "top base")
        #expect(settings.string("URL") == "https://example.com")
        #expect(settings.string("X") == "yes")
        try "KEY =\n".write(to: folder.appendingPathComponent("Secrets.template.xcconfig"), atomically: true, encoding: .utf8)
        _ = XCConfigFile.load(folder.appendingPathComponent("Secrets.xcconfig").path, diagnostics: diagnostics)
        #expect(diagnostics.all.count == 1 && diagnostics.all[0].message.contains("Secrets.template.xcconfig to copy to Secrets.xcconfig"))
    }
}

@Suite struct ParsingTests {
    @Test func openStepPropertyList() throws {
        let text = """
        // !$*UTF8*$!
        { a = 1; "b c" = (x, "y \\"z\\"", /* note */ ); d = {e = "caf\\U00e9\\n"; }; path = ../a-b/c.swift; }
        """
        let value = try OpenStepPlistParser.parse(Data(text.utf8)).dictionary
        #expect(value?["a"]?.string == "1")
        #expect(value?["b c"]?.strings == ["x", "y \"z\""])
        #expect(value?["d"]?.dictionary?["e"]?.string == "café\n")
        #expect(value?["path"]?.string == "../a-b/c.swift")
    }

    @Test func projectsCanBeWrittenAsXML() throws {
        let text = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict><key>objectVersion</key><string>77</string><key>one</key><integer>1</integer>
        <key>files</key><array><string>A.swift</string></array></dict></plist>
        """
        let value = try OpenStepPlistParser.parse(Data(text.utf8)).dictionary
        #expect(value == ["objectVersion": .string("77"), "one": .string("1"), "files": .array([.string("A.swift")])])
    }

    @Test func namesTheWorkspaceWithMissingPackages() throws {
        let folder = NSTemporaryDirectory() + "workspace-" + UUID().uuidString
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func write(_ text: String, _ name: String) throws {
            try FileManager.default.createDirectory(atPath: (folder + "/" + name).deletingLastPathComponent, withIntermediateDirectories: true)
            try text.write(toFile: folder + "/" + name, atomically: true, encoding: .utf8)
        }
        try write("""
            { objectVersion = 77; rootObject = P; objects = {
              P = {isa = PBXProject; mainGroup = G; buildConfigurationList = L; targets = (T); };
              G = {isa = PBXGroup; children = (); sourceTree = "<group>"; };
              L = {isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
              C = {isa = XCBuildConfiguration; name = Debug; buildSettings = {SDKROOT = iphoneos; PRODUCT_NAME = App; }; };
              T = {isa = PBXNativeTarget; name = App; productType = "com.apple.product-type.application"; buildConfigurationList = L;
                   buildPhases = (); dependencies = (); packageProductDependencies = (K); };
              K = {isa = XCSwiftPackageProductDependency; productName = Kit; };
            }; }
            """, "Phone/App.xcodeproj/project.pbxproj")
        try write("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"Kit\", products: [.library(name: \"Kit\", targets: [\"Kit\"])], targets: [.target(name: \"Kit\")])", "Kit/Package.swift")
        try write("public let kit = 1", "Kit/Sources/Kit/Kit.swift")
        try write("<Workspace><FileRef location=\"group:Kit\"/><FileRef location=\"group:Phone/App.xcodeproj\"/></Workspace>", "All.xcworkspace/contents.xcworkspacedata")
        func messages(_ path: String) throws -> [String] {
            try Workspace.load(folder + "/" + path, options: LoadOptions(locations: BuildLocations(root: folder + "/out"))).diagnostics.all.map(\.message)
        }
        let alone = try messages("Phone/App.xcodeproj")
        #expect(alone.contains { $0.contains("needs package product 'Kit'") } && alone.contains { $0.hasSuffix("Build that instead: \(folder)/All.xcworkspace") })
        #expect(try messages("All.xcworkspace").contains { $0.contains("Kit") } == false)
    }

    /// An example with a project of its own links its library by name. The workspace around both says who builds it.
    @Test func exampleFindsTheLibraryBesideIt() throws {
        let folder = NSTemporaryDirectory() + "example-\(getpid())"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func project(_ name: String, _ targets: String, _ rest: String) throws {
            let path = folder + "/" + name
            try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
            try """
                { objectVersion = 56; rootObject = P; objects = {
                  P = {isa = PBXProject; mainGroup = G; buildConfigurationList = L; targets = (\(targets)); };
                  G = {isa = PBXGroup; children = (); sourceTree = "<group>"; };
                  L = {isa = XCConfigurationList; buildConfigurations = (C); defaultConfigurationName = Debug; };
                  C = {isa = XCBuildConfiguration; name = Debug; buildSettings = {SDKROOT = iphoneos; PRODUCT_NAME = "$(TARGET_NAME)"; }; };
                  \(rest)
                }; }
                """.write(toFile: path + "/project.pbxproj", atomically: true, encoding: .utf8)
        }
        try project("Examples/Demo.xcodeproj", "T", """
            T = {isa = PBXNativeTarget; name = Demo; productType = "com.apple.product-type.application"; buildConfigurationList = L; buildPhases = (F); dependencies = (); };
            F = {isa = PBXFrameworksBuildPhase; files = (B); }; B = {isa = PBXBuildFile; fileRef = R; };
            R = {isa = PBXFileReference; path = Kit.framework; sourceTree = BUILT_PRODUCTS_DIR; };
            """)
        let kit = """
            T = {isa = PBXNativeTarget; name = Kit; productType = "com.apple.product-type.framework"; buildConfigurationList = L; buildPhases = (); dependencies = (); productReference = R; };
            R = {isa = PBXFileReference; path = Kit.framework; sourceTree = BUILT_PRODUCTS_DIR; };
            """
        try project("Kit.xcodeproj", "T", kit)
        try project("Other.xcodeproj", "T", kit.replacingOccurrences(of: "Kit", with: "Other"))
        try FileManager.default.createDirectory(atPath: folder + "/All.xcworkspace", withIntermediateDirectories: true)
        try "<Workspace><FileRef location=\"group:Other.xcodeproj\"/><FileRef location=\"group:Kit.xcodeproj\"/><Group location=\"group:Examples\"><FileRef location=\"group:Demo.xcodeproj\"/></Group></Workspace>"
            .write(toFile: folder + "/All.xcworkspace/contents.xcworkspacedata", atomically: true, encoding: .utf8)
        let graph = try Workspace.load(folder + "/Examples/Demo.xcodeproj", options: LoadOptions(locations: BuildLocations(root: folder + "/out")))
        #expect(graph.allTargets.map(\.name).sorted() == ["Demo", "Kit"])
        #expect(try graph.target(named: "Demo").dependencies.map(\.id) == [graph.target(named: "Kit").id])
    }

    @Test func malformedPropertyListSaysWhere() {
        #expect(throws: SimBuildError.self) { try OpenStepPlistParser.parse(Data("{\n a = ;\n}".utf8)) }
    }

    @Test func filesOnlyForSystemsWithObjectiveCAreKept() {
        #expect(ToolSteps.showObjectiveC("#if canImport(ObjectiveC)\nfunc XCTExpectFailure() { dlsym(nil, \"XCTExpectFailureWithOptionsInBlock\") }\n#endif\n")?.contains("rethrows -> R { try failingBlock() }") == true)
        #expect(ToolSteps.showObjectiveC("// Name\n#if canImport(ObjectiveC)\nimport Foundation\n#if DEBUG\n#endif\nclass A {}\n#endif\n")
            == "// Name\n#if true                 \nimport Foundation\n#if DEBUG\n#endif\nclass A {}\n#endif\n")
        for other in ["#if canImport(ObjectiveC)\nlet a = 1\n#else\nlet a = 2\n#endif", "#if canImport(ObjectiveC)\nimport ObjectiveC\n#endif",
                      "#if canImport(ObjectiveC)\nlet a = 1\n#endif\nlet b = 1\n#if DEBUG\n#endif", "import Foundation\n#if canImport(ObjectiveC)\n#endif"] {
            #expect(ToolSteps.showObjectiveC(other) == nil)
        }
    }

    @Test func filesWithAnUnfairLockSeeDarwin() {
        #expect(ToolSteps.enumerateAtOnce("e.enumerateMatches(in: s, range: r) { }") == "e._simEnumerateMatches(in: s, range: r) { }")
        #expect(ToolSteps.enumerateAtOnce("Self.enumerateMatches(pattern, in: s)") == nil)
        #expect(ToolSteps.enumerateAtOnce("detector.enumerateMatches(in: text) { result in }") == nil)
        #expect(ToolSteps.enumerateAtOnce("func enumerateMatches(in text: String, match: M) { enumerateMatches(in: text, options: [], range: r) { } }")
                == "func enumerateMatches(in text: String, match: M) { _simEnumerateMatches(in: text, options: [], range: r) { } }")
        #expect(ToolSteps.showDarwin("import Foundation\nlet t = s.st_mtimespec") == "import Darwin; import Foundation\nlet t = s.st_mtimespec")
        #expect(ToolSteps.showDarwin("#if DEBUG\n  import os\n  let n = _dyld_image_count()\n#endif") == "#if DEBUG\n  import MachO; import os\n  let n = _dyld_image_count()\n#endif")
        #expect(ToolSteps.showDarwin("import Foundation\nlet t = Darwin.close(3)") == "import Darwin; import Foundation\nlet t = Darwin.close(3)")
        #expect(ToolSteps.showDarwin("import Foundation\n// Darwin.close(3)") == nil)
        #expect(ToolSteps.showDarwin("import Foundation\nlet n = _dyld_image_count()") == "import MachO; import Foundation\nlet n = _dyld_image_count()")
        let indented = "#if DEBUG\n  import os\n  let n = _dyld_image_count()\n#endif"
        #expect(ToolSteps.showDarwin(indented)?.contains("\n  import MachO; import os\n") == true)
        #expect(ToolSteps.adaptForInterop(indented)?.contains("import MachO; import os") == true && ImportReport.requires("MachO", indented))
        #expect(ToolSteps.showDarwin("import StoreKit\nlet s: UIWindowScene") == "import StoreKit; import UIKit\nlet s: UIWindowScene")
        #expect(ToolSteps.showDarwin("import StoreKit\nimport SwiftUI\nlet s: UIWindowScene") == nil)
        // A whole file for Darwin, whose names the rest of the package uses without asking
        #expect(ToolSteps.showDarwin("#if canImport(Darwin)\nimport Darwin\nextension timespec {}\n#endif")?.contains("canImport") == false)
        #expect(ToolSteps.showDarwin("import OSLog\nvar info = mach_task_basic_info()") == "import Darwin; import OSLog\nvar info = mach_task_basic_info()")
        let source = "import Foundation\n#if canImport(Darwin)\nlet lock = os_unfair_lock()\n#endif"
        #expect(ToolSteps.showDarwin(source) == "import Darwin; import Foundation\n#if true             \nlet lock = os_unfair_lock()\n#endif")
        #expect(ToolSteps.showDarwin("import Foundation\nlet a = Darwin.ceil(b)") == "import Darwin; import Foundation\nlet a = Darwin.ceil(b)")
        #expect(ToolSteps.adaptForInterop("public import UIKit\nlet a = NSFileProviderError.noSuchItem") == "import FileProvider; public import UIKit\nlet a = NSFileProviderError.noSuchItem")
        #expect(ToolSteps.showDarwin("import Foundation\n// Not on Darwin. See com.apple.Darwin.notes") == nil)
        #expect(ToolSteps.showDarwin("#if canImport(Darwin)\nimport Darwin\n#endif") == nil)
        #expect(ToolSteps.showDarwin("#if !canImport(Darwin)\nimport CCrypto\nfunc memset_s() {}\n#endif")?.contains("#if !true ") == true)
        #expect(ToolSteps.showDarwin("#if canImport(os)\n  import os\n  let a = _dyld_image_count()\n#endif") == "#if canImport(os)\n  import MachO; import os\n  let a = _dyld_image_count()\n#endif")
        #expect(ToolSteps.hideDarwin("#if canImport(Darwin)\nimport Darwin\n#endif") == nil)
        #expect(ToolSteps.hideApple("#if canImport(Network)\n#elseif canImport(Glibc)\n#endif") == "#if false             \n#elseif canImport(Glibc)\n#endif")
        #expect(ToolSteps.hideDarwin("#if !canImport(Darwin)\nlet a = 1\n#endif") == "#if !false            \nlet a = 1\n#endif")
        let choice = "#if canImport(Darwin)\nlet l = os_unfair_lock()\n#endif\n#if canImport(Glibc)\nlet other = 1\n#endif"
        #expect(ToolSteps.showDarwin(choice)?.contains("#if false           \nlet other") == true)
        #expect(ToolSteps.adaptForInterop("#if canImport(Darwin)\n#endif\n#if canImport(Glibc) || canImport(Musl)\n#endif") == "#if canImport(Darwin)\n#endif\n#if false            || false          \n#endif")
        #expect(ToolSteps.adaptForInterop("#if canImport(Glibc)\n#endif") == nil)
        #expect(ToolSteps.adaptForInterop("text(bundle: #bundle)", hasOwnBundle: true) == "text(bundle: Foundation.Bundle.module)")
        #expect(ToolSteps.adaptForInterop("-> Date.ComponentsFormatStyle {") == "-> Date._ComponentsFormatStyle {")
        let crypto = "#if !canImport(Darwin)\n@_implementationOnly import CCryptoBoringSSL\n#endif"
        #expect(ToolSteps.adaptForInterop(crypto, hasDarwin: false) == crypto.replacingOccurrences(of: "canImport(Darwin)", with: "true             "))
        #expect(ToolSteps.adaptForInterop(crypto) == nil)
        #expect(ToolSteps.adaptForInterop("import Foundation\nfunc open(_ mode: mode_t, _ a: Darwin.mode_t)") == "import Darwin; import Foundation\nfunc open(_ mode: Foundation.mode_t, _ a: Darwin.mode_t)")
        #expect(ToolSteps.adaptForInterop("func open(_ mode: mode_t)") == nil)
        #expect(ToolSteps.rewriteSubmoduleImports("import os\nlet a = dlsym(UnsafeMutableRawPointer(bitPattern: -2), \"a\")")
            == "import os\nlet a = dlsym(UnsafeMutableRawPointer(bitPattern:  0), \"a\")")
        #expect(ToolSteps.adaptForInterop("import SwiftUI\n@Bindable var a: B", namesBindable: true) == "import SwiftUI\n@SwiftUI.Bindable var a: B")
        #expect(ToolSteps.adaptForInterop("import class Foundation.NSNumber\nimport CoreFoundation\nlet a = kCFBooleanTrue")
            == "import class Foundation.NSNumber\nimport CoreFoundation; import Foundation\nlet a = kCFBooleanTrue")
        #expect(ToolSteps.adaptForInterop("import Foundation\nlet t = Darwin.close(3)") == "import Darwin; import Foundation\nlet t = Darwin.close(3)")
        #expect(ToolSteps.adaptForInterop("import StoreKit\nfunc a(_ b: UIScene) {}") == "import StoreKit; import UIKit\nfunc a(_ b: UIScene) {}")
        #expect(ToolSteps.adaptForInterop("import StoreKit\nlet a = Product.self") == nil)
        // Foundation brings Darwin's C library along.
        #expect(ToolSteps.adaptForInterop("import Foundation\n#if canImport(Glibc)\n#endif") == "import Foundation\n#if false           \n#endif")
        #expect(ToolSteps.needsRewriterWithInterop("self.init()\nself.init(size: a)") && !ToolSteps.needsRewriterWithInterop("self.init()"))
        #expect(ToolSteps.needsRewriterWithInterop("let id = one.map { id(for: $0) }") && !ToolSteps.needsRewriterWithInterop("let id = one.map { name(for: $0) }"))
        #expect(ToolSteps.adaptForInterop("if #available(iOS 26, *) { glass() }") == "if #available(iOS 26, *), _SimIOS.runs(26, 0) { glass() }")
        #expect(ToolSteps.adaptForInterop("func a() -> some View { if #available(iOS 26, *) { return b { c } } else { return d } }") == nil)
        #expect(ToolSteps.adaptForInterop("var a: some View { if #available(iOS 26, *) { b } else { d } }")?.contains("_SimIOS.runs(26, 0) { b }") == true)
        #expect(ToolSteps.publishCombine("public import Dispatch\n  import Combine\nimport CombineX") == "public import Dispatch\n  public import Combine\nimport CombineX")
        #expect(ToolSteps.publishCombine("import Dispatch\nimport Combine") == nil)
    }

    @Test func versionChecksFollowTheSimulator() throws {
        let source = """
        if #available(iOS 26.0, macOS 26, *), isOn { }
        if #available(anyAppleOS 27.0, *) { }
        guard #available(iOS 17, *) else { return }
        guard #available(
            iOS 18.1, *) else { return }
        if #unavailable(iOS 26) { }
        if #available(macOS 26, *) { }
        """
        #expect(ToolSteps.rewriteVersionChecks(source) == """
        if #available(iOS 26.0, macOS 26, *), _SimIOS.runs(26, 0), isOn { }
        if #available(anyAppleOS 27.0, *), _SimIOS.runs(27, 0) { }
        guard #available(iOS 17, *) else { return }
        guard #available(
            iOS 18.1, *), _SimIOS.runs(18, 1) else { return }
        if !_SimIOS.runs(26, 0) { }
        if #available(macOS 26, *) { }
        """)
        #expect(ToolSteps.rewriteVersionChecks("if #available(iOS 16, *) { }") == nil)
        #expect(ToolSteps.rewriteVersionChecks(##"let message = "#available(iOS 26, *)""##) == nil)
        #expect(ToolSteps.nameBundle("let a = text(bundle: #bundle)", hasOwn: true) == "let a = text(bundle: Foundation.Bundle.module)")
        #expect(ToolSteps.nameBundle("let a = text(bundle: #bundle)", hasOwn: false) == "let a = text(bundle: Foundation.Bundle._simOwn(#dsohandle))")
        #expect(ToolSteps.nameBundle("let bundles = 1", hasOwn: true) == nil)
        #expect(ToolSteps.nameBindable("import SwiftUI\n@Bindable var a: A\nlet b = Bindable(a).name, c: Bindable<A>") == "import SwiftUI\n@SwiftUI.Bindable var a: A\nlet b = SwiftUI.Bindable(a).name, c: SwiftUI.Bindable<A>")
        #expect(ToolSteps.nameBindable("import SwiftUI\n@Perception.Bindable var a: A\nlet b = Perception.Bindable(a)") == nil)
        #expect(ToolSteps.nameBindable("@Bindable var a: A") == nil)
        #expect(ToolSteps.nameBindable("import SwiftUI\nstruct Bindable<A> {}") == nil)
    }

    @Test func filesOfOtherSystemsAreLeftOut() {
        let target = BuildTarget(id: "A", name: "A", kind: .application, container: "/p", settings: scope([
            [("EXCLUDED_SOURCE_FILE_NAMES[sdk=iphonesimulator*]", "*+macOS.swift /p/Mac/*"), ("EXCLUDED_SOURCE_FILE_NAMES[sdk=macosx*]", "*+iOS.swift"),
             ("INCLUDED_SOURCE_FILE_NAMES", "Shared.swift")]]))
        target.sources = ["/p/Bar+macOS.swift", "/p/Bar+iOS.swift", "/p/Mac/Menu.swift", "/p/Mac/Shared.swift"].map { SourceFile(path: $0) }
        XcodeProjectLoader.leaveOutFiles(of: target)
        #expect(target.sources.map(\.path) == ["/p/Bar+iOS.swift", "/p/Mac/Shared.swift"])
    }

    @Test func platformConditionsKeepTheirLength() {
        let source = "#if os(iOS) || os( macOS )\nlet a = \"os(iOS)\"\n  #elseif !targetEnvironment(simulator)\n#endif"
        let result = ToolSteps.rewritePlatformConditions(source)
        #expect(result == "#if true    || false      \nlet a = \"os(iOS)\"\n  #elseif !true                        \n#endif")
        #expect(result?.count == source.count)
        #expect(ToolSteps.rewritePlatformConditions("#if DEBUG\nmacos(iOS)\n#endif") == nil)
    }

    /// With a stand-in camera, files that use one are built as for a device, and the others as before.
    @Test func camerasAreForDevices() throws {
        let folder = NSTemporaryDirectory() + "camera-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let condition = "#if targetEnvironment(simulator)\n#endif\n"
        try Data((condition + "let a = AVCaptureSession()").utf8).write(to: URL(fileURLWithPath: folder + "/a.swift"))
        try Data(condition.utf8).write(to: URL(fileURLWithPath: folder + "/b.swift"))
        try Data(("case .camera:\n" + condition).utf8).write(to: URL(fileURLWithPath: folder + "/c.swift"))
        try Data((condition + "\n\n\n\nlet camera = 1").utf8).write(to: URL(fileURLWithPath: folder + "/d.swift"))
        try Data((condition + "func load(_ b: CVPixelBuffer) { }").utf8).write(to: URL(fileURLWithPath: folder + "/e.swift"))
        try Data("abcde".map { "\(folder)/\($0).swift" }.joined(separator: " ").utf8).write(to: URL(fileURLWithPath: folder + "/list"))
        func answers(_ hasCamera: Bool) throws -> [String] {
            try ToolSteps.prepareSources(list: folder + "/list", folder: folder + "/copies", overlay: folder + "/overlay", hasCamera: hasCamera)
            return try FileManager.default.contentsOfDirectory(atPath: folder + "/copies").filter { $0.hasSuffix(".swift") }
                .sorted { $0.suffix(7) < $1.suffix(7) }.map { try String(contentsOfFile: folder + "/copies/" + $0, encoding: .utf8).contains("#if true") ? "simulator" : "device" }
        }
        #expect(try answers(true) == ["device", "simulator", "device", "simulator", "device"])
        #expect(try answers(false) == ["simulator", "simulator", "simulator", "simulator", "simulator"])
    }

    @Test func commandsKeepTheirCharacters() {
        var plan = BuildPlan(configuration: "Debug", productsDirectory: "/out")
        plan.tasks = [BuildTask(description: "Über $x", command: ["/bin/echo", "", "a b", "it's", "é|$1", "k=v,1+2@%"], inputs: ["/in/a b:c|d$e"], outputs: ["/out/plain-1.o"])]
        let lines = plan.ninjaFile().split(separator: "\n")
        #expect(lines.contains("build /out/plain-1.o: run /in/a$ b$:c${bar}d$$e"))
        #expect(lines.contains(#"  cmd = /bin/echo '' 'a b' 'it'\''s' 'é|$$1' k=v,1+2@%"#))
        #expect(lines.contains("  desc = Über $$x"))
    }

    @Test func macOnlyScripts() {
        #expect(MacTools.used(in: "# xcrun is not needed\necho \"open the app\"\npython3 make.py").isEmpty)
        #expect(MacTools.used(in: "/usr/libexec/PlistBuddy -c Print x") == ["PlistBuddy"])
    }

    @Test func macOnlyScriptsInFiles() throws {
        let folder = NSTemporaryDirectory() + "scripts-" + UUID().uuidString
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try "#!/bin/sh\n/usr/libexec/PlistBuddy -c Print x\nopen y\n".write(toFile: folder + "/stamp.sh", atomically: true, encoding: .utf8)
        try "print('plutil')".write(toFile: folder + "/make.py", atomically: true, encoding: .utf8)
        let settings = SettingsScope(context: SettingsContext(), layers: [])
        settings.set("SRCROOT", folder); settings.set("PROJECT_DIR", folder)
        #expect(MacTools.used(in: "\"${PROJECT_DIR}\"/stamp.sh\n", settings: settings) == ["PlistBuddy"])
        #expect(MacTools.used(in: "sh stamp.sh; python3 make.py", settings: settings) == ["PlistBuddy"])
        #expect(MacTools.used(in: "python3 make.py", settings: settings).isEmpty)
    }
    @Test func networkLibrariesStayOnSockets() {
        let file = "#if canImport(Network)\nimport NIOTransportServices\n#endif\n"
        #expect(ToolSteps.hideNetwork(file)?.hasPrefix("#if false ") == true && ToolSteps.adaptForInterop(file)?.hasPrefix("#if false ") == true)
        #expect(ToolSteps.hideNetwork("#if canImport(Network)\nimport Network\n#endif\n") == nil)
    }
    @Test func foundationIsAsLenientAsTheFrameworkBesideIt() {
        let file = "@preconcurrency import AVFoundation\nimport Foundation\nvar observer: NSObjectProtocol?\n"
        #expect(ToolSteps.relaxFoundation(file) == "@preconcurrency import AVFoundation\n@preconcurrency import Foundation\nvar observer: NSObjectProtocol?\n")
        #expect(ToolSteps.relaxFoundation("import AVFoundation\nimport Foundation\nvar observer: NSObjectProtocol?\n") == nil)
        #expect(ToolSteps.relaxFoundation("@preconcurrency import OwnLibrary\nimport Foundation\nvar observer: NSObjectProtocol?\n") == nil)
    }
}
