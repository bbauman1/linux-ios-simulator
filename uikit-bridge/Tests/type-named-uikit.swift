// An app's own type can be called UIKit, as in the example app of the package Popovers. It hides the module in the app's files,
// but not in the code that the rewriter adds.
import UIKit

struct UIKit { let name = "mine" }

final class Counter: UIView {
    @objc var count = 0
    @objc func add(_ sender: UIButton) { count += sender.tag }
}

@main enum Main {
    @MainActor static func main() {
        let counter = Counter(), button = UIButton(type: .system)
        button.tag = 3
        button.addTarget(counter, action: #selector(Counter.add(_:)), for: .touchUpInside)
        button.sendActions(for: .touchUpInside)
        precondition(counter.count == 3 && UIKit().name == "mine")
        print("type-named-uikit: OK")
    }
}
