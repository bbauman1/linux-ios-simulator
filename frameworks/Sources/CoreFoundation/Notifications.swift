import Foundation

/// A center for notifications without objects. Both centers reach this process only: here no other process sends or listens.
public final class CFNotificationCenter: @unchecked Sendable {
  fileprivate struct Watcher { let observer: UnsafeRawPointer?, call: CFNotificationCallback, name: String?, object: UnsafeRawPointer? }
  fileprivate let lock = NSLock()
  fileprivate var watchers: [Watcher] = []
  fileprivate let ignoresObjects: Bool
  fileprivate init(ignoresObjects: Bool) { self.ignoresObjects = ignoresObjects }
  fileprivate static let local = CFNotificationCenter(ignoresObjects: false), darwin = CFNotificationCenter(ignoresObjects: true)
}
public struct CFNotificationName: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public typealias CFNotificationCallback = @Sendable (CFNotificationCenter?, UnsafeMutableRawPointer?, CFNotificationName?, UnsafeRawPointer?, CFDictionary?) -> Void
public enum CFNotificationSuspensionBehavior: Int, Sendable { case drop = 1, coalesce, hold, deliverImmediately }

public func CFNotificationCenterGetLocalCenter() -> CFNotificationCenter! { .local }
public func CFNotificationCenterGetDarwinNotifyCenter() -> CFNotificationCenter! { .darwin }
public func CFNotificationCenterAddObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ callBack: CFNotificationCallback!, _ name: CFString!, _ object: UnsafeRawPointer!, _ suspensionBehavior: CFNotificationSuspensionBehavior) {
  guard let callBack else { return }
  center.lock.withLock { center.watchers.append(.init(observer: observer, call: callBack, name: name.map { $0 as String }, object: center.ignoresObjects ? nil : object)) }
}
public func CFNotificationCenterRemoveObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!) {
  let name = name.map { $0.rawValue as String }
  center.lock.withLock { center.watchers.removeAll { $0.observer == observer && (name == nil || $0.name == name) && (object == nil || center.ignoresObjects || $0.object == object) } }
}
public func CFNotificationCenterRemoveEveryObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!) {
  center.lock.withLock { center.watchers.removeAll { $0.observer == observer } }
}
/// Darwin's center tells its observers on the main run loop, and only the name. The local one tells them before this returns.
public func CFNotificationCenterPostNotification(_ center: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ userInfo: CFDictionary!, _ deliverImmediately: Bool) {
  let text = name.rawValue as String
  let found = center.lock.withLock { center.watchers.filter { ($0.name == nil || $0.name == text) && ($0.object == nil || $0.object == object) } }
  for w in found {
    let observer = UnsafeMutableRawPointer(mutating: w.observer)
    if center.ignoresObjects {
      nonisolated(unsafe) let w = w, observer = observer, name = name
      DispatchQueue.main.async { w.call(center, observer, name, nil, nil) }
    } else { w.call(center, observer, name, object, userInfo) }
  }
}
