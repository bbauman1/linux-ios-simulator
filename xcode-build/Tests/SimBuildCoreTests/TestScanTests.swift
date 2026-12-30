import Foundation
import Testing
@testable import SimBuildCore

@Suite struct TestScanTests {
    private func cases(_ sources: String..., conditions: Set<String> = []) -> [String: [String]] {
        var scan = TestScan(conditions: conditions)
        sources.forEach { scan.add($0) }
        return Dictionary(uniqueKeysWithValues: scan.cases.map { ($0.name, $0.methods.map { $0.name + ($0.isAsync ? " async" : "") }) })
    }

    @Test func findsTestsAcrossFiles() {
        let found = cases("""
        import XCTest
        class Base: XCTestCase { func testBase() {} }
        """, """
        @MainActor final class Child: Base, @unchecked Sendable {
            func testOne() throws {}
            func testTwo() async throws { if true { func testNested() {} } }
            func testWith(value: Int) {}
            func testValue() -> Int { 1 }
            private func testPrivate() {}
            static func testStatic() {}
        }
        extension Child { func testInExtension() {} }
        class Helper: NSObject { func testNotATest() {} }
        """)
        #expect(found == ["Base": ["testBase"], "Child": ["testBase", "testOne", "testTwo async", "testInExtension"]])
    }

    @Test func ignoresCommentsAndStrings() {
        let quotes = "\"\"\""
        let found = cases("""
        class A: XCTest.XCTestCase {
            // func testComment() {}
            /* func testBlock() { /* nested */ */
            let text = "} \\(value("}")) func testString() {"
            let raw = #"} " \\"#
            let long = \(quotes)
                func testLong() {} }
                \(quotes)
            func testReal() {}
        }
        """)
        #expect(found == ["A": ["testReal"]])
    }

    @Test func followsConditions() {
        let source = """
        class A: XCTestCase {
        #if FAST
            func testFast() {}
        #elseif true
            func testSlow() {}
        #else
            func testNever() {}
        #endif
        }
        """
        #expect(cases(source) == ["A": ["testSlow"]])
        #expect(cases(source, conditions: ["FAST"]) == ["A": ["testFast"]])
    }

    /// Builds and runs the tests of the sample app, through the command itself.
    @Test func runsTheSampleTests() throws {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/Sampler").path
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("tests-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let tool = Bundle.main.bundlePath + "/simbuild"
        func run(_ arguments: String...) throws -> ProcessResult { try runProcess([tool, "test", fixture, "-o", output] + arguments) }

        let all = try run()
        #expect(all.status == 0, "\(all.output)\(all.errors)")
        #expect(all.output.contains("Executed 9 tests, with 0 failures"))
        #expect(all.errors.contains("Test run with 2 tests in 1 suite passed"))
        #expect(try run("--filter", "RowTests").status == 0)
        #expect(try run("--filter", "NoSuchTest").status != 0)
        #expect(try runProcess(["env", "SAMPLER_FAIL=1", tool, "test", fixture, "-o", output]).status == 1)
    }

    @Test func uiTestsHaveTheirOwnRunner() {
        let tests = [TestScan.Case(name: "FormTests", methods: [.init(name: "testTyping", isAsync: false)])]
        let ui = TestScan.runner(tests, usesSwiftTesting: false, ui: true), unit = TestScan.runner(tests, usesSwiftTesting: false)
        #expect(ui.contains("typealias XCTestCase = XCUITestCase") && ui.contains("exit(XCUITestRunner.run(tests))"))
        #expect(!unit.contains("XCUI") && !unit.contains("XCTestHost"))
        let expecting = TestScan.runner(tests, usesSwiftTesting: false, expectsFailures: true)
        #expect(expecting.contains("import XCTestAdditions") && expecting.contains("typealias XCTestCase = XCExpectingTestCase"))
        let hosted = TestScan.runner(tests, usesSwiftTesting: false, host: "simbuild_Shop_main")
        #expect(hosted.contains("@_silgen_name(\"simbuild_Shop_main\")") && hosted.contains("XCTestHost.enter(app: simbuildApp)"))
    }

    @Test func uiTestsStartTheAppTheyName() throws {
        let project = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../test-apps/ui-tests").standardizedFileURL.path
        let graph = try Workspace.load(project, options: LoadOptions(locations: BuildLocations(root: NSTemporaryDirectory() + "ui-tests"), readPackages: false))
        for name in ["UIKitApp", "SwiftUIApp"] {
            let tests = try graph.target(named: name + "UITests")
            #expect(tests.kind == .uiTestBundle && graph.testedApp(of: tests)?.name == name)
        }
    }
}
