// A control can send its action to a method whose parameter is a Bool. iOS then reads the lowest bit of the control's address, so it is false.
import UIKit

@MainActor final class Page: NSObject {
    var saved: [Bool] = []
    @objc func save(withReset: Bool = true) { saved.append(withReset) }
}

@main struct Test {
    @MainActor static func main() {
        let page = Page(), b = UIButton(type: .system)
        b.addTarget(page, action: #selector(Page.save), for: .touchUpInside)
        b.sendActions(for: .touchUpInside)
        page.perform(#selector(Page.save), with: NSNumber(value: true))
        precondition(page.saved == [false, true], "\(page.saved)")
        print("A control sent to a method that takes a Bool: ok")
    }
}
