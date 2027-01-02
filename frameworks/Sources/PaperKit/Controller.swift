import CoreGraphics
import Foundation
import Observation
import PencilKit
import UIKit

/// Shows a paper, and lets people draw on it and move, resize, turn, write in, copy and delete what is there
@preconcurrency @MainActor open class PaperMarkupViewController: UIViewController, @unchecked Sendable {
  public enum TouchMode: Hashable, Sendable { case selection, drawing }
  @preconcurrency @MainActor public protocol Delegate: AnyObject {
    func paperMarkupViewControllerDidChangeMarkup(_ paperMarkupViewController: PaperMarkupViewController)
    func paperMarkupViewControllerDidChangeSelection(_ paperMarkupViewController: PaperMarkupViewController)
    func paperMarkupViewControllerDidBeginDrawing(_ paperMarkupViewController: PaperMarkupViewController)
    func paperMarkupViewControllerDidChangeContentVisibleFrame(_ paperMarkupViewController: PaperMarkupViewController)
    func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, didTapAdornmentWithID id: UUID)
    func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, willUpdateAdornmentWithID id: UUID, toProposedAnchor proposedAnchor: MarkupAdornment.Anchor) -> MarkupAdornment.Anchor?
    func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, didUpdateAdornmentWithID id: UUID, toAnchor anchor: MarkupAdornment.Anchor)
  }

  public let supportedFeatureSet: FeatureSet
  public weak var delegate: (any Delegate)?
  /// The content of the page. Setting it is no step of undo, and the delegate isn't told.
  public var markup: PaperMarkup? { didSet { if !changing { endEditing(); let kept = selection.filter { markup?.subelements[$0] != nil }; if kept != selection { selection = kept } }; refresh(resized: oldValue?.bounds != markup?.bounds) } }
  public var contentView: UIView? { didSet { guard oldValue !== contentView else { return }; oldValue?.removeFromSuperview(); if let contentView { board.insertSubview(contentView, at: 0) }; refresh(resized: true) } }
  public var isEditable = true { didSet { if !isEditable { endEditing(); selection = [] }; mode() } }
  public var drawingTool: any PKTool = PKInkingTool(.pen) { didSet { mode() } }
  public var isRulerActive = false
  public var directTouchMode = TouchMode.selection { didSet { mode() } }
  public var directTouchAutomaticallyDraws = true { didSet { mode() } }
  public var indirectPointerTouchMode = TouchMode.selection
  public var selection: Set<MarkupOrderedSet.ElementID> = [] { didSet { guard selection != oldValue else { return }; menu?.dismissMenu(); live.setNeedsDisplay(); delegate?.paperMarkupViewControllerDidChangeSelection(self) } }
  /// The selected elements as a paper of their own. Setting it replaces them.
  public var selectedMarkup: PaperMarkup {
    get { var out = PaperMarkup(bounds: markup?.bounds ?? .zero); for one in markup?.subelements.all ?? [] where selection.contains(one.elementID) { out.subelements.append(one) }; return out }
    set {
      let new = newValue.subelements; change { paper in paper.subelements.removeAll { selection.contains($0.elementID) && !new.contains($0) }; for one in new.all { paper.subelements.updateOrAppend(one) } }; selection = Set(new.ids)
    }
  }
  public var adornments: [MarkupAdornment] = [] { didSet { pin() } }
  public private(set) lazy var scrollConfiguration = ScrollConfiguration(scroll)
  public var zoomRange: ClosedRange<CGFloat> = 1...1 { didSet { scroll.minimumZoomScale = zoomRange.lowerBound; scroll.maximumZoomScale = zoomRange.upperBound; if !zoomRange.contains(scroll.zoomScale) { scroll.setZoomScale(min(max(scroll.zoomScale, zoomRange.lowerBound), zoomRange.upperBound), animated: false); center() } } }
  public var showsVerticalScrollIndicator: Bool { get { scrollConfiguration.visibleScrollIndicators.contains(.vertical) } set { if newValue { scrollConfiguration.visibleScrollIndicators.insert(.vertical) } else { scrollConfiguration.visibleScrollIndicators.remove(.vertical) } } }
  public var showsHorizontalScrollIndicator: Bool { get { scrollConfiguration.visibleScrollIndicators.contains(.horizontal) } set { if newValue { scrollConfiguration.visibleScrollIndicators.insert(.horizontal) } else { scrollConfiguration.visibleScrollIndicators.remove(.horizontal) } } }

  let scroll = Scroll(), board = UIView()
  private let paper = Sheet(), live = Sheet(), hand = Hand()
  private var changing = false, pins: [UUID: Pin] = [:], own = UndoManager(), menu: UIEditMenuInteraction?
  private weak var picker: PKToolPicker?

  public init(markup: PaperMarkup? = nil, supportedFeatureSet: FeatureSet) { self.supportedFeatureSet = supportedFeatureSet; self.markup = markup; super.init(nibName: nil, bundle: nil) }
  public required init?(coder: NSCoder) { supportedFeatureSet = .latest; super.init(coder: coder) }
  open override var undoManager: UndoManager? { super.undoManager ?? own }
  open override var canBecomeFirstResponder: Bool { true }

  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemBackground
    scroll.frame = view.bounds; scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]; scroll.delegate = self; scroll.minimumZoomScale = zoomRange.lowerBound; scroll.maximumZoomScale = zoomRange.upperBound; view.addSubview(scroll); scroll.addSubview(board)
    for one in [paper, live] { one.isOpaque = false; one.backgroundColor = .clear; one.isUserInteractionEnabled = false; board.addSubview(one) }
    paper.paint = { [unowned self] context, _ in markup?.paint(context, in: paper.frame, dark: dark, without: editor?.id) }; live.paint = { [unowned self] context, _ in overlay(context) }; paper.isAccessibilityElement = false
    hand.page = self; hand.delaysTouchesBegan = false; hand.cancelsTouchesInView = false; scroll.addGestureRecognizer(hand)
    let menu = UIEditMenuInteraction(delegate: self); board.addInteraction(menu); self.menu = menu
    if let contentView { board.insertSubview(contentView, at: 0) }; mode(); refresh(resized: true); pin()
    scroll.resized = { [unowned self] in center(); scrollConfiguration.follow(); moved() }
  }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); paper.setNeedsDisplay(); live.setNeedsDisplay() }
  open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); PKToolPicker._refresh(); mode() }
  private var dark: Bool { traitCollection.userInterfaceStyle == .dark }

  // MARK: What shows

  private func refresh(resized: Bool) {
    guard isViewLoaded else { return }
    if resized {
      let box = markup?.bounds ?? .zero, zoom = scroll.zoomScale; scroll.zoomScale = 1; board.bounds = box; scroll.contentSize = box.size; for one in [paper, live] { one.frame = box }; contentView?.frame = box; if zoom != 1 { scroll.zoomScale = zoom }; center()
    }
    paper.setNeedsDisplay(); live.setNeedsDisplay()
    paper.accessibilityElements = (markup?.subelements.all ?? []).compactMap { one in
      let words: String; switch one { case let s as ShapeMarkup: words = s.attributedText.characters.isEmpty ? s.shape.configurationType.title : String(s.attributedText.characters); case let i as ImageMarkup: words = i.accessibilityDescription ?? "Image"; case let l as LinkMarkup: words = l.url.absoluteString; case is LoupeMarkup: words = "Magnifier"; default: return nil }
      let new = UIAccessibilityElement(accessibilityContainer: paper); new.accessibilityLabel = words; new.accessibilityFrameInContainerSpace = paper.convert(one.outline, from: board); if one is LinkMarkup { new.accessibilityTraits = .link }; return new
    }
  }
  /// A paper that is smaller than the page sits in its middle
  private func center() {
    let size = CGSize(width: board.bounds.width * scroll.zoomScale, height: board.bounds.height * scroll.zoomScale), inset = scroll.adjustedContentInset, room = CGSize(width: scroll.bounds.width - inset.left - inset.right, height: scroll.bounds.height - inset.top - inset.bottom)
    board.center = CGPoint(x: max(size.width, room.width) / 2, y: max(size.height, room.height) / 2)
    if size.width > room.width { board.center.x = size.width / 2 }; if size.height > room.height { board.center.y = size.height / 2 }
  }
  private var last = CGRect.null
  private func moved() { let now = contentVisibleFrame; guard now != last else { return }; last = now; delegate?.paperMarkupViewControllerDidChangeContentVisibleFrame(self) }
  /// The part of the paper that can be seen, in the paper's coordinates
  public var contentVisibleFrame: CGRect {
    get { guard isViewLoaded else { return markup?.bounds ?? .zero }; return board.convert(scroll.bounds.inset(by: scroll.adjustedContentInset), from: scroll) }
    set { guard newValue.width > 0, newValue.height > 0 else { return }; loadViewIfNeeded(); show(newValue, animated: false) }
  }
  public func setContentVisibleFrame(_ rect: CGRect, animated: Bool) { guard rect.width > 0, rect.height > 0, !contentVisibleFrame.contains(rect) else { return }; loadViewIfNeeded(); show(rect, animated: animated) }
  private func show(_ rect: CGRect, animated: Bool) {
    let inset = scroll.adjustedContentInset, room = CGSize(width: scroll.bounds.width - inset.left - inset.right, height: scroll.bounds.height - inset.top - inset.bottom); guard room.width > 0, room.height > 0 else { return }
    let zoom = min(max(min(room.width / rect.width, room.height / rect.height), zoomRange.lowerBound), zoomRange.upperBound)
    let work = { [self] in
      scroll.zoomScale = zoom; center(); let box = scroll.convert(rect, from: board), most = CGPoint(x: max(scroll.contentSize.width - room.width, 0), y: max(scroll.contentSize.height - room.height, 0))
      let x = rect.width * zoom <= room.width ? box.midX - room.width / 2 : box.minX, y = rect.height * zoom <= room.height ? box.midY - room.height / 2 : box.minY; scroll.contentOffset = CGPoint(x: min(max(x, 0), most.x) - inset.left, y: min(max(y, 0), most.y) - inset.top)
    }
    if animated { UIView.animate(withDuration: 0.3, animations: work) { [weak self] _ in self?.sharpen() } } else { work(); sharpen() }; moved()
  }
  /// Draws as fine as the zoom shows it
  private func sharpen() { let scale = (view.window?.screen.scale ?? traitCollection.displayScale) * min(max(scroll.zoomScale, 1), 4); for one in [paper, live] where one.contentScaleFactor != scale { one.contentScaleFactor = scale; one.setNeedsDisplay() }; placePins() }

  // MARK: Changing

  /// Changes the paper as a person does: with undo, and the delegate hears of it
  func change(_ work: (inout PaperMarkup) -> Void) {
    let old = markup; var new = markup ?? PaperMarkup(bounds: CGRect(origin: .zero, size: view.bounds.size)); work(&new); if let old, old.sameContents(as: new) { return }; put(new, undoes: old)
  }
  private func put(_ new: PaperMarkup?, undoes old: PaperMarkup?) {
    undoManager?.registerUndo(withTarget: self) { page in MainActor.assumeIsolated { page.endEditing(); page.put(old, undoes: page.markup) } }
    changing = true; markup = new; changing = false; let kept = selection.filter { new?.subelements[$0] != nil }; if kept != selection { selection = kept }; delegate?.paperMarkupViewControllerDidChangeMarkup(self); PKToolPicker._refresh()
  }
  public func suggestedFrameForInserting(contentInFrame frame: CGRect) -> CGRect {
    var seen = contentVisibleFrame; if let bounds = markup?.bounds, !bounds.isEmpty { let both = seen.intersection(bounds); if !both.isNull, !both.isEmpty { seen = both } }; guard seen.width > 0, seen.height > 0 else { return frame }
    let fit = min(1, seen.width * 0.9 / max(frame.width, 1), seen.height * 0.9 / max(frame.height, 1)), size = CGSize(width: frame.width * fit, height: frame.height * fit); var box = CGRect(x: seen.midX - size.width / 2, y: seen.midY - size.height / 2, width: size.width, height: size.height)
    // A little lower to the right of one that is there already
    let taken = (markup?.subelements.all ?? []).map(\.frame); var tries = 0; while tries < 40, taken.contains(where: { abs($0.minX - box.minX) < 1 && abs($0.minY - box.minY) < 1 }) { box = box.offsetBy(dx: 16, dy: 16); tries += 1 }; return box
  }
  fileprivate func insert(_ size: CGSize, _ make: (CGRect) -> any Markup) {
    guard isEditable else { return }; let new = make(suggestedFrameForInserting(contentInFrame: CGRect(origin: .zero, size: size))); change { $0.subelements.append(new) }; selection = [new.elementID]
  }

  // MARK: Fingers

  var draws: Bool { isEditable && (directTouchMode == .drawing || directTouchAutomaticallyDraws && (picker?.isVisible ?? false || pencilKitResponderState.activeToolPicker?.isVisible ?? false)) }
  private func mode() { guard isViewLoaded else { return }; scroll.panGestureRecognizer.minimumNumberOfTouches = draws ? 2 : 1 }
  private enum Job { case draw(PKInkingTool, [PKStrokePoint], Date), erase(PKEraserTool), loop([CGPoint]), move, grip(Grip), turn }
  private struct Grip { var x: CGFloat, y: CGFloat }
  private var job: Job?, began = CGPoint.zero, spot = CGPoint.zero, went = false, draft: PaperMarkup?, before: [any Markup] = []
  private var near: CGFloat { 10 / max(scroll.zoomScale, 0.1) }
  private var picked: [any Markup] { (draft ?? markup)?.subelements.all.filter { selection.contains($0.elementID) } ?? [] }
  private func may(_ what: PaperKit.MarkupInteractions) -> Bool { isEditable && !picked.isEmpty && picked.allSatisfy { $0.allowedInteractions.contains(what) } }
  /// The box around what is selected, and its turn when that is one element
  private func around(_ all: [any Markup]) -> (box: CGRect, turn: CGFloat) { if all.count == 1 { ((all[0] as? ShapeMarkup)?.fitted ?? all[0].frame, all[0].rotation) } else { (all.reduce(CGRect.null) { $0.union($1.outline) }, 0) } }
  private func grips(_ all: [any Markup]) -> [(Grip, CGPoint)] {
    guard !all.isEmpty else { return [] }; if all.count == 1, let one = all[0] as? ShapeMarkup, case .line(let line) = one.shape { return [(Grip(x: 0, y: 0), line.start), (Grip(x: 1, y: 1), line.end)].map { ($0.0, one.turned(CGPoint(x: one.frame.minX + $0.1.x * one.frame.width, y: one.frame.minY + $0.1.y * one.frame.height))) } }
    let (box, turn) = around(all), spots: [(CGFloat, CGFloat)] = all.count == 1 && !(all[0] is PKStroke) ? [(0, 0), (0.5, 0), (1, 0), (1, 0.5), (1, 1), (0.5, 1), (0, 1), (0, 0.5)] : [(0, 0), (1, 0), (1, 1), (0, 1)]
    return spots.map { (Grip(x: $0.0, y: $0.1), Self.turn(CGPoint(x: box.minX + $0.0 * box.width, y: box.minY + $0.1 * box.height), box, turn)) }
  }
  private static func turn(_ p: CGPoint, _ box: CGRect, _ by: CGFloat) -> CGPoint { by == 0 ? p : p.applying(CGAffineTransform(translationX: box.midX, y: box.midY).rotated(by: by).translatedBy(x: -box.midX, y: -box.midY)) }
  /// Where the round handle for turning is
  private func knob(_ all: [any Markup]) -> CGPoint? { guard all.count == 1, !(all[0] is PKStroke), (all[0] as? ShapeMarkup)?.shape.supportsLineMarkers != true, may(.rotate) else { return nil }; let (box, turn) = around(all); return Self.turn(CGPoint(x: box.midX, y: box.minY - near * 2.6), box, turn) }

  /// Whether the finger does something here. If not, it scrolls or taps.
  fileprivate func begin(_ touch: UITouch) -> Bool {
    guard isEditable else { return false }; let p = touch.location(in: board), all = picked; began = p; spot = p; went = false; job = nil; before = all
    if let editor { if editor.frame.insetBy(dx: -near, dy: -near).contains(p) { return false }; endEditing() }
    let (box, turned) = around(all), inside = !all.isEmpty && box.contains(Self.turn(p, box, -turned)), reach = inside && !(all.count == 1 && grips(all).count == 2) ? min(near * 1.8, max(box.width, 1) * 0.3, max(box.height, 1) * 0.3) : near * 1.8  // a small box can still be taken in its middle
    if let knob = knob(all), !inside || box.height > near * 4, hypot(knob.x - p.x, knob.y - p.y) < near * 1.8 { job = .turn } else if may(.resize), let grip = grips(all).filter({ hypot($0.1.x - p.x, $0.1.y - p.y) < reach }).min(by: { hypot($0.1.x - p.x, $0.1.y - p.y) < hypot($1.1.x - p.x, $1.1.y - p.y) }) { job = .grip(grip.0) }
    else if may(.move), all.contains(where: { $0.outline.insetBy(dx: -near, dy: -near).contains(p) }) { job = .move }
    if job != nil { draft = markup; return true }
    let pen = touch.type == .pencil || (touch.type == .indirectPointer ? indirectPointerTouchMode == .drawing : draws); guard pen else { return false }; if !selection.isEmpty { selection = [] }
    switch drawingTool {
    case let tool as PKInkingTool where supportedFeatureSet.contains(.drawing): let now = Date(); job = .draw(tool, tool._point(at: p, time: 0, after: nil).map { [$0] } ?? [], now); delegate?.paperMarkupViewControllerDidBeginDrawing(self)
    case let tool as PKEraserTool: job = .erase(tool); draft = markup; rub(p, tool)
    case is PKLassoTool: job = .loop([p])
    default: return false
    }
    live.setNeedsDisplay(); return true
  }
  fileprivate func move(_ touch: UITouch) {
    let p = touch.location(in: board); defer { spot = p }; if hypot(p.x - began.x, p.y - began.y) * scroll.zoomScale > 4 { went = true }
    switch job {
    case .draw(let tool, let points, let born): if let new = tool._point(at: p, time: Date().timeIntervalSince(born), after: points.last) { job = .draw(tool, points + [new], born); live.setNeedsDisplay() }
    case .erase(let tool): let steps = max(1, Int(hypot(p.x - spot.x, p.y - spot.y) / 4)); for i in 1...steps { let part = CGFloat(i) / CGFloat(steps); rub(CGPoint(x: spot.x + (p.x - spot.x) * part, y: spot.y + (p.y - spot.y) * part), tool) }
    case .loop(let points): job = .loop(points + [p]); live.setNeedsDisplay()
    case .move: if went { edit { one in one.applyTransform(CGAffineTransform(translationX: p.x - began.x, y: p.y - began.y)) } }
    case .turn: if went, let one = before.first { let c = one.center; var by = atan2(p.y - c.y, p.x - c.x) + .pi / 2; let quarter = (by / (.pi / 4)).rounded() * .pi / 4; if abs(by - quarter) < 0.05 { by = quarter }; edit { $0.rotation = by } }
    case .grip(let grip): if went { stretch(grip, p) }
    case nil: break
    }
  }
  private func edit(_ work: (inout any Markup) -> Void) { guard draft != nil else { return }; for var one in before { work(&one); draft?.subelements.updateOrAppend(one) }; shownDraft() }
  private func shownDraft() { paper.setNeedsDisplay(); live.setNeedsDisplay(); paper.paint = { [unowned self] context, _ in (draft ?? markup)?.paint(context, in: paper.frame, dark: dark, without: editor?.id) } }
  private func stretch(_ grip: Grip, _ p: CGPoint) {
    if before.count == 1, var one = before[0] as? ShapeMarkup, case .line(let line) = one.shape {
      // The ends of a line move alone
      func at(_ q: CGPoint) -> CGPoint { one.turned(CGPoint(x: one.frame.minX + q.x * one.frame.width, y: one.frame.minY + q.y * one.frame.height)) }; let a = grip.x == 0 ? p : at(line.start), b = grip.x == 1 ? p : at(line.end), box = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y)), c = line.control
      func unit(_ q: CGPoint) -> CGPoint { CGPoint(x: box.width == 0 ? 0 : (q.x - box.minX) / box.width, y: box.height == 0 ? 0 : (q.y - box.minY) / box.height) }; one.frame = box; one.rotation = 0; one.shape = .line(start: unit(a), control: c, end: unit(b)); draft?.subelements.updateOrAppend(one); shownDraft(); return
    }
    let (box, turn) = around(before), least = 12 / max(scroll.zoomScale, 0.1), q = Self.turn(p, box, -turn); var new = box
    if grip.x == 0 { new.origin.x = min(q.x, box.maxX - least); new.size.width = box.maxX - new.minX } else if grip.x == 1 { new.size.width = max(q.x - box.minX, least) }
    if grip.y == 0 { new.origin.y = min(q.y, box.maxY - least); new.size.height = box.maxY - new.minY } else if grip.y == 1 { new.size.height = max(q.y - box.minY, least) }
    // Pictures, loupes, strokes and groups keep their proportions at the corners
    if grip.x != 0.5, grip.y != 0.5, before.count > 1 || !(before[0] is ShapeMarkup), box.width > 0, box.height > 0 { let by = max(new.width / box.width, new.height / box.height); new.size = CGSize(width: box.width * by, height: box.height * by); if grip.x == 0 { new.origin.x = box.maxX - new.width }; if grip.y == 0 { new.origin.y = box.maxY - new.height } }
    if before.count == 1, !(before[0] is PKStroke) {
      // The corner on the other side stays where it is, also when the element is turned
      let still = CGPoint(x: grip.x == 0 ? 1 : grip.x == 1 ? 0 : 0.5, y: grip.y == 0 ? 1 : grip.y == 1 ? 0 : 0.5), old = Self.turn(CGPoint(x: box.minX + still.x * box.width, y: box.minY + still.y * box.height), box, turn), now = Self.turn(CGPoint(x: new.minX + still.x * new.width, y: new.minY + still.y * new.height), new, turn)
      edit { $0.frame = new.offsetBy(dx: old.x - now.x, dy: old.y - now.y) }
    } else if box.width > 0, box.height > 0 { edit { $0.applyTransform(CGAffineTransform(translationX: new.minX, y: new.minY).scaledBy(x: new.width / box.width, y: new.height / box.height).translatedBy(x: -box.minX, y: -box.minY)) } }
  }
  private func rub(_ p: CGPoint, _ tool: PKEraserTool) {
    guard draft != nil else { return }; var out: [any Markup] = [], changed = false; let wide = (tool.eraserType == .fixedWidthBitmap ? tool.width / scroll.zoomScale : tool.width) / 2
    for one in draft!.subelements.all {
      guard let stroke = one as? PKStroke, stroke._touches(p, tool.eraserType == .vector ? 5 / scroll.zoomScale : wide) else { out.append(one); continue }; changed = true; if tool.eraserType != .vector { var left = PKDrawing(strokes: [stroke]); left._erase(p, wide); out += left.strokes.map { var s = $0; s.id = UUID(); return s } }
    }
    if changed { draft!.subelements.all = out; shownDraft() }
  }
  fileprivate func end(cancelled: Bool) {
    let done = job, new = draft; job = nil; draft = nil; defer { paper.setNeedsDisplay(); live.setNeedsDisplay() }; guard !cancelled else { return }
    switch done {
    case .draw(let tool, let points, let born): change { paper in paper.subelements.append(PKStroke(ink: tool.ink, path: PKStrokePath(controlPoints: points, creationDate: born))) }
    case .loop(let points):
      guard points.count > 2 else { return }; let area = CGMutablePath(); area.addLines(between: points); area.closeSubpath()
      selection = Set((markup?.subelements.all ?? []).filter { one in guard one.allowedInteractions.contains(.select) else { return false }; if let stroke = one as? PKStroke { let all = stroke.path.interpolatedPoints(by: .distance(6)).map { $0.location.applying(stroke.transform) }; return all.filter { area.contains($0) }.count * 2 > all.count }; return area.contains(one.center) }.map(\.elementID))
    case .erase: if let new { change { $0 = new } }
    case .move, .grip, .turn: if went, let new { change { $0 = new } } else { tapped(spot) }
    case nil: break
    }
  }
  private var tap: (at: CGPoint, time: TimeInterval) = (.zero, 0)
  /// A tap selects, another one on the same element shows what can be done, and two quick ones write in a shape
  fileprivate func tapped(_ p: CGPoint) {
    let now = ProcessInfo.processInfo.systemUptime, twice = now - tap.time < 0.4 && hypot(p.x - tap.at.x, p.y - tap.at.y) < near * 2; tap = (p, twice ? 0 : now); let one = markup?.element(at: p, near: near, loose: twice) ?? markup?.element(at: p, near: near, loose: true).flatMap { selection.contains($0.elementID) ? $0 : nil }
    guard isEditable else { if let link = one as? LinkMarkup { UIApplication.shared.open(link.url) }; return }
    if !isFirstResponder, editor == nil { becomeFirstResponder() }
    guard let one, one.allowedInteractions.contains(.select) else { selection = []; return }; let id = one.elementID
    if twice, let shape = one as? ShapeMarkup, !shape.shape.supportsLineMarkers, supportedFeatureSet.contains(.text), shape.allowedInteractions.contains(.style) { write(shape) } else if selection.contains(id) { showMenu() } else { selection = [id] }
  }

  // MARK: Handles, strokes in progress

  private func overlay(_ context: CGContext) {
    let fine = 1 / max(scroll.zoomScale, 0.1), blue = UIColor.systemBlue.cgColor
    switch job {
    case .draw(let tool, let points, let born): PKDrawing(strokes: [PKStroke(ink: tool.ink, path: PKStrokePath(controlPoints: points, creationDate: born), transform: .identity, mask: nil, randomSeed: 1)])._paint(context, in: .infinite, dark: dark)
    case .loop(let points): context.setStrokeColor(blue); context.setLineWidth(1.5 * fine); context.setLineDash(phase: 0, lengths: [6 * fine, 4 * fine]); context.addLines(between: points); context.strokePath()
    default: break
    }
    let all = picked; guard !all.isEmpty, editor == nil else { return }; let (box, turn) = around(all), corners = [CGPoint(x: box.minX, y: box.minY), CGPoint(x: box.maxX, y: box.minY), CGPoint(x: box.maxX, y: box.maxY), CGPoint(x: box.minX, y: box.maxY)].map { Self.turn($0, box, turn) }, isLine = all.count == 1 && (all[0] as? ShapeMarkup)?.shape.supportsLineMarkers == true
    context.setStrokeColor(blue); context.setLineWidth(1.5 * fine); if !isLine { context.addLines(between: corners + [corners[0]]); context.strokePath() }; func dot(_ p: CGPoint, _ r: CGFloat, _ fill: CGColor) { let box = CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r); context.setFillColor(fill); context.fillEllipse(in: box); context.strokeEllipse(in: box) }
    if let knob = knob(all) { let top = Self.turn(CGPoint(x: box.midX, y: box.minY), box, turn); context.move(to: top); context.addLine(to: knob); context.strokePath(); dot(knob, 5 * fine, UIColor.systemGreen.cgColor) }; if may(.resize) { for (_, p) in grips(all) { dot(p, 5 * fine, UIColor.white.cgColor) } }
  }

  // MARK: Writing

  private final class Editor: UITextView { var id = MarkupOrderedSet.ElementID.stroke(UUID()) }
  private var editor: Editor?, wasFirst = false
  private func write(_ shape: ShapeMarkup) {
    endEditing(); wasFirst = isFirstResponder; let new = Editor(frame: shape.textFrame.insetBy(dx: -4, dy: 0)); new.id = shape.elementID; new.backgroundColor = .clear; new.textContainerInset = .zero; new.textContainer.lineFragmentPadding = 4; new.isScrollEnabled = false; new.delegate = self; new.font = .systemFont(ofSize: 17); new.textColor = dark ? .white : .black
    if !shape.attributedText.characters.isEmpty { new.attributedText = shape.text(dark: dark) }; new.transform = CGAffineTransform(rotationAngle: shape.rotation); board.addSubview(new); editor = new; selection = [shape.elementID]; paper.setNeedsDisplay(); live.setNeedsDisplay(); new.becomeFirstResponder(); new.selectAll(nil); fitEditor()
  }
  private func fitEditor() { guard let editor, editor.transform == .identity else { return }; let high = editor.sizeThatFits(CGSize(width: editor.frame.width, height: 100_000)).height; if high > editor.frame.height { editor.frame.size.height = high } }
  private func endEditing() {
    guard let old = editor else { return }; editor = nil; old.delegate = nil; let text = NSMutableAttributedString(attributedString: old.attributedText ?? NSAttributedString()), plain = dark ? UIColor.white : .black, usual = UIFont.systemFont(ofSize: 17)
    // What the paper adds by itself isn't saved, so that dark and light go on working
    text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { a, range, _ in if let c = a[.foregroundColor] as? UIColor, c == plain { text.removeAttribute(.foregroundColor, range: range) }; if let f = a[.font] as? UIFont, f == usual { text.removeAttribute(.font, range: range) } }
    if old.isFirstResponder { old.resignFirstResponder() }; old.removeFromSuperview()
    change { paper in if var shape = paper.subelements[old.id] as? ShapeMarkup { shape.attributedText = (try? AttributedString(text, including: \.uiKit)) ?? AttributedString(text.string); if shape.attributedText.characters.isEmpty, shape.fillColor == nil, shape.strokeColor == nil { paper.subelements.removeElement(for: old.id) } else { paper.subelements[old.id] = shape } } }
    paper.setNeedsDisplay(); live.setNeedsDisplay(); if wasFirst { becomeFirstResponder() }
  }

  // MARK: Menu and keyboard commands

  private func showMenu() { guard let menu, !selection.isEmpty else { return }; let box = picked.reduce(CGRect.null) { $0.union($1.outline) }; menu.presentEditMenu(with: UIEditMenuConfiguration(identifier: nil, sourcePoint: CGPoint(x: box.midX, y: box.minY))) }
  fileprivate func actions() -> UIMenu {
    var all: [UIMenuElement] = []; let picked = picked; func add(_ title: String, _ style: UIMenuElement.Attributes = [], _ work: @escaping (PaperMarkupViewController) -> Void) { all.append(UIAction(title: title, attributes: style) { [weak self] _ in if let self { work(self) } }) }
    if picked.count == 1, let shape = picked[0] as? ShapeMarkup, !shape.shape.supportsLineMarkers, supportedFeatureSet.contains(.text), may(.style) { add("Edit Text") { $0.write(shape) } }
    if may(.delete) { add("Cut") { $0.cut(nil) } }; add("Copy") { $0.copy(nil) }; if may(.delete) { add("Delete", .destructive) { $0.delete(nil) } }; add("Duplicate") { $0.duplicate(nil) }
    if may(.style), picked.contains(where: { $0 is ShapeMarkup }) { if supportedFeatureSet.contains(.shapeFills), picked.contains(where: { ($0 as? ShapeMarkup)?.shape.supportsLineMarkers == false }) { add("Fill Color") { $0.tint(\.fillColor) } }; if supportedFeatureSet.contains(.shapeStrokes) { add("Line Color") { $0.tint(\.strokeColor) } } }
    if (markup?.subelements.count ?? 0) > picked.count, may(.move) { add("Bring to Front") { $0.restack(front: true) }; add("Send to Back") { $0.restack(front: false) } }
    return UIMenu(title: "", children: all)
  }
  private func restack(front: Bool) { let ids = selection; change { paper in let mine = paper.subelements.all.filter { ids.contains($0.elementID) }, rest = paper.subelements.all.filter { !ids.contains($0.elementID) }; paper.subelements.all = front ? rest + mine : mine + rest } }
  private var tinting: WritableKeyPath<ShapeMarkup, CGColor?>?
  private func tint(_ what: WritableKeyPath<ShapeMarkup, CGColor?>) {
    tinting = what; let wheel = UIColorPickerViewController(); wheel.delegate = self; wheel.supportsAlpha = supportedFeatureSet.contains(.shapeOpacity); if let now = picked.lazy.compactMap({ $0 as? ShapeMarkup }).first?[keyPath: what] { wheel.selectedColor = UIColor(cgColor: now) }; present(wheel, animated: true)
  }
  static let kind = "dev.tapsim.paper"
  open override func copy(_ sender: Any?) { let held = selectedMarkup; if held.subelements.count > 0, let data = try? held.encoded() { UIPasteboard.general.setData(data, forPasteboardType: Self.kind) } }
  open override func cut(_ sender: Any?) { copy(sender); delete(sender) }
  open override func delete(_ sender: Any?) { guard may(.delete) else { return }; let ids = selection; change { paper in paper.subelements.removeAll { one in ids.contains(one.elementID) } } }
  open override func paste(_ sender: Any?) {
    guard isEditable else { return }; let board = UIPasteboard.general
    if let data = board.data(forPasteboardType: Self.kind), let held = try? PaperMarkup(dataRepresentation: data) { add(held) } else if let data = board.data(forPasteboardType: PKAppleDrawingTypeIdentifier as String), let drawing = try? PKDrawing(data: data) { var held = PaperMarkup(bounds: .zero); held.append(contentsOf: drawing); add(held) }
    else if let image = board.image, supportedFeatureSet.contains(.images) { if let new = ImageMarkup(image: image, frame: suggestedFrameForInserting(contentInFrame: CGRect(origin: .zero, size: image.size))) { insert(image.size) { _ in new } } } else if let text = board.string, !text.isEmpty, supportedFeatureSet.contains(.text) { insert(CGSize(width: 200, height: 40)) { ShapeMarkup(shape: .rectangle, frame: $0, attributedText: AttributedString(text), autoresizing: .flexibleHeight) } }
  }
  private func add(_ held: PaperMarkup) { var held = held; held.removeContentUnsupported(by: supportedFeatureSet); held.subelements.all = held.subelements.all.map { var one = $0.renewed; one.applyTransform(CGAffineTransform(translationX: 20, y: 20)); return one }; change { $0.append(contentsOf: held) }; selection = Set(held.subelements.ids) }
  open override func duplicate(_ sender: Any?) { guard isEditable else { return }; let held = selectedMarkup; if held.subelements.count > 0 { add(held) } }
  open override func selectAll(_ sender: Any?) { selection = Set((markup?.subelements.all ?? []).filter { $0.allowedInteractions.contains(.select) }.map(\.elementID)) }

  // MARK: Pins

  private func pin() {
    guard isViewLoaded else { return }; let ids = Set(adornments.map(\.id)); for (id, old) in pins where !ids.contains(id) { old.removeFromSuperview(); pins[id] = nil }
    for one in adornments { let view = pins[one.id] ?? Pin(); if pins[one.id] == nil { pins[one.id] = view; view.page = self; board.addSubview(view) }; if view.adornment?.imageConfiguration != one.imageConfiguration { view.image = one.imageConfiguration.image }; view.adornment = one }; placePins()
  }
  private func placePins() { for view in pins.values { view.place(scroll.zoomScale) } }
  public func adornmentFrame(for id: UUID) -> CGRect? { loadViewIfNeeded(); return pins[id].map { view.convert($0.bounds, from: $0) } }
  fileprivate func dragged(_ id: UUID, to point: CGPoint, ended: Bool) {
    guard let i = adornments.firstIndex(where: { $0.id == id }) else { return }; var goal = point; if let box = markup?.bounds, !box.isEmpty { goal = CGPoint(x: min(max(point.x, box.minX), box.maxX), y: min(max(point.y, box.minY), box.maxY)) }
    if let anchor = delegate == nil ? .canvas(location: goal) : delegate!.paperMarkupViewController(self, willUpdateAdornmentWithID: id, toProposedAnchor: .canvas(location: goal)) { adornments[i].anchor = anchor }; if ended { delegate?.paperMarkupViewController(self, didUpdateAdornmentWithID: id, toAnchor: adornments[i].anchor) }
  }
  fileprivate func pressed(_ id: UUID) { delegate?.paperMarkupViewController(self, didTapAdornmentWithID: id) }
}
extension PaperMarkupViewController.Delegate {
  public func paperMarkupViewControllerDidChangeMarkup(_ paperMarkupViewController: PaperMarkupViewController) {}
  public func paperMarkupViewControllerDidChangeSelection(_ paperMarkupViewController: PaperMarkupViewController) {}
  public func paperMarkupViewControllerDidBeginDrawing(_ paperMarkupViewController: PaperMarkupViewController) {}
  public func paperMarkupViewControllerDidChangeContentVisibleFrame(_ paperMarkupViewController: PaperMarkupViewController) {}
  public func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, didTapAdornmentWithID id: UUID) {}
  public func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, willUpdateAdornmentWithID id: UUID, toProposedAnchor proposedAnchor: MarkupAdornment.Anchor) -> MarkupAdornment.Anchor? { proposedAnchor }
  public func paperMarkupViewController(_ paperMarkupViewController: PaperMarkupViewController, didUpdateAdornmentWithID id: UUID, toAnchor anchor: MarkupAdornment.Anchor) {}
}

extension PaperMarkupViewController: UIScrollViewDelegate, UITextViewDelegate, UIEditMenuInteractionDelegate, UIColorPickerViewControllerDelegate {
  public func viewForZooming(in scrollView: UIScrollView) -> UIView? { board }
  public func scrollViewDidScroll(_ scrollView: UIScrollView) { moved() }
  public func scrollViewDidZoom(_ scrollView: UIScrollView) { center(); placePins(); live.setNeedsDisplay(); scrollConfiguration.follow(); moved() }
  public func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) { sharpen() }
  public func textViewDidChange(_ textView: UITextView) { fitEditor() }
  public func textViewDidEndEditing(_ textView: UITextView) { if textView === editor { endEditing() } }
  public func editMenuInteraction(_ interaction: UIEditMenuInteraction, menuFor configuration: UIEditMenuConfiguration, suggestedActions: [UIMenuElement]) -> UIMenu? { actions() }
  public func editMenuInteraction(_ interaction: UIEditMenuInteraction, targetRectFor configuration: UIEditMenuConfiguration) -> CGRect { picked.reduce(CGRect.null) { $0.union($1.outline) } }
  public func colorPickerViewController(_ viewController: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) { guard !continuously, let tinting else { return }; let ids = selection; change { paper in for id in ids { if var shape = paper.subelements[id] as? ShapeMarkup { shape[keyPath: tinting] = color.cgColor; paper.subelements[id] = shape } } } }
}
extension PaperMarkupViewController: PKToolPickerObserver {
  public func toolPickerSelectedToolDidChange(_ toolPicker: PKToolPicker) { picker = toolPicker; drawingTool = toolPicker.selectedTool }
  public func toolPickerIsRulerActiveDidChange(_ toolPicker: PKToolPicker) { isRulerActive = toolPicker.isRulerActive }
  public func toolPickerVisibilityDidChange(_ toolPicker: PKToolPicker) { picker = toolPicker; if toolPicker.isVisible { drawingTool = toolPicker.selectedTool }; mode() }
}
/// What the insert menu asks for
extension PaperMarkupViewController: MarkupEditViewController.Delegate {
  public func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewShape type: ShapeConfiguration.Shape) {
    if type == .line { self.markupEditViewController(markupEditViewController, insertNewLineWithStartMarker: false, endMarker: false); return }
    let fills = supportedFeatureSet.contains(.shapeFills) && !supportedFeatureSet.contains(.shapeStrokes); insert(type == .chatBubble || type == .arrowShape ? CGSize(width: 150, height: 110) : CGSize(width: 120, height: 120)) { ShapeMarkup(configuration: ShapeConfiguration(type: type, fillColor: fills ? CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1) : nil, strokeColor: fills ? nil : CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), lineWidth: 3), frame: $0) }
  }
  public func markupEditViewControllerInsertNewTextbox(_ markupEditViewController: MarkupEditViewController) { insert(CGSize(width: 120, height: 32)) { ShapeMarkup(shape: .rectangle, frame: $0, attributedText: AttributedString("Text"), autoresizing: [.flexibleHeight]) } }
  public func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewLineWithStartMarker lineStartMarker: Bool, endMarker lineEndMarker: Bool) { insert(CGSize(width: 140, height: 100)) { var new = ShapeMarkup(shape: .line(start: CGPoint(x: 0, y: 1), end: CGPoint(x: 1, y: 0)), frame: $0, strokeColor: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1), lineWidth: 3); new.startLineMarker = lineStartMarker ? .arrow : .none; new.endLineMarker = lineEndMarker ? .arrow : .none; return new } }
  public func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewContents toInsert: PaperMarkup) {
    guard isEditable, toInsert.subelements.count > 0 else { return }; var held = toInsert; held.subelements.all = held.subelements.all.map { markup?.subelements.contains($0) == true ? $0.renewed : $0 }; let box = held.contentsRenderFrame, goal = suggestedFrameForInserting(contentInFrame: box)
    if box.width > 0, box.height > 0 { held.transformContent(CGAffineTransform(translationX: goal.minX, y: goal.minY).scaledBy(x: goal.width / box.width, y: goal.height / box.height).translatedBy(x: -box.minX, y: -box.minY)) }; change { $0.append(contentsOf: held) }; selection = Set(held.subelements.ids)
  }
}

// MARK: Scrolling

extension PaperMarkupViewController {
  @Observable public final class ScrollConfiguration {
    public struct Axis: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let horizontal = Axis(rawValue: 1), vertical = Axis(rawValue: 2), both: Axis = [.horizontal, .vertical] }
    @ObservationIgnored private let scroll: UIScrollView
    @ObservationIgnored private var following = false
    public var visibleScrollIndicators = Axis.both { didSet { apply { $0.showsHorizontalScrollIndicator = self.visibleScrollIndicators.contains(.horizontal); $0.showsVerticalScrollIndicator = self.visibleScrollIndicators.contains(.vertical) } } }
    public var bounces = Axis.both { didSet { apply { $0.bouncesHorizontally = self.bounces.contains(.horizontal); $0.bouncesVertically = self.bounces.contains(.vertical) } } }
    public var alwaysBounces: Axis = [] { didSet { apply { $0.alwaysBounceHorizontal = self.alwaysBounces.contains(.horizontal); $0.alwaysBounceVertical = self.alwaysBounces.contains(.vertical) } } }
    public var bouncesZoom = true { didSet { apply { $0.bouncesZoom = self.bouncesZoom } } }
    public var contentInset = UIEdgeInsets.zero { didSet { apply { $0.contentInset = self.contentInset; self.adjustedContentInset = $0.adjustedContentInset } } }
    public private(set) var adjustedContentInset = UIEdgeInsets.zero
    public var contentInsetAdjustmentBehavior = UIScrollView.ContentInsetAdjustmentBehavior.automatic { didSet { apply { $0.contentInsetAdjustmentBehavior = self.contentInsetAdjustmentBehavior; self.adjustedContentInset = $0.adjustedContentInset } } }
    public var isScrollEnabled = true { didSet { apply { $0.isScrollEnabled = self.isScrollEnabled } } }
    public var isDirectionalLockEnabled = false { didSet { apply { $0.isDirectionalLockEnabled = self.isDirectionalLockEnabled } } }
    public var scrollsToTop = true { didSet { apply { $0.scrollsToTop = self.scrollsToTop } } }
    public var verticalScrollIndicatorInsets = UIEdgeInsets.zero { didSet { apply { $0.verticalScrollIndicatorInsets = self.verticalScrollIndicatorInsets } } }
    public var horizontalScrollIndicatorInsets = UIEdgeInsets.zero { didSet { apply { $0.horizontalScrollIndicatorInsets = self.horizontalScrollIndicatorInsets } } }
    public var zoomScale: CGFloat = 1 { didSet { if !following { apply { $0.zoomScale = self.zoomScale }; MainActor.assumeIsolated { follow() } } } }
    @MainActor init(_ scroll: UIScrollView) { self.scroll = scroll }
    private func apply(_ work: @MainActor (UIScrollView) -> Void) { nonisolated(unsafe) let scroll = scroll; withoutActuallyEscaping(work) { work in nonisolated(unsafe) let work = work; MainActor.assumeIsolated { work(scroll) } } }
    /// Takes what fingers and the safe area changed
    @MainActor func follow() { following = true; defer { following = false }; if zoomScale != scroll.zoomScale { zoomScale = scroll.zoomScale }; if adjustedContentInset != scroll.adjustedContentInset { adjustedContentInset = scroll.adjustedContentInset } }
  }
}

// MARK: Parts

final class Scroll: UIScrollView {
  var resized: (() -> Void)?; private var old: (CGSize, UIEdgeInsets) = (.zero, .zero)
  override func layoutSubviews() { super.layoutSubviews(); let now = (bounds.size, adjustedContentInset); if now != old { old = now; resized?() } }
}
private final class Sheet: UIView {
  var paint: ((CGContext, CGRect) -> Void)?
  override func draw(_ rect: CGRect) { guard let context = UIGraphicsGetCurrentContext() else { return }; context.translateBy(x: -frame.minX, y: -frame.minY); paint?(context, rect) }
}
/// One finger: takes the touch where there is something to draw, move or stretch, and leaves the rest to the page's scrolling
private final class Hand: UIGestureRecognizer {
  weak var page: PaperMarkupViewController?; private var finger: UITouch?, took = false, from = CGPoint.zero, moves = 0
  private func spot(_ touch: UITouch) -> CGPoint { touch.location(in: nil) }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    guard finger == nil, let first = touches.first, let page else { if took, moves < 6 { page?.end(cancelled: true); finger = nil; took = false; state = .cancelled } else if !took { state = .failed }; return }
    if first.view is Pin || first.view is UITextView { state = .failed; return }; finger = first; from = spot(first); moves = 0; took = page.begin(first); if took { state = .began }
  }
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { guard let finger, touches.contains(finger) else { return }; if took { moves += 1; page?.move(finger); state = .changed } else if hypot(spot(finger).x - from.x, spot(finger).y - from.y) > 10 { state = .failed } }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { guard let finger, touches.contains(finger), let page else { return }; if took { page.move(finger); page.end(cancelled: false); state = .ended } else { let at = finger.location(in: page.board); state = .failed; page.tapped(at) } }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { if took { page?.end(cancelled: true); state = .cancelled } else { state = .failed } }
  override func reset() { finger = nil; took = false; moves = 0 }
}
private final class Pin: UIImageView {
  weak var page: PaperMarkupViewController?; var adornment: MarkupAdornment?; private var grab = CGPoint.zero
  init() { super.init(frame: .zero); isUserInteractionEnabled = true; contentMode = .scaleAspectFit; isAccessibilityElement = true; accessibilityLabel = "Pin"; accessibilityTraits = .button; addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(press))); addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(drag(_:)))) }
  required init?(coder: NSCoder) { nil }
  func place(_ zoom: CGFloat) {
    guard let adornment, let page, let at = page.markup.flatMap({ adornment.anchor.location(in: $0) }) ?? adornment.anchor.location(in: PaperMarkup(bounds: .zero)) else { return }; let look = adornment.imageConfiguration, by = adornment.scalesWithZoom ? 1 : 1 / max(zoom, 0.01)
    transform = .identity; bounds = CGRect(origin: .zero, size: look.size); center = CGPoint(x: at.x - look.x * by, y: at.y - look.y * by); transform = CGAffineTransform(scaleX: by, y: by)
  }
  @objc func press() { if let adornment { page?.pressed(adornment.id) } }
  @objc func drag(_ pan: UIPanGestureRecognizer) {
    guard let adornment, adornment.dragRegion.moves, let page, page.isEditable else { return }; if pan.state == .began { grab = adornment.anchor.point }; guard [.began, .changed, .ended].contains(pan.state) else { return }
    let by = pan.translation(in: page.board); page.dragged(adornment.id, to: CGPoint(x: grab.x + by.x, y: grab.y + by.y), ended: pan.state == .ended)
  }
}
