// Names of ActivityKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ActivityKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("ActivityKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension Activity {
  public static var pushToStartToken: Data? { nil }
}
extension ActivityAttributes {
}
extension PushType {
  public static var token: PushType { var it = PushType(); it._which = "token"; return it }
  public static func channel(_ a: String) -> PushType { _idle(); return PushType() }
}
extension AlertConfiguration {
  public init(title: LocalizedStringResource, body: LocalizedStringResource, sound: AlertConfiguration.AlertSound) { self.title = title; self.body = body; self.sound = sound }
}
extension AlertConfiguration.AlertSound {
  public static var `default`: AlertConfiguration.AlertSound { var it = AlertSound(); it._which = "default"; return it }
  public static func named(_ a: String) -> AlertConfiguration.AlertSound { _idle(); return AlertConfiguration.AlertSound() }
}
extension ActivityUIDismissalPolicy {
  public static var `default`: ActivityUIDismissalPolicy { var it = ActivityUIDismissalPolicy(); it._which = "default"; return it }
  public static var immediate: ActivityUIDismissalPolicy { var it = ActivityUIDismissalPolicy(); it._which = "immediate"; return it }
  public static func after(_ a: Date) -> ActivityUIDismissalPolicy { _idle(); return ActivityUIDismissalPolicy() }
}
extension Activity { public struct ContentUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension Activity { public struct ActivityStateUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension Activity { public struct PushTokenUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension ActivityAuthorizationInfo { public struct ActivityEnablementUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Bool
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Bool? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension ActivityAuthorizationInfo { public struct FrequentPushEnablementUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Bool
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Bool? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension Activity { public struct ActivityUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
extension Activity { public struct ContentStateUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { _idle(); return AsyncIterator() }
  init() {}
} }
