// App extensions, in the form Swift apps use. Commands are in MoreNames.swift.
import Foundation
import FoundationAdditions

/// What the host of an extension gave to its first view controller.
@MainActor public enum _SIMExtension { public static var contexts: [ObjectIdentifier: NSExtensionContext] = [:] }

extension UIViewController {
    /// Not an Objective-C method, so a page can have a property contentScrollView of its own.
    public func setContentScrollView(_ scrollView: UIScrollView?) { setContentScrollView(scrollView, for: .all) }
    /// Only the controllers of an extension that was started by itself have one: see ExtensionHost.swift.
    public var extensionContext: NSExtensionContext? {
        var c: UIViewController? = self
        while let k = c { if let known = _SIMExtension.contexts[ObjectIdentifier(k)] { return known }; c = k.parent }
        return nil
    }
}
