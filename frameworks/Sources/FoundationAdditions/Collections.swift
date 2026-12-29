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

open class NSHashTable<ObjectType: AnyObject>: NSObject {
  public typealias Options = NSPointerFunctions.Options
  private var items: [Held] = []
  private let options: Options
  public init(options: Options = [], capacity: Int = 0) { self.options = options; super.init() }
  public override convenience init() { self.init(options: []) }
  open class func weakObjects() -> NSHashTable<ObjectType> { .init(options: .weakMemory) }
  private var byPointer: Bool { options.contains(.objectPointerPersonality) }
  private func index(_ object: ObjectType?) -> Int? {
    guard let object else { return nil }
    return items.firstIndex { $0.object.map { Held.same($0, object, byPointer) } ?? false }
  }
  open var allObjects: [ObjectType] {
    items.removeAll { $0.object == nil }
    return items.compactMap { $0.object.map { unsafeDowncast($0, to: ObjectType.self) } }
  }
  open var count: Int { allObjects.count }
  open var anyObject: ObjectType? { allObjects.first }
  open var setRepresentation: Set<AnyHashable> { Set(allObjects.compactMap { ($0 as AnyObject) as? AnyHashable }) }
  open func add(_ object: ObjectType?) {
    guard let object, index(object) == nil else { return }
    items.removeAll { $0.object == nil }
    items.append(Held(object, weakly: options.contains(.weakMemory)))
  }
  open func remove(_ object: ObjectType?) { if let index = index(object) { items.remove(at: index) } }
  open func removeAllObjects() { items.removeAll() }
  open func contains(_ object: ObjectType?) -> Bool { index(object) != nil }
  open func member(_ object: ObjectType?) -> ObjectType? { index(object).flatMap { items[$0].object.map { unsafeDowncast($0, to: ObjectType.self) } } }
  open func objectEnumerator() -> NSEnumerator { NSArray(array: allObjects).objectEnumerator() }
}

open class NSMapTable<KeyType: AnyObject, ObjectType: AnyObject>: NSObject {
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
    return items.firstIndex { $0.key.object.map { Held.same($0, key, keyOptions.contains(.objectPointerPersonality)) } ?? false }
  }
  open func object(forKey key: KeyType?) -> ObjectType? { index(key).flatMap { items[$0].value.object.map { unsafeDowncast($0, to: ObjectType.self) } } }
  open func setObject(_ object: ObjectType?, forKey key: KeyType?) {
    removeObject(forKey: key)
    guard let object, let key else { return }
    items.append((Held(key, weakly: keyOptions.contains(.weakMemory)), Held(object, weakly: valueOptions.contains(.weakMemory))))
  }
  open func removeObject(forKey key: KeyType?) { if let index = index(key) { items.remove(at: index) } }
  open func removeAllObjects() { items.removeAll() }
  open var count: Int { purge(); return items.count }
  open func keyEnumerator() -> NSEnumerator { purge(); return NSArray(array: items.compactMap { $0.key.object }).objectEnumerator() }
  open func objectEnumerator() -> NSEnumerator? { purge(); return NSArray(array: items.compactMap { $0.value.object }).objectEnumerator() }
  open func dictionaryRepresentation() -> [AnyHashable: ObjectType] {
    purge()
    return items.reduce(into: [:]) { result, item in if let key = item.key.object as? AnyHashable, let value = item.value.object { result[key] = unsafeDowncast(value, to: ObjectType.self) } }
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

// MARK: Notifications as an asynchronous sequence
extension NotificationCenter {
  public final class Notifications: AsyncSequence, @unchecked Sendable {
    public typealias Element = Notification
    private let center: NotificationCenter, name: Notification.Name
    private let object: AnyObject?
    init(_ center: NotificationCenter, _ name: Notification.Name, _ object: AnyObject?) { self.center = center; self.name = name; self.object = object }
    fileprivate struct Box: @unchecked Sendable { let value: Notification }
    fileprivate struct Token: @unchecked Sendable { let value: any NSObjectProtocol }
    public struct Iterator: AsyncIteratorProtocol {
      fileprivate var inner: AsyncStream<Box>.Iterator
      public mutating func next() async -> Notification? { await inner.next()?.value }
      public mutating func next(isolation actor: isolated (any Actor)?) async -> Notification? { await inner.next(isolation: actor)?.value }
    }
    public func makeAsyncIterator() -> Iterator {
      // Like Apple's, this keeps only the latest few that nobody has read yet.
      let (stream, continuation) = AsyncStream.makeStream(of: Box.self, bufferingPolicy: .bufferingNewest(8))
      let token = Token(value: center.addObserver(forName: name, object: object, queue: nil) { continuation.yield(Box(value: $0)) })
      let center = center
      continuation.onTermination = { _ in center.removeObserver(token.value) }
      return Iterator(inner: stream.makeAsyncIterator())
    }
  }
  public func notifications(named name: Notification.Name, object: (any AnyObject & Sendable)? = nil) -> Notifications { Notifications(self, name, object) }
}
