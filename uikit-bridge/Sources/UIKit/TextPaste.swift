// Pasting other things than text. Text views don't ask their paste delegate yet, so these only let apps compile.
import Foundation
import FoundationAdditions
import SimObjC

@MainActor public protocol UITextPasteItem: AnyObject {
    var itemProvider: NSItemProvider { get }
    var localObject: Any? { get }
    var defaultAttributes: [NSAttributedString.Key: Any] { get }
    func setResult(string: String)
    func setResult(attributedString: NSAttributedString)
    func setNoResult()
    func setDefaultResult()
}
@MainActor public protocol UITextPasteConfigurationSupporting: AnyObject {
    var pasteDelegate: (any UITextPasteDelegate)? { get set }
}
@MainActor public protocol UITextPasteDelegate: AnyObject {
    func textPasteConfigurationSupporting(_ textPasteConfigurationSupporting: any UITextPasteConfigurationSupporting, transform item: any UITextPasteItem)
}
extension UITextPasteDelegate {
    public func textPasteConfigurationSupporting(_ textPasteConfigurationSupporting: any UITextPasteConfigurationSupporting, transform item: any UITextPasteItem) { item.setDefaultResult() }
}
@MainActor private var delegates: [ObjectIdentifier: Delegate] = [:]
private struct Delegate { weak var view: AnyObject?; weak var delegate: (any UITextPasteDelegate)? }
extension UITextPasteConfigurationSupporting {
    public var pasteDelegate: (any UITextPasteDelegate)? {
        get { delegates[ObjectIdentifier(self)].flatMap { $0.view === self ? $0.delegate : nil } }
        set { delegates = delegates.filter { $0.value.view != nil }; delegates[ObjectIdentifier(self)] = Delegate(view: self, delegate: newValue) }
    }
}
extension UIPasteConfiguration {
    public convenience init(forAccepting type: any NSItemProviderReading.Type) { self.init(acceptableTypeIdentifiers: type.readableTypeIdentifiersForItemProvider) }
    public func addTypeIdentifiers(forAccepting type: any NSItemProviderReading.Type) { addAcceptableTypeIdentifiers(type.readableTypeIdentifiersForItemProvider) }
}
extension UIResponder {
    /// Whether the pasteboard has something for the responder's `pasteConfiguration`.
    func _takes(_ providers: [NSItemProvider]) -> Bool {
        let wanted = pasteConfiguration?.acceptableTypeIdentifiers ?? []
        return providers.contains { provider in wanted.contains { provider.hasItemConformingToTypeIdentifier($0) } }
    }
}
/// The Paste button and Command-V are written in Objective-C, and reach what apps override here through this. With `paste` false it only asks.
@MainActor func _usePasteProviders() {
    let step: @convention(c) (_P, _P, UInt8) -> UInt8 = { o, _, paste in
        guard let r = _wrap(o) as? UIResponder else { return 0 }
        nonisolated(unsafe) let responder = r
        return MainActor.assumeIsolated {
            guard responder.pasteConfiguration != nil else { return 0 }
            let providers = UIPasteboard.general.itemProviders
            guard responder.canPaste(providers) else { return 0 }
            if paste != 0 { responder.paste(itemProviders: providers) }
            return 1
        }
    }
    so_add_method(so_class("UIResponder")!, so_sel("simPasteItems:"), unsafeBitCast(step, to: _P.self), "C@:C", nil)
}
extension UITextView: UITextPasteConfigurationSupporting {}
extension UITextField: UITextPasteConfigurationSupporting {}
