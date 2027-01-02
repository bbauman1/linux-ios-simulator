import Metal
import SpriteKit
public enum SCNAntialiasingMode: UInt, Sendable { case none, multisampling2X, multisampling4X; var samples: Int { self == .none ? 1 : self == .multisampling2X ? 2 : 4 } }
public enum SCNRenderingAPI: UInt, Sendable { case metal, openGLES2 }
public struct SCNDebugOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let showPhysicsShapes = Self(rawValue: 1), showBoundingBoxes = Self(rawValue: 2), showLightInfluences = Self(rawValue: 4), showLightExtents = Self(rawValue: 8), showPhysicsFields = Self(rawValue: 16), showWireframe = Self(rawValue: 32)
  public static let renderAsWireframe = Self(rawValue: 64), showSkeletons = Self(rawValue: 128), showCreases = Self(rawValue: 256), showConstraints = Self(rawValue: 512), showCameras = Self(rawValue: 1024)
}

public protocol SCNSceneRendererDelegate: NSObjectProtocol {
  func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval)
  func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval)
  func renderer(_ renderer: any SCNSceneRenderer, didSimulatePhysicsAtTime time: TimeInterval)
  func renderer(_ renderer: any SCNSceneRenderer, didApplyConstraintsAtTime time: TimeInterval)
  func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval)
  func renderer(_ renderer: any SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval)
}
extension SCNSceneRendererDelegate {
  public func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) {}
  public func renderer(_ renderer: any SCNSceneRenderer, didApplyAnimationsAtTime time: TimeInterval) {}
  public func renderer(_ renderer: any SCNSceneRenderer, didSimulatePhysicsAtTime time: TimeInterval) {}
  public func renderer(_ renderer: any SCNSceneRenderer, didApplyConstraintsAtTime time: TimeInterval) {}
  public func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval) {}
  public func renderer(_ renderer: any SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {}
}

public protocol SCNSceneRenderer: NSObjectProtocol {
  var scene: SCNScene! { get set }
  var sceneTime: TimeInterval { get set }
  var pointOfView: SCNNode? { get set }
  var delegate: (any SCNSceneRendererDelegate)? { get set }
  var autoenablesDefaultLighting: Bool { get set }
  var isPlaying: Bool { get set }
  var loops: Bool { get set }
  var showsStatistics: Bool { get set }
  var debugOptions: SCNDebugOptions { get set }
  var isJitteringEnabled: Bool { get set }
  var overlaySKScene: SKScene? { get set }
  var device: (any MTLDevice)? { get }
  var usesReverseZ: Bool { get set }
  var isTemporalAntialiasingEnabled: Bool { get }
  func present(_ scene: SCNScene, with transition: SKTransition, incomingPointOfView: SCNNode?, completionHandler: (() -> Void)?)
}
/// What ours have: views and renderers of an app's own classes come from them.
public protocol _SCNRendering: SCNSceneRenderer { var _core: _SCNCore { get } }
extension SCNSceneRenderer {
  private var core: _SCNCore { (self as! any _SCNRendering)._core }
  public func hitTest(_ point: CGPoint, options: [SCNHitTestOption: Any]? = nil) -> [SCNHitTestResult] { core.hitTest(point, options ?? [:]) }
  /// z is 0 at the near plane and 1 at the far one.
  public func projectPoint(_ p: SCNVector3) -> SCNVector3 { core.project(p) }
  public func unprojectPoint(_ p: SCNVector3) -> SCNVector3 { core.unproject(p) }
  public func nodesInsideFrustum(of node: SCNNode) -> [SCNNode] { var out: [SCNNode] = []; scene?.rootNode.walk { if $0.geometry != nil, core.sees($0, from: node) { out.append($0) }; return false }; return out }
  public func isNode(_ node: SCNNode, insideFrustumOf eye: SCNNode) -> Bool { core.sees(node, from: eye) }
  public func prepare(_ object: Any, shouldAbortBlock block: (() -> Bool)? = nil) -> Bool { core.ready(object); return true }
  public func prepare(_ objects: [Any], completionHandler: ((Bool) -> Void)? = nil) { objects.forEach(core.ready); completionHandler?(true) }
  public var renderingAPI: SCNRenderingAPI { .metal }
  /// What an app commits here before a frame is done before SceneKit draws it.
  public var commandQueue: (any MTLCommandQueue)? { core.shared = true; return Drawing.queue }
  public var currentViewport: CGRect { CGRect(origin: .zero, size: core.size) }
}

/// What a view and a renderer share.
public final class _SCNCore: NSObject {
  weak var owner: (any SCNSceneRenderer)?
  @MainActor var overlay: _SKOverlay? { didSet { if oldValue?.scene !== overlay?.scene { oldValue?.leave() } } }
  let canvas = Canvas()
  /// Whether the app asked for the queue, so that it may work on buffers that geometries use
  var shared = false
  var technique: SCNTechnique? { didSet { Changes.note() } }
  var scene: SCNScene?, eye: SCNNode?, size = CGSize.zero, defaultLight = false, samples = 1, time = 0.0
  var pointOfView: SCNNode? {
    if let eye { return eye }
    if scene?.rootNode.camera != nil { return scene?.rootNode }
    var out: SCNNode?; scene?.rootNode.walk { if $0.camera != nil { out = $0 }; return out != nil }; return out
  }
  func shot(_ size: CGSize, _ scale: CGFloat, _ samples: Int, _ background: SIMD4<Float>) -> Shot {
    Shot(width: Int((size.width * scale).rounded()), height: Int((size.height * scale).rounded()), samples: samples, background: background, defaultLight: defaultLight, pointOfView: pointOfView, time: CACurrentMediaTime(), sceneTime: time, scale: Float(scale), technique: technique)
  }
  /// What an app's blocks get, which want a renderer: the app's own, or one that stands for the view
  var renderer: SCNRenderer { if let own = owner as? SCNRenderer { return own }; let r = stand ?? SCNRenderer(device: Drawing.device, options: nil); stand = r; r.scene = scene; r.pointOfView = pointOfView; r.sceneTime = time; r._core.size = size; return r }
  private var stand: SCNRenderer?
  func picture(_ size: CGSize, _ scale: CGFloat, _ samples: Int, _ background: SIMD4<Float>) -> CGImage? {
    guard let scene, size.width > 0, size.height > 0 else { return nil }
    owner.map { $0.delegate?.renderer($0, willRenderScene: scene, atTime: time) }
    if shared, let last = Drawing.queue.makeCommandBuffer() { last.commit(); last.waitUntilCompleted() }
    let image = Changes.apart { let p = Painter(scene, shot(size, scale, samples, background), canvas); p.renderer = renderer; return p.picture() }
    owner.map { $0.delegate?.renderer($0, didRenderScene: scene, atTime: time) }
    return image
  }
  func over(_ image: CGImage, _ size: CGSize) -> CGImage { anyThread { covered(image, size) } }
  /// The picture with the 2D scene over it
  @MainActor func covered(_ image: CGImage, _ size: CGSize) -> CGImage {
    guard let overlay, let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    context.translateBy(x: 0, y: CGFloat(image.height)); context.scaleBy(x: CGFloat(image.width) / size.width, y: -CGFloat(image.height) / size.height)
    context.flush(); guard let cover = Cover(overlay, size, image.width, image.height), let data = context.data else { return image }
    cover.onto(data.assumingMemoryBound(to: UInt32.self), context.bytesPerRow / 4)
    return context.makeImage() ?? image
  }
  /// Builds what drawing this needs, by drawing it very small.
  func ready(_ object: Any) {
    let whole: SCNScene
    if let s = object as? SCNScene { whole = s } else {
      whole = SCNScene(); let node = SCNNode()
      if let n = object as? SCNNode { node.addChildNode(n.clone()) } else if let g = object as? SCNGeometry { node.geometry = g } else if let m = object as? SCNMaterial { let g = SCNPlane(width: 1, height: 1); g.materials = [m]; node.geometry = g } else { return }
      whole.rootNode.addChildNode(node)
      if let scene { whole.lightingEnvironment.contents = scene.lightingEnvironment.contents; whole.fogEndDistance = scene.fogEndDistance }
    }
    Changes.apart { _ = Painter(whole, shot(CGSize(width: 8, height: 8), 1, samples, .zero)).picture() }
  }
  /// One frame of everything that moves. Returns whether something did.
  func step(_ seconds: Double) -> Bool {
    guard let scene, let owner, !scene.isPaused else { return false }
    time += seconds; owner.delegate?.renderer(owner, updateAtTime: time)
    let moving = scene.rootNode.step(seconds, at: CACurrentMediaTime()), more = scene.background.moving; owner.delegate?.renderer(owner, didApplyAnimationsAtTime: time); let falls = scene.physicsWorld.step(seconds)
    owner.delegate?.renderer(owner, didSimulatePhysicsAtTime: time); owner.delegate?.renderer(owner, didApplyConstraintsAtTime: time)
    return moving || more || falls || technique?.moving == true || pointOfView?.camera?.technique?.moving == true
  }
  private func matrix() -> simd_float4x4 {
    guard let scene else { return .same }
    let (world, lens) = Painter.eye(scene, pointOfView, CACurrentMediaTime()), p = world.parts
    return lens.projection(size.height > 0 ? Float(size.width / size.height) : 1) * simd_float4x4(position: p.position, p.turn, scale: .one).inverse
  }
  func project(_ p: SCNVector3) -> SCNVector3 {
    let c = matrix() * SIMD4(SIMD3(p), 1), v = c.xyz / c.w
    return SCNVector3((v.x + 1) / 2 * Float(size.width), (1 - v.y) / 2 * Float(size.height), (v.z + 1) / 2)
  }
  func unproject(_ p: SCNVector3) -> SCNVector3 {
    let c = matrix().inverse * SIMD4(p.x / Float(size.width) * 2 - 1, 1 - p.y / Float(size.height) * 2, p.z * 2 - 1, 1); return SCNVector3(c.xyz / c.w)
  }
  func hitTest(_ p: CGPoint, _ options: [SCNHitTestOption: Any]) -> [SCNHitTestResult] {
    guard let scene, size.width > 0, size.height > 0 else { return [] }
    let root = options[.rootNode] as? SCNNode ?? scene.rootNode
    return root.meet(SIMD3(unproject(SCNVector3(Float(p.x), Float(p.y), 0))), SIMD3(unproject(SCNVector3(Float(p.x), Float(p.y), 1))), Dictionary(uniqueKeysWithValues: options.map { ($0.key.rawValue, $0.value) }))
  }
  func sees(_ node: SCNNode, from eye: SCNNode) -> Bool {
    guard let b = node.box, let camera = eye.camera else { return false }
    let m = camera.projection(size.height > 0 ? Float(size.width / size.height) : 1) * eye.simdWorldTransform.inverse * node.simdWorldTransform
    return !outside(b, m)
  }
}

/// A renderer may work on any thread, and its 2D scene goes along.
private func anyThread<T>(_ body: @MainActor () -> T) -> T { withoutActuallyEscaping(body) { unsafeBitCast($0, to: (() -> T).self)() } }

final class OverlayLayer: CALayer {
  var overlay: _SKOverlay?, cover: Cover?
  override init() { super.init(); isOpaque = false }
  override init(layer: Any) { super.init(layer: layer) }
  required init?(coder: NSCoder) { super.init(coder: coder) }
  override func action(forKey event: String) -> (any CAAction)? { nil }
  override func display() {
    MainActor.assumeIsolated { cover = overlay.flatMap { Cover($0, bounds.size, Int((bounds.width * contentsScale).rounded()), Int((bounds.height * contentsScale).rounded())) } }
    contents = cover?.alone()
  }
}

/// Draws into pictures, without a view.
open class SCNRenderer: NSObject, SCNSceneRenderer, SCNTechniqueSupport, _SCNRendering {
  open var technique: SCNTechnique? { get { _core.technique } set { _core.technique = newValue } }
  public let _core = _SCNCore(), device: (any MTLDevice)?
  public init(device: (any MTLDevice)?, options: [AnyHashable: Any]? = nil) { self.device = device; super.init(); _core.owner = self; _core.size = CGSize(width: 1, height: 1) }
  open var scene: SCNScene! { get { _core.scene } set { _core.scene = newValue } }
  open var pointOfView: SCNNode? { get { _core.pointOfView } set { _core.eye = newValue } }
  open var sceneTime: TimeInterval { get { _core.time } set { _core.time = newValue } }
  open weak var delegate: (any SCNSceneRendererDelegate)?
  open var autoenablesDefaultLighting: Bool { get { _core.defaultLight } set { _core.defaultLight = newValue } }
  open var isPlaying = false, loops = false, showsStatistics = false, debugOptions: SCNDebugOptions = [], isJitteringEnabled = false, usesReverseZ = true
  open var overlaySKScene: SKScene? { get { anyThread { _core.overlay?.scene } } set { anyThread { _core.overlay = newValue.map { _SKOverlay($0, over: nil) } } } }
  private var last: Double?
  open func update(atTime time: CFTimeInterval) { let seconds = max(0, time - (last ?? time)); _ = _core.step(seconds); anyThread { _core.overlay?.frame(time, seconds, _core.size) }; last = time }
  open func snapshot(atTime time: CFTimeInterval, with size: CGSize, antialiasingMode: SCNAntialiasingMode) -> UIImage {
    update(atTime: time); _core.size = size
    return _core.picture(size, 1, antialiasingMode.samples, .zero).map { UIImage(cgImage: _core.over($0, size)) } ?? UIImage()
  }
  /// The scene is drawn as a picture, which the command buffer then copies into the pass's texture, with 8 bits a color. What earlier passes drew under it is replaced.
  open func render(atTime time: CFTimeInterval, viewport: CGRect, commandBuffer: any MTLCommandBuffer, passDescriptor: MTLRenderPassDescriptor) {
    let first = passDescriptor.colorAttachments[0]!
    guard let target = first.resolveTexture ?? first.texture, viewport.width >= 1, viewport.height >= 1 else { return }
    let isBlueFirst: Bool
    switch target.pixelFormat {
    case .bgra8Unorm, .bgra8Unorm_srgb: isBlueFirst = true
    case .rgba8Unorm, .rgba8Unorm_srgb: isBlueFirst = false
    default: return
    }
    update(atTime: time); _core.size = viewport.size
    let c = first.clearColor, ground = first.loadAction == .clear ? SIMD4(Float(c.red), Float(c.green), Float(c.blue), Float(c.alpha)) : .zero
    guard let plain = _core.picture(viewport.size, 1, max(first.texture?.sampleCount ?? 1, 1) > 2 ? 4 : max(first.texture?.sampleCount ?? 1, 1), ground), case let image = _core.over(plain, viewport.size), let data = image.dataProvider?.data as Data? else { return }
    let left = max(0, Int(viewport.minX)), top = max(0, Int(viewport.minY)), width = min(image.width, target.width - left), height = min(image.height, target.height - top)
    guard width > 0, height > 0 else { return }
    let kind = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: target.pixelFormat, width: image.width, height: image.height, mipmapped: false)
    guard let made = commandBuffer.device.makeTexture(descriptor: kind), let encoder = commandBuffer.makeBlitCommandEncoder() else { return }
    var bytes = [UInt8](data)
    if isBlueFirst { for i in stride(from: 0, to: bytes.count - 3, by: 4) { bytes.swapAt(i, i + 2) } }
    made.replace(region: MTLRegionMake2D(0, 0, image.width, image.height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: image.bytesPerRow)
    encoder.copy(from: made, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0), sourceSize: MTLSize(width: width, height: height, depth: 1), to: target, destinationSlice: first.resolveTexture == nil ? first.slice : first.resolveSlice,
                 destinationLevel: first.resolveTexture == nil ? first.level : first.resolveLevel, destinationOrigin: MTLOrigin(x: left, y: top, z: 0))
    encoder.endEncoding()
  }
}

@preconcurrency @MainActor open class SCNView: UIView, SCNSceneRenderer, SCNTechniqueSupport, _SCNRendering {
  open var technique: SCNTechnique? { get { _core.technique } set { _core.technique = newValue; run(); setNeedsDisplay() } }
  public struct Option: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let preferredRenderingAPI = Self(rawValue: "SCNPreferredRenderingAPIKey"), preferredDevice = Self(rawValue: "SCNPreferredDeviceKey"), preferLowPowerDevice = Self(rawValue: "SCNPreferLowPowerDeviceKey")
  }
  public let _core = _SCNCore()
  public init(frame: CGRect, options: [String: Any]? = nil) { super.init(frame: frame); prepare() }
  public override init(frame: CGRect) { super.init(frame: frame); prepare() }
  public required init?(coder: NSCoder) { super.init(coder: coder); prepare() }
  private func prepare() { _core.owner = self; contentMode = .redraw; isOpaque = true; backgroundColor = .white }

  /// ARSCNView always has a scene, and apps use it there without asking. An override in Swift can't say that, so the type here allows it.
  open var scene: SCNScene! { get { _core.scene } set { _core.scene = newValue; handle = nil; run(); Changes.note(); setNeedsDisplay() } }
  open func present(_ scene: SCNScene, with transition: SKTransition, incomingPointOfView eye: SCNNode?, completionHandler: (() -> Void)? = nil) { self.scene = scene; pointOfView = eye; completionHandler?() }
  open var pointOfView: SCNNode? { get { _core.pointOfView } set { _core.eye = newValue; Changes.note() } }
  open var sceneTime: TimeInterval { get { _core.time } set { _core.time = newValue } }
  open weak var delegate: (any SCNSceneRendererDelegate)?
  open var autoenablesDefaultLighting: Bool { get { _core.defaultLight } set { _core.defaultLight = newValue; Changes.note() } }
  open var isPlaying = false, loops = false, rendersContinuously = false, isJitteringEnabled = false, isTemporalAntialiasingEnabled = false, usesReverseZ = true
  open var showsStatistics = false { didSet { setNeedsDisplay() } }
  open var debugOptions: SCNDebugOptions = [] { didSet { if !debugOptions.isEmpty { Missing.tell("a view's debugOptions show nothing.") } } }
  open var antialiasingMode = SCNAntialiasingMode.none { didSet { setNeedsDisplay() } }
  open var preferredFramesPerSecond = 60 { didSet { link?.preferredFramesPerSecond = preferredFramesPerSecond } }
  open func play(_ sender: Any?) { isPlaying = true; scene?.isPaused = false }
  open func pause(_ sender: Any?) { isPlaying = false; scene?.isPaused = true }
  open func stop(_ sender: Any?) { isPlaying = false; _core.time = 0 }
  open func snapshot() -> UIImage { _core.size = bounds.size; return _core.picture(bounds.size, contentScaleFactor, antialiasingMode.samples, ground).map { UIImage(cgImage: _core.covered($0, bounds.size), scale: contentScaleFactor, orientation: .up) } ?? UIImage() }
  open override var backgroundColor: UIColor? { didSet { setNeedsDisplay() } }

  // MARK: A 2D scene over this one, in a layer of its own, so that either can change without the other

  open var overlaySKScene: SKScene? {
    get { _core.overlay?.scene }
    set {
      guard newValue !== overlaySKScene else { return }
      _core.overlay = newValue.map { _SKOverlay($0, over: self) }; cover?.removeFromSuperlayer(); cover = nil; shown = nil
      if let overlay = _core.overlay { let new = OverlayLayer(); new.overlay = overlay; new.contentsScale = contentScaleFactor; new.frame = bounds; layer.addSublayer(new); cover = new; new.setNeedsDisplay() }
      run()
    }
  }
  private var cover: OverlayLayer?, shown: Int?
  private func cover(_ now: Double, _ seconds: Double) {
    guard let overlay = _core.overlay, let cover else { return }
    overlay.frame(now, seconds, bounds.size); let look = overlay.look(bounds.size)
    if look == nil || look != shown { shown = look; cover.display(); mixCover(); if cover.cover?.needsBelow == true, _core.canvas.below == nil { setNeedsDisplay() } }
  }
  /// Mixes what is see-through in the 2D scene with the 3D scene's last picture.
  private func mixCover() {
    let needs = cover?.cover?.needsBelow == true; _core.canvas.keepsBelow = needs; if !needs { _core.canvas.below = nil }
    if needs, let cover, let below = _core.canvas.below { cover.contents = cover.cover?.over(below) }
  }
  open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { if _core.overlay?.began(touches, event, self) != true { super.touchesBegan(touches, with: event) } }
  open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { if _core.overlay?.moved(touches, event) != true { super.touchesMoved(touches, with: event) } }
  open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { if _core.overlay?.ended(touches, event) != true { super.touchesEnded(touches, with: event) } }
  open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { if _core.overlay?.cancelled(touches, event) != true { super.touchesCancelled(touches, with: event) } }

  // MARK: Frames

  private var full = 0.0, coarse = false, changing = false, still = 0.0
  private var link: CADisplayLink?, last = 0.0, seen = -1, times: [Double] = []
  open override func didMoveToWindow() { super.didMoveToWindow(); if window == nil { link?.invalidate(); link = nil } else { run() } }
  open override func layoutSubviews() { super.layoutSubviews(); _core.size = bounds.size; setNeedsDisplay()
    if let cover { CATransaction.begin(); CATransaction.setDisableActions(true); cover.frame = bounds; cover.contentsScale = contentScaleFactor; CATransaction.commit(); shown = nil; cover.setNeedsDisplay() }
  }
  private func run() {
    guard link == nil, window != nil, scene != nil || _core.overlay != nil else { return }
    last = 0; let link = CADisplayLink(target: self, selector: #selector(tick(_:))); link.preferredFramesPerSecond = preferredFramesPerSecond; link.add(to: .main, forMode: .common); self.link = link
  }
  @objc private func tick(_ link: CADisplayLink) {
    let now = link.timestamp, seconds = last == 0 ? 0 : min(now - last, 0.1); last = now; _core.size = bounds.size
    cover(now, seconds); let moved = _core.step(seconds)
    // Coarser pixels while something moves, if whole frames take too long; sharp again when it rests. A finger or the app itself moves
    // things too: then something changes from one frame to the next, and a single change is drawn sharp at once.
    let changed = Changes.count != seen, moves = moved || changed && changing; changing = changed; still = moves ? 0 : still + seconds
    let rough = coarse ? moves || still < 0.15 : moves && full > 1.0 / 40; if coarse, !rough { setNeedsDisplay() }; coarse = rough
    if moved || rendersContinuously || isPlaying && _core.shared || Changes.count != seen { seen = Changes.count; times.append(now); setNeedsDisplay() }
    times.removeAll { $0 < now - 1 }
  }
  private var ground: SIMD4<Float> { backgroundColor.map { let c = linear($0.resolvedColor(with: traitCollection).cgColor); return SIMD4(c.xyz * c.w, c.w) } ?? .zero }
  /// The picture goes to the layer as it is, without being drawn a second time.
  open override func display(_ layer: CALayer) {
    _core.size = bounds.size
    // The time goes with the number of pixels.
    let fine = coarse ? max(1, contentScaleFactor * CGFloat(min(1, 1 / 40 / max(full, 1e-6)).squareRoot())) : contentScaleFactor, start = DispatchTime.now().uptimeNanoseconds
    guard var image = _core.picture(bounds.size, fine, antialiasingMode.samples, ground) else { return }
    if !coarse { full = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e9 }
    if showsStatistics { image = counted(image, fine) }
    layer.contentsScale = fine; layer.contents = image; mixCover()
  }
  private func counted(_ image: CGImage, _ scale: CGFloat) -> CGImage {
    let format = UIGraphicsImageRendererFormat(); format.scale = scale
    let words = String(format: "%d fps  nodes:%d  faces:%d", max(times.count - 1, 0), Painter.drawnNodes, Painter.drawnFaces)
    return UIGraphicsImageRenderer(size: bounds.size, format: format).image { _ in
      UIImage(cgImage: image, scale: scale, orientation: .up).draw(in: bounds)
      NSAttributedString(string: words, attributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.white, .backgroundColor: UIColor(white: 0, alpha: 0.6)]).draw(at: CGPoint(x: 6, y: bounds.height - safeAreaInsets.bottom - 18))
    }.cgImage ?? image
  }

  // MARK: Moving the camera with the fingers. The scene's own camera stays where it is.

  private var handle: SCNNode?, target = SIMD3<Float>.zero, recognizers: [UIGestureRecognizer] = []
  open var allowsCameraControl = false {
    didSet {
      recognizers.forEach(removeGestureRecognizer); recognizers = []; guard allowsCameraControl else { return }
      let one = UIPanGestureRecognizer(target: self, action: #selector(orbit(_:))); one.maximumNumberOfTouches = 1
      let two = UIPanGestureRecognizer(target: self, action: #selector(slide(_:))); two.minimumNumberOfTouches = 2
      let twice = UITapGestureRecognizer(target: self, action: #selector(home(_:))); twice.numberOfTapsRequired = 2
      recognizers = [one, two, twice, UIPinchGestureRecognizer(target: self, action: #selector(zoom(_:)))]; recognizers.forEach(addGestureRecognizer)
    }
  }
  public private(set) lazy var defaultCameraController: SCNCameraController = {
    let c = SCNCameraController(); c.usual = { [weak self] in guard let self else { return nil }; return allowsCameraControl ? grip() : pointOfView }; return c
  }()
  /// What the fingers turn the camera around: the app's target, or the middle of everything
  private var middle: SIMD3<Float> { let c = defaultCameraController; return c.aimed ? SIMD3(c.target) : target }
  private var original: SCNNode?
  private func grip() -> SCNNode? {
    if let handle, _core.eye === handle { return handle }
    guard let scene else { return nil }
    original = _core.eye; let (world, lens) = Painter.eye(scene, pointOfView, CACurrentMediaTime()), node = SCNNode(); node.camera = lens.copy() as? SCNCamera; node.simdTransform = world
    let box = scene.rootNode.box ?? (.zero, .zero); target = (box.min + box.max) / 2
    handle = node; _core.eye = node; return node
  }
  private func by(_ g: UIPanGestureRecognizer) -> SIMD2<Float> { let t = g.translation(in: self); g.setTranslation(.zero, in: self); return SIMD2(Float(t.x), Float(t.y)) }
  @objc private func orbit(_ g: UIPanGestureRecognizer) {
    let c = defaultCameraController; if g.state == .began { c.stopInertia() }
    guard let node = grip() else { return }; c.drag(node, by(g), bounds.size, 1, around: middle)
    if g.state == .ended { let v = g.velocity(in: self); c.glide(node, SIMD2(Float(v.x), Float(v.y)), bounds.size, around: middle) }
  }
  @objc private func slide(_ g: UIPanGestureRecognizer) {
    guard let node = grip() else { return }; let d = by(g) * simd_length(node.simdPosition - middle) / Float(max(bounds.height, 1))
    let move = node.simdWorldRight * -d.x + node.simdWorldUp * d.y; node.simdPosition += move; if defaultCameraController.aimed { defaultCameraController.target = SCNVector3(middle + move) } else { target += move }
  }
  @objc private func zoom(_ g: UIPinchGestureRecognizer) {
    guard let node = grip(), g.scale > 0 else { return }; node.simdPosition = middle + (node.simdPosition - middle) / Float(g.scale); g.scale = 1
  }
  @objc private func home(_ g: UITapGestureRecognizer) { guard handle != nil else { return }; _core.eye = original; handle = nil; Changes.note() }
}
public enum SCNInteractionMode: Int, Sendable { case fly, orbitTurntable, orbitAngleMapping, orbitCenteredArcball, orbitArcball, pan, truck }
