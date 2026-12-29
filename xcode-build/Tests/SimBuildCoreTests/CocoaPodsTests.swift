import Foundation
import Testing
@testable import SimBuildCore

/// `Fixtures/Pods` was written by CocoaPods 1.17.0: `pod install` in that folder makes it again.
@Suite struct CocoaPodsTests {
    @Test(arguments: ["Static", "Dynamic"]) func runsAnAppWithAPod(_ target: String) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("pods-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let project = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path + "/Fixtures/Pods/PodsApp.xcworkspace"
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "run", project, "-t", target, "-o", folder])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
        // A C function, a subspec and a resource bundle.
        #expect(result.output.contains(#"5 extra {"greeting":"from the bundle"}"#))

        let app = folder + "/Products/Debug-iphonesimulator/\(target).app"
        #expect(Files.exists(app + "/LocalPodAssets.bundle") == (target == "Static"))
        #expect(Files.exists(app + "/Frameworks/LocalPod.framework/LocalPodAssets.bundle") == (target == "Dynamic"))
        #expect(!result.errors.contains("was not run"))
    }
}
