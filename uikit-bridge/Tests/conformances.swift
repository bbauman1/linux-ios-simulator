import UIKit

// Delegates and data sources whose conformance is written down in different ways. Objective-C has to find the methods of each.
class Plain: NSObject {}
extension Plain: UITableViewDataSource {
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 3 }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
}
final class Below: Plain, UITableViewDelegate {
    func tableView(_ t: UITableView, heightForRowAt i: IndexPath) -> CGFloat { 30 }
}
final class Generic<Item>: NSObject { var items: [Item]; init(_ i: [Item]) { items = i } }
extension Generic: UITableViewDataSource where Item: Equatable {
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { items.count }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
}
/// A protocol of the app that brings one of UIKit's along
protocol Listing: UITableViewDataSource {}
final class Own: NSObject, Listing {
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 7 }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
}
extension NSLayoutAnchor {  // members of a generic class of UIKit's (ChatLayout)
    @objc func pin(to other: NSLayoutAnchor<AnchorType>, priority: UILayoutPriority) -> NSLayoutConstraint {
        let c = constraint(equalTo: other); c.priority = priority; return c
    }
}
/// A protocol of the app that makes objects (YetAnotherAnimationLibrary)
protocol Mixed { static func from(_ v: [CGFloat]) -> Self }
extension UIColor: Mixed {
    static func from(_ v: [CGFloat]) -> Self { v.count == 1 ? self.init(white: v[0], alpha: 1) : self.init(cgColor: CGColor(red: v[0], green: v[1], blue: v[2], alpha: 1)) }
}

@main struct Test {
    @MainActor static func main() {
        func table(_ source: any UITableViewDataSource) -> UITableView {
            let t = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
            t.dataSource = source; t.delegate = source as? any UITableViewDelegate
            t.reloadData(); t.layoutIfNeeded()
            return t
        }
        let plain = Plain(), below = Below(), generic = Generic(["a", "b"]), own = Own()
        let a = table(plain), b = table(below), c = table(generic), d = table(own)
        let found: [CGFloat] = [CGFloat(a.numberOfRows(inSection: 0)), CGFloat(b.numberOfRows(inSection: 0)), b.rectForRow(at: IndexPath(row: 1, section: 0)).height,
                                CGFloat(c.numberOfRows(inSection: 0)), CGFloat(d.numberOfRows(inSection: 0))]
        var green: CGFloat = 0, white: CGFloat = 0
        UIColor.from([0, 0.5, 1]).getRed(nil, green: &green, blue: nil, alpha: nil); UIColor.from([0.25]).getWhite(&white, alpha: nil)
        let ok = found == [3, 3, 30, 2, 7] && abs(green - 0.5) < 0.01 && abs(white - 0.25) < 0.01 && a.topAnchor.pin(to: b.topAnchor, priority: .defaultLow).priority == .defaultLow
        withExtendedLifetime((plain, below, generic, own)) {}  // tables don't keep their sources
        print(ok ? "conformances: all passed" : "FAILED conformances: \(found)")
        exit(ok ? 0 : 1)
    }
}
