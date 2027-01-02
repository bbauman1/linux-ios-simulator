// Values that come as objects: from a storyboard, from a table of objects, and the names of classes. Also rectangles that touch.
import UIKit

extension UIView {
    @IBInspectable var shade: CGSize { get { layer.shadowOffset } set { layer.shadowOffset = newValue } }
    @IBInspectable var middle: CGPoint { get { center } set { center = newValue } }
}
extension UITableViewCell { func ownName() -> String { Self.description() } }
final class NamedCell: UITableViewCell { override class func description() -> String { "NamedCell" } }
private let keys: [String: [String]] = [
    CAShapeLayer.self.description(): ["path"],
    CATextLayer.description(): ["fontSize"],
]
extension UIColor {
    static func paper(white: CGFloat = 1) -> UIColor { return self.init(white: white, alpha: 1) }
}
@Observable @MainActor final class Listener: NSObject {
    @ObservationIgnored private var tokens: [NSObjectProtocol] = []
    var heard = 0
    func listen() { tokens.append(NotificationCenter.default.addObserver(forName: .init("call"), object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.heard += 1 } }) }
    deinit { for token in tokens { NotificationCenter.default.removeObserver(token) } }
}
@main struct Test {
    @MainActor static func main() {
        let view = UIView()
        view.setValue(NSValue(cgSize: CGSize(width: 1, height: 2)), forKey: "shade")
        view.setValue(NSValue(cgPoint: CGPoint(x: 3, y: 4)), forKey: "middle")
        precondition(view.shade == CGSize(width: 1, height: 2) && view.middle == CGPoint(x: 3, y: 4))
        let shown = NSNotification(name: UIResponder.keyboardWillShowNotification, object: nil, userInfo: [
            UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: CGRect(x: 0, y: 500, width: 390, height: 300)),
            UIResponder.keyboardAnimationDurationUserInfoKey: NSNumber(value: 0.25)])
        guard let info = shown.userInfo as! [String: AnyObject]?,
              let end = info[UIResponder.keyboardFrameEndUserInfoKey]?.cgRectValue,
              let time: TimeInterval = info[UIResponder.keyboardAnimationDurationUserInfoKey]?.doubleValue else { fatalError("no values") }
        precondition(end.height == 300 && time == 0.25 && info["none"]?.cgRectValue == nil)
        // Numbers from UIKit can be cast to any number type that holds them.
        let text = NSMutableAttributedString(string: "a", attributes: [.kern: 1.5, .underlineStyle: NSUnderlineStyle.single.rawValue, .baselineOffset: 2])
        let label = UILabel(); label.attributedText = text
        let back = label.attributedText!.attributes(at: 0, effectiveRange: nil)
        precondition(back[.kern] as? CGFloat == 1.5 && back[.kern] as? Double == 1.5 && back[.underlineStyle] as? Int == 1 && back[.baselineOffset] as? CGFloat == 2)
        view.layer.setValue(true, forKey: "mine"); view.layer.setValue(UInt(3), forKey: "three")
        precondition(view.layer.value(forKey: "mine") as? Bool == true && view.layer.value(forKey: "three") as? UInt == 3)
        let layer: CALayer = CAShapeLayer()
        precondition(keys[layer.classForCoder.description()] == ["path"] && keys[CALayer().classForCoder.description()] == nil)
        precondition(NamedCell().ownName() == "NamedCell")
        var white: CGFloat = 0; UIColor.paper(white: 0.5).getWhite(&white, alpha: nil)
        precondition(abs(white - 0.5) < 0.01)
        let listener = Listener(); listener.listen(); NotificationCenter.default.post(name: .init("call"), object: nil); precondition(listener.heard == 1)
        // Pictures in archives
        let dot = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 2)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4, height: 2)) }
        let kept = try! NSKeyedArchiver.archivedData(withRootObject: dot, requiringSecureCoding: true)
        precondition(try! NSKeyedUnarchiver.unarchivedObject(ofClass: UIImage.self, from: kept)?.size == CGSize(width: 4, height: 2))
        // `isEqual` of any two values, asked as objects
        let (one, same, other): (Any, Any, Any) = ("a", "a", "b")
        precondition((one as AnyObject).isEqual(same as AnyObject) && !(one as AnyObject).isEqual(other as AnyObject))
        let table: [String: Any] = ["rows": [1, 2, 3], "name": "four"]
        var rows = 0
        rows = (table["rows"]! as AnyObject).count
        precondition(rows == 3 && (table["name"] as AnyObject).length! == 4 && (table["name"] as AnyObject).count ?? 7 == 7)
        precondition((one as AnyObject).isEqual?(same) ?? false); precondition((one as AnyObject).isEqual?(other) == false)
        let (word, look): (String, [NSAttributedString.Key: Any]) = ("wide", [.font: UIFont.systemFont(ofSize: 20)])
        precondition((word as AnyObject).size(withAttributes: look).width > 20)
        // A document tells other files' readers and writers where it is
        let document = UIDocument(fileURL: URL(fileURLWithPath: "/tmp/a.txt"))
        NSFileCoordinator.addFilePresenter(document); document.presentedItemDidMove(to: URL(fileURLWithPath: "/tmp/b.txt"))
        precondition(document.presentedItemURL?.path == "/tmp/b.txt" && document.fileURL.path == "/tmp/b.txt"); NSFileCoordinator.removeFilePresenter(document)
        let view2: Any = UIView()
        guard let found = view2 as? AnyObject else { fatalError() }
        precondition(found.responds(to: Selector(("layoutSubviews"))) && !found.responds(to: Selector(("noSuchThing"))) && objc_getClass("NoSuchClass") == nil)
        let mutable = NSMutableString(string: "ab" as NSString); mutable.append("c")
        precondition(mutable.isEqual(to: "abc"))
        // A link that is dropped, and the parts of an address
        _ = NSItemProvider(object: NSURL(string: "https://example.com/a")!).loadObject(ofClass: NSURL.self) { object, _ in precondition((object as? URL)?.path == "/a") }
        let parts: [NSTextCheckingKey: String] = [.street: "1 Main St", .zip: "10001"]
        precondition(parts[.street] == "1 Main St" && parts[.city] == nil)
        precondition(!UIFont.boldSystemFont(ofSize: 12).fontDescriptor.symbolicTraits.contains(.traitCondensed))
        // Rectangles that touch don't overlap. As printed on macOS.
        let box = CGRect(x: 0, y: 0, width: 10, height: 10)
        let others = [CGRect(x: 10, y: 0, width: 10, height: 10), CGRect(x: 10, y: 10, width: 5, height: 5), CGRect(x: 5, y: 5, width: 0, height: 0),
                      CGRect(x: 5, y: 0, width: 0, height: 10), CGRect(x: 10, y: 5, width: 0, height: 0), .zero, .null, .infinite, CGRect(x: 9, y: 9, width: 5, height: 5)]
        let expected = [false, false, true, true, false, true, false, true, true]
        precondition(others.map { box.intersects($0) } == expected && others.map { $0.intersects(box) } == expected && CGRect.zero.intersects(.zero))
        print("Values that come as objects: ok")
    }
}
