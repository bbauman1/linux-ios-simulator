import Foundation

// Sessions, which say what the app needs while they last, and CLMonitor, which watches places.

/// A stream that starts with how things are and goes on with each change.
public struct CLSequence<Element: Sendable>: AsyncSequence, Sendable {
  let make: @Sendable () -> AsyncStream<Element>
  public struct AsyncIterator: AsyncIteratorProtocol {
    var base: AsyncStream<Element>.AsyncIterator
    public mutating func next() async throws -> Element? { await base.next() }
  }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base: make().makeAsyncIterator()) }
}
extension Device {
  /// `value` now, and again when the permission or the place changes.
  static func changes<T: Sendable>(_ value: @escaping @Sendable () -> T) -> CLSequence<T> {
    CLSequence { AsyncStream { stream in
      let id = watch { stream.yield(value()) }
      stream.onTermination = { _ in unwatch(id) }
      stream.yield(value())
    } }
  }
  static var isAllowed: Bool { status == .authorizedAlways || status == .authorizedWhenInUse }
}

public final class CLServiceSession: Sendable {
  public enum AuthorizationRequirement: Int, Sendable { case none, whenInUse, always }
  public struct Diagnostic: Sendable {
    public let authorizationDenied: Bool, authorizationDeniedGlobally = false, authorizationRestricted = false, insufficientlyInUse = false, serviceSessionRequired = false
    public let fullAccuracyDenied = false, alwaysAuthorizationDenied: Bool, authorizationRequestInProgress: Bool
  }
  public typealias Diagnostics = CLSequence<Diagnostic>
  private let wanted: AuthorizationRequirement
  /// Asks for the permission if nobody has yet.
  public init(authorization: AuthorizationRequirement) {
    wanted = authorization
    switch authorization { case .none: break; case .whenInUse: Device.ask(.authorizedWhenInUse); case .always: Device.ask(.authorizedAlways) }
  }
  public convenience init(authorization: AuthorizationRequirement, fullAccuracyPurposeKey: String) { self.init(authorization: authorization) }
  public var diagnostics: Diagnostics {
    let wanted = wanted
    return Device.changes { let now = Device.status; return Diagnostic(authorizationDenied: now == .denied, alwaysAuthorizationDenied: wanted == .always && now != .authorizedAlways && now != .notDetermined, authorizationRequestInProgress: now == .notDetermined && wanted != .none) }
  }
  public func invalidate() {}
}
/// Apps here never go to the background for good, so this only keeps its place in the code.
public final class CLBackgroundActivitySession: Sendable {
  public struct Diagnostic: Sendable {
    public let authorizationDenied: Bool, authorizationDeniedGlobally = false, authorizationRestricted = false, insufficientlyInUse = false, serviceSessionRequired = false, authorizationRequestInProgress: Bool
  }
  public typealias Diagnostics = CLSequence<Diagnostic>
  public init() {}
  public var diagnostics: Diagnostics { Device.changes { Diagnostic(authorizationDenied: Device.status == .denied, authorizationRequestInProgress: Device.status == .notDetermined) } }
  public func invalidate() {}
}

public protocol CLCondition: Sendable {}
public enum CLMonitoringState: UInt, Sendable, Codable { case unknown, satisfied, unsatisfied, unmonitored }

/// Watches up to 20 places. An event comes when the device enters or leaves one, and for the first time once it is known which.
/// What it watches stays from one launch to the next, by the monitor's name. Beacons are never found.
public actor CLMonitor {
  public struct CircularGeographicCondition: CLCondition, Hashable {
    public let center: CLLocationCoordinate2D, radius: CLLocationDistance
    public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { self.center = center; self.radius = radius }
    public static func == (a: Self, b: Self) -> Bool { a.center.latitude == b.center.latitude && a.center.longitude == b.center.longitude && a.radius == b.radius }
    public func hash(into h: inout Hasher) { h.combine(center.latitude); h.combine(center.longitude); h.combine(radius) }
  }
  public struct BeaconIdentityCondition: CLCondition, Hashable {
    public let uuid: UUID, major: UInt16?, minor: UInt16?
    public init(uuid: UUID) { self.uuid = uuid; major = nil; minor = nil }
    public init(uuid: UUID, major: UInt16) { self.uuid = uuid; self.major = major; minor = nil }
    public init(uuid: UUID, major: UInt16, minor: UInt16) { self.uuid = uuid; self.major = major; self.minor = minor }
  }
  public struct Event: Sendable {
    public typealias State = CLMonitoringState
    public let identifier: String, state: State, date: Date, refinement: (any CLCondition)? = nil
    public var accuracyLimited: Bool { false }
    public var authorizationDenied: Bool { Device.status == .denied }
    public var authorizationDeniedGlobally: Bool { false }
    public var authorizationRequestInProgress: Bool { Device.status == .notDetermined }
    public var authorizationRestricted: Bool { false }
    public var conditionLimitExceeded = false, conditionUnsupported = false
    public var insufficientlyInUse: Bool { false }
    public var persistenceUnavailable: Bool { false }
    public var serviceSessionRequired: Bool { false }
  }
  public struct Record: Sendable { public let condition: any CLCondition, lastEvent: Event }
  public typealias Events = CLSequence<Event>

  private struct Kept: Codable { var circle: [Double]?, beacon: UUID?, major: UInt16?, minor: UInt16?, state: CLMonitoringState, date: Date }
  private let key: String
  private var records: [String: Record] = [:], order: [String] = []
  private var watcher: UUID?
  private let listeners = Listeners()
  /// Events that came before anyone listened wait for the first listener.
  private final class Listeners: @unchecked Sendable {
    private let lock = NSLock()
    private var all: [UUID: AsyncStream<Event>.Continuation] = [:], early: [Event] = []
    func send(_ event: Event) { lock.withLock { if all.isEmpty { early.append(event) } else { for one in all.values { one.yield(event) } } } }
    func add(_ stream: AsyncStream<Event>.Continuation) {
      let id = UUID()
      lock.withLock { all[id] = stream; for event in early { stream.yield(event) }; early = [] }
      stream.onTermination = { [weak self] _ in guard let self else { return }; self.lock.withLock { self.all[id] = nil } }
    }
  }
  public nonisolated let events: Events

  public init(_ name: String) async {
    key = "simulator.CLMonitor." + name
    let listeners = listeners
    events = CLSequence { AsyncStream { listeners.add($0) } }
    if let data = UserDefaults.standard.data(forKey: key), let kept = try? JSONDecoder().decode([String: Kept].self, from: data) {
      for (id, one) in kept.sorted(by: { $0.key < $1.key }) {
        let condition: any CLCondition
        if let c = one.circle, c.count == 3 { condition = CircularGeographicCondition(center: .init(latitude: c[0], longitude: c[1]), radius: c[2]) }
        else if let uuid = one.beacon { condition = one.major.map { major in one.minor.map { BeaconIdentityCondition(uuid: uuid, major: major, minor: $0) } ?? BeaconIdentityCondition(uuid: uuid, major: major) } ?? BeaconIdentityCondition(uuid: uuid) }
        else { continue }
        records[id] = Record(condition: condition, lastEvent: Event(identifier: id, state: one.state, date: one.date)); order.append(id)
      }
    }
    watcher = Device.watch { [weak self] in Task { await self?.look() } }
    look()
  }
  deinit { if let watcher { Device.unwatch(watcher) } }

  public var identifiers: [String] { order }
  public func record(for identifier: String) -> Record? { records[identifier] }
  public func add(_ condition: any CLCondition, identifier: String) { add(condition, identifier: identifier, assuming: .unknown) }
  public func add(_ condition: any CLCondition, identifier: String, assuming state: Event.State) {
    if records[identifier] == nil {
      if order.count >= 20 { var event = Event(identifier: identifier, state: .unmonitored, date: Date()); event.conditionLimitExceeded = true; return listeners.send(event) }
      order.append(identifier)
    }
    records[identifier] = Record(condition: condition, lastEvent: Event(identifier: identifier, state: state, date: Date()))
    save(); look()
  }
  public func remove(_ identifier: String) { records[identifier] = nil; order.removeAll { $0 == identifier }; save() }

  private func look() {
    guard Device.isAllowed, let here = Device.coordinate else { return }
    var changed = false
    for id in order {
      guard let record = records[id], let circle = record.condition as? CircularGeographicCondition else { continue }
      let isInside = CLCircularRegion(center: circle.center, radius: circle.radius, identifier: id).contains(here), state: Event.State = isInside ? .satisfied : .unsatisfied
      guard state != record.lastEvent.state else { continue }
      let event = Event(identifier: id, state: state, date: Date()); records[id] = Record(condition: circle, lastEvent: event); changed = true
      listeners.send(event)
    }
    if changed { save() }
  }
  private func save() {
    let kept = records.mapValues { one -> Kept in
      let c = one.condition as? CircularGeographicCondition, b = one.condition as? BeaconIdentityCondition
      return Kept(circle: c.map { [$0.center.latitude, $0.center.longitude, $0.radius] }, beacon: b?.uuid, major: b?.major, minor: b?.minor, state: one.lastEvent.state, date: one.lastEvent.date)
    }
    if let data = try? JSONEncoder().encode(kept) { UserDefaults.standard.set(data, forKey: key) }
  }
}
