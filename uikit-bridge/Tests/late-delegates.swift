import UIKit

// A subclass adds optional methods of a protocol that its base class adopts. Swift settles those with the base class; Objective-C finds them, and so do we.
class BasePage: UIViewController, UITableViewDelegate, UITableViewDataSource, UITextFieldDelegate {
    let table = UITableView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
    func tableView(_ t: UITableView, numberOfRowsInSection s: Int) -> Int { 2 }
    func tableView(_ t: UITableView, cellForRowAt p: IndexPath) -> UITableViewCell { UITableViewCell() }
}
class SubPage: BasePage {
    var picked = 0
    func tableView(_ t: UITableView, didSelectRowAt p: IndexPath) { picked += 1 + p.row }
    func tableView(_ t: UITableView, heightForRowAt p: IndexPath) -> CGFloat { 77 }
    func tableView(_ t: UITableView, titleForHeaderInSection s: Int) -> String? { s == 0 ? "head" : nil }
}
final class Lowest: SubPage {
    override func tableView(_ t: UITableView, heightForRowAt p: IndexPath) -> CGFloat { super.tableView(t, heightForRowAt: p) + 1 }
}
extension Lowest {
    func textField(_ f: UITextField, shouldChangeCharactersIn r: NSRange, replacementString s: String) -> Bool { s != "no" }
    func textFieldShouldClear(_ f: UITextField) -> Bool { false }
}
// A method that only shares its name with an optional one, here with CALayerDelegate's display(_:)
struct Picture { var number: Int }
class Screen: UIView {}
class PictureScreen: Screen {
    var shown = 0
    func display(_ picture: Picture?) { shown = picture?.number ?? -1 }
}

/// A property with the name of an optional method
final class PictureDelegate { var display: Picture? = Picture(number: 5) }

@main struct Test {
    @MainActor static func main() {
        func check(_ name: String, _ ok: Bool) { print(ok ? "ok" : "FAIL", name); if !ok { failed = true } }
        var failed = false
        let first = IndexPath(row: 0, section: 0)
        for (p, height) in [(SubPage(), 77.0), (Lowest(), 78.0)] {
            p.table.delegate = p; p.table.dataSource = p; p.table.layoutIfNeeded()
            check("a height from \(type(of: p))", p.table.rectForRow(at: first).height == height)
            p.table.delegate?.tableView?(p.table, didSelectRowAt: IndexPath(row: 1, section: 0))
            check("a call from Swift", p.picked == 2)
            check("an optional result", p.table.dataSource?.tableView?(p.table, titleForHeaderInSection: 0) == "head" && p.table.dataSource?.tableView?(p.table, titleForHeaderInSection: 1) == nil)
        }
        let l = Lowest(), f = UITextField(); f.delegate = l
        check("methods in an extension", f.delegate?.textField?(f, shouldChangeCharactersIn: NSRange(location: 0, length: 0), replacementString: "no") == false && f.delegate?.textField?(f, shouldChangeCharactersIn: NSRange(location: 0, length: 0), replacementString: "yes") == true && f.delegate?.textFieldShouldClear?(f) == false)
        let b = BasePage(); b.table.delegate = b; b.table.dataSource = b; b.table.layoutIfNeeded()
        check("the base class alone keeps the default", b.table.rectForRow(at: first).height != 77 && !b.responds(to: #selector(UITableViewDelegate.tableView(_:didSelectRowAt:))))
        let s = PictureScreen(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        s.display(Picture(number: 3)); s.setNeedsDisplay(); s.layer.displayIfNeeded()
        check("a method that only shares the name", s.shown == 3)
        let pictureDelegate = PictureDelegate()
        if let picture = pictureDelegate.display { check("a property with the name of a method", picture.number == 5) } else { check("a property with the name of a method", false) }
        if failed { fatalError("failed") }
    }
}
