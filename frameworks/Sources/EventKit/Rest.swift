// Names of EventKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("EventKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("EventKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension EKEventStore {
  public func requestWriteOnlyAccessToEvents(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func requestFullAccessToEvents(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func requestFullAccessToReminders(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func calendarItems(withExternalIdentifier: String) -> [EKCalendarItem] { _idle(); return [] }
  @discardableResult public func fetchReminders(matching: NSPredicate, completion: @escaping ([EKReminder]?) -> Void) -> Any { _idle(); return completion(nil); return () }
  public func requestAccess(to: EKEntityType, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
}
extension EKEventStore { public struct EventStoreChanged: @unchecked Sendable {
  public init() {  }
} }
extension EKEvent {
}
extension EKReminder {
}
extension EKCalendar {
}
public struct EKCalendarEventAvailabilityMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let busy = EKCalendarEventAvailabilityMask(rawValue: 1 << 0)
  public static let free = EKCalendarEventAvailabilityMask(rawValue: 1 << 1)
  public static let tentative = EKCalendarEventAvailabilityMask(rawValue: 1 << 2)
  public static let unavailable = EKCalendarEventAvailabilityMask(rawValue: 1 << 3)
}
public enum EKParticipantRole: Int, Sendable {
  case unknown
  case required
  case optional
  case chair
  case nonParticipant
}
public enum EKParticipantType: Int, Sendable {
  case unknown
  case person
  case room
  case resource
  case group
}
public enum EKParticipantStatus: Int, Sendable {
  case unknown
  case pending
  case accepted
  case declined
  case tentative
  case delegated
  case completed
  case inProcess
}
public enum EKParticipantScheduleStatus: Int, Sendable {
  case none
  case pending
  case sent
  case delivered
  case recipientNotRecognized
  case noPrivileges
  case deliveryFailed
  case cannotDeliver
  case recipientNotAllowed
}
extension EKRecurrenceDayOfWeek {
}
extension EKRecurrenceEnd {
}
extension EKRecurrenceRule {
}
extension EKAlarm {
}
public enum EKAlarmType: Int, Sendable {
  case display
  case audio
  case procedure
  case email
}
extension EKStructuredLocation {
}
extension EKCalendarItem {
}
extension EKObject {
}
extension EKSource {
}
extension EKEntityMask {
}
open class EKVirtualConferenceProvider: NSObject, @unchecked Sendable {
  open func fetchAvailableRoomTypes(completionHandler: @escaping ([EKVirtualConferenceRoomTypeDescriptor]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func fetchAvailableRoomTypes() async throws -> [EKVirtualConferenceRoomTypeDescriptor] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[EKVirtualConferenceRoomTypeDescriptor], any Error>) in fetchAvailableRoomTypes(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class EKVirtualConferenceDescriptor: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var urlDescriptors: [EKVirtualConferenceURLDescriptor] = []
  open var conferenceDetails: String? = nil
  public convenience init(title: String? = nil, urlDescriptors: [EKVirtualConferenceURLDescriptor], conferenceDetails: String? = nil) { self.init(); self.title = title; self.urlDescriptors = urlDescriptors; self.conferenceDetails = conferenceDetails }
  public convenience init(title: String? = nil, URLDescriptors: [EKVirtualConferenceURLDescriptor], conferenceDetails: String? = nil) { self.init(); self.title = title; self.conferenceDetails = conferenceDetails }
}
open class EKVirtualConferenceURLDescriptor: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(title: String? = nil, url: URL) { self.init(); self.title = title; self.url = url }
  public convenience init(title: String? = nil, URL: URL) { self.init(); self.title = title }
}
open class EKVirtualConferenceRoomTypeDescriptor: NSObject, @unchecked Sendable {
  open var title: String = ""
}
extension EKError {
  public static var eventNotMutable: EKError.Code { .eventNotMutable }
  public static var noCalendar: EKError.Code { .noCalendar }
  public static var noEndDate: EKError.Code { .noEndDate }
  public static var noStartDate: EKError.Code { .noStartDate }
  public static var datesInverted: EKError.Code { .datesInverted }
  public static var internalFailure: EKError.Code { .internalFailure }
  public static var calendarReadOnly: EKError.Code { .calendarReadOnly }
  public static var durationGreaterThanRecurrence: EKError.Code { .durationGreaterThanRecurrence }
  public static var alarmGreaterThanRecurrence: EKError.Code { .alarmGreaterThanRecurrence }
  public static var startDateTooFarInFuture: EKError.Code { .startDateTooFarInFuture }
  public static var startDateCollidesWithOtherOccurrence: EKError.Code { .startDateCollidesWithOtherOccurrence }
  public static var objectBelongsToDifferentStore: EKError.Code { .objectBelongsToDifferentStore }
  public static var invitesCannotBeMoved: EKError.Code { .invitesCannotBeMoved }
  public static var invalidSpan: EKError.Code { .invalidSpan }
  public static var calendarHasNoSource: EKError.Code { .calendarHasNoSource }
  public static var calendarSourceCannotBeModified: EKError.Code { .calendarSourceCannotBeModified }
  public static var calendarIsImmutable: EKError.Code { .calendarIsImmutable }
  public static var sourceDoesNotAllowCalendarAddDelete: EKError.Code { .sourceDoesNotAllowCalendarAddDelete }
  public static var recurringReminderRequiresDueDate: EKError.Code { .recurringReminderRequiresDueDate }
  public static var structuredLocationsNotSupported: EKError.Code { .structuredLocationsNotSupported }
  public static var reminderLocationsNotSupported: EKError.Code { .reminderLocationsNotSupported }
  public static var alarmProximityNotSupported: EKError.Code { .alarmProximityNotSupported }
  public static var calendarDoesNotAllowEvents: EKError.Code { .calendarDoesNotAllowEvents }
  public static var calendarDoesNotAllowReminders: EKError.Code { .calendarDoesNotAllowReminders }
  public static var sourceDoesNotAllowReminders: EKError.Code { .sourceDoesNotAllowReminders }
  public static var sourceDoesNotAllowEvents: EKError.Code { .sourceDoesNotAllowEvents }
  public static var priorityIsInvalid: EKError.Code { .priorityIsInvalid }
  public static var invalidEntityType: EKError.Code { .invalidEntityType }
  public static var procedureAlarmsNotMutable: EKError.Code { .procedureAlarmsNotMutable }
  public static var eventStoreNotAuthorized: EKError.Code { .eventStoreNotAuthorized }
  public static var osNotSupported: EKError.Code { .osNotSupported }
  public static var invalidInviteReplyCalendar: EKError.Code { .invalidInviteReplyCalendar }
  public static var notificationsCollectionFlagNotSet: EKError.Code { .notificationsCollectionFlagNotSet }
  public static var sourceMismatch: EKError.Code { .sourceMismatch }
  public static var notificationCollectionMismatch: EKError.Code { .notificationCollectionMismatch }
  public static var notificationSavedWithoutCollection: EKError.Code { .notificationSavedWithoutCollection }
}
public func DATETIME_COMPONENTS_DO_NOT_USE() { _idle() }
public func DATE_COMPONENTS_DO_NOT_USE() { _idle() }
public func EK_LOSE_FRACTIONAL_SECONDS_DO_NOT_USE() { _idle() }
