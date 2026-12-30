// Checks trait registration, appearance flags and "nothing here" pages from Swift. Run with scripts/test.sh.
import UIKit

final class Page: UIViewController {
    var heard: [String] = []
    override func viewDidLoad() {
        super.viewDidLoad()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, previous: UITraitCollection) in
            self.heard.append("style \(previous.userInterfaceStyle.rawValue)")
        }
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self, UITraitPreferredContentSizeCategory.self]) { (view: UIView, previous) in view.tag += 1 }
        registerForTraitChanges([UITraitUserInterfaceStyle.self], action: #selector(changed))
    }
    @objc func changed() { heard.append("action") }
    override func viewIsAppearing(_ animated: Bool) { super.viewIsAppearing(animated); heard.append("appearing \(isBeingPresented) \(isMovingToParent)") }
    override func updateContentUnavailableConfiguration(using state: UIContentUnavailableConfigurationState) {
        var page = UIContentUnavailableConfiguration.empty()
        page.image = UIImage(systemName: "tray"); page.text = "No Mail"
        page.textProperties.color = .systemRed
        page.button = .borderedProminent(); page.button.title = "Check"
        page.buttonProperties.primaryAction = UIAction { _ in }
        contentUnavailableConfiguration = page
    }
}
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        let window = UIWindow(frame: UIScreen.main.bounds), page = Page()
        window.rootViewController = page
        window.makeKeyAndVisible(); window.layoutIfNeeded()
        check("page", (page.contentUnavailableConfiguration as? UIContentUnavailableConfiguration)?.text == "No Mail")
        var dark = false
        let label = UILabel()
        page.view.addSubview(label)
        label.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { label, _ in dark = label.numberOfLines == 1 && label.traitCollection.userInterfaceStyle == .dark }
        page.overrideUserInterfaceStyle = .dark
        check("without a named type", dark)
        check("traits \(page.heard)", page.heard.contains("style 1") && page.heard.contains("action") && page.view.tag == 1)
        check("search", (UIContentUnavailableConfiguration.search().text ?? "") == "No Results")
        let state = UIContentUnavailableConfigurationState(traitCollection: page.traitCollection)
        check("updated", UIContentUnavailableConfiguration.loading().updated(for: state).text == "Loading…")
        print(failed == 0 ? "traits: all passed" : "\(failed) failed")
        if failed > 0 { exit(1) }
    }
}
