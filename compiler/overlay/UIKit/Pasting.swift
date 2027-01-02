// Pasting other things than text. uikit-bridge has the same for stock Swift in TextPaste.swift.
import Foundation

extension UIPasteConfiguration {
  public convenience init(forAccepting type: any NSItemProviderReading.Type) { self.init(acceptableTypeIdentifiers: type.readableTypeIdentifiersForItemProvider) }
  public func addTypeIdentifiers(forAccepting type: any NSItemProviderReading.Type) { addAcceptableTypeIdentifiers(type.readableTypeIdentifiersForItemProvider) }
}
extension UIResponder {
  @objc(pasteItemProviders:) open dynamic func paste(itemProviders: [NSItemProvider]) {}
  /// Whether one of them is of a kind that the responder's `pasteConfiguration` names.
  @objc(canPasteItemProviders:) open dynamic func canPaste(_ itemProviders: [NSItemProvider]) -> Bool {
    let wanted = pasteConfiguration?.acceptableTypeIdentifiers ?? []
    return itemProviders.contains { provider in wanted.contains { provider.hasItemConformingToTypeIdentifier($0) } }
  }
  /// The Paste button and Command-V ask with false, then paste with true.
  @objc(simPasteItems:) func _pasteItems(_ paste: Bool) -> Bool {
    guard pasteConfiguration != nil else { return false }
    let providers = UIPasteboard.general.itemProviders
    guard canPaste(providers) else { return false }
    if paste { self.paste(itemProviders: providers) }
    return true
  }
}
