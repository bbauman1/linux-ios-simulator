import Foundation

public struct PersistentIdentifier: Hashable, Comparable, Identifiable, Codable, Sendable {
  public let storeIdentifier: String?, entityName: String
  let key: Int64
  public struct ID: Hashable, Codable, Sendable { let entity: String, key: Int64 }
  public var id: ID { ID(entity: entityName, key: key) }
  public static func == (a: Self, b: Self) -> Bool { a.key == b.key }  // a reference names the class it was declared with, and a model may be of a subclass
  public func hash(into hasher: inout Hasher) { hasher.combine(key) }
  public static func < (a: Self, b: Self) -> Bool { a.key < b.key }

  /// Keys grow with time and do not repeat between processes that share a store.
  private static let lock = NSLock()
  nonisolated(unsafe) private static var last: Int64 = 0
  static func nextKey() -> Int64 {
    lock.withLock { last = max(last + 1, Int64(max(0, Date().timeIntervalSinceReferenceDate) * 1_000_000) << 9 | Int64.random(in: 0..<512)); return last }
  }
}

public protocol PersistentModel: AnyObject, Observable, Hashable, Identifiable, SendableMetatype {
  init(backingData: ModelBacking)
  var persistentBackingData: ModelBacking { get set }
  static var schemaMetadata: [Schema.PropertyMetadata] { get }
  static var uniqueKeyPaths: [[AnyKeyPath]] { get }
  /// Tells observers that a property changed, by its name.
  func notifyChange(of name: String)
}
extension PersistentModel {
  public var persistentModelID: PersistentIdentifier { persistentBackingData.id }
  public var id: PersistentIdentifier { persistentBackingData.id }
  public var modelContext: ModelContext? { persistentBackingData.context }
  public var hasChanges: Bool { persistentBackingData.context?.isPending(persistentBackingData.id) ?? false }
  public var isDeleted: Bool { persistentBackingData.isDeleted }
  public static func == (a: Self, b: Self) -> Bool { a === b || a.persistentModelID == b.persistentModelID }
  public func hash(into hasher: inout Hasher) { hasher.combine(persistentModelID) }
}

/// The values of one model object.
public final class ModelBacking: @unchecked Sendable {
  enum Link {
    case object(any PersistentModel), id(PersistentIdentifier)
    var id: PersistentIdentifier { switch self { case .object(let model): model.persistentModelID; case .id(let id): id } }
  }
  enum Entry { case raw(Column), value(Any), links([Link]) }

  let entity: EntityInfo
  var values: [String: Entry] = [:]
  private(set) weak var owner: (any PersistentModel)?
  private var isSettled = false
  /// A model of a subclass has backing for each class at first. The most derived one takes over, and the others pass everything on.
  private var next: ModelBacking?
  private var last: ModelBacking { var it = self; while let next = it.next { it = next }; return it }
  /// Since the last save, for the history
  var changedNames: Set<String> = []
  var context: ModelContext?, id: PersistentIdentifier, isDeleted = false

  public init(for type: any PersistentModel.Type) {
    entity = EntityInfo.of(type); id = PersistentIdentifier(storeIdentifier: nil, entityName: entity.name, key: PersistentIdentifier.nextKey())
  }
  init(entity: EntityInfo, id: PersistentIdentifier, context: ModelContext, row: [String: Column]) {
    self.entity = entity; self.id = id; self.context = context; isSettled = true; values = Self.entries(entity, row, id)
  }

  static func entries(_ entity: EntityInfo, _ row: [String: Column], _ id: PersistentIdentifier) -> [String: Entry] {
    var result: [String: Entry] = [:]
    for property in entity.properties {
      guard let column = row[property.name] else { continue }
      guard let target = property.target else { result[property.name] = .raw(column); continue }
      let keys: [Int64] = switch column { case .int(let key): [key]; case .blob(let data): (try? PropertyListDecoder().decode([Int64].self, from: data)) ?? []; default: [] }
      result[property.name] = .links(keys.map { .id(PersistentIdentifier(storeIdentifier: id.storeIdentifier, entityName: EntityInfo.name(target), key: $0)) })
    }
    return result
  }

  // MARK: For the code that @Model writes
  public func joined(_ base: ModelBacking) -> ModelBacking {
    guard base !== self, base.next == nil else { return self }
    values.merge(base.values) { mine, _ in mine }; changedNames.formUnion(base.changedNames); base.next = self; base.values = [:]; return self
  }
  private func real(_ model: any PersistentModel) -> ModelBacking { if next == nil, entity.type != type(of: model) { _ = model.persistentBackingData }; return last }
  public func initialize<V>(_ name: String, to value: V) { let property = entity.byName[name]!; values[name] = property.target == nil ? .value(value) : .links(property.split(value).map { .object($0) }) }
  public func value<V>(_ name: String, of model: any PersistentModel) -> V {
    let real = real(model); if real !== self { return real.value(name, of: model) }
    settle(model)
    let property = entity.byName[name]!
    if property.target != nil {
      guard let value = property.build(models(property)) else { fatalError("\(entity.name).\(name) is not optional, but the model that it refers to is gone.") }
      return value as! V
    }
    switch values[name] {
    case .value(let value): return value as! V
    case .raw(let column): if let value = property.decode(column) { values[name] = .value(value); return value as! V }
    default: if let column = property.defaultColumn, let value = property.decode(column) { return value as! V }
    }
    fatalError("\(entity.name).\(name) has no value of type \(V.self) in the store. Give the property a default value, or migrate the store.")
  }
  public func setValue<V>(_ name: String, of model: any PersistentModel, to value: V) {
    let real = real(model); if real !== self { real.setValue(name, of: model, to: value); return }
    settle(model)
    let property = entity.byName[name]!
    if property.target == nil { context?.willChange(model, .value(name, values[name])); values[name] = .value(value) } else { replace(property, with: property.split(value), model) }
    context?.noteChange(model)
  }

  // MARK: Relationships
  /// Learns which object these values belong to, and links the other ends of relationships that were set in init.
  func settle(_ model: any PersistentModel) {
    if owner == nil { owner = model }
    guard !isSettled else { return }
    isSettled = true
    for property in entity.properties { if let inverse = property.inverse { for other in models(property) { other.persistentBackingData.link(inverse, model, other) } } }
  }
  func links(_ property: PropertyInfo) -> [Link] {
    if case .links(let links) = values[property.name] { return links }
    guard property.isDerived, let context, let target = property.target else { return [] }
    let links = context.children(of: id, target, property.inverse!.name).map(Link.id); values[property.name] = .links(links); return links
  }
  func models(_ property: PropertyInfo) -> [any PersistentModel] {
    links(property).compactMap { link in
      switch link {
      case .object(let model): model.isDeleted ? nil : model
      case .id(let id): context?.existing(id, property.target!)
      }
    }
  }
  private func replace(_ property: PropertyInfo, with new: [any PersistentModel], _ model: any PersistentModel) {
    let old = models(property)
    var seen = Set<PersistentIdentifier>(); let new = new.filter { !property.isMany || seen.insert($0.persistentModelID).inserted }
    context?.willChange(model, .value(property.name, values[property.name])); values[property.name] = .links(new.map { .object($0) })
    if let inverse = property.inverse {
      for other in old where !new.contains(where: { $0 === other }) { other.persistentBackingData.unlink(inverse, model, other) }
      for other in new where !old.contains(where: { $0 === other }) { other.persistentBackingData.link(inverse, model, other) }
    }
    // Whatever a model of a context refers to belongs to that context too.
    if let context { for other in new { context.insert(any: other) } } else if let context = new.lazy.compactMap(\.modelContext).first { context.insert(any: model) }
  }
  private func link(_ property: PropertyInfo, _ other: any PersistentModel, _ model: any PersistentModel) {
    settle(model); let current = models(property)
    guard !current.contains(where: { $0 === other }) else { return }
    context?.willChange(model, .value(property.name, values[property.name]))
    if property.isMany { values[property.name] = .links(links(property) + [.object(other)]) } else {
      values[property.name] = .links([.object(other)])
      if let inverse = property.inverse { for old in current { old.persistentBackingData.unlink(inverse, model, old) } }
    }
    changed(property, model)
  }
  func unlink(_ property: PropertyInfo, _ other: any PersistentModel, _ model: any PersistentModel) {
    let current = links(property), rest = current.filter { $0.id != other.persistentModelID }
    guard rest.count != current.count else { return }
    context?.willChange(model, .value(property.name, values[property.name])); values[property.name] = .links(rest); changed(property, model)
  }
  private func changed(_ property: PropertyInfo, _ model: any PersistentModel) { context?.noteChange(model); model.notifyChange(of: property.name) }

  // MARK: Rows
  func column(_ property: PropertyInfo) -> Column {
    if property.target != nil {
      let keys = links(property).filter { if case .object(let model) = $0 { !model.isDeleted } else { true } }.map(\.id.key)
      if !property.isMany { return keys.first.map { .int($0) } ?? .null }
      let encoder = PropertyListEncoder(); encoder.outputFormat = .binary; return .blob(try! encoder.encode(keys))
    }
    switch values[property.name] {
    case .value(let value): return property.encode(value)
    case .raw(let column): return column
    default: return property.defaultColumn ?? .null
    }
  }
  var row: [String: Column] { Dictionary(uniqueKeysWithValues: entity.properties.filter(\.isColumn).map { ($0.name, column($0)) }) }
  /// Takes values that somebody else saved.
  func refresh(_ row: [String: Column], _ model: any PersistentModel) {
    let new = Self.entries(entity, row, id)
    for property in entity.properties {
      if property.isDerived { if values.removeValue(forKey: property.name) != nil { model.notifyChange(of: property.name) }; continue }
      guard let column = row[property.name], column != self.column(property) else { continue }
      values[property.name] = new[property.name]; model.notifyChange(of: property.name)
    }
  }
  /// After a save, objects refer to each other by identifier, so that they can be freed.
  func collapse() { changedNames = []; for (name, entry) in values { if case .links(let links) = entry { values[name] = .links(links.map { .id($0.id) }) } } }
}
