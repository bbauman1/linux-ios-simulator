// The title and the buttons of SwiftUI views reach the navigation bar of the UINavigationController around them.
import SwiftUI
import UIKit

final class Model: ObservableObject { @Published var title = "First"; @Published var hasButton = true; @Published var count = 0; @Published var hasMore = false }
struct Page: View {
    @ObservedObject var model: Model
    var body: some View {
        Text("Hello").navigationTitle(model.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { if model.hasButton { ToolbarItem(placement: .navigationBarTrailing) { Button("Add \(model.count)") { model.count += 1 } } } }
            .toolbar { ToolbarItemGroup(placement: .navigationBarTrailing) { if model.hasMore { Button("More") {} } } }
    }
}
struct Inner: View { var body: some View { NavigationStack { Text("Hello").navigationTitle("Inside") } } }
struct Plain: View { var body: some View { Text("Hello") } }
@MainActor final class Delegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    private var failures = 0
    private func check(_ name: String, _ ok: Bool) { if !ok { print("FAILED \(name)"); failures += 1 } }
    private func later(_ work: @escaping @MainActor () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { work() } }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let model = Model(), page = UIHostingController(rootView: Page(model: model)), window = UIWindow(frame: UIScreen.main.bounds)
        let own = UIBarButtonItem(title: "Own", style: .plain, target: nil, action: nil)
        page.navigationItem.leftBarButtonItem = own
        let bar = UINavigationController(rootViewController: page)
        window.rootViewController = bar
        window.makeKeyAndVisible()
        self.window = window
        later {
            self.check("title", page.navigationItem.title == "First")
            self.check("small title", page.navigationItem.largeTitleDisplayMode == .never)
            let button = page.navigationItem.rightBarButtonItem?.customView
            self.check("button has a size and is in the bar", (button?.bounds.width ?? 0) > 20 && button?.isDescendant(of: bar.navigationBar) == true)
            self.check("a group without contents has no button", page.navigationItem.rightBarButtonItems?.count == 1)
            self.check("the app's own button stays", page.navigationItem.leftBarButtonItem === own)
            (model.title, model.count, model.hasMore) = ("Second", 1000, true)
            let width = button?.bounds.width ?? 0
            self.later {
                self.check("new title", page.navigationItem.title == "Second")
                self.check("and one when it has some", page.navigationItem.rightBarButtonItems?.count == 2)
                let now = page.navigationItem.rightBarButtonItems?.first { $0.customView === button }?.customView
                self.check("the button keeps its view", now === button)
                self.check("the button grows: \(width) to \(now?.bounds.width ?? 0), wants \(now?.intrinsicContentSize.width ?? 0)", (now?.bounds.width ?? 0) > width + 10)
                (model.hasButton, model.hasMore) = (false, false)
                let inner = UIHostingController(rootView: Inner()), plain = UIHostingController(rootView: Plain())
                (inner.title, plain.title) = ("Outside", "Own title")
                bar.setViewControllers([page, inner, plain], animated: false)
                self.later {
                    self.check("a page's own title stays", plain.navigationItem.title == "Own title" || plain.title == "Own title")
                    bar.popViewController(animated: false)
                    self.later {
                        self.check("a stack inside keeps its title", inner.title == "Outside" && inner.navigationItem.title != "Inside")
                        bar.popViewController(animated: false)
                        self.later {
                            self.check("no button any more", page.navigationItem.rightBarButtonItems?.isEmpty != false)
                            print(self.failures == 0 ? "hosted-bar: all passed" : "hosted-bar: \(self.failures) failed")
                            exit(self.failures == 0 ? 0 : 1)
                        }
                    }
                }
            }
        }
        return true
    }
}
@main enum Test { static func main() { UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Delegate.self)) } }
