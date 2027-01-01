// Notifications as types of their own, since iOS 26: NotificationCenter.MainActorMessage and AsyncMessage.
// A message and the notification of its name reach each other's observers, as on iOS.
import FoundationEssentials

private let messageKey = "_SIMMessage"

extension NSNotificationCenter {
  /// A message that is posted and received on the main actor.
  public protocol MainActorMessage: SendableMetatype {
    associatedtype Subject
    static var name: Notification.Name { get }
    @MainActor static func makeMessage(_ notification: Notification) -> Self?
    @MainActor static func makeNotification(_ message: Self) -> Notification
  }
  /// A message that can be posted and received anywhere.
  public protocol AsyncMessage: Sendable {
    associatedtype Subject
    static var name: Notification.Name { get }
    static func makeMessage(_ notification: Notification) -> Self?
    static func makeNotification(_ message: Self) -> Notification
  }
  /// Gives a message a short name, such as `.willEnterForeground`.
  public protocol MessageIdentifier {
    associatedtype MessageType
  }
  public struct BaseMessageIdentifier<MessageType>: MessageIdentifier, Sendable {
    public init() where MessageType: MainActorMessage {}
    public init() where MessageType: AsyncMessage {}
  }

  /// Observing ends when the last copy of the token goes away, or with removeObserver(_:).
  public struct ObservationToken: Hashable, Sendable {
    final class Link: @unchecked Sendable {
      let center: NSNotificationCenter
      private let lock = NSLock()
      private var observer: Any?
      init(_ center: NSNotificationCenter, _ observer: Any) { self.center = center; self.observer = observer }
      func end() {
        lock.lock(); let old = observer; observer = nil; lock.unlock()
        if let old { center.removeObserver(old) }
      }
      deinit { end() }
    }
    let link: Link
    public static func == (a: Self, b: Self) -> Bool { a.link === b.link }
    public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(link)) }
  }
  public func removeObserver(_ token: ObservationToken) { token.link.end() }
}

extension NSNotificationCenter.MainActorMessage {
  public static var name: Notification.Name { .init(String(reflecting: Self.self)) }
  @MainActor public static func makeMessage(_ notification: Notification) -> Self? { nil }
  @MainActor public static func makeNotification(_ message: Self) -> Notification { Notification(name: name) }
}
extension NSNotificationCenter.AsyncMessage {
  public static var name: Notification.Name { .init(String(reflecting: Self.self)) }
  public static func makeMessage(_ notification: Notification) -> Self? { nil }
  public static func makeNotification(_ message: Self) -> Notification { Notification(name: name) }
}

/// Carries what isn't Sendable into a closure that runs at once, on the same thread.
private struct Carried<Value>: @unchecked Sendable { let value: Value }

extension NSNotificationCenter {
  private func observe(_ name: Notification.Name, _ subject: Any?, _ body: @escaping @Sendable (Notification) -> Void) -> ObservationToken {
    ObservationToken(link: .init(self, addObserver(forName: name, object: subject, queue: nil, using: body)))
  }
  private func post(_ notification: Notification, _ message: Any, _ subject: Any?) {
    var info = notification.userInfo ?? [:]
    info[messageKey] = message
    post(name: notification.name, object: subject ?? notification.object, userInfo: info)
  }

  // On the main actor
  private func observe<Message: MainActorMessage>(_: Message.Type, _ subject: Any?, _ body: @escaping @MainActor (Message) -> Void) -> ObservationToken {
    observe(Message.name, subject) { note in
      let note = Carried(value: note)
      let run: @MainActor @Sendable () -> Void = {
        if let message = note.value.userInfo?[messageKey] as? Message ?? Message.makeMessage(note.value) { body(message) }
      }
      if Thread.isMainThread { MainActor.assumeIsolated(run) } else { Task { @MainActor in run() } }
    }
  }
  public func addObserver<Identifier: MessageIdentifier, Message: MainActorMessage>(
    of subject: Message.Subject, for identifier: Identifier, using observer: @escaping @MainActor (Message) -> Void
  ) -> ObservationToken where Identifier.MessageType == Message, Message.Subject: AnyObject { observe(Message.self, subject, observer) }
  public func addObserver<Identifier: MessageIdentifier, Message: MainActorMessage>(
    of subject: Message.Subject.Type, for identifier: Identifier, using observer: @escaping @MainActor (Message) -> Void
  ) -> ObservationToken where Identifier.MessageType == Message { observe(Message.self, nil, observer) }
  public func addObserver<Message: MainActorMessage>(
    of subject: Message.Subject? = nil, for messageType: Message.Type, using observer: @escaping @MainActor (Message) -> Void
  ) -> ObservationToken where Message.Subject: AnyObject { observe(Message.self, subject, observer) }
  @MainActor public func post<Message: MainActorMessage>(_ message: Message, subject: Message.Subject) where Message.Subject: AnyObject {
    post(Message.makeNotification(message), message, subject)
  }
  @MainActor public func post<Message: MainActorMessage>(_ message: Message, subject: Message.Subject.Type = Message.Subject.self) {
    post(Message.makeNotification(message), message, nil)
  }

  // Anywhere. Messages arrive one after the other, in the order in which they were posted.
  private func observe<Message: AsyncMessage>(_: Message.Type, _ subject: Any?, _ body: @escaping @Sendable (Message) async -> Void) -> ObservationToken {
    let (stream, feed) = AsyncStream.makeStream(of: Message.self)
    Task { for await message in stream { await body(message) } }
    let end = Ending { feed.finish() }
    return observe(Message.name, subject) { note in
      _ = end
      if let message = note.userInfo?[messageKey] as? Message ?? Message.makeMessage(note) { feed.yield(message) }
    }
  }
  public func addObserver<Identifier: MessageIdentifier, Message: AsyncMessage>(
    of subject: Message.Subject, for identifier: Identifier, using observer: @escaping @Sendable (Message) async -> Void
  ) -> ObservationToken where Identifier.MessageType == Message, Message.Subject: AnyObject { observe(Message.self, subject, observer) }
  public func addObserver<Identifier: MessageIdentifier, Message: AsyncMessage>(
    of subject: Message.Subject.Type, for identifier: Identifier, using observer: @escaping @Sendable (Message) async -> Void
  ) -> ObservationToken where Identifier.MessageType == Message { observe(Message.self, nil, observer) }
  public func addObserver<Message: AsyncMessage>(
    of subject: Message.Subject? = nil, for messageType: Message.Type, using observer: @escaping @Sendable (Message) async -> Void
  ) -> ObservationToken where Message.Subject: AnyObject { observe(Message.self, subject, observer) }
  public func post<Message: AsyncMessage>(_ message: Message, subject: Message.Subject) where Message.Subject: AnyObject {
    post(Message.makeNotification(message), message, subject)
  }
  public func post<Message: AsyncMessage>(_ message: Message, subject: Message.Subject.Type = Message.Subject.self) {
    post(Message.makeNotification(message), message, nil)
  }

  private func messages<Message: AsyncMessage>(_: Message.Type, _ subject: Any?, _ limit: Int) -> AsyncStream<Message> {
    let (stream, feed) = AsyncStream.makeStream(of: Message.self, bufferingPolicy: .bufferingNewest(limit))
    let token = observe(Message.name, subject) { note in
      if let message = note.userInfo?[messageKey] as? Message ?? Message.makeMessage(note) { feed.yield(message) }
    }
    feed.onTermination = { _ in token.link.end() }
    return stream
  }
  public func messages<Identifier: MessageIdentifier, Message: AsyncMessage>(
    of subject: Message.Subject, for identifier: Identifier, bufferSize limit: Int = 10
  ) -> some AsyncSequence<Message, Never> where Identifier.MessageType == Message, Message.Subject: AnyObject { messages(Message.self, subject, limit) }
  public func messages<Identifier: MessageIdentifier, Message: AsyncMessage>(
    of subject: Message.Subject.Type, for identifier: Identifier, bufferSize limit: Int = 10
  ) -> some AsyncSequence<Message, Never> where Identifier.MessageType == Message { messages(Message.self, nil, limit) }
  public func messages<Message: AsyncMessage>(
    of subject: Message.Subject? = nil, for messageType: Message.Type, bufferSize limit: Int = 10
  ) -> some AsyncSequence<Message, Never> where Message.Subject: AnyObject { messages(Message.self, subject, limit) }
}

/// Runs its closure when the last one holding it lets go.
private final class Ending: Sendable {
  let body: @Sendable () -> Void
  init(_ body: @escaping @Sendable () -> Void) { self.body = body }
  deinit { body() }
}
