@_exported import Foundation
#if canImport(FoundationAdditions)
@_exported import FoundationAdditions
public typealias _ComparisonPredicate = FoundationAdditions.NSComparisonPredicate
public typealias _PredicateExpression = FoundationAdditions.NSExpression
#endif

public enum NSAttributeType: UInt, Sendable {
  case undefinedAttributeType = 0, integer16AttributeType = 100, integer32AttributeType = 200, integer64AttributeType = 300, decimalAttributeType = 400, doubleAttributeType = 500
  case floatAttributeType = 600, stringAttributeType = 700, booleanAttributeType = 800, dateAttributeType = 900, binaryDataAttributeType = 1000, UUIDAttributeType = 1100
  case URIAttributeType = 1200, transformableAttributeType = 1800, objectIDAttributeType = 2000, compositeAttributeType = 2100
}
public enum NSDeleteRule: UInt, Sendable { case noActionDeleteRule = 0, nullifyDeleteRule, cascadeDeleteRule, denyDeleteRule }

open class NSPropertyDescription: NSObject, NSCopying, @unchecked Sendable {
  open var name = "", isOptional = true, isTransient = false, userInfo: [AnyHashable: Any]? = [:], renamingIdentifier: String?, versionHashModifier: String?, isIndexedBySpotlight = false
  public internal(set) weak var entity: NSEntityDescription!
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let new = type(of: self).init(); new.take(self); return new }
  func take(_ other: NSPropertyDescription) {
    name = other.name; isOptional = other.isOptional; isTransient = other.isTransient; userInfo = other.userInfo; renamingIdentifier = other.renamingIdentifier; versionHashModifier = other.versionHashModifier
  }
  open var versionHash: Data { sha256(Data(fingerprint.utf8)) }
  var fingerprint: String { "\(name)|\(isOptional)|\(isTransient)|\(versionHashModifier ?? "")" }
}

open class NSAttributeDescription: NSPropertyDescription, @unchecked Sendable {
  public struct AttributeType: RawRepresentable, Hashable, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    init(_ type: NSAttributeType) { rawValue = type.rawValue }
    public static let undefined = Self(.undefinedAttributeType), integer16 = Self(.integer16AttributeType), integer32 = Self(.integer32AttributeType), integer64 = Self(.integer64AttributeType), decimal = Self(.decimalAttributeType)
    public static let double = Self(.doubleAttributeType), float = Self(.floatAttributeType), string = Self(.stringAttributeType), boolean = Self(.booleanAttributeType), date = Self(.dateAttributeType), binaryData = Self(.binaryDataAttributeType)
    public static let uuid = Self(.UUIDAttributeType), uri = Self(.URIAttributeType), transformable = Self(.transformableAttributeType), objectID = Self(.objectIDAttributeType), composite = Self(.compositeAttributeType)
  }
  open var attributeType = NSAttributeType.undefinedAttributeType, defaultValue: Any?, attributeValueClassName: String?, valueTransformerName: String?
  open var allowsExternalBinaryDataStorage = false, preservesValueInHistoryOnDeletion = false, allowsCloudEncryption = false
  open var type: AttributeType { get { AttributeType(attributeType) } set { attributeType = NSAttributeType(rawValue: newValue.rawValue) ?? .undefinedAttributeType } }
  /// Lengths for text, seconds since 2001 for dates.
  var minimum: Double?, maximum: Double?, pattern: String?
  override func take(_ other: NSPropertyDescription) {
    super.take(other); guard let other = other as? NSAttributeDescription else { return }
    attributeType = other.attributeType; defaultValue = other.defaultValue; attributeValueClassName = other.attributeValueClassName; valueTransformerName = other.valueTransformerName
    minimum = other.minimum; maximum = other.maximum; pattern = other.pattern; allowsExternalBinaryDataStorage = other.allowsExternalBinaryDataStorage
  }
  override var fingerprint: String { super.fingerprint + "|\(attributeType.rawValue)" }
}
open class NSDerivedAttributeDescription: NSAttributeDescription, @unchecked Sendable {
  open var derivationExpression: _PredicateExpression?
  var derivation = ""
  override func take(_ other: NSPropertyDescription) { super.take(other); if let other = other as? NSDerivedAttributeDescription { derivationExpression = other.derivationExpression; derivation = other.derivation } }
}
open class NSRelationshipDescription: NSPropertyDescription, @unchecked Sendable {
  open weak var destinationEntity: NSEntityDescription? { didSet { destinationName = destinationEntity?.name } }
  open weak var inverseRelationship: NSRelationshipDescription? { didSet { inverseName = inverseRelationship?.name } }
  open var minCount = 0, maxCount = 0, deleteRule = NSDeleteRule.nullifyDeleteRule, isOrdered = false
  open var isToMany: Bool { maxCount != 1 }
  var destinationName: String?, inverseName: String?
  override func take(_ other: NSPropertyDescription) {
    super.take(other); guard let other = other as? NSRelationshipDescription else { return }
    destinationName = other.destinationName ?? other.destinationEntity?.name; inverseName = other.inverseName ?? other.inverseRelationship?.name
    minCount = other.minCount; maxCount = other.maxCount; deleteRule = other.deleteRule; isOrdered = other.isOrdered
  }
  override var fingerprint: String { super.fingerprint + "|\(destinationName ?? "")|\(inverseName ?? "")|\(isToMany)|\(isOrdered)" }

  // MARK: How it is stored
  enum Storage { case column, inverseColumn(NSRelationshipDescription), join(table: String, from: String, to: String, order: String, isSymmetric: Bool) }
  lazy var storage: Storage = {
    if !isToMany { return .column }
    if let inverse = inverseRelationship, !inverse.isToMany { return .inverseColumn(inverse) }
    let mine = "\(entity.name ?? "").\(name)", other = inverseRelationship.map { "\($0.entity.name ?? "").\($0.name)" }
    if other == nil || other! >= mine { return .join(table: mine, from: "a", to: "b", order: "a_order", isSymmetric: other == mine) }
    return .join(table: other!, from: "b", to: "a", order: "b_order", isSymmetric: false)
  }()
}
open class NSFetchedPropertyDescription: NSPropertyDescription, @unchecked Sendable {
  open var fetchRequest: NSFetchRequest<any NSFetchRequestResult>?
  override func take(_ other: NSPropertyDescription) { super.take(other); fetchRequest = (other as? NSFetchedPropertyDescription)?.fetchRequest }
}
open class NSExpressionDescription: NSPropertyDescription, @unchecked Sendable {
  open var expression: _PredicateExpression?, expressionResultType = NSAttributeType.undefinedAttributeType
  open var resultType: NSAttributeDescription.AttributeType { get { .init(expressionResultType) } set { expressionResultType = NSAttributeType(rawValue: newValue.rawValue) ?? .undefinedAttributeType } }
}
public enum NSFetchIndexElementType: UInt, Sendable { case binary = 0, rTree }
open class NSFetchIndexElementDescription: NSObject, @unchecked Sendable {
  public let property: NSPropertyDescription?, collationType: NSFetchIndexElementType; open var isAscending = true
  public init(property: NSPropertyDescription, collationType: NSFetchIndexElementType) { self.property = property; self.collationType = collationType }
}
open class NSFetchIndexDescription: NSObject, @unchecked Sendable {
  open var name: String, elements: [NSFetchIndexElementDescription]
  public init(name: String, elements: [NSFetchIndexElementDescription]?) { self.name = name; self.elements = elements ?? [] }
}

open class NSEntityDescription: NSObject, NSCopying, @unchecked Sendable {
  open var name: String?, managedObjectClassName: String! = "NSManagedObject", isAbstract = false, renamingIdentifier: String?, versionHashModifier: String?, userInfo: [AnyHashable: Any]? = [:]
  open var uniquenessConstraints: [[Any]] = [], indexes: [NSFetchIndexDescription] = []
  public internal(set) weak var superentity: NSEntityDescription?
  public internal(set) weak var managedObjectModel: NSManagedObjectModel!
  open var subentities: [NSEntityDescription] = [] { didSet { for entity in subentities { entity.superentity = self }; changed() } }
  var own: [NSPropertyDescription] = [], moduleName: String?
  private var known: [String: NSPropertyDescription]?
  public override init() { super.init() }
  func changed() { known = nil; foundClass = nil; subentities.forEach { $0.changed() } }

  open var properties: [NSPropertyDescription] {
    get { (superentity?.properties ?? []) + own }
    set { own = newValue.filter { property in superentity?.propertiesByName[property.name] !== property }; for property in own { property.entity = self }; changed() }
  }
  open var propertiesByName: [String: NSPropertyDescription] {
    if let known { return known }
    let all = Dictionary(properties.map { ($0.name, $0) }) { $1 }; known = all; return all
  }
  open var attributesByName: [String: NSAttributeDescription] { propertiesByName.compactMapValues { $0 as? NSAttributeDescription } }
  open var relationshipsByName: [String: NSRelationshipDescription] { propertiesByName.compactMapValues { $0 as? NSRelationshipDescription } }
  open func relationships(forDestination entity: NSEntityDescription) -> [NSRelationshipDescription] { relationshipsByName.values.filter { $0.destinationEntity === entity } }
  open var subentitiesByName: [String: NSEntityDescription] { Dictionary(subentities.map { ($0.name ?? "", $0) }) { $1 } }
  open func isKindOf(entity: NSEntityDescription) -> Bool { var next: NSEntityDescription? = self; while let here = next { if here === entity || here.name == entity.name { return true }; next = here.superentity }; return false }
  open var versionHash: Data { sha256(Data(((name ?? "") + properties.map(\.fingerprint).sorted().joined(separator: ";")).utf8)) }
  open func copy(with zone: NSZone? = nil) -> Any {
    let new = NSEntityDescription(); new.name = name; new.managedObjectClassName = managedObjectClassName; new.moduleName = moduleName; new.isAbstract = isAbstract; new.renamingIdentifier = renamingIdentifier
    new.versionHashModifier = versionHashModifier; new.userInfo = userInfo; new.uniquenessConstraints = uniquenessConstraints
    new.own = own.map { let property = $0.copy() as! NSPropertyDescription; property.entity = new; return property }
    new.subentities = subentities.map { $0.copy() as! NSEntityDescription }
    return new
  }
  open override var description: String { "(\(name ?? "")) name \(name ?? ""), managedObjectClassName \(managedObjectClassName ?? ""), properties \(propertiesByName.keys.sorted())" }

  var root: NSEntityDescription { superentity?.root ?? self }
  var family: [NSEntityDescription] { [self] + subentities.flatMap(\.family) }
  /// A name to compare constraints by.
  var constraints: [[String]] { (superentity?.constraints ?? []) + uniquenessConstraints.map { $0.compactMap { ($0 as? String) ?? ($0 as? NSPropertyDescription)?.name } } }

  // MARK: The Swift class
  private var foundClass: NSManagedObject.Type?
  nonisolated(unsafe) private static var seen: [String: NSManagedObject.Type] = [:]
  private static let lock = NSLock()
  /// Without Objective-C a class cannot be found by its bare name, so those that pass by are remembered.
  static func remember(_ type: NSManagedObject.Type) {
    guard type != NSManagedObject.self else { return }
    lock.withLock { seen[_names(type).short] = type }
    #if !canImport(FoundationAdditions)
    type.installManagedMethods()
    #endif
  }
  var objectClass: NSManagedObject.Type {
    if let foundClass { return foundClass }
    let name = managedObjectClassName ?? "NSManagedObject"
    guard name != "NSManagedObject" else { return NSManagedObject.self }
    let bare = name.split(separator: ".").last.map(String.init) ?? name
    var names = [name]; if let moduleName { names.insert("\(moduleName).\(bare)", at: 0) }
    if let main = Bundle.main.executableURL?.lastPathComponent { names.append("\(main.replacingOccurrences(of: "[^A-Za-z0-9_]", with: "_", options: .regularExpression)).\(bare)") }
    #if canImport(FoundationAdditions)
    names.removeAll { !$0.contains(".") }
    #endif
    for name in names { if let type = NSClassFromString(name) as? NSManagedObject.Type { foundClass = type; return type } }
    if let type = Self.lock.withLock({ Self.seen[bare] }) { foundClass = type; return type }
    #if canImport(FoundationAdditions)
    // Classes in a package's library, whose module the model doesn't name.
    if let type = _classes(named: bare).lazy.compactMap({ $0 as? NSManagedObject.Type }).first { foundClass = type; return type }
    #endif
    FileHandle.standardError.write(Data("CoreData: warning: there is no class \(name) for the entity \(self.name ?? ""), using NSManagedObject\n".utf8))
    return NSManagedObject.self
  }

  open class func entity(forEntityName name: String, in context: NSManagedObjectContext) -> NSEntityDescription? { context.persistentStoreCoordinator?.managedObjectModel.find(name) }
  open class func insertNewObject(forEntityName name: String, into context: NSManagedObjectContext) -> NSManagedObject {
    guard let entity = entity(forEntityName: name, in: context) else { fatalError("+entityForName: could not locate an entity named '\(name)' in this model.") }
    return entity.objectClass.init(entity: entity, insertInto: context)
  }
}

open class NSManagedObjectModel: NSObject, NSCopying, @unchecked Sendable {
  open var entities: [NSEntityDescription] = [] { didSet { link() } }
  open var versionIdentifiers: Set<AnyHashable> = []
  open var configurations: [String] { configured.keys.sorted() }
  private var configured: [String: [String]] = [:], templates: [String: NSFetchRequest<any NSFetchRequestResult>] = [:]
  open var localizationDictionary: [String: String]?
  /// The name of the version that this was read from
  var folder: URL?, fileName: String?
  /// The models that a coordinator uses, for `Book.entity()`.
  struct Weak { weak var model: NSManagedObjectModel? }
  nonisolated(unsafe) static var used: [Weak] = []
  static let lock = NSLock()

  public override init() { super.init() }
  /// Reads what the build made of an .xcdatamodeld, a folder with a JSON file for each version. Apple's own compiled models are not supported.
  public init?(contentsOf url: URL) {
    super.init()
    var file = url
    if url.pathExtension == "momd" || (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
      let information = (try? Data(contentsOf: url.appendingPathComponent("VersionInfo.plist"))).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [String: Any]
      guard let current = information?["NSManagedObjectModel_CurrentVersionName"] as? String else { return nil }
      file = url.appendingPathComponent(current + ".mom")
    }
    guard let data = try? Data(contentsOf: file) else { return nil }
    guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
      FileHandle.standardError.write(Data("CoreData: \(file.path) is not a model that this simulator's build made\n".utf8)); return nil
    }
    read(json); fileName = file.deletingPathExtension().lastPathComponent
    folder = file.absoluteURL.standardizedFileURL.deletingLastPathComponent(); if folder?.pathExtension == "momd" { folder = folder?.deletingLastPathComponent() }
  }
  public convenience init?(byMerging models: [NSManagedObjectModel]?) {
    guard let models, !models.isEmpty else { return nil }
    self.init()
    entities = models.flatMap { ($0.copy() as! NSManagedObjectModel).entities }; link()  // observers may stay quiet in an initializer
    for model in models { configured.merge(model.configured) { $0 + $1 }; templates.merge(model.templates) { $1 }; versionIdentifiers.formUnion(model.versionIdentifiers) }
    if models.count == 1 { fileName = models[0].fileName; folder = models[0].folder }
    link()  // Not every compiler runs didSet for what an initializer sets.
  }
  open class func mergedModel(from bundles: [Bundle]?) -> NSManagedObjectModel? {
    var urls: [URL] = []
    for bundle in bundles ?? [Bundle.main] { for kind in ["momd", "mom"] { for url in bundle.urls(forResourcesWithExtension: kind, subdirectory: nil) ?? [] { urls.append(url as URL) } } }
    return NSManagedObjectModel(byMerging: urls.compactMap(NSManagedObjectModel.init(contentsOf:)))
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let new = NSManagedObjectModel(); new.configured = configured; new.templates = templates; new.versionIdentifiers = versionIdentifiers; new.fileName = fileName; new.folder = folder
    let roots = entities.filter { $0.superentity == nil }.map { $0.copy() as! NSEntityDescription }, all = Dictionary(roots.flatMap(\.family).map { ($0.name ?? "", $0) }) { $1 }
    new.entities = entities.compactMap { all[$0.name ?? ""] }
    withExtendedLifetime(roots) {}
    return new
  }

  open var entitiesByName: [String: NSEntityDescription] { Dictionary(entities.map { ($0.name ?? "", $0) }) { $1 } }
  open var entityVersionHashesByName: [String: Data] { entitiesByName.mapValues(\.versionHash) }
  open func entities(forConfigurationName name: String?) -> [NSEntityDescription]? { guard let name, name != "PF_DEFAULT_CONFIGURATION_NAME" else { return entities }; return configured[name].map { names in entities.filter { names.contains($0.name ?? "") } } }
  open func setEntities(_ entities: [NSEntityDescription], forConfigurationName name: String) { configured[name] = entities.map { $0.name ?? "" } }
  open func fetchRequestTemplate(forName name: String) -> NSFetchRequest<any NSFetchRequestResult>? { templates[name] }
  open func setFetchRequestTemplate(_ template: NSFetchRequest<any NSFetchRequestResult>?, forName name: String) { templates[name] = template }
  open var fetchRequestTemplatesByName: [String: NSFetchRequest<any NSFetchRequestResult>] { templates }
  open func fetchRequestFromTemplate(withName name: String, substitutionVariables variables: [String: Any]) -> NSFetchRequest<any NSFetchRequestResult>? {
    guard let request = templates[name]?.copy() as? NSFetchRequest<any NSFetchRequestResult> else { return nil }
    request.predicate = request.predicate?.withSubstitutionVariables(variables); return request
  }
  /// Models are equal when they say the same, wherever they were read.
  open override func isEqual(_ object: Any?) -> Bool {
    guard let other = object as? NSManagedObjectModel else { return false }
    return other === self || other.versionIdentifiers == versionIdentifiers && other.entityVersionHashesByName == entityVersionHashesByName
  }
  open override var hash: Int { entities.count }
  open func isConfiguration(withName name: String?, compatibleWithStoreMetadata metadata: [String: Any]) -> Bool {
    guard let hashes = metadata[NSStoreModelVersionHashesKey] as? [String: Data], let entities = entities(forConfigurationName: name) else { return false }
    return hashes == Dictionary(entities.map { ($0.name ?? "", $0.versionHash) }) { $1 }
  }

  /// `NSStringFromClass` puts the module in front, because Swift classes have no bare name here.
  private var named: [String: NSEntityDescription] = [:]
  func find(_ name: String) -> NSEntityDescription? { named[name] ?? name.split(separator: ".").last.flatMap { named[String($0)] } }
  func find(_ type: NSManagedObject.Type) -> NSEntityDescription? {
    NSEntityDescription.remember(type)
    var next: AnyClass? = type
    while let here = next, here != NSManagedObject.self {
      let (name, full) = _names(here), matching = entities.filter { $0.managedObjectClassName?.split(separator: ".").last.map(String.init) == name }
      if let entity = matching.first(where: { $0.moduleName.map { "\($0).\(name)" == full } ?? false }) ?? matching.first(where: { $0.name == name }) ?? matching.first { return entity }
      next = _getSuperclass(here)
    }
    return nil
  }
  static func anyEntity(_ type: NSManagedObject.Type) -> NSEntityDescription? { lock.withLock { used.reversed().compactMap(\.model) }.lazy.compactMap { $0.find(type) }.first }
  func use() { Self.lock.withLock { Self.used.removeAll { $0.model == nil || $0.model === self }; Self.used.append(Weak(model: self)) } }

  /// Connects entities by name and gives every relationship its other side.
  private func link() {
    named = entitiesByName
    for entity in entities { entity.managedObjectModel = self; entity.changed() }
    for entity in entities { for case let relationship as NSRelationshipDescription in entity.own {
      if relationship.destinationEntity == nil || named[relationship.destinationName ?? ""] !== relationship.destinationEntity { relationship.destinationEntity = named[relationship.destinationName ?? ""] ?? relationship.destinationEntity }
    } }
    for entity in entities { for case let relationship as NSRelationshipDescription in entity.own {
      if let name = relationship.inverseName { relationship.inverseRelationship = relationship.destinationEntity?.propertiesByName[name] as? NSRelationshipDescription }
    } }
  }

  // MARK: Reading
  private static let types: [String: NSAttributeType] = ["Integer 16": .integer16AttributeType, "Integer 32": .integer32AttributeType, "Integer 64": .integer64AttributeType, "Decimal": .decimalAttributeType, "Double": .doubleAttributeType,
    "Float": .floatAttributeType, "String": .stringAttributeType, "Boolean": .booleanAttributeType, "Date": .dateAttributeType, "Binary": .binaryDataAttributeType, "UUID": .UUIDAttributeType, "URI": .URIAttributeType,
    "Transformable": .transformableAttributeType, "Composite": .compositeAttributeType]
  private func read(_ json: [String: Any]) {
    func list(_ value: Any?) -> [[String: Any]] { value as? [[String: Any]] ?? [] }
    func common(_ property: NSPropertyDescription, _ json: [String: Any]) {
      property.name = json["name"] as? String ?? ""; property.isOptional = json["optional"] as? Bool ?? false; property.isTransient = json["transient"] as? Bool ?? false
      property.renamingIdentifier = json["renamingIdentifier"] as? String; property.versionHashModifier = json["versionHashModifier"] as? String; property.userInfo = json["userInfo"] as? [String: String] ?? [:]
    }
    var read: [(entity: NSEntityDescription, parent: String?)] = []
    for json in list(json["entities"]) {
      let entity = NSEntityDescription(); entity.name = json["name"] as? String; entity.moduleName = json["module"] as? String; entity.isAbstract = json["abstract"] as? Bool ?? false
      let name = json["class"] as? String ?? "NSManagedObject"; entity.managedObjectClassName = entity.moduleName.map { "\($0).\(name)" } ?? name
      if name == "NSManagedObject" { entity.managedObjectClassName = name }
      entity.renamingIdentifier = json["renamingIdentifier"] as? String; entity.versionHashModifier = json["versionHashModifier"] as? String; entity.userInfo = json["userInfo"] as? [String: String] ?? [:]
      entity.uniquenessConstraints = json["uniquenessConstraints"] as? [[String]] ?? []
      var properties: [NSPropertyDescription] = []
      for json in list(json["attributes"]) {
        let derivation = json["derivation"] as? String, attribute = derivation == nil ? NSAttributeDescription() : NSDerivedAttributeDescription()
        common(attribute, json); (attribute as? NSDerivedAttributeDescription)?.derivation = derivation ?? ""
        let type = Self.types[json["type"] as? String ?? ""] ?? .undefinedAttributeType; attribute.attributeType = type
        attribute.attributeValueClassName = json["class"] as? String; attribute.valueTransformerName = json["valueTransformer"] as? String; attribute.pattern = json["regularExpression"] as? String
        attribute.allowsExternalBinaryDataStorage = json["externalStorage"] as? Bool ?? false
        attribute.minimum = (json["minimum"] as? NSNumber)?.doubleValue ?? (json["minimum"] as? String).flatMap(Double.init); attribute.maximum = (json["maximum"] as? NSNumber)?.doubleValue ?? (json["maximum"] as? String).flatMap(Double.init)
        if let value = json["default"] {
          let text = value as? String
          attribute.defaultValue = switch type {
          case .dateAttributeType: (value as? NSNumber).map { Date(timeIntervalSinceReferenceDate: $0.doubleValue) }
          case .decimalAttributeType: text.map { NSDecimalNumber(string: $0) } ?? (value as? NSNumber).map { NSDecimalNumber(decimal: $0.decimalValue) }
          case .UUIDAttributeType: text.flatMap(UUID.init(uuidString:)); case .URIAttributeType: text.flatMap { URL(string: $0) }
          case .transformableAttributeType, .binaryDataAttributeType: nil
          default: attribute.normalized(value)
          }
        }
        properties.append(attribute)
      }
      for json in list(json["relationships"]) {
        let relationship = NSRelationshipDescription(); common(relationship, json); relationship.destinationName = json["destination"] as? String; relationship.inverseName = json["inverse"] as? String
        relationship.minCount = json["minimumCount"] as? Int ?? 0; relationship.maxCount = json["toMany"] as? Bool == true ? json["maximumCount"] as? Int ?? 0 : 1; relationship.isOrdered = json["ordered"] as? Bool ?? false
        relationship.deleteRule = switch json["deleteRule"] as? String { case "nullify": .nullifyDeleteRule; case "cascade": .cascadeDeleteRule; case "deny": .denyDeleteRule; default: .noActionDeleteRule }
        properties.append(relationship)
      }
      for json in list(json["fetchedProperties"]) {
        let property = NSFetchedPropertyDescription(); common(property, json); property.fetchRequest = (json["fetchRequest"] as? [String: Any]).map(request); properties.append(property)
      }
      for property in properties { property.entity = entity }
      entity.own = properties
      entity.indexes = list(json["indexes"]).enumerated().map { number, json in
        NSFetchIndexDescription(name: json["name"] as? String ?? "index\(number)", elements: list(json["elements"]).compactMap { element in
          guard let property = properties.first(where: { $0.name == element["property"] as? String }) else { return nil }
          let description = NSFetchIndexElementDescription(property: property, collationType: element["type"] as? String == "rtree" ? .rTree : .binary); description.isAscending = element["ascending"] as? Bool ?? true; return description
        })
      }
      read.append((entity, json["parent"] as? String))
    }
    for (entity, parent) in read { if let parent = read.first(where: { $0.entity.name == parent })?.entity { parent.subentities.append(entity) } }
    versionIdentifiers = Set(json["versionIdentifiers"] as? [String] ?? [])
    for item in list(json["configurations"]) { if let name = item["name"] as? String { configured[name] = item["entities"] as? [String] ?? [] } }
    entities = read.map(\.entity)
    link()
    for item in list(json["fetchRequests"]) { if let name = item["name"] as? String { templates[name] = request(item) } }
  }
  private func request(_ json: [String: Any]) -> NSFetchRequest<any NSFetchRequestResult> {
    let request = NSFetchRequest<any NSFetchRequestResult>(entityName: json["entity"] as? String ?? "")
    request.predicate = (json["predicate"] as? String).map { NSPredicate(format: $0, argumentArray: []) }
    request.fetchLimit = json["limit"] as? Int ?? 0; request.fetchBatchSize = json["batchSize"] as? Int ?? 0
    if let type = json["resultType"] as? Int { request.resultType = NSFetchRequestResultType(rawValue: UInt(type)) }
    request.includesSubentities = json["includeSubentities"] as? Bool ?? true; request.returnsDistinctResults = json["returnDistinctResults"] as? Bool ?? false
    return request
  }
}

// MARK: Values
protocol AnyOptional { static var nothing: Any { get }; static var wrapped: Any.Type { get }; var content: Any? { get } }
extension Optional: AnyOptional { static var nothing: Any { Self.none as Any }; static var wrapped: Any.Type { Wrapped.self }; var content: Any? { self } }
func unwrap(_ value: Any?) -> Any? {
  guard let value, !(value is NSNull) else { return nil }
  if let optional = value as? any AnyOptional { return unwrap(optional.content) }
  return value
}

extension NSAttributeDescription {
  /// Every number is kept as NSNumber, whatever the app passes in.
  func normalized(_ value: Any?) -> Any? {
    guard let value = unwrap(value) else { return nil }
    switch attributeType {
    case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType: return Self.number(value).map { NSNumber(value: $0.int64Value) }
    case .doubleAttributeType: return Self.number(value).map { NSNumber(value: $0.doubleValue) }
    case .floatAttributeType: return Self.number(value).map { NSNumber(value: $0.floatValue) }
    case .booleanAttributeType: return Self.number(value).map { NSNumber(value: $0.boolValue) }
    case .decimalAttributeType: return value as? NSDecimalNumber ?? (value as? Decimal).map { NSDecimalNumber(decimal: $0) } ?? Self.number(value).map { NSDecimalNumber(decimal: $0.decimalValue) }
    case .stringAttributeType: return value as? String ?? (value as? NSString).map { $0 as String }
    case .dateAttributeType: return value as? Date ?? (value as? NSDate).map { $0 as Date } ?? Self.number(value).map { Date(timeIntervalSinceReferenceDate: $0.doubleValue) }
    case .binaryDataAttributeType: return value as? Data ?? (value as? NSData).map { $0 as Data }
    case .UUIDAttributeType: return value as? UUID ?? (value as? NSUUID).map { $0 as UUID }
    case .URIAttributeType: return value as? URL ?? (value as? NSURL).map { $0 as URL }
    default: return value
    }
  }
  private static func number(_ value: Any) -> NSNumber? {
    switch value {
    case let value as NSNumber: value; case let value as Bool: NSNumber(value: value); case let value as any BinaryInteger: NSNumber(value: Int64(truncatingIfNeeded: value))
    case let value as Double: NSNumber(value: value); case let value as Float: NSNumber(value: value); case let value as Decimal: NSDecimalNumber(decimal: value)
    default: nil
    }
  }
  func column(_ value: Any?) throws -> Column {
    guard let value = normalized(value) else { return .null }
    switch attributeType {
    case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType: return .int((value as! NSNumber).int64Value)
    case .booleanAttributeType: return .int((value as! NSNumber).boolValue ? 1 : 0)
    case .doubleAttributeType, .floatAttributeType: return .real((value as! NSNumber).doubleValue)
    case .decimalAttributeType: return .text((value as! NSDecimalNumber).stringValue)
    case .stringAttributeType: return .text(value as! String)
    case .dateAttributeType: return .real((value as! Date).timeIntervalSinceReferenceDate)
    case .binaryDataAttributeType: return .blob(value as! Data)
    case .UUIDAttributeType: return .text((value as! UUID).uuidString)
    case .URIAttributeType: return .text((value as! URL).absoluteString)
    default:
      if let transformer { return (transformer.transformedValue(value) as? Data).map { .blob($0) } ?? .null }
      let object: Any = switch value { case let value as String: value as NSString; case let value as [Any]: value as NSArray; case let value as [String: Any]: value as NSDictionary; case let value as Data: value as NSData; case let value as Date: value as NSDate
        case let value as URL: value as NSURL; case let value as UUID: value as NSUUID; case let value as Set<AnyHashable>: value as NSSet; default: value }
      return .blob(try NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: false))
    }
  }
  func value(_ column: Column) -> Any? {
    switch (attributeType, column) {
    case (_, .null): return nil
    case (.integer16AttributeType, .int(let value)), (.integer32AttributeType, .int(let value)), (.integer64AttributeType, .int(let value)): return NSNumber(value: value)
    case (.booleanAttributeType, .int(let value)): return NSNumber(value: value != 0)
    case (.dateAttributeType, .int(let value)): return Date(timeIntervalSinceReferenceDate: Double(value))
    case (.dateAttributeType, .real(let value)): return Date(timeIntervalSinceReferenceDate: value)
    case (_, .int(let value)): return normalized(NSNumber(value: value))
    case (_, .real(let value)): return normalized(NSNumber(value: value))
    case (.decimalAttributeType, .text(let value)): return NSDecimalNumber(string: value)
    case (.UUIDAttributeType, .text(let value)): return UUID(uuidString: value)
    case (.URIAttributeType, .text(let value)): return URL(string: value)
    case (_, .text(let value)): return value
    case (.transformableAttributeType, .blob(let value)): return transformer.map { $0.reverseTransformedValue(value) } ?? ((try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(value)) as Any?)
    case (_, .blob(let value)): return value
    }
  }
  /// The transformers whose names end like this only archive, which happens anyway.
  private var transformer: ValueTransformer? { guard let valueTransformerName, !valueTransformerName.isEmpty, !valueTransformerName.hasSuffix("UnarchiveFromData") else { return nil }; return ValueTransformer(forName: .init(valueTransformerName)) }
}
#if canImport(FoundationAdditions)  // Otherwise compiler/overlay/CoreData.swift has these, for classes written in Objective-C.
func _names(_ type: AnyClass) -> (short: String, full: String) { ("\(type)", String(reflecting: type)) }
#endif
