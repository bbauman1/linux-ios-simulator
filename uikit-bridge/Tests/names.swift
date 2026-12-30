// Names of constants and of the layout manager's methods, as Apple's SDK has them.
import UIKit
final class Delegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool { launchOptions?[.url] == nil }
}
@main struct Main {
  @MainActor static func main() {
    var bad = 0
    func check(_ ok: Bool, _ line: Int = #line) { if !ok { bad += 1; print("names: line \(line) failed") } }
    check(UIApplication.LaunchOptionsKey.shortcutItem.rawValue == "UIApplicationLaunchOptionsShortcutItemKey")
    let launched: (UIApplication, [UIApplication.LaunchOptionsKey: Any]?) -> Bool = Delegate().application(_:didFinishLaunchingWithOptions:)
    _ = launched
    let all: [Notification.Name] = [UIScene.willDeactivateNotification, UIScene.didActivateNotification, UIScene.willConnectNotification, UIScene.didDisconnectNotification,
      UIScene.willEnterForegroundNotification, UIScene.didEnterBackgroundNotification, UITextInputMode.currentInputModeDidChangeNotification, UIPasteboard.changedNotification,
      UIContentSizeCategory.didChangeNotification, UIMenuController.willShowMenuNotification]
    check(Set(all).count == all.count)
    check(NSCoder.cgRect(for: NSCoder.string(for: CGRect(x: 1, y: 2.5, width: 3, height: 4))) == CGRect(x: 1, y: 2.5, width: 3, height: 4))
    check(NSCoder.string(for: CGPoint(x: 1, y: 2)) == "{1, 2}" && NSCoder.cgSize(for: "none") == .zero)
    var white: CGFloat = 0
    UIConfigurationColorTransformer.grayscale(.red).getWhite(&white, alpha: nil)
    check(abs(white - 0.2126) < 0.01)
    check(NSAttributedString.Key.accessibilitySpeechPitch.rawValue == "UIAccessibilitySpeechAttributePitch")
    check(UIApplication.openNotificationSettingsURLString == "app-settings:notifications")
    let view = UIView(frame: CGRect(x: 10, y: 20, width: 5, height: 5))
    check(UIAccessibility.convertToScreenCoordinates(view.bounds, in: view).width == 5)
    check(UIAccessibility.convertToScreenCoordinates(UIBezierPath(rect: view.bounds), in: view).bounds.height == 5)

    let storage = NSTextStorage(string: "one two three four five six", attributes: [.font: UIFont.systemFont(ofSize: 20)])
    let manager = NSLayoutManager(), container = NSTextContainer(size: CGSize(width: 90, height: 1000))
    storage.addLayoutManager(manager)
    manager.addTextContainer(container)
    manager.ensureLayout(for: container)
    let all2 = manager.glyphRange(for: container)
    var line = NSRange()
    let first = manager.lineFragmentRect(forGlyphAt: 0, effectiveRange: &line)
    check(first.height > 20 && line.location == 0 && line.length < all2.length)
    check(manager.lineFragmentUsedRect(forGlyphAt: 0, effectiveRange: nil).width <= first.width)
    check(manager.location(forGlyphAt: 1).x > 0)
    check(manager.textContainer(forGlyphAt: 0, effectiveRange: nil) === container)
    check(manager.usedRect(for: container).height > first.height)
    check(manager.boundingRect(forGlyphRange: line, in: container).height > 0)
    check(manager.glyphIndex(for: CGPoint(x: 1, y: 1), in: container) == 0)
    check(manager.characterIndex(for: CGPoint(x: 1, y: 1), in: container, fractionOfDistanceBetweenInsertionPoints: nil) == 0)
    check(manager.characterIndexForGlyph(at: 2) == 2 && manager.glyphIndexForCharacter(at: 2) == 2)
    check(manager.characterRange(forGlyphRange: line, actualGlyphRange: nil) == manager.glyphRange(forCharacterRange: line, actualCharacterRange: nil))
    storage.append(NSAttributedString(string: " seven"))
    storage.replaceCharacters(in: NSRange(location: 0, length: 3), with: "ONE")
    storage.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 3))
    var run = NSRange()
    check(storage.string == "ONE two three four five six seven" && storage.length == 33)
    check(storage.attribute(.foregroundColor, at: 1, effectiveRange: &run) as? UIColor == .red && run == NSRange(location: 0, length: 3))
    check(storage.attribute(.foregroundColor, at: 5, effectiveRange: nil) == nil)
    check(UIBarButtonItem(systemItem: .flexibleSpace).customView == nil && UIBarButtonItem(systemItem: .add, primaryAction: UIAction { _ in }).primaryAction != nil)
    var lines = 0
    manager.enumerateLineFragments(forGlyphRange: all2) { _, _, _, _, _ in lines += 1 }
    check(lines > 1)
    let from = UIViewController(), to = UIViewController(), segue = UIStoryboardSegue(identifier: "a", source: from, destination: to)
    check(segue.source == from && segue.destination == to)
    let path = IndexPath(row: 3, section: 2) as NSIndexPath
    check(path.row == 3 && path.item == 3 && path.section == 2 && NSIndexPath(row: 3, section: 2) == path)
    print(bad == 0 ? "names: all passed" : "names: \(bad) failed")
    exit(bad == 0 ? 0 : 1)
  }
}
