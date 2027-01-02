import Foundation
import Testing
@testable import SimBuildCore

@Suite struct IntentDefinitionTests {
    private func definition() throws -> IntentDefinition {
        func parameter(_ name: String, _ type: String, _ more: [String: Any] = [:]) -> [String: Any] {
            Dictionary(uniqueKeysWithValues: (["Name": name, "Type": type] as [String: Any]).merging(more) { $1 }.map { ("INIntentParameter" + $0, $1) })
        }
        let water: [String: Any] = [
            "INIntentName": "WaterPlant", "INIntentType": "Custom",
            "INIntentParameters": [
                parameter("plant", "Object", ["ObjectType": "Plant", "SupportsResolution": true, "SupportsDynamicEnumeration": true, "SupportsSearch": true]),
                parameter("amount", "Integer", ["EnumType": "Amount", "SupportsResolution": true, "Metadata": ["INIntentParameterMetadataDefaultValue": "Alot"]]),
                parameter("cups", "Decimal", ["SupportsResolution": true, "UnsupportedReasons": [["INIntentParameterUnsupportedReasonCode": "tooMuch"]]]),
                parameter("rooms", "String", ["SupportsMultipleValues": true, "SupportsResolution": true]),
            ],
            "INIntentResponse": [
                "INIntentResponseCodes": [["INIntentResponseCodeName": "success", "INIntentResponseCodeFormatString": "Watered ${plant.displayString}."], ["INIntentResponseCodeName": "failure"], ["INIntentResponseCodeName": "noWater"]],
                "INIntentResponseParameters": [["INIntentResponseParameterName": "plant", "INIntentResponseParameterType": "Object", "INIntentResponseParameterObjectType": "Plant"]],
            ],
        ]
        let root: [String: Any] = [
            "INIntents": [water, ["INIntentName": "SendMessage", "INIntentType": "System"]],
            "INTypes": [["INTypeName": "Plant", "INTypeProperties": [["INTypePropertyName": "identifier", "INTypePropertyType": "String", "INTypePropertyDefault": true], ["INTypePropertyName": "height", "INTypePropertyType": "Length"]]]],
            "INEnums": [["INEnumName": "Amount", "INEnumValues": [["INEnumValueName": "unknown"], ["INEnumValueName": "Alot", "INEnumValueIndex": 2]]]],
        ]
        return try IntentDefinition(data: PropertyListSerialization.data(fromPropertyList: root, format: .xml, options: 0), name: "Test")
    }

    @Test func writesClassesAsXcodeDoes() throws {
        let source = try definition().swiftSource(name: "Test.intentdefinition")
        for part in [
            "public enum Amount: Int", "case `alot` = 2", "public class AmountResolutionResult: INEnumResolutionResult",
            "public class Plant: INObject", "public var `height`: Measurement<UnitLength>?", "public class func success(with resolvedObject: Plant) -> Self",
            "public class WaterPlantIntent: INIntent", "public var `plant`: Plant?", "public var `amount`: Amount {", "public var `cups`: NSNumber?", "public var `rooms`: [String]?", "new.`amount` = .`alot`",
            "func resolvePlant(for intent: WaterPlantIntent, with completion: @escaping (PlantResolutionResult) -> Void)", "func resolvePlant(for intent: WaterPlantIntent) async -> PlantResolutionResult",
            "func resolveCups(for intent: WaterPlantIntent) async -> WaterPlantCupsResolutionResult", "func resolveRooms(for intent: WaterPlantIntent) async -> [INStringResolutionResult]",
            "func providePlantOptionsCollection(for intent: WaterPlantIntent, searchTerm: String?, with completion: @escaping (INObjectCollection<Plant>?, (any Error)?) -> Void)",
            "func defaultPlant(for intent: WaterPlantIntent) -> Plant?", "public enum WaterPlantCupsUnsupportedReason: Int", "case `tooMuch` = 1",
            "case `noWater` = 100", "public static func `success`(`plant`: Plant) -> WaterPlantIntentResponse", "func handle(intent: WaterPlantIntent, completion: @escaping (WaterPlantIntentResponse) -> Void)",
        ] { #expect(source.contains(part), "\(part)") }
        #expect(!source.contains("SendMessage"), "Apple's own intents have their classes already")
        #expect(!source.contains("`identifier`"), "INObject has it already")
    }

    @Test func refusesOtherFiles() { #expect(throws: SimBuildError.self) { try IntentDefinition(data: Data("{".utf8), name: "Bad") } }
}
