import Foundation
import Testing
@testable import SimBuildCore

@Suite struct MappingModelTests {
    /// As Xcode writes it, without the copies of both models that it holds.
    private func write(_ expression: String) throws -> String {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/Move.xcmappingmodel").path
        try Files.writeIfChanged("""
        <?xml version="1.0" standalone="yes"?>
        <!DOCTYPE database SYSTEM "file:///System/Library/DTDs/CoreData.dtd">
        <database>
            <object type="XDDEVMAPPINGMODEL" id="z1">
                <attribute name="sourcemodelpath" type="string">App/Shop.xcdatamodeld/Shop.xcdatamodel</attribute>
                <attribute name="destinationmodelpath" type="string">App/Shop.xcdatamodeld/Shop 2.xcdatamodel</attribute>
                <relationship name="entitymappings" type="0/0" destination="XDDEVENTITYMAPPING" idrefs="z2 z3"></relationship>
            </object>
            <object type="XDDEVENTITYMAPPING" id="z2">
                <attribute name="sourcename" type="string">Item</attribute>
                <attribute name="mappingnumber" type="int16">2</attribute>
                <attribute name="destinationname" type="string">Item</attribute>
                <relationship name="attributemappings" type="0/0" destination="XDDEVATTRIBUTEMAPPING" idrefs="z5 z4"></relationship>
                <relationship name="relationshipmappings" type="0/0" destination="XDDEVRELATIONSHIPMAPPING" idrefs="z6"></relationship>
            </object>
            <object type="XDDEVENTITYMAPPING" id="z3">
                <attribute name="migrationpolicyclassname" type="string">ListPolicy</attribute>
                <attribute name="sourcename" type="string">List</attribute>
                <attribute name="mappingnumber" type="int16">1</attribute>
                <attribute name="destinationname" type="string">Basket</attribute>
            </object>
            <object type="XDDEVATTRIBUTEMAPPING" id="z4">
                <attribute name="name" type="string">price</attribute>
            </object>
            <object type="XDDEVATTRIBUTEMAPPING" id="z5">
                <attribute name="valueexpressiondata" type="binary">\(expression)</attribute>
                <attribute name="name" type="string">isOpen</attribute>
            </object>
            <object type="XDDEVRELATIONSHIPMAPPING" id="z6">
                <attribute name="name" type="string">list</attribute>
            </object>
        </database>
        """, to: path + "/xcmapping.xml")
        return path
    }
    /// $source.<key>, archived
    private func archive(_ key: String) -> String {
        func uid(_ n: Int) -> String { "<dict><key>CF$UID</key><integer>\(n)</integer></dict>" }
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>$archiver</key><string>NSKeyedArchiver</string><key>$top</key><dict><key>root</key>\(uid(1))</dict><key>$objects</key><array><string>$null</string>
        <dict><key>$class</key>\(uid(9))<key>NSOperand</key>\(uid(2))<key>NSSelectorName</key>\(uid(4))<key>NSArguments</key>\(uid(5))</dict>
        <dict><key>$class</key>\(uid(10))<key>NSVariable</key>\(uid(3))</dict><string>source</string><string>valueForKeyPath:</string>
        <dict><key>$class</key>\(uid(8))<key>NS.objects</key><array>\(uid(6))</array></dict><dict><key>$class</key>\(uid(11))<key>NSKeyPath</key>\(uid(7))</dict><string>\(key)</string>
        <dict><key>$classname</key><string>NSMutableArray</string></dict><dict><key>$classname</key><string>NSKeyPathExpression</string></dict>
        <dict><key>$classname</key><string>NSVariableExpression</string></dict><dict><key>$classname</key><string>NSKeyPathSpecifierExpression</string></dict></array></dict></plist>
        """
        return Data(xml.utf8).base64EncodedString(options: .lineLength76Characters)
    }

    @Test func compilesAMappingModel() throws {
        let compiled = try MappingModel(write(archive("isPublic")), moduleName: "App").compiled
        #expect(compiled["source"] as? String == "Shop")
        #expect(compiled["destination"] as? String == "Shop 2")
        let entities = try #require(compiled["entities"] as? [[String: Any]])
        #expect(entities.map { $0["destination"] as? String } == ["Basket", "Item"])
        #expect(entities.map { $0["policy"] as? String } == ["App.ListPolicy", nil])
        let attributes = try #require(entities[1]["attributes"] as? [[String: Any]])
        #expect(attributes.map { $0["name"] as? String } == ["isOpen", "price"])
        #expect(attributes.map { $0["expression"] as? String } == ["$source.isPublic", nil])
        #expect((entities[1]["relationships"] as? [[String: Any]])?.count == 1)
    }

    @Test func refusesAnExpressionItCannotRead() throws {
        #expect(throws: SimBuildError.self) { try MappingModel(write("AAAA"), moduleName: "App") }
    }
}
