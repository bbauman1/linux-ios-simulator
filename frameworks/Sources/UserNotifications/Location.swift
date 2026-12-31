import CoreLocation
import Foundation

/// Fires when the simulated place enters or leaves the region. The notification center only knows dates, so the request waits for a far one
/// and is added again, due at once, when the device crosses the border.
open class UNLocationNotificationTrigger: UNNotificationTrigger, @unchecked Sendable {
  public let region: CLRegion
  private let lock = NSLock(); /// How often `next` still answers "now": once to check the request and once to schedule it.
  private var due = 0, watcher: Watcher?
  public init(region: CLRegion, repeats: Bool) { self.region = region; super.init(repeats: repeats) }

  override func next(after date: Date) -> Date? {
    lock.withLock {
      if due > 0 { due -= 1; return date }
      if watcher == nil { watcher = Watcher(region) { [weak self] in self?.crossed() } }
      return date.addingTimeInterval(86400 * 3650)
    }
  }
  private func crossed() {
    let center = UNUserNotificationCenter.current()
    center.getPendingNotificationRequests { waiting in
      // One that was removed in the meantime stays silent.
      guard let request = waiting.first(where: { $0.trigger === self }) else { return self.lock.withLock { self.watcher = nil } }
      center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
      self.lock.withLock { self.due = 2; if !self.repeats { self.watcher = nil } }
      center.add(request)
    }
  }
  private final class Watcher: NSObject, CLLocationManagerDelegate, @unchecked Sendable {
    let manager = CLLocationManager(), fire: @Sendable () -> Void
    init(_ region: CLRegion, _ fire: @escaping @Sendable () -> Void) { self.fire = fire; super.init(); manager.delegate = self; manager.startMonitoring(for: region) }
    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) { fire() }
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) { fire() }
  }
}
