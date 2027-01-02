import Foundation

// Key-value observing of an app's own properties. Swift on Linux has none, so simrewrite adds a `didSet` that calls `_simChanged` to each stored
// property that is `dynamic`, and tells `_simNamed` the name behind each key path that is given to `observe`.

private final class PropertyWatch: @unchecked Sendable {
  weak var object: AnyObject?
  let name: String, tell: (_SIMChange) -> Void
  init(_ object: AnyObject, _ name: String, _ tell: @escaping (_SIMChange) -> Void) { self.object = object; self.name = name; self.tell = tell }
}
public enum _SIMChange {
  /// Before a change that the app announces itself
  case will
  /// The old value, where it is known. A property that was nil has an old value: an optional without content.
  case did(old: Any?)
}
private let lock = NSRecursiveLock()
nonisolated(unsafe) private var watches: [ObjectIdentifier: [PropertyWatch]] = [:]
nonisolated(unsafe) private var names: [AnyKeyPath: String] = [:]
nonisolated(unsafe) private var isWatching = false  // stays true from the first watch on, so that other apps pay nothing

private func tell(_ object: AnyObject, _ name: String, _ change: _SIMChange) {
  guard isWatching else { return }
  let id = ObjectIdentifier(object)
  lock.lock()
  // An object that is gone may have left its address to this one.
  let all = watches[id]?.filter { $0.object === object } ?? []
  if watches[id] != nil { watches[id] = all.isEmpty ? nil : all }
  lock.unlock()
  for watch in all where watch.name == name { watch.tell(change) }
}
public func _simChanged<Value>(_ object: AnyObject, _ name: String, _ old: Value) {
  tell(object, name, .did(old: old))
  // Apps often keep the state of an operation in one property that isFinished and the others depend on. The queue waits to hear of them.
  if let operation = object as? Operation {
    if operation.isFinished { operation.didChangeValue(forKey: "isFinished") } else if operation.isReady { operation.didChangeValue(forKey: "isReady") }
  }
}
public func _simNamed<Root, Value>(_ path: KeyPath<Root, Value>, _ name: String) -> KeyPath<Root, Value> {
  lock.lock(); names[path] = name; lock.unlock()
  return path
}
public func _simName(of path: AnyKeyPath) -> String? { lock.lock(); defer { lock.unlock() }; return names[path] }

/// The value of a stored property. Nil if there is none of that name.
public func _simStored(_ object: AnyObject, _ path: String) -> Any? {
  var value: Any = object
  for part in path.split(separator: ".") {
    var mirror: Mirror? = Mirror(reflecting: value), found: Any?
    if mirror?.displayStyle == .optional { guard let inside = mirror!.children.first else { return value }; mirror = Mirror(reflecting: inside.value) }
    while let m = mirror, found == nil { found = m.children.first { $0.label == String(part) || $0.label == "_\(part)" }?.value; mirror = m.superclassMirror }
    guard let found else { return nil }
    value = found
  }
  return value
}
private final class Inner { var watch: NSKeyValueObservation? }
/// Tells about each change of a property, or of one further on, as in "player.rate".
public func _simWatch(_ object: AnyObject, _ path: String, _ tell: @escaping (_SIMChange) -> Void) -> NSKeyValueObservation {
  let parts = path.split(separator: ".", maxSplits: 1).map(String.init)
  guard let first = parts.first else { return NSKeyValueObservation {} }
  let inner = Inner()
  func follow(_ object: AnyObject) {
    guard parts.count > 1 else { return }
    var next = _simStored(object, first)
    if let n = next, Mirror(reflecting: n).displayStyle == .optional { next = Mirror(reflecting: n).children.first?.value }
    inner.watch = next.flatMap { type(of: $0) is AnyClass ? _simWatch($0 as AnyObject, parts[1], tell) : nil }
  }
  follow(object)
  let watch = PropertyWatch(object, first) { [weak object] change in
    guard parts.count > 1 else { return tell(change) }
    guard case .did = change, let object else { return }
    follow(object); tell(.did(old: nil))
  }
  let id = ObjectIdentifier(object)
  lock.lock(); isWatching = true; watches[id, default: []].append(watch); lock.unlock()
  return NSKeyValueObservation {
    lock.lock(); defer { lock.unlock() }
    inner.watch = nil
    watches[id]?.removeAll { $0 === watch }
    if watches[id]?.isEmpty == true { watches[id] = nil }
  }
}

/// Whether the property belongs to a class of the app, which simrewrite has made to tell about its changes. The classes of frameworks don't.
func tellsItself(_ object: AnyObject, _ path: String) -> Bool {
  let name = path.split(separator: ".").first.map(String.init) ?? ""
  var mirror: Mirror? = Mirror(reflecting: object)
  while let m = mirror {
    if m.children.contains(where: { $0.label == name || $0.label == "_\(name)" }) { return (m.subjectType as? AnyClass).map(isOfApp) ?? true }
    mirror = m.superclassMirror
  }
  // A property without storage, for which the class calls willChangeValue. In a class of a framework it may come from there.
  var type: AnyClass? = Swift.type(of: object)
  while let t = type, isOfApp(t) { type = _getSuperclass(t) }
  return type == nil || type == NSObject.self
}
@_silgen_name("dladdr") private func whereIs(_ address: UnsafeRawPointer?, _ info: UnsafeMutableRawPointer?) -> Int32
private let ownFolder = folder(of: #dsohandle)
private func folder(of address: UnsafeRawPointer) -> String? {
  var info: (file: UnsafePointer<CChar>?, base: UnsafeRawPointer?, name: UnsafePointer<CChar>?, place: UnsafeRawPointer?) = (nil, nil, nil, nil)
  guard whereIs(address, &info) != 0, let file = info.file else { return nil }
  return (String(cString: file) as NSString).deletingLastPathComponent
}
private func isOfApp(_ type: AnyClass) -> Bool {
  if String(reflecting: type).hasPrefix("Foundation.") { return false }
  let place = folder(of: unsafeBitCast(type, to: UnsafeRawPointer.self))
  return place == nil || place != ownFolder  // a generic class has no place in a file
}
func watchOwn<Object: NSObject, Value>(_ object: Object, _ keyPath: KeyPath<Object, Value>, _ name: String?, _ options: NSKeyValueObservingOptions,
                                               _ changeHandler: @escaping @Sendable (Object, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
  if options.contains(.initial) { changeHandler(object, NSKeyValueObservedChange(_newValue: options.contains(.new) ? object[keyPath: keyPath] : nil, oldValue: nil)) }
  guard let name else { return NSKeyValueObservation {} }
  var before: Value?
  return _simWatch(object, name) { [weak object] change in
    guard let object else { return }
    guard case .did(let old) = change else { if options.contains(.old) { before = object[keyPath: keyPath] }; return }
    let was = old.flatMap { $0 as? Value } ?? before
    before = nil
    changeHandler(object, NSKeyValueObservedChange(_newValue: options.contains(.new) ? object[keyPath: keyPath] : nil, oldValue: options.contains(.old) ? was : nil))
  }
}
extension NSObjectProtocol where Self: NSObject {
  /// For the app's own classes. A property has to be `dynamic`, as on iOS, or the class announces its changes itself.
  @_disfavoredOverload
  public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    watchOwn(self, keyPath, _simName(of: keyPath), options, changeHandler)
  }
  @_disfavoredOverload public func willChangeValue<Value>(for keyPath: KeyPath<Self, Value>) { _simName(of: keyPath).map { tell(self, $0, .will) } }
  @_disfavoredOverload public func didChangeValue<Value>(for keyPath: KeyPath<Self, Value>) { _simName(of: keyPath).map { tell(self, $0, .did(old: nil)) } }
  // Operation and Core Data's objects have their own. In an extension of NSObject these would stand in their way.
  @_disfavoredOverload public func willChangeValue(forKey key: String) { tell(self, key, .will) }
  @_disfavoredOverload public func didChangeValue(forKey key: String) { tell(self, key, .did(old: nil)) }
}
extension NSObjectProtocol where Self: UserDefaults {
  /// For the properties that apps add to UserDefaults. It says that something changed, but not what, so the value is compared.
  public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    let last = Last(self[keyPath: keyPath])
    if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last.value : nil, oldValue: nil)) }
    nonisolated(unsafe) let keyPath = keyPath
    nonisolated(unsafe) let token = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { [weak self] _ in
      guard let self else { return }
      let now = self[keyPath: keyPath]
      lock.lock(); let old = last.value, isSame = same(now, old); last.value = now; lock.unlock()
      if !isSame { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil)) }
    }
    return NSKeyValueObservation { NotificationCenter.default.removeObserver(token) }
  }
}
private final class Last<Value>: @unchecked Sendable { var value: Value; init(_ value: Value) { self.value = value } }
private func same<T>(_ a: T, _ b: T) -> Bool {
  func equal<E: Equatable>(_ x: E) -> Bool { (b as? E) == x }
  if let a = a as? any Equatable { return equal(a) }
  return String(reflecting: a) == String(reflecting: b)
}
