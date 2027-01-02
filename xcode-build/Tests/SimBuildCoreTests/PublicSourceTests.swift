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
        let stone = """
        struct Stone {
          let size: Float, table: Float
          func build(_ ks: [Float]) -> [Float] {
            let tops = ks.map { $0 * table + other }
            let table = [1, 2], other = 3
            return tops
          }
        }
        """
        #expect(ToolSteps.nameHiddenProperties(stone)?.contains("ks.map { $0 * self.table + other }") == true)
        #expect(ToolSteps.nameHiddenProperties(stone.replacingOccurrences(of: "size: Float, table", with: "size")) == nil)
        #expect(ToolSteps.nameHiddenProperties("struct A {\n    var table = 1\n    func f() -> Int {\n        if let table = found { return table }\n        let table = 2\n    }\n}") == nil)
        #expect(ToolSteps.nameHiddenProperties("    guard lock.withLock({ page == nil }) else { return }\n}\n    let page = 1") == nil)
    }
}
