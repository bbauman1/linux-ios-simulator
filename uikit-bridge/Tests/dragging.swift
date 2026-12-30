// Checks drag and drop from Swift: a row dragged out of a table onto a view that reads its text, and a reordered table. Run with scripts/test.sh.
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

final class Table: UITableViewController, UITableViewDragDelegate, UITableViewDropDelegate {
    var rows = ["One", "Two", "Three"]
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(); cell.textLabel?.text = rows[indexPath.row]; return cell
    }
    override func viewDidLoad() { super.viewDidLoad(); tableView.dragDelegate = self; tableView.dropDelegate = self; tableView.dragInteractionEnabled = true }
    func tableView(_ tableView: UITableView, itemsForBeginning session: any UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        let item = UIDragItem(itemProvider: NSItemProvider(object: rows[indexPath.row]))
        item.localObject = rows[indexPath.row]
        return [item]
    }
    func tableView(_ tableView: UITableView, dropSessionDidUpdate session: any UIDropSession, withDestinationIndexPath destinationIndexPath: IndexPath?) -> UITableViewDropProposal {
        UITableViewDropProposal(operation: tableView.hasActiveDrag ? .move : .copy, intent: .insertAtDestinationIndexPath)
    }
    func tableView(_ tableView: UITableView, performDropWith coordinator: any UITableViewDropCoordinator) {
        guard let to = coordinator.destinationIndexPath, let item = coordinator.items.first, let from = item.sourceIndexPath else { return }
        tableView.performBatchUpdates {
            self.rows.insert(self.rows.remove(at: from.row), at: to.row)
            tableView.deleteRows(at: [from], with: .automatic); tableView.insertRows(at: [to], with: .automatic)
        }
        coordinator.drop(item.dragItem, toRowAt: to)
    }
}
final class Well: UIView, UIDropInteractionDelegate {
    var texts: [String] = []
    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: any UIDropSession) -> Bool { session.canLoadObjects(ofClass: String.self) && !session.canLoadObjects(ofClass: UIImage.self) }
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .copy) }
    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: any UIDropSession) { session.loadObjects(ofClass: String.self) { self.texts = $0 } }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let page = Table(), well = Well(frame: CGRect(x: 100, y: 500, width: 200, height: 100))
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        well.addInteraction(UIDropInteraction(delegate: well))
        window!.addSubview(well)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.first() }
        return true
    }
    func carry(from a: CGPoint, to b: CGPoint) {
        touch(0, 1, a.x, a.y); advance(0.8)
        for i in 1...10 { let k = Double(i) / 10; touch(1, 1, a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k); advance(0.05) }
        touch(3, 1, b.x, b.y); advance(1)
    }
    func row(_ i: Int) -> CGPoint { let r = page.tableView.convert(page.tableView.rectForRow(at: IndexPath(row: i, section: 0)), to: nil); return CGPoint(x: r.midX, y: r.midY) }
    func first() {
        window!.bringSubviewToFront(well)
        advance(0.1)  // from here on, time moves only when the test says so
        carry(from: row(1), to: CGPoint(x: 200, y: 550))
        // What was dropped arrives on the main queue.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
            let read = well.texts == ["Two"] && page.rows == ["One", "Two", "Three"]
            carry(from: row(0), to: row(2))
            let ok = read && page.rows == ["Two", "Three", "One"] && NSItemProvider(object: UIImage(systemName: "star")!).canLoadObject(ofClass: UIImage.self)
            print(ok ? "dragging: all passed" : "dragging: FAILED \(well.texts) \(page.rows)")
            exit(ok ? 0 : 1)
        }
    }
}
