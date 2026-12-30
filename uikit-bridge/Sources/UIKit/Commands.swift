// App extensions, in the form Swift apps use. Commands are in MoreNames.swift.
import Foundation
import FoundationAdditions

/// What the host of an extension gave to its first view controller.
@MainActor public enum _SIMExtension { public static var contexts: [ObjectIdentifier: NSExtensionContext] = [:] }

extension UIViewController {
    /// Only the controllers of an extension that was started by itself have one: see ExtensionHost.swift.
    public var extensionContext: NSExtensionContext? {
        var c: UIViewController? = self
        while let k = c { if let known = _SIMExtension.contexts[ObjectIdentifier(k)] { return known }; c = k.parent }
        return nil
    }
}
