// Key commands and app extensions, in the forms Swift apps use.
import Foundation
import FoundationAdditions

extension UICommand {
    public convenience init(title: String = "", image: UIImage? = nil, action: Selector, propertyList: Any? = nil, discoverabilityTitle: String? = nil,
                            attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: image, action: action, propertyList: propertyList)
        self.discoverabilityTitle = discoverabilityTitle; self.attributes = attributes; self.state = state
    }
}
extension UIKeyCommand {
    public convenience init(title: String = "", image: UIImage? = nil, action: Selector, input: String, modifierFlags: UIKeyModifierFlags = [], propertyList: Any? = nil,
                            discoverabilityTitle: String? = nil, attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off) {
        self.init(title: title, image: image, action: action, input: input, modifierFlags: modifierFlags, propertyList: propertyList)
        self.discoverabilityTitle = discoverabilityTitle; self.attributes = attributes; self.state = state
    }
}

/// What an app extension was given to work on. Extensions don't run here, so there never is one.
open class NSExtensionContext: NSObject {
    open var inputItems: [Any] { [] }
    open func completeRequest(returningItems items: [Any]?, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(true) }
    open func cancelRequest(withError error: any Error) {}
    open func open(_ url: URL, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
}
open class NSExtensionItem: NSObject {
    open var attributedTitle: NSAttributedString?
    open var attributedContentText: NSAttributedString?
    open var attachments: [NSItemProvider]?
    open var userInfo: [AnyHashable: Any]?
}
extension UIViewController {
    public var extensionContext: NSExtensionContext? { nil }
}
