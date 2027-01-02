import Foundation
import FoundationAdditions

public struct FetchDescriptor<T: PersistentModel> {
  public var predicate: Predicate<T>?, sortBy: [SortDescriptor<T>], fetchLimit: Int?, fetchOffset: Int?, includePendingChanges = true
  public var propertiesToFetch: [PartialKeyPath<T>] = [], relationshipKeyPathsForPrefetching: [PartialKeyPath<T>] = []
  public init(predicate: Predicate<T>? = nil, sortBy: [SortDescriptor<T>] = []) { self.predicate = predicate; self.sortBy = sortBy }
}
public struct FetchResultsCollection<Element>: RandomAccessCollection { let items: [Element]; public var startIndex: Int { 0 }; public var endIndex: Int { items.count }; public subscript(position: Int) -> Element { items[position] } }

/// Views that show the result of a query watch this.
public final class _ChangeCounter: Observable, @unchecked Sendable {
  private let registrar = ObservationRegistrar(), lock = NSLock()
  private var count = 0
  public var value: Int { registrar.access(self, keyPath: \.value); return lock.withLock { count } }
  func increase() { registrar.withMutation(of: self, keyPath: \.value) { lock.withLock { count += 1 } } }
}

public final class ModelContext: Equatable, CustomDebugStringConvertible {
  public static let willSave = Notification.Name("ModelContextWillSave"), didSave = Notification.Name("ModelContextDidSave")
  public enum NotificationKey: String, Sendable { case queryGeneration, invalidatedAllIdentifiers, insertedIdentifiers, updatedIdentifiers, deletedIdentifiers }

  public let container: ModelContainer
  public var autosaveEnabled = false { didSet { if autosaveEnabled { scheduleSave() } } }
  public var undoManager: UndoManager?, author: String?
  public let _changes = _ChangeCounter()
  /// The main context hears of other contexts' changes on the main queue. Others take them in when they fetch.
  var followsMain = false

  private struct Weak { weak var model: (any PersistentModel)? }
  private var registered: [PersistentIdentifier: Weak] = [:], limit = 256
  private var inserted: [PersistentIdentifier: any PersistentModel] = [:], changed: [PersistentIdentifier: any PersistentModel] = [:], deleted: [PersistentIdentifier: any PersistentModel] = [:]
  private var isSaveScheduled = false, isSaving = false
  private let staleLock = NSLock()
  private var stale: Set<PersistentIdentifier> = []

  public init(_ container: ModelContainer) { self.container = container; for store in container.allStores { store.listen(self) } }
  public static func == (a: ModelContext, b: ModelContext) -> Bool { a === b }
  public var debugDescription: String { "ModelContext(\(inserted.count) inserted, \(changed.count) changed, \(deleted.count) deleted)" }

  // MARK: Changes
  public var hasChanges: Bool { !(inserted.isEmpty && changed.isEmpty && deleted.isEmpty) }
  public var insertedModelsArray: [any PersistentModel] { ordered(inserted) }
  public var changedModelsArray: [any PersistentModel] { ordered(changed) }
  public var deletedModelsArray: [any PersistentModel] { ordered(deleted) }
  private func ordered(_ models: [PersistentIdentifier: any PersistentModel]) -> [any PersistentModel] { models.sorted { $0.key < $1.key }.map(\.value) }
  func isPending(_ id: PersistentIdentifier) -> Bool { inserted[id] != nil || changed[id] != nil || deleted[id] != nil }

  private func touched() { _changes.increase(); if autosaveEnabled { scheduleSave() } }
  private func scheduleSave() {
    guard followsMain || Thread.isMainThread, !isSaveScheduled, hasChanges else { return }
    isSaveScheduled = true; nonisolated(unsafe) let context = self
    DispatchQueue.main.async { context.isSaveScheduled = false; if context.autosaveEnabled { do { try context.save() } catch { FileHandle.standardError.write(Data("SwiftData could not save: \(error)\n".utf8)) } } }
  }
  func noteChange(_ model: any PersistentModel) {
    let id = model.persistentModelID
    if inserted[id] == nil, deleted[id] == nil { changed[id] = model }
    touched()
  }
  private func register(_ model: any PersistentModel) {
    registered[model.persistentModelID] = Weak(model: model)
    if registered.count > limit { registered = registered.filter { $0.value.model != nil }; limit = max(256, registered.count * 2) }
  }

  public func insert<T: PersistentModel>(_ model: T) { insert(any: model) }
  func insert(any model: any PersistentModel) {
    let backing = model.persistentBackingData
    if let context = backing.context {
      precondition(context === self, "\(backing.entity.name) already belongs to another ModelContext.")
      if deleted[backing.id] != nil { willChange(model, .belongs(false)); deleted[backing.id] = nil; backing.isDeleted = false; changed[backing.id] = model; touched() }
      return
    }
    let store = container.store(backing.entity.name)
    willChange(model, .belongs(false)); backing.context = self; backing.isDeleted = false; backing.id = PersistentIdentifier(storeIdentifier: store.identifier, entityName: backing.id.entityName, key: backing.id.key)
    inserted[backing.id] = model; register(model); backing.settle(model)
    for property in backing.entity.properties where property.target != nil { for other in backing.models(property) { insert(any: other) } }
    touched()
  }

  public func delete<T: PersistentModel>(_ model: T) { delete(any: model) }
  private func delete(any model: any PersistentModel) {
    let backing = model.persistentBackingData, id = backing.id
    guard backing.context === self, !backing.isDeleted else { return }
    willChange(model, .belongs(true)); backing.isDeleted = true
    let related = backing.entity.properties.filter { $0.target != nil }.map { ($0, backing.models($0)) }
    if inserted.removeValue(forKey: id) == nil { changed[id] = nil; deleted[id] = model } else { registered[id] = nil }
    for (property, others) in related {
      switch property.relationship!.deleteRule {
      case .cascade: for other in others { delete(any: other) }
      case .nullify: if let inverse = property.inverse { for other in others { other.persistentBackingData.unlink(inverse, model, other) } }
      case .noAction, .deny: break
      }
    }
    touched()
  }
  /// For undo: only this object, because everything that changed with it has a step of its own.
  func setBelongs(_ model: any PersistentModel, _ belongs: Bool) {
    let backing = model.persistentBackingData, id = backing.id
    if belongs {
      backing.context = self; backing.isDeleted = false
      if deleted.removeValue(forKey: id) != nil { changed[id] = model } else { inserted[id] = model }
      register(model)
    } else if inserted.removeValue(forKey: id) != nil { backing.context = nil; registered[id] = nil } else { backing.isDeleted = true; changed[id] = nil; deleted[id] = model }
    touched()
  }
  public func delete<T: PersistentModel>(model: T.Type, where predicate: Predicate<T>? = nil, includeSubclasses: Bool = true) throws { for item in try fetch(FetchDescriptor(predicate: predicate)) where includeSubclasses || type(of: item) == T.self { delete(item) } }

  public func rollback() {
    forgetUndo()
    for model in inserted.values { model.persistentBackingData.context = nil; registered[model.persistentModelID] = nil }
    let others = Array(changed.values) + Array(deleted.values); inserted = [:]; changed = [:]; deleted = [:]
    for model in others {
      let backing = model.persistentBackingData; backing.isDeleted = false; backing.changedNames = []
      if let row = try? container.store(backing.entity.name).rows(backing.entity, key: backing.id.key).first?.row { backing.refresh(row, model) }
    }
    _changes.increase()
  }
  public func processPendingChanges() {}
  public func transaction(block: () throws -> Void) throws { try block(); try save() }

  // MARK: Saving
  public func save() throws {
    guard hasChanges, !isSaving else { return }
    isSaving = true; defer { isSaving = false }
    NotificationCenter.default.post(name: Self.willSave, object: self)
    let new = insertedModelsArray, updated = changedModelsArray, gone = deletedModelsArray
    for model in gone {
      let backing = model.persistentBackingData
      for property in backing.entity.properties where property.relationship?.deleteRule == .deny && !backing.models(property).isEmpty { throw SwiftDataError.modelValidationFailure }
    }
    for model in new + updated + gone where !container.allowsSave(model.persistentModelID.entityName) { throw CocoaError(.fileWriteNoPermission, userInfo: [NSLocalizedDescriptionKey: "The store of \(model.persistentModelID.entityName) is read-only."]) }
    var adopted: [(model: any PersistentModel, old: PersistentIdentifier)] = [], replaced: Set<PersistentIdentifier> = []
    func write(_ store: Store) throws {
      func mine(_ models: [any PersistentModel]) -> [ModelBacking] { models.map(\.persistentBackingData).filter { container.store($0.entity.name) === store } }
      for backing in mine(gone) { try store.remove(backing.entity.name, backing.id.key) }
      // A new model with the unique values of a saved one takes its place.
      for model in new where container.store(model.persistentModelID.entityName) === store {
        let backing = model.persistentBackingData
        for names in backing.entity.unique {
          let values = names.map { ($0, backing.column(backing.entity.byName[$0]!)) }
          guard !values.contains(where: { $0.1 == .null }), let key = try store.keys(backing.entity.name, where: values).first(where: { $0 != backing.id.key }) else { continue }
          adopted.append((model, backing.id)); backing.id = PersistentIdentifier(storeIdentifier: store.identifier, entityName: backing.id.entityName, key: key)
          // Relationships that the new model leaves empty stay as they were.
          if let row = try store.rows(backing.entity, key: key).first?.row {
            let old = ModelBacking.entries(backing.entity, row, backing.id)
            for property in backing.entity.properties where property.target != nil && property.isColumn && backing.links(property).isEmpty { backing.values[property.name] = old[property.name] }
          }
        }
        try store.write(backing.entity, backing.id.key, backing.row)
      }
      var again = Set(adopted.map(\.model.persistentModelID))
      // Again, because rows can refer to a model that got its final identifier later.
      for backing in mine(adopted.isEmpty ? updated : new + updated) {
        for names in backing.entity.unique {
          let values = names.map { ($0, backing.column(backing.entity.byName[$0]!)) }
          guard !values.contains(where: { $0.1 == .null }) else { continue }
          for key in try store.keys(backing.entity.name, where: values) where key != backing.id.key { try store.remove(backing.entity.name, key); replaced.insert(PersistentIdentifier(storeIdentifier: store.identifier, entityName: backing.entity.name, key: key)) }
        }
        try store.write(backing.entity, backing.id.key, backing.row)
      }
      let fresh = mine(new).map { again.contains($0.id) ? HistoryEntry(id: $0.id, kind: 1, names: Set($0.values.keys)) : .inserted($0.id) }
      again.formUnion(new.map(\.persistentModelID)); let old = mine(gone).filter { !again.contains($0.id) }.map(HistoryEntry.deleted), lost = replaced.filter { $0.storeIdentifier == store.identifier }.map { HistoryEntry(id: $0, kind: 2) }
      try store.record(fresh + mine(updated).map(HistoryEntry.updated) + old + lost, author: author)
    }
    do { for store in container.allStores { try store.transaction { try write(store) } } } catch { for item in adopted.reversed() { item.model.persistentBackingData.id = item.old }; throw error }

    var refreshed: [any PersistentModel] = []
    for item in adopted { registered[item.old] = nil; if let other = registered[item.model.persistentModelID]?.model, other !== item.model { refreshed.append(other) } else { register(item.model) } }
    inserted = [:]; changed = [:]; deleted = [:]
    for model in new + updated { model.persistentBackingData.collapse() }
    for model in gone { registered[model.persistentModelID] = nil }
    for model in refreshed { let backing = model.persistentBackingData; if let row = try? container.store(backing.entity.name).rows(backing.entity, key: backing.id.key).first?.row { backing.refresh(row, model) } }
    let ids = (new + updated + gone).map(\.persistentModelID)
    for store in container.allStores { store.announce(Set(ids).union(replaced), from: self) }
    let info: [String: Any] = [NotificationKey.insertedIdentifiers.rawValue: new.map(\.persistentModelID), NotificationKey.updatedIdentifiers.rawValue: updated.map(\.persistentModelID), NotificationKey.deletedIdentifiers.rawValue: gone.map(\.persistentModelID)]
    NotificationCenter.default.post(name: Self.didSave, object: self, userInfo: info)
    // Apps that share a store with a widget listen for Core Data's name.
    for store in container.allStores where !store.isInMemory { NotificationCenter.default.post(name: Notification.Name("NSPersistentStoreRemoteChangeNotification"), object: nil, userInfo: ["NSStoreUUID": store.identifier, "storeURL": URL(fileURLWithPath: store.path)]) }
    if !adopted.isEmpty || !replaced.isEmpty { _changes.increase() }
  }

  /// Called on the thread of the context that saved.
  func othersSaved(_ ids: Set<PersistentIdentifier>) {
    staleLock.withLock { stale.formUnion(ids) }
    if followsMain { nonisolated(unsafe) let context = self; DispatchQueue.main.async { context.takeIn(); context._changes.increase() } }
  }
  private func takeIn() {
    let ids = staleLock.withLock { defer { stale = [] }; return stale }
    guard !ids.isEmpty else { return }
    let entities = Set(ids.map(\.entityName))
    for (id, item) in registered {
      guard let model = item.model, !isPending(id) else { continue }
      let backing = model.persistentBackingData
      let lists = backing.entity.properties.contains { $0.isDerived && !container.family($0.target!).allSatisfy { !entities.contains($0.name) } }
      guard ids.contains(id) || lists else { continue }
      if let row = try? container.store(id.entityName).rows(backing.entity, key: id.key).first?.row { backing.refresh(row, model) } else { backing.isDeleted = true; registered[id] = nil }
    }
  }

  // MARK: Reading
  private func object(_ entity: EntityInfo, _ id: PersistentIdentifier, _ row: [String: Column]) -> any PersistentModel {
    if let model = registered[id]?.model { if !isPending(id) { model.persistentBackingData.refreshIfChanged(row, model) }; return model }
    let model = entity.type.init(backingData: ModelBacking(entity: entity, id: id, context: self, row: row)); model.persistentBackingData.settle(model); register(model); return model
  }
  func existing(_ id: PersistentIdentifier, _ type: any PersistentModel.Type) -> (any PersistentModel)? {
    if let model = registered[id]?.model { return model.isDeleted ? nil : model }
    if deleted[id] != nil { return nil }
    for entity in container.family(type) {
      let store = container.store(entity.name); guard let row = try? store.rows(entity, key: id.key).first?.row else { continue }
      return object(entity, PersistentIdentifier(storeIdentifier: store.identifier, entityName: entity.name, key: id.key), row)
    }
    return nil
  }
  func children(of id: PersistentIdentifier, _ type: any PersistentModel.Type, _ name: String) -> [PersistentIdentifier] {
    let found = container.family(type).flatMap { entity in
      let store = container.store(entity.name)
      return ((try? store.keys(entity.name, where: [(name, .int(id.key))])) ?? []).map { PersistentIdentifier(storeIdentifier: store.identifier, entityName: entity.name, key: $0) }
    }
    return found.sorted()
  }

  public func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> [T] {
    takeIn()
    var models: [T] = []
    for entity in container.family(T.self) { let store = container.store(entity.name); for (key, row) in try store.rows(entity) {
      let id = PersistentIdentifier(storeIdentifier: store.identifier, entityName: entity.name, key: key)
      if deleted[id] != nil { continue }
      let model = object(entity, id, row) as! T
      if try descriptor.predicate?.evaluate(model) ?? true { models.append(model) }
    } }
    if descriptor.includePendingChanges { for model in insertedModelsArray { if let model = model as? T, try descriptor.predicate?.evaluate(model) ?? true { models.append(model) } } }
    if !descriptor.sortBy.isEmpty {
      let order = descriptor.sortBy
      models.sort { a, b in for item in order { switch item.compare(a, b) { case .orderedAscending: return true; case .orderedDescending: return false; case .orderedSame: continue } }; return a.persistentModelID < b.persistentModelID }
    }
    if let offset = descriptor.fetchOffset { models.removeFirst(min(max(0, offset), models.count)) }
    if let limit = descriptor.fetchLimit, limit > 0, models.count > limit { models.removeSubrange(limit...) }
    return models
  }
  public func fetch<T: PersistentModel>(_ descriptor: FetchDescriptor<T>, batchSize: Int) throws -> FetchResultsCollection<T> { FetchResultsCollection(items: try fetch(descriptor)) }
  public func fetchCount<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> Int { try fetch(descriptor).count }
  public func fetchIdentifiers<T: PersistentModel>(_ descriptor: FetchDescriptor<T>) throws -> [PersistentIdentifier] { try fetch(descriptor).map(\.persistentModelID) }
  public func fetchIdentifiers<T: PersistentModel>(_ descriptor: FetchDescriptor<T>, batchSize: Int) throws -> FetchResultsCollection<PersistentIdentifier> { FetchResultsCollection(items: try fetchIdentifiers(descriptor)) }
  public func enumerate<T: PersistentModel>(_ descriptor: FetchDescriptor<T>, batchSize: Int = 5000, allowEscapingMutations: Bool = false, block: (T) throws -> Void) throws { for model in try fetch(descriptor) { try block(model) } }

  public func registeredModel<T: PersistentModel>(for id: PersistentIdentifier) -> T? { registered[id]?.model as? T }
  /// The model with this identifier. If the store has none, the result is an object without saved values, as on Apple's systems.
  public func model(for id: PersistentIdentifier) -> any PersistentModel {
    guard let entity = container.schema.models.first(where: { $0.name == id.entityName }) else { fatalError("\(id.entityName) is not in the schema of this ModelContainer.") }
    return existing(id, entity.type) ?? registered[id]?.model ?? entity.type.init(backingData: ModelBacking(entity: entity, id: id, context: self, row: [:]))
  }
}
@available(*, unavailable) extension ModelContext: Sendable {}

extension ModelBacking {
  /// Like refresh, but lists that are loaded stay as they are.
  func refreshIfChanged(_ row: [String: Column], _ model: any PersistentModel) {
    guard entity.properties.contains(where: { $0.isColumn && row[$0.name] != column($0) }) else { return }
    refresh(row, model)
  }
}
