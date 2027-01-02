// Views follow the @Observable models that they read, new initializers of subclasses, and names that only Swift has.
import Observation
import UIKit
import UniformTypeIdentifiers

@Observable final class Model { var width = 10.0; var title = "one"; var unread = 0 }
final class Bar: UIView {
    let model: Model, fill = UIView()
    var layouts = 0
    init(_ model: Model) { self.model = model; super.init(frame: CGRect(x: 0, y: 0, width: 100, height: 10)); addSubview(fill) }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); layouts += 1; fill.frame = CGRect(x: 0, y: 0, width: model.width, height: 10) }
}
final class Page: UIViewController {
    let model: Model, label = UILabel()
    var updates = 0
    init(_ model: Model) { self.model = model; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewWillLayoutSubviews() { super.viewWillLayoutSubviews(); label.text = model.title }
    @available(iOS 26, *) override func updateProperties() { super.updateProperties(); updates += 1; title = "\(model.unread)" }
}
/// Has no `override`, as UIKit marks this initializer convenience for Swift.
final class List: UITableView {
    init(frame: CGRect) { super.init(frame: frame, style: .plain) }
    required init?(coder: NSCoder) { fatalError() }
}
@main struct Test {
    @MainActor static func main() {
        setenv("SIM_IOS", "27", 1)
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        func turn() { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.03)) }

        let model = Model(), bar = Bar(model), page = Page(model), window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = page; window.makeKeyAndVisible(); page.view.addSubview(bar); page.view.addSubview(page.label)
        window.layoutIfNeeded()
        check("first layout", bar.fill.frame.width == 10 && page.label.text == "one" && page.title == "0")
        for width in [20.0, 60, 90] {
            model.width = width; turn(); window.layoutIfNeeded()
            check("layoutSubviews again at \(width)", bar.fill.frame.width == width)
        }
        let layouts = bar.layouts, updates = page.updates
        model.title = "two"; turn(); window.layoutIfNeeded()
        check("viewWillLayoutSubviews again", page.label.text == "two")
        check("the bar didn't read that", bar.layouts == layouts)
        model.unread = 3; turn(); page.updatePropertiesIfNeeded()
        check("updateProperties again", page.title == "3" && page.updates == updates + 1)
        check("own frame initializer", List(frame: CGRect(x: 0, y: 0, width: 30, height: 40)).frame.height == 40)

        let board = UIPasteboard.withUniqueName()
        board.items = [["public.utf8-plain-text": "hello"], ["com.example.thing": Data([1, 2])]]
        let providers = board.itemProviders
        check("one provider for each item", providers.count == 2 && providers[1].registeredTypeIdentifiers == ["com.example.thing"])
        let other = UIPasteboard.withUniqueName()
        other.itemProviders = providers; turn()
        check("providers put on a pasteboard", other.items.count == 2 && other.items[1]["com.example.thing"] as? Data == Data([1, 2]))

        other.setObjects([NSAttributedString(string: "styled"), "plain", URL(string: "https://example.com")!])
        check("objects put on a pasteboard", other.numberOfItems == 3 && other.string == "styled" && other.url?.host == "example.com")

        print(failed == 0 ? "models: all checks passed" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
