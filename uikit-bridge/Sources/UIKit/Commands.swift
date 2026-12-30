// App extensions, in the form Swift apps use. Commands are in MoreNames.swift.
import Foundation
import FoundationAdditions

extension UIViewController {
    /// Extensions don't run here, so there never is one.
    public var extensionContext: NSExtensionContext? { nil }
}
