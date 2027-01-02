// SwiftUI in table cells and in Auto Layout gets the height that its text needs at the width it has. Run with scripts/test.sh.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let long = "A longer text that certainly needs more than one line at the width of a phone, even in a small font"

final class Rows: UITableViewController {
    var texts = ["Short", long, "Short"]
    override func viewDidLoad() { super.viewDidLoad(); tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell") }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { texts.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath), text = texts[indexPath.row]
        cell.contentConfiguration = UIHostingConfiguration { VStack(alignment: .leading) { Text("Title"); Text(text) } }
        return cell
    }
}
@main final class App: NSObject, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds), rows = Rows()
        w.rootViewController = rows; w.makeKeyAndVisible(); window = w
        DispatchQueue.main.async { MainActor.assumeIsolated { self.check(rows) } }
        return true
    }
    @MainActor func check(_ rows: Rows) {
        var failures = 0
        func expect(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED: \(what)") } }
        for _ in 0..<10 { advance(0.05) }
        func height(_ i: Int) -> CGFloat { rows.tableView.rectForRow(at: IndexPath(row: i, section: 0)).height }
        expect(height(1) > height(0) + 15, "a row with a long text is higher: \(height(0)) and \(height(1))")
        expect(height(2) == height(0), "rows with the same text have the same height: \(height(0)) and \(height(2))")
        rows.texts = [long, "Short", "Short"]; rows.tableView.reloadData(); rows.tableView.layoutIfNeeded()
        for _ in 0..<10 { advance(0.05) }
        expect(height(0) > height(1) + 15, "also after the texts change: \(height(0)) and \(height(1))")

        // In constraints of the app, and at another width
        let page = UIViewController(), inner = UIHostingController(rootView: Text(long)), below = UIView()
        inner.view.translatesAutoresizingMaskIntoConstraints = false; below.translatesAutoresizingMaskIntoConstraints = false
        page.addChild(inner); page.view.addSubview(inner.view); page.view.addSubview(below)
        let width = inner.view.widthAnchor.constraint(equalToConstant: 300)
        NSLayoutConstraint.activate([width, inner.view.topAnchor.constraint(equalTo: page.view.topAnchor), inner.view.leadingAnchor.constraint(equalTo: page.view.leadingAnchor),
            below.topAnchor.constraint(equalTo: inner.view.bottomAnchor), below.leadingAnchor.constraint(equalTo: page.view.leadingAnchor),
            below.widthAnchor.constraint(equalToConstant: 10), below.heightAnchor.constraint(equalToConstant: 10)])
        window!.rootViewController = page; page.view.layoutIfNeeded()
        for _ in 0..<10 { advance(0.05) }
        let wide = below.frame.minY
        width.constant = 150; page.view.layoutIfNeeded()
        for _ in 0..<10 { advance(0.05) }
        expect(wide > 30 && wide < 120, "three or four lines at 300 points: \(wide)")
        expect(below.frame.minY > wide * 1.7, "about twice as many at 150: \(below.frame.minY)")

        // The size is asked for right after a change, before a frame was drawn
        let growing = UIHostingController(rootView: AnyView(Color.red.frame(width: 50, height: 40)))
        growing.sizingOptions = [.intrinsicContentSize]
        let holder = UIViewController()
        growing.view.translatesAutoresizingMaskIntoConstraints = false
        holder.addChild(growing); holder.view.addSubview(growing.view)
        NSLayoutConstraint.activate([growing.view.topAnchor.constraint(equalTo: holder.view.topAnchor), growing.view.leadingAnchor.constraint(equalTo: holder.view.leadingAnchor)])
        window!.rootViewController = holder; holder.view.layoutIfNeeded()
        for _ in 0..<10 { advance(0.05) }
        growing.rootView = AnyView(Color.red.frame(width: 50, height: 90))
        _ = growing.view.intrinsicContentSize
        for _ in 0..<10 { advance(0.05) }
        expect(growing.view.frame.height == 90, "a view whose size was already asked for grows too: \(growing.view.frame.height)")

        // What glass keeps for the next frame goes with it. Each of these is some megabytes.
        func megabytes() -> Int { Int(try! String(contentsOfFile: "/proc/self/statm", encoding: .utf8).split(separator: " ")[1])! * 4096 / 1_048_576 }
        let changing = UIHostingController(rootView: AnyView(EmptyView()))
        window!.rootViewController = changing
        let screen = UIGraphicsImageRenderer(bounds: window!.bounds)
        func show(_ from: Int, _ to: Int) {
            for i in from..<to {
                changing.rootView = AnyView(ZStack { Color.orange; Text("Page \(i)").frame(width: 300, height: 300).glassEffect(.regular, in: .rect(cornerRadius: 40)) }.id(i))
                for _ in 0..<2 { autoreleasepool { advance(0.05); _ = screen.image { _ in window!.drawHierarchy(in: window!.bounds, afterScreenUpdates: true) } } }
            }
        }
        show(0, 20)
        let first = megabytes()
        show(20, 80)
        expect(megabytes() < first + 60, "glass that has gone leaves memory: \(first) MB, then \(megabytes())")
        print(failures == 0 ? "hosted-cells: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
