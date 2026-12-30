import Dispatch
import Foundation

extension NSError {
  public typealias UserInfoKey = String
  /// Apple's NSError() is an error too, though one that says nothing. An extension can't add init(), but this answers to the same call.
  public convenience init(_simulator: Void = ()) { self.init(domain: "", code: 0) }
}

public struct NSKeyValueObservingOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let new = Self(rawValue: 1), old = Self(rawValue: 2), initial = Self(rawValue: 4), prior = Self(rawValue: 8)
}
public struct NSKeyValueObservedChange<Value> {
  public let newValue: Value?, oldValue: Value?
  public let isPrior = false
}
extension NSKeyValueObservedChange: Sendable where Value: Sendable {}
public final class NSKeyValueObservation: NSObject, @unchecked Sendable {
  private let lock = NSLock()
  private var timer: DispatchSourceTimer?
  init(_ timer: DispatchSourceTimer) { self.timer = timer }
  deinit { invalidate() }
  public func invalidate() {
    lock.lock(); defer { lock.unlock() }
    timer?.cancel(); timer = nil
  }
}
extension NSObjectProtocol where Self: Progress {
  /// Nothing tells us when a Progress of Linux Foundation changes, so this looks ten times a second. Changes in between arrive as one.
  public func observe<Value: Equatable & Sendable>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    let watch = Watch(self[keyPath: keyPath])
    if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(newValue: options.contains(.new) ? watch.last : nil, oldValue: nil)) }
    let timer = DispatchSource.makeTimerSource(queue: .global(qos: .utility))
    nonisolated(unsafe) let keyPath = keyPath
    timer.setEventHandler { [weak self] in
      guard let self else { timer.cancel(); return }
      let now = self[keyPath: keyPath], old = watch.last
      guard now != old else { return }
      watch.last = now
      changeHandler(self, NSKeyValueObservedChange(newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
    }
    timer.schedule(deadline: .now() + 0.1, repeating: 0.1)
    timer.resume()
    return NSKeyValueObservation(timer)
  }
}
/// Only the timer's queue touches it.
private final class Watch<Value>: @unchecked Sendable { var last: Value; init(_ value: Value) { last = value } }
