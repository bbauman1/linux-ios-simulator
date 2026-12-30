@_exported import Foundation
@_exported import UserNotifications
import FoundationAdditions

// Live Activities live only in memory. Nothing shows them, because there is no lock screen and no Dynamic Island here.

public protocol ActivityAttributes: Decodable, Encodable { associatedtype ContentState: Decodable, Encodable, Hashable }
public struct ActivityContent<State: Codable & Hashable>: Sendable where State: Sendable {
  public var state: State, staleDate: Date?, relevanceScore: Double
  public init(state: State, staleDate: Date?, relevanceScore: Double = 0) { self.state = state; self.staleDate = staleDate; self.relevanceScore = relevanceScore }
}
extension ActivityContent: Equatable, Hashable {}
public enum ActivityState: String, Codable, Hashable, Sendable { case active, ended, dismissed, stale, pending }
public enum ActivityStyle: Hashable, Sendable { case standard, transient }
public struct PushType: Equatable, Sendable {
  let name: String
  public static let token = PushType(name: "token")
  public static func channel(_ id: String) -> PushType { PushType(name: id) }
}
public struct AlertConfiguration: Sendable {
  public struct AlertSound: Sendable { let name: String?; public static let `default` = AlertSound(name: nil); public static func named(_ name: String) -> AlertSound { AlertSound(name: name) } }
  public var title: LocalizedStringResource, body: LocalizedStringResource, sound: AlertSound
  public init(title: LocalizedStringResource, body: LocalizedStringResource, sound: AlertSound) { self.title = title; self.body = body; self.sound = sound }
}
public struct ActivityUIDismissalPolicy: Hashable, Sendable {
  let date: Date?
  public static let `default` = Self(date: Date(timeIntervalSinceNow: 4 * 3600)), immediate = Self(date: nil)
  public static func after(_ date: Date) -> Self { Self(date: date) }
}
public enum ActivityAuthorizationError: Error, Sendable {
  case attributesTooLarge, denied, globalMaximumExceeded, malformedActivityIdentifier, missingProcessIdentifier, persistenceFailure, reconnectNotPermitted, targetMaximumExceeded, unentitled, unsupported, unsupportedTarget, visibility
}
public final class ActivityAuthorizationInfo: @unchecked Sendable {
  public init() {}
  public var areActivitiesEnabled: Bool { true }
  public var frequentPushesEnabled: Bool { false }
  public var activityEnablementUpdates: AsyncStream<Bool> { AsyncStream { $0.yield(true) } }
}

private final class All: @unchecked Sendable {
  static let shared = All()
  let lock = NSLock()
  var activities: [AnyObject] = []
}
public final class Activity<Attributes: ActivityAttributes>: Identifiable, @unchecked Sendable where Attributes.ContentState: Sendable {
  public typealias ContentState = Attributes.ContentState
  public let id = UUID().uuidString, attributes: Attributes
  private let lock = NSLock()
  private var now: ActivityContent<ContentState>, state = ActivityState.active
  private var contentStreams: [AsyncStream<ActivityContent<ContentState>>.Continuation] = [], stateStreams: [AsyncStream<ActivityState>.Continuation] = []

  private init(_ attributes: Attributes, _ content: ActivityContent<ContentState>) { self.attributes = attributes; now = content }
  public static var activities: [Activity<Attributes>] { All.shared.lock.withLock { All.shared.activities.compactMap { $0 as? Activity<Attributes> } } }
  @discardableResult
  public static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType? = nil) throws -> Activity<Attributes> {
    let size = try JSONEncoder().encode(attributes).count + JSONEncoder().encode(content.state).count
    if size > 4096 { throw ActivityAuthorizationError.attributesTooLarge }
    let new = Activity(attributes, content)
    All.shared.lock.withLock { All.shared.activities.append(new) }
    return new
  }
  @discardableResult
  public static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType? = nil, style: ActivityStyle) throws -> Activity<Attributes> { try request(attributes: attributes, content: content, pushType: pushType) }
  @available(*, deprecated) @discardableResult
  public static func request(attributes: Attributes, contentState: ContentState, pushType: PushType? = nil) throws -> Activity<Attributes> {
    try request(attributes: attributes, content: ActivityContent(state: contentState, staleDate: nil), pushType: pushType)
  }

  public var content: ActivityContent<ContentState> { lock.withLock { now } }
  @available(*, deprecated) public var contentState: ContentState { content.state }
  public var activityState: ActivityState { lock.withLock { state == .active && now.staleDate.map { $0 < Date() } ?? false ? .stale : state } }
  public var pushToken: Data? { nil }
  public var pushTokenUpdates: AsyncStream<Data> { AsyncStream { _ in } }
  public static var pushToStartTokenUpdates: AsyncStream<Data> { AsyncStream { _ in } }
  public static var activityUpdates: AsyncStream<Activity<Attributes>> { AsyncStream { stream in for one in activities { stream.yield(one) } } }
  public var contentUpdates: AsyncStream<ActivityContent<ContentState>> { AsyncStream { stream in lock.withLock { contentStreams.append(stream); stream.yield(now) } } }
  public var activityStateUpdates: AsyncStream<ActivityState> { AsyncStream { stream in lock.withLock { stateStreams.append(stream); stream.yield(state) } } }

  public func update(_ content: ActivityContent<ContentState>, alertConfiguration: AlertConfiguration? = nil) async { change(content, nil) }
  public func update(_ content: ActivityContent<ContentState>, alertConfiguration: AlertConfiguration? = nil, timestamp: Date) async { change(content, nil) }
  @available(*, deprecated) public func update(using contentState: ContentState, alertConfiguration: AlertConfiguration? = nil) async { change(ActivityContent(state: contentState, staleDate: nil), nil) }
  public func end(_ content: ActivityContent<ContentState>?, dismissalPolicy: ActivityUIDismissalPolicy = .default) async {
    change(content, .ended)
    let wait = dismissalPolicy.date.map { $0.timeIntervalSinceNow } ?? 0
    if wait <= 0 { return dismiss() }
    DispatchQueue.global().asyncAfter(deadline: .now() + min(wait, 4 * 3600)) { self.dismiss() }
  }
  @available(*, deprecated) public func end(using contentState: ContentState? = nil, dismissalPolicy: ActivityUIDismissalPolicy = .default) async {
    await end(contentState.map { ActivityContent(state: $0, staleDate: nil) }, dismissalPolicy: dismissalPolicy)
  }
  private func dismiss() {
    change(nil, .dismissed)
    All.shared.lock.withLock { All.shared.activities.removeAll { $0 === self } }
    lock.withLock { contentStreams.forEach { $0.finish() }; stateStreams.forEach { $0.finish() }; contentStreams = []; stateStreams = [] }
  }
  private func change(_ content: ActivityContent<ContentState>?, _ next: ActivityState?) {
    lock.withLock {
      guard state == .active || next == .dismissed else { return }
      if let content { now = content; for stream in contentStreams { stream.yield(content) } }
      if let next, next != state { state = next; for stream in stateStreams { stream.yield(next) } }
    }
  }
}
