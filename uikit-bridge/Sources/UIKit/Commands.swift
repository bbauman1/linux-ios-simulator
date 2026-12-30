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

extension UIViewController {
    /// Extensions don't run here, so there never is one.
    public var extensionContext: NSExtensionContext? { nil }
}
