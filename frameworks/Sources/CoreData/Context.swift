import Foundation

public enum NSManagedObjectContextConcurrencyType: UInt, Sendable { case confinementConcurrencyType = 0, privateQueueConcurrencyType, mainQueueConcurrencyType }

open class NSManagedObjectContext: NSObject, @unchecked Sendable {
  public typealias ConcurrencyType = NSManagedObjectContextConcurrencyType
  public let concurrencyType: NSManagedObjectContextConcurrencyType
  open var persistentStoreCoordinator: NSPersistentStoreCoordinator? { get { coordinator ?? parent?.persistentStoreCoordinator } set { coordinator = newValue; newValue?.add(self) } }
  open var parent: NSManagedObjectContext? { didSet { parent?.children.append(Child(context: self)) } }
  open var mergePolicy: Any = NSErrorMergePolicy, automaticallyMergesChangesFromParent = false, shouldDeleteInaccessibleFaults = true, retainsRegisteredObjects = false, propagatesDeletesAtEndOfEvent = true, stalenessInterval: TimeInterval = -1
  open var name: String?, transactionAuthor: String?
  /// None at first, as on iOS.
  open var undoManager: UndoManager? { didSet { if undoManager !== oldValue { watchUndo(oldValue) } } }
  private(set) var journal = Journal(), isSaving = false
  private var checkpoint: (any NSObjectProtocol)?
  open var userInfo = NSMutableDictionary()
  private var coordinator: NSPersistentStoreCoordinator?
  private struct Child { weak var context: NSManagedObjectContext? }
  private var children: [Child] = []

  struct Weak { weak var object: NSManagedObject? }
  private var registry: [NSManagedObjectID: Weak] = [:], limit = 1000, count = 0
  private var inserted: [NSManagedObjectID: NSManagedObject] = [:], updated: [NSManagedObjectID: NSManagedObject] = [:], deleted: [NSManagedObjectID: NSManagedObject] = [:]
  /// What happened since the last notification.
  private var news = News(), isScheduled = false, isProcessing = false
  struct News { var inserted = Set<NSManagedObject>(), updated = Set<NSManagedObject>(), deleted = Set<NSManagedObject>(), refreshed = Set<NSManagedObject>(), unpropagated: [NSManagedObject] = []
    var isEmpty: Bool { inserted.isEmpty && updated.isEmpty && deleted.isEmpty && refreshed.isEmpty } }

  // MARK: Queues
  private let queue: DispatchQueue
  private static let here = DispatchSpecificKey<ObjectIdentifier>(), mainKey = DispatchSpecificKey<Bool>(), markMain: Void = DispatchQueue.main.setSpecific(key: mainKey, value: true)
  @TaskLocal static var running: NSManagedObjectContext?
  static var current: NSManagedObjectContext? { Thread.current.threadDictionary["NSManagedObjectContext"] as? NSManagedObjectContext }
  public convenience init(_ type: NSManagedObjectContextConcurrencyType) { self.init(concurrencyType: type) }
  public init(concurrencyType: NSManagedObjectContextConcurrencyType) {
    self.concurrencyType = concurrencyType; _ = Self.markMain
    queue = concurrencyType == .mainQueueConcurrencyType ? .main : DispatchQueue(label: "NSManagedObjectContext")
    super.init()
    if concurrencyType != .mainQueueConcurrencyType { queue.setSpecific(key: Self.here, value: ObjectIdentifier(self)) }
  }
  private var isHere: Bool { concurrencyType == .mainQueueConcurrencyType ? Thread.isMainThread || DispatchQueue.getSpecific(key: Self.mainKey) == true : DispatchQueue.getSpecific(key: Self.here) == ObjectIdentifier(self) }
  private func running<T>(_ block: () throws -> T) rethrows -> T {
    let thread = Thread.current.threadDictionary, before = thread["NSManagedObjectContext"]; thread["NSManagedObjectContext"] = self
    defer { thread["NSManagedObjectContext"] = before; processPendingChanges() }
    return try block()
  }
  open func perform(_ block: @escaping () -> Void) { queue.async { self.running(block) } }
  @_disfavoredOverload open func performAndWait(_ block: () -> Void) { if isHere { running(block) } else { queue.sync { running(block) } } }
  public func performAndWait<T>(_ block: () throws -> T) rethrows -> T { isHere ? try running(block) : try queue.sync { try running(block) } }
  public enum ScheduledTaskType: Sendable { case immediate, enqueued }
  public func perform<T>(schedule: ScheduledTaskType = .immediate, _ block: @escaping () throws -> T) async rethrows -> T {
    func finish(_ rescue: (any Error) throws -> T) async rethrows -> T {
      let result: Result<T, any Error> = await withUnsafeContinuation { done in queue.async { done.resume(returning: Result { try self.running(block) }) } }
      switch result { case .success(let value): return value; case .failure(let error): return try rescue(error) }
    }
    return try await finish { throw $0 }
  }

  // MARK: Objects
  open var insertedObjects: Set<NSManagedObject> { Set(inserted.values) }
  open var updatedObjects: Set<NSManagedObject> { Set(updated.values) }
  open var deletedObjects: Set<NSManagedObject> { Set(deleted.values) }
  open var registeredObjects: Set<NSManagedObject> { Set(registry.values.compactMap(\.object)) }
  open var hasChanges: Bool { !inserted.isEmpty || !updated.isEmpty || !deleted.isEmpty }
  private func register(_ object: NSManagedObject) {
    object.managedObjectContext = self; registry[object.objectID] = Weak(object: object)
    if registry.count > limit { registry = registry.filter { $0.value.object != nil }; limit = max(1000, registry.count * 2) }
  }
  open func registeredObject(for id: NSManagedObjectID) -> NSManagedObject? { registry[id]?.object }
  /// Always gives an object. Whether the store has it shows when it is used.
  open func object(with id: NSManagedObjectID) -> NSManagedObject {
    if let object = registry[id]?.object { return object }
    let object = id.entity.objectClass.init(entity: id.entity, insertInto: nil); object.objectID = id; register(object); return object
  }
  open func existingObject(with id: NSManagedObjectID) throws -> NSManagedObject {
    if let object = registry[id]?.object, object.isLoaded { if object.isDeleted { throw failure(NSManagedObjectReferentialIntegrityError, "The object was deleted.") }; return object }
    guard let snapshot = snapshot(id) else { throw failure(NSManagedObjectReferentialIntegrityError, "Object's persistent store is not reachable from this NSManagedObjectContext's coordinator", [NSAffectedObjectsErrorKey: [id]]) }
    let object = object(with: id); object.take(snapshot); return object
  }
  open func insert(_ object: NSManagedObject) {
    if object.managedObjectContext === self, object.isDeleted { object.isDeleted = false; deleted[object.objectID] = nil; if !object.objectID.isTemporaryID { return } }
    guard object.managedObjectContext == nil || object.managedObjectContext === self, !object.isInserted else { return }
    if undoManager != nil { _ = journal.entry(object, wasThere: false) }
    count += 1; object.serial = count; object.isInserted = true; object.isLoaded = true; object.isFetched = true
    register(object); inserted[object.objectID] = object; news.inserted.insert(object); schedule()
    object.awakeFromInsert()
  }
  open func delete(_ object: NSManagedObject) {
    guard object.managedObjectContext === self, !object.isDeleted else { return }
    object.load(); object.prepareForDeletion(); if undoManager != nil { journal.removes(object) }
    object.isDeleted = true; updated[object.objectID] = nil; object.isUpdated = false; news.updated.remove(object)
    // A new object that is deleted never reaches the store, and yet others have to let go of it.
    if object.isInserted { inserted[object.objectID] = nil } else { deleted[object.objectID] = object }
    if news.inserted.remove(object) == nil { news.deleted.insert(object) }
    news.unpropagated.append(object); schedule()
  }
  func update(_ object: NSManagedObject) { if !object.isUpdated { object.isUpdated = true; updated[object.objectID] = object }; touched(object) }
  func touched(_ object: NSManagedObject) { if !news.inserted.contains(object) { news.updated.insert(object) }; schedule() }
  func missing(_ object: NSManagedObject) { if !object.isInserted { object.values = [:] } }
  open func assign(_ object: Any, to store: NSPersistentStore) { (object as? NSManagedObject)?.objectID.persistentStore = store }
  open func obtainPermanentIDs(for objects: [NSManagedObject]) throws {
    if let parent { try parent.performAndWait { try parent.obtainPermanentIDs(for: objects.map { parent.object(with: $0.objectID) }) }; return }
    try persistentStoreCoordinator?.reserve(objects.map(\.objectID).filter(\.isTemporaryID))
  }

  private func schedule() {
    // A confined context belongs to whichever thread uses it, so no queue may touch it.
    guard !isScheduled, !isProcessing, concurrencyType != .confinementConcurrencyType else { return }
    isScheduled = true
    // Changes inside perform are announced when its block ends. This is for those made outside.
    queue.async { [weak self] in self?.processPendingChanges() }
  }
  /// Deletes what depends on deleted objects, and tells observers what changed.
  open func processPendingChanges() {
    isScheduled = false
    guard !isProcessing else { return }
    isProcessing = true; propagate(); registerUndo(); isProcessing = false
    guard !news.isEmpty else { return }
    let now = news; news = News()
    var information: [AnyHashable: Any] = [:]
    for (key, set) in [(NSInsertedObjectsKey, now.inserted), (NSUpdatedObjectsKey, now.updated), (NSDeletedObjectsKey, now.deleted), (NSRefreshedObjectsKey, now.refreshed.subtracting(now.updated))] where !set.isEmpty { information[key] = set }
    NotificationCenter.default.post(name: .NSManagedObjectContextObjectsDidChange, object: self, userInfo: information)
    for object in now.updated { object.forgetEvent() }
  }
  private func propagate() {
    while !news.unpropagated.isEmpty {
      let object = news.unpropagated.removeFirst()
      for (name, relationship) in object.entity.relationshipsByName where relationship.deleteRule != .noActionDeleteRule {
        let ids = object.objectIDs(forRelationshipNamed: name)
        if ids.isEmpty { continue }
        for id in ids {
          let other = self.object(with: id)
          if relationship.deleteRule == .cascadeDeleteRule { delete(other); continue }
          guard relationship.deleteRule == .nullifyDeleteRule, !other.isDeleted, let inverse = relationship.inverseRelationship else { continue }
          if var list = other.raw(inverse.name) as? IDList { list.remove(object.objectID); other.store(list, inverse.name) } else if other.raw(inverse.name) as? NSManagedObjectID === object.objectID { other.store(nil, inverse.name) }
        }
      }
    }
  }

  // MARK: From the store, or from the parent
  func snapshot(_ id: NSManagedObjectID) -> Snapshot? {
    guard let parent else { return persistentStoreCoordinator?.snapshot(id) }
    return parent.performAndWait {
      guard let object = try? parent.registry[id]?.object ?? parent.existingObject(with: id), !object.isDeleted else { return nil }
      return parent.copied(object)
    }
  }
  private func copied(_ object: NSManagedObject) -> Snapshot { object.load(); return Snapshot(version: object.version, values: object.values.filter { !($0.value is IDList) }) }
  func related(_ id: NSManagedObjectID, _ relationship: NSRelationshipDescription) -> [NSManagedObjectID] {
    guard let parent else { return persistentStoreCoordinator?.related(id, relationship) ?? [] }
    return parent.performAndWait { parent.object(with: id).objectIDs(forRelationshipNamed: relationship.name) }
  }
  private func stored(_ entity: NSEntityDescription, _ subentities: Bool, _ predicate: NSPredicate?) throws -> [(NSManagedObjectID, Snapshot)] {
    guard let parent else { return try persistentStoreCoordinator?.rows(entity, subentities, predicate) ?? [] }
    return try parent.performAndWait { try parent.matching(entity, subentities, predicate).map { ($0.objectID, parent.copied($0)) } }
  }

  // MARK: Fetching
  func resolve(_ request: _NSFetchRequestBase) throws -> NSEntityDescription {
    if let entity = request.entity { return persistentStoreCoordinator?.managedObjectModel.find(entity.name ?? "") ?? entity }
    guard let name = request.entityName, let entity = persistentStoreCoordinator?.managedObjectModel.find(name) else { fatalError("NSFetchRequest could not locate an NSEntityDescription for entity name '\(request.entityName ?? "nil")'") }
    return entity
  }
  /// In the order of the store, then new ones in the order they were made.
  private func matching(_ entity: NSEntityDescription, _ subentities: Bool, _ predicate: NSPredicate?) throws -> [NSManagedObject] {
    processPendingChanges()
    var found: [NSManagedObject] = [], seen = Set<NSManagedObjectID>()
    for (id, snapshot) in try stored(entity, subentities, predicate) {
      let object = object(with: id)
      guard !object.isDeleted, object.managedObjectContext != nil else { continue }
      if !object.isLoaded { object.take(snapshot) } else if !object.isUpdated, !object.isInserted, object.version != snapshot.version { object.take(snapshot); news.refreshed.insert(object); schedule() }
      seen.insert(id); found.append(object)
    }
    for object in updated.values.sorted(by: { ($0.objectID.key ?? 0) < ($1.objectID.key ?? 0) }) + inserted.values.sorted(by: { $0.serial < $1.serial }) where !seen.contains(object.objectID) {
      if subentities ? object.entity.isKindOf(entity: entity) : object.entity.name == entity.name { found.append(object) }
    }
    #if SIM_OBJC_RUNTIME
    let predicate = predicate?._withObjects(of: self)
    #endif
    if let predicate { found = found.filter { predicate.evaluate(with: $0) } }
    return found
  }
  func objects(_ request: _NSFetchRequestBase, paged: Bool = true) throws -> [NSManagedObject] {
    if !request.includesPendingChanges, hasChanges { return try fresh().objects(request, paged: paged).map { object(with: $0.objectID) } }
    var found = try matching(try resolve(request), request.includesSubentities, request.predicate)
    if let order = request.sortDescriptors, !order.isEmpty, request.propertiesToGroupBy == nil { found = Self.sorted(found, order) }
    if paged { found = Self.page(found, request) }
    if !request.returnsObjectsAsFaults { found.forEach { $0.load() } }
    return found
  }
  private static func page<Item>(_ items: [Item], _ request: _NSFetchRequestBase) -> [Item] { let rest = items.dropFirst(request.fetchOffset); return Array(request.fetchLimit > 0 ? rest.prefix(request.fetchLimit) : rest) }
  /// Sees what is saved, and nothing else.
  private func fresh() -> NSManagedObjectContext { let context = NSManagedObjectContext(concurrencyType: .confinementConcurrencyType); if let parent { context.parent = parent } else { context.persistentStoreCoordinator = persistentStoreCoordinator }; return context }
  /// Any kind of result, not yet of the type the request names.
  func results(_ request: _NSFetchRequestBase) throws -> [Any] {
    if request.resultType.contains(.dictionaryResultType) {
      let context = hasChanges ? fresh() : self
      return Self.page(context.rows(request, try context.resolve(request), try context.objects(request, paged: false)), request)
    }
    let objects = try objects(request)
    if request.resultType.contains(.countResultType) { return [NSNumber(value: objects.count)] }
    return request.resultType.contains(.managedObjectIDResultType) ? objects.map(\.objectID) : objects
  }
  open func fetch<T>(_ request: NSFetchRequest<T>) throws -> [T] {
    if let type = T.self as? NSManagedObject.Type { NSEntityDescription.remember(type) }
    return try results(request).map { item in
      if let item = item as? T { return item }
      if let row = item as? [String: Any], let item = (row as NSDictionary) as? T { return item }
      fatalError("The fetch request for \(request.entityName ?? "") gives \(type(of: item)), not \(T.self)")
    }
  }
  open func count(for request: _NSFetchRequestBase) throws -> Int { request.resultType.contains(.dictionaryResultType) ? try results(request).count : try objects(request).count }
  @discardableResult open func execute(_ request: NSPersistentStoreRequest) throws -> NSPersistentStoreResult {
    if let request = request as? any AsynchronousFetch { return request.start(self) }
    guard let coordinator = persistentStoreCoordinator else { throw failure(NSCoreDataError, "This context has no coordinator.") }
    if request is NSPersistentCloudKitContainerEventRequest { let none = NSPersistentCloudKitContainerEventResult(); none.result = [NSPersistentCloudKitContainer.Event](); return none }  // nothing is exchanged with iCloud
    if let request = request as? NSPersistentHistoryChangeRequest { return try coordinator.performAndWait { try coordinator.history(request) } }
    let context = fresh(); context.name = name; context.transactionAuthor = transactionAuthor
    return try coordinator.batch(request, context)
  }

  // MARK: Saving
  open func save() throws {
    processPendingChanges(); isSaving = true; defer { isSaving = false }
    guard hasChanges else { return }
    var asked = Set<NSManagedObject>()
    for _ in 0..<100 {
      let all = Array(inserted.values) + Array(updated.values) + Array(deleted.values), next = all.filter { asked.insert($0).inserted }
      if next.isEmpty { break }
      next.forEach { $0.willSave() }; processPendingChanges()
    }
    try validate()
    NotificationCenter.default.post(name: .NSManagedObjectContextWillSave, object: self)
    try askPolicy()
    let new = inserted.values.sorted { $0.serial < $1.serial }, changed = updated.values.filter { !$0.changedKeys.isEmpty }, gone = Array(deleted.values)
    for object in new + changed { object.derive() }
    if let parent { parent.performAndWait { parent.receive(new, changed, gone, from: self) } } else {
      guard let coordinator, !coordinator.persistentStores.isEmpty else { throw failure(NSCoreDataError, "This NSPersistentStoreCoordinator has no persistent stores. It cannot perform a save operation.") }
      let outcome = try coordinator.save(new, changed, gone, (mergePolicy as? NSMergePolicy ?? NSErrorMergePolicy).mergeType, self)
      for object in outcome.dropped { object.isDeleted = true; object.managedObjectContext = nil; inserted[object.objectID] = nil }
      for (object, snapshot) in outcome.replaced { object.take(snapshot) }
    }
    settle(new, changed, gone)
    let kept = new.filter { $0.managedObjectContext != nil }
    let ids: [String: Set<NSManagedObjectID>] = [NSInsertedObjectIDsKey: Set(kept.map(\.objectID)), NSUpdatedObjectIDsKey: Set(changed.map(\.objectID)), NSDeletedObjectIDsKey: Set(gone.map(\.objectID))]
    if parent == nil { coordinator?.announce(ids, from: self) }
    for child in children { if let child = child.context, child.automaticallyMergesChangesFromParent { child.perform { child.merge(ids) } } }
    NotificationCenter.default.post(name: .NSManagedObjectContextDidSave, object: self, userInfo: [NSInsertedObjectsKey: Set(kept), NSUpdatedObjectsKey: Set(changed), NSDeletedObjectsKey: Set(gone)])
    NotificationCenter.default.post(name: .NSManagedObjectContextDidSaveObjectIDs, object: self, userInfo: Dictionary(uniqueKeysWithValues: ids.map { ($0.key as AnyHashable, $0.value as Any) }))
    for object in kept + changed + gone { object.didSave() }
    for object in gone { registry[object.objectID] = nil; object.managedObjectContext = nil }
  }
  /// A policy that an app wrote gets to see the conflicts before anything is stored.
  private func askPolicy() throws {
    guard let policy = mergePolicy as? NSMergePolicy, type(of: policy) != NSMergePolicy.self, parent == nil, let coordinator else { return }
    let found = try coordinator.conflicts(Array(inserted.values), updated.values.filter { !$0.changedKeys.isEmpty }, Array(deleted.values), self); if found.isEmpty { return }
    let rows = found.compactMap { ($0 as? NSConstraintConflict).flatMap { conflict in conflict.databaseObject.map { ($0, conflict.conflictingObjects) } } }, before = rows.map { row, _ in row.load(); return row.values }
    try policy.resolve(mergeConflicts: found)
    // The object that is being saved wins over the row, so what the app gave the row has to be in it as well.
    for ((row, objects), old) in zip(rows, before) { for key in row.entity.attributesByName.keys where row.managedObjectContext === self && !row.same(row.values[key], old[key]) { for object in objects where object.isInserted { object.assign(row.values[key], key) } } }
    processPendingChanges()
  }
  private func validate() throws {
    var problems: [NSError] = []
    func add(_ work: () throws -> Void) { do { try work() } catch let error as NSError { problems += error.code == NSValidationMultipleErrorsError ? error.userInfo[NSDetailedErrorsKey] as? [NSError] ?? [error] : [error] } }
    for object in inserted.values { add { try object.validateForInsert() } }
    for object in updated.values where object.hasPersistentChangedValues { add { try object.validateForUpdate() } }
    for object in deleted.values { add { try object.validateForDelete() } }
    if problems.count == 1 { throw problems[0] }
    if !problems.isEmpty { throw failure(NSValidationMultipleErrorsError, "Multiple validation errors occurred.", [NSDetailedErrorsKey: problems]) }
  }
  private func settle(_ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject]) {
    for object in new + changed + gone { object.isInserted = false; object.isUpdated = false; object.changedKeys = []; object.eventKeys = []; object.committed = object.values }
    inserted = [:]; updated = [:]; deleted = [:]; news = News()
  }
  /// Takes over what a child context saved.
  private func receive(_ new: [NSManagedObject], _ changed: [NSManagedObject], _ gone: [NSManagedObject], from child: NSManagedObjectContext) {
    for theirs in new {
      let mine = theirs.entity.objectClass.init(entity: theirs.entity, insertInto: nil); mine.objectID = theirs.objectID; mine.values = theirs.values; mine.isLoaded = true; mine.isFetched = true
      if undoManager != nil { _ = journal.entry(mine, wasThere: false) }
      count += 1; mine.serial = count; mine.isInserted = true; mine.changedKeys = Set(theirs.values.keys); register(mine); inserted[mine.objectID] = mine; news.inserted.insert(mine)
    }
    for theirs in changed { let mine = object(with: theirs.objectID); mine.load(); for key in theirs.changedKeys { _ = mine.raw(key); mine.store(theirs.values[key], key) } }
    for theirs in gone { let mine = object(with: theirs.objectID); if !mine.isDeleted { mine.load(); if undoManager != nil { journal.removes(mine) }; mine.isDeleted = true; updated[mine.objectID] = nil; if mine.isInserted { inserted[mine.objectID] = nil } else { deleted[mine.objectID] = mine }; news.deleted.insert(mine) } }
    schedule()
  }

  // MARK: Going back
  open func rollback() {
    processPendingChanges()
    let all = Array(inserted.values) + Array(updated.values) + Array(deleted.values)
    for object in all {
      object.announce()
      if object.isInserted { registry[object.objectID] = nil; object.managedObjectContext = nil; news.deleted.insert(object) } else { news.refreshed.insert(object) }
      object.values = object.committed; object.isInserted = false; object.isUpdated = false; object.isDeleted = false; object.changedKeys = []; object.eventKeys = []
    }
    inserted = [:]; updated = [:]; deleted = [:]; news.updated = []; news.unpropagated = []; forgetUndo(); schedule()
    for object in all where object.managedObjectContext != nil { object.tellWatchers() }
  }
  open func reset() {
    forgetUndo()
    for object in registry.values.compactMap(\.object) { object.isLoaded = false; object.isFetched = false; object.values = [:]; object.changedKeys = []; object.isInserted = false; object.isUpdated = false; object.managedObjectContext = nil }
    registry = [:]; inserted = [:]; updated = [:]; deleted = [:]; news = News()
    NotificationCenter.default.post(name: .NSManagedObjectContextObjectsDidChange, object: self, userInfo: [NSInvalidatedAllObjectsKey: [NSManagedObjectID]()])
  }
  open func undo() { processPendingChanges(); undoManager?.undo() }
  open func redo() { processPendingChanges(); undoManager?.redo() }
  private func watchUndo(_ old: UndoManager?) {
    old?.removeAllActions(withTarget: self); journal = Journal(); if let checkpoint { NotificationCenter.default.removeObserver(checkpoint) }; checkpoint = nil
    // Whoever opens or closes a group, or undoes, wants what changed so far to count.
    if let undoManager { checkpoint = NotificationCenter.default.addObserver(forName: .NSUndoManagerCheckpoint, object: undoManager, queue: nil) { [weak self] _ in self?.processPendingChanges() } }
  }
  /// Before a value changes. Values set quietly while saving, such as a date of change, are no step of their own.
  func note(_ object: NSManagedObject, _ key: String, quietly: Bool) { if undoManager != nil, !object.isDeleted, !(quietly && isSaving) { journal.changes(object, key) } }
  private func registerUndo() {
    guard let undoManager, !journal.order.isEmpty else { return }
    let done = journal; journal = Journal()
    if undoManager.isUndoRegistrationEnabled { undoManager.registerUndo(withTarget: self) { $0.restore(done) } }
  }
  private func forgetUndo() { journal = Journal(); undoManager?.removeAllActions(withTarget: self) }
  private func restore(_ before: Journal) {
    var events: [(NSManagedObject, NSSnapshotEventType)] = []
    for entry in before.order {
      let object = entry.object, id = object.objectID, isThere = object.managedObjectContext === self && !object.isDeleted
      if isThere, !entry.wasThere {
        object.load(); journal.removes(object); object.isDeleted = true; object.isUpdated = false; updated[id] = nil; news.updated.remove(object)
        if object.isInserted { inserted[id] = nil } else { deleted[id] = object }
        if news.inserted.remove(object) == nil { news.deleted.insert(object) }
        events.append((object, .undoInsertion))
      } else if !isThere, entry.wasThere {
        _ = journal.entry(object, wasThere: false); object.isDeleted = false; object.isLoaded = true; object.isFetched = true; register(object)
        if deleted.removeValue(forKey: id) == nil {
          // It was new when it was deleted, or the store lost it since. A new row gets the old ID.
          object.isInserted = true; object.version = 0; object.changedKeys = Set(object.values.keys); inserted[id] = object
        }
        if news.deleted.remove(object) == nil { news.inserted.insert(object) }
        events.append((object, .undoDeletion))
      }
    }
    for entry in before.order where entry.wasThere {
      var changed = false
      for (key, value) in entry.values where !entry.object.same(entry.object.raw(key), value) { entry.object.store(value, key); changed = true }
      if changed, events.last?.0 !== entry.object { events.append((entry.object, .undoUpdate)) }
    }
    for (object, event) in events { object.awake(fromSnapshotEvents: event) }
    schedule(); processPendingChanges()
  }
  open func refresh(_ object: NSManagedObject, mergeChanges: Bool) {
    guard object.managedObjectContext === self, !object.isInserted, !object.isDeleted else { return }
    object.announce()
    if mergeChanges, object.isUpdated {
      let mine = object.changedKeys, values = object.values
      if let snapshot = snapshot(object.objectID) { object.take(snapshot) }
      for key in mine { _ = object.raw(key); object.values[key] = values[key] }
    } else {
      if object.isUpdated { object.isUpdated = false; updated[object.objectID] = nil; news.updated.remove(object) }
      object.empty()
    }
    news.refreshed.insert(object); schedule(); object.tellWatchers()
  }
  open func refreshAllObjects() { for object in registry.values.compactMap(\.object) { refresh(object, mergeChanges: true) } }

  // MARK: Merging
  open func mergeChanges(fromContextDidSave notification: Notification) { Self.mergeChanges(fromRemoteContextSave: notification.userInfo ?? [:], into: [self]) }
  open class func mergeChanges(fromRemoteContextSave changes: [AnyHashable: Any], into contexts: [NSManagedObjectContext]) {
    func ids(_ keys: String...) -> Set<NSManagedObjectID> {
      Set(keys.flatMap { key -> [NSManagedObjectID] in
        let items: [Any] = switch changes[key] { case let set as Set<NSManagedObject>: Array(set); case let set as Set<NSManagedObjectID>: Array(set); case let list as [Any]: list; case let set as NSSet: set.allObjects; default: [] }
        return items.compactMap { ($0 as? NSManagedObject)?.objectID ?? $0 as? NSManagedObjectID ?? ($0 as? URL).flatMap { contexts.first?.persistentStoreCoordinator?.managedObjectID(forURIRepresentation: $0) } }
      })
    }
    let all = [NSInsertedObjectIDsKey: ids(NSInsertedObjectsKey, NSInsertedObjectIDsKey), NSUpdatedObjectIDsKey: ids(NSUpdatedObjectsKey, NSUpdatedObjectIDsKey, NSRefreshedObjectsKey, NSRefreshedObjectIDsKey), NSDeletedObjectIDsKey: ids(NSDeletedObjectsKey, NSDeletedObjectIDsKey)]
    for context in contexts { context.performAndWait { context.merge(all.mapValues { ids in Set(ids.compactMap { context.local($0) }) }) } }
  }
  /// The same object as another coordinator's ID names.
  private func local(_ id: NSManagedObjectID) -> NSManagedObjectID? { guard let coordinator = persistentStoreCoordinator, !id.isTemporaryID else { return id }; return coordinator.managedObjectID(forURIRepresentation: id.uriRepresentation()) }
  func merge(_ ids: [String: Set<NSManagedObjectID>]) {
    for id in ids[NSInsertedObjectIDsKey] ?? [] where registry[id]?.object == nil { news.inserted.insert(object(with: id)) }
    for id in ids[NSUpdatedObjectIDsKey] ?? [] { if let object = registry[id]?.object { refresh(object, mergeChanges: true) } else { news.refreshed.insert(object(with: id)) } }
    for id in ids[NSDeletedObjectIDsKey] ?? [] {
      guard let object = registry[id]?.object else { continue }
      object.announce(); object.isDeleted = true; updated[id] = nil; deleted[id] = nil; registry[id] = nil; news.deleted.insert(object)
    }
    if !news.isEmpty { let gone = news.deleted; processPendingChanges(); for object in gone where registry[object.objectID] == nil && deleted[object.objectID] == nil { object.managedObjectContext = nil } }
    NotificationCenter.default.post(name: .NSManagedObjectContextDidMergeChangesObjectIDs, object: self, userInfo: Dictionary(uniqueKeysWithValues: ids.map { ($0.key as AnyHashable, $0.value as Any) }))
  }
}
extension NSManagedObjectContext {
  public static let willSaveObjectsNotification = Notification.Name.NSManagedObjectContextWillSave, didSaveObjectsNotification = Notification.Name.NSManagedObjectContextDidSave, didChangeObjectsNotification = Notification.Name.NSManagedObjectContextObjectsDidChange
  public static let didSaveObjectIDsNotification = Notification.Name.NSManagedObjectContextDidSaveObjectIDs, didMergeChangesObjectIDsNotification = Notification.Name.NSManagedObjectContextDidMergeChangesObjectIDs
  public enum NotificationKey: String, Sendable { case sourceContext = "managedObjectContext", queryGeneration = "newQueryGeneration", invalidatedAllObjects = "invalidatedAll", insertedObjects = "inserted", updatedObjects = "updated", deletedObjects = "deleted", refreshedObjects = "refreshed", invalidatedObjects = "invalidated"
    case insertedObjectIDs = "inserted_objectIDs", updatedObjectIDs = "updated_objectIDs", deletedObjectIDs = "deleted_objectIDs", refreshedObjectIDs = "refreshed_objectIDs", invalidatedObjectIDs = "invalidated_objectIDs" }
}

extension NSManagedObject {
  /// Computes the attributes that the model derives from others.
  func derive() {
    for case let (name, attribute as NSDerivedAttributeDescription) in entity.propertiesByName {
      let text = attribute.derivation
      func inner(_ function: String) -> String? { text.hasPrefix(function + ":(") && text.hasSuffix(")") ? String(text.dropFirst(function.count + 2).dropLast()) : nil }
      let value: Any?
      if let expression = attribute.derivationExpression { value = expression.expressionValue(with: self, context: nil) }
      else if text == "now()" { value = Date() }
      else if let key = inner("uppercase") { value = (self.value(forKeyPath: key) as? String)?.uppercased() } else if let key = inner("lowercase") { value = (self.value(forKeyPath: key) as? String)?.lowercased() }
      else if let key = inner("canonical") { value = (self.value(forKeyPath: key) as? String)?.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
      else { value = self.value(forKeyPath: text) }
      store(attribute.normalized(value), name, quietly: true)
    }
  }
}
