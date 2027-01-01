// Initializers and methods that Apple gives Swift with default arguments, and C's names in Swift's style.

extension UIAction {
  public convenience init(title: String = "", image: UIImage? = nil, identifier: UIAction.Identifier? = nil, discoverabilityTitle: String? = nil,
                          attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
    self.init(title: title, image: image, identifier: identifier, handler: handler)
    if let discoverabilityTitle { self.discoverabilityTitle = discoverabilityTitle }
    if !attributes.isEmpty { self.attributes = attributes }
    if state != .off { self.state = state }
  }
}
public typealias UIActionHandler = UIAction.Handler
extension UICollectionViewFlowLayout { public class var automaticSize: CGSize { UICollectionViewFlowLayoutAutomaticSize } }
extension UIControl.State {
  /// C's zero flag is hidden from Swift, so UIKit adds it back.
  public static var normal: UIControl.State { [] }
}
extension UIImage {
  public func pngData() -> Data? { UIImagePNGRepresentation(self) }
  public func jpegData(compressionQuality: CGFloat) -> Data? { UIImageJPEGRepresentation(self, compressionQuality) }
  public func heicData() -> Data? { UIImageHEICRepresentation(self) }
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
extension UIFloatRange: @retroactive Equatable, @retroactive Hashable {
  public static var zero: UIFloatRange { UIFloatRange() }
  public static var infinite: UIFloatRange { UIFloatRange(minimum: -.infinity, maximum: .infinity) }
  public var isInfinite: Bool { self == .infinite }
  public static func == (a: UIFloatRange, b: UIFloatRange) -> Bool { a.minimum == b.minimum && a.maximum == b.maximum }
  public func hash(into h: inout Hasher) { h.combine(minimum); h.combine(maximum) }
}
extension UIPointerAccessory { public typealias Position = UIPointerAccessoryPosition }
extension UIPointerAccessoryPosition: @retroactive Equatable, @retroactive Hashable {
  init(turns: CGFloat) { self.init(offset: 21, angle: turns * .pi / 4) }
  public static var top: Self { Self(turns: 0) }
  public static var topRight: Self { Self(turns: 1) }
  public static var right: Self { Self(turns: 2) }
  public static var bottomRight: Self { Self(turns: 3) }
  public static var bottom: Self { Self(turns: 4) }
  public static var bottomLeft: Self { Self(turns: 5) }
  public static var left: Self { Self(turns: 6) }
  public static var topLeft: Self { Self(turns: 7) }
  public static func == (a: Self, b: Self) -> Bool { a.offset == b.offset && a.angle == b.angle }
  public func hash(into h: inout Hasher) { h.combine(offset); h.combine(angle) }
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
  public convenience init(title: String = "", subtitle: String? = nil, image: UIImage? = nil, identifier: UIMenu.Identifier? = nil, options: UIMenu.Options = [], children: [UIMenuElement] = []) {
    self.init(__title: title, subtitle: subtitle, image: image, identifier: identifier, options: options, children: children)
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
                             options: UIView.AnimationOptions = [], animations: () -> Void, completion: ((Bool) -> Void)? = nil) {
    withoutActuallyEscaping(animations) { animations in  // runs before the call returns
      __animate(springDuration: duration, bounce: bounce, initialSpringVelocity: initialSpringVelocity, delay: delay, options: options, animations: animations, completion: completion)
    }
  }
}

// More of C's zero flags.
extension UIView.AnimationOptions {
  public static var curveEaseInOut: UIView.AnimationOptions { [] }
  public static var transitionNone: UIView.AnimationOptions { [] }
}

extension UIAccessibilityTraits: @retroactive OptionSet {}

extension UIBarButtonItemGroup {
  public class func optionalGroup(customizationIdentifier: String, representativeItem: UIBarButtonItem? = nil, items: [UIBarButtonItem]) -> UIBarButtonItemGroup {
    optionalGroup(customizationIdentifier: customizationIdentifier, isInDefaultCustomization: true, representativeItem: representativeItem, items: items)
  }
}
extension UIBarButtonItem {
  public convenience init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
    self.init(primaryAction: primaryAction, menu: menu)
    if let title { self.title = title }
    if let image { self.image = image }
  }
  // Apple's has a menu that may be left out.
  public convenience init(title: String?, image: UIImage?, target: AnyObject?, action: Selector?) {
    self.init(title: title, image: image, target: target, action: action, menu: nil)
  }
  public convenience init(systemItem: SystemItem, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
    self.init(barButtonSystemItem: systemItem, primaryAction: primaryAction)
    if let menu { self.menu = menu }
  }
}
extension UIView.KeyframeAnimationOptions { public static var calculationModeLinear: Self { [] } }
extension NSLayoutConstraint.FormatOptions { public static var directionLeadingToTrailing: Self { [] } }
extension UIWindow.Level: @retroactive Comparable {
  public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
  public static func + (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue + b) }
  public static func - (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue - b) }
  public static func += (a: inout Self, b: CGFloat) { a = a + b }
  public static func -= (a: inout Self, b: CGFloat) { a = a - b }
}
extension NSValue {
  public func getValue(_ value: UnsafeMutableRawPointer, size: Int) { getValue(value) }
}
extension CAFrameRateRange: @retroactive Equatable {
  public static func == (a: Self, b: Self) -> Bool { a.minimum == b.minimum && a.maximum == b.maximum && a.preferred == b.preferred }
}
// UTType is a Swift structure, so these can't come from the header.
extension UIDocumentPickerViewController {
  public convenience init(forOpeningContentTypes types: [UTType], asCopy: Bool) { self.init(documentTypes: types.map(\.identifier), in: asCopy ? .import : .open) }
  public convenience init(forOpeningContentTypes types: [UTType]) { self.init(forOpeningContentTypes: types, asCopy: false) }
}
extension UIViewControllerTransitionCoordinator {
    @discardableResult public func animate(alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: animation, completion: nil) }
}

extension UIApplication {
  @available(iOS, introduced: 2.0, deprecated: 10.0, renamed: "open(_:options:completionHandler:)")
  @discardableResult public func openURL(_ url: URL) -> Bool { guard canOpenURL(url) else { return false }; open(url); return true }
}
extension UICalendarView.Decoration {
  public class func image(_ image: UIImage?, color: UIColor? = nil) -> Self { self.image(image, color: color, size: .medium) }
  public class func image(_ image: UIImage?, size: UICalendarView.DecorationSize) -> Self { self.image(image, color: nil, size: size) }
  public class func `default`(color: UIColor? = nil) -> Self { self.default(color: color, size: .medium) }
  public class func `default`(size: UICalendarView.DecorationSize) -> Self { self.default(color: nil, size: size) }
}

extension UINavigationController { public class var hideShowBarDuration: CGFloat { UINavigationControllerHideShowBarDuration } }
extension UIColor {
  /// A color brighter than white, for displays that can show one. The simulated display can't, so each part ends at its brightest.
  public convenience init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat, linearExposure: CGFloat) {
    func bright(_ v: CGFloat) -> CGFloat {
      let light = (v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)) * linearExposure
      return min(1, light <= 0.0031308 ? light * 12.92 : 1.055 * pow(light, 1 / 2.4) - 0.055)
    }
    self.init(red: bright(red), green: bright(green), blue: bright(blue), alpha: alpha)
  }
}

extension UIInterfaceOrientation {
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
}
extension UIDeviceOrientation {
    public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
    public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
    public var isFlat: Bool { self == .faceUp || self == .faceDown }
    public var isValidInterfaceOrientation: Bool { isPortrait || isLandscape }
}
extension NSAdaptiveImageGlyph {
  /// What `imageContent` is: a HEIC file.
  public class var contentType: UTType { .heic }
}
