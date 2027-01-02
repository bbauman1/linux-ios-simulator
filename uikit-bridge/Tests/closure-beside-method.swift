// A class may have a property that holds a closure and a method of the same name, as FloatingPanel's animator has.
// The display link and the control mean the method.
import UIKit

@MainActor final class Ticker: NSObject {
    struct Data { var value = 0 }
    private let update: (_ data: Data) -> Void
    private(set) var ticks = 0, sender: UIButton?
    private let tapped: (Int) -> Void = { _ in fatalError("the closure was called") }
    lazy var link = CADisplayLink(target: self, selector: #selector(update(_:)))
    init(update: @escaping (_ data: Data) -> Void) { self.update = update }
    @objc func update(_ link: CADisplayLink) { ticks += 1; update(Data(value: ticks)) }
    @objc func tapped(_ sender: UIButton) { self.sender = sender }
}

@main struct Test {
    @MainActor static func main() {
        var last = 0
        let t = Ticker { last = $0.value }
        _ = t.perform(#selector(Ticker.update(_:)), with: t.link)
        precondition(t.ticks == 1 && last == 1)
        let b = UIButton(type: .system)
        b.addTarget(t, action: #selector(Ticker.tapped(_:)), for: .touchUpInside)
        b.sendActions(for: .touchUpInside)
        precondition(t.sender === b)
        print("A closure and a method of the same name: ok")
    }
}
