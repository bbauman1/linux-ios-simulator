import Foundation
import UIKit

// The bar that finds words in a page. The places are kept in the page itself, as ranges that CSS colors without changing the page.

@MainActor private final class Finds {
  private weak var web: WKWebView?
  weak var interaction: UIFindInteraction?
  var count = 0, at = 0
  /// Answers can come back after a newer question.
  private var asked = 0
  init(_ web: WKWebView) { self.web = web }

  private func ask(_ call: String) {
    asked += 1
    web?.evaluate("(\(script)).\(call)", waits: false) { [weak self, asked] answer, _ in
      guard let self, asked == self.asked else { return }
      let numbers = answer as? [Any] ?? []
      (count, at) = numbers.count == 2 ? ((numbers[0] as? NSNumber)?.intValue ?? 0, (numbers[1] as? NSNumber)?.intValue ?? 0) : (0, 0)
      interaction?.updateResultCount()
    }
  }
  func performSearch(query: String, options: UITextSearchOptions?) {
    guard !query.isEmpty, let quoted = try? JSONSerialization.data(withJSONObject: [query]) else { return invalidateFoundResults() }
    let method = options?.wordMatchMethod ?? .contains
    ask("find(\(String(decoding: quoted, as: UTF8.self))[0], \(options?.stringCompareOptions.contains(.caseInsensitive) ?? true), \(method != .contains), \(method == .fullWord))")
  }
  func highlightNextResult(in direction: UITextStorageDirection) {
    guard count > 0 else { return }
    // The bar reads the place at once.
    at = (at + (direction == .backward ? count - 1 : 1)) % count
    ask("show(\(at))")
  }
  func invalidateFoundResults() { (count, at) = (0, 0); ask("end()") }

  /// Looks in the texts that can be seen, across the borders of elements within a line. The colors are like Safari's, which also darkens the rest of the page.
  private let script = #"""
  (window.__tapsimFind ?? (() => {
    let found = [], at = 0
    const sheet = new CSSStyleSheet()
    sheet.replaceSync('::highlight(tapsim-found) { background: #fff3a8; color: #000 } ::highlight(tapsim-current) { background: #ffd60a; color: #000 }')
    const block = e => { while (e.parentElement && getComputedStyle(e).display.startsWith('inline')) e = e.parentElement; return e }
    const mark = () => {
      CSS.highlights.delete('tapsim-found'); CSS.highlights.delete('tapsim-current')
      document.adoptedStyleSheets = document.adoptedStyleSheets.filter(s => s !== sheet)
      if (!found.length) return
      document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet]
      const current = new Highlight(found[at]); current.priority = 1
      CSS.highlights.set('tapsim-found', new Highlight(...found)); CSS.highlights.set('tapsim-current', current)
    }
    const show = i => {
      if (!found.length) return [0, 0]
      at = Math.min(i, found.length - 1); mark()
      const box = found[at].getBoundingClientRect()
      // The keyboard covers the lower part while words are typed.
      if (box.top < 0 || box.bottom > innerHeight * 0.55) found[at].startContainer.parentElement.scrollIntoView({ block: 'center' })
      return [found.length, at]
    }
    const tool = {
      find(words, ignoresCase, fromStart, toEnd) {
        const texts = [], walker = document.createTreeWalker(document.body ?? document.documentElement, NodeFilter.SHOW_TEXT)
        let all = '', last = null
        for (let n; n = walker.nextNode();) {
          const e = n.parentElement
          if (!n.data || !e || ['SCRIPT', 'STYLE', 'NOSCRIPT', 'TEXTAREA', 'TITLE'].includes(e.tagName) || !e.checkVisibility({ visibilityProperty: true })) continue
          const b = block(e)
          if (last && b !== last) all += '\u0000'
          last = b
          texts.push([all.length, n]); all += n.data
        }
        let pattern = words.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\s+/g, '\\s+')
        if (fromStart) pattern = '(?<![\\p{L}\\p{N}])' + pattern
        if (toEnd) pattern += '(?![\\p{L}\\p{N}])'
        const place = (i, isEnd) => {
          let low = 0, high = texts.length - 1
          while (low < high) { const m = (low + high + 1) >> 1; if (isEnd ? texts[m][0] < i : texts[m][0] <= i) low = m; else high = m - 1 }
          return [texts[low][1], i - texts[low][0]]
        }
        found = []
        for (const m of all.matchAll(new RegExp(pattern, ignoresCase ? 'giu' : 'gu'))) {
          const r = document.createRange()
          r.setStart(...place(m.index, false)); r.setEnd(...place(m.index + m[0].length, true))
          found.push(r)
        }
        // Begins with what is on the screen.
        const first = found.findIndex(r => r.getBoundingClientRect().bottom > 0)
        mark(); return show(Math.max(first, 0))
      },
      show,
      end() { found = []; at = 0; mark(); return [0, 0] }
    }
    Object.defineProperty(window, '__tapsimFind', { value: tool })
    return tool
  })())
  """#
}

/// UIKit calls this on the main thread, which its header doesn't say.
private final class WebFindSession: UIFindSession {
  private let finds: Finds
  init(_ finds: Finds) { self.finds = finds; super.init() }
  override var resultCount: Int { MainActor.assumeIsolated { finds.count } }
  override var highlightedResultIndex: Int { MainActor.assumeIsolated { finds.count == 0 ? NSNotFound : finds.at } }
  override func performSearch(query: String, options: UITextSearchOptions?) { nonisolated(unsafe) let options = options; MainActor.assumeIsolated { finds.performSearch(query: query, options: options) } }
  override func highlightNextResult(in direction: UITextStorageDirection) { MainActor.assumeIsolated { finds.highlightNextResult(in: direction) } }
  override func invalidateFoundResults() { MainActor.assumeIsolated { finds.invalidateFoundResults() } }
}

@MainActor final class WebFinder: NSObject, @preconcurrency UIFindInteractionDelegate {
  private weak var web: WKWebView?
  lazy var interaction = UIFindInteraction(sessionDelegate: self)
  init(_ web: WKWebView) { self.web = web }
  func findInteraction(_ interaction: UIFindInteraction, sessionFor view: UIView) -> UIFindSession? {
    guard let web else { return nil }
    let finds = Finds(web)
    finds.interaction = interaction
    return WebFindSession(finds)
  }
  func findInteraction(_ interaction: UIFindInteraction, didEnd session: UIFindSession) { session.invalidateFoundResults() }
}
