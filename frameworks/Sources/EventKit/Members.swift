// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreGraphics
import Foundation
import FoundationAdditions

extension EKEvent {
  public var birthdayPersonID: Int { get { _simKept(self, "birthdayPersonID") ?? 0 } set { _simKeep(self, "birthdayPersonID", newValue) } }
  public var birthdayPersonUniqueID: String? { get { _simKept(self, "birthdayPersonUniqueID") ?? nil } set { _simKeep(self, "birthdayPersonUniqueID", newValue) } }
}
extension EKParticipant {
  public var isCurrentUser: Bool { get { _simKept(self, "isCurrentUser") ?? false } set { _simKeep(self, "isCurrentUser", newValue) } }
  public var name: String? { get { _simKept(self, "name") ?? nil } set { _simKeep(self, "name", newValue) } }
  public var participantRole: EKParticipantRole { get { _simKept(self, "participantRole") ?? .unknown } set { _simKeep(self, "participantRole", newValue) } }
  public var participantStatus: EKParticipantStatus { get { _simKept(self, "participantStatus") ?? .unknown } set { _simKeep(self, "participantStatus", newValue) } }
  public var participantType: EKParticipantType { get { _simKept(self, "participantType") ?? .unknown } set { _simKeep(self, "participantType", newValue) } }
  public var url: URL { get { _simKept(self, "url") ?? URL(fileURLWithPath: "/") } set { _simKeep(self, "url", newValue) } }
  public var contactPredicate: NSPredicate { get { _simKept(self, "contactPredicate") ?? _missing() } set { _simKeep(self, "contactPredicate", newValue) } }
}
extension EKWeekday {
  public static var EKSunday: EKWeekday { .sunday }
  public static var EKMonday: EKWeekday { .sunday }
  public static var EKTuesday: EKWeekday { .sunday }
  public static var EKWednesday: EKWeekday { .sunday }
  public static var EKThursday: EKWeekday { .sunday }
  public static var EKFriday: EKWeekday { .sunday }
  public static var EKSaturday: EKWeekday { .sunday }
}
extension EKRecurrenceRule {
  public var calendarIdentifier: String { get { _simKept(self, "calendarIdentifier") ?? "" } set { _simKeep(self, "calendarIdentifier", newValue) } }
}
extension EKAlarm {
  public var structuredLocation: EKStructuredLocation? { get { _simKept(self, "structuredLocation") ?? nil } set { _simKeep(self, "structuredLocation", newValue) } }
  public var type: EKAlarmType { get { _simKept(self, "type") ?? .display } set { _simKeep(self, "type", newValue) } }
  public var emailAddress: String? { get { _simKept(self, "emailAddress") ?? nil } set { _simKeep(self, "emailAddress", newValue) } }
  public var soundName: String? { get { _simKept(self, "soundName") ?? nil } set { _simKeep(self, "soundName", newValue) } }
}
extension EKStructuredLocation {
}
extension EKCalendarItem {
  public var uuid: String { get { _simKept(self, "uuid") ?? "" } set { _simKeep(self, "uuid", newValue) } }
}
extension EKSource {
  public var isDelegate: Bool { get { _simKept(self, "isDelegate") ?? false } set { _simKeep(self, "isDelegate", newValue) } }
}
extension EKError {
}
