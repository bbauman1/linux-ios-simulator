// Checks what apps ask the device, the application and fonts about. Run with scripts/test.sh.
import UIKit

final class Delegate: UIResponder, UIApplicationDelegate {
    static var heard: [String] = []
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        Self.heard.append("delegate"); return true
    }
}
/// Nothing in Swift keeps the storage that it listens to.
final class Typing: UITextView {
    var notes = 0
    override init(frame: CGRect, textContainer: NSTextContainer?) {
        super.init(frame: frame, textContainer: textContainer)
        NotificationCenter.default.addObserver(self, selector: #selector(edited(_:)), name: NSTextStorage.didProcessEditingNotification, object: textStorage)
    }
    required init?(coder: NSCoder) { fatalError() }
    @objc private func edited(_ note: Notification) { notes += 1 }
}

@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        let device = UIDevice.current
        check("model", device.model == "iPhone" && device.systemName == "iOS" && device.userInterfaceIdiom == .phone)
        check("version", device.systemVersion.split(separator: ".").count >= 2)
        check("vendor", device.identifierForVendor != nil && device.identifierForVendor == UIDevice.current.identifierForVendor)
        check("orientation", device.orientation == .unknown)
        device.beginGeneratingDeviceOrientationNotifications()
        check("orientation when asked for", device.orientation == .portrait && device.isGeneratingDeviceOrientationNotifications)
        check("battery", device.batteryLevel == -1 && device.batteryState == .unknown)
        check("screen", UIScreen.main.nativeBounds.width == UIScreen.main.bounds.width * UIScreen.main.scale && UIScreen.main.traitCollection.userInterfaceStyle == .light)

        check("accessibility", !UIAccessibility.isVoiceOverRunning && !UIAccessibility.isReduceMotionEnabled && UIAccessibility.isShakeToUndoEnabled)
        UIAccessibility.post(notification: .announcement, argument: "Hello")
        check("accessibility names", UIAccessibility.voiceOverStatusDidChangeNotification.rawValue == "UIAccessibilityVoiceOverStatusDidChangeNotification")
        check("application names", UIApplication.didEnterBackgroundNotification.rawValue == "UIApplicationDidEnterBackgroundNotification" && UIBackgroundTaskIdentifier.invalid.rawValue == 0)

        let action = UIAction(title: "Sort", identifier: UIAction.Identifier("sort"), attributes: .disabled) { _ in }
        check("actions", action.identifier.rawValue == "sort" && action.attributes == .disabled)
        check("menu names", UIMenu.Identifier.file.rawValue == "com.apple.menu.file" && UIMenu(title: "", identifier: .file, children: [action]).identifier == .file)
        let key = UIKeyCommand(title: "New", action: Selector("new:"), input: "N", modifierFlags: [.command, .shift])
        check("key commands", key.input == "N" && key.modifierFlags.contains(.command) && key.title == "New" && UIKeyCommand.inputUpArrow == "UIKeyInputUpArrow")
        let command = UICommand(title: "Copy", action: Selector("copy:"), state: .on)
        check("commands", command.state == .on && command.title == "Copy")
        let swipe = UISwipeGestureRecognizer()
        swipe.direction = [.left, .right]
        check("swipes", swipe.direction.contains(.left) && !swipe.direction.contains(.up))
        UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.5)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UISelectionFeedbackGenerator().selectionChanged()
        let alert = UIAlertView(); alert.title = "Defeat"
        check("old alerts", alert.addButton(withTitle: "OK") == 0 && alert.numberOfButtons == 1 && alert.buttonTitle(at: 0) == "OK")
        check("extensions", UIViewController().extensionContext == nil)

        let base = UIFont.systemFont(ofSize: 17)
        let digits = UIFont(descriptor: base.fontDescriptor.addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.featureIdentifier: kNumberSpacingType, UIFontDescriptor.FeatureKey.typeIdentifier: kMonospacedNumbersSelector]]]), size: 0)
        func width(_ s: String, _ f: UIFont) -> CGFloat { (s as NSString).size(withAttributes: [.font: f]).width }
        check("even digits", abs(width("1111", digits) - width("0000", digits)) < 0.01 && digits.fontDescriptor.object(forKey: .featureSettings) != nil)
        let heavy = UIFont(descriptor: base.fontDescriptor.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.bold], .size: 30]), size: 0)
        check("size and weight", heavy.pointSize == 30 && heavy.fontDescriptor.symbolicTraits.contains(.traitBold))

        let box = ("one two three four" as NSString).boundingRect(with: CGSize(width: 60, height: 1000), options: .usesLineFragmentOrigin, attributes: [.font: base], context: nil)
        check("wrapped text", box.width <= 60 && box.height > 40 && NSAttributedString(string: "a", attributes: [.font: base]).size().height > 20)
        check("text size order", UIContentSizeCategory.small < .accessibilityMedium && UIContentSizeCategory.accessibilityLarge.isAccessibilityCategory && !UIContentSizeCategory.large.isAccessibilityCategory)
        UITableView.appearance().backgroundColor = .red
        UINavigationBar.appearance().tintColor = .green
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), table = UITableView(), plain = UIScrollView()
        window.addSubview(table); window.addSubview(plain)
        UIBarButtonItem.appearance().setTitleTextAttributes([.foregroundColor: UIColor.red], for: .normal)
        let done = UIBarButtonItem(title: "Done", style: .done, target: nil, action: nil)
        done.setTitleTextAttributes([.font: UIFont.boldSystemFont(ofSize: 20)], for: .normal)
        check("bar item attributes", (done.titleTextAttributes(for: .normal)?[.font] as? UIFont)?.pointSize == 20 && done.titleTextAttributes(for: .highlighted) == nil)
        check("appearance", table.backgroundColor == .red && plain.backgroundColor != .red)

        func identifier(_ x: any NSCopying) -> any NSCopying { UIContextMenuConfiguration(identifier: x).identifier }
        check("identifiers", identifier(IndexPath(row: 3, section: 1) as NSCopying) as? IndexPath == IndexPath(row: 3, section: 1) && identifier("a" as NSString) as? String == "a")

        let center = NotificationCenter.default
        _ = center.addObserver(forName: UIApplication.didFinishLaunchingNotification, object: nil, queue: nil) { _ in MainActor.assumeIsolated { Delegate.heard.append("launched") } }
        _ = center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: nil) { _ in MainActor.assumeIsolated {
            Delegate.heard.append("active")
            check("order", Delegate.heard == ["delegate", "launched", "active"])
            let app = UIApplication.shared, a = app.beginBackgroundTask(), b = app.beginBackgroundTask(withName: "save") {}
            check("background tasks", a != .invalid && b != .invalid && a != b)
            app.endBackgroundTask(a)
            var edits: [String] = []; let storage = NSTextStorage(string: "a")
            for name in [NSTextStorage.willProcessEditingNotification, NSTextStorage.didProcessEditingNotification] { _ = NotificationCenter.default.addObserver(forName: name, object: storage, queue: nil) { edits.append($0.name.rawValue) } }
            let typing = Typing(); for _ in 0..<3 { typing.textStorage.append(NSAttributedString(string: "c")) }
            check("notes of a text view's storage", typing.notes == 3)
            storage.replaceCharacters(in: NSRange(location: 0, length: 1), with: "b")
            check("only of its own storage", typing.notes == 3)
            check("notes of text storage", edits == ["NSTextStorageWillProcessEditingNotification", "NSTextStorageDidProcessEditingNotification"])
            check("application", app.userInterfaceLayoutDirection == .leftToRight && app.isProtectedDataAvailable && !app.isIdleTimerDisabled)
            print(failed == 0 ? "device: all passed" : "device: \(failed) failed")
            exit(failed == 0 ? 0 : 1)
        } }
        _ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self))
    }
}
