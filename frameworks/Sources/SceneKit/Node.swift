public enum SCNMovabilityHint: Int, Sendable { case fixed, movable }

open class SCNNode: NSObject, NSCopying, SCNAnimatable {
  private var isAdjusting = false
  /// What a scene file calls this node, whatever its name is. The animations in such files use it.
  var entity: String?
  open var name: String?
  /// Core Image filters for the picture of the node and what is below it
  open var filters: [CIFilter]? { didSet { Changes.note() } }
  private var kept: [String: Any] = [:]
  /// Nodes keep any value under any name. The names of their own properties don't change the properties.
  /*override*/ open func setValue(_ value: Any?, forKey key: String) { kept[key] = value }
  /*override*/ open func value(forKey key: String) -> Any? { kept[key] }
  /*override*/ open func setValue(_ value: Any?, forUndefinedKey key: String) { kept[key] = value }
  /*override*/ open func value(forUndefinedKey key: String) -> Any? { kept[key] }
#if SIM_OBJC_RUNTIME
  open override func setValue(_ value: Any?, forKeyPath keyPath: String) { setByPath(value, keyPath) }
  open override func value(forKeyPath keyPath: String) -> Any? { byPath(keyPath) }
#endif
  open var geometry: SCNGeometry? { didSet { Changes.note() } }
  open var morpher: SCNMorpher? { didSet { morpher?.owner = self; Changes.note() } }
  open var skinner: SCNSkinner? { didSet { if geometry == nil { geometry = skinner?.baseGeometry }; Changes.note() } }
  open var light: SCNLight? { didSet { Changes.note() } }
  open var camera: SCNCamera? { didSet { Changes.note() } }
  open var isHidden = false { didSet { Changes.note() } }
  open var castsShadow = true { didSet { Changes.note() } }
  open var renderingOrder = 0 { didSet { Changes.note() } }
  open var categoryBitMask = 1 { didSet { Changes.note() } }
  open var isPaused = false, movabilityHint = SCNMovabilityHint.fixed, focusBehavior = SCNNodeFocusBehavior.none
  open var constraints: [SCNConstraint]? { didSet { Changes.note() } }
  open var physicsBody: SCNPhysicsBody? { didSet { oldValue?.owner = nil; physicsBody?.owner = self; simulated = nil; Changes.note() } }
  open var physicsField: SCNPhysicsField? { didSet { if physicsField != nil { SCNPhysicsBody.exist = true }; Changes.note() } }
  /// Where physics has put it, in its parent.
  var simulated: (position: SIMD3<Float>, turn: simd_quatf)?
  private var tweens = Tweens(), place = SIMD3<Float>.zero, facing = turn(0, .zero), size = SIMD3<Float>.one, clear: Float = 1, given: SIMD3<Float>?, pivoted: simd_float4x4?
  /// An axis and an angle as they were set, and the turn they meant. An app may set the axis first and the angle after it.
  private var spun: (SIMD4<Float>, simd_quatf)?

  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  public init(geometry: SCNGeometry?) { super.init(); self.geometry = geometry }

  // MARK: Where it is

  open var simdPosition: SIMD3<Float> {
    get { place }
    set { let old = tweens.seen("p", SIMD4(place, 0)); place = newValue; if let s = simulated { facing = s.turn; given = nil; held() }; tweens.change("p", from: old) }
  }
  open var simdOrientation: simd_quatf {
    get { facing }
    set { let old = tweens.seen("o", facing.vector); facing = newValue; given = nil; if let s = simulated { place = s.position; held() }; tweens.change("o", from: old, turns: true) }
  }
  open var simdScale: SIMD3<Float> {
    get { size }
    set { let old = tweens.seen("s", SIMD4(size, 0)); size = newValue; tweens.change("s", from: old) }
  }
  /// Angles that were set are given back as they were, although others mean the same turn.
  open var simdEulerAngles: SIMD3<Float> { get { given ?? euler(facing) } set { simdOrientation = turn(euler: newValue); given = newValue } }
  open var simdRotation: SIMD4<Float> { get { if let spun, spun.1 == facing { return spun.0 }; return SIMD4(facing.spin) } set { simdOrientation = turn(newValue.w, newValue.xyz); spun = (newValue, facing) } }
  open var simdTransform: simd_float4x4 {
    get { pose.matrix }
    set { let p = newValue.parts; simdPosition = p.position; simdOrientation = p.turn; simdScale = p.scale }
  }
  open var simdPivot: simd_float4x4 { get { pivoted ?? .same } set { pivoted = newValue; Changes.note() } }
  open var position: SCNVector3 { get { SCNVector3(place) } set { simdPosition = SIMD3(newValue) } }
  open var scale: SCNVector3 { get { SCNVector3(size) } set { simdScale = SIMD3(newValue) } }
  open var eulerAngles: SCNVector3 { get { SCNVector3(simdEulerAngles) } set { simdEulerAngles = SIMD3(newValue) } }
  open var rotation: SCNVector4 { get { SCNVector4(simdRotation) } set { simdRotation = SIMD4(newValue) } }
  open var orientation: SCNQuaternion { get { SCNVector4(facing.vector) } set { let q = SIMD4<Float>(newValue); simdOrientation = simd_length_squared(q) > 0 ? simd_quatf(vector: simd_normalize(q)) : turn(0, .zero) } }
  open var transform: SCNMatrix4 { get { SCNMatrix4(simdTransform) } set { simdTransform = simd_float4x4(newValue) } }
  open var pivot: SCNMatrix4 { get { SCNMatrix4(simdPivot) } set { simdPivot = simd_float4x4(newValue) } }
  open var opacity: CGFloat {
    get { CGFloat(clear) }
    set { let old = tweens.seen("a", SIMD4(repeating: clear)); clear = Float(newValue); tweens.change("a", from: old) }
  }
  /// The app moves the node, so physics goes on from there. What the app didn't set stays as it was seen.
  private func held() { simulated = nil; physicsBody?.nodeMoved() }
  var pose: Pose { Pose(position: place, orientation: facing, scale: size, opacity: clear) }
  /// With what is animated right now.
  func seen(at time: Double) -> Pose { var p = unbent(at: time); if let bent { p.orientation = bent }; return p }
  /// Set by a constraint of a node below, which wants its joints bent
  var bent: simd_quatf?
  private func unbent(at time: Double) -> Pose {
    guard !tweens.isEmpty || !playing.isEmpty else { return simulated.map { Pose(position: $0.position, orientation: $0.turn, scale: size, opacity: clear) } ?? pose }
    var p = Pose(position: tweens.seen("p", SIMD4(place, 0), at: time).xyz, orientation: simd_quatf(vector: tweens.seen("o", facing.vector, at: time)), scale: tweens.seen("s", SIMD4(size, 0), at: time).xyz, opacity: tweens.seen("a", SIMD4(repeating: clear), at: time).x)
    for a in playing { a.apply(to: &p, at: time) }
    if let simulated { p.position = simulated.position; p.orientation = simulated.turn }
    return p
  }
  /// From this node to its parent, as drawn.
  func local(_ p: Pose) -> simd_float4x4 { pivoted.map { p.matrix * $0.inverse } ?? p.matrix }
  func drawnWorld(at time: Double) -> simd_float4x4 {
    var m = (parent?.drawnWorld(at: time) ?? .same) * seen(at: time).matrix
    // A constraint that looks for what is in the way passes this node again.
    if !isAdjusting, let all = constraints, !all.isEmpty {
      isAdjusting = true; defer { isAdjusting = false }
      for c in all where c.isEnabled { m = c.apply(m, self, time) }
    }
    return pivoted.map { m * $0.inverse } ?? m
  }

  open var simdWorldTransform: simd_float4x4 {
    get { above * pose.matrix }
    set { simdTransform = above.inverse * newValue }
  }
  /// The coordinates that the node is in. Fixed for a `presentation`, whose parent may be moving.
  private var above: simd_float4x4 { shownIn ?? parent?.world ?? .same }
  private var shownIn: simd_float4x4?
  /// The coordinates that the node's children are in.
  private var world: simd_float4x4 { above * local(pose) }
  open var worldTransform: SCNMatrix4 { SCNMatrix4(simdWorldTransform) }
  open func setWorldTransform(_ m: SCNMatrix4) { simdWorldTransform = simd_float4x4(m) }
  open var simdWorldPosition: SIMD3<Float> { get { simdWorldTransform.columns.3.xyz } set { simdPosition = above.inverse.point(newValue) } }
  open var worldPosition: SCNVector3 { get { SCNVector3(simdWorldPosition) } set { simdWorldPosition = SIMD3(newValue) } }
  open var simdWorldOrientation: simd_quatf { get { simdWorldTransform.parts.turn } set { simdOrientation = above.parts.turn.inverse * newValue } }
  open var worldOrientation: SCNQuaternion { get { SCNVector4(simdWorldOrientation.vector) } set { simdWorldOrientation = simd_quatf(vector: SIMD4(newValue)) } }
  open class var simdLocalFront: SIMD3<Float> { SIMD3(0, 0, -1) }
  open class var simdLocalUp: SIMD3<Float> { SIMD3(0, 1, 0) }
  open class var simdLocalRight: SIMD3<Float> { SIMD3(1, 0, 0) }
  open class var localFront: SCNVector3 { SCNVector3(simdLocalFront) }
  open class var localUp: SCNVector3 { SCNVector3(simdLocalUp) }
  open class var localRight: SCNVector3 { SCNVector3(simdLocalRight) }
  open var simdWorldFront: SIMD3<Float> { simdWorldOrientation.act(SCNNode.simdLocalFront) }
  open var simdWorldUp: SIMD3<Float> { simdWorldOrientation.act(SCNNode.simdLocalUp) }
  open var simdWorldRight: SIMD3<Float> { simdWorldOrientation.act(SCNNode.simdLocalRight) }
  open var worldFront: SCNVector3 { SCNVector3(simdWorldFront) }
  open var worldUp: SCNVector3 { SCNVector3(simdWorldUp) }
  open var worldRight: SCNVector3 { SCNVector3(simdWorldRight) }
  open func localTranslate(by v: SCNVector3) { simdLocalTranslate(by: SIMD3(v)) }
  open func simdLocalTranslate(by v: SIMD3<Float>) { simdPosition = simdTransform.point(v) }
  open func localRotate(by q: SCNQuaternion) { simdLocalRotate(by: simd_quatf(vector: SIMD4(q))) }
  open func simdLocalRotate(by q: simd_quatf) { simdOrientation = simdOrientation * q }
  open func rotate(by q: SCNQuaternion, aroundTarget target: SCNVector3) { simdRotate(by: simd_quatf(vector: SIMD4(q)), aroundTarget: SIMD3(target)) }
  open func simdRotate(by q: simd_quatf, aroundTarget target: SIMD3<Float>) { simdPosition = target + q.act(simdPosition - target); simdOrientation = q * simdOrientation }
  open func look(at target: SCNVector3) { look(at: target, up: SCNNode.localUp, localFront: SCNNode.localFront) }
  open func look(at target: SCNVector3, up: SCNVector3, localFront: SCNVector3) { simdLook(at: SIMD3(target), up: SIMD3(up), localFront: SIMD3(localFront)) }
  open func simdLook(at target: SIMD3<Float>) { simdLook(at: target, up: SCNNode.simdLocalUp, localFront: SCNNode.simdLocalFront) }
  open func simdLook(at target: SIMD3<Float>, up: SIMD3<Float>, localFront: SIMD3<Float>) {
    let d = target - simdWorldPosition; if simd_length(d) > 1e-6, simd_length(localFront) > 0, simd_dot(d, localFront) < 0, simd_length(simd_cross(simd_normalize(d), simd_normalize(localFront))) < 1e-6 { simdWorldOrientation = simd_quatf(angle: 0, axis: SIMD3(0, 1, 0)); return }   // as Apple's, for what lies exactly behind
    if let q = facingTurn(d, up: up, front: localFront) { simdWorldOrientation = q }
  }

  open func simdConvertPosition(_ p: SIMD3<Float>, to other: SCNNode?) -> SIMD3<Float> { let w = world.point(p); return other.map { $0.world.inverse.point(w) } ?? w }
  open func simdConvertPosition(_ p: SIMD3<Float>, from other: SCNNode?) -> SIMD3<Float> { world.inverse.point(other.map { $0.world.point(p) } ?? p) }
  open func simdConvertVector(_ v: SIMD3<Float>, to other: SCNNode?) -> SIMD3<Float> { let w = world.vector(v); return other.map { $0.world.inverse.vector(w) } ?? w }
  open func simdConvertVector(_ v: SIMD3<Float>, from other: SCNNode?) -> SIMD3<Float> { world.inverse.vector(other.map { $0.world.vector(v) } ?? v) }
  open func simdConvertTransform(_ m: simd_float4x4, to other: SCNNode?) -> simd_float4x4 { let w = world * m; return other.map { $0.world.inverse * w } ?? w }
  open func simdConvertTransform(_ m: simd_float4x4, from other: SCNNode?) -> simd_float4x4 { world.inverse * (other.map { $0.world * m } ?? m) }
  open func convertPosition(_ p: SCNVector3, to other: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertPosition(SIMD3(p), to: other)) }
  open func convertPosition(_ p: SCNVector3, from other: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertPosition(SIMD3(p), from: other)) }
  open func convertVector(_ v: SCNVector3, to other: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertVector(SIMD3(v), to: other)) }
  open func convertVector(_ v: SCNVector3, from other: SCNNode?) -> SCNVector3 { SCNVector3(simdConvertVector(SIMD3(v), from: other)) }
  open func convertTransform(_ m: SCNMatrix4, to other: SCNNode?) -> SCNMatrix4 { SCNMatrix4(simdConvertTransform(simd_float4x4(m), to: other)) }
  open func convertTransform(_ m: SCNMatrix4, from other: SCNNode?) -> SCNMatrix4 { SCNMatrix4(simdConvertTransform(simd_float4x4(m), from: other)) }

  // MARK: The tree

  open private(set) weak var parent: SCNNode?
  /// The entity of GameplayKit that this node belongs to. GameplayKit adds `entity`.
  public weak var _entity: AnyObject?
  private(set) var children: [SCNNode] = []
  weak var owner: SCNScene?
  var clouds: [Cloud] = []
  var scene: SCNScene? { parent.map { $0.scene } ?? owner }
  open var childNodes: [SCNNode] { children }
  open func addChildNode(_ child: SCNNode) { insertChildNode(child, at: children.count) }
  open func insertChildNode(_ child: SCNNode, at index: Int) {
    child.removeFromParentNode()
    children.insert(child, at: min(index, children.count)); child.parent = self; Changes.note()
  }
  open func removeFromParentNode() { guard let parent else { return }; parent.children.removeAll { $0 === self }; self.parent = nil; Changes.note() }
  open func replaceChildNode(_ old: SCNNode, with new: SCNNode) {
    guard let i = children.firstIndex(where: { $0 === old }) else { return }
    old.removeFromParentNode(); insertChildNode(new, at: i)
  }
  /// Stops when `visit` says so.
  @discardableResult func walk(_ visit: (SCNNode) -> Bool) -> Bool { for c in children { if visit(c) || c.walk(visit) { return true } }; return false }
  open func childNode(withName name: String, recursively: Bool) -> SCNNode? {
    if let c = children.first(where: { $0.name == name }) { return c }
    guard recursively else { return nil }
    for c in children { if let found = c.childNode(withName: name, recursively: true) { return found } }
    return nil
  }
  open func childNodes(passingTest test: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Bool) -> [SCNNode] {
    var out: [SCNNode] = [], stop: ObjCBool = false; walk { if test($0, &stop) { out.append($0) }; return stop.boolValue }; return out
  }
  open func enumerateChildNodes(_ block: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop: ObjCBool = false; walk { block($0, &stop); return stop.boolValue } }
  open func enumerateHierarchy(_ block: (SCNNode, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop: ObjCBool = false; block(self, &stop); if !stop.boolValue { walk { block($0, &stop); return stop.boolValue } } }

  /// A copy without children. It shares its geometry with this node, and has its class: simrewrite adds `_simMade` to an app's own ones.
  open func copy(with zone: NSZone? = nil) -> Any { let c = fresh(); take(c); return c }
  func fresh() -> SCNNode { type(of: self)._simMade() as? SCNNode ?? SCNNode() }
#if SIM_OBJC_RUNTIME
  open class func _simMade() -> Any? { (self as NSObject.Type).init() }
#else
  open class func _simMade() -> Any? { nil }
#endif
  func take(_ c: SCNNode) {
    (c.name, c.geometry, c.light, c.camera, c.isHidden, c.castsShadow, c.renderingOrder, c.categoryBitMask, c.constraints) = (name, geometry, light, camera, isHidden, castsShadow, renderingOrder, categoryBitMask, constraints); c.filters = filters; c.entity = entity
    c.morpher = morpher?.copy() as? SCNMorpher; c.skinner = skinner
    c.physicsBody = physicsBody?.copy() as? SCNPhysicsBody; c.physicsField = physicsField
    (c.place, c.facing, c.size, c.clear, c.given, c.spun, c.pivoted, c.actions, c.playing) = (place, facing, size, clear, given, spun, pivoted, [], playing)
  }
  private func asSelf(_ c: SCNNode, _ name: String) -> Self {
#if SIM_OBJC_RUNTIME
    return unsafeBitCast(c, to: Self.self)  // Swift can't cast to classes written in Objective-C
#else
    guard let c = c as? Self else { fatalError("\(name) makes a node with init(), which \(type(of: self)) doesn't have") }
    return c
#endif
  }
  /// Skins follow the copies of their bones, as far as the bones are below this node.
  open func clone() -> Self {
    let c = copy() as! SCNNode; for child in children { c.addChildNode(child.clone()) }
    var copies: [ObjectIdentifier: SCNNode] = [:], skins: [(SCNSkinner, SCNNode)] = []
    func pair(_ old: SCNNode, _ new: SCNNode) { copies[ObjectIdentifier(old)] = new; if let skinner = old.skinner { skins.append((skinner, new)) }; for (a, b) in zip(old.children, new.children) { pair(a, b) } }
    pair(self, c)
    for (skinner, node) in skins where skinner.bones.contains(where: { copies[ObjectIdentifier($0)] != nil }) { node.skinner = SCNSkinner(skinner) { copies[ObjectIdentifier($0)] ?? $0 } }
    return asSelf(c, "clone()")
  }
  /// All geometries below this node as one.
  open func flattenedClone() -> Self {
    var sources: [(SCNGeometry, simd_float4x4)] = []; let back = world.inverse
    func add(_ n: SCNNode) { if let g = n.geometry { sources.append((g, back * n.world)) }; n.children.forEach(add) }
    add(self)
    let out = Mesh(), node = fresh(); var materials: [SCNMaterial] = []
    for (g, m) in sources {
      let start = Int32(out.points.count), n = m.inverse.transpose
      out.points += g.mesh.points.map(m.point); out.normals += g.mesh.normals.map { simd_normalize(n.vector($0)) }; out.places += g.mesh.places
      for (i, part) in g.mesh.parts.enumerated() { out.parts.append(.init(type: part.type, faces: part.faces.map { $0 + start }, pointSize: part.pointSize)); materials.append(g.material(for: i) ?? SCNMaterial()) }
    }
    let shape = SCNGeometry(sources: [SCNGeometrySource(vertices: out.points.map { SCNVector3($0) }), SCNGeometrySource(normals: out.normals.map { SCNVector3($0) }), SCNGeometrySource(textureCoordinates: out.places.map { CGPoint(x: Double($0.x), y: Double($0.y)) })], elements: out.parts.map { SCNGeometryElement(indices: $0.faces, primitiveType: $0.type == .line ? .line : $0.type == .point ? .point : .triangles) })
    shape.materials = materials; node.geometry = shape; node.simdTransform = simdTransform; return asSelf(node, "flattenedClone()")
  }

  // MARK: How large it is

  /// Of this node's own geometry and everything below it, in its coordinates.
  var ownBox: (min: SIMD3<Float>, max: SIMD3<Float>)?
  var box: (min: SIMD3<Float>, max: SIMD3<Float>)? {
    if let ownBox { return ownBox }
    var out: (min: SIMD3<Float>, max: SIMD3<Float>)?
    func add(_ b: (min: SIMD3<Float>, max: SIMD3<Float>), _ m: simd_float4x4) {
      for corner in corners(b) { let p = m.point(corner); out = out.map { (simd_min($0.min, p), simd_max($0.max, p)) } ?? (p, p) }
    }
    if let g = geometry, !(g is SCNFloor), let b = g.box { add(b, .same) }
    for c in children { if let b = c.box { add(b, c.local(c.pose)) } }
    return out
  }
  open var boundingBox: (min: SCNVector3, max: SCNVector3) { get { let b = box ?? (.zero, .zero); return (SCNVector3(b.min), SCNVector3(b.max)) } set { ownBox = (SIMD3(newValue.min), SIMD3(newValue.max)); Changes.note() } }
  open var boundingSphere: (center: SCNVector3, radius: Float) { let b = box ?? (.zero, .zero); return (SCNVector3((b.min + b.max) / 2), simd_length(b.max - b.min) / 2) }

  // MARK: Actions and animations

  private(set) var actions: [(key: String?, action: SCNAction, run: Running, done: (() -> Void)?)] = []
  private(set) var playing: [Playing] = []
  private var players: [String: SCNAnimationPlayer] = [:]
  open var hasActions: Bool { !actions.isEmpty }
  open var actionKeys: [String] { actions.compactMap(\.key) }
  open func runAction(_ action: SCNAction) { runAction(action, forKey: nil, completionHandler: nil) }
  open func runAction(_ action: SCNAction, completionHandler block: (() -> Void)?) { runAction(action, forKey: nil, completionHandler: block) }
  open func runAction(_ action: SCNAction, forKey key: String?) { runAction(action, forKey: key, completionHandler: nil) }
  open func runAction(_ action: SCNAction, forKey key: String?, completionHandler block: (() -> Void)?) {
    if let key { removeAction(forKey: key) }
    actions.append((key, action, Running(action), block)); Changes.note()
  }
  open func action(forKey key: String) -> SCNAction? { actions.first { $0.key == key }?.action }
  open func removeAction(forKey key: String) { actions.removeAll { $0.key == key } }
  open func removeAllActions() { actions = [] }
  open internal(set) var audioPlayers: [SCNAudioPlayer] = []
  /// Goes on with the actions of this node and those below it. Returns whether something moves.
  func step(_ seconds: Double, at time: Double) -> Bool {
    if isPaused { return false }
    var moving = !actions.isEmpty
    if moving {
      SCNTransaction.begin(); SCNTransaction.disableActions = true; SCNTransaction.animationDuration = 0
      for one in actions where actions.contains(where: { $0.run === one.run }) && one.run.step(seconds, self) != nil {
        actions.removeAll { $0.run === one.run }; one.done?()
      }
      SCNTransaction.commit()
    }
    if !playing.isEmpty { moving = true; goOn(at: time) }
    if tweens.active(at: time) || morpher?.active(at: time) == true || light?.moving == true || camera?.moving == true || (constraints ?? []).contains(where: { $0.isEnabled && $0.moving(self, at: time) }) || geometry?.moving(at: time) == true || geometry?.materials.contains(where: { $0.moves(at: time) }) == true { moving = true }
    if !clouds.isEmpty { let m = drawnWorld(at: time), scene = scene; for c in clouds where c.step(seconds, c.frame ?? m, scene, time) { moving = true } }
    for c in children where c.step(seconds, at: time) { moving = true }
    return moving
  }

  /// Tells of what the animations came by, and takes out those that have ended.
  private func goOn(at time: Double) {
    for p in playing where !p.limb && p.leaving == nil {
      guard let i = playing.firstIndex(where: { !$0.limb && $0.leaving == nil && $0.key == p.key }) else { continue }
      for (e, back) in playing[i].events(at: time) { e.block(p.source ?? p.animation, self, back) }
      guard !p.over, p.done(at: time) else { continue }
      if p.source?.isAppliedOnCompletion == true { settle(p) }
      if p.curve.timing.removed { drop(p.key) } else if let i = playing.firstIndex(where: { !$0.limb && $0.leaving == nil && $0.key == p.key }) { playing[i].over = true }
      p.source?.animationDidStop?(p.source!, self, true); p.animation.delegate?.animationDidStop?(p.animation, finished: true)
    }
    playing.removeAll { $0.gone(at: time) }
  }
  /// The nodes stay as the animation leaves them.
  private func settle(_ p: Playing) {
    let at = (p.end ?? p.start) - 1e-4 - p.start
    func keep(_ n: SCNNode, _ c: Curve) { var q = n.pose; c.follow(at, { q.value($0) }) { q.set($0, $1) }; (n.simdPosition, n.simdOrientation, n.simdScale, n.opacity) = (q.position, q.orientation, q.scale, CGFloat(q.opacity)) }
    SCNTransaction.begin(); SCNTransaction.animationDuration = 0; defer { SCNTransaction.commit() }
    keep(self, p.curve); if p.hasLimbs { let limbs = p.curve.limbs(); for (name, n) in named(limbs.keys) { keep(n, limbs[name]!) } }
  }
  /// Starts an animation here and in the nodes that it names, in place of the one with the same key.
  private func start(_ one: Playing) {
    var p = one; drop(p.key, p.fadeIn, fades: false); let limbs = p.curve.limbs(); p.hasLimbs = !limbs.isEmpty; playing.append(p)
    if p.hasLimbs { for (name, n) in named(limbs.keys) { n.playing.append(p.limb(limbs[name]!)) } }; Changes.note()
  }
  /// Ends an animation here and in the nodes that it names, over some time or at once.
  private func drop(_ key: String?, _ seconds: Double = 0, fades: Bool = true) {
    guard let all = Optional(playing.filter { !$0.limb && $0.leaving == nil && (key == nil || $0.key == key) }), !all.isEmpty else { return }; let now = CACurrentMediaTime(), keys = Set(all.map(\.key))
    func end(_ n: SCNNode, limb: Bool) {
      if seconds <= 0 { n.playing.removeAll { $0.limb == limb && keys.contains($0.key) } } else { for i in n.playing.indices where n.playing[i].limb == limb && n.playing[i].leaving == nil && keys.contains(n.playing[i].key) { n.playing[i].leaving = (now, seconds, fades) } }
    }
    end(self, limb: false)
    if all.contains(where: \.hasLimbs) { enumerateHierarchy { n, _ in end(n, limb: true); for b in n.skinner?.bones ?? [] { end(b, limb: true) } } }
    Changes.note()
  }
  open func addAnimation(_ animation: SCNAnimationProtocol, forKey key: String?) {
    let source = animation as? SCNAnimation; guard let a = source?.made ?? (animation as? CAAnimation)?.whole() else { return }
    if let path = (a as? CAPropertyAnimation)?.keyPath, let (thing, rest) = owner(of: path) { let inner = a.whole() as! CAPropertyAnimation; inner.keyPath = rest; return thing.addAnimation(inner, forKey: key) }
    start(Playing(animation: a, start: Playing.begin(a), key: key ?? UUID().uuidString, source: source))
    source?.animationDidStart?(source!, self); a.delegate?.animationDidStart?(a)
  }
  open func removeAnimation(forKey key: String) { drop(key) }
  open func removeAnimation(forKey key: String, blendOutDuration: CGFloat) { drop(key, Double(blendOutDuration)) }
  open func removeAnimation(forKey key: String, fadeOutDuration: CGFloat) { drop(key, Double(fadeOutDuration)) }
  open func removeAllAnimations() { drop(nil); players = [:] }
  open func removeAllAnimations(withBlendOutDuration seconds: CGFloat) { drop(nil, Double(seconds)); players = [:] }
  /// It is there, and starts with `play()` or by itself unless it is paused.
  open func addAnimationPlayer(_ player: SCNAnimationPlayer, forKey key: String?) { let key = key ?? UUID().uuidString; (player.node, player.key) = (self, key); players[key] = player; if !player.paused { player.play() } }
  open func animationPlayer(forKey key: String) -> SCNAnimationPlayer? { players[key] ?? own.first { $0.key == key }.map { let p = SCNAnimationPlayer(animation: $0.source ?? SCNAnimation(caAnimation: $0.animation)); (p.node, p.key) = (self, key); p.began(at: $0.start); players[key] = p; return p } }
  func removeRunning(_ key: String, _ seconds: Double = 0) { drop(key, seconds) }
  func run(_ player: SCNAnimationPlayer, from: Double) {
    let a = player.animation.made; a.speed = Float(player.speed); a.timeOffset += from
    var p = Playing(animation: a, start: Playing.begin(a), key: player.key, source: player.animation); p.share = Float(player.blendFactor); if from > 0 { p.fadeIn = 0 }; start(p)
  }
  /// How much of an animation is seen
  func share(_ key: String, _ share: Float) {
    for i in playing.indices where playing[i].key == key { playing[i].share = share }
    enumerateHierarchy { n, _ in for i in n.playing.indices where n.playing[i].limb && n.playing[i].key == key { n.playing[i].share = share } }; Changes.note()
  }
  /// Stays where it is.
  func halt(_ key: String, at reached: Double) {
    guard let old = own.first(where: { $0.key == key }) else { return }; let a = old.animation.whole()
    a.speed = 0; a.timeOffset = reached; var p = Playing(animation: a, start: CACurrentMediaTime(), key: key, source: old.source); (p.fadeIn, p.fadeOut, p.share) = (0, 0, old.share); start(p)
  }
  /// The animations that were added here and have not been taken out
  private var own: [Playing] { playing.filter { !$0.limb && $0.leaving == nil } }
  open var animationKeys: [String] { own.map(\.key) }
  func animations(_ key: String) -> [CAAnimation] { own.filter { $0.key == key }.map(\.animation) }
  /// This node as it is seen now.
  open var presentation: SCNNode {
    if SCNIKConstraint.exist, let root = scene?.rootNode { SCNIKConstraint.solve(root, CACurrentMediaTime()) }
    let c = SCNNode(), p = seen(at: CACurrentMediaTime()); take(c); c.bent = nil; c.playing = []; c.physicsBody = nil
    (c.place, c.facing, c.size, c.clear, c.given) = (p.position, p.orientation, p.scale, p.opacity, nil); c.parent = parent
    let time = CACurrentMediaTime(), up = parent?.drawnWorld(at: time) ?? .same; c.shownIn = up
    if constraints?.isEmpty == false {
      let drawn = up.inverse * drawnWorld(at: time) * (pivoted ?? .same), q = drawn.parts; (c.place, c.facing, c.size, c.constraints) = (q.position, q.turn, q.scale, nil)
    }
    return c
  }

  // MARK: Finding what a ray meets

  open func hitTestWithSegment(from a: SCNVector3, to b: SCNVector3, options: [String: Any]? = nil) -> [SCNHitTestResult] { meet(world.point(SIMD3(a)), world.point(SIMD3(b)), options ?? [:]) }
  func meet(_ from: SIMD3<Float>, _ to: SIMD3<Float>, _ options: [String: Any]) -> [SCNHitTestResult] {
    func flag(_ o: SCNHitTestOption, _ normal: Bool) -> Bool { options[o.rawValue] as? Bool ?? (options[o.rawValue] as? NSNumber)?.boolValue ?? normal }
    let mode = (options[SCNHitTestOption.searchMode.rawValue] as? NSNumber)?.intValue ?? options[SCNHitTestOption.searchMode.rawValue] as? Int, all = mode == SCNHitTestSearchMode.all.rawValue
    let hidden = !flag(.ignoreHiddenNodes, true), both = !flag(.backFaceCulling, true), deep = !flag(.ignoreChildNodes, false), boxes = flag(.boundingBoxOnly, false)
    let mask = options[SCNHitTestOption.categoryBitMask.rawValue] as? Int ?? -1, time = CACurrentMediaTime(); var out: [(Float, SCNHitTestResult)] = []
    func visit(_ n: SCNNode, _ m: simd_float4x4) {
      if n.isHidden, !hidden { return }
      if let g = n.geometry, n.categoryBitMask & mask != 0, m.determinant != 0 {
        let (mesh, m) = n.shape(g, m, at: time), back = m.inverse, a = back.point(from), d = back.point(to) - a
        var low: Float = 0, high: Float = 1
        for i in 0..<3 {
          if d[i] == 0 { if a[i] < mesh.box.min[i] - 1e-5 || a[i] > mesh.box.max[i] + 1e-5 { high = -1 } } else {
            let p = (mesh.box.min[i] - 1e-5 - a[i]) / d[i], q = (mesh.box.max[i] + 1e-5 - a[i]) / d[i]; low = max(low, min(p, q)); high = min(high, max(p, q))
          }
        }
        if low <= high {
          var found: [(Float, SCNHitTestResult)] = []
          let turned = back.transpose
          func add(_ t: Float, _ part: Int, _ face: Int, _ normal: SIMD3<Float>, _ place: SIMD2<Float>) {
            let p = a + d * t; found.append((t, SCNHitTestResult(node: n, part: part, face: face, local: p, world: m.point(p), normal: normal, worldNormal: simd_normalize(turned.vector(normal)), model: m, place: place)))
          }
          if boxes { add(low, 0, 0, SIMD3(0, 0, 1), .zero) } else {
            for (i, part) in mesh.parts.enumerated() where part.type != .line && part.type != .point {
              let sided = g.material(for: i)?.isDoubleSided == true || both
              part.faces.withUnsafeBufferPointer { f in for j in stride(from: 0, to: f.count - 2, by: 3) {
                let (x, y, z) = (Int(f[j]), Int(f[j + 1]), Int(f[j + 2])), o = mesh.points[x], u = mesh.points[y] - o, v = mesh.points[z] - o, c = simd_cross(d, v), det = simd_dot(u, c)
                if det == 0 || (det < 0 && !sided) { continue }
                let s = a - o, p = simd_dot(s, c) / det; if p < 0 || p > 1 { continue }
                let q = simd_cross(s, u), r = simd_dot(d, q) / det, t = simd_dot(v, q) / det; if r < 0 || p + r > 1 || t < 0 || t > 1 { continue }
                let place = mesh.places[x] * (1 - p - r) + mesh.places[y] * p
                add(t, i, j / 3, simd_normalize(simd_cross(u, v)), place + mesh.places[z] * r)
              } }
            }
          }
          if all { out += found } else if let first = found.min(by: { $0.0 < $1.0 }) { out.append(first) }
        }
      }
      if deep { for c in n.children { visit(c, c.constraints?.isEmpty ?? true ? m * c.local(c.seen(at: time)) : c.drawnWorld(at: time)) } }
    }
    visit(self, drawnWorld(at: time))
    out.sort { $0.0 < $1.0 }
    return mode == SCNHitTestSearchMode.closest.rawValue || flag(.firstFoundOnly, false) ? Array(out.prefix(1).map(\.1)) : out.map(\.1)
  }
}

/// Turns `front` towards a direction with `up` as upright as it goes.
func facingTurn(_ direction: SIMD3<Float>, up: SIMD3<Float>, front: SIMD3<Float>) -> simd_quatf? {
  guard simd_length(direction) > 1e-6 else { return nil }
  func frame(_ d: SIMD3<Float>, _ up: SIMD3<Float>) -> simd_float3x3 {
    let z = simd_normalize(d); var x = simd_cross(up, z); if simd_length(x) < 1e-5 { x = simd_cross(abs(z.x) > 0.9 ? SIMD3(0, 1, 0) : SIMD3(-1, 0, 0), z) }   // straight up or down, as Apple's
    x = simd_normalize(x); return simd_float3x3(x, simd_cross(z, x), z)
  }
  return simd_quatf(frame(direction, up) * frame(front, SCNNode.simdLocalUp).transpose)
}

public struct SCNHitTestOption: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let firstFoundOnly = Self(rawValue: "kHitTestFirstFoundOnly"), sortResults = Self(rawValue: "kHitTestSortResults"), clipToZRange = Self(rawValue: "kHitTestClipToZRange"), backFaceCulling = Self(rawValue: "kHitTestBackFaceCulling")
  public static let boundingBoxOnly = Self(rawValue: "kHitTestBoundingBoxOnly"), ignoreChildNodes = Self(rawValue: "kHitTestIgnoreChildNodes"), rootNode = Self(rawValue: "kHitTestRootNode"), ignoreHiddenNodes = Self(rawValue: "kHitTestSkipHiddenNode")
  public static let categoryBitMask = Self(rawValue: "kHitTestCategoryBitMask"), searchMode = Self(rawValue: "kHitTestSearchMode"), ignoreLightArea = Self(rawValue: "kHitTestResultIgnoreLightArea")
}
public enum SCNHitTestSearchMode: Int, Sendable { case closest, all, any }
open class SCNHitTestResult: NSObject {
  public let node: SCNNode, geometryIndex: Int, faceIndex: Int, simdLocalCoordinates: SIMD3<Float>, simdWorldCoordinates: SIMD3<Float>, simdLocalNormal: SIMD3<Float>, simdWorldNormal: SIMD3<Float>, simdModelTransform: simd_float4x4
  private let place: SIMD2<Float>
  init(node: SCNNode, part: Int, face: Int, local: SIMD3<Float>, world: SIMD3<Float>, normal: SIMD3<Float>, worldNormal: SIMD3<Float>, model: simd_float4x4, place: SIMD2<Float>) {
    (self.node, geometryIndex, faceIndex, simdLocalCoordinates, simdWorldCoordinates) = (node, part, face, local, world)
    (simdLocalNormal, simdWorldNormal, simdModelTransform, self.place) = (normal, worldNormal, model, place); super.init()
  }
  open var localCoordinates: SCNVector3 { SCNVector3(simdLocalCoordinates) }
  open var worldCoordinates: SCNVector3 { SCNVector3(simdWorldCoordinates) }
  open var localNormal: SCNVector3 { SCNVector3(simdLocalNormal) }
  open var worldNormal: SCNVector3 { SCNVector3(simdWorldNormal) }
  open var modelTransform: SCNMatrix4 { SCNMatrix4(simdModelTransform) }
  open func textureCoordinates(withMappingChannel channel: Int) -> CGPoint { CGPoint(x: Double(place.x), y: Double(place.y)) }
}

// MARK: Constraints

open class SCNConstraint: NSObject, NSCopying {
  open var isEnabled = true { didSet { Changes.note() } }
  open var isIncremental = true
  private var power: Float = 1; var tweens = Tweens()
  /// How much of the constraint is seen. A transaction moves it.
  open var influenceFactor: CGFloat {
    get { CGFloat(power) }
    set { let old = tweens.seen("power", SIMD4(repeating: power)); power = Float(newValue); tweens.change("power", from: old) }
  }
  public let _moves = _SCNMoves(["influenceFactor": "power"])
  func influence(at time: Double) -> Float { max(0, min(1, _moves.seen("power", tweens.seen("power", SIMD4(repeating: power), at: time), at: time).x)) }
  /// Whether it changes something without the app
  func moving(_ node: SCNNode, at time: Double) -> Bool { let a = tweens.active(at: time), b = _moves.active(at: time); return a || b }
  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 { world }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  final func turned(_ world: simd_float4x4, _ q: simd_quatf?, _ time: Double) -> simd_float4x4 {
    guard let q else { return world }
    let p = world.parts; return simd_float4x4(position: p.position, influence(at: time) < 1 ? simd_slerp(p.turn, q, influence(at: time)) : q, scale: p.scale)
  }
}
open class SCNLookAtConstraint: SCNConstraint {
  open var target: SCNNode? { didSet { Changes.note() } }
  open var targetOffset = SCNVector3Zero, localFront = SCNNode.localFront, worldUp = SCNNode.localUp
  open var isGimbalLockEnabled = false { didSet { Changes.note() } }
  public convenience init(target: SCNNode?) { self.init(); self.target = target }
  override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    guard let target else { return world }
    let to = target.drawnWorld(at: time).point(SIMD3(targetOffset)) - world.columns.3.xyz
    if isGimbalLockEnabled { return turned(world, facingTurn(to, up: SIMD3(worldUp), front: SIMD3(localFront)), time) }
    guard simd_length(to) > 1e-6 else { return world }
    let now = world.parts.turn; return turned(world, turn(from: now.act(SIMD3(localFront)), to: to) * now, time)
  }
}
public struct SCNBillboardAxis: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let X = SCNBillboardAxis(rawValue: 1), Y = SCNBillboardAxis(rawValue: 2), Z = SCNBillboardAxis(rawValue: 4), all = SCNBillboardAxis(rawValue: 7)
}
open class SCNBillboardConstraint: SCNConstraint {
  open var freeAxes = SCNBillboardAxis.all { didSet { Changes.note() } }
  nonisolated(unsafe) static var camera = simd_float4x4.same
  override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    let camera = SCNBillboardConstraint.camera.parts.turn
    if freeAxes == .all { return turned(world, camera, time) }
    let up = simd_normalize(world.columns.1.xyz)
    if freeAxes == .Y { let back = camera.act(SIMD3(0, 0, 1)), flat = back - up * simd_dot(back, up); return turned(world, facingTurn(flat, up: up, front: SIMD3(0, 0, 1)), time) }
    if freeAxes == .X { let x = simd_normalize(world.columns.0.xyz), back = camera.act(SIMD3(0, 0, 1)), z = back - x * simd_dot(back, x); return turned(world, facingTurn(z, up: simd_cross(z, x), front: SIMD3(0, 0, 1)), time) }
    return turned(world, camera, time)
  }
}
open class SCNDistanceConstraint: SCNConstraint {
  open var target: SCNNode?, minimumDistance: CGFloat = 0, maximumDistance = CGFloat.greatestFiniteMagnitude
  public convenience init(target: SCNNode?) { self.init(); self.target = target }
  override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    guard let target else { return world }
    let t = target.drawnWorld(at: time).columns.3.xyz, d = world.columns.3.xyz - t, long = simd_length(d); guard long > 0 else { return world }
    var out = world; out.columns.3 = SIMD4(t + d / long * Float(min(max(CGFloat(long), minimumDistance), maximumDistance)), 1); return out
  }
}
open class SCNReplicatorConstraint: SCNConstraint {
  open var target: SCNNode?, replicatesOrientation = true, replicatesPosition = true, replicatesScale = true, orientationOffset = SCNVector4(0, 0, 0, 1), positionOffset = SCNVector3Zero, scaleOffset = SCNVector3(1, 1, 1)
  public convenience init(target: SCNNode?) { self.init(); self.target = target }
  override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    guard let t = target?.drawnWorld(at: time).parts else { return world }; let w = world.parts
    return simd_float4x4(position: replicatesPosition ? t.position + SIMD3(positionOffset) : w.position, replicatesOrientation ? t.turn * simd_quatf(vector: SIMD4(orientationOffset)) : w.turn, scale: replicatesScale ? t.scale * SIMD3(scaleOffset) : w.scale)
  }
}
open class SCNTransformConstraint: SCNConstraint {
  private var world = false, body: ((SCNNode, SCNMatrix4) -> SCNMatrix4)?
  public convenience init(inWorldSpace world: Bool, with block: @escaping (SCNNode, SCNMatrix4) -> SCNMatrix4) { self.init(); self.world = world; body = block }
  public class func positionConstraint(inWorldSpace world: Bool, with block: @escaping (SCNNode, SCNVector3) -> SCNVector3) -> SCNTransformConstraint {
    SCNTransformConstraint(inWorldSpace: world) { var m = $1; let p = block($0, SCNVector3(m.m41, m.m42, m.m43)); (m.m41, m.m42, m.m43) = (p.x, p.y, p.z); return m }
  }
  public class func orientationConstraint(inWorldSpace world: Bool, with block: @escaping (SCNNode, SCNQuaternion) -> SCNQuaternion) -> SCNTransformConstraint {
    SCNTransformConstraint(inWorldSpace: world) { let p = simd_float4x4($1).parts; return SCNMatrix4(simd_float4x4(position: p.position, simd_quatf(vector: SIMD4(block($0, SCNVector4(p.turn.vector)))), scale: p.scale)) }
  }
  override func apply(_ m: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    guard let body else { return m }
    if world { return simd_float4x4(body(node, SCNMatrix4(m))) }
    let up = node.parent?.drawnWorld(at: time) ?? .same; return up * simd_float4x4(body(node, SCNMatrix4(up.inverse * m)))
  }
}

/// On a phone without a keyboard nothing has focus, so only what an app asks itself matters.
extension SCNNode: UIFocusItem {
  public var canBecomeFocused: Bool { focusBehavior == .focusable }
  public var frame: CGRect { .zero }
  public var preferredFocusEnvironments: [any UIFocusEnvironment] { [] }
  public func setNeedsFocusUpdate() {}
  public func updateFocusIfNeeded() {}
  public func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool { true }
  public func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {}
  /// Whether the other one is this node or below it
  public func contains(_ environment: any UIFocusEnvironment) -> Bool {
    var next = environment as? SCNNode
    while let n = next { if n === self { return true }; next = n.parent }
    return false
  }
}
