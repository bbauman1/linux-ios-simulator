import Foundation
import Testing
@testable import SimBuildCore

/// Packages that bring programs which write code while they are built.
@Suite struct PluginTests {
    private func write(_ files: [String: String]) throws -> String {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("plugins-\(UUID().uuidString)").path
        for (name, text) in files {
            let file = URL(fileURLWithPath: folder + "/" + name)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: file, atomically: true, encoding: .utf8)
        }
        return folder
    }
    private func simbuild(_ command: String, _ folder: String) throws -> ProcessResult {
        try runProcess([Bundle.main.bundlePath + "/simbuild", command, folder, "-o", folder + "/out"])
    }

    @Test func pluginsMakeSources() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Greeter", products: [.library(name: "Greeter", targets: ["Greeter"])], targets: [
                .executableTarget(name: "maker"),
                .plugin(name: "Words", capability: .buildTool(), dependencies: ["maker"]),
                .target(name: "Greeter", resources: [.embedInCode("mark.txt")], plugins: ["Words"]),
            ])
            """,
            "Sources/Greeter/mark.txt": "!",
            "Plugins/Words/Words.swift": """
            import PackagePlugin
            @main struct Words: BuildToolPlugin {
                func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
                    guard let target = target as? SourceModuleTarget else { return [] }
                    Diagnostics.warning("reads \\(target.sourceFiles(withSuffix: ".words").map(\\.path.lastComponent))")
                    return try target.sourceFiles(withSuffix: ".words").map { file in
                        let output = context.pluginWorkDirectory.appending(file.path.stem + ".swift")
                        return .buildCommand(displayName: "Turn words into Swift", executable: try context.tool(named: "maker").path,
                                             arguments: [file.path, output], environment: ["GREETING": "it's"], inputFiles: [file.path], outputFiles: [output])
                    }
                }
            }
            """,
            "Sources/maker/main.swift": """
            import Foundation
            let words = try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
            let greeting = ProcessInfo.processInfo.environment["GREETING"] ?? ""
            try "let made = \\"\\(greeting) \\(words)\\"".write(toFile: CommandLine.arguments[2], atomically: true, encoding: .utf8)
            """,
            "Sources/Greeter/Greeter.swift": "public let greeting: String = made + String(decoding: PackageResources.mark_txt, as: UTF8.self)",
            "Sources/Greeter/some.words": "fine",
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let first = try simbuild("build", folder)
        #expect(first.status == 0, "\(first.output)\(first.errors)")
        #expect((first.output + first.errors).contains("Words: reads [\"some.words\"]"))
        let made = Files.allFiles(folder + "/out").first { $0.hasSuffix("/some.swift") }
        #expect(made.flatMap(readText) == "let made = \"it's fine\"")
        // Nothing to do the second time, and only what depends on the words after they change.
        #expect(try simbuild("build", folder).output.contains("maker") == false)
        try "better".write(toFile: folder + "/Sources/Greeter/some.words", atomically: true, encoding: .utf8)
        let third = try simbuild("build", folder)
        #expect(third.output.contains("Turn words into Swift") && !third.output.contains("Link maker"))
        #expect(made.flatMap(readText) == "let made = \"it's better\"")
    }

    @Test func resourcesThatAreLeftOutOfGit() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Songs", targets: [.target(name: "Songs", resources: [.process("Resources/")])])
            """,
            "Sources/Songs/Resources/.gitkeep": "", "Sources/Songs/Songs.swift": "import Foundation\npublic let bundle = Bundle.module",
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let result = try simbuild("build", folder)
        #expect(result.status == 0 && result.errors.contains("names resources, but there are none"), "\(result.output)\(result.errors)")
    }

    @Test func pluginsThatCannotRunAreNamed() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Greeter", targets: [
                .binaryTarget(name: "lint", path: "lint.artifactbundle"),
                .plugin(name: "Lint", capability: .buildTool(), dependencies: ["lint"]),
                .target(name: "Greeter", plugins: ["Lint"]),
            ])
            """,
            "Plugins/Lint/Lint.swift": "import PackagePlugin", "lint.artifactbundle/info.json": "{}", "Sources/Greeter/Greeter.swift": "public let one = 1",
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let result = try simbuild("plan", folder)
        #expect((result.output + result.errors).contains("uses a build tool plugin, which is not run: Lint needs lint, which is only available as a binary"))
    }

    @Test func messagesAreSplitByLength() {
        func message(_ text: String) -> Data { withUnsafeBytes(of: UInt64(text.utf8.count).littleEndian) { Data($0) } + Data(text.utf8) }
        #expect(PluginRunner.split(message("one") + message("") + message("three") + Data([1, 2])).map { String(decoding: $0, as: UTF8.self) } == ["one", "", "three"])
    }
}
