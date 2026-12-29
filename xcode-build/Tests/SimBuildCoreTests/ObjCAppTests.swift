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
}
