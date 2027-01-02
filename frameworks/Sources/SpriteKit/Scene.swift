import CoreGraphics
import CoreImage
import UIKit

@preconcurrency @MainActor public protocol SKSceneDelegate: AnyObject {
  func update(_ currentTime: TimeInterval, for scene: SKScene)
  func didEvaluateActions(for scene: SKScene)
  func didSimulatePhysics(for scene: SKScene)
  func didApplyConstraints(for scene: SKScene)
  func didFinishUpdate(for scene: SKScene)
}
extension SKSceneDelegate {
  public func update(_ currentTime: TimeInterval, for scene: SKScene) {}
  public func didEvaluateActions(for scene: SKScene) {}
  public func didSimulatePhysics(for scene: SKScene) {}
  public func didApplyConstraints(for scene: SKScene) {}
  public func didFinishUpdate(for scene: SKScene) {}
}

@preconcurrency @MainActor open class SKScene: SKEffectNode {
  open var size = CGSize(width: 1, height: 1) { didSet { if size != oldValue { didChangeSize(oldValue) } } }
  open var scaleMode = SKSceneScaleMode.fill
  open var anchorPoint = CGPoint.zero
  open var backgroundColor = UIColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1)
  open weak var camera: SKCameraNode?
  open weak var listener: SKNode?
  open weak var delegate: (any SKSceneDelegate)?
  open internal(set) weak var view: SKView?
  /// Where the scene is shown: its view, or the 3D view that it lies over
  var surface: UIView? { view ?? over }
  weak var over: UIView?
  open private(set) lazy var physicsWorld = SKPhysicsWorld(self)
  private var loaded = false
  /// Seconds that it ran, for shaders
  var elapsed: TimeInterval = 0

  @preconcurrency @MainActor public override init() { super.init(); start() }
  public init(size: CGSize) { super.init(); self.size = size; start() }
  /// Scene files call `sceneDidLoad` themselves, once their nodes are there.
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  override func willRead() { isUserInteractionEnabled = true; shouldEnableEffects = false }
  private func start() { isUserInteractionEnabled = true; shouldEnableEffects = false; loaded = true; sceneDidLoad() }
  override func read(_ file: SceneArchive.Object) {
    if let bounds = file.rect("Scene_bounds") { size = bounds.size }
    anchorPoint = file.point("_anchorPoint") ?? .zero
    backgroundColor = file.color("_backgroundColor").map(uiColor) ?? backgroundColor
    scaleMode = file.number("_scaleMode").flatMap { SKSceneScaleMode(rawValue: Int($0)) } ?? .fill
    if let pull = file.object("_physicsWorld")?.point("gravity") { physicsWorld.gravity = CGVector(dx: pull.x, dy: pull.y) }
    super.read(file)
    if let name = file.object("_camera")?.string("_name") { camera = childNode(withName: "//" + name) as? SKCameraNode }
    (position, xScale, yScale, zRotation) = (.zero, 1, 1, 0)
    if !loaded { loaded = true; sceneDidLoad() }
  }
  override func blank() -> SKNode { SKScene(size: size) }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKScene else { return }
    (size, scaleMode, anchorPoint, backgroundColor) = (other.size, other.scaleMode, other.anchorPoint, other.backgroundColor)
  }

  open func sceneDidLoad() {}
  open func didMove(to view: SKView) {}
  open func willMove(from view: SKView) {}
  open func didChangeSize(_ oldSize: CGSize) {}
  open func update(_ currentTime: TimeInterval) {}
  open func didEvaluateActions() {}
  open func didSimulatePhysics() {}
  open func didApplyConstraints() {}
  open func didFinishUpdate() {}

  open override var frame: CGRect { CGRect(x: -anchorPoint.x * size.width, y: -anchorPoint.y * size.height, width: size.width, height: size.height) }
  open override func contains(_ point: CGPoint) -> Bool { frame.contains(point) }
  open override func calculateAccumulatedFrame() -> CGRect { children.reduce(frame) { $0.union($1.calculateAccumulatedFrame()) } }

  /// From the scene to a view of this size, whose y goes down.
  func toView(_ bounds: CGSize) -> CGAffineTransform {
    let x = bounds.width / max(size.width, 0.001), y = bounds.height / max(size.height, 0.001)
    let (sx, sy): (CGFloat, CGFloat) = switch scaleMode {
    case .fill, .resizeFill: (x, y)
    case .aspectFill: (max(x, y), max(x, y))
    case .aspectFit: (min(x, y), min(x, y))
    }
    let corner = CGPoint(x: (bounds.width - size.width * sx) / 2, y: (bounds.height - size.height * sy) / 2)
    let place = CGAffineTransform(a: sx, b: 0, c: 0, d: -sy, tx: corner.x + anchorPoint.x * size.width * sx, ty: bounds.height - corner.y - anchorPoint.y * size.height * sy)
    guard let camera, camera.scene === self else { return place }
    // The camera's place comes to the middle of the view.
    return camera.worldTransform.inverted().concatenating(CGAffineTransform(translationX: (0.5 - anchorPoint.x) * size.width, y: (0.5 - anchorPoint.y) * size.height)).concatenating(place)
  }
  open func convertPoint(fromView point: CGPoint) -> CGPoint { point.applying(toView(surface?.bounds.size ?? size).inverted()) }
  open func convertPoint(toView point: CGPoint) -> CGPoint { point.applying(toView(surface?.bounds.size ?? size)) }

  func frame(_ now: TimeInterval, _ seconds: Double) {
    guard !isPaused else { return }
    let seconds = seconds * Double(speed)
    elapsed += seconds
    update(now); delegate?.update(now, for: self)
    evaluateActions(seconds / max(Double(speed), 1e-9))
    didEvaluateActions(); delegate?.didEvaluateActions(for: self)
    physicsWorld.advance(seconds)
    didSimulatePhysics(); delegate?.didSimulatePhysics(for: self)
    applyConstraints()
    didApplyConstraints(); delegate?.didApplyConstraints(for: self)
    didFinishUpdate(); delegate?.didFinishUpdate(for: self)
  }
}

/// Draws a tree of nodes, lowest z first and otherwise parents before children.
@MainActor enum Painter {
  private struct Item { let node: SKNode, transform: CGAffineTransform, alpha: CGFloat, z: CGFloat, grouped: Bool }
  static var drawn = 0

  static func paint(_ root: SKNode, _ context: CGContext, _ transform: CGAffineTransform, _ alpha: CGFloat = 1, itself: Bool = true) {
    var items: [Item] = []
    func collect(_ node: SKNode, _ outer: CGAffineTransform, _ alpha: CGFloat, _ z: CGFloat) {
      guard !node.isHidden else { return }
      let alpha = alpha * min(max(node.alpha, 0), 1), z = z + node.zPosition, t = node.transform.concatenating(outer)
      guard alpha > 0.002 else { return }
      let grouped = node is SKCropNode || (node as? SKEffectNode)?.shouldEnableEffects == true
      items.append(Item(node: node, transform: t, alpha: alpha, z: z, grouped: grouped))
      if !grouped { for child in node.children { collect(child, t, alpha, z) } }
    }
    if itself { collect(root, transform, alpha, 0) } else { for child in root.children { collect(child, transform, alpha, 0) } }
    // Sorting by z keeps the order of the tree among equals.
    for item in items.enumerated().sorted(by: { ($0.element.z, $0.offset) < ($1.element.z, $1.offset) }).map(\.element) {
      if item.grouped { group(item, context); continue }
      drawn += 1
      context.saveGState(); context.concatenate(item.transform); item.node.draw(context, alpha: item.alpha); context.restoreGState()
    }
  }
  private static func seen(_ node: SKNode) -> Bool { !node.isHidden && node.alpha > 0.002 && (type(of: node) != SKNode.self || node.children.contains(where: seen)) }
  private static func group(_ item: Item, _ context: CGContext) {
    if let node = item.node as? SKEffectNode, EffectPainter.wanted(node) {
      context.saveGState(); context.concatenate(item.transform); EffectPainter.draw(node, context, alpha: item.alpha); context.restoreGState(); return
    }
    let mask = (item.node as? SKCropNode)?.maskNode
    guard item.node.children.contains(where: seen) else { return }
    context.saveGState()
    // A layer as small as possible: whole-screen ones cost milliseconds each.
    if let mask {
      let area = mask.calculateAccumulatedFrame().applying(item.transform).integral.intersection(context.boundingBoxOfClipPath)
      guard !area.isEmpty else { return context.restoreGState() }
      context.clip(to: area)
    }
    context.setAlpha(item.alpha); context.setBlendMode((item.node as? SKEffectNode)?.blendMode.cg ?? .normal)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    paint(item.node, context, item.transform, itself: false)
    if let mask {
      context.setAlpha(1); context.setBlendMode(.destinationIn)
      context.beginTransparencyLayer(auxiliaryInfo: nil)
      paint(mask, context, item.transform)
      context.endTransparencyLayer()
    }
    context.endTransparencyLayer()
    context.restoreGState()
  }
}

open class SKTransition: NSObject, NSCopying {
  enum Kind { case filter(CIFilter)
  case fade(UIColor), crossFade, moveIn(SKTransitionDirection), push(SKTransitionDirection), reveal(SKTransitionDirection), doorsOpen(Bool), doorsClose(Bool), doorway, flip(Bool) }
  let kind: Kind, duration: TimeInterval
  open var pausesIncomingScene = true, pausesOutgoingScene = true
  init(_ kind: Kind, _ duration: TimeInterval) { (self.kind, self.duration) = (kind, duration) }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKTransition(kind, duration); copy.pausesIncomingScene = pausesIncomingScene; copy.pausesOutgoingScene = pausesOutgoingScene; return copy }
  /// The filter goes from the old scene, its image, to the new one, its target image.
  public convenience init(ciFilter filter: CIFilter, duration sec: TimeInterval) { self.init(.filter(filter), sec) }
  open class func crossFade(withDuration sec: TimeInterval) -> SKTransition { .init(.crossFade, sec) }
  open class func fade(withDuration sec: TimeInterval) -> SKTransition { .init(.fade(.black), sec) }
  open class func fade(with color: UIColor, duration sec: TimeInterval) -> SKTransition { .init(.fade(color), sec) }
  open class func push(with direction: SKTransitionDirection, duration sec: TimeInterval) -> SKTransition { .init(.push(direction), sec) }
  open class func moveIn(with direction: SKTransitionDirection, duration sec: TimeInterval) -> SKTransition { .init(.moveIn(direction), sec) }
  open class func reveal(with direction: SKTransitionDirection, duration sec: TimeInterval) -> SKTransition { .init(.reveal(direction), sec) }
  open class func doorsOpenHorizontal(withDuration sec: TimeInterval) -> SKTransition { .init(.doorsOpen(true), sec) }
  open class func doorsOpenVertical(withDuration sec: TimeInterval) -> SKTransition { .init(.doorsOpen(false), sec) }
  open class func doorsCloseHorizontal(withDuration sec: TimeInterval) -> SKTransition { .init(.doorsClose(true), sec) }
  open class func doorsCloseVertical(withDuration sec: TimeInterval) -> SKTransition { .init(.doorsClose(false), sec) }
  open class func doorway(withDuration sec: TimeInterval) -> SKTransition { .init(.doorway, sec) }
  open class func flipHorizontal(withDuration sec: TimeInterval) -> SKTransition { .init(.flip(true), sec) }
  open class func flipVertical(withDuration sec: TimeInterval) -> SKTransition { .init(.flip(false), sec) }

  @MainActor func paint(_ context: CGContext, _ size: CGSize, _ t: CGFloat, old: (CGContext) -> Void, new: (CGContext) -> Void) {
    let all = CGRect(origin: .zero, size: size)
    func moved(_ x: CGFloat, _ y: CGFloat, clip: CGRect? = nil, _ body: (CGContext) -> Void) {
      context.saveGState()
      if let clip { context.clip(to: clip.offsetBy(dx: x, dy: y)) }
      context.translateBy(x: x, y: y); body(context); context.restoreGState()
    }
    func scaled(_ x: CGFloat, _ y: CGFloat, _ body: (CGContext) -> Void) {
      context.saveGState(); context.translateBy(x: size.width / 2, y: size.height / 2); context.scaleBy(x: max(x, 0.001), y: max(y, 0.001)); context.translateBy(x: -size.width / 2, y: -size.height / 2)
      context.clip(to: all); body(context); context.restoreGState()
    }
    func faded(_ alpha: CGFloat, _ body: (CGContext) -> Void) { context.saveGState(); context.setAlpha(alpha); context.beginTransparencyLayer(auxiliaryInfo: nil); body(context); context.endTransparencyLayer(); context.restoreGState() }
    func fill(_ color: UIColor) { context.setFillColor(color.cgColor); context.fill(all) }
    /// The way something goes in this direction.
    func way(_ d: SKTransitionDirection) -> (CGFloat, CGFloat) { switch d { case .up: (0, -size.height); case .down: (0, size.height); case .left: (-size.width, 0); case .right: (size.width, 0) } }
    func halves(_ horizontal: Bool, _ gap: CGFloat, _ body: (CGContext) -> Void) {
      let w = size.width / 2, h = size.height / 2
      if horizontal { moved(-w * gap, 0, clip: CGRect(x: 0, y: 0, width: w, height: 2 * h), body); moved(w * gap, 0, clip: CGRect(x: w, y: 0, width: w, height: 2 * h), body) }
      else { moved(0, -h * gap, clip: CGRect(x: 0, y: 0, width: 2 * w, height: h), body); moved(0, h * gap, clip: CGRect(x: 0, y: h, width: 2 * w, height: h), body) }
    }
    switch kind {
    case .filter(let filter):
      let m = context.ctm, k = max(hypot(m.a, m.b), 0.001), w = max(1, Int((size.width * k).rounded())), h = max(1, Int((size.height * k).rounded()))
      func picture(_ body: (CGContext) -> Void) -> CIImage? {
        guard let own = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        // A view's space goes down, a picture's up.
        own.translateBy(x: 0, y: CGFloat(h)); own.scaleBy(x: k, y: -k); UIGraphicsPushContext(own); body(own); UIGraphicsPopContext()
        return own.makeImage().map { CIImage(cgImage: $0) }
      }
      filter.setValue(picture(old), forKey: kCIInputImageKey); filter.setValue(picture(new), forKey: kCIInputTargetImageKey); filter.setValue(t, forKey: kCIInputTimeKey)
      guard let image = filter.outputImage.flatMap({ CIContext().createCGImage($0, from: CGRect(x: 0, y: 0, width: w, height: h)) }) else { return new(context) }
      context.saveGState(); context.translateBy(x: 0, y: size.height); context.scaleBy(x: 1, y: -1); context.draw(image, in: all); context.restoreGState()
    case .crossFade: old(context); faded(t, new)
    case .fade(let color): fill(color); if t < 0.5 { faded(1 - 2 * t, old) } else { faded(2 * t - 1, new) }
    case .push(let d): let (x, y) = way(d); moved(x * t, y * t, clip: all, old); moved(x * (t - 1), y * (t - 1), clip: all, new)
    case .moveIn(let d): let (x, y) = way(d); old(context); moved(x * (t - 1), y * (t - 1), clip: all, new)
    case .reveal(let d): let (x, y) = way(d); new(context); moved(x * t, y * t, clip: all, old)
    case .doorsOpen(let horizontal): new(context); halves(horizontal, t, old)
    case .doorsClose(let horizontal): old(context); halves(horizontal, 1 - t, new)
    case .doorway: fill(.black); scaled(0.5 + t / 2, 0.5 + t / 2, new); halves(true, t, old)
    case .flip(let horizontal):
      fill(.black)
      let k = abs(cos(t * .pi))
      scaled(horizontal ? 1 : k, horizontal ? k : 1, t < 0.5 ? old : new)
    }
  }
}

@preconcurrency @MainActor public protocol SKViewDelegate: NSObjectProtocol { func view(_ view: SKView, shouldRenderAtTime time: TimeInterval) -> Bool }

@preconcurrency @MainActor open class SKView: UIView {
  open private(set) var scene: SKScene?
  open weak var delegate: (any SKViewDelegate)?
  open var isPaused = false { didSet { if isPaused != oldValue { setNeedsDisplay() } } }
  open var isAsynchronous = true, ignoresSiblingOrder = false, shouldCullNonVisibleNodes = true
  open var allowsTransparency = false { didSet { isOpaque = !allowsTransparency } }
  open var showsFPS = false, showsNodeCount = false, showsDrawCount = false, showsQuadCount = false, showsPhysics = false, showsFields = false
  open var preferredFramesPerSecond = 60 { didSet { link?.preferredFramesPerSecond = preferredFramesPerSecond } }
  open var frameInterval = 1, preferredFrameRate: Float = 60, disableDepthStencilBuffer = false
  private var link: CADisplayLink?, last = 0.0, times: [Double] = []
  private var leaving: (scene: SKScene, transition: SKTransition, time: Double)?

  public override init(frame: CGRect) { super.init(frame: frame); prepare() }
  public required init?(coder: NSCoder) { super.init(coder: coder); prepare() }
  private func prepare() { isOpaque = true; contentMode = .redraw }

  open func presentScene(_ scene: SKScene?) { present(scene, nil) }
  open func presentScene(_ scene: SKScene, transition: SKTransition) { present(scene, transition) }
  private func present(_ scene: SKScene?, _ transition: SKTransition?) {
    guard scene !== self.scene else { return }
    if let old = self.scene {
      old.willMove(from: self)
      if let transition, transition.duration > 0 { leaving = (old, transition, 0) } else { old.view = nil; leaving = nil }
    }
    self.scene = scene
    guard let scene else { stop(); return setNeedsDisplay() }
    scene.view?.presentScene(nil)
    scene.view = self
    fit()
    scene.didMove(to: self)
    run(); setNeedsDisplay()
  }
  private func fit() { if let scene, scene.scaleMode == .resizeFill, bounds.width > 0, bounds.height > 0 { scene.size = bounds.size } }
  open override func layoutSubviews() { super.layoutSubviews(); fit(); setNeedsDisplay() }
  open override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { stop() } else { run() } }
  private func run() {
    guard link == nil, window != nil, scene != nil else { return }
    last = 0
    let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
    link.preferredFramesPerSecond = preferredFramesPerSecond
    link.add(to: .main, forMode: .common)
    self.link = link
  }
  private func stop() { link?.invalidate(); link = nil }

  @objc private func tick(_ link: CADisplayLink) {
    let now = link.timestamp, seconds = last == 0 ? 1.0 / 60 : min(now - last, 0.1)
    last = now
    guard let scene, !isPaused, delegate?.view(self, shouldRenderAtTime: now) ?? true else { return }
    times.append(now); times.removeAll { $0 < now - 1 }
    if let (old, transition, time) = leaving {
      if !transition.pausesOutgoingScene { old.frame(now, seconds) }
      if !transition.pausesIncomingScene { scene.frame(now, seconds) }
      leaving?.time = time + seconds
      if time + seconds >= transition.duration { old.view = nil; leaving = nil }
    } else { scene.frame(now, seconds) }
    setNeedsDisplay()
  }

  private func paint(_ scene: SKScene, _ context: CGContext) {
    if !allowsTransparency || scene.backgroundColor.cgColor.alpha > 0 { context.setFillColor(scene.backgroundColor.cgColor); context.fill(bounds) }
    let t = scene.toView(bounds.size)
    context.saveGState()
    if scene.scaleMode == .aspectFit {
      if scene.camera == nil { context.clip(to: scene.frame.applying(t)) }
      context.setFillColor(scene.backgroundColor.cgColor); context.fill(bounds)
    }
    Lighting.begin(scene, t, bounds.size, live: !isPaused)
    if EffectPainter.wanted(scene) {
      context.saveGState(); context.concatenate(t); EffectPainter.draw(scene, context, alpha: scene.alpha, background: scene.backgroundColor); context.restoreGState()
    } else { Painter.paint(scene, context, t, scene.alpha, itself: false) }
    if showsPhysics { outlinePhysics(scene, context, t) }
    context.restoreGState()
  }
  open override func draw(_ rect: CGRect) {
    guard let context = UIGraphicsGetCurrentContext() else { return }
    guard let scene else { if !allowsTransparency { context.setFillColor(CGColor(gray: 0.5, alpha: 1)); context.fill(bounds) }; return }
    if !allowsTransparency, scene.scaleMode == .aspectFit { context.setFillColor(CGColor(gray: 0, alpha: 1)); context.fill(bounds) }
    Painter.drawn = 0
    if let (old, transition, time) = leaving {
      let t = CGFloat(min(time / transition.duration, 1))
      transition.paint(context, bounds.size, t * t * (3 - 2 * t), old: { self.paint(old, $0) }, new: { self.paint(scene, $0) })
    } else { paint(scene, context) }
    report(scene)
  }
  private func outlinePhysics(_ scene: SKScene, _ context: CGContext, _ t: CGAffineTransform) {
    context.setLineWidth(1); context.setAlpha(1); context.setBlendMode(.normal)
    context.setStrokeColor(CGColor(red: 0.3, green: 0.8, blue: 1, alpha: 0.9))
    for (place, body) in scene.physicsWorld.outlinesNow {
      let path = CGMutablePath(), all = place.concatenating(t)
      for shape in body.shapes {
        switch shape {
        case .circle(let c, let r): path.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r), transform: all)
        case .polygon(let p): path.addLines(between: p, transform: all); path.closeSubpath()
        case .edge(let a, let b): path.move(to: a, transform: all); path.addLine(to: b, transform: all)
        }
      }
      context.addPath(path); context.strokePath()
    }
  }
  /// The numbers in the lower right corner.
  private func report(_ scene: SKScene) {
    func count(_ node: SKNode) -> Int { node.children.reduce(1) { $0 + count($1) } }
    var words: [String] = []
    if showsNodeCount { words.append("nodes:\(count(scene))") }
    if showsDrawCount { words.append("draws:\(Painter.drawn)") }
    if showsQuadCount { words.append("quads:\(Painter.drawn)") }
    if showsFPS { words.append(String(format: "%.1f fps", Double(max(times.count - 1, 0)) / max((times.last ?? 0) - (times.first ?? 0), 0.001))) }
    guard !words.isEmpty else { return }
    let text = NSAttributedString(string: words.joined(separator: "  "), attributes: [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor.white]), size = text.size()
    text.draw(at: CGPoint(x: bounds.width - size.width - 8, y: bounds.height - safeAreaInsets.bottom - size.height - 4))
  }

  open func convert(_ point: CGPoint, to scene: SKScene) -> CGPoint { point.applying(scene.toView(bounds.size).inverted()) }
  open func convert(_ point: CGPoint, from scene: SKScene) -> CGPoint { point.applying(scene.toView(bounds.size)) }
  open func texture(from node: SKNode) -> SKTexture? { texture(from: node, crop: node is SKScene ? node.frame : node.calculateAccumulatedFrame()) }
  open func texture(from node: SKNode, crop: CGRect) -> SKTexture? {
    guard crop.width > 0, crop.height > 0 else { return nil }
    let image = UIGraphicsImageRenderer(size: crop.size).image { context in
      if let scene = node as? SKScene { context.cgContext.setFillColor(scene.backgroundColor.cgColor); context.cgContext.fill(CGRect(origin: .zero, size: crop.size)) }
      let place = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: -crop.minX, ty: crop.maxY)
      if let scene = node as? SKScene { Lighting.begin(scene, place, crop.size) }
      ShaderPainter.below = crop.height; defer { ShaderPainter.below = nil }
      Painter.paint(node, context.cgContext, place, itself: !(node is SKScene))
    }
    return SKTexture(image: image)
  }

  private lazy var touching = TouchRoutes { [unowned self] in leaving == nil ? scene : nil }
  open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { if !touching.began(touches, event, self) { super.touchesBegan(touches, with: event) } }
  open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { if !touching.moved(touches, event) { super.touchesMoved(touches, with: event) } }
  open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { if !touching.ended(touches, event) { super.touchesEnded(touches, with: event) } }
  open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { if !touching.cancelled(touches, event) { super.touchesCancelled(touches, with: event) } }
}
