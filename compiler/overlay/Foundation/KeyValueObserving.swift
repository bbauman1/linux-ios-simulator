// Key-value observing with Swift key paths.

public struct NSKeyValueObservedChange<Value> {
  public typealias Kind = NSKeyValueChange
  public let kind: Kind
  /// Only there when asked for with .new and .old.
  public let newValue: Value?, oldValue: Value?
  public let indexes: IndexSet?
  public let isPrior: Bool
}
extension NSKeyValueObservedChange {
  /// For objects that tell their watchers themselves
  public init(_newValue: Value?, oldValue: Value?) { self.init(kind: .setting, newValue: _newValue, oldValue: oldValue, indexes: nil, isPrior: false) }
}
extension NSKeyValueObservedChange: @unchecked Sendable where Value: Sendable {}

/// Observes until it is invalidated or released.
public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
  private let lock = NSLock(), path: String, callback: (NSObject, [NSKeyValueChangeKey: Any]) -> Void
  private weak var object: NSObject?
  private var stop: (() -> Void)?
  // What the object is called by, for removing the observer after the weak reference is gone.
  private var active = true

  fileprivate init(_ object: NSObject, _ path: String, _ options: NSKeyValueObservingOptions, _ callback: @escaping (NSObject, [NSKeyValueChangeKey: Any]) -> Void) {
    self.object = object; self.path = path; self.callback = callback
    super.init()
    object.addObserver(self, forKeyPath: path, options: options, context: nil)
  }
  /// Other modules make these for objects that tell their watchers themselves.
  public init(_stop: @escaping () -> Void) { stop = _stop; path = ""; callback = { _, _ in }; super.init() }
  public override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
    guard lock.withLock({ active }), let object = object as? NSObject else { return }
    callback(object, change ?? [:])
  }
  public func invalidate() {
    guard lock.withLock({ defer { active = false }; return active }) else { return }
    object?.removeObserver(self, forKeyPath: path)
    stop?(); stop = nil
  }
  deinit { invalidate() }
}

extension AnyKeyPath {
  fileprivate var observable: String {
    guard let path = _kvcKeyPathString else { fatalError("Could not extract a String from KeyPath \(self): the property has to be @objc dynamic") }
    // Operations tell about these by their getters' names, and queues wait for that. Apple's take both.
    if type(of: self).rootType is Operation.Type, ["ready", "executing", "finished", "cancelled", "asynchronous", "concurrent"].contains(path) { return "is" + path.capitalized }
    return path
  }
}

public protocol _KeyValueCodingAndObserving {}
extension NSObject: _KeyValueCodingAndObserving {}
extension _KeyValueCodingAndObserving where Self: NSObject {
  public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    NSKeyValueObservation(self, keyPath.observable, options) { object, change in
      func value(_ key: NSKeyValueChangeKey) -> Value? {
        guard let x = change[key] else { return nil }
        // Nil arrives as NSNull. For an optional property that is a value: some(nil).
        if x is NSNull, let none = Optional<Any>.none as? Value { return none }
        return x as? Value
      }
      changeHandler(object as! Self, NSKeyValueObservedChange(
        kind: (change[.kindKey] as? NSNumber).flatMap { NSKeyValueChange(rawValue: $0.uintValue) } ?? .setting,
        newValue: value(.newKey), oldValue: value(.oldKey), indexes: (change[.indexesKey] as? NSIndexSet).map { $0 as IndexSet },
        isPrior: (change[.notificationIsPriorKey] as? NSNumber)?.boolValue ?? false))
    }
  }
  public func willChangeValue<Value>(for keyPath: KeyPath<Self, Value>) { willChangeValue(forKey: keyPath.observable) }
  public func didChangeValue<Value>(for keyPath: KeyPath<Self, Value>) { didChangeValue(forKey: keyPath.observable) }
  public func willChange<Value>(_ kind: NSKeyValueChange, valuesAt indexes: IndexSet, for keyPath: KeyPath<Self, Value>) { willChange(kind, valuesAt: indexes, forKey: keyPath.observable) }
  public func didChange<Value>(_ kind: NSKeyValueChange, valuesAt indexes: IndexSet, for keyPath: KeyPath<Self, Value>) { didChange(kind, valuesAt: indexes, forKey: keyPath.observable) }
}
