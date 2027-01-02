import Foundation
import UIKit

public enum PDFDisplayMode: Int, Sendable { case singlePage, singlePageContinuous, twoUp, twoUpContinuous }
public enum PDFDisplayDirection: Int, Sendable { case vertical, horizontal }
public enum PDFInterpolationQuality: Int, Sendable { case none, low, high }
public struct PDFAreaOfInterest: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let pageArea = Self(rawValue: 1), textArea = Self(rawValue: 2), annotationArea = Self(rawValue: 4), linkArea = Self(rawValue: 8), controlArea = Self(rawValue: 16), textFieldArea = Self(rawValue: 32), iconArea = Self(rawValue: 64), popupArea = Self(rawValue: 128), imageArea = Self(rawValue: 256)
}
extension Notification.Name {
  public static let PDFViewDocumentChanged = Self("PDFViewChangedDocument"), PDFViewPageChanged = Self("PDFViewChangedPage"), PDFViewScaleChanged = Self("PDFViewChangedScale"), PDFViewVisiblePagesChanged = Self("PDFViewVisiblePagesChanged")
  public static let PDFViewSelectionChanged = Self("PDFViewChangedSelection"), PDFViewAnnotationHit = Self("PDFViewAnnotationHit"), PDFViewDisplayModeChanged = Self("PDFViewDisplayModeChanged"), PDFViewDisplayBoxChanged = Self("PDFViewDisplayBoxChanged")
}
@MainActor @preconcurrency public protocol PDFViewDelegate: AnyObject {
  func pdfViewWillClick(onLink sender: PDFView, with url: URL)
  func pdfViewWillChangeScaleFactor(_ sender: PDFView, toScale scale: CGFloat) -> CGFloat
  func pdfViewParentViewController() -> UIViewController?
}
extension PDFViewDelegate {
  public func pdfViewWillClick(onLink sender: PDFView, with url: URL) { UIApplication.shared.open(url) }
  public func pdfViewWillChangeScaleFactor(_ sender: PDFView, toScale scale: CGFloat) -> CGFloat { scale }
  public func pdfViewParentViewController() -> UIViewController? { nil }
}

/// One page on the screen, white with the page on it
final class PageView: UIView {
  let page: PDFPage
  weak var owner: PDFView?
  init(_ page: PDFPage, _ owner: PDFView) { self.page = page; self.owner = owner; super.init(frame: .zero); backgroundColor = .white; contentMode = .redraw; isUserInteractionEnabled = false }
  required init?(coder: NSCoder) { nil }
  override func draw(_ rect: CGRect) {
    guard let c = UIGraphicsGetCurrentContext(), let owner else { return }
    let size = page.size(owner.displayBox)
    guard size.width > 0, size.height > 0 else { return }
    c.saveGState()
    c.translateBy(x: 0, y: bounds.height); c.scaleBy(x: bounds.width / size.width, y: -bounds.height / size.height)
    page.draw(with: owner.displayBox, to: c)
    page.transform(c, for: owner.displayBox)
    for one in owner.highlightedSelections ?? [] { one.draw(for: page, with: owner.displayBox, active: true) }
    owner.currentSelection?.draw(for: page, with: owner.displayBox, active: true)
    c.restoreGState()
  }
}

/// Pages in a scroll view, of which only those near the screen exist. A long press selects a word, a tap follows a link, and a
/// double tap zooms. There are no handles for a selection. Distances and colors are from memory, not measured.
@preconcurrency @MainActor open class PDFView: UIView, UIScrollViewDelegate, @unchecked Sendable {
  private let scroll = UIScrollView(), content = UIView()
  private var frames: [CGRect] = [], shown: [Int: PageView] = [:], laidOut: CGSize?, lastPage = -1, observer: (any NSObjectProtocol)?, single = 0
  var finder: NSObject?  // see Find.swift

  open weak var delegate: (any PDFViewDelegate)?
  open var document: PDFDocument? {
    didSet {
      guard document !== oldValue else { return }
      clear(); single = 0; lastPage = -1; currentSelection = nil; highlightedSelections = nil; scroll.contentOffset = .zero
      layoutDocumentView(); post(.PDFViewDocumentChanged); pageMayHaveChanged()
    }
  }
  open var displayMode = PDFDisplayMode.singlePageContinuous { didSet { if displayMode != oldValue { let page = currentPage; again(); post(.PDFViewDisplayModeChanged); if let page { go(to: page) } } } }
  open var displayDirection = PDFDisplayDirection.vertical { didSet { again() } }
  open var displaysPageBreaks = true { didSet { again() } }
  open var displayBox = PDFDisplayBox.cropBox { didSet { again(); post(.PDFViewDisplayBoxChanged) } }
  open var displaysAsBook = false { didSet { again() } }
  open var displaysRTL = false { didSet { again() } }
  open var pageBreakMargins = UIEdgeInsets(top: 4.75, left: 4, bottom: 4.75, right: 4) { didSet { again() } }
  open var pageShadowsEnabled = true { didSet { again() } }
  open var interpolationQuality = PDFInterpolationQuality.high
  open var enableDataDetectors = false, isInMarkupMode = false
  open private(set) var isUsingPageViewController = false
  /// Shows one page at a time, which a swipe turns.
  open func usePageViewController(_ enable: Bool, withViewOptions options: [AnyHashable: Any]? = nil) { isUsingPageViewController = enable; swipes.forEach { $0.isEnabled = enable }; displayMode = enable ? .singlePage : .singlePageContinuous }
  private var swipes: [UISwipeGestureRecognizer] = []
  open var documentView: UIView? { content }

  public override init(frame: CGRect) { super.init(frame: frame); prepare() }
  public required init?(coder: NSCoder) { super.init(coder: coder); prepare() }
  deinit { if let observer { NotificationCenter.default.removeObserver(observer) } }
  private func prepare() {
    if backgroundColor == nil { backgroundColor = UIColor(white: 0.67, alpha: 1) }
    clipsToBounds = true
    scroll.delegate = self; scroll.frame = bounds; scroll.maximumZoomScale = 1; scroll.minimumZoomScale = 1; scroll.contentInsetAdjustmentBehavior = .automatic
    addSubview(scroll); scroll.addSubview(content)
    let twice = UITapGestureRecognizer(target: self, action: #selector(tappedTwice(_:))), once = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
    twice.numberOfTapsRequired = 2; once.require(toFail: twice)
    for gesture in [twice, once, UILongPressGestureRecognizer(target: self, action: #selector(pressed(_:))), UIPinchGestureRecognizer(target: self, action: #selector(pinched(_:)))] as [UIGestureRecognizer] { scroll.addGestureRecognizer(gesture) }
    for direction in [UISwipeGestureRecognizer.Direction.left, .right] { let swipe = UISwipeGestureRecognizer(target: self, action: #selector(swiped(_:))); swipe.direction = direction; swipe.isEnabled = false; swipes.append(swipe); scroll.addGestureRecognizer(swipe) }
    observer = NotificationCenter.default.addObserver(forName: .pageLooksDifferent, object: nil, queue: nil) { [weak self] note in
      nonisolated(unsafe) let note = note
      MainActor.assumeIsolated { guard let self, let page = note.userInfo?["page"] as? PDFPage else { return }; self.shown.values.first { $0.page === page }?.setNeedsDisplay() }
    }
  }

  // MARK: Scale
  private var scale: CGFloat = 1
  open var minScaleFactor: CGFloat = 0.1 { didSet { if scale < minScaleFactor { scaleFactor = minScaleFactor } } }
  open var maxScaleFactor: CGFloat = 10 { didSet { if scale > maxScaleFactor { scaleFactor = maxScaleFactor } } }
  open var autoScales = false { didSet { if autoScales { again() } } }
  /// Setting it ends autoScales.
  open var scaleFactor: CGFloat { get { scale } set { autoScales = false; change(newValue, around: CGPoint(x: scroll.bounds.width / 2, y: scroll.bounds.height / 2)) } }
  private func change(_ new: CGFloat, around point: CGPoint) {
    let new = min(max(delegate?.pdfViewWillChangeScaleFactor(self, toScale: new) ?? new, minScaleFactor), maxScaleFactor)
    guard new != scale, new > 0 else { return }
    let ratio = new / scale, middle = CGPoint(x: scroll.contentOffset.x + point.x, y: scroll.contentOffset.y + point.y)
    scale = new
    layoutDocumentView()
    move(CGPoint(x: middle.x * ratio - point.x, y: middle.y * ratio - point.y))
    post(.PDFViewScaleChanged)
  }
  private var isAcross: Bool { displayDirection == .horizontal && displayMode == .singlePageContinuous }
  /// The widest row fills the view. A page on its own has to fit as a whole.
  open var scaleFactorForSizeToFit: CGFloat {
    let rows = rows, room = CGSize(width: bounds.width, height: bounds.height - safeAreaInsets.top - safeAreaInsets.bottom)
    guard let document, !rows.isEmpty, room.width > 0, room.height > 0 else { return 1 }
    let margins = displaysPageBreaks ? pageBreakMargins : .zero
    let sizes = rows.map { row in row.compactMap { document.page(at: $0)?.size(displayBox) }.reduce(CGSize.zero) { CGSize(width: $0.width + $1.width + margins.left + margins.right, height: max($0.height, $1.height + margins.top + margins.bottom)) } }
    let width = sizes.map(\.width).max() ?? 0, height = sizes.map(\.height).max() ?? 0
    guard width > 0, height > 0 else { return 1 }
    let whole = displayMode == .singlePage || displayMode == .twoUp
    return isAcross ? room.height / height : whole ? min(room.width / width, room.height / height) : room.width / width
  }
  open var canZoomIn: Bool { scale < maxScaleFactor }
  open var canZoomOut: Bool { scale > minScaleFactor }
  @objc open func zoomIn(_ sender: Any?) { scaleFactor = scale * 1.25 }
  @objc open func zoomOut(_ sender: Any?) { scaleFactor = scale / 1.25 }

  // MARK: Layout
  /// The numbers of the pages that lie next to each other
  private var rows: [[Int]] {
    let count = document?.pageCount ?? 0
    var pairs: [[Int]] = displaysAsBook && count > 0 ? [[0]] : []
    pairs += stride(from: displaysAsBook ? 1 : 0, to: count, by: 2).map { Array($0..<min($0 + 2, count)) }
    let index = min(max(single, 0), count - 1)
    if count == 0 { return [] }
    return switch displayMode {
    case .singlePage: [[index]]
    case .singlePageContinuous: (0..<count).map { [$0] }
    case .twoUp: pairs.filter { $0.contains(index) }.map { displaysRTL ? $0.reversed() : $0 }
    case .twoUpContinuous: pairs.map { displaysRTL ? $0.reversed() : $0 }
    }
  }
  private func clear() { shown.values.forEach { $0.removeFromSuperview() }; shown = [:] }
  private func again() { clear(); layoutDocumentView() }
  open override func layoutSubviews() {
    super.layoutSubviews()
    guard laidOut != bounds.size else { return }
    laidOut = bounds.size; scroll.frame = bounds; layoutDocumentView()
  }
  open func layoutDocumentView() {
    guard let document else { frames = []; content.frame = .zero; scroll.contentSize = .zero; return }
    let place = currentDestination
    if autoScales { let fit = min(max(scaleFactorForSizeToFit, minScaleFactor), maxScaleFactor); if fit != scale { scale = fit; post(.PDFViewScaleChanged) } }
    let margins = displaysPageBreaks ? pageBreakMargins : .zero, m = UIEdgeInsets(top: margins.top * scale, left: margins.left * scale, bottom: margins.bottom * scale, right: margins.right * scale)
    frames = Array(repeating: .null, count: document.pageCount)
    var along: CGFloat = 0, widest: CGFloat = 0
    let all = rows
    for row in all {
      var x: CGFloat = 0, height: CGFloat = 0
      for i in row {
        guard let size = document.page(at: i)?.size(displayBox) else { continue }
        let w = size.width * scale, h = size.height * scale
        frames[i] = isAcross ? CGRect(x: along + m.left, y: m.top, width: w, height: h) : CGRect(x: x + m.left, y: along + m.top, width: w, height: h)
        x += w + m.left + m.right; height = max(height, h + m.top + m.bottom)
      }
      along += isAcross ? x : height; widest = max(widest, isAcross ? height : x)
    }
    let room = CGSize(width: scroll.bounds.width, height: max(0, scroll.bounds.height - safeAreaInsets.top - safeAreaInsets.bottom))
    let size = CGSize(width: max(isAcross ? along : widest, room.width), height: max(isAcross ? widest : along, room.height))
    // What is smaller than the view lies in its middle.
    for row in all {
      let whole = row.reduce(CGRect.null) { $0.union(frames[$1]) }
      let dx = isAcross ? max(0, (size.width - along) / 2) : (size.width - whole.width) / 2 - whole.minX, dy = isAcross ? (size.height - whole.height) / 2 - whole.minY : max(0, (size.height - along) / 2)
      for i in row { frames[i] = frames[i].offsetBy(dx: dx, dy: dy) }
    }
    content.frame = CGRect(origin: .zero, size: size); scroll.contentSize = size
    if let place, displayMode == .singlePageContinuous || displayMode == .twoUpContinuous, lastPage >= 0 { go(to: place) }
    tile()
  }
  /// Makes the pages that can be seen, and a screen more on each side.
  private func tile() {
    let area = scroll.bounds.insetBy(dx: isAcross ? -scroll.bounds.width : 0, dy: isAcross ? 0 : -scroll.bounds.height)
    guard let document, area.width > 0, area.height > 0 else { return }
    let wanted = Set(frames.indices.filter { !frames[$0].isNull && frames[$0].intersects(area) })
    for (i, view) in shown where !wanted.contains(i) { view.removeFromSuperview(); shown[i] = nil }
    for i in wanted {
      if let view = shown[i] { if view.frame != frames[i] { let resized = view.frame.size != frames[i].size; view.frame = frames[i]; if resized { view.setNeedsDisplay() } }; continue }
      guard let page = document.page(at: i) else { continue }
      let view = PageView(page, self)
      view.frame = frames[i]
      if displaysPageBreaks, pageShadowsEnabled { view.layer.shadowOpacity = 0.25; view.layer.shadowRadius = 3; view.layer.shadowOffset = CGSize(width: 0, height: 1) }
      content.addSubview(view); shown[i] = view
    }
  }
  open func scrollViewDidScroll(_ scrollView: UIScrollView) { tile(); pageMayHaveChanged() }
  private func post(_ name: Notification.Name, _ info: [AnyHashable: Any]? = nil) { NotificationCenter.default.post(name: name, object: self, userInfo: info) }
  private func pageMayHaveChanged() {
    let now = pageIndex ?? -1
    if now != lastPage { lastPage = now; post(.PDFViewPageChanged); post(.PDFViewVisiblePagesChanged) }
  }

  // MARK: Going to places
  /// The page in the middle of the view
  private var pageIndex: Int? {
    guard let document, document.pageCount > 0 else { return nil }
    if displayMode == .singlePage || displayMode == .twoUp { return min(single, document.pageCount - 1) }
    let middle = CGPoint(x: scroll.bounds.midX, y: scroll.bounds.midY)
    func distance(_ r: CGRect) -> CGFloat { isAcross ? max(r.minX - middle.x, middle.x - r.maxX, 0) : max(r.minY - middle.y, middle.y - r.maxY, 0) }
    return frames.indices.filter { !frames[$0].isNull }.min { distance(frames[$0]) < distance(frames[$1]) } ?? 0
  }
  open var currentPage: PDFPage? { pageIndex.flatMap { document?.page(at: $0) } }
  open var visiblePages: [PDFPage] { frames.indices.filter { !frames[$0].isNull && frames[$0].intersects(scroll.bounds) }.compactMap { document?.page(at: $0) } }
  /// The page and the point at the top left of the view
  open var currentDestination: PDFDestination? {
    guard let page = currentPage, let i = pageIndex, frames.indices.contains(i), !frames[i].isNull else { return nil }
    return PDFDestination(page: page, at: convert(CGPoint(x: max(0, frames[i].minX - scroll.contentOffset.x), y: scroll.adjustedContentInset.top), to: page))
  }
  private func move(_ point: CGPoint) {
    let inset = scroll.adjustedContentInset
    scroll.contentOffset = CGPoint(x: max(-inset.left, min(point.x, scroll.contentSize.width + inset.right - scroll.bounds.width)), y: max(-inset.top, min(point.y, scroll.contentSize.height + inset.bottom - scroll.bounds.height)))
    tile(); pageMayHaveChanged()
  }
  private func show(_ page: PDFPage) -> Int? {
    guard let i = document?.index(for: page), i != NSNotFound else { return nil }
    if displayMode == .singlePage || displayMode == .twoUp, i != single { single = i; clear(); lastPage = lastPage == -1 ? -1 : lastPage; layoutDocumentView() }
    return frames.indices.contains(i) ? i : nil
  }
  open func go(to page: PDFPage) {
    guard let i = show(page) else { return }
    let m = displaysPageBreaks ? pageBreakMargins : .zero, inset = scroll.adjustedContentInset
    move(CGPoint(x: isAcross ? frames[i].minX - m.left * scale : scroll.contentOffset.x, y: isAcross ? scroll.contentOffset.y : frames[i].minY - m.top * scale - inset.top))
  }
  open func go(to destination: PDFDestination) {
    guard let page = destination.page, let i = show(page) else { return }
    if destination.zoom != kPDFDestinationUnspecifiedValue, destination.zoom > 0 { scaleFactor = destination.zoom }
    guard destination.point.y != kPDFDestinationUnspecifiedValue else { return go(to: page) }
    let x = destination.point.x == kPDFDestinationUnspecifiedValue ? page.bounds(for: displayBox).minX : destination.point.x
    let p = place(CGPoint(x: x, y: destination.point.y), on: page, i)
    move(CGPoint(x: isAcross ? p.x : scroll.contentOffset.x, y: isAcross ? scroll.contentOffset.y : p.y - scroll.adjustedContentInset.top))
  }
  open func go(to rect: CGRect, on page: PDFPage) {
    guard let i = show(page) else { return }
    let a = place(CGPoint(x: rect.minX, y: rect.maxY), on: page, i), b = place(CGPoint(x: rect.maxX, y: rect.minY), on: page, i)
    let box = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y)), seen = scroll.bounds.inset(by: scroll.adjustedContentInset)
    if seen.contains(box) { return }
    move(CGPoint(x: box.minX < seen.minX || box.maxX > seen.maxX ? box.midX - scroll.bounds.width / 2 : scroll.contentOffset.x, y: box.midY - scroll.bounds.height / 2))
  }
  open func go(to selection: PDFSelection) { if let page = selection.pages.first { go(to: selection.bounds(for: page), on: page) } }
  /// Pages side by side count as one step. In a book the first page is alone.
  private func neighbor(_ forward: Bool) -> Int? {
    guard let i = pageIndex, let count = document?.pageCount else { return nil }
    guard displayMode == .twoUp || displayMode == .twoUpContinuous else { let to = forward ? i + 1 : i - 1; return to >= 0 && to < count ? to : nil }
    let alone = displaysAsBook ? 1 : 0, start = i < alone ? 0 : (i - alone) / 2 * 2 + alone
    if forward { let to = start < alone ? alone : start + 2; return to < count ? to : nil }
    return start == 0 ? nil : max(0, start - 2)
  }
  private func turn(to i: Int?) { if let i, let page = document?.page(at: i) { go(to: page) } }
  open var canGoToNextPage: Bool { neighbor(true) != nil }
  open var canGoToPreviousPage: Bool { neighbor(false) != nil }
  open var canGoToFirstPage: Bool { canGoToPreviousPage }
  open var canGoToLastPage: Bool { canGoToNextPage }
  open var canGoBack: Bool { false }
  open var canGoForward: Bool { false }
  @objc open func goToNextPage(_ sender: Any?) { turn(to: neighbor(true)) }
  @objc open func goToPreviousPage(_ sender: Any?) { turn(to: neighbor(false)) }
  @objc open func goToFirstPage(_ sender: Any?) { turn(to: 0) }
  @objc open func goToLastPage(_ sender: Any?) { turn(to: document.map { $0.pageCount - 1 }) }

  // MARK: Points of the page and of this view
  /// From the page's upright picture, y up, to the page
  private func place(_ point: CGPoint, on page: PDFPage, _ i: Int) -> CGPoint {
    let p = point.applying(page.transform(for: displayBox))
    return CGPoint(x: frames[i].minX + p.x * scale, y: frames[i].maxY - p.y * scale)
  }
  open func convert(_ point: CGPoint, to page: PDFPage) -> CGPoint {
    guard let i = document?.index(for: page), frames.indices.contains(i), !frames[i].isNull, scale > 0 else { return point }
    return CGPoint(x: (point.x + scroll.contentOffset.x - frames[i].minX) / scale, y: (frames[i].maxY - point.y - scroll.contentOffset.y) / scale).applying(page.transform(for: displayBox).inverted())
  }
  open func convert(_ point: CGPoint, from page: PDFPage) -> CGPoint {
    guard let i = document?.index(for: page), frames.indices.contains(i), !frames[i].isNull else { return point }
    let p = place(point, on: page, i)
    return CGPoint(x: p.x - scroll.contentOffset.x, y: p.y - scroll.contentOffset.y)
  }
  private func box(_ a: CGPoint, _ b: CGPoint) -> CGRect { CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y)) }
  open func convert(_ rect: CGRect, to page: PDFPage) -> CGRect { box(convert(rect.origin, to: page), convert(CGPoint(x: rect.maxX, y: rect.maxY), to: page)) }
  open func convert(_ rect: CGRect, from page: PDFPage) -> CGRect { box(convert(rect.origin, from: page), convert(CGPoint(x: rect.maxX, y: rect.maxY), from: page)) }
  open func page(for point: CGPoint, nearest: Bool) -> PDFPage? {
    let p = CGPoint(x: point.x + scroll.contentOffset.x, y: point.y + scroll.contentOffset.y), seen = frames.indices.filter { !frames[$0].isNull }
    if let i = seen.first(where: { frames[$0].contains(p) }) { return document?.page(at: i) }
    func distance(_ r: CGRect) -> CGFloat { hypot(max(r.minX - p.x, p.x - r.maxX, 0), max(r.minY - p.y, p.y - r.maxY, 0)) }
    return nearest ? seen.min { distance(frames[$0]) < distance(frames[$1]) }.flatMap { document?.page(at: $0) } : nil
  }
  open func areaOfInterest(for point: CGPoint) -> PDFAreaOfInterest {
    guard let page = page(for: point, nearest: false) else { return [] }
    let p = convert(point, to: page), note = page.annotation(at: p)
    return [.pageArea, page.characterIndex(at: p) >= 0 ? .textArea : [], note != nil ? .annotationArea : [], note?.type == "Link" ? .linkArea : []]
  }

  // MARK: Selection
  open var currentSelection: PDFSelection? { didSet { if currentSelection !== oldValue { redraw(); post(.PDFViewSelectionChanged) } } }
  open var highlightedSelections: [PDFSelection]? { didSet { redraw() } }
  private func redraw() { shown.values.forEach { $0.setNeedsDisplay() } }
  open func setCurrentSelection(_ selection: PDFSelection?, animate: Bool) { currentSelection = selection }
  open func clearSelection() { currentSelection = nil }
  @objc open func scrollSelectionToVisible(_ sender: Any?) { if let currentSelection { go(to: currentSelection) } }
  @objc open override func selectAll(_ sender: Any?) { currentSelection = document?.selectionForEntireDocument }
  @objc open override func copy(_ sender: Any?) { if document?.allowsCopying == true, let string = currentSelection?.string { UIPasteboard.general.string = string } }
  @objc open func annotationsChanged(on page: PDFPage) { shown.values.first { $0.page === page }?.setNeedsDisplay() }

  // MARK: Touches
  @objc private func tapped(_ gesture: UITapGestureRecognizer) {
    let point = gesture.location(in: self)
    guard let page = page(for: point, nearest: false) else { return clearSelection() }
    guard let note = page.annotation(at: convert(point, to: page)) else { return clearSelection() }
    post(.PDFViewAnnotationHit, ["PDFAnnotationHit": note])
    if let url = note.url { if let delegate { delegate.pdfViewWillClick(onLink: self, with: url) } else { UIApplication.shared.open(url) } }
    else if let to = note.destination { go(to: to) }
  }
  @objc private func tappedTwice(_ gesture: UITapGestureRecognizer) {
    let fit = scaleFactorForSizeToFit, isClose = scale > fit * 1.05
    autoScales = false; change(isClose ? fit : fit * 2, around: gesture.location(in: self))
  }
  @objc private func pressed(_ gesture: UILongPressGestureRecognizer) {
    let point = gesture.location(in: self)
    guard gesture.state == .began || gesture.state == .changed, let page = page(for: point, nearest: false), let word = page.selectionForWord(at: convert(point, to: page)) else { return }
    currentSelection = word
  }
  @objc private func pinched(_ gesture: UIPinchGestureRecognizer) {
    guard gesture.state == .changed || gesture.state == .ended else { return }
    autoScales = false; change(scale * gesture.scale, around: gesture.location(in: self)); gesture.scale = 1
  }
  @objc private func swiped(_ gesture: UISwipeGestureRecognizer) { if gesture.direction == .left { goToNextPage(nil) } else { goToPreviousPage(nil) } }
}

public enum PDFThumbnailLayoutMode: Int, Sendable { case vertical, horizontal }
/// Small pages in a row, or in columns. A tap goes to the page.
@preconcurrency @MainActor open class PDFThumbnailView: UIView, @unchecked Sendable {
  private let scroll = UIScrollView()
  private var buttons: [UIImageView] = [], observers: [any NSObjectProtocol] = []
  open weak var pdfView: PDFView? { didSet { watch(); reload() } }
  open var thumbnailSize = CGSize(width: 40, height: 60) { didSet { reload() } }
  open var layoutMode = PDFThumbnailLayoutMode.vertical { didSet { setNeedsLayout() } }
  open var contentInset = UIEdgeInsets.zero { didSet { setNeedsLayout() } }
  open var selectedPages: [PDFPage]? { pdfView?.currentPage.map { [$0] } }
  public override init(frame: CGRect) { super.init(frame: frame); prepare() }
  public required init?(coder: NSCoder) { super.init(coder: coder); prepare() }
  deinit { observers.forEach { NotificationCenter.default.removeObserver($0) } }
  private func prepare() { addSubview(scroll); scroll.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))) }
  private func watch() {
    observers.forEach { NotificationCenter.default.removeObserver($0) }
    guard let pdfView else { observers = []; return }
    observers = [NotificationCenter.default.addObserver(forName: .PDFViewDocumentChanged, object: pdfView, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.reload() } },
                 NotificationCenter.default.addObserver(forName: .PDFViewPageChanged, object: pdfView, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.mark() } }]
  }
  private func reload() {
    buttons.forEach { $0.removeFromSuperview() }
    buttons = (0..<(pdfView?.document?.pageCount ?? 0)).compactMap { i in
      guard let page = pdfView?.document?.page(at: i) else { return nil }
      let view = UIImageView(image: page.thumbnail(of: thumbnailSize, for: pdfView?.displayBox ?? .cropBox))
      view.contentMode = .scaleAspectFit; view.layer.borderColor = UIColor.systemBlue.cgColor; scroll.addSubview(view)
      return view
    }
    mark(); setNeedsLayout()
  }
  private func mark() { let now = pdfView?.currentPage.flatMap { pdfView?.document?.index(for: $0) }; for (i, view) in buttons.enumerated() { view.layer.borderWidth = i == now ? 2 : 0 } }
  open override func layoutSubviews() {
    super.layoutSubviews()
    scroll.frame = bounds
    let cell = CGSize(width: thumbnailSize.width + 8, height: thumbnailSize.height + 8), columns = layoutMode == .horizontal ? max(buttons.count, 1) : max(1, Int((bounds.width - contentInset.left - contentInset.right) / cell.width))
    let side = layoutMode == .horizontal ? contentInset.left : contentInset.left + max(0, (bounds.width - contentInset.left - contentInset.right - CGFloat(columns) * cell.width) / 2)
    for (i, view) in buttons.enumerated() {
      let size = view.image?.size ?? thumbnailSize
      view.frame = CGRect(x: side + CGFloat(i % columns) * cell.width + (cell.width - size.width) / 2, y: contentInset.top + CGFloat(i / columns) * cell.height + (cell.height - size.height) / 2, width: size.width, height: size.height)
    }
    scroll.contentSize = CGSize(width: layoutMode == .horizontal ? side + CGFloat(columns) * cell.width + contentInset.right : bounds.width, height: layoutMode == .horizontal ? bounds.height : contentInset.top + CGFloat((buttons.count + columns - 1) / columns) * cell.height + contentInset.bottom)
  }
  @objc private func tapped(_ gesture: UITapGestureRecognizer) {
    let point = gesture.location(in: scroll)
    if let i = buttons.firstIndex(where: { $0.frame.insetBy(dx: -4, dy: -4).contains(point) }), let page = pdfView?.document?.page(at: i) { pdfView?.go(to: page) }
  }
}
