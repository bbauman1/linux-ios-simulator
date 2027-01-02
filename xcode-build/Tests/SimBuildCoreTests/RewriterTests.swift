import Foundation
import Testing
@testable import SimBuildCore

@Suite struct RewriterTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("rewriter-\(UUID().uuidString)").path

    private func simbuild(_ command: String) throws -> ProcessResult {
        try runProcess([Bundle.main.bundlePath + "/simbuild", command, folder + "/Package", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
    }

    @Test func rewritesModulesThatNeedIt() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        // Takes out @objc, and turns the word GREETING into what another file says.
        try Files.writeIfChanged("""
        import json, os, sys
        a = dict(zip(sys.argv[2::2], sys.argv[3::2])); assert sys.argv[1] == "extra"
        paths = open(a["--sources"]).read().split("\\n")[:-1]
        texts = {p: open(p).read() for p in paths}
        assert not any("os(iOS)" in t for t in texts.values())
        if "STOP" in "".join(texts.values()): sys.exit("cannot rewrite " + a["--module"])
        word = next(t for t in texts.values() if "// word: " in t).split("// word: ")[1].split()[0]
        done = {}
        for p, t in texts.items():
            new = t.replace("@objc", "     ").replace("GREETING", word)
            if new != t:
                done[p] = os.path.join(a["--output"], os.path.basename(p)); open(done[p], "w").write(new)
        json.dump(done, open(a["--map"], "w"))
        """, to: folder + "/rewrite.py")
        try Files.writeIfChanged(#"{ "sourceRewriter": ["python3", "$(TOOLCHAIN_FILE_DIR)/rewrite.py", "extra"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "Package", targets: [.executableTarget(name: "Tool", dependencies: ["Plain"]), .target(name: "Plain")])
        """, to: folder + "/Package/Package.swift")
        try Files.writeIfChanged("public let plain = \"GREETING\"\n", to: folder + "/Package/Sources/Plain/Plain.swift")
        try Files.writeIfChanged("// word: hello\n", to: folder + "/Package/Sources/Tool/Word.swift")
        try Files.writeIfChanged("""
        import Plain
        #if os(iOS)
        final class Button { @objc func tap() -> String { "GREETING" } }
        #endif
        print(Button().tap(), plain, #line)
        """, to: folder + "/Package/Sources/Tool/main.swift")

        func run() throws -> String {
            let build = try simbuild("build")
            #expect(build.status == 0, "\(build.output)\(build.errors)")
            let plan = try JSONDecoder().decode(BuildPlan.self, from: Data(contentsOf: URL(fileURLWithPath: folder + "/out/plan.json")))
            let link = try #require(plan.tasks.first { $0.description == "Link Tool" })
            return try runProcess([link.outputs[0]]).output
        }
        #expect(try run() == "hello GREETING 5\n")
        // Only the other file changes, but this one has to be compiled again.
        try Files.writeIfChanged("// word: goodbye\n", to: folder + "/Package/Sources/Tool/Word.swift")
        #expect(try run() == "goodbye GREETING 5\n")

        try Files.writeIfChanged("// word: a STOP\n", to: folder + "/Package/Sources/Tool/Word.swift")
        let failed = try simbuild("build")
        #expect(failed.status != 0 && (failed.output + failed.errors).contains("cannot rewrite Tool"))
    }
}

@Suite struct NeedsRewriterTests {
    @Test(arguments: [("import UIKit", true), ("import SwiftUI\nlet pad = UIDevice.current", true), ("@objc func tap() {}", true),
                      ("import Foundation\nextension Item { override var description: String { \"\" } }", true),
                      ("struct Row {\n  let id: Int\n  private var open = false\n}", true), ("struct Row {\n  let id: Int\n  private var open: Bool?\n}", true),
                      ("import SwiftUI\nlet width:UIScreen? = nil", true), ("struct Row {\n  private let id: Int\n  private var open: Bool { true }\n}", false),
                      ("import SwiftUI\nextension View { func a() -> some View { if #available(iOS 26, *) { return b() }; return self } }", true),
                      ("let a = b.contains { x < $0 && y < $1 && z < $2 }", true), ("let a = b.sorted { $0 < $1 }", false),
                      ("func a(_ r: @escaping R) { b(Observations(r)) }", true), ("let a = Observations { m.x }", false),
                      ("@MainActor struct A {\n  static let key = \"k\"\n}", true),
                      ("struct R { init(f: @escaping F = R.go) {}\n  @concurrent static func go() async {} }", true), ("struct R { init(f: @escaping F = { }) {}\n  @concurrent static func go() async {} }", false),
                      ("func a() -> (n: Int, part: Double)? { return (1, x) }", true), ("func a() -> (Int, CGFloat)? { return (1, x) }", true), ("func a() -> (Int, Double) { return (1, x) }", false),
                      ("import SwiftUI\nstruct V: View { let myUIName = 1 }", false)])
    func sources(text: String, expected: Bool) { #expect(ToolSteps.needsRewriter(text) == expected) }

    @Test(arguments: [("open override func addOperation(_ block: @escaping @Sendable () -> Void) {}", true), ("override func addOperation(_ work: () -> Void) {}", true),
                      ("override func addOperation(_ op: Operation) {}", false), ("queue.addOperation { run() }", false)])
    func queueOverride(text: String, expected: Bool) { #expect(ToolSteps.overridesAddOperation(text) == expected) }

    @Test func bundlesThatFindTextsThemselves() {
        #expect(ToolSteps.overridesLocalizedString("nonisolated override func localizedString(forKey key: String, value: String?, table: String?) -> String {"))
        #expect(!ToolSteps.overridesLocalizedString("override func draw() { bundle.localizedString(forKey: key, value: nil, table: nil) }"))
    }

    @Test func tokensOfNotificationsInDeinit() {
        let text = """
            private var tokens: [NSObjectProtocol] = []
            var other: NSObjectProtocol?
            private var one: (any NSObjectProtocol)?
            deinit { if let one { center.removeObserver(one) }; tokens.forEach(center.removeObserver) }
            """
        #expect(ToolSteps.freeTokens(text) == text.replacing("private var tokens", with: "nonisolated(unsafe) private var tokens").replacing("private var one", with: "nonisolated(unsafe) private var one"))
        #expect(ToolSteps.freeTokens("var token: NSObjectProtocol?\ndeinit {}") == nil)
    }
}

@Suite struct LinuxPackageTests {
    /// C's names come from other modules with the Objective-C compiler, so packages aren't asked to import the right one.
    @Test(arguments: [(false, true), (true, false)])
    func memberImports(objcInterop: Bool, expected: Bool) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("members-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "Strict", targets: [.target(name: "Strict", swiftSettings: [.enableUpcomingFeature("MemberImportVisibility"), .enableUpcomingFeature("ExistentialAny")])])
        """, to: folder + "/Package.swift")
        try Files.writeIfChanged("let one = 1\n", to: folder + "/Sources/Strict/One.swift")
        var toolchain = Toolchain(); toolchain.objcInterop = objcInterop
        let load = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder + "/out"), toolchain: toolchain)
        let graph = try Workspace.load(folder, options: load), target = try #require(graph.targets.values.first { $0.name == "Strict" })
        _ = try Planner(graph: graph, load: load, options: PlanOptions(tool: "simbuild")).plan(targets: [target.id])
        let file = try #require(Files.walk(folder + "/out", skip: { _ in false }).first { $0.hasSuffix("/arguments.rsp") })
        let arguments = try #require(readText(folder + "/out/" + file))
        #expect(arguments.contains("ExistentialAny") && arguments.contains("MemberImportVisibility") == expected)
    }

    /// The simulator answers `#if os(iOS)` with yes, except in packages that the toolchain file lists.
    @Test(arguments: [("", "ios with-ios"), (#""linuxPackages": ["plain"]"#, "linux with-linux"),
                      (#""linuxPackages": ["plain"], "linuxPackageModulePaths": { "plain": ["extra"] }"#, "linux with-linux extra")])
    func platform(keys: String, expected: String) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("linux-\(UUID().uuidString)/Plain").path
        defer { try? FileManager.default.removeItem(atPath: folder.deletingLastPathComponent) }
        try Files.writeIfChanged("{ \(keys) }", to: folder + "/toolchain.json")
        try Files.writeIfChanged("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "Plain", targets: [.executableTarget(name: "Tool", swiftSettings: [
            .define("WITH_IOS", .when(platforms: [.iOS])), .define("WITH_LINUX", .when(platforms: [.linux]))])])
        """, to: folder + "/Package.swift")
        try Files.writeIfChanged("""
        #if os(iOS)
        let system = "ios"
        #elseif os(Linux)
        let system = "linux"
        #endif
        #if WITH_IOS
        print(system, "with-ios")
        #elseif WITH_LINUX
        #if canImport(Extra)
        print(system, "with-linux", "extra")
        #else
        print(system, "with-linux")
        #endif
        #endif
        """, to: folder + "/Sources/Tool/main.swift")
        try Files.writeIfChanged("module Extra {}\n", to: folder + "/extra/module.modulemap")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder, "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
        #expect(try runProcess([folder + "/out/Products/Debug-iphonesimulator/Tool"]).output.trimmed == expected)
    }
}
