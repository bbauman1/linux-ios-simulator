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
// What a text field or view asks when something is pasted. Kept: both paste by themselves.
@MainActor private var pasteDelegates: [ObjectIdentifier: PasteDelegate] = [:]
private struct PasteDelegate { weak var view: UIView?; weak var delegate: (any UITextPasteDelegate)? }
@MainActor private func pasteDelegate(of view: UIView) -> (any UITextPasteDelegate)? { pasteDelegates[ObjectIdentifier(view)].flatMap { $0.view === view ? $0.delegate : nil } }
@MainActor private func setPasteDelegate(_ delegate: (any UITextPasteDelegate)?, of view: UIView) {
    pasteDelegates = pasteDelegates.filter { $0.value.view != nil }; pasteDelegates[ObjectIdentifier(view)] = PasteDelegate(view: view, delegate: delegate)
}
extension UITextField: UITextPasteConfigurationSupporting { @objc public var pasteDelegate: (any UITextPasteDelegate)? { get { UIKit.pasteDelegate(of: self) } set { setPasteDelegate(newValue, of: self) } } }
extension UITextView: UITextPasteConfigurationSupporting { @objc public var pasteDelegate: (any UITextPasteDelegate)? { get { UIKit.pasteDelegate(of: self) } set { setPasteDelegate(newValue, of: self) } } }
