import Foundation
import Testing
@testable import SimBuildCore

/// A package from a repository whose manifest asks for Swift tools that don't exist yet.
@Suite struct PackageMirrorTests {
    @Test func readsPackagesForNewerTools() throws {
        #expect(PackageMirrors.suspects(in: "error: Dependencies could not be resolved because 'nuke' >= 14.0.0 contains incompatible tools version (6.4.0) and root depends on 'nuke' 14.0.0.") == ["nuke"])
        #expect(PackageMirrors.suspects(in: "error: 'nuke' is not there").isEmpty)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mirrors-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        func write(_ text: String, _ name: String) throws {
            let file = URL(fileURLWithPath: folder + "/" + name)
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: file, atomically: true, encoding: .utf8)
        }
        try write("// swift-tools-version: 99.1\nimport PackageDescription\nlet package = Package(name: \"Later\", products: [.library(name: \"Later\", targets: [\"Later\"])], targets: [.target(name: \"Later\")])", "Later/Package.swift")
        try write("public let later = 1", "Later/Sources/Later/Later.swift")
        for words in [["init", "-q"], ["add", "."], ["-c", "user.name=a", "-c", "user.email=a@localhost", "commit", "-qm", "one"], ["tag", "1.0.0"]] {
            #expect(try runProcess(["git", "-C", folder + "/Later"] + words).status == 0)
        }
        try write("// swift-tools-version: 6.0\nimport PackageDescription\nlet package = Package(name: \"App\", dependencies: [.package(url: \"file://\(folder)/Later\", from: \"1.0.0\")], targets: [.target(name: \"App\", dependencies: [\"Later\"])])", "App/Package.swift")
        try write("import Later\npublic let now = later", "App/Sources/App/App.swift")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "build", folder + "/App", "-o", folder + "/out"])
        #expect(result.status == 0 && result.errors.contains("later asks for newer Swift tools"), "\(result.output)\(result.errors)")
        #expect(!FileManager.default.fileExists(atPath: folder + "/App/Package.resolved"))
    }

    @Test func linksWithOtherCapitalsAreMended() throws {
        let files = FileManager.default, root = files.temporaryDirectory.appendingPathComponent("links-\(UUID().uuidString)").path
        defer { try? files.removeItem(atPath: root) }
        try files.createDirectory(atPath: root + "/include/Realm", withIntermediateDirectories: true)
        try files.createDirectory(atPath: root + "/Realm", withIntermediateDirectories: true)
        for name in ["A.h", "B.h"] { try "// \(name)".write(toFile: root + "/Realm/" + name, atomically: true, encoding: .utf8) }
        try files.createSymbolicLink(atPath: root + "/include/Realm/A.h", withDestinationPath: "../../Realm/A.h")
        try files.createSymbolicLink(atPath: root + "/include/Realm/B.h", withDestinationPath: "../../realm/B.h")
        try files.createSymbolicLink(atPath: root + "/include/Realm/C.h", withDestinationPath: "../../realm/C.h")
        PackageLoader.mendLinks(in: root + "/include")
        #expect(try ["A.h", "B.h", "C.h"].map { try files.destinationOfSymbolicLink(atPath: root + "/include/Realm/" + $0) } == ["../../Realm/A.h", "../../Realm/B.h", "../../realm/C.h"])
    }
}
