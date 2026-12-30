import SwiftUI
import SafariServices
import MessageUI
import QuickLook
// Safari's page, mail and file previews, and a UIKit page that closes the SwiftUI cover it is in.
final class Listener: NSObject, SFSafariViewControllerDelegate, QLPreviewControllerDataSource {
    var finished = false
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("notes.txt")
    func safariViewControllerDidFinish(_ controller: SFSafariViewController) { finished = true }
    func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem { file as NSURL }
}
@MainActor final class Shown: ObservableObject { @Published var page = true; var safari: SFSafariViewController?; let listener = Listener() }
struct Safari: UIViewControllerRepresentable {
    let shown: Shown
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let c = SFSafariViewController(url: URL(string: "https://www.example.com/page")!)
        c.delegate = shown.listener; shown.safari = c
        return c
    }
    func updateUIViewController(_ c: SFSafariViewController, context: Context) {}
}
struct Root: View { @ObservedObject var shown: Shown; var body: some View { Text("Under").fullScreenCover(isPresented: $shown.page) { Safari(shown: shown) } } }
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let shown = Shown()
    var failed = 0
    func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
    func find<V: UIView>(_ type: V.Type, _ v: UIView, _ ok: (V) -> Bool = { _ in true }) -> V? {
        if let v = v as? V, ok(v) { return v }
        for s in v.subviews { if let hit = find(type, s, ok) { return hit } }
        return nil
    }
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIHostingController(rootView: Root(shown: shown))
        window!.makeKeyAndVisible()
        check("no mail account", !MFMailComposeViewController.canSendMail() && !MFMessageComposeViewController.canSendText())
        try! "Some notes".write(to: shown.listener.file, atomically: true, encoding: .utf8)
        let preview = QLPreviewController(); preview.dataSource = shown.listener
        preview.view.frame = UIScreen.main.bounds; preview.view.layoutIfNeeded()
        check("text file", find(UITextView.self, preview.view)?.text == "Some notes")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [self] in
            guard let page = shown.safari, let bar = find(UINavigationBar.self, page.view) else { print("FAILED safari page"); exit(1) }
            check("bar below the status bar", bar.frame.height == 44 && bar.convert(bar.bounds, to: nil).minY == page.view.window?.safeAreaInsets.top)
            find(UIControl.self, bar) { $0.accessibilityLabel == "Done" }?.sendActions(for: .touchUpInside)
            check("delegate told", shown.listener.finished)
            check("cover closed", !shown.page)
            print(failed == 0 ? "system-pages: all passed" : "system-pages: \(failed) failed")
            exit(failed == 0 ? 0 : 1)
        }
        return true
    }
}
