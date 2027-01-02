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

    /// `Views` imports `Icons` without naming it in its manifest. Xcode builds that, because all modules land in one folder.
    @Test func buildsWhatIsImportedFirst() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("undeclared-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for name in ["Icons", "Views"] {
            try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"\(name)\", products: [.library(name: \"\(name)\", targets: [\"\(name)\"])], targets: [.target(name: \"\(name)\")])\n",
                                     to: folder + "/\(name)/Package.swift")
        }
        try Files.writeIfChanged("public let star = 42\n", to: folder + "/Icons/Sources/Icons/Icons.swift")
        try Files.writeIfChanged("import Icons\npublic func view() -> Int { star }\n", to: folder + "/Views/Sources/Views/Views.swift")
        try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"App\", dependencies: [.package(path: \"../Views\"), .package(path: \"../Icons\")], targets: [.executableTarget(name: \"App\", dependencies: [\"Views\", \"Icons\"])])\n",
                                 to: folder + "/App/Package.swift")
        try Files.writeIfChanged("import Views\nprint(view())\n", to: folder + "/App/Sources/App/main.swift")
        try Files.writeIfChanged("{}", to: folder + "/toolchain.json")
        let built = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/App", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        #expect(built.status == 0, "\(built.output)\(built.errors)")
    }

    /// The program that runs a test target needs XCTestAdditions, also if all its tests are for Swift Testing, as in Xcode's template.
    @Test func runnersFindTheirAdditions() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("runner-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("", to: folder + "/sdk/XCTestAdditions.swiftmodule")
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "implicitImports": ["Foundation"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"Kit\", targets: [.target(name: \"Kit\"), .testTarget(name: \"KitTests\", dependencies: [\"Kit\"])])\n",
                                 to: folder + "/Kit/Package.swift")
        try Files.writeIfChanged("public let answer = 42\n", to: folder + "/Kit/Sources/Kit/Kit.swift")
        try Files.writeIfChanged("import Testing\nimport Kit\n@Test func answers() { #expect(answer == 42) }\n", to: folder + "/Kit/Tests/KitTests/KitTests.swift")
        _ = try runProcess([Bundle.main.bundlePath + "/simbuild", "test", folder + "/Kit", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json"])
        let arguments = Files.allFiles(folder + "/out").filter { $0.hasSuffix(".rsp") && $0.contains("KitTests.build") }.compactMap(readText).joined()
        #expect(arguments.contains("XCTestAdditions"))
        #expect(!Files.allFiles(folder + "/out").filter { $0.hasSuffix(".rsp") && $0.contains("/Kit.build") }.compactMap(readText).joined().contains("XCTestAdditions"))
    }

    /// What two modules offer together is seen in the whole target, but doesn't bring SwiftUI's names into files that don't import it.
    @Test func sharedModulesComeWithOneFile() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("shared-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for name in ["SwiftUI", "Kit", "_Kit_SwiftUI", "_CoreData_SwiftUI"] { try Files.writeIfChanged("", to: "\(folder)/sdk/\(name).swiftmodule") }
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "implicitImports": ["Foundation", "Security"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("// swift-tools-version: 5.9\nimport PackageDescription\nlet package = Package(name: \"App\", targets: [.target(name: \"App\")])\n",
                                 to: folder + "/App/Package.swift")
        func plan(_ first: String, _ second: String) throws -> (shared: [String], arguments: String) {
            try Files.writeIfChanged(first, to: folder + "/App/Sources/App/First.swift")
            try Files.writeIfChanged(second, to: folder + "/App/Sources/App/Second.swift")
            let out = "\(folder)/out-\(UUID().uuidString)"
            let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", folder + "/App", "-o", out, "--toolchain", folder + "/toolchain.json"])
            #expect(result.status == 0, "\(result.errors)")
            return (Files.allFiles(out).filter { $0.hasSuffix("/shared_modules.swift") }.compactMap(readText), Files.allFiles(out).filter { $0.hasSuffix(".rsp") }.compactMap(readText).joined())
        }
        let apart = try plan("import SwiftUI\n", "import Kit\nimport Foundation\nlet trust = URLCredential(trust: a)\n")
        #expect(apart.shared == ["import _Kit_SwiftUI\n"] && !apart.arguments.contains("_Kit_SwiftUI") && apart.arguments.contains("Security"))
        let together = try plan("import SwiftUI\nimport Kit\n", "import Foundation\n")
        #expect(together.shared.isEmpty && !together.arguments.contains("Security"))
        // A type of theirs has to be seen in the file that names it.
        #expect(try plan("import SwiftUI\n@FetchRequest var all: FetchedResults<Note>\n", "import CoreData\n").arguments.contains("_CoreData_SwiftUI"))
        #expect(try !plan("import SwiftUI\nimport CoreData\n@FetchRequest var all: FetchedResults<Note>\n", "import CoreData\n").arguments.contains("_CoreData_SwiftUI"))
        // `import FoundationEssentials` and FoundationNetworking, as packages for Linux write: where Foundation has the network too, that brings it.
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "implicitImports": ["Security"] }"#, to: folder + "/toolchain.json")
        let linux = try plan("#if canImport(FoundationNetworking)\nimport FoundationNetworking\n#endif\n", "")
        #expect(linux.arguments.contains("\"-Xfrontend\"\n\"Foundation\"\n"), "\(linux.arguments)")
    }

    /// --widgets finds the extension with the app's widgets, also beside others.
    @Test func findsTheWidgetsOfAnApp() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("widgets-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, point) in [("Share", "com.apple.share-services"), ("Faces", "com.apple.widgetkit-extension")] {
            let info: [String: Any] = ["CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)", "NSExtension": ["NSExtensionPointIdentifier": point]]
            try Files.writeIfChanged(PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0), to: "\(folder)/\(name).plist")
            try Files.writeIfChanged("import Foundation\n", to: "\(folder)/\(name)/File.swift")
        }
        try Files.writeIfChanged("@main struct App { static func main() {} }\n", to: folder + "/App/App.swift")
        func plan(_ names: [String]) throws -> (status: Int32, errors: String, products: [String]) {
            func target(_ name: String, _ type: String, _ more: String) -> String {
                #"{ "name": "\#(name)", "product-type": "\#(type)", "build-phases": ["compile-sources"], \#(more) }"#
            }
            let app = target("App", "application", #""dependencies": [\#(names.map { "\"\($0)\"" }.joined(separator: ", "))], "build-settings": { "PRODUCT_NAME": "App" }"#)
            let inner = names.map { target($0, "app-extension", #""build-settings": { "PRODUCT_NAME": "\#($0)", "INFOPLIST_FILE": "\#($0).plist" }"#) }
            let files = (["App"] + names).map { #"{ "kind": "folder", "path": "\#($0)", "target-membership": ["\#($0)"] }"# }
            try Files.writeIfChanged(#"{ "configurations": ["Debug"], "files": [\#(files.joined(separator: ", "))], "targets": [\#(([app] + inner).joined(separator: ", "))], "build-settings": { "SDKROOT": "iphoneos", "SWIFT_VERSION": "5.0" } }"#,
                                     to: folder + "/App.xcodeproj/project.xcproj")
            let out = "\(folder)/out-\(names.count)"
            let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", folder, "-o", out, "--widgets"])
            let plan = try readText(out + "/plan.json").map { try JSONDecoder().decode(BuildPlan.self, from: Data($0.utf8)) }
            return (result.status, result.errors, plan?.products.map(\.moduleName) ?? [])
        }
        let both = try plan(["Share", "Faces"]), none = try plan(["Share"])
        #expect(both.products == ["Faces"], "\(both.errors)")
        #expect(none.status != 0 && none.errors.contains("no widgets"), "\(none.errors)")
    }

    /// A compiler that knows iOS versions gets each package's own lowest one.
    @Test func packagesHaveTheirOwnLowestVersion() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("lowest-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, platforms) in [("Old", "platforms: [.macOS(.v13), .iOS(.v16)],"), ("Plain", "")] {
            try Files.writeIfChanged("""
                // swift-tools-version: 5.9
                import PackageDescription
                let package = Package(name: "\(name)", \(platforms) targets: [.target(name: "\(name)")])

                """, to: "\(folder)/\(name)/Package.swift")
            try Files.writeIfChanged("public let answer = 42\n", to: "\(folder)/\(name)/Sources/\(name)/File.swift")
        }
        func versions(_ package: String, _ toolchain: String) throws -> [String] {
            try Files.writeIfChanged(toolchain, to: folder + "/toolchain.json")
            let out = "\(folder)/out-\(package)"
            let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "plan", "\(folder)/\(package)", "-o", out, "--toolchain", folder + "/toolchain.json"])
            #expect(result.status == 0, "\(result.errors)")
            let words = Files.allFiles(out).filter { $0.hasSuffix(".rsp") }.compactMap(readText).joined(separator: "\n").split(whereSeparator: \.isWhitespace).map { $0.trimmingCharacters(in: ["\""]) }
            return words.indices.filter { words[$0] == "-simulate-ios-version" }.map { words[$0 + 2] }
        }
        #expect(try versions("Old", #"{ "simulatesIOSVersion": true }"#) == ["16.0"])
        #expect(try versions("Plain", #"{ "simulatesIOSVersion": true }"#) == ["12.0"])
        #expect(try versions("Old", "{}") == [])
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

    /// A share extension that is asked for by name is run inside a small app that comes with the simulator's modules.
    @Test func runsShareExtensions() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("share-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged(#"{ "moduleSearchPaths": ["sdk"], "librarySearchPaths": ["sdk"] }"#, to: folder + "/toolchain.json")
        try Files.writeIfChanged("@main struct Host { static func main() { print(\"shares\", Sharing().name, CommandLine.arguments.dropFirst().joined()) } }\n", to: folder + "/sdk/shadow/ExtensionHost.swift")
        try Files.writeIfChanged("struct Sharing { var name = \"a link:\" }\n", to: folder + "/App/Share/Sharing.swift")
        let info: [String: Any] = ["CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)", "NSExtension": ["NSExtensionPointIdentifier": "com.apple.share-services"]]
        try Files.writeIfChanged(PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0), to: folder + "/App/Info.plist")
        try Files.writeIfChanged(#"""
        { "configurations": ["Debug"], "files": [{ "kind": "folder", "path": "Share", "target-membership": ["Share"] }],
          "targets": [
            { "name": "Share", "product-type": "app-extension", "build-phases": ["compile-sources"],
              "build-settings": { "PRODUCT_NAME": "Share", "PRODUCT_BUNDLE_IDENTIFIER": "com.example.app.share", "INFOPLIST_FILE": "Info.plist" } }],
          "build-settings": { "SDKROOT": "iphoneos", "SWIFT_VERSION": "5.0" } }
        """#, to: folder + "/App/App.xcodeproj/project.xcproj")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "run", folder + "/App", "--target", "Share", "-o", folder + "/out", "--toolchain", folder + "/toolchain.json", "--", "x://y"])
        #expect(result.output.hasSuffix("shares a link: x://y\n"), "\(result.output)\(result.errors)")
        #expect(Files.exists(folder + "/out/Data/com.example.app"))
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
