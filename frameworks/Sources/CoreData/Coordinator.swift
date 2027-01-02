import Foundation

public let NSSQLiteStoreType = "SQLite", NSInMemoryStoreType = "InMemory", NSBinaryStoreType = "Binary", NSXMLStoreType = "XML"
public let NSMigratePersistentStoresAutomaticallyOption = "NSMigratePersistentStoresAutomaticallyOption", NSInferMappingModelAutomaticallyOption = "NSInferMappingModelAutomaticallyOption", NSReadOnlyPersistentStoreOption = "NSReadOnlyPersistentStoreOption"
public let NSSQLitePragmasOption = "NSSQLitePragmasOption", NSPersistentHistoryTrackingKey = "NSPersistentHistoryTrackingKey", NSPersistentStoreRemoteChangeNotificationPostOptionKey = "NSPersistentStoreRemoteChangeNotificationOptionKey"
public let NSPersistentStoreFileProtectionKey = "NSPersistentStoreFileProtectionKey", NSPersistentStoreTimeoutOption = "NSPersistentStoreTimeoutOption", NSIgnorePersistentStoreVersioningOption = "NSIgnorePersistentStoreVersioningOption"
public let NSPersistentStoreForceDestroyOption = "NSPersistentStoreForceDestroyOption", NSSQLiteAnalyzeOption = "NSSQLiteAnalyzeOption", NSSQLiteManualVacuumOption = "NSSQLiteManualVacuumOption"
public let NSStoreTypeKey = "NSStoreType", NSStoreUUIDKey = "NSStoreUUID", NSStoreModelVersionHashesKey = "NSStoreModelVersionHashes", NSStoreModelVersionIdentifiersKey = "NSStoreModelVersionIdentifiers"

open class NSPersistentStore: NSObject, @unchecked Sendable {
  public struct StoreType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let sqlite = Self(rawValue: NSSQLiteStoreType), inMemory = Self(rawValue: NSInMemoryStoreType), binary = Self(rawValue: NSBinaryStoreType), xml = Self(rawValue: NSXMLStoreType) }
  public let type: String, configurationName: String, options: [AnyHashable: Any]?
  public internal(set) weak var persistentStoreCoordinator: NSPersistentStoreCoordinator?
  open var url: URL?, isReadOnly: Bool, identifier: String!
  open var metadata: [String: Any]!
  let file: SQLiteFile
  /// One ID for each row, kept as long as somebody has it.
  struct Weak { weak var id: NSManagedObjectID? }
  var ids: [String: [Int64: Weak]] = [:], sizes: [String: Int] = [:]
  init(_ file: SQLiteFile, _ type: String, _ configuration: String?, _ url: URL?, _ options: [AnyHashable: Any]?, _ readOnly: Bool) {
    self.file = file; self.type = type; configurationName = configuration ?? "PF_DEFAULT_CONFIGURATION_NAME"; self.url = url; self.options = options; isReadOnly = readOnly
  }
  func id(_ entity: NSEntityDescription, _ key: Int64) -> NSManagedObjectID {
    let root = entity.root.name ?? ""
    if let id = ids[root]?[key]?.id { return id }
    let id = NSManagedObjectID(entity, self, key: key); keep(id); return id
  }
  func keep(_ id: NSManagedObjectID) {
    let root = id.entity.root.name ?? ""; ids[root, default: [:]][id.key!] = Weak(id: id)
    if ids[root]!.count > sizes[root, default: 1000] { ids[root] = ids[root]!.filter { $0.value.id != nil }; sizes[root] = Swift.max(1000, ids[root]!.count * 2) }
  }
}

open class NSPersistentStoreCoordinator: NSObject, @unchecked Sendable {
  public let managedObjectModel: NSManagedObjectModel
  public private(set) var persistentStores: [NSPersistentStore] = []
  open var name: String?
  private let lock = NSRecursiveLock(), queue = DispatchQueue(label: "NSPersistentStoreCoordinator")
  private struct Weak { weak var context: NSManagedObjectContext? }
  private var contexts: [Weak] = []
  public override convenience init() { self.init(managedObjectModel: NSManagedObjectModel()) }
  public init(managedObjectModel model: NSManagedObjectModel) { managedObjectModel = model; super.init(); model.use() }
  open func perform(_ block: @escaping () -> Void) { queue.async(execute: block) }
  public func performAndWait<T>(_ block: () throws -> T) rethrows -> T { try lock.withLock(block) }
  func add(_ context: NSManagedObjectContext) { lock.withLock { contexts.removeAll { $0.context == nil }; contexts.append(Weak(context: context)) } }
  func announce(_ ids: [String: Set<NSManagedObjectID>], from sender: NSManagedObjectContext) {
    for item in lock.withLock({ contexts }) { if let context = item.context, context !== sender, context.parent == nil, context.automaticallyMergesChangesFromParent { context.perform { context.merge(ids) } } }
    for store in persistentStores where (store.options?[NSPersistentStoreRemoteChangeNotificationPostOptionKey] as? NSNumber)?.boolValue == true {
      NotificationCenter.default.post(name: .NSPersistentStoreRemoteChange, object: self, userInfo: [NSStoreUUIDKey: store.identifier as Any, "storeURL": store.url as Any].merging(store.keepsHistory ? [NSPersistentHistoryTokenKey: NSPersistentHistoryToken([store.identifier: store.lastTransaction])] : [:]) { $1 })
    }
  }
  private func record(_ entries: [HistoryEntry], _ context: NSManagedObjectContext) throws {
    guard persistentStores.contains(where: \.keepsHistory) else { return }
    for store in persistentStores where store.keepsHistory { try store.record(entries.filter { self.store($0.id) === store }, context) }
  }
  /// What a deleted object leaves behind: the attributes that the model wants to keep.
  private func gone(_ id: NSManagedObjectID, _ values: [String: Any]?) -> HistoryEntry {
    HistoryEntry(id: id, type: .delete, left: (values ?? [:]).filter { (id.entity.attributesByName[$0.key])?.preservesValueInHistoryOnDeletion == true })
  }

  // MARK: Stores
  @discardableResult
  open func addPersistentStore(ofType type: String, configurationName: String?, at url: URL?, options: [AnyHashable: Any]? = nil) throws -> NSPersistentStore {
    func on(_ key: String) -> Bool { (options?[key] as? NSNumber)?.boolValue ?? (options?[key] as? Bool) ?? false }
    guard [NSSQLiteStoreType, NSInMemoryStoreType, NSBinaryStoreType, NSXMLStoreType].contains(type) else { throw failure(NSPersistentStoreInvalidTypeError, "The store type \(type) is not known.") }
    let inMemory = type == NSInMemoryStoreType || url == nil || url?.path == "/dev/null"
    guard url != nil || inMemory && type == NSInMemoryStoreType else { throw failure(NSPersistentStoreOpenError, "The store needs a URL.") }
    let entities = managedObjectModel.entities(forConfigurationName: configurationName)
    guard let entities else { fatalError("Unsupported configuration name: there is no configuration \(configurationName ?? "") in the model") }
    if !inMemory, on(NSMigratePersistentStoresAutomaticallyOption) || options?[NSPersistentStoreStagedMigrationManagerOptionKey] != nil { try migrateByHand(url!, type: type, configuration: configurationName, options: options) }
    let file: SQLiteFile
    do { file = try SQLiteFile(inMemory ? ":memory:" : url!.standardizedFileURL.path, readOnly: on(NSReadOnlyPersistentStoreOption) && !inMemory) } catch { throw failure(NSPersistentStoreOpenError, "The file couldn’t be opened.", [NSUnderlyingErrorKey: error, NSFilePathErrorKey: url?.path ?? ""]) }
    let store = NSPersistentStore(file, type, configurationName, url, options, on(NSReadOnlyPersistentStoreOption))
    do { try StoreLayout.prepare(file, entities, readOnly: store.isReadOnly, migrates: on(NSMigratePersistentStoresAutomaticallyOption), infers: on(NSInferMappingModelAutomaticallyOption)) }
    catch let error as NSError where error.domain == "NSSQLiteErrorDomain" { throw failure(NSPersistentStoreOpenError, error.localizedDescription, [NSUnderlyingErrorKey: error]) }
    store.identifier = StoreLayout.metadata(file, "uuid") ?? UUID().uuidString
    store.metadata = Self.metadata(file, type).merging([NSStoreModelVersionHashesKey: Dictionary(entities.map { ($0.name ?? "", $0.versionHash) }) { $1 }, NSStoreModelVersionIdentifiersKey: managedObjectModel.versionIdentifiers.map(\.base)]) { $1 }
    store.persistentStoreCoordinator = self
    if store.keepsHistory { try store.prepareHistory() }
    lock.withLock { persistentStores.append(store) }
    NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorStoresDidChange, object: self, userInfo: ["added": [store]])
    return store
  }
  @discardableResult
  open func addPersistentStore(type: NSPersistentStore.StoreType, configuration: String? = nil, at url: URL, options: [AnyHashable: Any]? = nil) throws -> NSPersistentStore { try addPersistentStore(ofType: type.rawValue, configurationName: configuration, at: url, options: options) }
  /// A description without a place means a store that is gone with the app.
  open func addPersistentStore(with description: NSPersistentStoreDescription, completionHandler: @escaping (NSPersistentStoreDescription, (any Error)?) -> Void) {
    let work = { do { try self.addPersistentStore(ofType: description.type, configurationName: description.configuration, at: description.url ?? URL(fileURLWithPath: "/dev/null"), options: description.allOptions); completionHandler(description, nil) } catch { completionHandler(description, error) } }
    if description.shouldAddStoreAsynchronously { queue.async(execute: work) } else { work() }
  }
  open func remove(_ store: NSPersistentStore) throws { lock.withLock { persistentStores.removeAll { $0 === store } }; NotificationCenter.default.post(name: .NSPersistentStoreCoordinatorStoresDidChange, object: self, userInfo: ["removed": [store]]) }
  open func persistentStore(for url: URL) -> NSPersistentStore? { persistentStores.first { $0.url?.standardizedFileURL == url.standardizedFileURL } }
  open func url(for store: NSPersistentStore) -> URL { store.url ?? URL(fileURLWithPath: "/dev/null") }
  open func setURL(_ url: URL, for store: NSPersistentStore) -> Bool { false }
  open func metadata(for store: NSPersistentStore) -> [String: Any] { store.metadata }
  open func setMetadata(_ metadata: [String: Any]?, for store: NSPersistentStore) { store.metadata = metadata ?? [:]; StoreLayout.setMetadata(store.file, metadata ?? [:]) }
  private static func metadata(_ file: SQLiteFile, _ type: String) -> [String: Any] {
    let own = StoreLayout.metadata(file, "app").flatMap { try? PropertyListSerialization.propertyList(from: Data($0.utf8), format: nil) } as? [String: Any] ?? [:]
    let hashes = ((StoreLayout.metadata(file, "hashes").flatMap { try? JSONDecoder().decode([String: Data].self, from: Data($0.utf8)) }) ?? [:])
      .mapValues { $0.count == 32 && $0.contains { $0 > 127 } ? $0 : sha256($0) } // written in full until December 2026
    return own.merging([NSStoreTypeKey: type, NSStoreUUIDKey: StoreLayout.metadata(file, "uuid") ?? "", NSStoreModelVersionHashesKey: hashes]) { $1 }
  }
  open class func metadataForPersistentStore(ofType type: String, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] {
    guard FileManager.default.fileExists(atPath: url.path) else { throw failure(NSFileReadNoSuchFileError, "The file couldn’t be opened because it doesn’t exist.", [NSFilePathErrorKey: url.path]) }
    return metadata(try SQLiteFile(url.path, readOnly: true), type)
  }
  open class func metadataForPersistentStore(type: NSPersistentStore.StoreType, at url: URL, options: [AnyHashable: Any]? = nil) throws -> [String: Any] { try metadataForPersistentStore(ofType: type.rawValue, at: url, options: options) }
  open func destroyPersistentStore(at url: URL, ofType type: String, options: [AnyHashable: Any]? = nil) throws {
    guard type != NSInMemoryStoreType, FileManager.default.fileExists(atPath: url.path) else { return }
    guard let file = try? SQLiteFile(url.path) else { for end in ["", "-wal", "-shm"] { try? FileManager.default.removeItem(atPath: url.path + end) }; return } // damaged
    try StoreLayout.clear(file)
  }
  open func destroyPersistentStore(at url: URL, type: NSPersistentStore.StoreType, options: [AnyHashable: Any]? = nil) throws { try destroyPersistentStore(at: url, ofType: type.rawValue, options: options) }
  open func replacePersistentStore(at url: URL, destinationOptions: [AnyHashable: Any]? = nil, withPersistentStoreFrom source: URL, sourceOptions: [AnyHashable: Any]? = nil, ofType type: String) throws {
    for path in [url.path, url.path + "-wal", url.path + "-shm"] where FileManager.default.fileExists(atPath: path) { try FileManager.default.removeItem(atPath: path) }
    try SQLiteFile(source.path).run("VACUUM INTO ?", [.text(url.path)])
  }
  @discardableResult
  open func migratePersistentStore(_ store: NSPersistentStore, to url: URL, options: [AnyHashable: Any]? = nil, withType type: String) throws -> NSPersistentStore {
    if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
    try store.file.run("VACUUM INTO ?", [.text(url.path)])
    let new = try addPersistentStore(ofType: type, configurationName: store.configurationName == "PF_DEFAULT_CONFIGURATION_NAME" ? nil : store.configurationName, at: url, options: options); try remove(store); return new
  }

  open func managedObjectID(forURIRepresentation url: URL) -> NSManagedObjectID? {
    let parts = url.path.split(separator: "/").map(String.init)
    guard url.scheme == "x-coredata", parts.count == 2, parts[1].hasPrefix("p"), let key = Int64(parts[1].dropFirst()), let entity = managedObjectModel.find(parts[0]), let store = persistentStores.first(where: { $0.identifier == url.host || $0.identifier.lowercased() == url.host?.lowercased() }) else { return nil }
    return lock.withLock { store.id(entity, key) }
  }

  // MARK: Rows
  func store(_ entity: NSEntityDescription) -> NSPersistentStore? { persistentStores.first { managedObjectModel.entities(forConfigurationName: $0.configurationName)?.contains { $0 === entity || $0.name == entity.name } ?? false } }
  private func store(_ id: NSManagedObjectID) -> NSPersistentStore? { id.persistentStore ?? store(id.entity) }
  private func name(_ text: String) -> String { SQLiteFile.quoted(text) }
  private func table(_ entity: NSEntityDescription) -> String { name(entity.root.name ?? "") }

  /// The entity of a row that a relationship names. Only entities with children need to look.
  private func id(_ entity: NSEntityDescription, _ key: Int64, _ store: NSPersistentStore) -> NSManagedObjectID {
    if let known = store.ids[entity.root.name ?? ""]?[key]?.id { return known }
    if entity.subentities.isEmpty { return store.id(entity, key) }
    guard case .text(let name)? = try? store.file.run("SELECT _ent FROM \(table(entity)) WHERE _pk = ?", [.int(key)]).first?.first else { return store.id(entity, key) }
    return store.id(managedObjectModel.find(name) ?? entity, key)
  }
  /// The columns of an entity: attributes and to-one relationships.
  private func columns(_ entity: NSEntityDescription) -> [NSPropertyDescription] {
    entity.properties.filter { !$0.isTransient && ($0 is NSAttributeDescription || ($0 as? NSRelationshipDescription)?.isToMany == false) }
  }
  private func snapshot(_ row: ArraySlice<Column>, _ properties: [NSPropertyDescription], _ version: Int64, _ store: NSPersistentStore) -> Snapshot {
    var values: [String: Any] = [:]
    for (property, column) in zip(properties, row) {
      if let attribute = property as? NSAttributeDescription { values[property.name] = attribute.value(column) }
      else if let relationship = property as? NSRelationshipDescription, case .int(let key) = column, let target = relationship.destinationEntity { values[property.name] = id(target, key, self.store(target) ?? store) }
    }
    return Snapshot(version: version, values: values)
  }
  func rows(_ entity: NSEntityDescription, _ subentities: Bool, _ predicate: NSPredicate?) throws -> [(NSManagedObjectID, Snapshot)] {
    try lock.withLock {
      var found: [(NSManagedObjectID, Snapshot)] = []
      for store in persistentStores where managedObjectModel.entities(forConfigurationName: store.configurationName)?.contains(where: { $0 === entity }) ?? false {
        let condition = predicate.flatMap { SQL.condition($0, entity) }
        for entity in subentities ? entity.family : [entity] where !entity.isAbstract {
          let properties = columns(entity)
          let sql = "SELECT _pk, _opt\(properties.map { ", " + name($0.name) }.joined()) FROM \(table(entity)) WHERE _ent = ?" + (condition.map { " AND " + $0.text } ?? "") + " ORDER BY _pk"
          for row in try store.file.run(sql, [.text(entity.name ?? "")] + (condition?.values ?? [])) {
            guard case .int(let key) = row[0], case .int(let version) = row[1] else { continue }
            found.append((store.id(entity, key), snapshot(row[2...], properties, version, store)))
          }
        }
      }
      return found
    }
  }
  func snapshot(_ id: NSManagedObjectID) -> Snapshot? {
    lock.withLock {
      guard let key = id.key, let store = store(id) else { return nil }
      let properties = columns(id.entity)
      guard let row = try? store.file.run("SELECT _opt\(properties.map { ", " + name($0.name) }.joined()) FROM \(table(id.entity)) WHERE _pk = ?", [.int(key)]).first, case .int(let version) = row[0] else { return nil }
      return snapshot(row[1...], properties, version, store)
    }
  }
  func related(_ id: NSManagedObjectID, _ relationship: NSRelationshipDescription) -> [NSManagedObjectID] {
    lock.withLock {
      guard let key = id.key, let target = relationship.destinationEntity, let store = store(target) else { return [] }
      let sql = switch relationship.storage {
      case .column: ""
      case .inverseColumn(let inverse): "SELECT _pk FROM \(table(target)) WHERE \(name(inverse.name)) = ?" + (inverse.entity.root === inverse.entity ? "" : " AND _ent IN (\(inverse.entity.family.map { "'\($0.name ?? "")'" }.joined(separator: ", ")))") + " ORDER BY \(relationship.isOrdered ? name(inverse.name + "_order") + ", " : "")_pk"
      case .join(let table, let from, let to, let order, _): "SELECT \(to) FROM \(name(table)) WHERE \(from) = ? ORDER BY \(order), \(to)"
      }
      return ((try? store.file.run(sql, [.int(key)])) ?? []).compactMap { if case .int(let key) = $0[0] { self.id(target, key, store) } else { nil } }
    }
  }

  // MARK: Saving
  private func newKey(_ entity: NSEntityDescription, _ store: NSPersistentStore) throws -> Int64 {
    let root = entity.root.name ?? ""
    try store.file.run("INSERT INTO _keys VALUES (?, 1) ON CONFLICT (name) DO UPDATE SET last = last + 1", [.text(root)])
    guard case .int(let key)? = try store.file.run("SELECT last FROM _keys WHERE name = ?", [.text(root)]).first?.first else { throw failure(NSPersistentStoreSaveError, "No key for \(root)") }
    return key
  }
  private func settle(_ id: NSManagedObjectID, _ key: Int64, _ store: NSPersistentStore) { id.key = key; id.persistentStore = store; id.storeName = store.identifier; store.keep(id) }
  func reserve(_ ids: [NSManagedObjectID]) throws {
    try lock.withLock { for id in ids { guard let store = store(id) else { throw failure(NSPersistentStoreSaveError, "No store has the entity \(id.entity.name ?? "")") }; settle(id, try newKey(id.entity, store), store) } }
  }
  struct Outcome { var dropped: [NSManagedObject] = [], replaced: [(NSManagedObject, Snapshot)] = [] }

  func save(_ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject], _ policy: NSMergePolicyType, _ context: NSManagedObjectContext) throws -> Outcome {
    try lock.withLock {
      let temporary = new.map(\.objectID).filter(\.isTemporaryID), touched = Set((new + changed + gone).compactMap { store($0.objectID) })
      guard (new + changed + gone).allSatisfy({ store($0.objectID) != nil }) else { throw failure(NSPersistentStoreSaveError, "No store has the entity of an object that is being saved.") }
      if let store = touched.first(where: \.isReadOnly) { throw failure(NSPersistentStoreSaveError, "The store \(store.url?.path ?? "") is read-only.") }
      let before = (new + changed).map { ($0, $0.version, $0.values) }
      do { return try inAll(Array(touched)) { try write(new, changed, gone, policy, context) } }
      catch {
        for id in temporary { if let key = id.key { id.persistentStore?.ids[id.entity.root.name ?? ""]?[key] = nil; id.key = nil } }
        for (object, version, values) in before { object.version = version; object.values = values }
        if (error as NSError).domain == "NSSQLiteErrorDomain" { throw failure(NSPersistentStoreSaveError, error.localizedDescription, [NSUnderlyingErrorKey: error]) }
        throw error
      }
    }
  }
  private func inAll<T>(_ stores: [NSPersistentStore], _ work: () throws -> T) throws -> T { guard let first = stores.first else { return try work() }; return try first.file.transaction { try inAll(Array(stores.dropFirst()), work) } }

  /// What a save would find in its way, without changing anything
  func conflicts(_ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject], _ context: NSManagedObjectContext) throws -> [Any] {
    try lock.withLock {
      var found: [Any] = [], new = new, changed = changed, outcome = Outcome()
      for object in changed + gone { let stored = snapshot(object.objectID); if stored?.version != object.version, !(stored == nil && object.isDeleted) { found.append(NSMergeConflict(object, stored)) } }
      do { try constraints(&new, &changed, .errorMergePolicyType, context, &outcome) } catch let error as NSError where error.code == NSManagedObjectConstraintMergeError { found += error.userInfo[NSPersistentStoreSaveConflictsErrorKey] as? [Any] ?? [] }
      return found
    }
  }

  private func write(_ inserted: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject], _ policy: NSMergePolicyType, _ context: NSManagedObjectContext) throws -> Outcome {
    var outcome = Outcome(), new = inserted, updates = changed, conflicts: [NSMergeConflict] = [], skipped = Set<NSManagedObject>()
    // Rows that somebody else changed since they were read.
    for object in changed + gone {
      let stored = snapshot(object.objectID)
      guard stored?.version != object.version else { continue }
      if stored == nil, object.isDeleted { continue }
      guard policy != .errorMergePolicyType else { conflicts.append(NSMergeConflict(object, stored)); continue }
      guard let stored else { if policy == .rollbackMergePolicyType || policy == .mergeByPropertyStoreTrumpMergePolicyType { skipped.insert(object); outcome.dropped.append(object) }; continue }
      if object.isDeleted { if policy == .rollbackMergePolicyType { skipped.insert(object) }; continue }
      switch policy {
      case .mergeByPropertyObjectTrumpMergePolicyType, .mergeByPropertyStoreTrumpMergePolicyType:
        var merged = stored.values
        for (key, property) in object.entity.propertiesByName {
          if (property as? NSRelationshipDescription)?.isToMany == true { merged[key] = object.values[key]; continue }
          let mine = object.changedKeys.contains(key), theirs = !object.same(object.committed[key], stored.values[key])
          if mine, policy == .mergeByPropertyObjectTrumpMergePolicyType || !theirs { merged[key] = object.values[key] }
          if property.isTransient { merged[key] = object.values[key] }
        }
        object.values = merged
      case .rollbackMergePolicyType: skipped.insert(object); outcome.replaced.append((object, stored))
      default: break
      }
      object.version = stored.version
    }
    if !conflicts.isEmpty { throw failure(NSManagedObjectMergeError, "Could not merge changes.", [NSPersistentStoreSaveConflictsErrorKey: conflicts]) }
    updates.removeAll { skipped.contains($0) }

    for object in gone where !skipped.contains(object) { try remove(object.objectID) }
    try constraints(&new, &updates, policy, context, &outcome)
    for object in new where object.objectID.isTemporaryID { let store = store(object.objectID)!; settle(object.objectID, try newKey(object.entity, store), store) }
    for object in new + updates {
      let store = store(object.objectID)!, properties = columns(object.entity), key = object.objectID.key!
      object.version += 1
      let values = try properties.map { property -> Column in
        if let attribute = property as? NSAttributeDescription { return try attribute.column(object.values[property.name]) }
        return (object.values[property.name] as? NSManagedObjectID).flatMap(\.key).map { .int($0) } ?? .null
      }
      let names = ["_pk", "_ent", "_opt"] + properties.map { name($0.name) }
      // Not REPLACE, which would lose the places in ordered relationships.
      try store.file.run("INSERT INTO \(table(object.entity)) (\(names.joined(separator: ", "))) VALUES (\(names.map { _ in "?" }.joined(separator: ", "))) ON CONFLICT (_pk) DO UPDATE SET \(names.dropFirst().map { "\($0) = excluded.\($0)" }.joined(separator: ", "))",
                         [.int(key), .text(object.entity.name ?? ""), .int(object.version)] + values)
    }
    for object in new + updates { for relationship in object.entity.relationshipsByName.values where relationship.isToMany && !relationship.isTransient && object.changedKeys.contains(relationship.name) { try writeMany(object, relationship) } }
    try record(new.map { HistoryEntry(id: $0.objectID, type: .insert) } + updates.map { object in HistoryEntry(id: object.objectID, type: .update, names: object.changedKeys.filter { object.entity.propertiesByName[$0]?.isTransient == false }) }
               + gone.filter { !skipped.contains($0) }.map { self.gone($0.objectID, $0.committed) }, context)
    return outcome
  }
  private func writeMany(_ object: NSManagedObject, _ relationship: NSRelationshipDescription) throws {
    guard let list = object.values[relationship.name] as? IDList, let target = relationship.destinationEntity, let store = store(target), let key = object.objectID.key else { return }
    let keys = list.list.compactMap(\.key)
    switch relationship.storage {
    case .column: break
    case .inverseColumn(let inverse):
      if relationship.isOrdered { for (place, other) in keys.enumerated() { try store.file.run("UPDATE \(table(target)) SET \(name(inverse.name + "_order")) = ? WHERE _pk = ?", [.int(Int64(place)), .int(other)]) } }
    case .join(let table, let from, let to, let order, let isSymmetric):
      let before = (object.committed[relationship.name] as? IDList)?.list ?? [], table = name(table)
      for id in before where !list.set.contains(id) {
        guard let other = id.key else { continue }
        try store.file.run("DELETE FROM \(table) WHERE \(from) = ? AND \(to) = ?", [.int(key), .int(other)]); if isSymmetric { try store.file.run("DELETE FROM \(table) WHERE \(from) = ? AND \(to) = ?", [.int(other), .int(key)]) }
      }
      for (place, other) in keys.enumerated() {
        try store.file.run("INSERT INTO \(table) (\(from), \(to), \(order)) VALUES (?, ?, ?) ON CONFLICT (a, b) DO UPDATE SET \(order) = excluded.\(order)", [.int(key), .int(other), .int(Int64(place))])
        if isSymmetric { try store.file.run("INSERT OR IGNORE INTO \(table) (\(from), \(to), \(order)) VALUES (?, ?, 0)", [.int(other), .int(key)]) }
      }
    }
  }
  private func remove(_ id: NSManagedObjectID) throws {
    guard let key = id.key, let store = store(id) else { return }
    try store.file.run("DELETE FROM \(table(id.entity)) WHERE _pk = ?", [.int(key)])
    for relationship in id.entity.relationshipsByName.values { if case .join(let table, let from, let to, _, let isSymmetric) = relationship.storage { try store.file.run("DELETE FROM \(name(table)) WHERE \(from) = ?" + (isSymmetric ? " OR \(to) = ?" : ""), [.int(key)] + (isSymmetric ? [.int(key)] : [])) } }
  }

  /// Values that the model wants to be unique.
  private func constraints(_ new: inout [NSManagedObject], _ updates: inout [NSManagedObject], _ policy: NSMergePolicyType, _ context: NSManagedObjectContext, _ outcome: inout Outcome) throws {
    var conflicts: [NSConstraintConflict] = []
    func drop(_ object: NSManagedObject) { new.removeAll { $0 === object }; updates.removeAll { $0 === object }; outcome.dropped.append(object) }
    for object in new + updates {
      for constraint in object.entity.constraints where new.contains(object) || updates.contains(object) {
        let values = constraint.map { object.values[$0] }
        if values.contains(where: { $0 == nil }) { continue }
        let twin = (new + updates).first { other in other !== object && other.entity.root === object.entity.root && zip(constraint, values).allSatisfy { other.same(other.values[$0], $1) } }
        var row: NSManagedObjectID?
        if let store = store(object.objectID) {
          let columns = try zip(constraint, values).map { name, value in try (object.entity.propertiesByName[name] as? NSAttributeDescription)?.column(value) ?? (value as? NSManagedObjectID)?.key.map { .int($0) } ?? .null }
          for found in try store.file.run("SELECT _pk FROM \(table(object.entity)) WHERE \(constraint.map { "\(name($0)) = ?" }.joined(separator: " AND "))", columns) {
            guard case .int(let key) = found[0], key != object.objectID.key else { continue }
            let id = id(object.entity.root, key, store)
            // A row whose values change in this same save is no conflict.
            if let other = updates.first(where: { $0.objectID === id }), !zip(constraint, values).allSatisfy({ other.same(other.values[$0], $1) }) { continue }
            row = id
          }
        }
        guard twin != nil || row != nil else { continue }
        if policy == .errorMergePolicyType { conflicts.append(NSConstraintConflict(constraint, row.map { context.object(with: $0) }, [object] + (twin.map { [$0] } ?? []))); continue }
        if let twin, row == nil || row === twin.objectID {
          // Two of the objects being saved: the one that has been stored longer stays, and takes the other's values if objects win.
          let keep = updates.contains(object) ? object : updates.contains(twin) ? twin : policy == .mergeByPropertyStoreTrumpMergePolicyType ? (object.serial < twin.serial ? object : twin) : (object.serial < twin.serial ? twin : object)
          let lose = keep === object ? twin : object
          if updates.contains(keep), new.contains(lose), policy == .mergeByPropertyObjectTrumpMergePolicyType || policy == .overwriteMergePolicyType { take(lose, into: keep, context) }
          relink(lose, keep.objectID, new + updates); drop(lose); continue
        }
        guard let row else { continue }
        if new.contains(object) {
          // The row stays. Its object gets the new values, or the new object is forgotten.
          let kept = context.object(with: row); kept.load()
          if policy == .mergeByPropertyObjectTrumpMergePolicyType || policy == .overwriteMergePolicyType {
            if let stored = snapshot(row) { kept.version = stored.version }
            take(object, into: kept, context); if !updates.contains(kept) { updates.append(kept) }
          }
          relink(object, row, new + updates); drop(object)
        } else if policy == .mergeByPropertyObjectTrumpMergePolicyType || policy == .overwriteMergePolicyType { try remove(row) }
        else if let stored = snapshot(object.objectID) { updates.removeAll { $0 === object }; outcome.replaced.append((object, stored)) }
      }
    }
    if !conflicts.isEmpty { throw failure(NSManagedObjectConstraintMergeError, "Could not merge changes.", [NSPersistentStoreSaveConflictsErrorKey: conflicts]) }
  }
  private func take(_ from: NSManagedObject, into kept: NSManagedObject, _ context: NSManagedObjectContext) {
    for (key, value) in from.values {
      if let list = value as? IDList { if var mine = kept.raw(key) as? IDList { for id in list.list { mine.append(id) }; kept.values[key] = mine; kept.changedKeys.insert(key) } } else { kept.values[key] = value; kept.changedKeys.insert(key) }
    }
  }
  /// Whoever pointed to an object that is not saved points to the one that takes its place.
  private func relink(_ lost: NSManagedObject, _ id: NSManagedObjectID, _ objects: [NSManagedObject]) {
    for object in objects where object !== lost { for (key, value) in object.values {
      if value as? NSManagedObjectID === lost.objectID { object.values[key] = id } else if let list = value as? IDList, list.set.contains(lost.objectID) { object.values[key] = IDList(list.list.map { $0 === lost.objectID ? id : $0 }) }
    } }
  }

  // MARK: Batches
  func batch(_ request: NSPersistentStoreRequest, _ context: NSManagedObjectContext) throws -> NSPersistentStoreResult {
    try lock.withLock {
      switch request {
      case let request as NSBatchDeleteRequest:
        let ids: [NSManagedObjectID]
        if let given = request.ids { ids = given } else { let fetch = NSFetchRequest<NSManagedObjectID>(); fetch.take(request.fetchRequest); fetch.resultType = .managedObjectIDResultType; ids = try context.fetch(fetch) }
        try inAll(persistentStores) {
          var left = ids, seen = Set(ids), entries: [HistoryEntry] = []; let keeps = persistentStores.contains(where: \.keepsHistory)
          while let id = left.popLast() {
            for relationship in id.entity.relationshipsByName.values where !relationship.isTransient {
              let others = relationship.isToMany ? related(id, relationship) : (snapshot(id)?.values[relationship.name] as? NSManagedObjectID).map { [$0] } ?? []
              if relationship.deleteRule == .cascadeDeleteRule { for other in others where seen.insert(other).inserted { left.append(other) } }
              else if let inverse = relationship.inverseRelationship, !inverse.isToMany { for other in others { if let key = other.key { try store(other)?.file.run("UPDATE \(table(other.entity)) SET \(name(inverse.name)) = NULL, _opt = _opt + 1 WHERE _pk = ?", [.int(key)]); if keeps, !seen.contains(other) { entries.append(HistoryEntry(id: other, type: .update, names: [inverse.name])) } } } }
            }
            if keeps { entries.append(self.gone(id, snapshot(id)?.values)) }
            try remove(id)
          }
          try record(entries, context)
        }
        return NSBatchDeleteResult(request.resultType == .resultTypeObjectIDs ? ids : request.resultType == .resultTypeCount ? ids.count : true, request.resultType)
      case let request as NSBatchUpdateRequest:
        let fetch = NSFetchRequest<any NSFetchRequestResult>(entityName: request.entityName); fetch.entity = request.entity; fetch.predicate = request.predicate; fetch.includesSubentities = request.includesSubentities
        let objects = try context.objects(fetch)
        try inAll(persistentStores) {
          for object in objects {
            guard let store = store(object.objectID), let key = object.objectID.key else { continue }
            var parts = ["_opt = _opt + 1"], values: [Column] = []
            for (item, value) in request.propertiesToUpdate ?? [:] {
              let property = (item.base as? NSPropertyDescription)?.name ?? "\(item.base)"
              let new = (value as? _PredicateExpression).map { $0.expressionValue(with: object, context: nil) } ?? value
              guard let description = object.entity.propertiesByName[property] else { fatalError("Invalid property \(property) in a batch update of \(request.entityName)") }
              parts.append("\(name(property)) = ?"); values.append(try (description as? NSAttributeDescription)?.column(new) ?? ((new as? NSManagedObject)?.objectID ?? new as? NSManagedObjectID)?.key.map { .int($0) } ?? .null)
            }
            try store.file.run("UPDATE \(table(object.entity)) SET \(parts.joined(separator: ", ")) WHERE _pk = ?", values + [.int(key)])
          }
          let names = (request.propertiesToUpdate ?? [:]).keys.map { ($0.base as? NSPropertyDescription)?.name ?? "\($0.base)" }
          try record(objects.map { HistoryEntry(id: $0.objectID, type: .update, names: names) }, context)
        }
        return NSBatchUpdateResult(request.resultType == .updatedObjectIDsResultType ? objects.map(\.objectID) : request.resultType == .updatedObjectsCountResultType ? objects.count : true, request.resultType)
      case let request as NSBatchInsertRequest:
        guard let entity = request.entity ?? managedObjectModel.find(request.entityName) else { fatalError("There is no entity \(request.entityName)") }
        var objects: [NSManagedObject] = []
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        func add() -> NSManagedObject { let object = entity.objectClass.init(entity: entity, insertInto: context); objects.append(object); return object }
        for row in request.objectsToInsert ?? [] { add().setValuesForKeys(row) }
        if let handler = request.dictionaryHandler { while true { let row = NSMutableDictionary(); if handler(row) { break }; add().setValuesForKeys(row as? [String: Any] ?? [:]) } }
        if let handler = request.managedObjectHandler { while true { let object = add(); if handler(object) { context.delete(object); objects.removeLast(); break } } }
        try context.save()
        return NSBatchInsertResult(request.resultType == .objectIDs ? objects.map(\.objectID) : request.resultType == .count ? objects.count : true, request.resultType)
      default: throw failure(NSPersistentStoreUnsupportedRequestTypeError, "\(type(of: request)) is not supported.")
      }
    }
  }
}

// MARK: Conditions
/// The part of a predicate that SQLite can check. It only narrows down which rows are read: the whole predicate is checked again on the objects.
enum SQL {
  struct Condition { var text: String, values: [Column] }
  static func condition(_ predicate: NSPredicate, _ entity: NSEntityDescription) -> Condition? {
    let predicate = predicate._parsed
    if let predicate = predicate as? NSCompoundPredicate {
      let parts = (predicate.subpredicates as? [NSPredicate] ?? []).map { condition($0, entity) }, known = parts.compactMap { $0 }
      switch predicate.compoundPredicateType {
      case .and where !known.isEmpty: return join(known, " AND ")
      case .or where !known.isEmpty && known.count == parts.count: return join(known, " OR ")
      default: return nil
      }
    }
    guard let predicate = predicate as? _ComparisonPredicate, predicate.comparisonPredicateModifier == .direct, predicate.options.isEmpty else { return nil }
    let flipped: [_ComparisonPredicate.Operator: _ComparisonPredicate.Operator] = [.lessThan: .greaterThan, .greaterThan: .lessThan, .lessThanOrEqualTo: .greaterThanOrEqualTo, .greaterThanOrEqualTo: .lessThanOrEqualTo, .equalTo: .equalTo, .notEqualTo: .notEqualTo]
    if predicate.rightExpression.expressionType == .constantValue { return compare(predicate.leftExpression, predicate.predicateOperatorType, predicate.rightExpression.constantValue, entity) }
    if predicate.leftExpression.expressionType == .constantValue, let type = flipped[predicate.predicateOperatorType] { return compare(predicate.rightExpression, type, predicate.leftExpression.constantValue, entity) }
    return nil
  }
  private static func join(_ parts: [Condition], _ word: String) -> Condition { Condition(text: "(" + parts.map(\.text).joined(separator: word) + ")", values: parts.flatMap(\.values)) }
  private static func compare(_ side: _PredicateExpression, _ type: _ComparisonPredicate.Operator, _ value: Any?, _ entity: NSEntityDescription) -> Condition? {
    switch side.expressionType {
    case .evaluatedObject: return test("_pk", nil, type, unwrap(value))
    case .keyPath: return path(side.keyPath.split(separator: ".").map(String.init)[...], type, unwrap(value), entity)
    default: return nil
    }
  }
  private static func path(_ path: ArraySlice<String>, _ type: _ComparisonPredicate.Operator, _ value: Any?, _ entity: NSEntityDescription) -> Condition? {
    guard let first = path.first, let property = entity.propertiesByName[first], !property.isTransient else { return nil }
    let column = SQLiteFile.quoted(first)
    if path.count == 1 {
      if let attribute = property as? NSAttributeDescription { return test(column, attribute, type, value) }
      return (property as? NSRelationshipDescription)?.isToMany == false ? test(column, nil, type, value) : nil
    }
    // What is true for a missing object cannot be found among the existing ones.
    guard let relationship = property as? NSRelationshipDescription, !relationship.isToMany, let target = relationship.destinationEntity, value != nil, type != .notEqualTo, let inner = self.path(path.dropFirst(), type, value, target) else { return nil }
    return Condition(text: "\(column) IN (SELECT _pk FROM \(SQLiteFile.quoted(target.root.name ?? "")) WHERE \(inner.text))", values: inner.values)
  }
  private static func test(_ column: String, _ attribute: NSAttributeDescription?, _ type: _ComparisonPredicate.Operator, _ value: Any?) -> Condition? {
    func bound(_ value: Any?) -> Column? {
      guard let value = unwrap(value) else { return nil }
      guard let attribute else { return ((value as? NSManagedObject)?.objectID ?? value as? NSManagedObjectID)?.key.map { .int($0) } }
      switch attribute.attributeType {
      // As the predicate would compare it: 1.5 is not cut to fit a column of whole numbers.
      case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType, .doubleAttributeType, .booleanAttributeType:
        let number = NSAttributeDescription(); number.attributeType = .doubleAttributeType
        guard let value = number.normalized(value) as? NSNumber, abs(value.doubleValue) < 9e15 else { return nil }; return .real(value.doubleValue)
      case .dateAttributeType: return (value as? Date ?? (value as? NSDate).map { $0 as Date }).map { .real($0.timeIntervalSinceReferenceDate) }
      case .stringAttributeType: return (value as? String ?? (value as? NSString).map { $0 as String }).map { .text($0) }
      case .UUIDAttributeType, .URIAttributeType: return try? attribute.column(value)
      default: return nil
      }
    }
    let ordered: Set<NSAttributeType> = [.integer16AttributeType, .integer32AttributeType, .integer64AttributeType, .doubleAttributeType, .dateAttributeType]
    if type == .in {
      let items: [Any]? = switch value { case let value as NSSet: value.allObjects; case let value as NSOrderedSet: value.array; case let value as [Any]: value; case let value as NSArray: value.map { $0 }; case let value as any Collection where !(value is String) && !(value is Data): value.map { $0 as Any }; default: nil }
      guard let items, !items.isEmpty, items.count < 500 else { return nil }
      let values = items.map { bound($0) }; guard !values.contains(where: { $0 == nil }) else { return nil }
      return Condition(text: "\(column) IN (\(items.map { _ in "?" }.joined(separator: ", ")))", values: values.compactMap { $0 })
    }
    if value == nil { return type == .equalTo ? Condition(text: "\(column) IS NULL", values: []) : type == .notEqualTo ? Condition(text: "\(column) IS NOT NULL", values: []) : nil }
    guard let bound = bound(value) else { return nil }
    let sign: String
    switch type {
    case .equalTo: sign = "="; case .notEqualTo: sign = "IS NOT"
    case .lessThan: sign = "<"; case .lessThanOrEqualTo: sign = "<="; case .greaterThan: sign = ">"; case .greaterThanOrEqualTo: sign = ">="
    default: return nil
    }
    if sign.hasPrefix("<") || sign.hasPrefix(">"), attribute.map({ !ordered.contains($0.attributeType) }) ?? true { return nil }
    return Condition(text: "\(column) \(sign) ?", values: [bound])
  }
}
