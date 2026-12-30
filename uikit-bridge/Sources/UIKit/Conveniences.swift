import SimObjC
// Initializers and methods that Apple adds for Swift, mostly for their default arguments.

extension UIAction {
    public convenience init(title: String = "", image: UIImage? = nil, identifier: UIAction.Identifier? = nil, discoverabilityTitle: String? = nil,
                            attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
        self.init(title: title, image: image, identifier: identifier, handler: handler)
        if !attributes.isEmpty { self.attributes = attributes }
        if state != .off { self.state = state }
    }
}
extension UIBarButtonItem {
    public convenience init(title: String? = nil, image: UIImage? = nil, primaryAction: UIAction? = nil, menu: UIMenu? = nil) {
        self.init(primaryAction: primaryAction, menu: menu)
        if let title { self.title = title }
        if let image { self.image = image }
    }
}
// `NSAttributedString()`, which Swift's Foundation for Linux lacks. It can't be added as a plain init().
extension NSAttributedString { public convenience init(_empty: Void = ()) { self.init(string: "") } }
extension NSMutableAttributedString { public convenience init(_emptyMutable: Void = ()) { self.init(string: "") } }
public func UIGraphicsBeginImageContext(_ size: CGSize) { UIGraphicsBeginImageContextWithOptions(size, true, 1) }
extension UIImage {
    /// Drawn right away. `ciImage` is always nil, as for images that have a cgImage on iOS.
    public convenience init(ciImage: CIImage, scale: CGFloat = 1, orientation: UIImage.Orientation = .up) {
        let area = ciImage.extent.isInfinite ? CGRect(x: 0, y: 0, width: 1, height: 1) : ciImage.extent
        let empty = { UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }.cgImage! }
        self.init(cgImage: CIContext().createCGImage(ciImage, from: area) ?? empty(), scale: scale, orientation: orientation)
    }
    public var ciImage: CIImage? { nil }
    // Images are decoded when they are made
    public func preparingForDisplay() -> UIImage? { self }
    public func prepareForDisplay(completionHandler: @escaping @Sendable (UIImage?) -> Void) { DispatchQueue.global().async { completionHandler(self) } }
    public func byPreparingForDisplay() async -> UIImage? { self }
    public func preparingThumbnail(of size: CGSize) -> UIImage? {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in draw(in: CGRect(origin: .zero, size: size)) }
    }
    public func prepareThumbnail(of size: CGSize, completionHandler: @escaping @Sendable (UIImage?) -> Void) { DispatchQueue.global().async { completionHandler(self.preparingThumbnail(of: size)) } }
    public func byPreparingThumbnail(ofSize size: CGSize) async -> UIImage? { preparingThumbnail(of: size) }
    public func pngData() -> Data? { UIImagePNGRepresentation(self) }
    public func jpegData(compressionQuality: CGFloat) -> Data? { UIImageJPEGRepresentation(self, compressionQuality) }
}
extension UIApplication.LaunchOptionsKey {
    public static let url = Self(rawValue: "UIApplicationLaunchOptionsURLKey"), sourceApplication = Self(rawValue: "UIApplicationLaunchOptionsSourceApplicationKey")
    public static let remoteNotification = Self(rawValue: "UIApplicationLaunchOptionsRemoteNotificationKey"), location = Self(rawValue: "UIApplicationLaunchOptionsLocationKey")
    public static let userActivityDictionary = Self(rawValue: "UIApplicationLaunchOptionsUserActivityDictionaryKey"), shortcutItem = Self(rawValue: "UIApplicationLaunchOptionsShortcutItemKey")
}
extension UICalendarView.Decoration {
    public static func customView(_ provider: @escaping () -> UIView) -> UICalendarView.Decoration { .init(customViewProvider: provider) }
}
extension UISheetPresentationController.Detent {
    /// A height from the bottom of the safe area, or nil to leave this detent out.
    public static func custom(identifier: Identifier? = nil, resolver: @escaping (_ context: any UISheetPresentationControllerDetentResolutionContext) -> CGFloat?) -> UISheetPresentationController.Detent {
        customDetent(withIdentifier: identifier) { resolver($0) ?? UISheetPresentationControllerDetentInactive }
    }
}
extension UISheetPresentationController {
    public static var automaticDimension: CGFloat { UISheetPresentationControllerAutomaticDimension }
}

// Numbers of font features, which apps get from Core Text through UIKit
public let kNumberSpacingType = 6, kMonospacedNumbersSelector = 0, kProportionalNumbersSelector = 1
public let kNumberCaseType = 21, kLowerCaseNumbersSelector = 0, kUpperCaseNumbersSelector = 1
public let kStylisticAlternativesType = 35, kStylisticAltOneOnSelector = 2, kStylisticAltTwoOnSelector = 4, kStylisticAltThreeOnSelector = 6
public let kStylisticAltFourOnSelector = 8, kStylisticAltFiveOnSelector = 10, kStylisticAltSixOnSelector = 12, kStylisticAltSevenOnSelector = 14

// UITableView.appearance() and the like. UIKit answers with a stand-in that records what is set on it.
extension UIView: UIAppearance, UIAppearanceContainer {}
extension UIBarItem: UIAppearance {}
extension UIViewController: UIAppearanceContainer {}
extension UIAppearance where Self: _SIMObject {
    public static func appearance() -> Self { appearance(whenContainedInInstancesOf: []) }
    public static func appearance(whenContainedInInstancesOf containers: [any UIAppearanceContainer.Type]) -> Self {
        let c = _classes.objc(for: Self.self), s = so_sel("appearanceWhenContainedInInstancesOfClasses:")
        let list = _list(containers.compactMap { $0 as? AnyClass }) { _classes.objc(for: $0) }
        let proxy = unsafeBitCast(so_class_lookup(c, s), to: (@convention(c) (_P, _P, _P) -> _P?).self)(c, s, list)!
        // Only UIKit's own classes can wrap an existing object, so an app's subclass gets a view that nobody sees
        guard let known = _classes.byClass[c], let view = _adopting(_Pending(type: known.type, object: proxy, isInitialized: true), { so_retain(proxy); return known.make() }) as? Self else { return _new(Self.self) as! Self }
        return view
    }
}
