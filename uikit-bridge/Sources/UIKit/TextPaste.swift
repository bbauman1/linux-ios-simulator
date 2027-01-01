// Pasting other things than text. Text views don't ask their paste delegate yet, so these only let apps compile.
import Foundation
import FoundationAdditions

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
extension UITextView: UITextPasteConfigurationSupporting {}
extension UITextField: UITextPasteConfigurationSupporting {}
extension UITextField: UITextPasteConfigurationSupporting {}
extension UITextView: UITextPasteConfigurationSupporting {}
