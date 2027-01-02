@_exported import Foundation
@_exported import SwiftUI
import ActivityKit
import AppIntents
import FoundationAdditions

/// An alarm or a timer of the app.
public struct Alarm: Identifiable, Codable, Equatable, Sendable {
  public enum State: String, Codable, Sendable { case scheduled, countdown, paused, alerting }
  /// How long it counts down before the alert, and again after "snooze" or "repeat".
  public struct CountdownDuration: Codable, Hashable, Sendable {
    public var preAlert: TimeInterval?, postAlert: TimeInterval?
    public init(preAlert: TimeInterval?, postAlert: TimeInterval?) { self.preAlert = preAlert; self.postAlert = postAlert }
  }
  public enum Schedule: Codable, Hashable, Sendable {
    case fixed(Date), relative(Relative)
    public struct Relative: Codable, Hashable, Sendable {
      public struct Time: Codable, Hashable, Sendable { public var hour: Int, minute: Int; public init(hour: Int, minute: Int) { self.hour = hour; self.minute = minute } }
      public enum Recurrence: Codable, Hashable, Sendable { case never, weekly([Locale.Weekday]) }
      public var time: Time, repeats: Recurrence
      public init(time: Time, repeats: Recurrence = .never) { self.time = time; self.repeats = repeats }
    }
    /// The first time after this moment.
    public func next(after now: Date, _ calendar: Calendar = .current) -> Date? {
      switch self {
      case .fixed(let date): return date
      case .relative(let it):
        var parts = DateComponents(hour: it.time.hour, minute: it.time.minute, second: 0)
        guard case .weekly(let days) = it.repeats, !days.isEmpty else { return calendar.nextDate(after: now, matching: parts, matchingPolicy: .nextTime) }
        let all: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        return days.compactMap { day in all.firstIndex(of: day).flatMap { parts.weekday = $0 + 1; return calendar.nextDate(after: now, matching: parts, matchingPolicy: .nextTime) } }.min()
      }
    }
    var again: Bool { if case .relative(let it) = self, case .weekly(let days) = it.repeats { !days.isEmpty } else { false } }
  }
  public var id: UUID, schedule: Schedule?, countdownDuration: CountdownDuration?, state: State
}

// MARK: What an alarm looks like
public struct AlarmButton: Codable, Hashable, Sendable {
  public var text: LocalizedStringResource, textColor: Color, systemImageName: String
  public init(text: LocalizedStringResource, textColor: Color, systemImageName: String) { self.text = text; self.textColor = textColor; self.systemImageName = systemImageName }
  // The color is not kept
  private enum Keys: CodingKey { case text, image }
  public init(from decoder: any Decoder) throws { let c = try decoder.container(keyedBy: Keys.self); text = try c.decode(LocalizedStringResource.self, forKey: .text); systemImageName = try c.decode(String.self, forKey: .image); textColor = .primary }
  public func encode(to encoder: any Encoder) throws { var c = encoder.container(keyedBy: Keys.self); try c.encode(text, forKey: .text); try c.encode(systemImageName, forKey: .image) }
  public static func == (a: Self, b: Self) -> Bool { a.text == b.text && a.systemImageName == b.systemImageName && a.textColor == b.textColor }
  public func hash(into hasher: inout Hasher) { hasher.combine(systemImageName) }
}
public struct AlarmPresentation: Codable, Hashable, Sendable {
  public struct Alert: Codable, Hashable, Sendable {
    public enum SecondaryButtonBehavior: Codable, Hashable, Sendable { case countdown, custom }
    // Linux's LocalizedStringResource can't be hashed
    public func hash(into hasher: inout Hasher) { hasher.combine(title.key) }
    public var title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton?, secondaryButtonBehavior: SecondaryButtonBehavior?
    public init(title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: SecondaryButtonBehavior? = nil) {
      self.title = title; self.stopButton = stopButton; self.secondaryButton = secondaryButton; self.secondaryButtonBehavior = secondaryButtonBehavior
    }
    public init(title: LocalizedStringResource, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: SecondaryButtonBehavior? = nil) {
      self.init(title: title, stopButton: AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.circle"), secondaryButton: secondaryButton, secondaryButtonBehavior: secondaryButtonBehavior)
    }
  }
  public struct Countdown: Codable, Hashable, Sendable { public var title: LocalizedStringResource, pauseButton: AlarmButton?
    public func hash(into hasher: inout Hasher) { hasher.combine(title.key) }
    public init(title: LocalizedStringResource, pauseButton: AlarmButton? = nil) { self.title = title; self.pauseButton = pauseButton } }
  public struct Paused: Codable, Hashable, Sendable { public var title: LocalizedStringResource, resumeButton: AlarmButton
    public func hash(into hasher: inout Hasher) { hasher.combine(title.key) }
    public init(title: LocalizedStringResource, resumeButton: AlarmButton) { self.title = title; self.resumeButton = resumeButton } }
  public var alert: Alert, countdown: Countdown?, paused: Paused?
  public init(alert: Alert, countdown: Countdown? = nil, paused: Paused? = nil) { self.alert = alert; self.countdown = countdown; self.paused = paused }
}
public struct AlarmPresentationState: Codable, Hashable, Sendable {
  public enum Mode: Codable, Hashable, Sendable {
    public struct Countdown: Codable, Hashable, Sendable { public var totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval, startDate: Date, fireDate: Date
      public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval, startDate: Date, fireDate: Date) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration; self.startDate = startDate; self.fireDate = fireDate } }
    public struct Paused: Codable, Hashable, Sendable { public var totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval
      public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration } }
    public struct Alert: Codable, Hashable, Sendable { public var time: Alarm.Schedule.Relative.Time; public init(time: Alarm.Schedule.Relative.Time) { self.time = time } }
    case alert(Alert), countdown(Countdown), paused(Paused)
  }
  public var alarmID: Alarm.ID, mode: Mode
  public init(alarmID: Alarm.ID, mode: Mode) { self.alarmID = alarmID; self.mode = mode }
}
public protocol AlarmMetadata: Codable, Hashable, Sendable {}
public struct AlarmAttributes<Metadata: AlarmMetadata>: Codable, Sendable, ActivityAttributes {
  public typealias ContentState = AlarmPresentationState
  public var presentation: AlarmPresentation, metadata: Metadata?, tintColor: Color
  public init(presentation: AlarmPresentation, metadata: Metadata? = nil, tintColor: Color) { self.presentation = presentation; self.metadata = metadata; self.tintColor = tintColor }
  private enum Keys: CodingKey { case presentation, metadata }
  public init(from decoder: any Decoder) throws { let c = try decoder.container(keyedBy: Keys.self); presentation = try c.decode(AlarmPresentation.self, forKey: .presentation); metadata = try c.decodeIfPresent(Metadata.self, forKey: .metadata); tintColor = .accentColor }
  public func encode(to encoder: any Encoder) throws { var c = encoder.container(keyedBy: Keys.self); try c.encode(presentation, forKey: .presentation); try c.encodeIfPresent(metadata, forKey: .metadata) }
}

// MARK: The clock
/// Alarms go off while the app runs, and those it missed are dropped at the next start. An alert is shown as one of the system's questions. There is no sound,
/// and nothing on the lock screen.
public final class AlarmManager: @unchecked Sendable {
  public static let shared = AlarmManager()
  public enum AuthorizationState: Hashable, Sendable, Codable { case notDetermined, denied, authorized }
  public enum AlarmError: Error, Sendable { case maximumLimitReached }
  public struct AlarmConfiguration<Metadata: AlarmMetadata>: Sendable {
    let countdown: Alarm.CountdownDuration?, schedule: Alarm.Schedule?, attributes: AlarmAttributes<Metadata>, stop: (any LiveActivityIntent)?, secondary: (any LiveActivityIntent)?
    public init(countdownDuration: Alarm.CountdownDuration? = nil, schedule: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) {
      countdown = countdownDuration; self.schedule = schedule; self.attributes = attributes; stop = stopIntent; secondary = secondaryIntent
    }
    public static func alarm(schedule: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self {
      .init(schedule: schedule, attributes: attributes, stopIntent: stopIntent, secondaryIntent: secondaryIntent, sound: sound)
    }
    public static func timer(duration: TimeInterval, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> Self {
      .init(countdownDuration: .init(preAlert: duration, postAlert: duration), attributes: attributes, stopIntent: stopIntent, secondaryIntent: secondaryIntent, sound: sound)
    }
  }
  private struct Item: Codable {
    var alarm: Alarm, title: String, stop: String, second: String?, snoozes: Bool
    /// When the next thing happens, and what is left of a paused countdown.
    var due: Date?, left: TimeInterval?, turn = 0
    var stopIntent: (any LiveActivityIntent)?, secondIntent: (any LiveActivityIntent)?
    enum CodingKeys: CodingKey { case alarm, title, stop, second, snoozes, due, left }
  }
  private let lock = NSRecursiveLock(), file: URL
  private var items: [Item] = [], listeners: [UUID: AsyncStream<[Alarm]>.Continuation] = [:], watchers: [UUID: AsyncStream<AuthorizationState>.Continuation] = [:]
  private static let key = "tapsim.AlarmKit.allowed"

  private init() {
    file = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/AlarmKit/alarms.json")
    items = ((try? JSONDecoder().decode([Item].self, from: Data(contentsOf: file))) ?? []).compactMap { old in
      var it = old; let now = Date(); if it.alarm.state == .paused || (it.due ?? .distantPast) > now { return it }
      guard it.alarm.schedule?.again == true else { return nil }; it.alarm.state = .scheduled; it.due = it.alarm.schedule!.next(after: now); return it
    }
    for it in items { wait(it) }
  }

  // MARK: Permission
  public var authorizationState: AuthorizationState {
    switch ProcessInfo.processInfo.environment["SIM_ALARMS"] { case "allow": return .authorized; case "deny": return .denied; default: break }
    return (UserDefaults.standard.object(forKey: Self.key) as? Bool).map { $0 ? .authorized : .denied } ?? .notDetermined
  }
  public var authorizationUpdates: some AsyncSequence<AuthorizationState, Never> { stream(\.watchers) }
  @discardableResult public func requestAuthorization() async throws -> AuthorizationState {
    guard authorizationState == .notDetermined else { return authorizationState }
    let allowed = await withCheckedContinuation { done in
      simulatorAsk(forAccessTo: "alarms", purposes: ["NSAlarmKitUsageDescription"], title: "Allow “\(simulatorAppName)” to schedule alarms and timers?") { done.resume(returning: $0) }
    }
    UserDefaults.standard.set(allowed, forKey: Self.key); for it in lock.withLock({ Array(watchers.values) }) { it.yield(authorizationState) }
    return authorizationState
  }

  // MARK: Alarms
  public var alarms: [Alarm] { get throws { lock.withLock { items.map(\.alarm) } } }
  public var alarmUpdates: some AsyncSequence<[Alarm], Never> { stream(\.listeners) }
  private func stream<T>(_ list: ReferenceWritableKeyPath<AlarmManager, [UUID: AsyncStream<T>.Continuation]>) -> AsyncStream<T> {
    let (stream, end) = AsyncStream.makeStream(of: T.self), id = UUID(); nonisolated(unsafe) let list = list
    lock.withLock { self[keyPath: list][id] = end }; end.onTermination = { [weak self] _ in guard let self else { return }; self.lock.withLock { _ = self[keyPath: list].removeValue(forKey: id) } }
    return stream
  }
  @discardableResult public func schedule<Metadata>(id: Alarm.ID, configuration: AlarmConfiguration<Metadata>) async throws -> Alarm {
    guard try await requestAuthorization() == .authorized else { throw Self.refused("The person hasn't allowed alarms") }
    guard configuration.schedule != nil || configuration.countdown?.preAlert != nil else { throw Self.refused("An alarm needs a schedule or a countdown") }
    let now = Date(), counts = configuration.schedule == nil, due = counts ? now + configuration.countdown!.preAlert! : configuration.schedule!.next(after: now)
    guard let due, due > now else { throw Self.refused("The time has passed") }
    let look = configuration.attributes.presentation.alert
    let item = Item(alarm: Alarm(id: id, schedule: configuration.schedule, countdownDuration: configuration.countdown, state: counts ? .countdown : .scheduled), title: String(localized: look.title), stop: String(localized: look.stopButton.text),
      second: look.secondaryButton.map { String(localized: $0.text) }, snoozes: look.secondaryButtonBehavior == .countdown, due: due, stopIntent: configuration.stop, secondIntent: configuration.secondary)
    try add(item); return item.alarm
  }
  private func add(_ item: Item) throws { try lock.withLock { guard !items.contains(where: { $0.alarm.id == item.alarm.id }) else { throw Self.refused("There is an alarm with this ID") }; items.append(item) }; wait(item); tell() }
  public func cancel(id: Alarm.ID) throws { try change(id, [.scheduled, .countdown, .paused, .alerting]) { _ in nil } }
  /// Ends the alert. An alarm that repeats waits for its next time, others are gone.
  public func stop(id: Alarm.ID) throws { try change(id, [.alerting, .countdown, .paused]) { self.after($0) } }
  /// From an alert, counts down again.
  public func countdown(id: Alarm.ID) throws {
    try change(id, [.alerting]) { guard let time = $0.alarm.countdownDuration?.postAlert else { throw Self.refused("The alarm has no countdown after its alert") }; var it = $0; it.alarm.state = .countdown; it.due = Date() + time; return it }
  }
  public func pause(id: Alarm.ID) throws { try change(id, [.countdown]) { var it = $0; it.alarm.state = .paused; it.left = max(0, it.due!.timeIntervalSinceNow); it.due = nil; return it } }
  public func resume(id: Alarm.ID) throws { try change(id, [.paused]) { var it = $0; it.alarm.state = .countdown; it.due = Date() + (it.left ?? 0); it.left = nil; return it } }

  private static func refused(_ why: String) -> NSError { NSError(domain: "com.apple.AlarmKit.Alarm", code: 1, userInfo: [NSLocalizedDescriptionKey: why]) }
  private func after(_ item: Item) -> Item? {
    guard let schedule = item.alarm.schedule, schedule.again, let next = schedule.next(after: Date()) else { return nil }
    var it = item; it.alarm.state = .scheduled; it.due = next; it.left = nil; return it
  }
  private func change(_ id: Alarm.ID, _ from: Set<Alarm.State>, _ body: (Item) throws -> Item?) throws {
    let next: Item? = try lock.withLock {
      guard let index = items.firstIndex(where: { $0.alarm.id == id }) else { throw Self.refused("There is no alarm with this ID") }
      guard from.contains(items[index].alarm.state) else { throw Self.refused("The alarm is \(items[index].alarm.state.rawValue)") }
      guard var it = try body(items[index]) else { items.remove(at: index); return nil }
      it.turn += 1; items[index] = it; return it
    }
    if let next { wait(next) }; tell()
  }
  private func wait(_ item: Item) {
    guard let due = item.due else { return }; let id = item.alarm.id, turn = item.turn
    // In pieces, so that a clock that is set anew isn't missed
    DispatchQueue.global().asyncAfter(deadline: .now() + min(max(0, due.timeIntervalSinceNow), 60)) { [self] in
      guard let now = lock.withLock({ items.first { $0.alarm.id == id && $0.turn == turn } }) else { return }
      if due.timeIntervalSinceNow > 0.001 { wait(now) } else { arrive(now) }
    }
  }
  private func arrive(_ item: Item) {
    let counts = item.alarm.state == .scheduled && item.alarm.countdownDuration?.preAlert != nil
    try? change(item.alarm.id, [item.alarm.state]) { var it = $0; it.alarm.state = counts ? .countdown : .alerting; it.due = counts ? Date() + it.alarm.countdownDuration!.preAlert! : nil; return it }
    guard !counts else { return }
    FileHandle.standardError.write(Data("tapsim: the alarm “\(item.title)” goes off\n".utf8)); guard simulatorCanAsk else { return }
    simulatorAsk(identifier: "alarm-\(item.alarm.id)-\(item.turn)", title: item.title, message: simulatorAppName, refuse: item.stop, allow: item.second ?? "OK") { [self] second in
      guard lock.withLock({ items.first { $0.alarm.id == item.alarm.id }?.alarm.state == .alerting }) else { return }
      let intent = second && item.second != nil ? item.secondIntent : item.stopIntent
      if second, item.second != nil, item.snoozes { try? countdown(id: item.alarm.id) } else { try? stop(id: item.alarm.id) }
      if let intent { Task { try? await Self.run(intent) } }
    }
  }
  private static func run<Intent: AppIntent>(_ intent: Intent) async throws { _ = try await intent.perform() }
  private func tell() {
    let (now, ends) = lock.withLock { () -> ([Alarm], [AsyncStream<[Alarm]>.Continuation]) in
      try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(items).write(to: file, options: .atomic)
      return (items.map(\.alarm), Array(listeners.values))
    }
    for it in ends { it.yield(now) }
  }
}
