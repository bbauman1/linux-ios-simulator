import UIKit

// The names of delegate methods in Objective-C, which differ from the Swift ones, and questions to a delegate that is known only by its protocol.
final class Guide: NSObject, UINavigationControllerDelegate, UITableViewDelegate {
    func navigationController(_ n: UINavigationController, didShow v: UIViewController, animated: Bool) {}
    func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) {}
}
@main final class Delegate: UIResponder, UIApplicationDelegate {
    var failures = 0
    func check<T: Equatable>(_ a: T, _ b: T, line: Int = #line) { if a != b { failures += 1; print("line \(line): \(a) is not \(b)") } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let shown = #selector(UINavigationControllerDelegate.navigationController(_:didShow:animated:))
        check(shown.description, "navigationController:didShowViewController:animated:")
        check(#selector(UITableViewDelegate.tableView(_:didSelectRowAt:)).description, "tableView:didSelectRowAtIndexPath:")
        check(#selector(UIScrollViewDelegate.scrollViewDidScroll(_:)).description, "scrollViewDidScroll:")
        let delegate: any UINavigationControllerDelegate = Guide()
        check(delegate.responds(to: shown), true)
        check(delegate.responds(to: #selector(UINavigationControllerDelegate.navigationController(_:willShow:animated:))), false)
        check(delegate.isKind(of: Guide.self), true); check(delegate.isKind(of: UIView.self), false)
        print(failures == 0 ? "delegate-names: all checks passed" : "delegate-names: \(failures) checks failed"); exit(failures == 0 ? 0 : 1)
    }
}
