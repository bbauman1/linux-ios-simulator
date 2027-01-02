import UIKit
// A window with a page, a field that has the keyboard and a view that listens for it: all go when the app lets go of the window.
final class Listening: UIView {
    nonisolated(unsafe) static var alive = 0
    override init(frame: CGRect) { super.init(frame: frame); Listening.alive += 1
        NotificationCenter.default.addObserver(self, selector: #selector(up(_:)), name: UIResponder.keyboardWillShowNotification, object: nil) }
    required init?(coder: NSCoder) { fatalError() }
    @objc func up(_ n: Notification) {}
    deinit { Listening.alive -= 1 }
}
final class Page: UIViewController {
    nonisolated(unsafe) static var alive = 0
    override init(nibName n: String?, bundle b: Bundle?) { super.init(nibName: n, bundle: b); Page.alive += 1 }
    required init?(coder: NSCoder) { fatalError() }
    deinit { Page.alive -= 1 }
}
@main final class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?, second: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
        Task { @MainActor in
            for way in 0..<4 {
                second = UIWindow(frame: UIScreen.main.bounds)
                let p = Page(nibName: nil, bundle: nil); second!.rootViewController = p; second!.isHidden = false
                let box: UIView = way > 0 ? Listening(frame: p.view.bounds) : UIView(frame: p.view.bounds); p.view.addSubview(box)
                if way > 1 { let f = UITextField(frame: CGRect(x: 0, y: 200, width: 200, height: 40)); box.addSubview(f); f.becomeFirstResponder() }
                if way > 2 { box.addGestureRecognizer(UITapGestureRecognizer(target: box, action: #selector(UIView.layoutIfNeeded))) }
                try? await Task.sleep(nanoseconds: 700_000_000)
                second!.windowScene = nil; second = nil
                try? await Task.sleep(nanoseconds: 10_000_000)
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            print("ALIVE", Page.alive, Listening.alive); exit(Page.alive + Listening.alive == 0 ? 0 : 1)
        }
        return true
    }
}
