import Combine
import Foundation
import FoundationAdditions

/// What apps watch with observe(_:) or publisher(for:). Linux Foundation has no key-value observing, so these classes tell their watchers themselves.
open class _AVObject: NSObject, @unchecked Sendable {
  fileprivate final class Watcher { weak var token: NSKeyValueObservation?; let look: () -> Void; init(_ look: @escaping () -> Void) { self.look = look } }
  fileprivate let lock = NSRecursiveLock()
  fileprivate var watchers: [Int: Watcher] = [:], next = 0
  /// The object whose watchers may reach into this one, as with \.currentItem?.status
  weak var owner: _AVObject?
  func changed() {
    lock.lock(); let all = watchers.sorted { $0.key < $1.key }.map(\.value); lock.unlock()
    for w in all { w.look() }
    owner?.changed()
  }
  fileprivate func remove(_ n: Int) { lock.lock(); watchers[n] = nil; lock.unlock() }
}
public protocol _AVObserved: _AVObject {}
extension _AVObject: _AVObserved {}

private func same<T>(_ a: T, _ b: T) -> Bool {
  func equal<E: Equatable>(_ x: E) -> Bool { x == (b as! E) }
  if let a = a as? any Equatable { return equal(a) }
  let x = Mirror(reflecting: a), y = Mirror(reflecting: b)
  if x.displayStyle == .optional { return x.children.isEmpty && y.children.isEmpty || !x.children.isEmpty && !y.children.isEmpty && x.children.first!.value as AnyObject === y.children.first!.value as AnyObject }
  return false
}
extension _AVObserved {
  public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    var last = self[keyPath: keyPath]
    if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
    lock.lock(); let n = next; next += 1
    watchers[n] = .init { [weak self] in
      guard let self else { return }
      let now = self[keyPath: keyPath], old = last
      guard !same(now, old) else { return }
      last = now
      changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
    }
    lock.unlock()
    return NSKeyValueObservation { [weak self] in self?.remove(n) }
  }
  public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
    nonisolated(unsafe) let path = keyPath
    return Deferred { [self] in
      let subject = PassthroughSubject<Value, Never>()
      nonisolated(unsafe) let send = subject
      let watch = observe(path, options: [.new]) { o, _ in send.send(o[keyPath: path]) }
      let changes = subject.handleEvents(receiveCancel: { watch.invalidate() })
      return options.contains(.initial) ? changes.prepend(self[keyPath: path]).eraseToAnyPublisher() : changes.eraseToAnyPublisher()
    }.eraseToAnyPublisher()
  }
}
