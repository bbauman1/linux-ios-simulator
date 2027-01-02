// What BonMot and IBAnimatable do: numbers and methods of an AnyObject, a delegate's window with two marks, and overrides that were missing.
import UIKit

private let fontSelector = NSSelectorFromString("font")
private func font(of item: AnyObject) -> UIFont? {
    if item.responds(to: fontSelector) { return item.perform(fontSelector).takeUnretainedValue() as? UIFont }
    return nil
}
private func duration(_ info: [AnyHashable: Any]?) -> Double { (info?["duration"] as AnyObject).doubleValue ?? 0.5 }

final class Jump: UIStoryboardSegue { override func perform() { identifierSeen = identifier } }
@MainActor private var identifierSeen: String?
@MainActor private func jump(_ type: UIStoryboardSegue.Type?) -> UIStoryboardSegue? {
    guard let type = type else { return nil }
    return type.init(identifier: "jump", source: UIViewController(), destination: UIViewController())
}

final class Item: UIBarButtonItem { override func prepareForInterfaceBuilder() { super.prepareForInterfaceBuilder() } }
final class Sizes: UIPresentationController {
    var heard = 0
    override func size(forChildContentContainer container: UIContentContainer, withParentContainerSize parentSize: CGSize) -> CGSize { CGSize(width: parentSize.width / 2, height: parentSize.height) }
    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) { super.preferredContentSizeDidChange(forChildContentContainer: container); heard += 1 }
}
final class Parent: UIViewController {
    var heard = 0
    override func preferredContentSizeDidChange(forChildContentContainer container: UIContentContainer) { super.preferredContentSizeDidChange(forChildContentContainer: container); heard += 1 }
}

@main final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window?.rootViewController = UIViewController(); window?.makeKeyAndVisible()
        var bad = 0
        func check(_ ok: Bool, _ what: String) { if !ok { bad += 1; print("FAIL", what) } }
        check(duration(["duration": 0.25]) == 0.25 && duration(nil) == 0.5 && duration([:]) == 0.5, "numbers")
        let label = UILabel(); label.font = .systemFont(ofSize: 31)
        check(font(of: label)?.pointSize == 31 && font(of: UIView()) == nil, "perform")
        if let container = application.delegate { check(container.window??.traitCollection != nil, "window") } else { check(false, "delegate") }
        let segue = jump(Jump.self)
        segue?.perform()
        check(segue is Jump && identifierSeen == "jump", "segue")
        Item().prepareForInterfaceBuilder()
        let traits: UIFontDescriptor.SymbolicTraits = [.traitExpanded, .traitCondensed, .traitVertical, .traitUIOptimized, .traitTightLeading, .traitLooseLeading]
        check(traits.rawValue == 0x19860, "traits")
        let page = UIViewController(), sizes = Sizes(presentedViewController: page, presenting: nil)
        check(sizes.size(forChildContentContainer: page, withParentContainerSize: CGSize(width: 10, height: 4)) == CGSize(width: 5, height: 4), "size")
        sizes.preferredContentSizeDidChange(forChildContentContainer: page)
        check(sizes.heard == 1, "presentation")
        let parent = Parent(); parent.addChild(page)
        page.preferredContentSize = CGSize(width: 1, height: 2); page.preferredContentSize = CGSize(width: 1, height: 2)
        check(parent.heard == 1, "parent \(parent.heard)")
        print(bad == 0 ? "all passed" : "\(bad) failed")
        exit(bad == 0 ? 0 : 1)
    }
}
