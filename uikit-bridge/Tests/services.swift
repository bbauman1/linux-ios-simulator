// Symbol effects, search tokens, an app's own keyboard and the frame link from Swift. Run with scripts/test.sh.
import UIKit

/// Moves the simulator's clock.
let advance = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Keys: UIInputViewController {
    override func viewDidLoad() { super.viewDidLoad(); view.frame.size.height = 180 }
    func press() { textDocumentProxy.insertText("7") }
}
final class Field: UITextField {
    let keys = Keys()
    override var inputViewController: UIInputViewController? { keys }
}
final class Pager: NSObject, UIPageControlTimerProgressDelegate {
    var seen = 0
    func pageControlTimerProgressDidChange(_ progress: UIPageControlTimerProgress) { seen += 1 }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        let window = self.window!, page = window.rootViewController!
        advance(0.1)

        let star = UIImageView(image: UIImage(systemName: "star"))
        page.view.addSubview(star)
        advance(0.1)
        // The parts of the icon move inside its picture
        func picture() -> Data { UIGraphicsImageRenderer(bounds: star.bounds.insetBy(dx: -10, dy: -10)).pngData { _ in star.drawHierarchy(in: star.bounds, afterScreenUpdates: false) } }
        let still = picture()
        var ended = 0
        star.addSymbolEffect(.bounce) { ended += $0.isFinished && $0.sender === star ? 1 : 0 }
        advance(0.15)
        check("bounces", picture() != still && ended == 0)
        advance(0.6)
        check("ends", picture() == still && ended == 1)
        star.addSymbolEffect(.pulse)
        advance(2)
        check("pulses on", picture() != still)
        star.removeSymbolEffect(ofType: .pulse)
        advance(0.1)
        check("stops", picture() == still)
        star.addSymbolEffect(.disappear)
        advance(1)
        check("is gone", picture() != still && star.alpha == 1)
        star.addSymbolEffect(.appear)
        advance(1)
        check("is back", picture() == still)
        star.addSymbolEffect(.wiggle.left, options: .repeat(2).speed(2))
        star.setSymbolImage(UIImage(systemName: "heart")!, contentTransition: .replace.downUp)
        advance(1)

        let search = UISearchController(searchResultsController: nil).searchBar.searchTextField
        let token = UISearchToken(icon: UIImage(systemName: "photo"), text: "Photos")
        token.representedObject = 3
        search.insertToken(token, at: 0)
        check("token \(String(describing: search.tokens.first?.representedObject))", search.tokens.first?.representedObject as? Int == 3)
        for (value, back) in [(true, true), (2.5, 2.5), (NSNumber(value: 7), 7), ("a", "a")] as [(Any, AnyHashable)] {
            token.representedObject = value
            check("\(value) comes back", token.representedObject as? AnyHashable == back)
        }
        search.tokenBackgroundColor = .systemBlue

        let field = Field(frame: CGRect(x: 20, y: 200, width: 200, height: 40))
        page.view.addSubview(field)
        field.becomeFirstResponder()
        advance(1)
        field.keys.press(); field.keys.press()
        check("own keys", field.text == "77" && field.keys.view.window != nil && field.keys.textDocumentProxy.documentContextBeforeInput == "77")
        field.resignFirstResponder()

        let dots = UIPageControl(), timer = UIPageControlTimerProgress(preferredDuration: 1), pager = Pager()
        dots.numberOfPages = 2; dots.progress = timer; timer.delegate = pager
        page.view.addSubview(dots)
        timer.resumeTimer()
        advance(1.5)
        check("page moves", dots.currentPage == 1 && pager.seen > 50)

        var frames = 0
        let link = UIUpdateLink(view: star) { _, info in frames += info.modelTime > 0 ? 1 : 0 }
        link.isEnabled = true
        advance(0.5)
        check("frames \(frames)", frames > 25)
        link.isEnabled = false
        check("status bar", window.windowScene?.statusBarManager?.isStatusBarHidden != true)
        check("no data", NSDataAsset(name: "nothing") == nil)
        check("rotor", UIAccessibilityCustomRotor(name: "Links") { _ in nil }.name == "Links")
        UIView.animate(withDuration: 0.1) { UIView.modifyAnimations(withRepeatCount: 2, autoreverses: true) { star.center.x += 5 } }

        let options = UIViewController.Transition.ZoomOptions()
        options.interactiveDismissShouldBegin = { $0.willBegin }
        options.dimmingColor = .black
        let big = UIViewController(), navigation = UINavigationController(rootViewController: UIViewController())
        window.rootViewController = navigation
        navigation.topViewController!.view.addSubview(star)
        advance(0.1)
        big.preferredTransition = .zoom(options: options) { context in context.zoomedViewController === big ? star : nil }
        navigation.pushViewController(big, animated: true)
        advance(1)
        check("zoomed", big.view.window != nil && navigation.viewControllers.count == 2)
        big.preferredTransition = .zoom { _ in nil }
        navigation.popViewController(animated: true)
        advance(1)
        check("zoomed back", big.view.window == nil)
        big.preferredTransition = .crossDissolve()
        check("dissolves", big.modalTransitionStyle == .crossDissolve)
        print(failed == 0 ? "services: all passed" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
