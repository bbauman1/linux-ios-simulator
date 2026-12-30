// The names of Apple's AlarmKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
import AppIntents
import ActivityKit

func _missing<T>(_ what: String = #function) -> T { fatalError("AlarmKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AlarmManager: NSObject, @unchecked Sendable {
  public static let shared: AlarmManager = AlarmManager()
  public var alarmUpdates: some AsyncSequence<Array<Alarm>, Never> { AsyncStream<Array<Alarm>> { $0.finish() } }
  open var alarms: [Alarm] = []
  public var authorizationUpdates: some AsyncSequence<AlarmManager.AuthorizationState, Never> { AsyncStream<AlarmManager.AuthorizationState> { $0.finish() } }
  open var authorizationState: AlarmManager.AuthorizationState = .notDetermined
  open func schedule<Metadata>(id: Alarm.ID, configuration: AlarmManager.AlarmConfiguration<Metadata>) async throws -> Alarm { throw _unavailable() }
  open func requestAuthorization() async throws -> AlarmManager.AuthorizationState { throw _unavailable() }
  open func cancel(id: Alarm.ID) throws { throw _unavailable() }
  open func countdown(id: Alarm.ID) throws { throw _unavailable() }
  open func pause(id: Alarm.ID) throws { throw _unavailable() }
  open func resume(id: Alarm.ID) throws { throw _unavailable() }
  open func stop(id: Alarm.ID) throws { throw _unavailable() }
}
extension AlarmManager { public struct AlarmUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = [Alarm]
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> [Alarm]? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension AlarmManager { public struct AlarmConfiguration<Metadata: AlarmMetadata>: @unchecked Sendable {
  public init(countdownDuration: Alarm.CountdownDuration? = nil, schedule: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound) {  }
  init() {}
  public static func alarm(schedule: Alarm.Schedule? = nil, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> AlarmManager.AlarmConfiguration<Metadata> { _missing("alarm") }
  public static func timer(duration: TimeInterval, attributes: AlarmAttributes<Metadata>, stopIntent: (any LiveActivityIntent)? = nil, secondaryIntent: (any LiveActivityIntent)? = nil, sound: AlertConfiguration.AlertSound = .default) -> AlarmManager.AlarmConfiguration<Metadata> { _missing("timer") }
} }
extension AlarmManager { public struct AlarmAuthorizationStateUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = AlarmManager.AuthorizationState
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> AlarmManager.AuthorizationState? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension AlarmManager { public enum AuthorizationState: Sendable {
  case authorized
  case denied
  case notDetermined
} }
extension AlarmManager { public enum AlarmError: Swift.Error, Sendable {
  case maximumLimitReached
} }
public struct Alarm: Identifiable, @unchecked Sendable {
  public var countdownDuration: Alarm.CountdownDuration? = nil
  public var id: UUID = UUID()
  public var state: Alarm.State = .alerting
  public var schedule: Alarm.Schedule? = nil
  init() {}
}
extension Alarm { public struct CountdownDuration: @unchecked Sendable {
  public var postAlert: TimeInterval? = nil
  public var preAlert: TimeInterval? = nil
  public init(preAlert: TimeInterval? = nil, postAlert: TimeInterval? = nil) { self.preAlert = preAlert; self.postAlert = postAlert }
  init() {}
} }
extension Alarm { public enum State: Sendable {
  case alerting
  case countdown
  case paused
  case scheduled
} }
extension Alarm { public enum Schedule: Sendable {
  case fixed(Date)
  case relative(Alarm.Schedule.Relative)
} }
extension Alarm.Schedule { public struct Relative: @unchecked Sendable {
  public var repeats: Alarm.Schedule.Relative.Recurrence = .never
  private var _time: Alarm.Schedule.Relative.Time?; public var time: Alarm.Schedule.Relative.Time { get { _time ?? Alarm.Schedule.Relative.Time() } set { _time = newValue } }
  public init(time: Alarm.Schedule.Relative.Time, repeats: Alarm.Schedule.Relative.Recurrence) { self.time = time; self.repeats = repeats }
  init() {}
} }
extension Alarm.Schedule.Relative { public struct Time: @unchecked Sendable {
  public var hour: Int = 0
  public var minute: Int = 0
  public init(hour: Int, minute: Int) { self.hour = hour; self.minute = minute }
  init() {}
} }
extension Alarm.Schedule.Relative { public enum Recurrence: Sendable {
  case never
  case weekly([Locale.Weekday])
} }
public struct AlarmButton: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var systemImageName: String = ""
  private var _textColor: Color?; public var textColor: Color { get { _textColor ?? _missing() } set { _textColor = newValue } }
  private var _text: LocalizedStringResource?; public var text: LocalizedStringResource { get { _text ?? "" } set { _text = newValue } }
  public init(text: LocalizedStringResource, textColor: Color, systemImageName: String) { self.text = text; self.textColor = textColor; self.systemImageName = systemImageName }
  init() {}
}
public struct AlarmPresentation: @unchecked Sendable {
  private var _alert: AlarmPresentation.Alert?; public var alert: AlarmPresentation.Alert { get { _alert ?? AlarmPresentation.Alert() } set { _alert = newValue } }
  public var countdown: AlarmPresentation.Countdown? = nil
  public var paused: AlarmPresentation.Paused? = nil
  public init(alert: AlarmPresentation.Alert, countdown: AlarmPresentation.Countdown? = nil, paused: AlarmPresentation.Paused? = nil) { self.alert = alert; self.countdown = countdown; self.paused = paused }
  init() {}
}
extension AlarmPresentation { public struct Alert: @unchecked Sendable {
  private var _title: LocalizedStringResource?; public var title: LocalizedStringResource { get { _title ?? "" } set { _title = newValue } }
  public var secondaryButton: AlarmButton? = nil
  public var secondaryButtonBehavior: AlarmPresentation.Alert.SecondaryButtonBehavior? = nil
  private var _stopButton: AlarmButton?; public var stopButton: AlarmButton { get { _stopButton ?? AlarmButton() } set { _stopButton = newValue } }
  public init(title: LocalizedStringResource, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: AlarmPresentation.Alert.SecondaryButtonBehavior? = nil) { self.title = title; self.secondaryButton = secondaryButton; self.secondaryButtonBehavior = secondaryButtonBehavior }
  public init(title: LocalizedStringResource, stopButton: AlarmButton, secondaryButton: AlarmButton? = nil, secondaryButtonBehavior: AlarmPresentation.Alert.SecondaryButtonBehavior? = nil) { self.title = title; self.stopButton = stopButton; self.secondaryButton = secondaryButton; self.secondaryButtonBehavior = secondaryButtonBehavior }
  init() {}
} }
extension AlarmPresentation.Alert { public enum SecondaryButtonBehavior: Sendable {
  case countdown
  case custom
} }
extension AlarmPresentation { public struct Countdown: @unchecked Sendable {
  public var pauseButton: AlarmButton? = nil
  private var _title: LocalizedStringResource?; public var title: LocalizedStringResource { get { _title ?? "" } set { _title = newValue } }
  public init(title: LocalizedStringResource, pauseButton: AlarmButton? = nil) { self.title = title; self.pauseButton = pauseButton }
  init() {}
} }
extension AlarmPresentation { public struct Paused: @unchecked Sendable {
  private var _resumeButton: AlarmButton?; public var resumeButton: AlarmButton { get { _resumeButton ?? AlarmButton() } set { _resumeButton = newValue } }
  private var _title: LocalizedStringResource?; public var title: LocalizedStringResource { get { _title ?? "" } set { _title = newValue } }
  public init(title: LocalizedStringResource, resumeButton: AlarmButton) { self.title = title; self.resumeButton = resumeButton }
  init() {}
} }
public struct AlarmPresentationState: @unchecked Sendable {
  private var _alarmID: Alarm.ID?; public var alarmID: Alarm.ID { get { _alarmID ?? _missing() } set { _alarmID = newValue } }
  private var _mode: AlarmPresentationState.Mode?; public var mode: AlarmPresentationState.Mode { get { _mode ?? _missing() } set { _mode = newValue } }
  public init(alarmID: Alarm.ID, mode: AlarmPresentationState.Mode) { self.alarmID = alarmID; self.mode = mode }
  init() {}
}
extension AlarmPresentationState { public enum Mode: Sendable {
  case countdown(AlarmPresentationState.Mode.Countdown)
  case alert(AlarmPresentationState.Mode.Alert)
  case paused(AlarmPresentationState.Mode.Paused)
} }
extension AlarmPresentationState.Mode { public struct Countdown: @unchecked Sendable {
  public var fireDate: Date = Date(timeIntervalSince1970: 0)
  public var previouslyElapsedDuration: TimeInterval = 0
  public var startDate: Date = Date(timeIntervalSince1970: 0)
  public var totalCountdownDuration: TimeInterval = 0
  public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval, startDate: Date, fireDate: Date) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration; self.startDate = startDate; self.fireDate = fireDate }
  init() {}
} }
extension AlarmPresentationState.Mode { public struct Alert: @unchecked Sendable {
  private var _time: Alarm.Schedule.Relative.Time?; public var time: Alarm.Schedule.Relative.Time { get { _time ?? Alarm.Schedule.Relative.Time() } set { _time = newValue } }
  public init(time: Alarm.Schedule.Relative.Time) { self.time = time }
  init() {}
} }
extension AlarmPresentationState.Mode { public struct Paused: @unchecked Sendable {
  public var previouslyElapsedDuration: TimeInterval = 0
  public var totalCountdownDuration: TimeInterval = 0
  public init(totalCountdownDuration: TimeInterval, previouslyElapsedDuration: TimeInterval) { self.totalCountdownDuration = totalCountdownDuration; self.previouslyElapsedDuration = previouslyElapsedDuration }
  init() {}
} }
public struct AlarmAttributes<Metadata: AlarmMetadata>: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  private var _tintColor: Color?; public var tintColor: Color { get { _tintColor ?? _missing() } set { _tintColor = newValue } }
  private var _presentation: AlarmPresentation?; public var presentation: AlarmPresentation { get { _presentation ?? AlarmPresentation() } set { _presentation = newValue } }
  public var metadata: Metadata? = nil
  public init(presentation: AlarmPresentation, metadata: Metadata? = nil, tintColor: Color) { self.presentation = presentation; self.metadata = metadata; self.tintColor = tintColor }
  init() {}
}
public protocol AlarmMetadata: Codable, Hashable, Sendable {
}
