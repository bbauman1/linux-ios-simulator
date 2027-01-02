import SwiftUI
import UIKit
// SwiftUI pages on a UIKit navigation controller: the title, the buttons and the links of their views work in its bar.
@MainActor final class Model: ObservableObject { @Published var opens = false; @Published var name = "First"; @Published var hides = false; var leave: () -> Void = {} }
@MainActor let model = Model()
struct Detail: View {
    let name: String
    @Environment(\.dismiss) var dismiss
    var body: some View {
        model.leave = { dismiss() }
        return Text(name).navigationTitle(name).toolbar { ToolbarItem(placement: .principal) { Text("Middle") } }
    }
}
struct Root: View {
    @ObservedObject var model: Model
    var body: some View {
        List { NavigationLink(destination: Detail(name: "Detail"), isActive: $model.opens) { Text("Open") } }
            .navigationTitle(model.name).navigationBarTitleDisplayMode(.inline).navigationBarHidden(model.hides)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") {} }
                ToolbarItem(placement: .confirmationAction) { Button("Done") {} }
            }
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        let plain = UIHostingController(rootView: Text("No wishes")), root = UIHostingController(rootView: Root(model: model)), bar = UINavigationController(rootViewController: root)
        plain.title = "The app's own"; plain.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Own", style: .plain, target: nil, action: nil)
        window!.rootViewController = bar
        window!.makeKeyAndVisible()
        Task {
            func wait() async { try? await Task.sleep(nanoseconds: 1_200_000_000) }
            func check(_ ok: Bool, _ what: String) { if !ok { print("page-in-bar: FAILED \(what)"); exit(1) } }
            await wait()
            let item = root.navigationItem
            check(item.title == "First" && item.largeTitleDisplayMode == .never, "title \(item.title ?? "none")")
            let left = item.leftBarButtonItem?.customView, right = item.rightBarButtonItem?.customView
            check(left?.window != nil && right?.window != nil && left!.frame.width > 20 && right!.frame.width > 20, "buttons")
            model.name = "Second"; await wait()
            check(item.title == "Second" && item.leftBarButtonItem?.customView === left, "a new title")
            model.opens = true; await wait()
            check(bar.viewControllers.count == 2 && bar.topViewController?.navigationItem.title == "Detail" && bar.topViewController?.navigationItem.titleView != nil, "a link")
            model.leave(); await wait()
            check(bar.viewControllers.count == 1 && !model.opens, "dismiss")
            model.opens = true; await wait(); model.opens = false; await wait()
            check(bar.viewControllers.count == 1, "the link's binding")
            model.hides = true; await wait(); check(bar.isNavigationBarHidden, "hidden bar")
            model.hides = false; await wait(); check(!bar.isNavigationBarHidden, "bar is back")
            bar.pushViewController(plain, animated: false); await wait()
            check(plain.navigationItem.title == "The app's own" && plain.navigationItem.rightBarButtonItem?.title == "Own", "what the app set")
            print("page-in-bar: all passed")
            exit(0)
        }
        return true
    }
}
