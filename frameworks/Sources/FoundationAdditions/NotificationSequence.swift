import Foundation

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
  /// Apple's asks for a sendable object. Here a class on the main actor that inherits from NSObject doesn't count as one.
  public func notifications(named name: Notification.Name, object: AnyObject? = nil) -> Notifications { Notifications(self, name, object) }
}
