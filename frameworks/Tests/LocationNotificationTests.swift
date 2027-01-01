import CoreLocation
import Foundation
import UserNotifications

final class Seen: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
  let lock = NSLock(); var ids: [String] = []; var now: [String] { lock.withLock { ids } }
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) { lock.withLock { ids.append(notification.request.identifier) }; done([.list]) }
}
@main struct Tests {
  static func main() async throws {
    setenv("SIM_NOTIFICATIONS", "allow", 1); setenv("SIM_LOCATION", "40,-70", 1)
    let center = UNUserNotificationCenter.current(), seen = Seen(); center.delegate = seen; _ = try await center.requestAuthorization(options: [.alert]); let manager = CLLocationManager(); manager.requestWhenInUseAuthorization()
    func add(_ id: String, entry: Bool, repeats: Bool) async throws {
      let region = CLCircularRegion(center: .init(latitude: 41, longitude: -70), radius: 1000, identifier: id); region.notifyOnEntry = entry; region.notifyOnExit = !entry
      let content = UNMutableNotificationContent(); content.title = id; try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNLocationNotificationTrigger(region: region, repeats: repeats)))
    }
    func move(_ latitude: Double) async { setDeviceLocation(latitude, -70); try? await Task.sleep(for: .milliseconds(250)) }
    try await add("in", entry: true, repeats: false); try await add("out", entry: false, repeats: true); try await add("gone", entry: true, repeats: true); center.removePendingNotificationRequests(withIdentifiers: ["gone"])
    try await Task.sleep(for: .milliseconds(200)); same(seen.now, [], "nothing before a move"); same(await center.pendingNotificationRequests().count, 2, "both wait")
    await move(41); same(seen.now, ["in"], "entered"); same(await center.pendingNotificationRequests().map(\.identifier), ["out"], "the repeated one waits")
    await move(42); same(seen.now, ["in", "out"], "left"); await move(41); await move(42); same(seen.now, ["in", "out", "out"], "left again"); same(await center.pendingNotificationRequests().map(\.identifier), ["out"], "still waits")
    let shown = await center.deliveredNotifications(); check(shown.first { $0.request.identifier == "in" }?.request.trigger is UNLocationNotificationTrigger, "keeps its trigger")
    // An app that was left isn't asked: the system shows the notification.
    let before = seen.now.count; NotificationCenter.default.post(name: .init("UIApplicationDidEnterBackgroundNotification"), object: nil)
    await move(41); await move(42); same(seen.now.count, before, "not asked while away"); let kept = await center.deliveredNotifications(); check(kept.contains { $0.request.identifier == "out" }, "shown by the system")
    NotificationCenter.default.post(name: .init("UIApplicationWillEnterForegroundNotification"), object: nil)
    await move(41); await move(42); same(seen.now.count, before + 1, "asked again")
    finish("Notifications at places")
  }
}
