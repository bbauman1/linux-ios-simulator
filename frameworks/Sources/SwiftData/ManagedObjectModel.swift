public import CoreData
import Foundation

/// An entity whose hash is the one that a store of SwiftData keeps.
private final class ModelEntity: NSEntityDescription, @unchecked Sendable {
  var hashOfModel = Data()
  override var versionHash: Data { hashOfModel }
}
extension EntityInfo {
  /// Changes when what a store holds of this model does.
  var versionHash: Data {
    let parts = properties.filter { !$0.isEphemeral }.map { "\($0.name):\($0.type):\($0.attribute.isUnique):\($0.relationship?.deleteRule.rawValue ?? ""):\($0.relationship?.hashModifier ?? $0.attribute.hashModifier ?? "")" }
    return Data((name + "|" + parts.sorted().joined(separator: ";")).utf8)
  }
}
extension NSManagedObjectModel {
  /// The same models for Core Data, for instance to ask whether a store fits them.
  public static func makeManagedObjectModel(for types: [any PersistentModel.Type], mergedWith other: NSManagedObjectModel? = nil) -> NSManagedObjectModel? {
    let infos = Schema(types).models, result = NSManagedObjectModel()
    var entities: [String: ModelEntity] = [:]
    for info in infos {
      let entity = ModelEntity(); entity.name = info.name; entity.hashOfModel = sha256(info.versionHash); entity.uniquenessConstraints = info.unique
      entities[info.name] = entity
    }
    var relationships: [String: [String: NSRelationshipDescription]] = [:]
    for info in infos {
      entities[info.name]!.properties = info.properties.filter { !$0.isEphemeral }.map { property in
        let optional = property.type as? any AnyOptional.Type
        if let target = property.target {
          let one = NSRelationshipDescription(); one.name = property.name; one.isOptional = optional != nil || property.isMany
          one.destinationEntity = entities[EntityInfo.name(target)]; one.minCount = 0; one.maxCount = property.isMany ? 0 : 1
          one.deleteRule = switch property.relationship?.deleteRule { case .cascade: .cascadeDeleteRule; case .deny: .denyDeleteRule; case .noAction: .noActionDeleteRule; default: .nullifyDeleteRule }
          relationships[info.name, default: [:]][property.name] = one
          return one
        }
        let one = NSAttributeDescription(); one.name = property.name; one.isOptional = optional != nil
        one.attributeType = switch optional?.wrapped ?? property.type {
        case is String.Type: .stringAttributeType
        case is Bool.Type: .booleanAttributeType
        case is Double.Type: .doubleAttributeType
        case is Float.Type: .floatAttributeType
        case is Int16.Type: .integer16AttributeType
        case is Int32.Type: .integer32AttributeType
        case is any FixedWidthInteger.Type: .integer64AttributeType
        case is Decimal.Type: .decimalAttributeType
        case is Date.Type: .dateAttributeType
        case is Data.Type: .binaryDataAttributeType
        case is UUID.Type: .UUIDAttributeType
        case is URL.Type: .URIAttributeType
        default: .transformableAttributeType
        }
        return one
      }
    }
    for info in infos { for property in info.properties { if let target = property.target, let inverse = property.inverse { relationships[info.name]?[property.name]?.inverseRelationship = relationships[EntityInfo.name(target)]?[inverse.name] } } }
    result.entities = infos.map { entities[$0.name]! } + (other?.entities ?? []).filter { entities[$0.name ?? ""] == nil }.map { $0.copy() as! NSEntityDescription }
    return result
  }
}
