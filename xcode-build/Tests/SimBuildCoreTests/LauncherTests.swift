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

    @Test func anotherDateNeedsALibrary() throws {
        let launcher = try launcher(folder)
        #expect(launcher.environment([:])["LD_PRELOAD"] == nil)
        #expect(launcher.environment(["SIM_DATE": ""])["LD_PRELOAD"] == nil)
        #expect(launcher.environment(["SIM_DATE": "+3d"])["LD_PRELOAD"] == "libsimdate.so")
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

    @Test func offersOnlyTheListedFonts() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, text) in [("Listed.ttf", ""), ("Other.ttf", ""), ("Info.plist", "<plist><dict><key>UIAppFonts</key><array><string>Listed.ttf</string><string>Listed.ttf</string><string></string><string>Missing.ttf</string></array></dict></plist>")] {
            try Files.writeIfChanged(text, to: folder + "/App.app/" + name)
        }
        let product = BuiltProduct(target: "App/App", kind: .application, path: folder + "/App.app", executable: folder + "/App.app/App",
                                   infoPlist: nil, bundleIdentifier: "dev.simulator.app", moduleName: "App")
        let launcher = try AppLauncher(product: product, dataFolder: folder + "/data", toolchain: Toolchain())
        for _ in 0..<2 { try launcher.prepareContainer() }
        let path = try #require(launcher.environment(["SIMRENDER_FONT_PATH": "/fonts"])["SIMRENDER_FONT_PATH"])
        #expect(path.hasPrefix("/fonts:"))
        #expect(try FileManager.default.contentsOfDirectory(atPath: String(path.dropFirst(7))) == ["Listed.ttf"])
    }

    @Test func givesTheMainThreadALargeStack() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let product = BuiltProduct(target: "App/App", kind: .application, path: "/bin", executable: "/bin/bash",
                                   infoPlist: nil, bundleIdentifier: "dev.simulator.app", moduleName: "App")
        let launcher = try AppLauncher(product: product, dataFolder: folder, toolchain: Toolchain())
        let enough = "s=$(ulimit -S -s); h=$(ulimit -H -s); [ $s = unlimited ] || [ $s -ge 65536 ] || [ $s = $h ]"
        #expect(try launcher.wait(arguments: ["-c", enough]) == 0)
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
