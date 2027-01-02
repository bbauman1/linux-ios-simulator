import UIKit

@preconcurrency @MainActor public protocol PKCanvasViewDelegate: UIScrollViewDelegate {
  func canvasViewDrawingDidChange(_ canvasView: PKCanvasView)
  func canvasViewDidFinishRendering(_ canvasView: PKCanvasView)
  func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView)
  func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView)
  func canvasViewSelectionDidChange(_ canvasView: PKCanvasView)
}
extension PKCanvasViewDelegate {
  public func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {}
  public func canvasViewDidFinishRendering(_ canvasView: PKCanvasView) {}
  public func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {}
  public func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {}
  public func canvasViewSelectionDidChange(_ canvasView: PKCanvasView) {}
}
public enum PKCanvasViewDrawingPolicy: UInt, Sendable { case `default`, anyInput, pencilOnly }

/// One finger draws, two scroll. There is no Apple Pencil here, so `.pencilOnly` leaves only scrolling.
@preconcurrency @MainActor open class PKCanvasView: UIScrollView {
  #if SIM_OBJC_RUNTIME   // The scroll view's delegate takes a PKCanvasViewDelegate too.
  private var listener: (any PKCanvasViewDelegate)? { delegate as? any PKCanvasViewDelegate }
  #else
  private weak var listener: (any PKCanvasViewDelegate)?
  open var delegate: (any PKCanvasViewDelegate)? { get { listener } set { listener = newValue; super.delegate = newValue } }
  #endif
  open var tool: any PKTool = PKInkingTool(.pen) { didSet { if !(tool is PKLassoTool) { selection = [] } } }
  open var isRulerActive = false
  open var drawingPolicy = PKCanvasViewDrawingPolicy.default { didSet { adjust() } }
  open var allowsFingerDrawing: Bool { get { drawingPolicy != .pencilOnly } set { drawingPolicy = newValue ? .anyInput : .pencilOnly } }
  open var isDrawingEnabled = true { didSet { adjust() } }
  open var maximumSupportedContentVersion = PKContentVersion.latest
  open var selection: Set<UUID> = [] { didSet { if selection != oldValue { live.setNeedsDisplay(); listener?.canvasViewSelectionDidChange(self) } } }
  open var drawingGestureRecognizer: UIGestureRecognizer { pen }
  open var drawing = PKDrawing() { didSet { selection.formIntersection(drawing.strokes.map(\.id)); redraw(); listener?.canvasViewDrawingDidChange(self); DispatchQueue.main.async { [weak self] in guard let self else { return }; listener?.canvasViewDidFinishRendering(self) } } }

  private let paper = Paper(), live = Live()
  private var drawnScale: CGFloat = 1
  private lazy var pen: Pen = { let pen = Pen(target: nil, action: nil); pen.canvas = self; return pen }()
  public override init(frame: CGRect) { super.init(frame: frame); prepare() }
  public required init?(coder: NSCoder) { super.init(coder: coder); prepare() }
  private func prepare() { setValue(true, forKey: "simZoomsItself"); if backgroundColor == nil { backgroundColor = .systemBackground }; for view in [paper, live] { view.isOpaque = false; view.backgroundColor = .clear; view.isUserInteractionEnabled = false; view.contentMode = .redraw; view.canvas = self; addSubview(view) }; addGestureRecognizer(pen); adjust() }
  private func adjust() { let draws = isDrawingEnabled && drawingPolicy != .pencilOnly; pen.isEnabled = draws; panGestureRecognizer.minimumNumberOfTouches = draws ? 2 : 1 }
  /// The two views cover what shows
  open override func layoutSubviews() { super.layoutSubviews(); if paper.frame != bounds || drawnScale != scale { drawnScale = scale; paper.frame = bounds; live.frame = bounds; redraw() }; if subviews.last !== live { bringSubviewToFront(paper); bringSubviewToFront(live) } }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); redraw() }
  private func redraw() { paper.setNeedsDisplay(); live.setNeedsDisplay() }
  open override var canBecomeFirstResponder: Bool { true }
  open override func becomeFirstResponder() -> Bool { let done = super.becomeFirstResponder(); PKToolPicker.refresh(); return done }
  open override func resignFirstResponder() -> Bool { let done = super.resignFirstResponder(); PKToolPicker.refresh(); return done }
  /// A change that undo takes back
  func change(_ new: PKDrawing) { let old = drawing; undoManager?.registerUndo(withTarget: self) { $0.change(old) }; drawing = new; PKToolPicker.refresh() }

  // MARK: One touch

  fileprivate var points: [PKStrokePoint] = [], loop: [CGPoint] = [], shift = CGSize.zero
  private var born = Date(), rubbed: PKDrawing?, moving = false, last = CGPoint.zero
  private var scale: CGFloat { zoomScale > 0 ? zoomScale : 1 }
  fileprivate var stroke: PKStroke? { guard let tool = tool as? PKInkingTool, !points.isEmpty else { return nil }; return PKStroke(ink: tool.ink, path: PKStrokePath(controlPoints: points, creationDate: born), randomSeed: 0) }
  fileprivate var shown: PKDrawing { var now = rubbed ?? drawing; if shift != .zero { for i in now.strokes.indices where selection.contains(now.strokes[i].id) { now.strokes[i].transform = now.strokes[i].transform.concatenating(CGAffineTransform(translationX: shift.width, y: shift.height)) } }; return now }
  fileprivate func begin(_ touch: UITouch) {
    let at = spot(touch); born = Date(); last = at; points = []; loop = []; shift = .zero; rubbed = nil; moving = false; listener?.canvasViewDidBeginUsingTool(self)
    if tool is PKLassoTool { if !selection.isEmpty, box.contains(at) { moving = true } else { selection = []; loop = [at] } } else if tool is PKInkingTool { add(touch) } else if tool is PKEraserTool { rubbed = drawing; rub(at) } else { points = [] }
  }
  fileprivate func move(_ touch: UITouch) {
    let at = spot(touch); defer { last = at }
    if moving { shift.width += at.x - last.x; shift.height += at.y - last.y; redraw() } else if tool is PKLassoTool { loop.append(at); live.setNeedsDisplay() } else if tool is PKInkingTool { add(touch) }
    else if tool is PKEraserTool { let steps = max(1, Int(hypot(at.x - last.x, at.y - last.y) / 4)); for i in 1...steps { let part = CGFloat(i) / CGFloat(steps); rub(CGPoint(x: last.x + (at.x - last.x) * part, y: last.y + (at.y - last.y) * part)) } }
  }
  fileprivate func end(cancelled: Bool) {
    if !cancelled {
      if moving, shift != .zero { let new = shown; shift = .zero; change(new) }
      else if let rubbed, rubbed != drawing { self.rubbed = nil; change(rubbed) }
      else if let stroke { points = []; var new = drawing; var done = stroke; done.randomSeed = .random(in: 0 ... .max); new.strokes.append(done); change(new) }
      else if loop.count > 2 { let area = UIBezierPath(); area.move(to: loop[0]); loop.dropFirst().forEach(area.addLine); area.close(); selection = Set(drawing.strokes.filter { stroke in let all = stroke.path.interpolatedPoints(by: .distance(6)).map { $0.location.applying(stroke.transform) }; return all.filter(area.contains).count * 2 > all.count }.map(\.id)) }
    }
    points = []; loop = []; shift = .zero; rubbed = nil; moving = false; redraw(); listener?.canvasViewDidEndUsingTool(self)
  }
  private func spot(_ touch: UITouch) -> CGPoint { let at = touch.location(in: self); return CGPoint(x: at.x / scale, y: at.y / scale) }
  private func add(_ touch: UITouch) { if let tool = tool as? PKInkingTool, let new = tool._point(at: spot(touch), time: Date().timeIntervalSince(born), after: points.last) { points.append(new); live.setNeedsDisplay() } }
  private func rub(_ at: CGPoint) {
    guard let eraser = tool as? PKEraserTool, var now = rubbed else { return }
    if eraser.eraserType == .vector { let count = now.strokes.count; now.strokes.removeAll { $0.touches(at, 5) }; guard now.strokes.count != count else { return } } else { let wide = eraser.eraserType == .fixedWidthBitmap ? eraser.width / scale : eraser.width; guard now.erase(at, wide / 2) else { return } }
    rubbed = now; paper.setNeedsDisplay()
  }
  fileprivate var box: CGRect { shown.strokes.filter { selection.contains($0.id) }.reduce(CGRect.null) { $0.union($1.renderBounds) }.insetBy(dx: -8, dy: -8) }

  // MARK: Editing what the lasso holds

  open override func copy(_ sender: Any?) { let held = PKDrawing(strokes: drawing.strokes.filter { selection.contains($0.id) }); if !held.strokes.isEmpty { UIPasteboard.general.setData(held.dataRepresentation(), forPasteboardType: PKAppleDrawingTypeIdentifier as String) } }
  open override func cut(_ sender: Any?) { copy(sender); delete(sender) }
  open override func delete(_ sender: Any?) { guard !selection.isEmpty else { return }; change(PKDrawing(strokes: drawing.strokes.filter { !selection.contains($0.id) })) }
  open override func paste(_ sender: Any?) { guard let data = UIPasteboard.general.data(forPasteboardType: PKAppleDrawingTypeIdentifier as String), var held = try? PKDrawing(data: data) else { return }; held.transform(using: CGAffineTransform(translationX: 20, y: 20)); for i in held.strokes.indices { held.strokes[i].id = UUID() }; change(drawing.appending(held)); if tool is PKLassoTool { selection = Set(held.strokes.map(\.id)) } }
  open override func selectAll(_ sender: Any?) { selection = Set(drawing.strokes.map(\.id)) }

  fileprivate class Sheet: UIView { weak var canvas: PKCanvasView?; func start() -> (PKCanvasView, CGContext, CGRect)? { guard let canvas, let context = UIGraphicsGetCurrentContext() else { return nil }; let zoom = canvas.scale; context.translateBy(x: -frame.minX, y: -frame.minY); context.scaleBy(x: zoom, y: zoom); return (canvas, context, CGRect(x: frame.minX / zoom, y: frame.minY / zoom, width: frame.width / zoom, height: frame.height / zoom)) } }
  fileprivate final class Paper: Sheet { override func draw(_ rect: CGRect) { guard let (canvas, context, area) = start() else { return }; canvas.shown.paint(context, in: area, dark: canvas.traitCollection.userInterfaceStyle == .dark) } }
  /// The stroke being drawn, or the lasso
  fileprivate final class Live: Sheet {
    override func draw(_ rect: CGRect) {
      guard let (canvas, context, _) = start() else { return }; canvas.stroke?.paint(context, dark: canvas.traitCollection.userInterfaceStyle == .dark); context.setStrokeColor(UIColor.systemBlue.cgColor); context.setLineWidth(1.5); context.setLineDash(phase: 0, lengths: [6, 4])
      if let first = canvas.loop.first { context.move(to: first); canvas.loop.dropFirst().forEach { context.addLine(to: $0) }; context.strokePath() } else if !canvas.selection.isEmpty { context.addPath(UIBezierPath(roundedRect: canvas.box, cornerRadius: 6).cgPath); context.strokePath() }
    }
  }
}
/// Begins at once, and gives up when a second finger comes before much was drawn
private final class Pen: UIGestureRecognizer {
  weak var canvas: PKCanvasView?; private var finger: UITouch?
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) { if finger == nil, let first = touches.first { finger = first; canvas?.begin(first); state = .began } else if let canvas, canvas.points.count < 6 { canvas.end(cancelled: true); finger = nil; state = .cancelled } }
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) { if let finger, touches.contains(finger) { canvas?.move(finger); state = .changed } }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { if let finger, touches.contains(finger) { self.finger = nil; canvas?.end(cancelled: false); state = .ended } }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { if finger != nil { finger = nil; canvas?.end(cancelled: true); state = .cancelled } }
  override func reset() { finger = nil }
}

extension PKInkingTool {
  /// The next point of a stroke, or nil when the finger hardly moved. Pens get a little thinner when they move fast; markers and lines of one width don't
  public func _point(at: CGPoint, time: TimeInterval, after old: PKStrokePoint?) -> PKStrokePoint? {
    if let old, hypot(old.location.x - at.x, old.location.y - at.y) < 0.5 { return nil }
    var width = width; if [.pen, .fountainPen, .reed].contains(inkType), let old { let speed = hypot(at.x - old.location.x, at.y - old.location.y) / max(0.004, time - old.timeOffset), goal = self.width * max(0.6, 1.1 - speed / 4000); width = old.size.width * 0.7 + goal * 0.3 }
    return PKStrokePoint(location: at, timeOffset: time, size: CGSize(width: width, height: width), opacity: 1, force: 1, azimuth: azimuth, altitude: .pi / 2)
  }
}
