// What a SwiftUI view opens that is only a part of a UIKit page goes over the whole window. Run with scripts/test.sh.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)

struct Item: Identifiable { let id: Int }
@MainActor final class Model: ObservableObject {
    @Published var cover: Item?
    @Published var sheet = false
    @Published var alert = false
    @Published var taps = 0
    var closed = 0, size = CGSize.zero, scheme = ColorScheme.light
}
struct Inside: View {
    @ObservedObject var model: Model
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var scheme
    var body: some View {
        GeometryReader { g in
            Button("Close \(model.taps)") { dismiss() }.frame(maxWidth: .infinity, maxHeight: .infinity).onAppear { model.size = g.size; model.scheme = scheme }
        }
    }
}
struct Header: View {
    @ObservedObject var model: Model
    var body: some View {
        Color.red.frame(height: 100)
            .fullScreenCover(item: $model.cover, onDismiss: { model.closed += 1 }) { _ in Inside(model: model) }
            .sheet(isPresented: $model.sheet, onDismiss: { model.closed += 1 }) { Inside(model: model) }
            .alert("Sure?", isPresented: $model.alert) { Button("Yes") { model.taps += 10 } }
    }
}
final class Rows: UITableViewController {
    let model = Model()
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Rows"
        let header = UIHostingController(rootView: Header(model: model)).view!  // not a child, as some apps do it
        header.frame = CGRect(x: 0, y: 0, width: 320, height: 100)
        tableView.tableHeaderView = header
    }
}
@main final class App: NSObject, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds), rows = Rows()
        w.rootViewController = UINavigationController(rootViewController: rows); w.makeKeyAndVisible(); window = w
        Task { @MainActor in await self.check(rows) }
        return true
    }
    func wait(_ seconds: Double = 0.8) async { for _ in 0..<Int(seconds / 0.02) { advance(0.02); try? await Task.sleep(nanoseconds: 4_000_000) } }
    /// The page over the others leaves by the real clock.
    @MainActor func wait(until isDone: () -> Bool) async { await wait(0.1); for _ in 0..<100 where !isDone() { await wait(0.1) } }
    @MainActor func check(_ rows: Rows) async {
        var failures = 0
        func expect(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED: \(what)") } }
        let model = rows.model, root = window!.rootViewController!, all = window!.bounds.size
        await wait()
        model.cover = Item(id: 1)
        await wait()
        expect(model.size.width == all.width && model.size.height > all.height - 120, "the cover fills the window: \(model.size)")
        expect(root.presentedViewController != nil, "UIKit knows that something is over the page")
        model.taps = 3
        await wait(0.1)
        model.cover = nil
        await wait(until: { root.presentedViewController == nil })
        expect(root.presentedViewController == nil && model.closed == 1, "the cover is gone: \(model.closed)")

        model.size = .zero; model.sheet = true
        await wait()
        expect(model.size.width == all.width && model.size.height > all.height * 0.8, "the sheet is nearly as high: \(model.size)")
        // Taken away by UIKit code
        root.dismiss(animated: false)
        await wait(until: { root.presentedViewController == nil })
        expect(!model.sheet && model.closed == 2 && root.presentedViewController == nil, "the state follows: \(model.sheet), \(model.closed)")

        // Closed and opened again before it has moved out
        model.sheet = true
        await wait()
        model.sheet = false
        await wait(0.1)
        model.size = .zero; model.sheet = true
        await wait()
        expect(root.presentedViewController != nil && model.size.width == all.width, "open again: \(model.size)")
        model.sheet = false
        await wait()
        window!.overrideUserInterfaceStyle = .dark
        await wait(0.1)
        model.cover = Item(id: 2)
        await wait()
        expect(model.scheme == .dark, "dark like the page")
        model.cover = nil
        await wait()
        model.alert = true
        await wait()
        expect(root.presentedViewController != nil, "an alert")
        model.alert = false
        await wait(until: { root.presentedViewController == nil })
        expect(root.presentedViewController == nil, "no alert")
        print(failures == 0 ? "All checks passed" : "\(failures) FAILED")
        exit(failures == 0 ? 0 : 1)
    }
}
