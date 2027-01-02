@_exported import CoreGraphics
@_exported import UIKit
import simd

/// The point of everything in SpriteKit: a place in the scene with children, actions and maybe a physics body.
@preconcurrency @MainActor open class SKNode: UIResponder, NSCopying, _SKFileLoading, @unchecked Sendable {
  open var position = CGPoint.zero { didSet { if position != oldValue { moved = true } } }
  open var zPosition: CGFloat = 0
  open var zRotation: CGFloat = 0 { didSet { if zRotation != oldValue { moved = true } } }
  open var xScale: CGFloat = 1 { didSet { if xScale != oldValue { moved = true } } }
  open var yScale: CGFloat = 1 { didSet { if yScale != oldValue { moved = true } } }
  open var alpha: CGFloat = 1, isHidden = false, name: String?
  open var speed: CGFloat = 1, isPaused = false
  open var isUserInteractionEnabled = false
  open var userData: NSMutableDictionary?
  open var constraints: [SKConstraint]?
  open var physicsBody: SKPhysicsBody? {
    didSet {
      guard physicsBody !== oldValue else { return }
      oldValue?.leave(); oldValue?.owner = nil
      physicsBody?.owner = self; physicsBody?.detached = false
      moved = true
    }
  }
  open private(set) weak var parent: SKNode?
  open private(set) var children: [SKNode] = []
  /// The entity of GameplayKit that this node belongs to. GameplayKit adds `entity`.
  public weak var _entity: AnyObject?
  /// Set when the app or an action moves the node, so that physics takes the new place.
  var moved = true
  var running: [(key: String?, runner: ActionRunner)] = []

  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init() }
  /// Reads the properties that every kind of node has in a scene file.
  func read(_ file: SceneArchive.Object) {
    position = file.point("_position") ?? .zero
    zPosition = file.number("_zPosition") ?? 0; zRotation = file.number("_zRotation") ?? 0
    xScale = file.number("_xScale") ?? 1; yScale = file.number("_yScale") ?? 1
    alpha = file.number("_opacity") ?? 1; isHidden = file.flag("_hidden") ?? false; name = file.string("_name")
    isUserInteractionEnabled = file.flag("_userInteractionEnabled") ?? isUserInteractionEnabled
    if let data = file.object("_userData")?.dictionary { userData = NSMutableDictionary(); for (key, value) in data { userData?[key] = value } }
    if let body = file.object("_PKPhysicsBody"), !(self is SKScene) { physicsBody = SKPhysicsBody(file: body, size: (self as? SKSpriteNode)?.size) }
    for child in file.object("_children")?.array ?? [] { if let node = SceneArchive.node(child) { addChild(node) } }
  }

  open var scene: SKScene? {
    var node: SKNode? = self
    while let here = node { if let scene = here as? SKScene { return scene }; node = here.parent }
    return nil
  }
  open override var next: UIResponder? {
    // Over a SceneKit view, who wants touches keeps them: the view had them first.
    if (self is SKScene || isUserInteractionEnabled), scene?.over != nil { return nil }
    return parent ?? (self as? SKScene)?.surface
  }

  open func setScale(_ scale: CGFloat) { (xScale, yScale) = (scale, scale) }

  // MARK: The tree

  open func addChild(_ node: SKNode) { insertChild(node, at: children.count) }
  open func insertChild(_ node: SKNode, at index: Int) {
    precondition(node.parent == nil, "Attempted to add a SKNode which already has a parent: \(node)")
    children.insert(node, at: index); node.parent = self
    node.eachBody { $0.detached = false; $0.owner?.moved = true }
  }
  open func removeFromParent() {
    guard let parent else { return }
    parent.children.removeAll { $0 === self }
    self.parent = nil
    eachBody { $0.leave(); $0.detached = true }
  }
  open func removeAllChildren() { for child in children { child.removeFromParent() } }
  open func removeChildren(in nodes: [SKNode]) { for node in nodes where node.parent === self { node.removeFromParent() } }
  open func move(toParent parent: SKNode) {
    let place = self.parent?.convert(position, to: parent) ?? position
    removeFromParent(); position = place; parent.addChild(self)
  }
  open func inParentHierarchy(_ parent: SKNode) -> Bool {
    var node = self.parent
    while let here = node { if here === parent { return true }; node = here.parent }
    return false
  }
  func eachBody(_ body: (SKPhysicsBody) -> Void) {
    if let physicsBody { body(physicsBody) }
    for child in children { child.eachBody(body) }
  }

  // MARK: Finding nodes

  open func childNode(withName name: String) -> SKNode? {
    var found: SKNode?
    enumerateChildNodes(withName: name) { node, stop in found = node; stop.pointee = true }
    return found
  }
  open subscript(name: String) -> [SKNode] {
    var found: [SKNode] = []
    enumerateChildNodes(withName: name) { node, _ in found.append(node) }
    return found
  }
  /// `name`, `*`, `a/b`, `..`, a leading `/` for the scene, `//` for any depth, and `[0-9]`.
  open func enumerateChildNodes(withName name: String, using block: @escaping (SKNode, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var parts: [(name: String, deep: Bool)] = [], deep = false, start: SKNode = self
    if name.hasPrefix("/") { start = scene ?? self }
    for (index, part) in name.components(separatedBy: "/").enumerated() {
      if part.isEmpty { if index > 0 { deep = true }; continue }
      parts.append((part, deep)); deep = false
    }
    var stop = ObjCBool(false), seen = Set<ObjectIdentifier>()
    func search(_ node: SKNode, _ rest: ArraySlice<(name: String, deep: Bool)>) {
      guard !stop.boolValue else { return }
      guard let part = rest.first else { if seen.insert(ObjectIdentifier(node)).inserted { block(node, &stop) }; return }
      if part.name == ".." { if let parent = node.parent { search(parent, rest.dropFirst()) }; return }
      if part.name == "." { return search(node, rest.dropFirst()) }
      for child in node.children where !stop.boolValue {
        if Self.matches(child.name, part.name) { search(child, rest.dropFirst()) }
        if part.deep { search(child, rest) }
      }
    }
    // A name that starts at the scene finds the scene itself too.
    if let first = parts.first, first.deep, start is SKScene, Self.matches(start.name, first.name) { search(start, parts.dropFirst()) }
    search(start, parts[...])
  }
  private static func matches(_ name: String?, _ pattern: String) -> Bool {
    if pattern == "*" { return true }
    guard let name else { return false }
    return pattern.contains("*") || pattern.contains("[") || pattern.contains("?") ? fnmatch(pattern, name, 0) == 0 : name == pattern
  }

  // MARK: Places

  /// From this node's space to its parent's.
  var transform: CGAffineTransform {
    var t = CGAffineTransform(translationX: position.x, y: position.y)
    if zRotation != 0 { t = t.rotated(by: zRotation) }
    return xScale == 1 && yScale == 1 ? t : t.scaledBy(x: xScale, y: yScale)
  }
  /// From this node's space to that of the scene, or of the topmost node.
  var worldTransform: CGAffineTransform {
    var t = CGAffineTransform.identity, node: SKNode? = self
    while let here = node, !(here is SKScene) { t = t.concatenating(here.transform); node = here.parent }
    return t
  }
  open func convert(_ point: CGPoint, from node: SKNode) -> CGPoint { point.applying(node.worldTransform).applying(worldTransform.inverted()) }
  open func convert(_ point: CGPoint, to node: SKNode) -> CGPoint { node.convert(point, from: self) }

  /// What the node itself shows, in its own space. Null for one that shows nothing.
  var contentBounds: CGRect { .null }
  open var frame: CGRect { contentBounds.isNull ? CGRect(origin: position, size: .zero) : contentBounds.applying(transform) }
  open func calculateAccumulatedFrame() -> CGRect {
    func bounds(_ node: SKNode) -> CGRect {
      node.children.reduce(node.contentBounds) { $1.isHidden ? $0 : $0.union(bounds($1).applying($1.transform)) }
    }
    let all = bounds(self)
    return all.isNull ? CGRect(origin: position, size: .zero) : all.applying(transform)
  }
  open func contains(_ point: CGPoint) -> Bool { calculateAccumulatedFrame().contains(point) }
  open func intersects(_ node: SKNode) -> Bool {
    func area(_ node: SKNode) -> CGRect {
      node.calculateAccumulatedFrame().applying(node.parent?.worldTransform ?? .identity)
    }
    return area(self).intersects(area(node))
  }
  func holds(_ point: CGPoint) -> Bool { contentBounds.contains(point) }
  /// The nodes under a point of this node's space, topmost first.
  open func nodes(at point: CGPoint) -> [SKNode] {
    var found: [(node: SKNode, z: CGFloat, order: Int)] = [], order = 0
    func search(_ node: SKNode, _ point: CGPoint, _ z: CGFloat) {
      order += 1
      let here = order
      for child in node.children where !child.isHidden {
        let t = child.transform
        guard abs(t.a * t.d - t.b * t.c) > 1e-12 else { continue }
        search(child, point.applying(t.inverted()), z + child.zPosition)
      }
      if node !== self, node.holds(point) { found.append((node, z, here)) }
    }
    search(self, point, 0)
    return found.sorted { ($0.z, $0.order) > ($1.z, $1.order) }.map(\.node)
  }
  open func atPoint(_ point: CGPoint) -> SKNode { nodes(at: point).first ?? self }

  // MARK: Actions

  open func run(_ action: SKAction) { start(action, key: nil, done: nil) }
  open func run(_ action: SKAction, completion block: @escaping () -> Void) { start(action, key: nil, done: block) }
  open func run(_ action: SKAction, withKey key: String) { removeAction(forKey: key); start(action, key: key, done: nil) }
  @_disfavoredOverload open func run(_ action: SKAction) async { await withCheckedContinuation { done in run(action) { done.resume() } } }
  private func start(_ action: SKAction, key: String?, done: (() -> Void)?) { running.append((key, ActionRunner(action, done: done))) }
  open func hasActions() -> Bool { !running.isEmpty }
  open func action(forKey key: String) -> SKAction? { running.first { $0.key == key }?.runner.action }
  open func removeAction(forKey key: String) { stop { $0 == key } }
  open func removeAllActions() { stop { _ in true } }
  private func stop(_ which: (String?) -> Bool) {
    for entry in running where which(entry.key) { entry.runner.cancelled = true }
    running.removeAll { which($0.key) }
  }
  func evaluateActions(_ time: Double) {
    guard !isPaused else { return }
    let time = time * Double(speed)
    for entry in running where !entry.runner.cancelled {
      guard entry.runner.step(self, time) != nil else { continue }
      running.removeAll { $0.runner === entry.runner }
      entry.runner.done?()
    }
    for child in children { child.evaluateActions(time) }
    advance(time)
  }
  /// What else changes with time, such as an emitter's particles.
  func advance(_ time: Double) {}

  func applyConstraints() {
    for constraint in constraints ?? [] where constraint.enabled { constraint.apply(self) }
    for child in children { child.applyConstraints() }
  }

  /// Draws this node alone. The context's space is the node's, with y upwards.
  func draw(_ context: CGContext, alpha: CGFloat) {}

  // MARK: Copying

  open func copy(with zone: NSZone? = nil) -> Any { let node = blank(); node.take(self); return node }
  func blank() -> SKNode { SKNode() }
  func take(_ other: SKNode) {
    (position, zPosition, zRotation, xScale, yScale) = (other.position, other.zPosition, other.zRotation, other.xScale, other.yScale)
    (alpha, isHidden, name, speed, isPaused) = (other.alpha, other.isHidden, other.name, other.speed, other.isPaused)
    (isUserInteractionEnabled, constraints) = (other.isUserInteractionEnabled, other.constraints)
    userData = other.userData?.mutableCopy() as? NSMutableDictionary
    physicsBody = other.physicsBody?.copy() as? SKPhysicsBody
    for child in other.children { if let copy = child.copy() as? SKNode { addChild(copy) } }
    for entry in other.running { running.append((entry.key, ActionRunner(entry.runner.action, done: entry.runner.done))) }
  }
}

/// Lets `SKScene(fileNamed:)` give back the class that the file names.
@preconcurrency @MainActor public protocol _SKFileLoading {}
extension _SKFileLoading {
  public init?(fileNamed name: String) {
    guard let node = SceneArchive.load(name, as: Self.self as? SKNode.Type) as? Self else { return nil }
    self = node
  }
}

extension UITouch {
  public func location(in node: SKNode) -> CGPoint { place(node) { location(in: $0) } }
  public func previousLocation(in node: SKNode) -> CGPoint { place(node) { previousLocation(in: $0) } }
  private func place(_ node: SKNode, _ point: (UIView) -> CGPoint) -> CGPoint {
    guard let scene = node.scene, let view = scene.surface else { return .zero }
    return node.convert(scene.convertPoint(fromView: point(view)), from: scene)
  }
}

@preconcurrency @MainActor open class SKCameraNode: SKNode, @unchecked Sendable {
  override func blank() -> SKNode { SKCameraNode() }
  open func contains(_ node: SKNode) -> Bool {
    guard let scene, node.scene === scene else { return false }
    let area = CGRect(x: -scene.size.width / 2, y: -scene.size.height / 2, width: scene.size.width, height: scene.size.height).applying(worldTransform)
    return node.calculateAccumulatedFrame().applying(node.parent?.worldTransform ?? .identity).intersects(area)
  }
  open func containedNodeSet() -> Set<SKNode> {
    var found = Set<SKNode>()
    func search(_ node: SKNode) { for child in node.children where child !== self { if contains(child) { found.insert(child) }; search(child) } }
    if let scene { search(scene) }
    return found
  }
}

/// Draws its children as one picture.
@preconcurrency @MainActor open class SKEffectNode: SKNode, @unchecked Sendable {
  open var shouldEnableEffects = true, shouldRasterize = false, shouldCenterFilter = true, blendMode = SKBlendMode.alpha
  open var shader: SKShader?
  override func blank() -> SKNode { let node = SKEffectNode(); node.shouldEnableEffects = shouldEnableEffects; node.blendMode = blendMode; return node }
}

/// Turns its children in space, around x, then y, then z, and shows them flat, without perspective.
@preconcurrency @MainActor open class SKTransformNode: SKNode, @unchecked Sendable {
  open var xRotation: CGFloat = 0 { didSet { if xRotation != oldValue { moved = true } } }
  open var yRotation: CGFloat = 0 { didSet { if yRotation != oldValue { moved = true } } }
  open func setEulerAngles(_ euler: vector_float3) { (xRotation, yRotation, zRotation) = (CGFloat(euler.x), CGFloat(euler.y), CGFloat(euler.z)) }
  open func eulerAngles() -> vector_float3 { .init(Float(xRotation), Float(yRotation), Float(zRotation)) }
  open func rotationMatrix() -> matrix_float3x3 { matrix_float3x3(quaternion()) }
  open func setRotationMatrix(_ m: matrix_float3x3) {
    let c = m.columns, y = asin(max(-1, min(1, -c.0.z)))
    // Looking along y, x and z turn the same way.
    setEulerAngles(abs(c.0.z) < 0.99999 ? .init(atan2(c.1.z, c.2.z), y, atan2(c.0.y, c.0.x)) : .init(atan2(-c.2.y, c.1.y), y, 0))
  }
  open func quaternion() -> simd_quatf {
    simd_quatf(angle: Float(zRotation), axis: [0, 0, 1]) * simd_quatf(angle: Float(yRotation), axis: [0, 1, 0]) * simd_quatf(angle: Float(xRotation), axis: [1, 0, 0])
  }
  open func setQuaternion(_ quaternion: simd_quatf) { setRotationMatrix(matrix_float3x3(quaternion)) }
  override var transform: CGAffineTransform {
    let c = rotationMatrix().columns
    return CGAffineTransform(a: CGFloat(c.0.x) * xScale, b: CGFloat(c.0.y) * xScale, c: CGFloat(c.1.x) * yScale, d: CGFloat(c.1.y) * yScale, tx: position.x, ty: position.y)
  }
  override func blank() -> SKNode { let node = SKTransformNode(); (node.xRotation, node.yRotation) = (xRotation, yRotation); return node }
}

/// Shows its children only where the mask is.
@preconcurrency @MainActor open class SKCropNode: SKNode, @unchecked Sendable {
  open var maskNode: SKNode?
  override func blank() -> SKNode { let node = SKCropNode(); node.maskNode = maskNode?.copy() as? SKNode; return node }
}

/// A node that is heard while its scene runs. Its place in the scene makes no difference yet.
@preconcurrency @MainActor open class SKAudioNode: SKNode, @unchecked Sendable {
  open var autoplayLooped = true, isPositional = true
  var sound: GameSound?
  /// `asked`: an action has taken over from `autoplayLooped`. `held`: the scene stands still, and the sound with it.
  var asked = false, held = false
  private var timer: Timer?
  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  public convenience init(fileNamed name: String) { self.init(); sound = GameSound.find(name).map(GameSound.init) }
  public convenience init(url: URL) { self.init(); sound = GameSound(url) }
  override func blank() -> SKNode { let node = SKAudioNode(); node.sound = sound?.copy(); (node.autoplayLooped, node.isPositional) = (autoplayLooped, isPositional); return node }
  override func advance(_ time: Double) {
    guard let sound else { return }
    if held { held = false; sound.play(looped: autoplayLooped); watch() } else if autoplayLooped, !asked { asked = true; sound.play(looped: true); watch() }
  }
  private var runs: Bool {
    guard let view = scene?.surface, (view as? SKView)?.isPaused != true, view.window != nil else { return false }
    return !sequence(first: self as SKNode, next: { $0.parent }).contains { $0.isPaused }
  }
  /// Nobody tells a node that its scene was paused or has gone, so it looks while it can be heard.
  func watch() {
    guard timer == nil else { return }
    let new = Timer(fire: Date(timeIntervalSinceNow: 0.1), interval: 0.1, repeats: true) { [weak self] timer in
      guard let self, let sound = self.sound, sound.isPlaying else { timer.invalidate(); self?.timer = nil; return }
      if !self.runs { self.held = true; sound.pause(); timer.invalidate(); self.timer = nil }
    }
    timer = new; RunLoop.main.add(new, forMode: .common)
  }
}

/// Another scene file inside this one.
@preconcurrency @MainActor open class SKReferenceNode: SKNode, @unchecked Sendable {
  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  public init(fileNamed name: String?) { super.init(); load(name) }
  func load(_ name: String?) { if let scene = name.flatMap({ SceneArchive.load($0) }) { for child in scene.children { child.removeFromParent(); addChild(child) }; didLoad(self) } }
  open func didLoad(_ node: SKNode?) {}
  override func read(_ file: SceneArchive.Object) { super.read(file); load(file.string("_referenceFileName")) }
}
