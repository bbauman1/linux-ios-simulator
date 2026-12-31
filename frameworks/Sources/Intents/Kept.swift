@_exported import Foundation
import FoundationAdditions
import CoreLocation

// Nearly every class of this framework is a record: what the app passes in can be read, copied, compared and saved. They all keep
// their values in one table, by the names of the properties. Siri.swift holds the records themselves.

open class _INRecord: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
  public required override init() {}
  private let lock = NSLock()
  private var values: [String: Any] = [:]
  final var _table: [String: Any] { get { lock.withLock { values } } set { lock.withLock { values = newValue } } }
  final func value<T>(_ key: String) -> T? {
    if watched { Asked.lock.withLock { if Asked.record === self { Asked.key = key } } }
    return lock.withLock { values[key] } as? T
  }
  private var watched = false
  private enum Asked { static let turn = NSLock(), lock = NSLock(); nonisolated(unsafe) static weak var record: _INRecord?; nonisolated(unsafe) static var key: String? }
  /// The name of the property that a key path leads to. A key path of a computed property doesn't know it here, so an empty record is asked for it.
  static func name<Root, Value>(of path: KeyPath<Root, Value>) -> String? {
    guard let type = Root.self as? _INRecord.Type else { return nil }
    let record = type.init()
    guard let root = record as? Root else { return nil }
    return Asked.turn.withLock {
      record.watched = true; Asked.lock.withLock { Asked.record = record; Asked.key = nil }
      _ = root[keyPath: path]
      return Asked.lock.withLock { Asked.record = nil; return Asked.key }
    }
  }
  final func set(_ value: Any?, _ key: String) {
    var value = value   // An optional inside Any would count as a value.
    while let one = value, case let mirror = Mirror(reflecting: one), mirror.displayStyle == .optional { value = mirror.children.first?.value }
    lock.withLock { values[key] = value }
  }
  @discardableResult final func with(_ new: KeyValuePairs<String, Any?>) -> Self { for (key, value) in new { set(value, key) }; return self }

  open func copy(with zone: NSZone? = nil) -> Any { let new = Self.init(); new._table = _table; return new }
  open override func copy() -> Any { copy(with: nil) }
  open override func isEqual(_ object: Any?) -> Bool {
    guard let other = object as? _INRecord else { return false }
    if other === self { return true }
    guard type(of: other) == type(of: self) else { return false }
    let mine = _table, theirs = other._table
    return mine.count == theirs.count && mine.allSatisfy { key, value in theirs[key].map { same(value, $0) } ?? false }
  }
  open override var hash: Int { _table.count }
  open override var description: String { "<\(type(of: self))> {" + _table.sorted { $0.key < $1.key }.map { "\($0.key) = \($0.value)" }.joined(separator: "; ") + "}" }

  open class var supportsSecureCoding: Bool { true }
  open func encode(with coder: NSCoder) { if let data = try? PropertyListSerialization.data(fromPropertyList: pack(_table) ?? [:], format: .binary, options: 0) { coder.encode(data as NSData, forKey: "values") } }
  public required init?(coder: NSCoder) {
    super.init()
    guard let data = coder.decodeObject(of: NSData.self, forKey: "values") as Data?, let list = try? PropertyListSerialization.propertyList(from: data, format: nil), let kept = unpack(list) as? [String: Any] else { return nil }
    _table = kept
  }
}
private func same(_ a: Any, _ b: Any) -> Bool {
  // A saved enumeration comes back as its number.
  if let a = a as? any RawRepresentable { return same(a.rawValue, b) }
  if let b = b as? any RawRepresentable { return same(a, b.rawValue) }
  if let a = a as? [String: Any], let b = b as? [String: Any] { return a.count == b.count && a.allSatisfy { key, value in b[key].map { same(value, $0) } ?? false } }
  if let a = a as? NSObject, let b = b as? NSObject { return a.isEqual(b) }
  if let a = a as? [Any], let b = b as? [Any] { return a.count == b.count && zip(a, b).allSatisfy(same) }
  if let a = a as? any Hashable, let b = b as? any Hashable { return AnyHashable(a) == AnyHashable(b) }
  return false
}

// Values as a property list. Each one that a property list lacks becomes a dictionary with its kind.
private let kinds: [(String, any Codable.Type)] = [("name", PersonNameComponents.self), ("components", DateComponents.self), ("interval", DateInterval.self), ("url", URL.self), ("decimal", Decimal.self), ("uuid", UUID.self),
  ("length", Measurement<UnitLength>.self), ("temperature", Measurement<UnitTemperature>.self), ("energy", Measurement<UnitEnergy>.self), ("mass", Measurement<UnitMass>.self), ("volume", Measurement<UnitVolume>.self), ("speed", Measurement<UnitSpeed>.self)]
func pack(_ value: Any) -> Any? {
  switch value {
  case let number as NSDecimalNumber where type(of: value) is NSDecimalNumber.Type: return ["kind": "number", "data": Data(number.stringValue.utf8)]
  case let record as _INRecord: return ["class": NSStringFromClass(type(of: record)), "values": pack(record._table) ?? [:]] as [String: Any]
  case let table as [String: Any]: return ["table": table.compactMapValues(pack)]
  case let list as [Any]: return list.compactMap(pack)
  case is String, is Bool, is Int, is Double, is Data, is Date: return value
  case let raw as any RawRepresentable: return pack(raw.rawValue)
  case let one as UInt: return Int(bitPattern: one)
  case let other:
    for (name, type) in kinds where Swift.type(of: other) == type { if let data = try? JSONEncoder().encode([AnyEncodable(other as! any Encodable)]) { return ["kind": name, "data": data] } }
    if let object = other as? NSObject & NSCoding, let data = try? NSKeyedArchiver.archivedData(withRootObject: object, requiringSecureCoding: false) { return ["kind": "object", "data": data] }
    return nil
  }
}
private struct AnyEncodable: Encodable { let value: any Encodable; init(_ value: any Encodable) { self.value = value }; func encode(to encoder: any Encoder) throws { try value.encode(to: encoder) } }
private func decoded(_ type: any Decodable.Type, _ data: Data) -> Any? {
  func one<T: Decodable>(_ type: T.Type) -> Any? { (try? JSONDecoder().decode([T].self, from: data))?.first }
  return one(type)
}
func unpack(_ value: Any) -> Any? {
  if let list = value as? [Any] { return list.compactMap(unpack) }
  guard let table = value as? [String: Any] else { return value }
  if let inner = table["table"] as? [String: Any] { return inner.compactMapValues(unpack) }
  if let name = table["class"] as? String {
    guard let type = NSClassFromString(name) as? _INRecord.Type else { return nil }
    let new = type.init(); new._table = table["values"].flatMap(unpack) as? [String: Any] ?? [:]; return new
  }
  guard let kind = table["kind"] as? String, let data = table["data"] as? Data else { return nil }
  if kind == "number" { return NSDecimalNumber(string: String(decoding: data, as: UTF8.self)) }
  if kind == "object" { return try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(data) }
  guard let type = kinds.first(where: { $0.0 == kind })?.1 else { return nil }
  return decoded(type, data)
}
/// Reads a value whose kind is an enumeration or a set of options: a saved one comes back as its number or text.
extension _INRecord {
  final func value<T: RawRepresentable>(_ key: String) -> T? { let kept: Any? = value(key); return kept as? T ?? (kept as? T.RawValue).flatMap(T.init) }
  final func value<T: RawRepresentable>(_ key: String) -> [T]? { let kept: Any? = value(key); return kept as? [T] ?? (kept as? [T.RawValue])?.compactMap(T.init) }
}

// MARK: - What an app answers while Siri asks

open class INIntentResolutionResult: _INRecord, @unchecked Sendable {
  enum Outcome: String { case success, needsValue, notRequired, unsupported, confirmationRequired, disambiguation }
  final class func make(_ outcome: Outcome, _ value: Any? = nil, reason: Any? = nil) -> Self { let new = Self.init(); return new.with(["outcome": outcome, "value": value, "reason": reason]) }
  final var outcome: Outcome { value("outcome") ?? .unsupported }
  /// What the app settled on, or offers.
  final var resolved: Any? { value("value") }
  convenience init(_ other: INIntentResolutionResult) { self.init(); _table = other._table }
  open class func needsValue() -> Self { make(.needsValue) }
  open class func notRequired() -> Self { make(.notRequired) }
  open class func unsupported() -> Self { make(.unsupported) }
}
open class INIntentResponse: _INRecord, @unchecked Sendable {
  open var userActivity: NSUserActivity?
  open override func copy(with zone: NSZone? = nil) -> Any { let new = super.copy(with: zone) as! INIntentResponse; new.userActivity = userActivity; return new }
}

// MARK: - What simbuild's classes for an app's own .intentdefinition files are made of

extension _INRecord {
  public final func _kept<T>(_ key: String) -> T? { value(key) }
  public final func _kept<T: RawRepresentable>(_ key: String) -> T? { value(key) }
  public final func _kept<T: RawRepresentable>(_ key: String) -> [T]? { value(key) }
  public final func _keep(_ value: Any?, _ key: String) { set(value, key) }
}
extension INIntentResolutionResult {
  public final class func _success(_ value: Any) -> Self { make(.success, value) }
  public final class func _confirm(_ value: Any?) -> Self { make(.confirmationRequired, value) }
  public final class func _choose(_ values: [Any]) -> Self { make(.disambiguation, values) }
  public final class func _unsupported(_ reason: Any) -> Self { make(.unsupported, reason: reason) }
  public convenience init(_kept other: INIntentResolutionResult) { self.init(other) }
}
