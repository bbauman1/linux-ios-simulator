// Initializers and methods that Apple gives Swift with default arguments, and C's names in Swift's style.

extension UIAction {
  public convenience init(title: String = "", image: UIImage? = nil, identifier: UIAction.Identifier? = nil, discoverabilityTitle: String? = nil,
                          attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
    self.init(title: title, image: image, identifier: identifier, handler: handler)
    if !attributes.isEmpty { self.attributes = attributes }
    if state != .off { self.state = state }
  }
}
extension UIControl.State {
  /// C's zero flag is hidden from Swift, so UIKit adds it back.
  public static var normal: UIControl.State { [] }
}
extension UIImage {
  public func pngData() -> Data? { UIImagePNGRepresentation(self) }
  public func jpegData(compressionQuality: CGFloat) -> Data? { UIImageJPEGRepresentation(self, compressionQuality) }
}
extension UISheetPresentationController {
  public static var automaticDimension: CGFloat { UISheetPresentationControllerAutomaticDimension }
}
extension UISheetPresentationController.Detent {
  /// A height from the bottom of the safe area, or nil to leave this detent out.
  public static func custom(identifier: Identifier? = nil, resolver: @escaping (_ context: any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?) -> UISheetPresentationController.Detent {
    customDetent(withIdentifier: identifier) { resolver($0) ?? UISheetPresentationControllerDetentInactive }
  }
}
extension UIEdgeInsets: @retroactive Equatable, @retroactive Hashable {
  public static var zero: UIEdgeInsets { UIEdgeInsets() }
  public static func == (a: Self, b: Self) -> Bool { a.top == b.top && a.left == b.left && a.bottom == b.bottom && a.right == b.right }
  public func hash(into h: inout Hasher) { for v in [top, left, bottom, right] { h.combine(v) } }
}
extension NSDirectionalEdgeInsets: @retroactive Equatable, @retroactive Hashable {
  public static var zero: NSDirectionalEdgeInsets { NSDirectionalEdgeInsets() }
  public static func == (a: Self, b: Self) -> Bool { a.top == b.top && a.leading == b.leading && a.bottom == b.bottom && a.trailing == b.trailing }
  public func hash(into h: inout Hasher) { for v in [top, leading, bottom, trailing] { h.combine(v) } }
}
extension UIOffset: @retroactive Equatable, @retroactive Hashable {
  public static var zero: UIOffset { UIOffset() }
  public static func == (a: Self, b: Self) -> Bool { a.horizontal == b.horizontal && a.vertical == b.vertical }
  public func hash(into h: inout Hasher) { h.combine(horizontal); h.combine(vertical) }
}
extension CGRect {
  public func inset(by i: UIEdgeInsets) -> CGRect {
    CGRect(x: origin.x + i.left, y: origin.y + i.top, width: size.width - i.left - i.right, height: size.height - i.top - i.bottom)
  }
}
extension IndexPath {
  public init(row: Int, section: Int) { self.init(indexes: [section, row]) }
  public init(item: Int, section: Int) { self.init(indexes: [section, item]) }
  public var section: Int { get { self[0] } set { self[0] = newValue } }
  public var row: Int { get { self[1] } set { self[1] = newValue } }
  public var item: Int { get { self[1] } set { self[1] = newValue } }
}

extension UIMenu {
  public convenience init(title: String = "", image: UIImage? = nil, identifier: UIMenu.Identifier? = nil, options: UIMenu.Options = [], children: [UIMenuElement] = []) {
    self.init(__title: title, image: image, identifier: identifier, options: options, children: children)
  }
}
extension UIButton {
  public convenience init(type: UIButton.ButtonType = .system, primaryAction: UIAction?) { self.init(__type: type, primaryAction: primaryAction) }
  public convenience init(configuration: UIButton.Configuration, primaryAction: UIAction? = nil) { self.init(__configuration: configuration, primaryAction: primaryAction) }
}
extension UIContextMenuConfiguration {
  public convenience init(identifier: (any NSCopying)? = nil, previewProvider: UIContextMenuContentPreviewProvider? = nil, actionProvider: UIContextMenuActionProvider? = nil) {
    self.init(__identifier: identifier, previewProvider: previewProvider, actionProvider: actionProvider)
  }
}
extension UIView {
  public static func animate(springDuration duration: TimeInterval = 0.5, bounce: CGFloat = 0, initialSpringVelocity: CGFloat = 0, delay: TimeInterval = 0,
                             options: UIView.AnimationOptions = [], animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
    __animate(springDuration: duration, bounce: bounce, initialSpringVelocity: initialSpringVelocity, delay: delay, options: options, animations: animations, completion: completion)
  }
}

// More of C's zero flags.
extension UIView.AnimationOptions {
  public static var curveEaseInOut: UIView.AnimationOptions { [] }
  public static var transitionNone: UIView.AnimationOptions { [] }
}

extension UIAccessibilityTraits: @retroactive OptionSet {}

extension UIBarButtonItem {
  public convenience init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
    self.init(primaryAction: primaryAction, menu: menu)
    if let title { self.title = title }
    if let image { self.image = image }
  }
}
extension UIView.KeyframeAnimationOptions { public static var calculationModeLinear: Self { [] } }
extension NSLayoutConstraint.FormatOptions { public static var directionLeadingToTrailing: Self { [] } }
extension UIWindow.Level: @retroactive Comparable {
  public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
  public static func + (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue + b) }
  public static func - (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue - b) }
}
extension UIFontDescriptor.FeatureKey {
  public static let type = featureIdentifier, selector = typeIdentifier
}
extension UIFont {
  public struct Width: Hashable, RawRepresentable, Sendable {
    public let rawValue: CGFloat
    public init(rawValue: CGFloat) { self.rawValue = rawValue }
    public init(_ rawValue: CGFloat) { self.rawValue = rawValue }
    public static let compressed = Self(-0.3), condensed = Self(-0.2), standard = Self(0), expanded = Self(0.2)
  }
  public class func systemFont(ofSize size: CGFloat, weight: Weight, width: Width) -> UIFont {
    let traits: [UIFontDescriptor.TraitKey: Any] = [.weight: weight, .width: width.rawValue]
    return UIFont(descriptor: systemFont(ofSize: size, weight: weight).fontDescriptor.addingAttributes([.traits: traits]), size: size)
  }
}
extension NSValue {
  public func getValue(_ value: UnsafeMutableRawPointer, size: Int) { getValue(value) }
}
extension CAFrameRateRange: @retroactive Equatable {
  public static func == (a: Self, b: Self) -> Bool { a.minimum == b.minimum && a.maximum == b.maximum && a.preferred == b.preferred }
}
