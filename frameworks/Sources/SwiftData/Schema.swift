import Foundation

public final class Schema: @unchecked Sendable, Hashable, CustomDebugStringConvertible {
  public struct Version: Hashable, Codable, Comparable, Sendable, CustomStringConvertible {
    public let major: Int, minor: Int, patch: Int
    public init(_ major: Int, _ minor: Int, _ patch: Int) { self.major = major; self.minor = minor; self.patch = patch }
    public static func < (a: Self, b: Self) -> Bool { (a.major, a.minor, a.patch) < (b.major, b.minor, b.patch) }
    public var description: String { "\(major).\(minor).\(patch)" }
  }
  public let version: Version
  let models: [EntityInfo]
  public var entities: [Entity] { models.map(Entity.init) }
  public var entitiesByName: [String: Entity] { Dictionary(uniqueKeysWithValues: entities.map { ($0.name, $0) }) }
  /// Models that these have relationships with are part of the schema too.
  public init(_ types: [any PersistentModel.Type], version: Version = Version(1, 0, 0)) {
    var found: [EntityInfo] = [], waiting = types.map(EntityInfo.of)
    while !waiting.isEmpty {
      let next = waiting.removeFirst()
      if found.contains(where: { $0 === next }) { continue }
      precondition(!found.contains { $0.name == next.name }, "Two models in one schema are called \(next.name).")
      found.append(next); if let base = next.base { waiting.append(base) }; waiting += next.properties.compactMap { $0.target.map(EntityInfo.of) }
    }
    models = found; self.version = version
  }
  public convenience init(_ types: any PersistentModel.Type..., version: Version = Version(1, 0, 0)) { self.init(types, version: version) }
  public convenience init(versionedSchema: any VersionedSchema.Type) { self.init(versionedSchema.models, version: versionedSchema.versionIdentifier) }
  public static func == (a: Schema, b: Schema) -> Bool { a.version == b.version && Set(a.models.map(ObjectIdentifier.init)) == Set(b.models.map(ObjectIdentifier.init)) }
  public func hash(into hasher: inout Hasher) { hasher.combine(version); hasher.combine(models.count) }
  public var debugDescription: String { "Schema(\(models.map(\.name).joined(separator: ", ")), version \(version))" }
  public static func entityName(for type: any PersistentModel.Type) -> String { EntityInfo.name(type) }
  public func entity<T: PersistentModel>(for type: T.Type) -> Entity? { models.first { $0.type == type }.map(Entity.init) }

  public struct Entity: Hashable, Sendable {
    let info: EntityInfo
    init(_ info: EntityInfo) { self.info = info }
    public var name: String { info.name }
    public var attributes: Set<Attribute> { Set(info.properties.filter { $0.target == nil }.map(\.attribute)) }
    public var attributesByName: [String: Attribute] { Dictionary(uniqueKeysWithValues: attributes.map { ($0.name, $0) }) }
    public var relationships: Set<Relationship> { Set(info.properties.compactMap(\.describedRelationship)) }
    public var relationshipsByName: [String: Relationship] { Dictionary(uniqueKeysWithValues: relationships.map { ($0.name, $0) }) }
    public var uniquenessConstraints: [[String]] { info.unique }
    public var superentity: Entity? { info.base.map(Entity.init) }
    public var superentityName: String? { info.base?.name }
    public static func == (a: Entity, b: Entity) -> Bool { a.info === b.info }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(info)) }
  }

  public struct Attribute: Hashable, @unchecked Sendable {
    public struct Option: Hashable, Sendable {
      let name: String
      public static let unique = Option(name: "unique"), externalStorage = Option(name: "externalStorage"), spotlight = Option(name: "spotlight"), ephemeral = Option(name: "ephemeral")
      public static let preserveValueOnDeletion = Option(name: "preserveValueOnDeletion"), allowsCloudEncryption = Option(name: "allowsCloudEncryption")
      public static func transformable(by transformer: String) -> Option { Option(name: "transformable:" + transformer) }
    }
    public internal(set) var name = "", options: [Option], originalName: String?, hashModifier: String?, valueType: Any.Type = Any.self, defaultValue: Any?
    public var isUnique: Bool { options.contains(.unique) }
    public init(_ options: Option..., originalName: String? = nil, hashModifier: String? = nil) { self.options = options; self.originalName = originalName; self.hashModifier = hashModifier }
    public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.options == b.options && a.originalName == b.originalName && a.valueType == b.valueType }
    public func hash(into hasher: inout Hasher) { hasher.combine(name) }
  }

  public struct Relationship: Hashable, @unchecked Sendable {
    public struct Option: Hashable, Sendable { let name: String; public static let unique = Option(name: "unique") }
    public enum DeleteRule: String, Codable, Hashable, Sendable { case noAction, nullify, cascade, deny }
    public internal(set) var name = "", options: [Option], deleteRule: DeleteRule, minimumModelCount: Int?, maximumModelCount: Int?, originalName: String?, inverseKeyPath: AnyKeyPath?, hashModifier: String?
    public internal(set) var destination = "", inverseName: String?, isToOneRelationship = false
    public init(_ options: Option..., deleteRule: DeleteRule = .nullify, minimumModelCount: Int? = 0, maximumModelCount: Int? = 0, originalName: String? = nil, inverse: AnyKeyPath? = nil, hashModifier: String? = nil) {
      self.options = options; self.deleteRule = deleteRule; self.minimumModelCount = minimumModelCount; self.maximumModelCount = maximumModelCount
      self.originalName = originalName; inverseKeyPath = inverse; self.hashModifier = hashModifier
    }
    public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.destination == b.destination && a.deleteRule == b.deleteRule }
    public func hash(into hasher: inout Hasher) { hasher.combine(name) }
  }

  /// One stored property of a model, as @Model writes it down.
  public struct PropertyMetadata {
    let info: PropertyInfo
    public init<M: PersistentModel, V>(name: String, keypath: KeyPath<M, V>, defaultValue: @autoclosure () -> V? = nil, metadata: Any? = nil) {
      info = PropertyInfo(name: name, path: keypath, type: V.self, metadata: metadata)
      if info.target == nil, let value = defaultValue() { info.defaultColumn = info.encode(value) }
    }
  }
}

// MARK: Values and columns


protocol AnyOptional { static var wrapped: Any.Type { get }; static func wrap(_ value: Any?) -> Any; var unwrapped: Any? { get } }
extension Optional: AnyOptional {
  static var wrapped: Any.Type { Wrapped.self }
  static func wrap(_ value: Any?) -> Any { value.map { $0 as! Wrapped } as Any }
  var unwrapped: Any? { self }
}
protocol ManyModels { static var target: any PersistentModel.Type { get }; static func build(_ models: [any PersistentModel]) -> Any; var models: [any PersistentModel] { get } }
extension Array: ManyModels where Element: PersistentModel {
  static var target: any PersistentModel.Type { Element.self }
  static func build(_ models: [any PersistentModel]) -> Any { models.map { $0 as! Element } }
  var models: [any PersistentModel] { self }
}

struct Codec {
  let encode: (Any) -> Column, decode: (Column) -> Any?
  static func integer<I: FixedWidthInteger>(_: I.Type) -> Codec { Codec(encode: { .int(Int64(truncatingIfNeeded: $0 as! I)) }, decode: { if case .int(let value) = $0 { I(truncatingIfNeeded: value) } else { nil } }) }
  static func text<T>(_ write: @escaping (T) -> String, _ read: @escaping (String) -> T?) -> Codec { Codec(encode: { .text(write($0 as! T)) }, decode: { if case .text(let value) = $0 { read(value) } else { nil } }) }
  static func real<T>(_ write: @escaping (T) -> Double, _ read: @escaping (Double) -> T) -> Codec {
    Codec(encode: { let value = write($0 as! T); return value.isNaN ? .text("nan") : .real(value) }, decode: { switch $0 { case .real(let value): read(value); case .int(let value): read(Double(value)); case .text: read(.nan); default: nil } })
  }
  static func coded<T: Codable>(_: T.Type) -> Codec {
    Codec(encode: { value in
      let encoder = PropertyListEncoder(); encoder.outputFormat = .binary
      do { return .blob(try encoder.encode([value as! T])) } catch { fatalError("SwiftData cannot encode a value of type \(T.self): \(error)") }
    }, decode: { if case .blob(let data) = $0 { try? PropertyListDecoder().decode([T].self, from: data).first } else { nil } })
  }
  static func of(_ type: Any.Type) -> Codec {
    if let optional = type as? any AnyOptional.Type {
      let inner = of(optional.wrapped)
      return Codec(encode: { ($0 as! any AnyOptional).unwrapped.map(inner.encode) ?? .null }, decode: { $0 == .null ? optional.wrap(nil) : inner.decode($0).map { optional.wrap($0) } })
    }
    switch type {
    case is String.Type: return text({ $0 }, { $0 }) as Codec
    case is Int.Type: return integer(Int.self); case is Int64.Type: return integer(Int64.self); case is Int32.Type: return integer(Int32.self)
    case is Int16.Type: return integer(Int16.self); case is Int8.Type: return integer(Int8.self); case is UInt.Type: return integer(UInt.self); case is UInt64.Type: return integer(UInt64.self)
    case is UInt32.Type: return integer(UInt32.self); case is UInt16.Type: return integer(UInt16.self); case is UInt8.Type: return integer(UInt8.self)
    case is Bool.Type: return Codec(encode: { .int($0 as! Bool ? 1 : 0) }, decode: { if case .int(let value) = $0 { value != 0 } else { nil } })
    case is Double.Type: return real({ (value: Double) in value }, { $0 }); case is Float.Type: return real({ (value: Float) in Double(value) }, { Float($0) })
    case is Date.Type: return real({ (value: Date) in value.timeIntervalSinceReferenceDate }, { Date(timeIntervalSinceReferenceDate: $0) })
    case is Data.Type: return Codec(encode: { .blob($0 as! Data) }, decode: { if case .blob(let value) = $0 { value } else { nil } })
    case is UUID.Type: return text(\UUID.uuidString, { UUID(uuidString: $0) }); case is URL.Type: return coded(URL.self)
    default:
      guard let codable = type as? any Codable.Type else { fatalError("SwiftData can only store properties whose type is Codable or a model, and \(type) is neither.") }
      return coded(codable)
    }
  }
}

final class PropertyInfo: @unchecked Sendable {
  let name: String, path: AnyKeyPath, type: Any.Type, attribute: Schema.Attribute, relationship: Schema.Relationship?
  let target: (any PersistentModel.Type)?, isMany: Bool
  /// Turns a value into models and back. Only for relationships.
  let split: (Any) -> [any PersistentModel], build: ([any PersistentModel]) -> Any?
  private let codec: Codec?
  var defaultColumn: Column?
  weak var owner: EntityInfo?

  init(name: String, path: AnyKeyPath, type: Any.Type, metadata: Any?) {
    self.name = name; self.path = path; self.type = type
    let optional = type as? any AnyOptional.Type, inner = optional?.wrapped ?? type
    func open(_ value: Any) -> Any? { optional == nil ? value : (value as! any AnyOptional).unwrapped }
    if let one = inner as? any PersistentModel.Type {
      target = one; isMany = false; codec = nil
      split = { open($0).map { [$0 as! any PersistentModel] } ?? [] }
      build = { models in optional.map { $0.wrap(models.first) } ?? models.first }
    } else if let many = inner as? any ManyModels.Type {
      target = many.target; isMany = true; codec = nil
      split = { open($0).map { ($0 as! any ManyModels).models } ?? [] }
      build = { models in optional.map { $0.wrap(many.build(models)) } ?? many.build(models) }
    } else { target = nil; isMany = false; codec = Codec.of(type); split = { _ in [] }; build = { _ in nil } }
    var attribute = metadata as? Schema.Attribute ?? Schema.Attribute(); attribute.name = name; attribute.valueType = type; self.attribute = attribute
    relationship = target == nil ? nil : metadata as? Schema.Relationship ?? Schema.Relationship()
  }
  func encode(_ value: Any) -> Column { codec!.encode(value) }
  func decode(_ column: Column) -> Any? { codec!.decode(column) ?? defaultColumn.flatMap(codec!.decode) }
  var originalName: String? { relationship?.originalName ?? attribute.originalName }
  var isEphemeral: Bool { attribute.options.contains(.ephemeral) }
  /// A list whose other side is a single model is not stored: the other side's column says it all.
  var isDerived: Bool { isMany && inverse?.isMany == false }
  var isColumn: Bool { !isDerived && !isEphemeral }

  /// The property at the other end, named by either side, or the only one that fits.
  private(set) lazy var inverse: PropertyInfo? = EntityInfo.locked {
    guard let target, let owner else { return nil }
    let others = EntityInfo.of(target).properties.filter { $0.target.map(ObjectIdentifier.init) == ObjectIdentifier(owner.type) || $0.target.map { owner.isA($0) } == true }
    if let path = relationship?.inverseKeyPath { return others.first { $0.path == path } }
    if let named = others.first(where: { $0.relationship?.inverseKeyPath == path }) { return named }
    let mine = owner.properties.filter { $0.target.map(ObjectIdentifier.init) == ObjectIdentifier(target) && $0.relationship?.inverseKeyPath == nil }
    let free = others.filter { $0.relationship?.inverseKeyPath == nil }
    return mine.count == 1 && free.count == 1 && free[0] !== self ? free[0] : nil
  }
  var describedRelationship: Schema.Relationship? {
    guard var relationship, let target else { return nil }
    relationship.name = name; relationship.destination = EntityInfo.name(target); relationship.inverseName = inverse?.name; relationship.isToOneRelationship = !isMany
    return relationship
  }
}

final class EntityInfo: @unchecked Sendable {
  let name: String, type: any PersistentModel.Type, properties: [PropertyInfo], byName: [String: PropertyInfo], unique: [[String]]
  private static let lock = NSRecursiveLock()
  nonisolated(unsafe) private static var known: [ObjectIdentifier: EntityInfo] = [:]
  static func locked<T>(_ work: () -> T) -> T { lock.withLock(work) }
  static func name(_ type: any PersistentModel.Type) -> String { String(describing: type) }
  static func of(_ type: any PersistentModel.Type) -> EntityInfo {
    lock.withLock {
      if let info = known[ObjectIdentifier(type)] { return info }
      let info = EntityInfo(type); known[ObjectIdentifier(type)] = info; return info
    }
  }
  /// The model that this one inherits from
  var base: EntityInfo? { (_getSuperclass(type) as? any PersistentModel.Type).map(EntityInfo.of) }
  func isA(_ other: any PersistentModel.Type) -> Bool { func open<T: PersistentModel>(_: T.Type) -> Bool { type is T.Type }; return open(other) }
  private init(_ type: any PersistentModel.Type) {
    self.type = type; name = Self.name(type); let all = type.schemaMetadata.map(\.info); properties = all
    byName = Dictionary(uniqueKeysWithValues: all.map { ($0.name, $0) })
    unique = all.filter { $0.attribute.isUnique || $0.relationship?.options.contains(.unique) == true }.map { [$0.name] } + type.uniqueKeyPaths.map { list in list.compactMap { path in all.first { $0.path == path }?.name } }
    for property in all { property.owner = self }
  }
}
