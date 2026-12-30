// SwiftUI brings UIKit along on Apple, and that brings UserNotifications. No other name here is UIKit's.
import SwiftUI

@main struct NotificationNames {
  static func main() {
    let content = UNMutableNotificationContent(); content.title = "a"; content.sound = UNNotificationSound.default
    let request = UNNotificationRequest(identifier: "b", content: content, trigger: nil)
    precondition(request.content.title == "a"); print("notification names passed")
  }
}
