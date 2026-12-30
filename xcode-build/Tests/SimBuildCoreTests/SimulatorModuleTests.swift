import Foundation
import Testing
@testable import SimBuildCore

@Suite struct SimulatorModuleTests {
    /// The app has to be compiled again when one of the simulator's modules changes. `struct Kit` grows here, which older code would not notice.
    @Test func followsTheSimulatorsModules() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("modules-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func run(_ arguments: [String]) throws -> String {
            let result = try runProcess(arguments)
            #expect(result.status == 0, "\(result.output)\(result.errors)")
            return result.output
        }
        func module(_ name: String, _ source: String) throws {
            try Files.writeIfChanged(source, to: "\(folder)/\(name).swift")
            _ = try run(["swiftc", "-parse-as-library", "-emit-library", "-emit-module", "-module-name", name, "-module-link-name", name,
                         "-emit-module-path", "\(folder)/sdk/\(name).swiftmodule", "-o", "\(folder)/sdk/lib\(name).so", "\(folder)/\(name).swift"])
        }
        try FileManager.default.createDirectory(atPath: folder + "/sdk", withIntermediateDirectories: true)
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "librarySearchPaths": ["sdk"] }"#,
                                 to: folder + "/toolchain.json")
        try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"App\", targets: [.executableTarget(name: \"App\")])\n",
                                 to: folder + "/App/Package.swift")
        try Files.writeIfChanged("import Kit\nprint(MemoryLayout<Kit>.size)\n", to: folder + "/App/Sources/App/main.swift")
        func app() throws -> String {
            _ = try run([Bundle.main.bundlePath + "/simbuild", "build", folder + "/App", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
            return try run(["env", "LD_LIBRARY_PATH=\(folder)/sdk", folder + "/out/Products/Debug-iphonesimulator/App"]).trimmed
        }
        try module("Kit", "public struct Kit { public var a = 1 }\n")
        #expect(try app() == "8")
        // Swift compares the times of modules in whole seconds.
        Thread.sleep(forTimeInterval: 1.1)
        try module("Kit", "public struct Kit { public var a = 1, b = 2 }\n")
        #expect(try app() == "16")
    }

    /// UIKit brings Metal along on Apple, so an app that uses it doesn't have to import it.
    @Test func bringsMetalAlong() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("metal-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/sdk", withIntermediateDirectories: true)
        for (name, source) in [("Metal", "public func MTLAnswer() -> Int { 42 }\n"), ("_Metal_UIKit", "public struct CAMetalLayer { public init() {} }\n")] {
            try Files.writeIfChanged(source, to: "\(folder)/\(name).swift")
            let result = try runProcess(["swiftc", "-parse-as-library", "-emit-library", "-emit-module", "-module-name", name, "-module-link-name", name, "\(folder)/\(name).swift",
                                         "-emit-module-path", "\(folder)/sdk/\(name).swiftmodule", "-o", "\(folder)/sdk/lib\(name).so"])
            #expect(result.status == 0, "\(result.errors)")
        }
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "librarySearchPaths": ["sdk"], "implicitImports": ["Foundation"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"App\", targets: [.executableTarget(name: \"App\")])\n",
                                 to: folder + "/App/Package.swift")
        try Files.writeIfChanged("import Foundation\nprint(MTLAnswer(), CAMetalLayer())\n", to: folder + "/App/Sources/App/main.swift")
        let built = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/App", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(built.status == 0, "\(built.output)\(built.errors)")
        let result = try runProcess(["env", "LD_LIBRARY_PATH=\(folder)/sdk", folder + "/out/Products/Debug-iphonesimulator/App"])
        #expect(result.output.hasPrefix("42 "))
    }

    /// On Apple, code that imports a framework also gets what the framework's own header imports.
    @Test func bringsWhatHeadersImport() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("headers-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/sdk", withIntermediateDirectories: true)
        try Files.writeIfChanged("public func answer() -> Int { 42 }\n", to: folder + "/Media.swift")
        let made = try runProcess(["swiftc", "-parse-as-library", "-emit-library", "-emit-module", "-module-name", "Media", "-module-link-name", "Media", folder + "/Media.swift",
                                   "-emit-module-path", folder + "/sdk/Media.swiftmodule", "-o", folder + "/sdk/libMedia.so"])
        #expect(made.status == 0, "\(made.errors)")
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "librarySearchPaths": ["sdk"], "implicitImports": ["Foundation"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("import Foundation\npublic func twice() -> Int { answer() * 2 }\n", to: folder + "/App/Kit/Kit.swift")
        try Files.writeIfChanged("#import <Foundation/Foundation.h>\n#import <Media/Media.h>\n", to: folder + "/App/Kit/Kit.h")
        try Files.writeIfChanged("import Foundation\nimport Kit\nprint(answer(), twice())\n", to: folder + "/App/Main/main.swift")
        try Files.writeIfChanged(#"""
        { "configurations": ["Debug"], "files": [
            { "kind": "folder", "path": "Main", "target-membership": ["Main"] },
            { "kind": "folder", "path": "Kit", "target-membership": ["Kit"], "membership-exceptions": [{ "target": "Kit", "public-headers": ["Kit.h"] }] }],
          "targets": [
            { "name": "Main", "product-type": "application", "build-phases": ["compile-sources"], "dependencies": ["Kit"], "build-settings": { "PRODUCT_NAME": "Main", "GENERATE_INFOPLIST_FILE": "YES" } },
            { "name": "Kit", "product-type": "framework", "build-phases": ["compile-sources"], "build-settings": { "PRODUCT_NAME": "Kit", "GENERATE_INFOPLIST_FILE": "YES" } }],
          "build-settings": { "SDKROOT": "iphoneos", "SWIFT_VERSION": "5.0" } }
        """#, to: folder + "/App/App.xcodeproj/project.xcproj")
        let built = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/App", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(built.status == 0, "\(built.output)\(built.errors)")
    }
}
