import UIKit

// A data source whose parent class conforms. UIKit reaches optional methods that only the subclass has, as Swift makes them @objc
// on Apple's platforms. It doesn't where a generic class is involved: there they need their Objective-C names.
class Base: UIViewController, UITableViewDataSource, UITableViewDelegate {
    var chosen = 0
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 1 }
    func tableView(_ t: UITableView, cellForRowAt i: IndexPath) -> UITableViewCell { UITableViewCell() }
    func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "base" }
}
class Named: Base {
    @objc(numberOfSectionsInTableView:) func numberOfSections(in tableView: UITableView) -> Int { 3 }
    @objc(tableView:titleForFooterInSection:) func tableView(_ t: UITableView, titleForFooterInSection s: Int) -> String? { s == 0 ? "foot" : nil }
    @objc(tableView:didSelectRowAtIndexPath:) func tableView(_ t: UITableView, didSelectRowAt i: IndexPath) { chosen = 7 }
    override func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { "named" }
}
class Plain: Base { func numberOfSections(in tableView: UITableView) -> Int { 5 } }
class Holder<T>: Base {}
class Generic: Holder<Int> { func numberOfSections(in tableView: UITableView) -> Int { 5 } }
class Below: Named { override func numberOfSections(in tableView: UITableView) -> Int { 4 } }
class Again: Plain { override func numberOfSections(in tableView: UITableView) -> Int { 6 } }
class List: UITableViewController { override func numberOfSections(in tableView: UITableView) -> Int { 2 }; override func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 0 } }
class Longer: List { override func tableView(_ t: UITableView, heightForHeaderInSection s: Int) -> CGFloat { 33 } }

@main class App: UIResponder, UIApplicationDelegate {
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        var failures = 0
        func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("inherited-conformance: FAILED \(what)") } }
        let sections = Selector(("numberOfSectionsInTableView:"))
        for (b, count, has) in [(Base(), 1, false), (Named(), 3, true), (Plain(), 5, true), (Generic(), 1, false), (Below(), 4, true), (Again(), 6, true)] as [(Base, Int, Bool)] {
            let t = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)); t.dataSource = b; t.delegate = b; t.reloadData()
            check(t.numberOfSections == count && b.responds(to: sections) == has, "\(type(of: b)): \(t.numberOfSections)")
            check(b.responds(to: Selector(("tableView:didSelectRowAtIndexPath:"))) == b is Named, "\(type(of: b)) selects")
            let source = t.dataSource!
            check(source.tableView?(t, titleForHeaderInSection: 0) == (b is Named ? "named" : "base"), "\(type(of: b)): title")
            if b is Named {
                check(source.tableView?(t, titleForFooterInSection: 0) == "foot" && source.tableView?(t, titleForFooterInSection: 1) == .some(nil), "footer")
                t.delegate?.tableView?(t, didSelectRowAt: IndexPath(row: 0, section: 0)); check(b.chosen == 7, "a method without a result")
            }
        }
        let l = Longer(); l.loadViewIfNeeded()
        check(l.tableView.numberOfSections == 2 && l.responds(to: Selector(("tableView:heightForHeaderInSection:"))), "a table view controller")
        print(failures == 0 ? "inherited-conformance: all passed" : "inherited-conformance: \(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
