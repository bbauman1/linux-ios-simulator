// C structs that go into Objective-C become NSValue, and come back.
import UIKit
func check(_ r: Bool, _ s: String) { print(r ? "ok  " : "FAIL", s) }
let r = CGRect(x: 1, y: 2, width: 3, height: 4)
let list = [r, r] as NSArray
check((list[0] as? NSValue)?.cgRectValue == r, "a rect in an NSArray is a value")
check(list[1] as? CGRect == r, "and comes back")
check(list[0] as? CGPoint == nil, "but not as a point")
check(([CGPoint(x: 5, y: 6)] as NSArray)[0] as? CGPoint == CGPoint(x: 5, y: 6), "point")
check((NSRange(location: 2, length: 3) as AnyObject as? NSValue)?.rangeValue == NSRange(location: 2, length: 3), "range")
check((["a": NSRange(location: 2, length: 3)] as NSDictionary)["a"] as? NSRange == NSRange(location: 2, length: 3), "range in a dictionary")
let v = UIView(); v.setValue(r, forKey: "frame"); check(v.frame == r, "set by key"); check(v.value(forKey: "frame") as? CGRect == r, "read by key")
check((UIEdgeInsets(top: 1, left: 2, bottom: 3, right: 4) as AnyObject as? NSValue)?.uiEdgeInsetsValue.right == 4, "insets")
let any: Any = r; check(any as? CGRect == r && [any] as? [CGRect] == [r], "Swift's own casts")
check(CGBitmapInfo.byteOrderDefault == [] && CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue | CGBitmapInfo.byteOrderDefault.rawValue).rawValue == 3, "an option that is zero")
let turned = CATransform3DMakeRotation(1, 0, 0, 1)
check((turned as NSValue).caTransform3DValue.m11 == turned.m11 && ([turned] as NSArray)[0] as? CATransform3D != nil && ([turned] as NSArray)[0] as? CGRect == nil, "3D transform")
check((UIOffset(horizontal: 1, vertical: 2) as NSValue).uiOffsetValue.vertical == 2 && ([UIOffset(horizontal: 1, vertical: 2)] as NSArray)[0] as? UIOffset == UIOffset(horizontal: 1, vertical: 2), "offset")
check((NSDirectionalEdgeInsets(top: 1, leading: 2, bottom: 3, trailing: 4) as NSValue).directionalEdgeInsetsValue.trailing == 4, "insets by reading direction")
let type: AnyClass = UIView.self; check(type.hash() == (UIView.self as AnyClass).hash() && type.hash() != (UILabel.self as AnyClass).hash(), "hash of a class")
