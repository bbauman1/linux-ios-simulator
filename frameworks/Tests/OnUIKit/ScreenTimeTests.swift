import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

// What an app chooses, restricts and monitors with Screen Time is kept
@main struct ScreenTimeTests {
  @MainActor static func main() async throws {
    let center = DeviceActivityCenter(), name = DeviceActivityName("day"), limit = DeviceActivityEvent.Name("limit")
    let app = ApplicationToken(_sim: "com.apple.Maps"), travel = ActivityCategoryToken(_sim: "Travel"), site = WebDomainToken(_sim: "swift.org")
    func clock(_ from: Int, _ to: Int, warning: DateComponents? = nil) -> DeviceActivitySchedule {
      DeviceActivitySchedule(intervalStart: DateComponents(hour: from / 60, minute: from % 60), intervalEnd: DateComponents(hour: to / 60, minute: to % 60), repeats: true, warningTime: warning)
    }
    func refusal(_ s: DeviceActivitySchedule, _ n: DeviceActivityName) -> DeviceActivityCenter.MonitoringError? {
      do { try center.startMonitoring(n, during: s); return nil } catch { return error as? DeviceActivityCenter.MonitoringError }
    }
    center.stopMonitoring(); ManagedSettingsStore.deleteStores(ManagedSettingsStore.stores)
    await withCheckedContinuation { done in AuthorizationCenter.shared.revokeAuthorization { _ in done.resume() } }
    same(refusal(clock(0, 60), name), .unauthorized, "nothing before the user allowed it")
    try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    same(AuthorizationCenter.shared.authorizationStatus, .approved, "allowed")

    // Selections
    var chosen = FamilyActivitySelection(includeEntireCategory: true)
    chosen.applicationTokens = [app]; chosen.categoryTokens = [travel]; chosen.webDomainTokens = [site]
    same(try JSONDecoder().decode(FamilyActivitySelection.self, from: JSONEncoder().encode(chosen)), chosen, "a selection as JSON")
    same(chosen.applications.first?.token, app, "its apps"); check(chosen.applications.first?.bundleIdentifier == nil, "without saying which")
    same(chosen.categories.count, 1, "its categories"); same(chosen.webDomains.first?.token, site, "its websites")

    // Restrictions
    let work = ManagedSettingsStore(named: .init("work")), other = ManagedSettingsStore()
    check(work.shield.applications == nil && !work.isActive, "nothing set")
    work.shield.applications = chosen.applicationTokens; work.shield.applicationCategories = .specific([travel], except: [app])
    work.webContent.blockedByFilter = .auto([WebDomain(domain: "a.b")]); work.media.maximumMovieRating = 300; other.media.maximumMovieRating = 200
    let again = ManagedSettingsStore(named: .init("work"))
    same(again.shield.applications, [app], "another store of the name"); same(again.shield.applicationCategories, .specific([travel], except: [app]), "its policy")
    check(other.shield.applications == nil, "not the default one"); same(again.effectiveMaximumMovieRating, 200, "the strictest rating")
    same(ManagedSettingsStore.stores, [.default, .init("work")], "all stores")
    let kept = try JSONSerialization.jsonObject(with: UserDefaults.standard.data(forKey: "simulator.ManagedSettings") ?? Data()) as? [String: Any]
    same(kept?.keys.sorted(), ["default", "work"], "kept for the next start")
    work.clearAllSettings(); check(again.shield.applications == nil && !again.isActive, "cleared")
    other.deleteStore(); check(ManagedSettingsStore.stores.isEmpty, "deleted")

    // Activities
    same(refusal(clock(480, 485), name), .intervalTooShort, "five minutes"); same(refusal(DeviceActivitySchedule(intervalStart: DateComponents(month: 2, day: 31), intervalEnd: DateComponents(month: 2, day: 31), repeats: false), name), .invalidDateComponents, "no such day")
    same(refusal(DeviceActivitySchedule(intervalStart: DateComponents(day: 1), intervalEnd: DateComponents(day: 20), repeats: true), name), .intervalTooLong, "19 days")
    try center.startMonitoring(name, during: clock(0, 1439, warning: DateComponents(minute: 5)), events: [limit: DeviceActivityEvent(applications: [app], threshold: DateComponents(minute: 30))])
    same(center.activities, [name], "monitored"); same(center.schedule(for: name), clock(0, 1439, warning: DateComponents(minute: 5)), "its schedule")
    same(DeviceActivityCenter().events(for: name)[limit]?.threshold.minute, 30, "its event"); check(center.events(for: name)[limit]?.includesAllActivity == false, "of one app")
    let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!, night = clock(1320, 420)
    if Date() < noon.addingTimeInterval(43000) { check(clock(0, 1439).nextInterval?.contains(Date()) == true, "the interval that is going on") }
    same(night.nextInterval?.duration, 9 * 3600, "over midnight")
    try center.startMonitoring(name, during: clock(60, 120)); same(center.activities.count, 1, "replaced"); check(center.events(for: name).isEmpty, "with its events")
    for i in 1..<20 { same(refusal(clock(0, 60), .init("a\(i)")), nil, "activity \(i)") }
    same(refusal(clock(0, 60), .init("one more")), .excessiveActivities, "only 20")
    center.stopMonitoring([name]); same(center.activities.count, 19, "one stopped"); center.stopMonitoring(); same(center.activities, [], "all stopped")
    finish("ScreenTime")
  }
}
