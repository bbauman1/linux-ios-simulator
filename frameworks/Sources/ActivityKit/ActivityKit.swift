@_exported import Foundation
@_exported import UserNotifications
import FoundationAdditions
import notify

// The app keeps its Live Activities in Library/ActivityKit of its home folder, so that they outlive it, as on iOS, and so that its widgets can show them.
// There is no lock screen and no Dynamic Island here.
public struct _StoredActivity<Attributes: ActivityAttributes>: Codable {
  public var id: String, attributes: Attributes, state: Attributes.ContentState, stale: Date?, score: Double
  static var folder: URL { URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/ActivityKit/\(Attributes.self)") }
  var file: URL { Self.folder.appendingPathComponent(id + ".json") }
  public static func all(of type: Attributes.Type) -> [_StoredActivity] {
    let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
    return files.filter { $0.pathExtension == "json" }.sorted { ($0.lastPathComponent) < ($1.lastPathComponent) }.compactMap { try? JSONDecoder().decode(_StoredActivity.self, from: Data(contentsOf: $0)) }
  }
  func write() {
    try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
    try? JSONEncoder().encode(self).write(to: file, options: .atomic); _ = notify_post("tapsim.activities")
  }
  func remove() { try? FileManager.default.removeItem(at: file); _ = notify_post("tapsim.activities") }
}

public protocol ActivityAttributes: Decodable, Encodable { associatedtype ContentState: Decodable, Encodable, Hashable }
public struct ActivityContent<State: Codable & Hashable> {
  public var state: State, staleDate: Date?, relevanceScore: Double
  public init(state: State, staleDate: Date?, relevanceScore: Double = 0) { self.state = state; self.staleDate = staleDate; self.relevanceScore = relevanceScore }
}
extension ActivityContent: Equatable, Hashable {}
extension ActivityContent: Sendable where State: Sendable {}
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
public enum ActivityAuthorizationError: Error, Sendable, LocalizedError {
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
  var activities: [AnyObject] = [], read: Set<String> = []
}
public final class Activity<Attributes: ActivityAttributes>: Identifiable, @unchecked Sendable {
  public typealias ContentState = Attributes.ContentState
  public let id: String, attributes: Attributes
  private let lock = NSLock()
  private var now: ActivityContent<ContentState>, state = ActivityState.active
  private var contentStreams: [AsyncStream<ActivityContent<ContentState>>.Continuation] = [], stateStreams: [AsyncStream<ActivityState>.Continuation] = []

  private init(_ attributes: Attributes, _ content: ActivityContent<ContentState>, _ id: String = UUID().uuidString) { self.attributes = attributes; now = content; self.id = id }
  private var stored: _StoredActivity<Attributes> { let it = content; return .init(id: id, attributes: attributes, state: it.state, stale: it.staleDate, score: it.relevanceScore) }
  public static var activities: [Activity<Attributes>] {
    All.shared.lock.withLock {
      // Those that an earlier start of the app left
      if All.shared.read.insert("\(Attributes.self)").inserted { All.shared.activities += _StoredActivity.all(of: Attributes.self).map { Activity($0.attributes, ActivityContent(state: $0.state, staleDate: $0.stale, relevanceScore: $0.score), $0.id) } }
      return All.shared.activities.compactMap { $0 as? Activity<Attributes> }
    }
  }
  @discardableResult
  public static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType? = nil) throws -> Activity<Attributes> { try request(attributes: attributes, content: content, pushType: pushType, isPending: false) }
  private static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType?, isPending: Bool) throws -> Activity<Attributes> {
    let size = try JSONEncoder().encode(attributes).count + JSONEncoder().encode(content.state).count
    if size > 4096 { throw ActivityAuthorizationError.attributesTooLarge }
    let new = Activity(attributes, content)
    if isPending { new.state = .pending }
    _ = activities; All.shared.lock.withLock { All.shared.activities.append(new) }; if !isPending { new.stored.write() }
    return new
  }
  @discardableResult
  public static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType? = nil, style: ActivityStyle) throws -> Activity<Attributes> { try request(attributes: attributes, content: content, pushType: pushType) }
  /// From iOS 26 on. Until it starts, the activity is pending. It only starts while the app is open.
  @discardableResult
  public static func request(attributes: Attributes, content: ActivityContent<ContentState>, pushType: PushType? = nil, style: ActivityStyle = .standard, alertConfiguration: AlertConfiguration, start: Date) throws -> Activity<Attributes> {
    let wait = start.timeIntervalSinceNow
    guard wait > 0 else { return try request(attributes: attributes, content: content, pushType: pushType) }
    let new = try request(attributes: attributes, content: content, pushType: pushType, isPending: true)
    DispatchQueue.global().asyncAfter(deadline: .now() + wait) { new.start() }
    return new
  }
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
  private func start() {
    let starts = lock.withLock {
      guard state == .pending else { return false }
      state = .active; for stream in stateStreams { stream.yield(.active) }; return true
    }
    if starts { stored.write() }
  }
  private func dismiss() {
    change(nil, .dismissed); stored.remove()
    All.shared.lock.withLock { All.shared.activities.removeAll { $0 === self } }
    lock.withLock { contentStreams.forEach { $0.finish() }; stateStreams.forEach { $0.finish() }; contentStreams = []; stateStreams = [] }
  }
  private func change(_ content: ActivityContent<ContentState>?, _ next: ActivityState?) {
    var changed = false; defer { if changed, activityState != .pending { stored.write() } }
    lock.withLock {
      guard state == .active || state == .pending || next == .dismissed else { return }; changed = content != nil
      if let content { now = content; for stream in contentStreams { stream.yield(content) } }
      if let next, next != state { state = next; for stream in stateStreams { stream.yield(next) } }
    }
  }
}
