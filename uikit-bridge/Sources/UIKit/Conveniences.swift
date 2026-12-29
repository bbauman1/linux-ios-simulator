// Initializers and methods that Apple adds for Swift, mostly for their default arguments.

extension UIAction {
    public convenience init(title: String = "", image: UIImage? = nil, identifier: String? = nil, discoverabilityTitle: String? = nil,
                            attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off, handler: @escaping UIAction.Handler) {
        self.init(title: title, image: image, identifier: identifier, handler: handler)
        if !attributes.isEmpty { self.attributes = attributes }
        if state != .off { self.state = state }
    }
}
extension UIButton {
    public convenience init(type: UIButton.ButtonType = .system, primaryAction: UIAction?) {
        self.init(type: type)
        guard let primaryAction else { return }
        if !primaryAction.title.isEmpty { setTitle(primaryAction.title, for: .normal) }
        addAction(primaryAction, for: .primaryActionTriggered)
    }
}
// `NSAttributedString()`, which Swift's Foundation for Linux lacks. It can't be added as a plain init().
extension NSAttributedString { public convenience init(_empty: Void = ()) { self.init(string: "") } }
extension NSMutableAttributedString { public convenience init(_emptyMutable: Void = ()) { self.init(string: "") } }
extension UIImage {
    public func pngData() -> Data? { UIImagePNGRepresentation(self) }
    public func jpegData(compressionQuality: CGFloat) -> Data? { UIImageJPEGRepresentation(self, compressionQuality) }
}
