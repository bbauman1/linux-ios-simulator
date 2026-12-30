import Foundation
import UIKit

// The bar that finds words in a document. PDFView shows all places in yellow through its highlighted selections, and the
// current one as its selection.

@MainActor private final class Finds {
  private weak var view: PDFView?
  var found: [PDFSelection] = [], at = 0
  private var before: [PDFSelection]?
  init(_ view: PDFView) { self.view = view; before = view.highlightedSelections }

  func performSearch(query: String, options: UITextSearchOptions?) {
    guard let view, let document = view.document, !query.isEmpty else { return invalidateFoundResults() }
    found = document.findString(query, withOptions: options?.stringCompareOptions ?? .caseInsensitive)
    if let method = options?.wordMatchMethod, method != .contains {
      found = found.filter { one in
        guard let part = one.parts.first, let text = part.page.string.map({ $0 as NSString }) else { return false }
        func letter(_ i: Int) -> Bool { i >= 0 && i < text.length && Unicode.Scalar(text.character(at: i)).map(CharacterSet.alphanumerics.contains) == true }
        return !letter(part.range.location - 1) && (method == .startsWith || !letter(part.range.upperBound))
      }
    }
    for one in found { one.color = .systemYellow.withAlphaComponent(0.4) }
    view.highlightedSelections = found
    // Begins with the page that is shown.
    let page = view.currentPage.map(document.index(for:)) ?? 0
    at = found.firstIndex { $0.pages.first.map(document.index(for:)) ?? 0 >= page } ?? 0; show()
  }
  func highlightNextResult(in direction: UITextStorageDirection) {
    guard !found.isEmpty else { return }
    at = (at + (direction == .backward ? found.count - 1 : 1)) % found.count; show()
  }
  func invalidateFoundResults() { found = []; at = 0; view?.highlightedSelections = before; view?.clearSelection() }
  private func show() { guard let view else { return }; if found.isEmpty { view.clearSelection() } else { view.setCurrentSelection(found[at], animate: true); view.go(to: found[at]) } }
}

/// UIKit calls this on the main thread, which its header doesn't say.
private final class PDFFindSession: UIFindSession {
  private let finds: Finds
  init(_ finds: Finds) { self.finds = finds; super.init() }
  override var resultCount: Int { MainActor.assumeIsolated { finds.found.count } }
  override var highlightedResultIndex: Int { MainActor.assumeIsolated { finds.found.isEmpty ? NSNotFound : finds.at } }
  override func performSearch(query: String, options: UITextSearchOptions?) { nonisolated(unsafe) let options = options; MainActor.assumeIsolated { finds.performSearch(query: query, options: options) } }
  override func highlightNextResult(in direction: UITextStorageDirection) { MainActor.assumeIsolated { finds.highlightNextResult(in: direction) } }
  override func invalidateFoundResults() { MainActor.assumeIsolated { finds.invalidateFoundResults() } }
}

@MainActor private final class PDFFinder: NSObject, @preconcurrency UIFindInteractionDelegate {
  weak var view: PDFView?
  lazy var interaction = UIFindInteraction(sessionDelegate: self)
  init(_ view: PDFView) { self.view = view }
  func findInteraction(_ interaction: UIFindInteraction, sessionFor view: UIView) -> UIFindSession? { self.view.map { PDFFindSession(Finds($0)) } }
  func findInteraction(_ interaction: UIFindInteraction, didEnd session: UIFindSession) { session.invalidateFoundResults() }
}

extension PDFView {
  /// Nil until it is turned on.
  public var findInteraction: UIFindInteraction? { (finder as? PDFFinder)?.interaction }
  public var isFindInteractionEnabled: Bool {
    get { finder != nil }
    set {
      guard newValue != isFindInteractionEnabled else { return }
      if newValue { let new = PDFFinder(self); finder = new; addInteraction(new.interaction) } else if let old = findInteraction { old.dismissFindNavigator(); removeInteraction(old); finder = nil }
    }
  }
}
