import Foundation
import Testing
@testable import SimBuildCore

/// The `os` module, on its own and through a build that names it in a toolchain file.
@Suite struct OSModuleTests {
    private let runtime = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("../../runtime/os").standardizedFileURL.path

    @Test func passesItsOwnChecks() throws {
        let result = try runProcess(["sh", runtime + "/test.sh"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
    }

    @Test func packagesCanUseIt() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("os-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let files = [
            "Package.swift": """
            // swift-tools-version: 6.0
            import PackageDescription
            let package = Package(name: "Noisy", platforms: [.iOS(.v17)], targets: [
                .target(name: "Noisy"), .testTarget(name: "NoisyTests", dependencies: ["Noisy"]),
            ])
            """,
            "Sources/Noisy/Noisy.swift": """
            import os.log
            public func speak(_ name: String) { Logger(subsystem: "noisy", category: "test").info("Hello \\(name, privacy: .public)") }
            """,
            "Sources/Noisy/Lock.swift": """
            import Foundation
            func locked(_ lock: UnsafeMutablePointer<os_unfair_lock>) { os_unfair_lock_lock(lock) }
            let session: URLSession? = nil
            """,
            "Tests/NoisyTests/NoisyTests.swift": """
            import XCTest
            import Noisy
            final class NoisyTests: XCTestCase { func testSpeaks() { speak("Ann") } }
            """,
            "toolchain.json": #"""
            { "moduleSearchPaths": ["lib"], "librarySearchPaths": ["lib"],
                "implicitImports": ["FoundationNetworking", "os_lock"] }
            """#,
        ]
        for (path, text) in files {
            let url = URL(fileURLWithPath: folder + "/" + path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
        }
        let built = try runProcess(["sh", runtime + "/build.sh", folder + "/lib"])
        #expect(built.status == 0, "\(built.errors)")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "test", folder, "-o", folder + "/out",
                                     "--toolchain", folder + "/toolchain.json"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
        #expect(result.errors.contains("info [noisy:test] Hello Ann"))
    }
}
