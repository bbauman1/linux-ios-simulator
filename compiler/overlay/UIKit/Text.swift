// Drawing and measuring strings without going through NSString, and text sizes in order.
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

// Attributed strings from HTML, RTF and plain text, and back
extension NSAttributedString {
    public typealias DocumentType = NSAttributedStringDocumentType
    public typealias DocumentAttributeKey = NSAttributedStringDocumentAttributeKey
    public typealias DocumentReadingOptionKey = NSAttributedStringDocumentReadingOptionKey
}
