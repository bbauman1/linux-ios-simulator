import Foundation
import Testing
@testable import SimBuildCore

@Suite struct PublicSourceTests {
    private let manifest: [String: Any] = ["targets": [
        ["name": "Motion", "type": "regular", "dependencies": [["byName": ["Shapes", NSNull()]]], "settings": []],
        ["name": "Shapes", "type": "regular", "dependencies": []],
        ["name": "Net", "type": "regular", "dependencies": [["product": ["Log", "log", NSNull(), NSNull()]]]],
        ["name": "MotionTests", "type": "test", "dependencies": []],
    ] as [[String: Any]]]

    private func names(_ name: String, uses: [String]? = nil) throws -> [String]? {
        var part = try #require(PublicSource.parts(of: name, address: "https://github.com/someone/motion/releases/download/4.6.1/Motion.xcframework.zip").first)
        part.uses = uses
        return part.targets(in: manifest)?.compactMap { $0["name"] as? String }
    }

    @Test func takesTheTargetAndWhatItNeeds() throws {
        let part = try #require(PublicSource.parts(of: "Motion", address: "https://github.com/someone/motion/releases/download/4.6.1/Motion.xcframework.zip").first)
        #expect(part.repository.owner == "someone" && part.repository.repository == "motion" && part.repository.version == "4.6.1")
        #expect(try names("Motion") == ["Shapes", "Motion"])
        #expect(try names("Motion", uses: ["Other"]) == ["Motion"])
        // Other packages aren't fetched, tests aren't libraries, and some repositories have only the compiled library.
        #expect(try names("Net") == nil)
        #expect(try names("MotionTests") == nil)
        #expect(try names("Missing") == nil)
        #expect(PublicSource.parts(of: "Motion", address: "https://example.com/Motion.zip").isEmpty)
    }

    @Test func findsTheProjectThatMakesAFramework() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("made-\(UUID().uuidString)").path, repository = folder + "/notes-ios"
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("int one(void) { return 1; }", to: repository + "/One.m")
        try Files.writeIfChanged("""
            { objectVersion = 56; rootObject = P; objects = {
            P = { isa = PBXProject; mainGroup = G; targets = (M, T); buildConfigurationList = L; };
            G = { isa = PBXGroup; children = (F); sourceTree = "<group>"; }; F = { isa = PBXFileReference; path = One.m; lastKnownFileType = sourcecode.c.objc; sourceTree = "<group>"; };
            B = { isa = PBXBuildFile; fileRef = F; }; S = { isa = PBXSourcesBuildPhase; files = (B); };
            L = { isa = XCConfigurationList; buildConfigurations = (D); }; D = { isa = XCBuildConfiguration; name = Debug; buildSettings = { PRODUCT_NAME = Notes; }; };
            X = { isa = XCConfigurationList; buildConfigurations = (Y); }; Y = { isa = XCBuildConfiguration; name = Debug; buildSettings = { SDKROOT = macosx; PRODUCT_NAME = Notes; }; };
            M = { isa = PBXNativeTarget; name = NotesMac; productType = "com.apple.product-type.framework"; buildPhases = (S); buildConfigurationList = X; };
            T = { isa = PBXNativeTarget; name = NotesPhone; productType = "com.apple.product-type.framework"; buildPhases = (S); buildConfigurationList = L; };
            }; }
            """, to: repository + "/Notes.xcodeproj/project.pbxproj")
        func found(_ name: String, _ place: String) -> String? {
            PackageLoader.projectTarget(name, address: "https://github.com/\(place)/releases/download/1.0/Notes.xcframework.zip", directory: repository, options: LoadOptions(locations: BuildLocations(root: folder)))?.name
        }
        #expect(found("Notes", "Someone/Notes-iOS") == "NotesPhone")
        #expect(found("Other", "Someone/Notes-iOS") == nil)
        #expect(found("Notes", "Someone/notes-binary") == nil)
    }

    @Test func buildsGRDBWithItsEncryptedDatabase() throws {
        let parts = PublicSource.parts(of: "GRDB", address: "https://github.com/duckduckgo/GRDB.swift/releases/download/2.4.2/GRDB.xcframework.zip")
        #expect(parts.map(\.target) == ["SQLCipher", "GRDB"])
        let target = try #require(parts[1].targets(in: ["targets": [["name": "GRDB", "type": "regular", "dependencies": [["byName": ["CSQLite", NSNull()]]]] as [String: Any]]])?.first)
        #expect("\(target["dependencies"] ?? "")".contains("SQLCipher"))
        #expect("\(target["settings"] ?? "")".contains("GRDBCIPHER"))
    }

    @Test func namesPropertiesHiddenByALaterConstant() {
        let code = """
                guard lock.withLock({ page == nil && made.page == nil }) else { return }
                // Slow
                let page = load()
                use(page)
            """
        #expect(ToolSteps.nameHiddenProperties(code)?.contains("guard lock.withLock({ self.page == nil && made.page == nil }) else { return }") == true)
        #expect(ToolSteps.nameHiddenProperties(code.replacingOccurrences(of: "let page", with: "let other")) == nil)
        #expect(ToolSteps.nameHiddenProperties("    guard lock.withLock({ page == nil }) else { return }\n}\n    let page = 1") == nil)
    }
}
