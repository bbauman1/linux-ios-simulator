// Swift 6 mode, where the types of closures and the main actor's rules are stricter
import UIKit

@MainActor protocol Paging: AnyObject { func page(_ n: Int) }
final class Pager: NSObject {
    var pages: [Int] = []
    @MainActor @objc func turned(sender: UIPageControl) { pages.append(sender.currentPage) }
}
final class Screen: UIViewController {
    var taps = 0
    @objc func tapped() { taps += 1 }
    @objc private func noted(_ n: Notification) { taps += 10 }
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(noted(_:)), name: .init("note"), object: nil)
    }
}
// Constants that code outside of the main actor reads
@MainActor struct Keys { static let name = "name"; static let count: Int = 3 }
func elsewhere(_ f: @escaping @Sendable () -> String) -> String { f() }
@MainActor struct Opener { var open: (URL, @escaping @MainActor @Sendable (Bool) -> Void) -> Void = { UIApplication.shared.open($0, options: [:], completionHandler: $1) } }

@main final class Test: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let pager = Pager(), control = UIPageControl(); control.numberOfPages = 4; control.currentPage = 2
        control.addTarget(pager, action: #selector(Pager.turned(sender:)), for: .valueChanged)
        control.sendActions(for: .valueChanged)
        let screen = Screen(), button = UIButton(type: .system); screen.loadViewIfNeeded()
        button.addTarget(screen, action: #selector(Screen.tapped), for: .touchUpInside); button.sendActions(for: .touchUpInside)
        NotificationCenter.default.post(name: .init("note"), object: nil)
        guard elsewhere({ Keys.name + String(Keys.count) }) == "name3" else { print("swift6: constants"); exit(1) }
        guard pager.pages == [2], screen.taps == 11 else { print("swift6: \(pager.pages) \(screen.taps)"); exit(1) }
        print("swift6: passed"); exit(0)
    }
}
