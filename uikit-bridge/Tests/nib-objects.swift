// Objects that a storyboard makes beside its pages, such as a transition or a data source, arrive in Swift with their own state.
import UIKit
import Foundation
class Manager: UIPercentDrivenInteractiveTransition { weak var x: NSObject?; var n = 4; lazy var link: CADisplayLink = CADisplayLink(target: self, selector: #selector(tick)); @objc func tick() {} }
class Owner: NSObject { @IBOutlet var manager: Manager!; @IBOutlet var plain: Plain! }
class Plain: NSObject { var n = 5 }
@main class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let node: [String: Any] = ["version": 1, "objects": [["class": "NSObject", "customClass": "Manager", "customModule": "test", "id": "a"], ["class": "NSObject", "customClass": "Plain", "customModule": "test", "id": "b"], ["class": "NSObject", "customClass": "Owner", "customModule": "test", "id": "c", "outlets": [["destination": "a", "property": "manager"], ["destination": "b", "property": "plain"]]]], "placeholders": [:] as [String: Any]]
        let data = try! JSONSerialization.data(withJSONObject: node)
        let all = UINib(data: data, bundle: nil).instantiate(withOwner: nil, options: nil)
        guard all.count == 3, let m = all[0] as? Manager, let p = all[1] as? Plain, let o = all[2] as? Owner else { fatalError("\(all)") }
        precondition(o.manager === m && o.plain === p && m.n == 4 && p.n == 5)
        m.tick()
        print("storyboard-objects: passed")
        exit(0)
    }
}
