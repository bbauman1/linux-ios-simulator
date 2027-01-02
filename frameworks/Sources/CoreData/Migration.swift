import Foundation

// Moving a store to another version of its model by hand: mapping models, migration policies and stages.
// What a mapping model can't say about a store made here, the inferred migration of Layout.swift does.

public enum NSEntityMappingType: UInt, Sendable {
  case undefinedEntityMappingType, customEntityMappingType, addEntityMappingType, removeEntityMappingType, copyEntityMappingType, transformEntityMappingType
}
open class NSPropertyMapping: NSObject, @unchecked Sendable {
  open var name: String?, userInfo: [AnyHashable: Any]?
  /// Without one the value comes from the property of the same name, or the one that the new property was called before.
  open var valueExpression: _PredicateExpression?
}
open class NSEntityMapping: NSObject, @unchecked Sendable {
  open var name: String!, mappingType = NSEntityMappingType.undefinedEntityMappingType, userInfo: [AnyHashable: Any]?
  open var sourceEntityName: String?, sourceEntityVersionHash: Data?, destinationEntityName: String?, destinationEntityVersionHash: Data?
  open var attributeMappings: [NSPropertyMapping]?, relationshipMappings: [NSPropertyMapping]?
  /// Which objects of the source entity to take, or all
  open var sourceExpression: _PredicateExpression?
  /// The class's name with its module, as in "App.BookPolicy"
  open var entityMigrationPolicyClassName: String?
  var predicate: String?
}

open class NSMappingModel: NSObject, @unchecked Sendable {
  open var entityMappings: [NSEntityMapping]! = []
  open var entityMappingsByName: [String: NSEntityMapping] { Dictionary((entityMappings ?? []).map { ($0.name ?? "", $0) }) { $1 } }
  private(set) var isInferred = false
  /// The versions that it leads from and to, by the names of their files
  private(set) var versions: (from: String, to: String)?

  public override init() { super.init() }
  /// Reads what the build made of an .xcmappingmodel, which is a JSON file. Apple's own compiled ones are not supported.
  public init?(contentsOf url: URL?) {
    super.init()
    guard let url, let json = (try? Data(contentsOf: url)).flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any], let entities = json["entities"] as? [[String: Any]] else { return nil }
    if let from = json["source"] as? String, let to = json["destination"] as? String { versions = (from, to) }
    func properties(_ list: Any?) -> [NSPropertyMapping] {
      (list as? [[String: Any]] ?? []).map { item in
        let mapping = NSPropertyMapping(); mapping.name = item["name"] as? String
        mapping.valueExpression = (item["expression"] as? String).map { _PredicateExpression(format: $0, argumentArray: []) }; return mapping
      }
    }
    entityMappings = entities.map { item in
      let mapping = NSEntityMapping(); mapping.sourceEntityName = item["source"] as? String; mapping.destinationEntityName = item["destination"] as? String
      mapping.name = item["name"] as? String ?? "\(mapping.sourceEntityName ?? "")To\(mapping.destinationEntityName ?? "")"
      mapping.entityMigrationPolicyClassName = item["policy"] as? String; mapping.predicate = item["predicate"] as? String
      mapping.mappingType = mapping.entityMigrationPolicyClassName != nil ? .customEntityMappingType : mapping.sourceEntityName == nil ? .addEntityMappingType : mapping.destinationEntityName == nil ? .removeEntityMappingType : .transformEntityMappingType
      mapping.attributeMappings = properties(item["attributes"]); mapping.relationshipMappings = properties(item["relationships"]); return mapping
    }
  }
  /// The mapping model of these bundles, or of the app, that leads from one version to the other.
  public convenience init?(from bundles: [Bundle]?, forSourceModel source: NSManagedObjectModel?, destinationModel destination: NSManagedObjectModel?) {
    guard let from = source?.fileName, let to = destination?.fileName else { return nil }
    var urls = (bundles ?? _allBundles()).flatMap { ($0.urls(forResourcesWithExtension: "cdm", subdirectory: nil) ?? []).map { $0 as URL } }
    // Beside the models too, for those in a package's bundle.
    if bundles == nil { for folder in [destination?.folder, source?.folder] { if let folder { urls += ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).filter { $0.hasSuffix(".cdm") }.map(folder.appendingPathComponent) } } }
    for url in urls { if let found = NSMappingModel(contentsOf: url), found.versions?.from == from, found.versions?.to == to { self.init(contentsOf: url); return } }
    return nil
  }

  open class func inferredMappingModel(forSourceModel source: NSManagedObjectModel, destinationModel destination: NSManagedObjectModel) throws -> NSMappingModel {
    // An empty store shows whether the one can become the other.
    let file = try SQLiteFile(":memory:")
    try StoreLayout.prepare(file, source.entities, readOnly: false, migrates: false, infers: false); try StoreLayout.prepare(file, destination.entities, readOnly: false, migrates: true, infers: true)
    let model = NSMappingModel(); model.isInferred = true
    var left = source.entitiesByName
    for entity in destination.entities {
      let mapping = NSEntityMapping(), before = source.entitiesByName[entity.renamingIdentifier ?? entity.name ?? ""] ?? source.entitiesByName[entity.name ?? ""]
      mapping.destinationEntityName = entity.name; mapping.destinationEntityVersionHash = entity.versionHash
      if let before { left[before.name ?? ""] = nil; mapping.sourceEntityName = before.name; mapping.sourceEntityVersionHash = before.versionHash }
      mapping.mappingType = before == nil ? .addEntityMappingType : before!.versionHash == entity.versionHash ? .copyEntityMappingType : .transformEntityMappingType
      mapping.name = (before == nil ? "IEM_Add_" : mapping.mappingType == .copyEntityMappingType ? "IEM_Copy_" : "IEM_Transform_") + (entity.name ?? "")
      func named(_ names: [String]) -> [NSPropertyMapping] { names.sorted().map { let property = NSPropertyMapping(); property.name = $0; return property } }
      if before != nil { mapping.attributeMappings = named(Array(entity.attributesByName.keys)); mapping.relationshipMappings = named(Array(entity.relationshipsByName.keys)) }
      model.entityMappings.append(mapping)
    }
    for (name, entity) in left.sorted(by: { $0.key < $1.key }) {
      let mapping = NSEntityMapping(); mapping.name = "IEM_Remove_" + name; mapping.mappingType = .removeEntityMappingType; mapping.sourceEntityName = name; mapping.sourceEntityVersionHash = entity.versionHash
      model.entityMappings.append(mapping)
    }
    return model
  }
}
func _allBundles() -> [Bundle] { [Bundle.main] + Bundle.allBundles.filter { $0 !== Bundle.main } }

/// Creates the new objects of one entity mapping. Subclasses override single steps.
open class NSEntityMigrationPolicy: NSObject, @unchecked Sendable {
  public required override init() { super.init() }
  open func begin(_ mapping: NSEntityMapping, with manager: NSMigrationManager) throws {}
  open func createDestinationInstances(forSource source: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {
    guard let name = mapping.destinationEntityName else { return }
    let new = NSEntityDescription.insertNewObject(forEntityName: name, into: manager.destinationContext)
    for property in mapping.attributeMappings ?? [] {
      guard let key = property.name, let attribute = new.entity.attributesByName[key] else { continue }
      if let expression = property.valueExpression { new.setValue(manager.value(expression, source, new, mapping, self), forKey: key); continue }
      guard let before = Self.earlier(attribute, source.entity) else { continue }
      new.setValue(source.value(forKey: before.name), forKey: key)
    }
    manager.associate(sourceInstance: source, withDestinationInstance: new, for: mapping)
  }
  open func endInstanceCreation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
  open func createRelationships(forDestination new: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {
    let source = manager.sourceInstances(forEntityMappingName: mapping.name, destinationInstances: [new]).first
    for property in mapping.relationshipMappings ?? [] {
      guard let key = property.name, let relationship = new.entity.relationshipsByName[key] else { continue }
      let found: [NSManagedObject]
      if let expression = property.valueExpression { found = Self.objects(manager.value(expression, source, new, mapping, self)) } else {
        guard let source, let before = Self.earlier(relationship, source.entity) else { continue }
        found = Self.objects(source.value(forKey: before.name)).flatMap { manager.destinationInstances(from: $0) }.filter { object in relationship.destinationEntity.map { object.entity.isKindOf(entity: $0) } ?? true }
      }
      if !relationship.isToMany { new.setValue(found.first, forKey: key) } else if relationship.isOrdered { new.setValue(NSOrderedSet(array: found), forKey: key) } else { new.setValue(NSSet(array: found), forKey: key) }
    }
  }
  open func endRelationshipCreation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
  open func performCustomValidation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
  open func end(_ mapping: NSEntityMapping, manager: NSMigrationManager) throws {}

  private static func earlier(_ property: NSPropertyDescription, _ entity: NSEntityDescription) -> NSPropertyDescription? {
    let all = entity.propertiesByName; return all[property.name] ?? property.renamingIdentifier.flatMap { all[$0] }
  }
  static func objects(_ value: Any?) -> [NSManagedObject] {
    switch value {
    case let one as NSManagedObject: [one]; case let set as NSSet: set.allObjects.compactMap { $0 as? NSManagedObject }; case let set as NSOrderedSet: set.array.compactMap { $0 as? NSManagedObject }
    case let list as [Any]: list.compactMap { $0 as? NSManagedObject }; case let set as Set<NSManagedObject>: Array(set); default: []
    }
  }
}

/// Copies a store into a new one of another version. Objects in both contexts are plain NSManagedObjects.
open class NSMigrationManager: NSObject, @unchecked Sendable {
  public let sourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel
  public private(set) var mappingModel: NSMappingModel!, currentEntityMapping = NSEntityMapping()
  public private(set) var migrationProgress: Float = 0 { willSet { willChangeValue(forKey: "migrationProgress") } didSet { didChangeValue(forKey: "migrationProgress") } }
  open /*override*/ func willChangeValue(forKey key: String) {}
  open /*override*/ func didChangeValue(forKey key: String) {}
  public private(set) var sourceContext: NSManagedObjectContext, destinationContext: NSManagedObjectContext
  open var userInfo: [AnyHashable: Any]?, usesStoreSpecificMigrationManager = true
  private var pairs: [String: [(source: NSManagedObject, new: NSManagedObject)]] = [:], bySource: [NSManagedObjectID: [NSManagedObject]] = [:], stop: (any Error)?

  public init(sourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel) {
    self.sourceModel = sourceModel; self.destinationModel = destinationModel
    sourceContext = Self.context(sourceModel); destinationContext = Self.context(destinationModel); super.init()
  }
  private static func context(_ model: NSManagedObjectModel) -> NSManagedObjectContext {
    let plain = model.copy() as! NSManagedObjectModel; for entity in plain.entities { entity.managedObjectClassName = "NSManagedObject"; entity.changed() }
    let context = NSManagedObjectContext(concurrencyType: .confinementConcurrencyType); context.persistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: plain); return context
  }
  open func reset() {
    pairs = [:]; bySource = [:]; migrationProgress = 0; stop = nil
    for context in [sourceContext, destinationContext] { context.reset(); for store in context.persistentStoreCoordinator?.persistentStores ?? [] { try? context.persistentStoreCoordinator?.remove(store) } }
  }
  open func cancelMigrationWithError(_ error: any Error) { stop = error }

  open func sourceEntity(for mapping: NSEntityMapping) -> NSEntityDescription? { mapping.sourceEntityName.flatMap { sourceContext.persistentStoreCoordinator?.managedObjectModel.entitiesByName[$0] } }
  open func destinationEntity(for mapping: NSEntityMapping) -> NSEntityDescription? { mapping.destinationEntityName.flatMap { destinationContext.persistentStoreCoordinator?.managedObjectModel.entitiesByName[$0] } }
  open func associate(sourceInstance: NSManagedObject, withDestinationInstance new: NSManagedObject, for mapping: NSEntityMapping) {
    pairs[mapping.name, default: []].append((sourceInstance, new)); bySource[sourceInstance.objectID, default: []].append(new)
  }
  open func destinationInstances(forEntityMappingName name: String, sourceInstances: [NSManagedObject]?) -> [NSManagedObject] {
    guard let sourceInstances else { return (pairs[name] ?? []).map(\.new) }
    let wanted = Set(sourceInstances.map(\.objectID)); return (pairs[name] ?? []).filter { wanted.contains($0.source.objectID) }.map(\.new)
  }
  private var byNew: [String: [NSManagedObjectID: NSManagedObject]] = [:]
  open func sourceInstances(forEntityMappingName name: String, destinationInstances: [NSManagedObject]?) -> [NSManagedObject] {
    let all = pairs[name] ?? []; guard let destinationInstances else { return all.map(\.source) }
    if byNew[name]?.count != all.count { byNew[name] = Dictionary(all.map { ($0.new.objectID, $0.source) }) { a, _ in a } }
    return destinationInstances.compactMap { byNew[name]?[$0.objectID] }
  }
  func destinationInstances(from source: NSManagedObject) -> [NSManagedObject] { bySource[source.objectID] ?? [] }
  func value(_ expression: _PredicateExpression, _ source: NSManagedObject?, _ new: NSManagedObject, _ mapping: NSEntityMapping, _ policy: NSEntityMigrationPolicy) -> Any? {
    let known = NSMutableDictionary()
    if let source { known["source"] = source }
    known["destination"] = new; known["manager"] = self; known["entityMapping"] = mapping; known["entityPolicy"] = policy
    return expression.expressionValue(with: source, context: known)
  }

  open func migrateStore(from source: URL, sourceType: String, options sourceOptions: [AnyHashable: Any]? = nil, with mapping: NSMappingModel?, toDestinationURL url: URL, destinationType: String, destinationOptions: [AnyHashable: Any]? = nil) throws {
    guard let mapping else { throw failure(NSMigrationMissingMappingModelError, "Persistent store migration failed, missing mapping model.") }
    mappingModel = mapping; stop = nil
    defer { byNew = [:]; for context in [sourceContext, destinationContext] { context.reset(); for store in context.persistentStoreCoordinator?.persistentStores ?? [] { try? context.persistentStoreCoordinator?.remove(store) } } }
    guard FileManager.default.fileExists(atPath: source.path) else { throw failure(NSMigrationManagerSourceStoreError, "Persistent store migration failed, problem with source store.", [NSFilePathErrorKey: source.path]) }
    if mapping.isInferred {
      if source.standardizedFileURL != url.standardizedFileURL {
        for path in [url.path, url.path + "-wal", url.path + "-shm"] where FileManager.default.fileExists(atPath: path) { try FileManager.default.removeItem(atPath: path) }
        try SQLiteFile(source.path).run("VACUUM INTO ?", [.text(url.path)])
      }
      // The first opening refuses a store that isn't of the source model.
      let old = NSPersistentStoreCoordinator(managedObjectModel: sourceModel); try old.remove(try old.addPersistentStore(ofType: destinationType, configurationName: nil, at: url, options: nil))
      let new = NSPersistentStoreCoordinator(managedObjectModel: destinationModel)
      try new.remove(try new.addPersistentStore(ofType: destinationType, configurationName: nil, at: url, options: [NSMigratePersistentStoresAutomaticallyOption: true, NSInferMappingModelAutomaticallyOption: true]))
      migrationProgress = 1; return
    }
    var options = sourceOptions ?? [:]; options[NSMigratePersistentStoresAutomaticallyOption] = nil; options[NSPersistentStoreStagedMigrationManagerOptionKey] = nil
    try sourceContext.persistentStoreCoordinator!.addPersistentStore(ofType: sourceType, configurationName: nil, at: source, options: options)
    try destinationContext.persistentStoreCoordinator!.addPersistentStore(ofType: destinationType, configurationName: nil, at: url, options: destinationOptions)

    let steps = try (mapping.entityMappings ?? []).map { mapping -> (NSEntityMapping, NSEntityMigrationPolicy) in
      guard let name = mapping.entityMigrationPolicyClassName, !name.isEmpty else { return (mapping, NSEntityMigrationPolicy()) }
      guard let type = NSClassFromString(name) as? NSEntityMigrationPolicy.Type else { throw failure(NSEntityMigrationPolicyError, "Persistent store migration failed during processing of the migration policy: there is no class \(name).") }
      return (mapping, type.init())
    }
    func check() throws { if let stop { throw stop } }
    func each(_ part: Float, _ work: (NSEntityMapping, NSEntityMigrationPolicy) throws -> Void) throws {
      let start = migrationProgress
      for (index, (mapping, policy)) in steps.enumerated() { try check(); currentEntityMapping = mapping; try work(mapping, policy); migrationProgress = start + part * Float(index + 1) / Float(steps.count) }
    }
    migrationProgress = 0
    try each(0.6) { mapping, policy in
      try policy.begin(mapping, with: self)
      if let name = mapping.sourceEntityName, sourceEntity(for: mapping) != nil {
        let request = NSFetchRequest<any NSFetchRequestResult>(entityName: name); request.includesSubentities = false
        if let text = mapping.predicate, !text.isEmpty { request.predicate = NSPredicate(format: text, argumentArray: []) }
        let all: [NSManagedObject]
        if let expression = mapping.sourceExpression { all = NSEntityMigrationPolicy.objects(expression.expressionValue(with: nil, context: ["manager": self, "entityMapping": mapping])) }
        else { all = try sourceContext.fetch(request).compactMap { $0 as? NSManagedObject } }
        for object in all { try policy.createDestinationInstances(forSource: object, in: mapping, manager: self); try check() }
      }
      try policy.endInstanceCreation(forMapping: mapping, manager: self)
    }
    try each(0.3) { mapping, policy in
      for pair in pairs[mapping.name] ?? [] { try policy.createRelationships(forDestination: pair.new, in: mapping, manager: self); try check() }
      try policy.endRelationshipCreation(forMapping: mapping, manager: self)
    }
    try each(0.05) { mapping, policy in try policy.performCustomValidation(forMapping: mapping, manager: self); try policy.end(mapping, manager: self) }
    try destinationContext.save(); migrationProgress = 1
  }
  open func migrateStore(from source: URL, type: NSPersistentStore.StoreType, options: [AnyHashable: Any]? = nil, mapping: NSMappingModel, to url: URL, type destinationType: NSPersistentStore.StoreType, options destinationOptions: [AnyHashable: Any]? = nil) throws {
    try migrateStore(from: source, sourceType: type.rawValue, options: options, with: mapping, toDestinationURL: url, destinationType: destinationType.rawValue, destinationOptions: destinationOptions)
  }
}
#if canImport(FoundationAdditions)
// What mapping models write as FUNCTION($manager, "…", …). Without Objective-C a policy's own methods can't be called by name.
extension NSMigrationManager: _AnswersExpressions {
  public func _answer(_ name: String, _ values: [Any?]) -> Any? {
    let mapping = values.first.flatMap { $0 } as? String ?? "", objects = values.count > 1 ? NSEntityMigrationPolicy.objects(values[1]) : nil
    switch name {
    case "destinationInstancesForEntityMappingNamed:sourceInstances:": return destinationInstances(forEntityMappingName: mapping, sourceInstances: objects)
    case "sourceInstancesForEntityMappingNamed:destinationInstances:": return sourceInstances(forEntityMappingName: mapping, destinationInstances: objects)
    default: fatalError("NSMigrationManager does not answer \(name)")
    }
  }
}
extension NSManagedObject: _AnswersExpressions {
  public func _answer(_ name: String, _ values: [Any?]) -> Any? {
    guard name == "valueForKey:" || name == "valueForKeyPath:", let path = values.first.flatMap({ $0 }) as? String else { fatalError("Expressions can't call \(name) of a managed object here") }
    return path.split(separator: ".").reduce(self as Any?) { ($0 as? NSManagedObject)?.value(forKey: String($1)) }
  }
}
#endif

// MARK: - Stages

/// A version of a model. The checksum is Apple's way to tell versions apart, and isn't compared here.
open class NSManagedObjectModelReference: NSObject, @unchecked Sendable {
  public let versionChecksum: String
  private let find: () -> NSManagedObjectModel?
  public private(set) lazy var resolvedModel: NSManagedObjectModel = find() ?? { fatalError("There is no model for the reference \(versionChecksum)") }()
  public init(model: NSManagedObjectModel, versionChecksum: String) { self.versionChecksum = versionChecksum; find = { model } }
  public init(fileURL: URL, versionChecksum: String) { self.versionChecksum = versionChecksum; find = { NSManagedObjectModel(contentsOf: fileURL) } }
  public init(entityVersionHashes hashes: [AnyHashable: Any], in bundle: Bundle?, versionChecksum: String) {
    self.versionChecksum = versionChecksum
    find = { NSManagedObjectModel.versions(in: bundle.map { [$0] } ?? _allBundles()).first { $0.entityVersionHashesByName as NSDictionary == hashes as NSDictionary } }
  }
  /// The name of a version, such as "Library 2"
  public init(name: String, in bundle: Bundle?, versionChecksum: String) {
    self.versionChecksum = versionChecksum; find = { NSManagedObjectModel.versions(in: bundle.map { [$0] } ?? _allBundles()).first { $0.fileName == name } }
  }
}
open class NSMigrationStage: NSObject, @unchecked Sendable { open var label: String? }
open class NSLightweightMigrationStage: NSMigrationStage, @unchecked Sendable {
  public let versionChecksums: [String]
  public init(_ versionChecksums: [String]) { self.versionChecksums = versionChecksums }
}
open class NSCustomMigrationStage: NSMigrationStage, @unchecked Sendable {
  public let currentModel: NSManagedObjectModelReference, nextModel: NSManagedObjectModelReference
  open var willMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)?, didMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)?
  public init(migratingFrom current: NSManagedObjectModelReference, to next: NSManagedObjectModelReference) { currentModel = current; nextModel = next }
}
open class NSStagedMigrationManager: NSObject, @unchecked Sendable {
  public let stages: [NSMigrationStage]
  /// The store as it is before or after the current stage, only while a handler runs
  public private(set) var container: NSPersistentContainer?
  public init(_ stages: [NSMigrationStage]) { self.stages = stages }

  /// Lightweight stages need nothing: the next custom stage, or the last opening, infers what they stand for.
  func run(_ url: URL, type: String, to final: NSManagedObjectModel) throws {
    let custom = stages.compactMap { $0 as? NSCustomMigrationStage }
    func open(_ model: NSManagedObjectModel, migrates: Bool) throws -> NSPersistentContainer {
      let container = NSPersistentContainer(name: "Migration", managedObjectModel: model)
      try container.persistentStoreCoordinator.addPersistentStore(ofType: type, configurationName: nil, at: url, options: [NSMigratePersistentStoresAutomaticallyOption: migrates, NSInferMappingModelAutomaticallyOption: migrates])
      return container
    }
    func close(_ container: NSPersistentContainer) throws { self.container = nil; for store in container.persistentStoreCoordinator.persistentStores { try container.persistentStoreCoordinator.remove(store) } }
    func isAt(_ model: NSManagedObjectModel) -> Bool {
      (try? NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: type, at: url)).map { model.isConfiguration(withName: nil, compatibleWithStoreMetadata: $0) } ?? false
    }
    guard !isAt(final) else { return }
    // A store that is newer than the first stages starts at the stage that leads on from it.
    let start = custom.firstIndex { isAt($0.currentModel.resolvedModel) } ?? custom.lastIndex { isAt($0.nextModel.resolvedModel) }.map { $0 + 1 } ?? 0
    for stage in custom[start...] {
      var here = try open(stage.currentModel.resolvedModel, migrates: true)
      container = here; try stage.willMigrateHandler?(self, stage); try close(here)
      here = try open(stage.nextModel.resolvedModel, migrates: true)
      container = here; try stage.didMigrateHandler?(self, stage); try close(here)
    }
  }
}

extension NSManagedObjectModel {
  /// Every version of every model in these bundles
  static func versions(in bundles: [Bundle]) -> [NSManagedObjectModel] {
    bundles.flatMap { bundle -> [URL] in
      let folders = (bundle.urls(forResourcesWithExtension: "momd", subdirectory: nil) ?? []).map { $0 as URL }
      return (bundle.urls(forResourcesWithExtension: "mom", subdirectory: nil) ?? []).map { $0 as URL } + folders.flatMap { (try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil))?.filter { $0.pathExtension == "mom" } ?? [] }
    }.compactMap(NSManagedObjectModel.init(contentsOf:))
  }
  /// The version that a store was made with, merged from several models if it needs to be.
  open class func mergedModel(from bundles: [Bundle]?, forStoreMetadata metadata: [String: Any]) -> NSManagedObjectModel? { NSManagedObjectModel(byMerging: versions(in: bundles ?? _allBundles()), forStoreMetadata: metadata) }
  public convenience init?(byMerging models: [NSManagedObjectModel], forStoreMetadata metadata: [String: Any]) {
    if let one = models.first(where: { $0.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata) }) { self.init(byMerging: [one]); return }
    guard let hashes = metadata[NSStoreModelVersionHashesKey] as? [String: Data] else { return nil }
    var parts: [NSManagedObjectModel] = [], left = Set(hashes.keys)
    for model in models { let own = model.entityVersionHashesByName; if !own.isEmpty, own.allSatisfy({ hashes[$0.key] == $0.value && left.contains($0.key) }) { parts.append(model); left.subtract(own.keys) } }
    guard left.isEmpty, !parts.isEmpty else { return nil }
    self.init(byMerging: parts)
  }
}
extension NSPersistentStoreCoordinator {
  /// Before a store opens: runs the stages of the app, or the mapping model that leads from the store's version to this one.
  func migrateByHand(_ url: URL, type: String, configuration: String?, options: [AnyHashable: Any]?) throws {
    guard FileManager.default.fileExists(atPath: url.path), let metadata = try? Self.metadataForPersistentStore(ofType: type, at: url), (metadata[NSStoreModelVersionHashesKey] as? [String: Data])?.isEmpty == false,
          !managedObjectModel.isConfiguration(withName: configuration, compatibleWithStoreMetadata: metadata) else { return }
    if let stages = options?[NSPersistentStoreStagedMigrationManagerOptionKey] as? NSStagedMigrationManager { return try stages.run(url, type: type, to: managedObjectModel) }
    guard managedObjectModel.fileName != nil, let source = NSManagedObjectModel.mergedModel(from: nil, forStoreMetadata: metadata), let mapping = NSMappingModel(from: nil, forSourceModel: source, destinationModel: managedObjectModel) else { return }
    let new = url.appendingPathExtension("migrating"); try? FileManager.default.removeItem(at: new)
    defer { for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: new.path + end) } }
    try NSMigrationManager(sourceModel: source, destinationModel: managedObjectModel).migrateStore(from: url, sourceType: type, with: mapping, toDestinationURL: new, destinationType: type)
    try replacePersistentStore(at: url, withPersistentStoreFrom: new, ofType: type)
  }
}
