import AppTrackingTransparency
import Contacts
import CoreLocation
import EventKit
import Foundation

// The questions for permission, with a user who answers here instead of on the screen
typealias Asked = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void
@_silgen_name("tapsim_on_question") func onQuestion(_ handler: Asked?)
@_silgen_name("tapsim_answer_question") func answerQuestion(_ identifier: UnsafePointer<CChar>, _ allowed: Int32)
nonisolated(unsafe) var questions: [[String]] = [], isYes: Int32 = 0

@main struct Main {
  @MainActor static func main() async throws {
    for key in ["simulator.CLAuthorization", "simulator.ATTrackingAsked", "simulator.ATTrackingRefused"] { UserDefaults.standard.removeObject(forKey: key) }
    for name in ["SIM_LOCATION", "SIM_CONTACTS", "SIM_CALENDAR", "SIM_TRACKING"] { unsetenv(name) }
    onQuestion { id, title, message, refuse, allow in questions.append([id, title, message, refuse, allow].map { String(cString: $0) }); answerQuestion(id, isYes) }
    same(ATTrackingManager.trackingAuthorizationStatus, .notDetermined, "tracking"); same(await ATTrackingManager.requestTrackingAuthorization(), .denied, "tracking refused")
    same(questions.last?[0], "tracking", "asked"); same(questions.last?[3], "Ask App Not to Track", "its button"); check(questions.last![1].hasPrefix("Allow “"), "its title")
    same(await ATTrackingManager.requestTrackingAuthorization(), .denied, "asked again"); same(questions.count, 1, "only one question")
    let manager = CLLocationManager(); manager.requestWhenInUseAuthorization(); try await Task.sleep(nanoseconds: 100_000_000); same(manager.authorizationStatus, .denied, "location refused")
    manager.requestAlwaysAuthorization(); try await Task.sleep(nanoseconds: 50_000_000); same(questions.count, 2, "no second question")
    let book = CNContactStore()
    if CNContactStore.authorizationStatus(for: .contacts) == .notDetermined { do { _ = try await book.requestAccess(for: .contacts); check(false, "contacts") } catch let error as CNError { same(error.code, .authorizationDenied, "contacts refused") } }
    let events = EKEventStore()
    if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
      isYes = 1; same(try await events.requestWriteOnlyAccessToEvents(), true, "adding events"); same(EKEventStore.authorizationStatus(for: .event), .writeOnly, "only adding")
      isYes = 0; same(try await events.requestFullAccessToEvents(), false, "not all"); same(EKEventStore.authorizationStatus(for: .event), .writeOnly, "still adding")
      isYes = 1; same(try await events.requestFullAccessToEvents(), true, "all"); same(questions.last?[1].hasSuffix("Would Like Full Access to Your Calendar"), true, "its title")
    }
    finish("Permission")
  }
}
