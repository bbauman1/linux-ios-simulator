// A table of objects that also holds classes, as lists with cells of their own have it: on Apple's systems a class is an object.
import UIKit

class Cell: UIView { var name: String { "plain" } }
final class Wide: Cell { override var name: String { "wide" } }
final class Own: Cell {
    var made = false
    override init(frame: CGRect) { super.init(frame: frame); made = true }
    required init?(coder: NSCoder) { fatalError() }
}
class Page: UIViewController {}
final class Second: Page {}
final class List: UIView {
    private var registered: [String: AnyObject] = [:]
    private var others = [String: AnyObject]()
    func register<T: Cell>(_ cellClass: T.Type, as identifier: String) { registered[identifier] = cellClass }
    func register(any cellClass: AnyClass?, as identifier: String) { others[identifier] = cellClass }
    func register(_ nib: UINib?, as identifier: String) { registered[identifier] = nib }
    func make(_ identifier: String) -> Cell? {
        guard let type = (registered[identifier] ?? others[identifier]) as? Cell.Type else { return nil }
        return type.init(frame: bounds)
    }
}
@main struct Test {
    @MainActor static func main() {
        let list = List()
        list.register(Wide.self, as: "a"); list.register(any: Cell.self, as: "b")
        precondition(list.make("a")?.name == "wide" && list.make("b")?.name == "plain" && list.make("c") == nil)
        list.register(any: nil, as: "b")
        precondition(list.make("b") == nil)
        // What a class value makes is of the class in it, not of the value's type
        func make<T: Cell>(_ type: T.Type) -> T { type.init(frame: CGRect(x: 1, y: 2, width: 3, height: 4)) }
        let kept: Cell.Type = Wide.self, own: [Cell.Type] = [Own.self], page: Page.Type = Second.self
        precondition(make(kept).name == "wide" && make(Wide.self).frame.width == 3 && kept.init().name == "wide")
        precondition((make(own[0]) as? Own)?.made == true)
        precondition(page.init() is Second)
        print("Classes in tables of objects: ok")
    }
}
