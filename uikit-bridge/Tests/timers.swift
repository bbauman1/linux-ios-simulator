// Timers with a target wait for their first interval and carry their userInfo. And a pattern that asks for a UIFont stays a pattern.
import UIKit

@main class AppDelegate: UIResponder, UIApplicationDelegate {
    var start = Date(), count = 0
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let attributes: [NSAttributedString.Key: Any]? = [.font: UIFont.systemFont(ofSize: 21)]
        if case let font as UIFont = attributes?[.font] { precondition(font.pointSize == 21) } else { fatalError("no font") }
        if case let color as UIColor = attributes?[.font] { fatalError("\(color)") }
        start = Date()
        Timer.scheduledTimer(timeInterval: 0.3, target: self, selector: #selector(beat(_:)), userInfo: ["key": "value"], repeats: true)
        return true
    }
    @objc func beat(_ timer: Timer) {
        count += 1
        precondition(Date().timeIntervalSince(start) > 0.29 * Double(count), "early")
        precondition((timer.userInfo as? [String: String])?["key"] == "value")
        if count == 2 { timer.invalidate(); print("timers: passed"); exit(0) }
    }
}
