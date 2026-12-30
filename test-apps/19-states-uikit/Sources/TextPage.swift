import UIKit

/// A text view with bullets, numbers and a list in a list.
final class ListsViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Lists"
        view.backgroundColor = .systemBackground
        let textView = UITextView(frame: view.bounds)
        textView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        textView.isEditable = false
        textView.accessibilityIdentifier = "text"
        textView.attributedText = makeText()
        view.addSubview(textView)
    }

    private func makeText() -> NSAttributedString {
        let disc = NSTextList(markerFormat: .disc, options: 0)
        let number = NSTextList(markerFormat: NSTextList.MarkerFormat("{decimal}."), options: 0)
        let hyphen = NSTextList(markerFormat: .hyphen, options: 0)
        let text = NSMutableAttributedString()
        func add(_ line: String, _ lists: [NSTextList]) {
            let paragraph = NSMutableParagraphStyle()
            paragraph.textLists = lists
            text.append(NSAttributedString(string: line + "\n", attributes: [
                .font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label, .paragraphStyle: paragraph,
            ]))
        }
        add("Shopping", [])
        add("Bread", [disc])
        add("Cheese from the market, the one with herbs that we had on Sunday", [disc])
        add("Goat", [disc, hyphen])
        add("Sheep", [disc, hyphen])
        add("Olives", [disc])
        add("Steps", [])
        for line in ["Boil the water", "Add the salt", "Wait ten minutes"] { add(line, [number]) }
        return text
    }
}
