// What a control does for an event: with an action, or with a target and its selector as a pair.
import UIKit

@MainActor final class Page: NSObject { @objc func save() {} }

@main struct Test {
    @MainActor static func main() {
        let page = Page(), b = UIButton(type: .system); var found: [String] = []
        b.addAction(UIAction(title: "Go") { _ in }, for: .touchUpInside); b.addTarget(page, action: #selector(Page.save), for: .editingChanged)
        b.enumerateEventHandlers { action, pair, event, _ in
            found.append(action?.title ?? (pair?.0 as? Page === page ? "target \(pair!.1 == #selector(Page.save)) \(event == .editingChanged)" : "?"))
        }
        precondition(found.sorted() == ["Go", "target true true"], "\(found)")
        var count = 0; b.enumerateEventHandlers { _, _, _, stop in count += 1; stop = true }
        precondition(count == 1, "stopped after \(count)")
        print("Handlers of a control: ok")
    }
}
