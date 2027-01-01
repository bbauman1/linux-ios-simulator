import CoreLocation
import Foundation
import UserNotifications

// Notifications that wait outlive the app. This program starts itself again as the next run of the app.
@main struct NotificationRestartTests {
  static func main() async throws {
    let center = UNUserNotificationCenter.current(), second = CommandLine.arguments.contains("again")
    if !second {
      setenv("SIM_NOTIFICATIONS", "allow", 1); _ = try await center.requestAuthorization(options: [.alert, .sound]); unsetenv("SIM_NOTIFICATIONS")
      center.removeAllPendingNotificationRequests()
      func content(_ title: String) -> UNMutableNotificationContent { let c = UNMutableNotificationContent(); c.title = title; c.body = "Body"; c.badge = 3; c.sound = .default; c.userInfo = ["letter": 7]; c.categoryIdentifier = "LETTER"; return c }
      var years = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: Date()); years.year! += 50
      try await center.add(UNNotificationRequest(identifier: "fifty", content: content("In 50 years"), trigger: UNCalendarNotificationTrigger(dateMatching: years, repeats: false)))
      try await center.add(UNNotificationRequest(identifier: "hour", content: content("In an hour"), trigger: UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)))
      try await center.add(UNNotificationRequest(identifier: "daily", content: content("Each day"), trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 9), repeats: true)))
      try await center.add(UNNotificationRequest(identifier: "missed", content: content("While closed"), trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)))
      let harbor = CLCircularRegion(center: CLLocationCoordinate2D(latitude: 53.5, longitude: 10), radius: 80, identifier: "harbor"); harbor.notifyOnExit = false
      try await center.add(UNNotificationRequest(identifier: "place", content: content("At the harbor"), trigger: UNLocationNotificationTrigger(region: harbor, repeats: true)))
      try await center.add(UNNotificationRequest(identifier: "gone", content: content("Taken back"), trigger: UNTimeIntervalNotificationTrigger(timeInterval: 50, repeats: false)))
      center.removePendingNotificationRequests(withIdentifiers: ["gone"]); UserDefaults.standard.synchronize()
      let next = Process(); next.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); next.arguments = ["again"]
      var all = ProcessInfo.processInfo.environment; all["SIM_NOTIFICATIONS"] = nil; next.environment = all
      center.removeDeliveredNotifications(withIdentifiers: [])
      usleep(100_000); try next.run(); next.waitUntilExit(); exit(next.terminationStatus)
    }
    same(await center.notificationSettings().authorizationStatus, .authorized, "still allowed")
    try await Task.sleep(for: .milliseconds(1300))
    let waiting = await center.pendingNotificationRequests(); same(waiting.map(\.identifier).sorted(), ["daily", "fifty", "hour", "place"], "still waiting")
    let hour = waiting.first { $0.identifier == "hour" }, fifty = waiting.first { $0.identifier == "fifty" }
    same(hour?.content.title, "In an hour", "title"); same(hour?.content.badge, 3, "badge"); check(hour?.content.sound == .default, "sound"); same(hour?.content.userInfo["letter"] as? Int, 7, "user info"); same(hour?.content.categoryIdentifier, "LETTER", "category")
    let left = (hour?.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()?.timeIntervalSinceNow ?? 0; check(left < 3599.5 && left > 3500, "counts from when it was made: \(left)")
    let day = (fifty?.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()?.timeIntervalSinceNow ?? 0; check(abs(day / 86400 / 365.25 - 50) < 0.1, "50 years: \(day)")
    check(waiting.first { $0.identifier == "daily" }?.trigger?.repeats == true, "repeats")
    let harbor = (waiting.first { $0.identifier == "place" }?.trigger as? UNLocationNotificationTrigger).flatMap { $0.repeats ? $0.region as? CLCircularRegion : nil }
    same(harbor?.center.latitude, 53.5, "place"); same(harbor?.radius, 80, "radius"); same(harbor?.identifier, "harbor", "name of the place"); check(harbor?.notifyOnEntry == true && harbor?.notifyOnExit == false, "only when entering")
    center.removeAllPendingNotificationRequests(); check(UserDefaults.standard.object(forKey: "simulator.UNPendingRequests") == nil, "nothing is kept when nothing waits")
    finish("Notifications after a restart")
  }
}
