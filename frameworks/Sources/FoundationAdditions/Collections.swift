import Foundation

/// How a table keeps an object: strongly, or weakly so that it disappears with its last owner.
final class Held { 
  private let strong: AnyObject?
  private(set) weak var weak: AnyObject?
  let identity: ObjectIdentifier
  init(_ object: AnyObject, weakly: Bool) { strong = weakly ? nil : object; weak = object; identity = ObjectIdentifier(object) }
  var object: AnyObject? { strong ?? weak }
}
extension Held {
  static func same(_ a: AnyObject, _ b: AnyObject, _ byPointer: Bool) -> Bool { a === b || (!byPointer && (a as? NSObject)?.isEqual(b) == true) }
}

public struct NSPointerFunctions {
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let strongMemory = Self([]), weakMemory = Self(rawValue: 5), objectPersonality = Self([]), objectPointerPersonality = Self(rawValue: 1 << 9), copyIn = Self(rawValue: 1 << 16)
  }
}

// Apple wants objects here, which an `any P` of an @objc protocol is there but not on Linux. So anything goes.
open class NSHashTable<ObjectType>: NSObject {
  public typealias Options = NSPointerFunctions.Options
  private var items: [Held] = []
  private let options: Options
  public init(options: Options = [], capacity: Int = 0) { self.options = options; super.init() }
  public override convenience init() { self.init(options: []) }
  open class func weakObjects() -> NSHashTable<ObjectType> { .init(options: .weakMemory) }
  private var byPointer: Bool { options.contains(.objectPointerPersonality) }
  private func index(_ object: ObjectType?) -> Int? {
    guard let object else { return nil }
    return items.firstIndex { $0.object.map { Held.same($0, object as AnyObject, byPointer) } ?? false }
  }
  open var allObjects: [ObjectType] {
    items.removeAll { $0.object == nil }
    return items.compactMap { $0.object.map { $0 as! ObjectType } }
  }
  open var count: Int { allObjects.count }
  open var anyObject: ObjectType? { allObjects.first }
  open var setRepresentation: Set<AnyHashable> { Set(allObjects.compactMap { ($0 as AnyObject) as? AnyHashable }) }
  open func add(_ object: ObjectType?) {
    guard let object, index(object) == nil else { return }
    items.removeAll { $0.object == nil }
    items.append(Held(object as AnyObject, weakly: options.contains(.weakMemory)))
  }
  open func remove(_ object: ObjectType?) { if let index = index(object) { items.remove(at: index) } }
  open func removeAllObjects() { items.removeAll() }
  open func contains(_ object: ObjectType?) -> Bool { index(object) != nil }
  open func member(_ object: ObjectType?) -> ObjectType? { index(object).flatMap { items[$0].object.map { $0 as! ObjectType } } }
  open func objectEnumerator() -> NSEnumerator { NSArray(array: allObjects).objectEnumerator() }
}

open class NSMapTable<KeyType, ObjectType>: NSObject {
  public typealias Options = NSPointerFunctions.Options
  private var items: [(key: Held, value: Held)] = []
  private let keyOptions: Options, valueOptions: Options
  public init(keyOptions: Options = [], valueOptions: Options = [], capacity: Int = 0) { self.keyOptions = keyOptions; self.valueOptions = valueOptions; super.init() }
  open class func strongToStrongObjects() -> NSMapTable<KeyType, ObjectType> { .init() }
  open class func weakToStrongObjects() -> NSMapTable<KeyType, ObjectType> { .init(keyOptions: .weakMemory) }
  open class func strongToWeakObjects() -> NSMapTable<KeyType, ObjectType> { .init(valueOptions: .weakMemory) }
  open class func weakToWeakObjects() -> NSMapTable<KeyType, ObjectType> { .init(keyOptions: .weakMemory, valueOptions: .weakMemory) }
  private func purge() { items.removeAll { $0.key.object == nil || $0.value.object == nil } }
  private func index(_ key: KeyType?) -> Int? {
    purge()
    guard let key else { return nil }
    return items.firstIndex { $0.key.object.map { Held.same($0, key as AnyObject, keyOptions.contains(.objectPointerPersonality)) } ?? false }
  }
  open func object(forKey key: KeyType?) -> ObjectType? { index(key).flatMap { items[$0].value.object.map { $0 as! ObjectType } } }
  open func setObject(_ object: ObjectType?, forKey key: KeyType?) {
    removeObject(forKey: key)
    guard let object, let key else { return }
    items.append((Held(key as AnyObject, weakly: keyOptions.contains(.weakMemory)), Held(object as AnyObject, weakly: valueOptions.contains(.weakMemory))))
  }
  open func removeObject(forKey key: KeyType?) { if let index = index(key) { items.remove(at: index) } }
  open func removeAllObjects() { items.removeAll() }
  open var count: Int { purge(); return items.count }
  open func keyEnumerator() -> NSEnumerator { purge(); return NSArray(array: items.compactMap { $0.key.object }).objectEnumerator() }
  open func objectEnumerator() -> NSEnumerator? { purge(); return NSArray(array: items.compactMap { $0.value.object }).objectEnumerator() }
  open func dictionaryRepresentation() -> [AnyHashable: ObjectType] {
    purge()
    return items.reduce(into: [:]) { result, item in if let key = item.key.object as? AnyHashable, let value = item.value.object { result[key] = value as! ObjectType } }
  }
}

// MARK: Associated objects
public enum objc_AssociationPolicy: UInt, Sendable {
  case OBJC_ASSOCIATION_ASSIGN = 0, OBJC_ASSOCIATION_RETAIN_NONATOMIC = 1, OBJC_ASSOCIATION_COPY_NONATOMIC = 3, OBJC_ASSOCIATION_RETAIN = 769, OBJC_ASSOCIATION_COPY = 771
}
private final class Associations: @unchecked Sendable {
  static let shared = Associations()
  private final class Entry { weak var owner: AnyObject?; var values: [UnsafeRawPointer: Any] = [:]; init(_ owner: AnyObject) { self.owner = owner } }
  private let lock = NSRecursiveLock()
  private var entries: [ObjectIdentifier: Entry] = [:], limit = 64
  func get(_ object: AnyObject, _ key: UnsafeRawPointer) -> Any? {
    lock.withLock { entries[ObjectIdentifier(object)].flatMap { $0.owner === object ? $0.values[key] : nil } }
  }
  func set(_ object: AnyObject, _ key: UnsafeRawPointer, _ value: Any?) {
    // What is replaced is released after the lock is, since its deinit may come back here.
    var released: [Any] = []
    lock.withLock {
      // Without the Objective-C runtime nothing tells when an owner goes away, so entries of gone owners are cleared now and then.
      if entries.count >= limit { for (id, entry) in entries where entry.owner == nil { released.append(entry); entries[id] = nil }; limit = max(64, entries.count * 2) }
      let id = ObjectIdentifier(object)
      if let old = entries[id], old.owner !== object { released.append(old); entries[id] = nil }
      if value == nil, entries[id] == nil { return }
      let entry = entries[id] ?? Entry(object); entries[id] = entry
      if let old = entry.values[key] { released.append(old) }
      entry.values[key] = value
    }
    _ = released
  }
  func removeAll(_ object: AnyObject) { let old = lock.withLock { entries.removeValue(forKey: ObjectIdentifier(object)) }; _ = old }
}
private struct WeakBox { weak var value: AnyObject? }
public func objc_setAssociatedObject(_ object: Any, _ key: UnsafeRawPointer, _ value: Any?, _ policy: objc_AssociationPolicy) {
  let stored: Any? = switch policy {
  case .OBJC_ASSOCIATION_ASSIGN: value.map { WeakBox(value: $0 as AnyObject) }
  case .OBJC_ASSOCIATION_COPY, .OBJC_ASSOCIATION_COPY_NONATOMIC: (value as? any NSCopying)?.copy(with: nil) ?? value
  default: value
  }
  Associations.shared.set(object as AnyObject, key, stored)
}
public func objc_getAssociatedObject(_ object: Any, _ key: UnsafeRawPointer) -> Any? {
  let value = Associations.shared.get(object as AnyObject, key)
  return if let box = value as? WeakBox { box.value } else { value }
}
public func objc_removeAssociatedObjects(_ object: Any) { Associations.shared.removeAll(object as AnyObject) }

#if !SIM_OBJC_RUNTIME
// Foundation for Linux takes hashable keys and Swift's dictionaries only.
extension NSDictionary {
  @_disfavoredOverload public convenience init(objects: [Any], forKeys keys: [any NSCopying]) { self.init(objects: objects, forKeys: keys.map { $0 as! NSObject }) }
  @_disfavoredOverload public convenience init(dictionary other: NSDictionary) { self.init(objects: other.allValues, forKeys: other.allKeys.map { asObject($0) }) }
}
extension NSMutableDictionary {
  @_disfavoredOverload public func setObject(_ object: Any, forKey key: any NSCopying) { setObject(object, forKey: AnyHashable(key as! NSObject)) }
}
// Property lists in files, with the error that says what is wrong. Foundation for Linux has these for arrays only.
extension NSDictionary {
  public convenience init(contentsOf url: URL, error: ()) throws {
    guard let list = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any] else { throw CocoaError(.propertyListReadCorrupt) }
    self.init(dictionary: list)
  }
  public func write(to url: URL) throws { try PropertyListSerialization.data(fromPropertyList: self, format: .xml, options: 0).write(to: url, options: .atomic) }
}
private func asObject(_ key: Any) -> NSObject { key as? NSObject ?? (key as! AnyHashable as NSObject) }
#endif

#if !SIM_OBJC_RUNTIME
// Lists of values that aren't objects, which Apple's compilers wrap by themselves
extension NSArray { @_disfavoredOverload public convenience init(objects elements: Any...) { self.init(array: elements) } }
#endif

/// An array of pointers, also empty ones. Weak ones become nil with their object.
open class NSPointerArray: NSObject {
  public typealias Options = NSPointerFunctions.Options
  private var items: [Held?] = []
  private let options: Options
  public init(options: Options = []) { self.options = options; super.init() }
  public override convenience init() { self.init(options: []) }
  open class func strongObjects() -> NSPointerArray { .init() }
  open class func weakObjects() -> NSPointerArray { .init(options: .weakMemory) }
  private func held(_ pointer: UnsafeMutableRawPointer?) -> Held? {
    pointer.map { Held(Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue(), weakly: options.contains(.weakMemory)) }
  }
  open var allObjects: [Any] { items.compactMap { $0?.object } }
  open var count: Int {
    get { items.count }
    set { if newValue < items.count { items.removeLast(items.count - newValue) } else { items += Array(repeating: nil, count: newValue - items.count) } }
  }
  open func pointer(at index: Int) -> UnsafeMutableRawPointer? { items[index]?.object.map { Unmanaged.passUnretained($0).toOpaque() } }
  open func addPointer(_ pointer: UnsafeMutableRawPointer?) { items.append(held(pointer)) }
  open func insertPointer(_ item: UnsafeMutableRawPointer?, at index: Int) { items.insert(held(item), at: index) }
  open func replacePointer(at index: Int, withPointer item: UnsafeMutableRawPointer?) { items[index] = held(item) }
  open func removePointer(at index: Int) { items.remove(at: index) }
  open func compact() { items.removeAll { $0?.object == nil } }
}
