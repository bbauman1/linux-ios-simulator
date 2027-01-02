import Foundation

// Saving and copying objects without a list of their properties. Apple's classes of values (a place, a health sample,
// an anchor) can be archived and copied. Here each of them is a Swift class with stored properties, which Swift can list
// at run time, so one line per class is enough:
//
//     extension CMLogItem: _SimArchived {}
//
// What can't be saved (a closure, a connection to a service) comes back as nil, or as an empty list. If such a property
// can't be empty, the object can't be read back and `init(coder:)` returns nil.

@_silgen_name("swift_reflectionMirror_recursiveCount") private func fieldCount(_: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildOffset") private func fieldOffset(_: Any.Type, index: Int) -> Int
private struct FieldFacts { var name: UnsafePointer<CChar>?; var free: (@convention(c) (UnsafePointer<CChar>?) -> Void)?; var isStrong = false, isVar = false }
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata")
private func fieldType(_: Any.Type, index: Int, fieldMetadata: UnsafeMutablePointer<FieldFacts>) -> Any.Type

struct _SimField: Sendable { let name: String, offset: Int, type: any Any.Type, isStrong: Bool }
/// Whether a type is `Any`, `any P` or the type of one of those.
private func isAny(_ type: Any.Type) -> Bool { [0x303, 0x306, 0x307].contains(unsafeBitCast(type, to: UnsafePointer<Int>.self).pointee) }
private let fieldsLock = NSLock()
nonisolated(unsafe) private var knownFields: [ObjectIdentifier: [_SimField]] = [:]
/// The stored properties of a class and of its superclasses, or of a structure.
func _simFields(_ type: Any.Type) -> [_SimField] {
  // `Any`, `any P` and their types have no properties of their own, and asking for them crashes.
  if isAny(type) { return [] }
  if let known = fieldsLock.withLock({ knownFields[ObjectIdentifier(type)] }) { return known }
  let out = (0..<fieldCount(type)).map { i in
    var facts = FieldFacts(); let t = fieldType(type, index: i, fieldMetadata: &facts)
    defer { facts.free?(facts.name) }
    return _SimField(name: facts.name.map { String(cString: $0) } ?? "", offset: fieldOffset(type, index: i), type: t, isStrong: facts.isStrong)
  }
  fieldsLock.withLock { knownFields[ObjectIdentifier(type)] = out }
  return out
}

#if !SIM_OBJC_RUNTIME
@_silgen_name("swift_allocObject") private func allocate(_: UnsafeRawPointer, _ size: Int, _ alignment: Int) -> UnsafeMutableRawPointer
/// How much memory an object of a class takes. The standard library has it, but not among its public names.
@_silgen_name("$ss36_class_getInstancePositiveExtentSizeySiyXlXpF") private func instanceSize(_: AnyClass) -> Int
/// Memory for one more object of a class, all zero. Each property has to be written before anyone uses it.
private func blank(_ type: AnyClass) -> UnsafeMutableRawPointer {
  let size = instanceSize(type)
  let at = allocate(unsafeBitCast(type, to: UnsafeRawPointer.self), size, 15)
  memset(at + 16, 0, size - 16)
  return at
}
#endif

/// An object with the same values in its properties. Objects in them are shared, as in Apple's copies.
public func _simCopy(of it: AnyObject) -> AnyObject {
  #if SIM_OBJC_RUNTIME
  return it
  #else
  let from = UnsafeRawPointer(Unmanaged.passUnretained(it).toOpaque()), to = blank(type(of: it))
  for f in _simFields(type(of: it)) where f.isStrong {
    func move<V>(_: V.Type) { (to + f.offset).initializeMemory(as: V.self, to: (from + f.offset).assumingMemoryBound(to: V.self).pointee) }
    _openExistential(f.type, do: move)
  }
  return withExtendedLifetime(it) { Unmanaged<AnyObject>.fromOpaque(to).takeRetainedValue() }
  #endif
}

// MARK: Values

/// A list, an optional value and so on: what holds other values.
private protocol Holder { func _nodes() -> Any?; static func _from(_ node: Any) -> Any?; static var _nothing: Any? { get } }
extension Optional: Holder {
  func _nodes() -> Any? { flatMap { node($0) }.map { [$0] } ?? [Any]() }
  static func _from(_ n: Any) -> Any? { guard let list = n as? [Any] else { return nil }; let it: Self = list.first.flatMap { value(Wrapped.self, $0) }; return it as Any }
  static var _nothing: Any? { Self.none as Any }
}
extension Array: Holder {
  func _nodes() -> Any? { compactMap { node($0) } }
  static func _from(_ n: Any) -> Any? { (n as? [Any])?.compactMap { value(Element.self, $0) } }
  static var _nothing: Any? { Self() }
}
extension Set: Holder {
  func _nodes() -> Any? { compactMap { node($0) } }
  static func _from(_ n: Any) -> Any? { (n as? [Any]).map { Set($0.compactMap { value(Element.self, $0) }) } }
  static var _nothing: Any? { Self() }
}
extension Dictionary: Holder {
  func _nodes() -> Any? { compactMap { k, v in node(k).flatMap { k in node(v).map { [k, $0] } } } }
  static func _from(_ n: Any) -> Any? {
    guard let pairs = n as? [[Any]] else { return nil }
    var out = Self()
    for p in pairs where p.count == 2 { if let k = value(Key.self, p[0]), let v = value(Value.self, p[1]) { out[k] = v } }
    return out
  }
  static var _nothing: Any? { Self() }
}

/// The objects being saved right now, so that two that hold each other don't go on for ever.
@TaskLocal private var saving: [ObjectIdentifier] = []

private func hasPointer(_ type: Any.Type) -> Bool { "\(type)".contains("Pointer") || _simFields(type).contains { $0.type != type && hasPointer($0.type) } }

/// Data, a text or a list that stands for a value, or nil if it can't be saved.
private func node<V>(_ v: V) -> Any? {
  if !isAny(V.self), let it = v as? any Holder { return it._nodes() }
  if let it = v as? NSPredicate { return it._format == "BLOCKPREDICATE" ? nil : ["predicate", Data(it._format.utf8)] }
  if let it = v as? NSObject & NSCoding {
    if saving.contains(ObjectIdentifier(it)) { return nil }
    return $saving.withValue(saving + [ObjectIdentifier(it)]) {
      let out = NSKeyedArchiver(requiringSecureCoding: false); out.encode(it, forKey: "it"); return ["object", out.encodedData]
    }
  }
  if V.self == AnyHashable.self { return loose((v as! AnyHashable).base) }
  if isAny(V.self) { return loose(v) }
  if let it = v as? any Encodable {
    func write<E: Encodable>(_ e: E) -> Data? { let c = PropertyListEncoder(); c.outputFormat = .binary; return try? c.encode([e]) }
    if let d = write(it) { return d }
  }
  if !_isPOD(V.self), isStructure(V.self), _simFields(V.self).allSatisfy({ $0.isStrong }) { return withUnsafePointer(to: v) { nodes(V.self, UnsafeRawPointer($0)) } }
  guard _isPOD(V.self), !hasPointer(V.self) else { return nil }
  return withUnsafeBytes(of: v) { Data($0) }
}
private func isStructure(_ type: Any.Type) -> Bool { unsafeBitCast(type, to: UnsafePointer<Int>.self).pointee == 0x200 }
/// The properties of an object or a structure, by their names
private func nodes(_ type: Any.Type, _ at: UnsafeRawPointer) -> [String: Any] {
  var out: [String: Any] = [:]
  for f in _simFields(type) where f.isStrong {
    func read<T>(_: T.Type) -> Any? { node((at + f.offset).assumingMemoryBound(to: T.self).pointee) }
    if let n = _openExistential(f.type, do: read) { out[f.name] = n }
  }
  return out
}
/// Writes them to new memory. False if one that can't be empty is missing, and then none is left there.
private func fill(_ type: Any.Type, _ at: UnsafeMutableRawPointer, _ kept: [String: Any]) -> Bool {
  var done: [() -> Void] = []
  for f in _simFields(type) where f.isStrong {
    func write<T>(_: T.Type) -> Bool {
      guard let v = kept[f.name].flatMap({ value(T.self, $0) }) ?? ((T.self as? any Holder.Type)?._nothing as? T) else { return false }
      (at + f.offset).initializeMemory(as: T.self, to: v)
      done.append { (at + f.offset).assumingMemoryBound(to: T.self).deinitialize(count: 1) }
      return true
    }
    if !_openExistential(f.type, do: write) { done.forEach { $0() }; return false }
  }
  return true
}
/// A value of any type: kept if it is one of the kinds that a property list has.
private func loose(_ v: Any) -> Any? { (try? PropertyListSerialization.data(fromPropertyList: ["it": v], format: .binary, options: 0)).map { ["loose", $0] } }

private func value<V>(_: V.Type, _ n: Any) -> V? {
  if let list = n as? [Any], list.count == 2, let kind = list[0] as? String, let data = list[1] as? Data {
    if kind == "object" {
      guard let from = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
      from.requiresSecureCoding = false; from.decodingFailurePolicy = .setErrorAndReturn
      return from.decodeObject(forKey: "it").flatMap { $0 as? V }
    }
    if kind == "predicate" { return NSPredicate(format: String(decoding: data, as: UTF8.self), argumentArray: nil) as? V }
    return ((try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any])?["it"].flatMap { $0 as? V }
  }
  if let holder = V.self as? any Holder.Type { return holder._from(n) as? V }
  if let kept = n as? [String: Any], isStructure(V.self) {
    let at = UnsafeMutablePointer<V>.allocate(capacity: 1); defer { at.deallocate() }
    return fill(V.self, at, kept) ? at.move() : nil
  }
  guard let data = n as? Data else { return nil }
  if let type = V.self as? any Decodable.Type {
    func read<D: Decodable>(_: D.Type) -> D? { (try? PropertyListDecoder().decode([D].self, from: data))?.first }
    if let it = read(type) as? V { return it }
  }
  guard _isPOD(V.self), !hasPointer(V.self), data.count == MemoryLayout<V>.size else { return nil }
  return data.withUnsafeBytes { $0.loadUnaligned(as: V.self) }
}

// MARK: The protocols

/// A class whose objects can be archived: NSSecureCoding for one line.
public protocol _SimArchived: NSSecureCoding {}
extension _SimArchived {
  public static var supportsSecureCoding: Bool { true }
  public func encode(with coder: NSCoder) {
    let me = self as AnyObject, at = UnsafeRawPointer(Unmanaged.passUnretained(me).toOpaque())
    let out = $saving.withValue(saving + [ObjectIdentifier(me)]) { nodes(type(of: me), at) }
    if let data = try? PropertyListSerialization.data(fromPropertyList: out, format: .binary, options: 0) { coder.encode(data as NSData, forKey: "simulator.values") }
  }
  public init?(coder: NSCoder) {
    #if SIM_OBJC_RUNTIME
    return nil
    #else
    guard let type = Self.self as? AnyClass, let data = coder.decodeObject(of: NSData.self, forKey: "simulator.values") as Data?,
      let kept = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any] else { return nil }
    let at = blank(type)
    // The memory stays if it fails: freeing it would run the class's own end with properties that were never set.
    guard fill(type, at, kept) else { return nil }
    guard let it = Unmanaged<AnyObject>.fromOpaque(at).takeRetainedValue() as? Self else { return nil }
    self = it
    #endif
  }
}

/// A class whose objects can be copied: NSCopying for one line.
public protocol _SimCopied: NSCopying {}
extension _SimCopied {
  public func copy(with zone: NSZone? = nil) -> Any { _simCopy(of: self as AnyObject) }
}
/// The same for a class whose objects never change: the copy is the object.
public protocol _SimUnchanging: NSCopying {}
extension _SimUnchanging {
  public func copy(with zone: NSZone? = nil) -> Any { self }
}
