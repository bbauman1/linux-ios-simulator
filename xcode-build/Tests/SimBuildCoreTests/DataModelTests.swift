import Foundation
import Testing
@testable import SimBuildCore

@Suite struct DataModelTests {
    /// A temporary `Shop.xcdatamodeld` with the given versions.
    private func model(_ versions: [String: String], current: String? = nil) throws -> String {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/Shop.xcdatamodeld").path
        for (name, entities) in versions {
            try Files.writeIfChanged("<?xml version=\"1.0\"?>\n<model sourceLanguage=\"Swift\">\(entities)</model>", to: "\(path)/\(name).xcdatamodel/contents")
        }
        if let current {
            let data = try PropertyListSerialization.data(fromPropertyList: ["_XCCurrentVersionName": current + ".xcdatamodel"], format: .xml, options: 0)
            try Files.writeIfChanged(data, to: path + "/.xccurrentversion")
        }
        return path
    }

    private let shop = """
    <entity name="Item" representedClassName=".ShopItem" codeGenerationType="class">
        <attribute name="price" attributeType="Decimal" defaultValueString="1.50"/>
        <attribute name="count" attributeType="Integer 32" defaultValueString="3" minValueString="1" usesScalarValueType="YES"/>
        <attribute name="default" optional="YES" attributeType="Boolean" defaultValueString="YES" usesScalarValueType="NO"/>
        <attribute name="tags" optional="YES" attributeType="Transformable" customClassName="[String]"/>
        <attribute name="added" attributeType="Date" defaultDateTimeInterval="600" elementID="created"/>
        <relationship name="lists" toMany="YES" ordered="YES" deletionRule="Cascade" destinationEntity="List" inverseName="items" inverseEntity="List"/>
        <fetchIndex name="byCount"><fetchIndexElement property="count" type="Binary" order="descending"/></fetchIndex>
        <uniquenessConstraints><uniquenessConstraint><constraint value="price"/></uniquenessConstraint></uniquenessConstraints>
        <userInfo><entry key="a" value="b"/></userInfo>
    </entity>
    <entity name="Gift" representedClassName="Other.Gift" parentEntity="Item" codeGenerationType="category"/>
    <entity name="List" isAbstract="YES">
        <relationship name="items" optional="YES" maxCount="1" deletionRule="Nullify" destinationEntity="Item" inverseName="lists" inverseEntity="Item"/>
    </entity>
    <elements><element name="Item" width="1"/></elements>
    """

    @Test func compilesAModel() throws {
        let model = try DataModel(DataModel.versions(model(["Shop": shop])).current)
        #expect(model.diagnostics.isEmpty)
        let text = try jsonText(model.compiled(moduleName: "App"))
        let result = try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        let entities = try #require(result["entities"] as? [[String: Any]])
        #expect(entities.map { $0["class"] as? String } == ["ShopItem", "Gift", "NSManagedObject"])
        #expect(entities.map { $0["module"] as? String } == ["App", "Other", nil])
        #expect(entities[1]["parent"] as? String == "Item")
        #expect(entities[2]["abstract"] as? Bool == true)
        let attributes = try #require(entities[0]["attributes"] as? [[String: Any]])
        #expect(attributes[0]["default"] as? String == "1.50")
        #expect(attributes[1]["default"] as? Int == 3 && attributes[1]["minimum"] as? Int == 1)
        #expect(attributes[2]["default"] as? Bool == true)
        #expect(attributes[4]["default"] as? Double == 600 && attributes[4]["renamingIdentifier"] as? String == "created")
        let lists = try #require((entities[0]["relationships"] as? [[String: Any]])?.first)
        #expect(lists["deleteRule"] as? String == "cascade" && lists["ordered"] as? Bool == true && lists["maximumCount"] == nil)
        #expect((entities[2]["relationships"] as? [[String: Any]])?.first?["maximumCount"] as? Int == 1)
        #expect(entities[0]["uniquenessConstraints"] as? [[String]] == [["price"]])
        #expect(entities[0]["userInfo"] as? [String: String] == ["a": "b"])
    }

    @Test func generatesClasses() throws {
        let source = try DataModel(DataModel.versions(model(["Shop": shop])).current).swiftSource()
        for line in ["@objc(ShopItem)\npublic class ShopItem: NSManagedObject {}", "NSFetchRequest<ShopItem>(entityName: \"Item\")",
                     "var price: NSDecimalNumber?", "var count: Int32", "var `default`: NSNumber?", "var tags: [String]?", "var added: Date?",
                     "var lists: NSOrderedSet?", "@objc(insertObject:inListsAtIndex:)\n    @NSManaged public func insertIntoLists(_ value: NSManagedObject, at idx: Int)",
                     "extension ShopItem: Identifiable {}", "extension Gift {"] {
            #expect(source.contains(line), "\(line)")
        }
        // The app may say it itself.
        let parsed = try DataModel(DataModel.versions(model(["Shop": shop])).current)
        let own = FileManager.default.temporaryDirectory.appendingPathComponent("own-\(UUID().uuidString).swift").path
        defer { try? FileManager.default.removeItem(atPath: own) }
        try "extension ShopItem : Hashable2, Identifiable {\n}".write(toFile: own, atomically: true, encoding: .utf8)
        #expect(parsed.identifiable(in: [own]) == ["ShopItem"])
        #expect(!parsed.swiftSource(identifiable: ["ShopItem"]).contains("extension ShopItem: Identifiable"))
        let free = parsed.swiftSource(macros: true, nonisolated: true)
        #expect(free.contains("\nnonisolated public class ShopItem") && free.contains("\nnonisolated extension ShopItem {") && !free.contains("\nextension "))
        let macros = try DataModel(DataModel.versions(model(["Shop": shop])).current).swiftSource(macros: true)
        #expect(!macros.contains("@objc") && !macros.contains("@nonobjc") && !macros.contains("@NSManaged"))
        #expect(macros.contains("    @_NSManaged public var count: Int32"))
        #expect(macros.contains("    @_NSManagedFunction public func insertIntoLists(_ value: NSManagedObject, at idx: Int)"))
        #expect(!source.contains("class Gift") && !source.contains("extension Gift: Identifiable") && !source.contains("extension List"))
    }

    @Test func usesTheCurrentVersion() throws {
        let entity = "<entity name=\"A\"/>"
        #expect(try DataModel.versions(model(["Shop": entity, "Shop 2": entity], current: "Shop 2")).current.hasSuffix("/Shop 2.xcdatamodel"))
        #expect(try DataModel.versions(model(["A": entity, "Shop": entity])).current.hasSuffix("/Shop.xcdatamodel"))
        #expect(throws: SimBuildError.self) { try DataModel.versions(model(["Shop": entity], current: "Shop 3")) }
    }

    @Test func removesOldVersions() throws {
        let entity = "<entity name=\"A\"/>"
        let path = try model(["Shop": entity, "Shop 2": entity], current: "Shop 2"), output = path + "/../Shop.momd"
        func files() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: output).sorted() }
        try ToolSteps.dataModel(path, moduleName: "App", output: output, stamp: path + "/../stamp")
        #expect(try files() == ["Shop 2.mom", "Shop.mom", "VersionInfo.plist"])
        try FileManager.default.removeItem(atPath: path + "/Shop.xcdatamodel/contents") // as Xcode 3 wrote it
        try ToolSteps.dataModel(path, moduleName: "App", output: output, stamp: path + "/../stamp")
        #expect(try files() == ["Shop 2.mom", "VersionInfo.plist"])
        try FileManager.default.removeItem(atPath: path + "/Shop.xcdatamodel")
        try ToolSteps.dataModel(path, moduleName: "App", output: output, stamp: path + "/../stamp")
        #expect(try files() == ["Shop 2.mom", "VersionInfo.plist"])
    }

    /// Apps look up the versions of a model in VersionInfo.plist. frameworks/Tests/CoreDataMigrationTests.swift has the same number.
    @Test func listsTheHashOfEveryEntity() throws {
        let path = try model(["Shop": """
        <entity name="Author"><relationship name="books" toMany="YES" destinationEntity="Book" inverseName="author" inverseEntity="Book"/></entity>
        <entity name="Book"><attribute name="title" optional="YES" attributeType="String"/>
        <attribute name="pages" attributeType="Integer 64" defaultValueString="NO"/>
        <relationship name="author" optional="YES" maxCount="1" destinationEntity="Author" inverseName="books" inverseEntity="Author"/></entity>
        """], current: "Shop"), output = path + "/../Shop.momd"
        try ToolSteps.dataModel(path, moduleName: "App", output: output, stamp: path + "/../stamp")
        let information = try PropertyListSerialization.propertyList(from: Data(contentsOf: URL(fileURLWithPath: output + "/VersionInfo.plist")), format: nil) as? [String: Any]
        let hashes = (information?["NSManagedObjectModel_VersionHashes"] as? [String: [String: Data]])?["Shop"]
        #expect(hashes?.keys.sorted() == ["Author", "Book"])
        #expect(hashes?["Book"]?.map { String(format: "%02x", $0) }.joined() == "5a4a353f70433517d52116b4b1791812fa113f2685bb7f5653d2f309b50d85fb")
        #expect(readText(output + "/Shop.mom")?.replacingOccurrences(of: " ", with: "").contains("\"default\":0") == true, "NO is no whole number")
    }

    @Test func reportsProblems() throws {
        let model = try DataModel(DataModel.versions(model(["Shop": """
        <entity name="A" parentEntity="B" shiny="YES"><relationship name="x" destinationEntity="C"/></entity>
        <entity name="B" parentEntity="A"><relationship name="y" destinationEntity="A" inverseName="z" inverseEntity="A"/></entity>
        """])).current)
        let messages = model.diagnostics.map(\.message)
        #expect(messages.contains("A.x: the destination entity does not exist"))
        #expect(messages.contains("B.y: the inverse relationship z does not exist"))
        #expect(messages.contains("A: its parent entities form a circle"))
        #expect(messages.contains("shiny of <entity> is not supported yet"))
    }

    /// Through a whole build, in a package whose only resource is a model. Xcode compiles it as well when it should be copied.
    @Test(arguments: [".process(\"Resources\")", ".copy(\"Resources/Shop.xcdatamodeld\")"]) func goesIntoTheResourceBundle(rule: String) throws {
        let folder = try model(["Shop": "<entity name=\"A\" representedClassName=\"A\"/>"]) + "/.."
        let package = URL(fileURLWithPath: folder).standardizedFileURL.path + "/Package"
        try Files.writeIfChanged("""
        // swift-tools-version: 5.9
        import PackageDescription
        let package = Package(name: "Store", targets: [.target(name: "Store", resources: [\(rule)]),
                                                       .testTarget(name: "StoreTests", dependencies: ["Store"])])
        """, to: package + "/Package.swift")
        try Files.writeIfChanged("import Foundation\npublic let model = Bundle.module.url(forResource: \"Shop\", withExtension: \"momd\")\n",
                                 to: package + "/Sources/Store/Store.swift")
        try Files.writeIfChanged("import XCTest\nimport Store\nfinal class T: XCTestCase { func testModel() { XCTAssertNotNil(model) } }\n",
                                 to: package + "/Tests/StoreTests/T.swift")
        try FileManager.default.createDirectory(atPath: package + "/Sources/Store/Resources", withIntermediateDirectories: true)
        try FileManager.default.moveItem(atPath: folder + "/Shop.xcdatamodeld", toPath: package + "/Sources/Store/Resources/Shop.xcdatamodeld")
        let result = try runProcess([Bundle.main.bundlePath + "/simbuild", "test", package, "-o", package + "/out"])
        #expect(result.status == 0, "\(result.output)\(result.errors)")
    }
}
