import SwiftUI
import UIKit
// A SwiftUI page that UIKit presented or pushed goes away with `dismiss`, and a UIKit view in it knows of SwiftUI's bars.
@MainActor var pages: [String: (isPresented: Bool, leave: () -> Void)] = [:]
@MainActor let table = UIScrollView(), plain = UIView()
struct Scrolling: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ v: UIView, context: Context) {}
}
struct Page: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.isPresented) var isPresented
    let name: String
    var body: some View { pages[name] = (isPresented, { dismiss() }); return Text(name) }
}
struct Sheet: View {
    var body: some View {
        NavigationStack {
            ZStack { Scrolling(view: table).ignoresSafeArea(); Scrolling(view: plain); Page(name: "sheet") }
                .navigationTitle("Sheet").navigationBarTitleDisplayMode(.inline)
        }
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        let root = UIHostingController(rootView: Page(name: "root")), bar = UINavigationController(rootViewController: root)
        window!.rootViewController = bar
        window!.makeKeyAndVisible()
        Task {
            func wait() async { try? await Task.sleep(nanoseconds: 1_200_000_000) }
            await wait()
            bar.pushViewController(UIHostingController(rootView: Page(name: "pushed")), animated: false)
            await wait()
            var told = [pages["root"]?.isPresented, pages["pushed"]?.isPresented]
            pages["pushed"]?.leave()
            await wait()
            let popped = bar.viewControllers.count == 1
            table.contentSize = CGSize(width: 100, height: 2000)
            bar.present(UIHostingController(rootView: Sheet()), animated: false)
            await wait()
            let shown = bar.presentedViewController != nil, top = table.safeAreaInsets.top, inset = table.adjustedContentInset.top, clear = plain.safeAreaInsets.top
            told.append(pages["sheet"]?.isPresented)
            pages["sheet"]?.leave()
            await wait()
            let closed = bar.presentedViewController == nil
            let ok = popped && shown && closed && told == [false, true, true] && top >= 44 && inset == top && clear == 0
            print(ok ? "leaving: all passed" : "leaving: FAILED \(popped) \(shown) \(closed) \(told) \(top) \(inset) \(clear)")
            exit(ok ? 0 : 1)
        }
        return true
    }
}
