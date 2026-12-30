// Checks drop placeholders and adding to a running drag from Swift. Run with scripts/test.sh.
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

final class Table: UITableViewController, UITableViewDragDelegate, UITableViewDropDelegate {
    var rows = ["One", "Two", "Three"], chosen: [String] = []
    var waiting: [any UITableViewDropPlaceholderContext] = []
    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "wait")
        tableView.dragDelegate = self; tableView.dropDelegate = self; tableView.dragInteractionEnabled = true
    }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(); cell.textLabel?.text = rows[indexPath.row]; return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) { chosen.append(rows[indexPath.row]) }
    func carry(_ i: Int) -> [UIDragItem] {
        let item = UIDragItem(itemProvider: NSItemProvider(object: rows[i])); item.localObject = rows[i]; return [item]
    }
    func tableView(_ tableView: UITableView, itemsForBeginning session: any UIDragSession, at indexPath: IndexPath) -> [UIDragItem] { carry(indexPath.row) }
    func tableView(_ tableView: UITableView, itemsForAddingTo session: any UIDragSession, at indexPath: IndexPath, point: CGPoint) -> [UIDragItem] { carry(indexPath.row) }
    func tableView(_ tableView: UITableView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal {
        UITableViewDropProposal(operation: .copy, intent: .insertAtDestinationIndexPath)
    }
    func tableView(_ tableView: UITableView, performDropWith coordinator: any UITableViewDropCoordinator) {
        guard let to = coordinator.destinationIndexPath else { return }
        for item in coordinator.items {
            let place = UITableViewDropPlaceholder(insertionIndexPath: to, reuseIdentifier: "wait", rowHeight: 60)
            place.cellUpdateHandler = { $0.textLabel?.text = "Loading" }
            waiting.append(coordinator.drop(item.dragItem, to: place))
        }
    }
    var shown: [String] { (0..<tableView.numberOfRows(inSection: 0)).map { tableView.cellForRow(at: IndexPath(row: $0, section: 0))?.textLabel?.text ?? "?" } }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let page = Table()
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func row(_ i: Int) -> CGPoint { let r = page.tableView.convert(page.tableView.rectForRow(at: IndexPath(row: i, section: 0)), to: nil); return CGPoint(x: r.midX, y: r.midY) }
    func check(_ ok: Bool, _ what: String) { if !ok { print("placeholders: FAILED \(what)"); exit(1) } }
    func run() {
        advance(0.1)
        let a = row(0), b = CGPoint(x: row(1).x, y: row(1).y + 8), c = row(2)
        touch(0, 1, a.x, a.y); advance(0.8)
        for i in 1...10 { let k = Double(i) / 10; touch(1, 1, a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k); advance(0.05) }
        touch(0, 2, c.x, c.y); advance(0.05); touch(3, 2, c.x, c.y); advance(0.4)
        touch(1, 1, b.x, b.y + 1); advance(0.1); touch(3, 1, b.x, b.y + 1); advance(1)
        check(page.shown == ["One", "Two", "Loading", "Loading", "Three"], "\(page.shown)")
        let last = row(4)
        touch(0, 1, last.x, last.y); advance(0.05); touch(3, 1, last.x, last.y); advance(0.4)
        check(page.chosen == ["Three"], "chosen \(page.chosen)")
        check(page.tableView.dataSourceIndexPath(forPresentationIndexPath: IndexPath(row: 4, section: 0)) == IndexPath(row: 2, section: 0), "index path")
        for place in page.waiting {
            check(place.commitInsertion { page.rows.insert("New " + (place.dragItem.localObject as! String), at: $0.row) }, "commit")
            advance(0.5)
        }
        check(page.shown == ["One", "Two", "New One", "New Three", "Three"] && page.shown == page.rows && !page.tableView.hasUncommittedUpdates, "\(page.shown) \(page.rows)")
        print("placeholders: all passed")
        exit(0)
    }
}
