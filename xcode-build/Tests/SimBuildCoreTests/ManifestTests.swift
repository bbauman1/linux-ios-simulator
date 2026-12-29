import Foundation
import Testing
@testable import SimBuildCore

/// Reads a package through the command, as a project would.
@Suite struct ManifestTests {
    private func targets(_ manifest: String) throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("manifest-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for name in ["Mac", "Other", "Atoms"] {
            try FileManager.default.createDirectory(atPath: "\(folder)/Sources/\(name)", withIntermediateDirectories: true)
            try "\(name == "Atoms" ? "import Builtin\n" : "import Foundation\n")let x = 1\n".write(toFile: "\(folder)/Sources/\(name)/File.swift", atomically: true, encoding: .utf8)
        }
        try manifest.write(toFile: folder + "/Package.swift", atomically: true, encoding: .utf8)
        try #"{ "implicitImports": ["FoundationNetworking"] }"#.write(toFile: folder + "/toolchain.json", atomically: true, encoding: .utf8)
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
        #if os(macOS)
        let name = "Mac"
        #else
        let name = "Other"
        #endif
        let package = Package(name: "P", targets: [.target(name: name), .target(name: "Atoms")])
        """)
        #expect(plan.contains("Swift module Mac") && !plan.contains("Swift module Other"))
        // Only the target that uses Foundation gets the modules that complete it.
        #expect(plan.components(separatedBy: "FoundationNetworking").count == 2)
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
}
