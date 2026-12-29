// Initializers and methods that Apple adds for Swift, mostly for their default arguments.

extension UIAction {
    public convenience init(title: String = "", image: UIImage? = nil, identifier: String? = nil, discoverabilityTitle: String? = nil,
                            attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
        self.init(title: title, image: image, identifier: identifier, handler: handler)
        if !attributes.isEmpty { self.attributes = attributes }
        if state != .off { self.state = state }
    }
}
// `NSAttributedString()`, which Swift's Foundation for Linux lacks. It can't be added as a plain init().
extension NSAttributedString { public convenience init(_empty: Void = ()) { self.init(string: "") } }
extension NSMutableAttributedString { public convenience init(_emptyMutable: Void = ()) { self.init(string: "") } }
extension UIImage {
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
