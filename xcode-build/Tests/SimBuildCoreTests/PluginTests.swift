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

    /// Google's app-check has a header for CocoaPods beside its Swift code. A second module of the same name would stop Objective-C code that uses it.
    @Test func swiftTargetsHaveNoModuleOfHeaders() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Check", products: [.library(name: "Check", targets: ["Check", "Old"])], targets: [
                .target(name: "Core", publicHeadersPath: "Public"), .target(name: "Old"), .target(name: "Check", dependencies: ["Core", "Old"]),
            ])
            """,
            "Sources/Core/Core.swift": "public let one = 1",
            "Sources/Core/Public/Core/Core.h": "#error Not for Swift packages",
            "Sources/Old/include/Old.h": "int old(void);", "Sources/Old/old.c": "int old(void) { return 1; }",
            "Sources/Check/Check.swift": "import Core\nimport Old\npublic let two = one + Int(old())",
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let built = try simbuild("build", folder)
        #expect(built.status == 0, "\(built.output)\(built.errors)")
        let maps = Files.allFiles(folder + "/out").filter { $0.hasSuffix(".build/module.modulemap") }
        #expect(maps.count == 1 && maps[0].contains("Old.build"), "\(maps)")
    }

    @Test func pluginsMakeSources() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Greeter", products: [.library(name: "Greeter", targets: ["Greeter"])], targets: [
                .executableTarget(name: "maker"),
                .plugin(name: "Words", capability: .buildTool(), dependencies: ["maker"]),
                .target(name: "Greeter", exclude: ["Lit.metal"], resources: [.embedInCode("mark.txt")], plugins: ["Words"]),
            ])
            """,
            "Sources/Greeter/mark.txt": "!",
            // simbuild compiles shaders itself, but this plugin has nothing to do with them, as in SwiftTerm.
            "Sources/Greeter/Lit.metal": "#include <metal_stdlib>\n",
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

    @Test func sourcesFromAPackageInsideTheFolder() throws {
        let other = "// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"Other\", targets: [.target(name: \"Other\")])"
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Keys", targets: [.target(name: "Keys", sources: ["Keys.swift", "other/Sources/Other/Digest.swift"])])
            """,
            "Sources/Keys/Keys.swift": "public struct Key: Digest {}", "Sources/Keys/other/Package.swift": other,
            "Sources/Keys/other/Sources/Other/Digest.swift": "public protocol Digest {}", "Sources/Keys/other/Sources/Other/More.swift": "this is not Swift",
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let result = try simbuild("build", folder)
        #expect(result.status == 0, "\(result.output)\(result.errors)")
    }

    @Test func resourcesThatAreLeftOutOfGit() throws {
        let folder = try write([
            "Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Songs", targets: [.target(name: "Songs", resources: [.process("Resources/"), .copy("Sounds")])])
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
        #expect((result.output + result.errors).contains("uses a build tool plugin, which is not run: Lint only checks the code, with lint"))
    }

    /// The plugin of a package makes a file for the target of an Xcode project, with a program that comes compiled for Linux too.
    @Test func pluginsWorkForAppTargets() throws {
        let folder = try write([
            "Tools/Package.swift": """
            // swift-tools-version: 5.9
            import PackageDescription
            let package = Package(name: "Tools", products: [.plugin(name: "Words", targets: ["Words"])], targets: [
                .binaryTarget(name: "maker", path: "maker.artifactbundle"),
                .plugin(name: "Words", capability: .buildTool(), dependencies: ["maker"]),
            ])
            """,
            "Tools/Plugins/Words/Words.swift": """
            import PackagePlugin
            #if canImport(XcodeProjectPlugin)
            #error("only Xcode has this")
            #endif
            @main struct Words: BuildToolPlugin {
                func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
                    let files = (target as? SourceModuleTarget)?.sourceFiles(withSuffix: ".txt").map(\\.path) ?? []
                    let output = context.pluginWorkDirectory.appending("Words.swift")
                    return [.buildCommand(displayName: "Make words", executable: try context.tool(named: "maker").path,
                                          arguments: [output] + files, inputFiles: files, outputFiles: [output])]
                }
            }
            """,
            "Tools/maker.artifactbundle/info.json": """
            {"schemaVersion": "1.0", "artifacts": {"maker": {"type": "executable", "version": "1", "variants": [
                {"path": "mac/maker", "supportedTriples": ["arm64-apple-macosx", "x86_64-apple-macosx"]},
                {"path": "linux/maker", "supportedTriples": ["x86_64-unknown-linux-gnu", "aarch64-unknown-linux-gnu"]}]}}}
            """,
            "Tools/maker.artifactbundle/linux/maker": "#!/bin/sh\necho \"let words = \\\"$(cat \"$2\")\\\"\" > \"$1\"\n",
            "App/App.swift": "public let greeting: String = words", "App/some.txt": "fine",
            "App.xcodeproj/project.xcproj": """
            { "configurations": ["Debug"], "packages": [{ "path": "Tools" }],
              "files": [{ "kind": "folder", "path": "App", "target-membership": ["App"] }],
              "targets": [{ "name": "App", "product-type": "library.static", "build-phases": ["compile-sources", "resources"],
                "dependencies": [{ "kind": "package", "product-name": "Words", "product-type": "build-tool-plugin", "package": "Tools" }],
                "build-settings": { "PRODUCT_NAME": "App", "SDKROOT": "iphoneos", "SWIFT_VERSION": "5.0" } }] }
            """,
        ])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder + "/Tools/maker.artifactbundle/linux/maker")
        let result = try simbuild("build", folder)
        #expect(result.status == 0 && (result.output + result.errors).contains("Make words"), "\(result.output)\(result.errors)")
    }

    @Test func releasesLeadToTheSource() {
        let source = BuildToolProgram.Source("https://github.com/some/tool/releases/download/1.2.0/tool.artifactbundle.zip")
        #expect(source?.owner == "some" && source?.repository == "tool" && source?.version == "1.2.0")
        for other in ["https://example.com/some/tool/releases/download/1.2.0/tool.zip", "http://github.com/some/tool/releases/download/1/t.zip",
                      "https://github.com/some/tool/archive/1.2.0.zip", "https://github.com/some/tool/releases/download/--upload-pack=x/t.zip"] {
            #expect(BuildToolProgram.Source(other) == nil)
        }
    }

    @Test func newCompilersRefuseSomeRetroactive() throws {
        let folder = try write(["Sources/tool/a.swift": "extension A: @retroactive B {}", "other.swift": "extension A: @retroactive B {}"])
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func errors(_ file: String) -> String { "\(folder)/\(file):1:15: error: 'retroactive' attribute does not apply; 'A' is declared in the same package" }
        #expect(!BuildToolProgram.Source.dropRetroactive(errors("other.swift") + "\nerror: something else", in: folder))
        #expect(BuildToolProgram.Source.dropRetroactive(errors("Sources/tool/a.swift"), in: folder))
        #expect(try String(contentsOfFile: folder + "/Sources/tool/a.swift", encoding: .utf8) == "extension A: B {}")
        #expect(try String(contentsOfFile: folder + "/other.swift", encoding: .utf8).contains("@retroactive"))
    }

    @Test func messagesAreSplitByLength() {
        func message(_ text: String) -> Data { withUnsafeBytes(of: UInt64(text.utf8.count).littleEndian) { Data($0) } + Data(text.utf8) }
        #expect(PluginRunner.split(message("one") + message("") + message("three") + Data([1, 2])).map { String(decoding: $0, as: UTF8.self) } == ["one", "", "three"])
    }

    /// Swiftly puts a program in the PATH that starts the compiler of the chosen toolchain.
    @Test func findsTheToolchainBehindALauncher() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("launcher-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let launcher = folder + "/bin/swiftc", compiler = try runProcess(["sh", "-c", "command -v swiftc"]).output.trimmed
        try Files.writeIfChanged("#!/bin/sh\nexec '\(compiler)' \"$@\"\n", to: launcher)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: launcher)
        #expect(Files.exists(try PluginRunner.library(for: launcher).appending(path: "libPackagePlugin.so")))
    }
}
