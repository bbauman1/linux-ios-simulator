import Dispatch
import Foundation

extension NSError {
  public typealias UserInfoKey = NSString
  /// Apple's NSError() is an error too, though one that says nothing. An extension can't add init(), but this answers to the same call.
  public convenience init(_simulator: Void = ()) { self.init(domain: "", code: 0) }
}

public struct NSKeyValueObservingOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let new = Self(rawValue: 1), old = Self(rawValue: 2), initial = Self(rawValue: 4), prior = Self(rawValue: 8)
}
public struct NSKeyValueChangeKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let kindKey = Self(rawValue: "kind"), newKey = Self(rawValue: "new"), oldKey = Self(rawValue: "old"), indexesKey = Self(rawValue: "indexes"), notificationIsPriorKey = Self(rawValue: "notificationIsPrior")
}
public enum NSKeyValueChange: UInt, Sendable { case setting = 1, insertion, removal, replacement }
public struct NSKeyValueObservedChange<Value> {
  public let newValue: Value?, oldValue: Value?
  public let isPrior = false
  public init(_newValue: Value?, oldValue: Value?) { newValue = _newValue; self.oldValue = oldValue }
}
extension NSKeyValueObservedChange: Sendable where Value: Sendable {}
public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
  private let lock = NSLock()
  private var stop: (() -> Void)?
  /// Other modules make these for objects that tell their watchers themselves.
  public init(_stop: @escaping () -> Void) { stop = _stop }
  deinit { invalidate() }
  public func invalidate() {
    lock.lock(); defer { lock.unlock() }
    stop?(); stop = nil
  }
}
extension NSObjectProtocol where Self: Progress {
  public func observe<Value: Equatable & Sendable>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    poll(self, keyPath, options, changeHandler)
  }
}
extension NSObjectProtocol where Self: OperationQueue {
  /// Apps watch `operations` and `operationCount`, for example to see that all work is done.
  public func observe<Value: Equatable>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    poll(self, keyPath, options, changeHandler)
  }
}
extension NSObjectProtocol where Self: NSObject {
  /// Every other object. An app's own classes tell about their changes (PropertyWatching.swift), and those of frameworks, such as a Bluetooth
  /// manager, are asked again and again.
  @_disfavoredOverload public func observe<Value: Equatable>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    nonisolated(unsafe) let changeHandler = changeHandler
    if let name = _simName(of: keyPath), tellsItself(self, name) { return watchOwn(self, keyPath, name, options) { changeHandler($0, $1) } }
    return poll(self, keyPath, options, on: .main) { changeHandler($0, $1) }
  }
}
/// Nothing tells us when a Progress or an OperationQueue of Linux Foundation changes, so this looks ten times a second. Changes in between
/// arrive as one.
private func poll<Object: NSObject, Value: Equatable>(_ object: Object, _ keyPath: KeyPath<Object, Value>, _ options: NSKeyValueObservingOptions, on queue: DispatchQueue = .global(qos: .utility),
                                                      _ changeHandler: @escaping @Sendable (Object, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
  let watch = Watch(object[keyPath: keyPath])
  if options.contains(.initial) { changeHandler(object, NSKeyValueObservedChange(_newValue: options.contains(.new) ? watch.last : nil, oldValue: nil)) }
  let timer = DispatchSource.makeTimerSource(queue: queue)
  nonisolated(unsafe) let keyPath = keyPath, held = Watched(object)
  timer.setEventHandler {
    guard let object = held.object else { timer.cancel(); return }
    let now = object[keyPath: keyPath], old = watch.last
    // Asked after the value was read, so a change made after `invalidate()` is never told.
    guard now != old, !timer.isCancelled else { return }
    watch.last = now
    changeHandler(object, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
  }
  timer.schedule(deadline: .now() + 0.1, repeating: 0.1)
  timer.resume()
  return NSKeyValueObservation { timer.cancel() }
}
private final class Watched<Object: AnyObject>: @unchecked Sendable { weak var object: Object?; init(_ object: Object) { self.object = object } }
/// Only the timer's queue touches it.
private final class Watch<Value>: @unchecked Sendable { var last: Value; init(_ value: Value) { last = value } }
extension DispatchSource { public typealias DispatchSourceHandler = () -> Void }
