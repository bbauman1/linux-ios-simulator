import Foundation
import SimObjC
// Drawing and measuring strings. The strings are Swift's own, so the generator can't add these to them.

@inline(__always) private func call<T>(_ s: NSAttributedString, _ name: String, _ body: (_P, _P, _P) -> T) -> T {
    let o = _ns(s), sel = so_sel(name)
    return body(o, sel, so_lookup(o, nil, sel))
}
extension NSAttributedString {
    public convenience init(attachment: NSTextAttachment) { self.init(string: "\u{FFFC}", attributes: [.attachment: attachment]) }
    public func size() -> CGSize { call(self, "size") { _s(unsafeBitCast($2, to: (@convention(c) (_P, _P) -> SO2).self)($0, $1), CGSize.self) } }
    public func draw(at point: CGPoint) { call(self, "drawAtPoint:") { unsafeBitCast($2, to: (@convention(c) (_P, _P, SO2) -> Void).self)($0, $1, _c2(point)) } }
    public func draw(in rect: CGRect) { call(self, "drawInRect:") { unsafeBitCast($2, to: (@convention(c) (_P, _P, SO4) -> Void).self)($0, $1, _c4(rect)) } }
    public func draw(with rect: CGRect, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) {
        call(self, "drawWithRect:options:context:") { unsafeBitCast($2, to: (@convention(c) (_P, _P, SO4, Int, _P?) -> Void).self)($0, $1, _c4(rect), options.rawValue, context?._o) }
    }
    public func boundingRect(with size: CGSize, options: NSStringDrawingOptions = [], context: NSStringDrawingContext?) -> CGRect {
        call(self, "boundingRectWithSize:options:context:") { _s(unsafeBitCast($2, to: (@convention(c) (_P, _P, SO2, Int, _P?) -> SO4).self)($0, $1, _c2(size), options.rawValue, context?._o), CGRect.self) }
    }
}
extension NSString {
    private func with(_ a: [NSAttributedString.Key: Any]?) -> NSAttributedString { NSAttributedString(string: String(describing: self), attributes: a) }
    public func size(withAttributes a: [NSAttributedString.Key: Any]? = nil) -> CGSize { with(a).size() }
    public func draw(at point: CGPoint, withAttributes a: [NSAttributedString.Key: Any]? = nil) { with(a).draw(at: point) }
    public func draw(in rect: CGRect, withAttributes a: [NSAttributedString.Key: Any]? = nil) { with(a).draw(in: rect) }
    public func draw(with rect: CGRect, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) {
        with(a).draw(with: rect, options: options, context: context)
    }
    public func boundingRect(with size: CGSize, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect {
        with(a).boundingRect(with: size, options: options, context: context)
    }
}
extension StringProtocol {
    // Apple's Swift offers NSString's methods on String too
    public func size(withAttributes a: [NSAttributedString.Key: Any]? = nil) -> CGSize { NSAttributedString(string: String(self), attributes: a).size() }
    public func draw(at point: CGPoint, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: String(self), attributes: a).draw(at: point) }
    public func draw(in rect: CGRect, withAttributes a: [NSAttributedString.Key: Any]? = nil) { NSAttributedString(string: String(self), attributes: a).draw(in: rect) }
    public func boundingRect(with size: CGSize, options: NSStringDrawingOptions = [], attributes a: [NSAttributedString.Key: Any]? = nil, context: NSStringDrawingContext?) -> CGRect {
        NSAttributedString(string: String(self), attributes: a).boundingRect(with: size, options: options, context: context)
    }
}
extension UIContentSizeCategory: Comparable {
    private static let order: [UIContentSizeCategory] = [.extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge, .accessibilityMedium,
        .accessibilityLarge, .accessibilityExtraLarge, .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge]
    public static func < (a: Self, b: Self) -> Bool { (order.firstIndex(of: a) ?? -1) < (order.firstIndex(of: b) ?? -1) }
    public var isAccessibilityCategory: Bool { self >= .accessibilityMedium }
}
