// Values that come as objects: from a storyboard, from a table of objects, and the names of classes. Also rectangles that touch.
import UIKit

extension UIView {
    @IBInspectable var shade: CGSize { get { layer.shadowOffset } set { layer.shadowOffset = newValue } }
    @IBInspectable var middle: CGPoint { get { center } set { center = newValue } }
}
private let keys: [String: [String]] = [
    CAShapeLayer.self.description(): ["path"],
    CATextLayer.description(): ["fontSize"],
]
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
        // Numbers from UIKit can be cast to any number type that holds them, as apps do with the keyboard's.
        var said: [AnyHashable: Any]?
        let watch = NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: nil) { said = $0.userInfo }
        let window = UIWindow(frame: UIScreen.main.bounds), field = UITextField()
        window.rootViewController = UIViewController(); window.makeKeyAndVisible(); window.addSubview(field); field.becomeFirstResponder()
        RunLoop.main.run(until: Date() + 0.2)
        NotificationCenter.default.removeObserver(watch)
        let curve = said?[UIResponder.keyboardAnimationCurveUserInfoKey], length = said?[UIResponder.keyboardAnimationDurationUserInfoKey]
        precondition(curve as? UInt == 7 && curve as? Int == 7 && curve as? NSNumber == 7 && curve as? CGFloat == 7 && length is TimeInterval && length as? CGFloat != nil)
        precondition(said?[UIResponder.keyboardIsLocalUserInfoKey] as? Bool == true)
        let text = NSMutableAttributedString(string: "a", attributes: [.kern: 1.5, .underlineStyle: NSUnderlineStyle.single.rawValue, .baselineOffset: 2])
        let label = UILabel(); label.attributedText = text
        let back = label.attributedText!.attributes(at: 0, effectiveRange: nil)
        precondition(back[.kern] as? CGFloat == 1.5 && back[.kern] as? Double == 1.5 && back[.underlineStyle] as? Int == 1 && back[.baselineOffset] as? CGFloat == 2)
        view.layer.setValue(true, forKey: "mine"); view.layer.setValue(UInt(3), forKey: "three")
        precondition(view.layer.value(forKey: "mine") as? Bool == true && view.layer.value(forKey: "three") as? UInt == 3)
        let layer: CALayer = CAShapeLayer()
        precondition(keys[layer.classForCoder.description()] == ["path"] && keys[CALayer().classForCoder.description()] == nil)
        // Rectangles that touch don't overlap. As printed on macOS.
        let box = CGRect(x: 0, y: 0, width: 10, height: 10)
        let others = [CGRect(x: 10, y: 0, width: 10, height: 10), CGRect(x: 10, y: 10, width: 5, height: 5), CGRect(x: 5, y: 5, width: 0, height: 0),
                      CGRect(x: 5, y: 0, width: 0, height: 10), CGRect(x: 10, y: 5, width: 0, height: 0), .zero, .null, .infinite, CGRect(x: 9, y: 9, width: 5, height: 5)]
        let expected = [false, false, true, true, false, true, false, true, true]
        precondition(others.map { box.intersects($0) } == expected && others.map { $0.intersects(box) } == expected && CGRect.zero.intersects(.zero))
        print("Values that come as objects: ok")
    }
}
