import Foundation

/// Many apps leave their Xcode project out of git and have XcodeGen make it from `project.yml`.
enum XcodeGen {
    /// The folder to run XcodeGen in, when what should be opened there still has to be made.
    static func folder(for rawPath: String) -> String? {
        var folder = absolute(rawPath, relativeTo: FileManager.default.currentDirectoryPath)
        if folder.pathExtension == "xcodeproj" {
            guard !isProject(folder) else { return nil }
            folder = folder.deletingLastPathComponent
        }
        guard Files.exists(folder.appending(path: "project.yml")) else { return nil }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        let ready = names.contains { $0.pathExtension == "xcworkspace" || $0.pathExtension == "xcodeproj" && isProject(folder.appending(path: $0)) }
        return ready ? nil : folder
    }
    /// Schemes and package versions are often in git without the project itself.
    private static func isProject(_ path: String) -> Bool {
        ["project.pbxproj", "project.xcproj"].contains { Files.exists(path.appending(path: $0)) }
    }

    static func generateIfNeeded(for path: String, toolchain: Toolchain) throws {
        guard let folder = folder(for: path) else { return }
        guard !toolchain.xcodeGen.isEmpty else {
            throw SimBuildError("\(folder) has a project.yml and no Xcode project. Run `xcodegen generate` there first")
        }
        func say(_ text: String) { FileHandle.standardError.write(Data("note: \(text)\n".utf8)) }
        say("making the Xcode project from \(folder.appending(path: "project.yml")) with XcodeGen")
        // The command prints the program's path. What it says meanwhile is shown as it comes, because the first time takes minutes.
        let process = Process(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = toolchain.xcodeGen
        process.standardOutput = output
        try process.run()
        let program = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        process.waitUntilExit()
        guard process.terminationStatus == 0, !program.isEmpty else { throw SimBuildError("XcodeGen could not be set up, so there is no Xcode project to build") }
        // XcodeGen asks for the user's name, which containers often don't have.
        let user = ProcessInfo.processInfo.environment["USER"].flatMap { $0.isEmpty ? nil : $0 } ?? "user"
        let result = try runProcess(["USER=\(user)", "LOGNAME=\(user)", program, "generate"], directory: folder)
        let said = (result.output + result.errors).trimmingCharacters(in: .whitespacesAndNewlines)
        // Commands of the app's own that run afterwards may need a Mac, while the project is there already.
        if self.folder(for: path) != nil { throw SimBuildError("XcodeGen could not make the Xcode project:\n\(said)") }
        if result.status != 0 { say("XcodeGen made the project and then reported:\n\(said)") }
    }
}
