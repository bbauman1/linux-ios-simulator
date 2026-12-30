import Foundation
import Testing
@testable import SimBuildCore

@Suite struct XcodeGenTests {
    private let folder = NSTemporaryDirectory() + "xcodegen-" + UUID().uuidString

    private func write(_ text: String, to name: String) throws {
        let path = folder + "/" + name
        try FileManager.default.createDirectory(atPath: path.deletingLastPathComponent, withIntermediateDirectories: true)
        try text.write(toFile: path, atomically: true, encoding: .utf8)
    }
    private func load(_ program: String?, path: String? = nil) throws -> BuildGraph {
        var toolchain = Toolchain()
        if let program {
            try write("#!/bin/sh\n" + program, to: "tools/xcodegen")
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder + "/tools/xcodegen")
            toolchain.xcodeGen = ["echo", folder + "/tools/xcodegen"]
        }
        return try Workspace.load(path ?? folder + "/App", options: LoadOptions(locations: BuildLocations(root: folder + "/out"), toolchain: toolchain, readPackages: false))
    }

    @Test func makesTheProject() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let sampler = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path + "/Fixtures/HelloObjC"
        let project = try #require(try FileManager.default.contentsOfDirectory(atPath: sampler).first { $0.hasSuffix(".xcodeproj") })
        try write("name: App", to: "App/project.yml")
        try write("{}", to: "App/\(project)/project.xcworkspace/xcshareddata/swiftpm/Package.resolved")  // in git without the project
        #expect(throws: SimBuildError.self) { try load(nil) }
        #expect(throws: SimBuildError.self) { try load("echo no such spec; exit 1") }
        #expect(throws: SimBuildError.self) { try load("exit 0") }
        // It has a user's name, runs in the folder, and may fail once the project is there.
        let make = "[ \"$1\" = generate ] && [ -n \"$USER\" ] && [ -f project.yml ] && cp -r '\(sampler)/\(project)' . ; exit 1"
        #expect(try !load(make).allTargets.isEmpty)
        #expect(try !load("rm -rf *", path: folder + "/App/" + project).allTargets.isEmpty)  // not again
    }

    @Test func leavesOtherFoldersAlone() throws {
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder + "/App", withIntermediateDirectories: true)
        #expect(throws: SimBuildError.self) { try load("exit 0") }  // no project.yml, so XcodeGen is not for it
    }
}
