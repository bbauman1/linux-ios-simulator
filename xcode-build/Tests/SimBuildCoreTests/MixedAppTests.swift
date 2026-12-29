import Foundation
import Testing
@testable import SimBuildCore

private let packageFolder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().path

/// Needs the compiler from `compiler/`, unpacked in /opt/sim-swift.
@Suite(.enabled(if: Files.exists("/opt/sim-swift/bin/swiftc"))) struct MixedAppTests {
    /// Swift uses an Objective-C class through the bridging header, and Objective-C uses Swift classes through Mixed-Swift.h.
    @Test func buildsAndRunsBothLanguages() throws {
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("mixed-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: output) }
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "run", packageFolder + "/Tests/SimBuildCoreTests/Fixtures/Mixed", "-o", output,
                                     "--toolchain", packageFolder + "/examples/interop-toolchain.json"])
        #expect(result.status == 0 && result.output.hasSuffix("0 failures\n") && !result.output.contains("FAIL"), "\(result.output)\(result.errors)")
    }
}
