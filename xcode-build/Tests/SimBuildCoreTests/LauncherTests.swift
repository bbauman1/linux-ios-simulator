import Foundation
import Testing
@testable import SimBuildCore

@Suite struct LauncherTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("launcher-\(UUID().uuidString)").path

    private func launcher(_ data: String, toolchain: Toolchain = Toolchain()) throws -> AppLauncher {
        let product = BuiltProduct(target: "App/App", kind: .application, path: "/x/App.app", executable: "/x/App.app/App",
                                   infoPlist: nil, bundleIdentifier: "dev.simulator.app", moduleName: "App")
        return try AppLauncher(product: product, dataFolder: data, toolchain: toolchain)
    }

    @Test func keepsDataUntilReset() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let launcher = try launcher(folder)
        let saved = folder + "/Documents/saved.txt"
        try launcher.prepareContainer()
        try "x".write(toFile: saved, atomically: true, encoding: .utf8)
        try launcher.prepareContainer()
        #expect(FileManager.default.fileExists(atPath: saved))
        try launcher.prepareContainer(reset: true)
        #expect(!FileManager.default.fileExists(atPath: saved))
        #expect(FileManager.default.fileExists(atPath: folder + "/Library/Caches"))
    }

    @Test func doesNotEmptyOtherFolders() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try "x".write(toFile: folder + "/mine.txt", atomically: true, encoding: .utf8)
        let launcher = try launcher(folder)
        // Using the folder does not make it one that may be emptied.
        try launcher.prepareContainer()
        #expect(throws: SimBuildError.self) { try launcher.prepareContainer(reset: true) }
        #expect(FileManager.default.fileExists(atPath: folder + "/mine.txt"))
    }

    @Test func setsTheEnvironment() throws {
        var toolchain = Toolchain()
        toolchain.librarySearchPaths = ["/sdk/lib"]
        toolchain.runtimeLibraryPaths = ["/renderer"]
        toolchain.environment = ["HOST": "a", "OTHER": "b"]
        let result = try launcher(folder, toolchain: toolchain).environment(["HOST": "mine", "HOME": "/root", "LD_LIBRARY_PATH": "/first"])
        #expect(result["HOST"] == "mine" && result["OTHER"] == "b")
        #expect(result["LD_LIBRARY_PATH"] == (["/first", "/sdk/lib", "/renderer"] + toolchain.swiftLibraryPaths).joined(separator: ":"))
        #expect(toolchain.swiftLibraryPaths.contains { Files.exists($0 + "/libFoundation.so") })
        #expect(result["HOME"] == folder && result["TMPDIR"] == folder + "/tmp")
    }
}
