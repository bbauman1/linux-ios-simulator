import CoreLocation
import Foundation

/// Waiting notifications between two starts of the app. The system keeps them on iOS, here they are among the app's settings.
/// Those that wait for a place are due in the distant future.
enum Kept {
  private static let key = "simulator.UNPendingRequests"
  nonisolated(unsafe) private static let parts: [(String, WritableKeyPath<DateComponents, Int?>)] = [
    ("era", \.era), ("year", \.year), ("month", \.month), ("day", \.day), ("hour", \.hour), ("minute", \.minute), ("second", \.second), ("nanosecond", \.nanosecond),
    ("weekday", \.weekday), ("weekdayOrdinal", \.weekdayOrdinal), ("quarter", \.quarter), ("weekOfMonth", \.weekOfMonth), ("weekOfYear", \.weekOfYear), ("yearForWeekOfYear", \.yearForWeekOfYear),
  ]

  static func write(_ all: [(request: UNNotificationRequest, due: Date)]) {
    let list = all.compactMap { one -> [String: Any]? in
      let v = one.request.content.values
      var d: [String: Any] = ["id": one.request.identifier, "due": one.due, "title": v.title, "subtitle": v.subtitle, "body": v.body, "category": v.category, "thread": v.thread, "launchImage": v.launchImage,
        "level": Int(v.level.rawValue), "relevance": v.relevance]
      if let badge = v.badge { d["badge"] = badge.intValue }
      if let sound = v.sound { d["sound"] = sound.name ?? "" }
      if let target = v.target { d["target"] = target }
      if let filter = v.filter { d["filter"] = filter }
      if !v.attachments.isEmpty { d["attachments"] = v.attachments.map { ["id": $0.identifier, "path": $0.url.path] } }
      var info: [String: Any] = [:]; for (k, x) in v.userInfo { if let k = k as? String { info[k] = x } }
      if !info.isEmpty, let data = try? PropertyListSerialization.data(fromPropertyList: info, format: .binary, options: 0) { d["userInfo"] = data }
      switch one.request.trigger {
      case let t as UNTimeIntervalNotificationTrigger: d["interval"] = t.timeInterval; d["made"] = t.made
      case let t as UNCalendarNotificationTrigger:
        var date: [String: Any] = [:]
        for (name, path) in parts { if let n = t.dateComponents[keyPath: path] { date[name] = n } }
        if let zone = t.dateComponents.timeZone { date["zone"] = zone.identifier }
        d["date"] = date
      case let t as UNLocationNotificationTrigger:
        guard let region = t.region as? CLCircularRegion else { return nil }
        d["place"] = ["latitude": region.center.latitude, "longitude": region.center.longitude, "radius": region.radius, "name": region.identifier, "entry": region.notifyOnEntry, "exit": region.notifyOnExit] as [String: Any]
      default: return nil
      }
      d["repeats"] = one.request.trigger?.repeats ?? false
      return d
    }
    if list.isEmpty { UserDefaults.standard.removeObject(forKey: key) } else { UserDefaults.standard.set(list, forKey: key) }
  }
  static func read() -> [(request: UNNotificationRequest, due: Date)] {
    (UserDefaults.standard.array(forKey: key) as? [[String: Any]] ?? []).compactMap { d in
      guard let id = d["id"] as? String, let due = d["due"] as? Date else { return nil }
      func text(_ name: String) -> String { d[name] as? String ?? "" }
      var v = UNNotificationContent.Values()
      v.title = text("title"); v.subtitle = text("subtitle"); v.body = text("body"); v.category = text("category"); v.thread = text("thread"); v.launchImage = text("launchImage")
      v.level = UNNotificationInterruptionLevel(rawValue: UInt(d["level"] as? Int ?? 1)) ?? .active; v.relevance = d["relevance"] as? Double ?? 0
      v.badge = (d["badge"] as? Int).map { NSNumber(value: $0) }; v.sound = (d["sound"] as? String).map { UNNotificationSound($0.isEmpty ? nil : $0) }
      v.target = d["target"] as? String; v.filter = d["filter"] as? String
      v.attachments = (d["attachments"] as? [[String: String]] ?? []).compactMap { try? UNNotificationAttachment(identifier: $0["id"] ?? "", url: URL(fileURLWithPath: $0["path"] ?? "")) }
      if let data = d["userInfo"] as? Data, let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] { for (k, x) in info { v.userInfo[k] = x } }
      let repeats = d["repeats"] as? Bool ?? false, trigger: UNNotificationTrigger
      if let seconds = d["interval"] as? Double {
        let t = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: repeats); t.made = d["made"] as? Date ?? Date(); t.isKept = true; trigger = t
      } else if let date = d["date"] as? [String: Any] {
        var c = DateComponents(); for (name, path) in parts { if let n = date[name] as? Int { c[keyPath: path] = n } }
        c.timeZone = (date["zone"] as? String).flatMap { TimeZone(identifier: $0) }
        trigger = UNCalendarNotificationTrigger(dateMatching: c, repeats: repeats)
      } else if let place = d["place"] as? [String: Any], let latitude = place["latitude"] as? Double, let longitude = place["longitude"] as? Double, let radius = place["radius"] as? Double {
        let region = CLCircularRegion(center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude), radius: radius, identifier: place["name"] as? String ?? "")
        region.notifyOnEntry = place["entry"] as? Bool ?? true; region.notifyOnExit = place["exit"] as? Bool ?? true
        trigger = UNLocationNotificationTrigger(region: region, repeats: repeats)
      } else { return nil }
      return (UNNotificationRequest(identifier: id, content: UNNotificationContent(v), trigger: trigger), due)
    }
  }
}
