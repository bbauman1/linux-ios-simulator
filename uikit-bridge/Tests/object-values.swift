// Values that come as objects: from a storyboard, from a table of objects, and the names of classes.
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
        let layer: CALayer = CAShapeLayer()
        precondition(keys[layer.classForCoder.description()] == ["path"] && keys[CALayer().classForCoder.description()] == nil)
        print("Values that come as objects: ok")
    }
}
