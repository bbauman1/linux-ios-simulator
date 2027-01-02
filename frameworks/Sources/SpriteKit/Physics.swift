// Hidden from apps, which don't have Box2D's headers. Classes keep its ids as plain numbers for the same reason.
@_implementationOnly import CBox2D
import CoreGraphics
import UIKit

// Box2D works in meters and SpriteKit in points, 150 to a meter. Masses are the same in both; velocities, forces and
// impulses are counted in points.
private let ppm: CGFloat = 150
private func vec(_ p: CGPoint) -> b2Vec2 { b2Vec2(x: Float(p.x / ppm), y: Float(p.y / ppm)) }
private func vec(_ v: CGVector) -> b2Vec2 { b2Vec2(x: Float(v.dx / ppm), y: Float(v.dy / ppm)) }
private func point(_ v: b2Vec2) -> CGPoint { CGPoint(x: CGFloat(v.x) * ppm, y: CGFloat(v.y) * ppm) }

@preconcurrency @MainActor public protocol SKPhysicsContactDelegate: AnyObject {
  func didBegin(_ contact: SKPhysicsContact)
  func didEnd(_ contact: SKPhysicsContact)
}
extension SKPhysicsContactDelegate {
  public func didBegin(_ contact: SKPhysicsContact) {}
  public func didEnd(_ contact: SKPhysicsContact) {}
}
open class SKPhysicsContact: NSObject {
  public let bodyA: SKPhysicsBody, bodyB: SKPhysicsBody, contactPoint: CGPoint, contactNormal: CGVector, collisionImpulse: CGFloat
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ point: CGPoint, _ normal: CGVector, _ impulse: CGFloat) { (bodyA, bodyB, contactPoint, contactNormal, collisionImpulse) = (a, b, point, normal, impulse) }
}

@preconcurrency @MainActor open class SKPhysicsBody: NSObject, NSCopying {
  enum Shape { case circle(CGPoint, CGFloat), polygon([CGPoint]), edge(CGPoint, CGPoint)
    var area: CGFloat { switch self { case .circle(_, let r): .pi * r * r; case .polygon(let p): SpriteKit.area(p); case .edge: 0 } }
  }
  private let original: [Shape]
  private(set) var shapes: [Shape]
  /// A body grows, shrinks and flips with its node, starting from the node's scale when it got the body.
  private var start = CGPoint(x: 1, y: 1), factor = CGPoint(x: 1, y: 1)
  weak var owner: SKNode? { didSet { if let owner { start = CGPoint(x: owner.xScale, y: owner.yScale) } } }
  private func fit(_ node: SKNode) {
    let now = CGPoint(x: start.x == 0 ? 1 : node.xScale / start.x, y: start.y == 0 ? 1 : node.yScale / start.y)
    guard now != factor, now.x != 0, now.y != 0 else { return }
    factor = now
    func scaled(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * now.x, y: p.y * now.y) }
    shapes = original.map { shape in
      switch shape {
      case .circle(let c, let r): .circle(scaled(c), r * max(abs(now.x), abs(now.y)))
      case .edge(let a, let b): .edge(scaled(a), scaled(b))
      case .polygon(let p): .polygon(now.x * now.y < 0 ? p.reversed().map(scaled) : p.map(scaled))
      }
    }
    if live { for shape in made { b2DestroyShape(shape, true) }; fill() }
  }
  /// The turn of a node, without the half turn that a mirrored x looks like.
  private func turn(_ t: CGAffineTransform) -> CGFloat { let side: CGFloat = (owner?.xScale ?? 1) < 0 ? -1 : 1; return atan2(t.b * side, t.a * side) }
  /// Set when the node has left the tree. Contacts that are still to be told then have a body without a node, as in SpriteKit.
  var detached = false
  open var node: SKNode? { detached ? nil : owner }
  fileprivate weak var world: SKPhysicsWorld?
  private var bodyNumber: UInt64 = 0, shapeNumbers: [UInt64] = []
  private var body: b2BodyId { get { b2LoadBodyId(bodyNumber) } set { bodyNumber = b2StoreBodyId(newValue) } }
  private var made: [b2ShapeId] { get { shapeNumbers.map { b2LoadShapeId($0) } } set { shapeNumbers = newValue.map { b2StoreShapeId($0) } } }
  fileprivate var live: Bool { world != nil && b2Body_IsValid(body) }
  fileprivate var joined: [SKPhysicsJoint] = []

  init(_ shapes: [Shape]) { original = shapes; self.shapes = shapes; isDynamic = shapes.contains { $0.area > 0 } }
  public convenience init(circleOfRadius r: CGFloat) { self.init([.circle(.zero, r)]) }
  public convenience init(circleOfRadius r: CGFloat, center: CGPoint) { self.init([.circle(center, r)]) }
  public convenience init(rectangleOf size: CGSize) { self.init(rectangleOf: size, center: .zero) }
  public convenience init(rectangleOf size: CGSize, center: CGPoint) {
    let x = size.width / 2, y = size.height / 2
    self.init([.polygon([(-x, -y), (x, -y), (x, y), (-x, y)].map { CGPoint(x: center.x + $0.0, y: center.y + $0.1) })])
  }
  public convenience init(polygonFrom path: CGPath) {
    var p = outlines(path).first ?? []
    if p.count > 1, p.first == p.last { p.removeLast() }
    self.init(convexParts(p).map { .polygon($0) })
  }
  public convenience init(texture: SKTexture, size: CGSize) { self.init(texture.alpha.pieces(size).map { .polygon($0) }) }
  public convenience init(texture: SKTexture, alphaThreshold: Float, size: CGSize) { self.init(AlphaMask(texture.image, threshold: alphaThreshold).pieces(size).map { .polygon($0) }) }
  public convenience init(bodies: [SKPhysicsBody]) { self.init(bodies.flatMap(\.shapes)) }
  public convenience init(edgeFrom a: CGPoint, to b: CGPoint) { self.init([.edge(a, b)]) }
  public convenience init(edgeLoopFrom rect: CGRect) { self.init(edgeLoopFrom: CGPath(rect: rect, transform: nil)) }
  public convenience init(edgeLoopFrom path: CGPath) {
    self.init(outlines(path).flatMap { piece in
      zip(piece, piece.dropFirst()).map { Shape.edge($0, $1) } + (piece.first != piece.last && piece.count > 2 ? [.edge(piece.last!, piece[0])] : [])
    })
  }
  public convenience init(edgeChainFrom path: CGPath) { self.init(outlines(path).flatMap { zip($0, $0.dropFirst()).map { Shape.edge($0, $1) } }) }
  convenience init?(file: SceneArchive.Object, size: CGSize?) {
    switch Int(file.number("_shapeType") ?? 0) {
    case 1: self.init(circleOfRadius: file.number("_radius") ?? 1)
    case 2: self.init(rectangleOf: file.size("_size") ?? size ?? .zero)
    default: guard let size else { return nil }; self.init(rectangleOf: size)
    }
    isDynamic = file.flag("dynamic") ?? true; affectedByGravity = file.flag("affectedByGravity") ?? true; allowsRotation = file.flag("allowRotation") ?? true
    pinned = file.flag("pinned") ?? false; density = file.number("density") ?? 1
    friction = file.number("friction") ?? 0.2; restitution = file.number("restitution") ?? 0.2
    linearDamping = file.number("linearDamping") ?? 0.1; angularDamping = file.number("angularDamping") ?? 0.1
    func bits(_ key: String) -> UInt32? { file.number(key).map { UInt32(truncatingIfNeeded: Int64($0)) } }
    categoryBitMask = bits("categoryBitMask") ?? .max; collisionBitMask = bits("collisionBitMask") ?? .max
    contactTestBitMask = bits("intersectionTestBitMask") ?? 0; fieldBitMask = bits("fieldBitMask") ?? .max
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = SKPhysicsBody(shapes)
    (copy.isDynamic, copy.affectedByGravity, copy.allowsRotation, copy.pinned, copy.usesPreciseCollisionDetection) = (isDynamic, affectedByGravity, allowsRotation, pinned, usesPreciseCollisionDetection)
    (copy.density, copy.friction, copy.restitution, copy.linearDamping, copy.angularDamping) = (density, friction, restitution, linearDamping, angularDamping)
    (copy.categoryBitMask, copy.collisionBitMask, copy.contactTestBitMask, copy.fieldBitMask, copy.velocity, copy.angularVelocity) = (categoryBitMask, collisionBitMask, contactTestBitMask, fieldBitMask, velocity, angularVelocity)
    return copy
  }

  // MARK: Settings

  open var isDynamic = true { didSet { if live, isDynamic != oldValue { b2Body_SetType(body, kind); if isDynamic { push() } } } }
  open var affectedByGravity = true { didSet { if live { b2Body_SetGravityScale(body, affectedByGravity ? 1 : 0) } } }
  open var allowsRotation = true { didSet { if live { b2Body_SetFixedRotation(body, !allowsRotation) } } }
  open var pinned = false
  open var usesPreciseCollisionDetection = false { didSet { if live { b2Body_SetBullet(body, usesPreciseCollisionDetection) } } }
  open var density: CGFloat = 1 { didSet { if live { for shape in made { b2Shape_SetDensity(shape, Float(density), true) } } } }
  open var friction: CGFloat = 0.2 { didSet { if live { for shape in made { b2Shape_SetFriction(shape, Float(friction)) } } } }
  open var restitution: CGFloat = 0.2 { didSet { if live { for shape in made { b2Shape_SetRestitution(shape, Float(restitution)) } } } }
  open var linearDamping: CGFloat = 0.1 { didSet { if live { b2Body_SetLinearDamping(body, Float(linearDamping)) } } }
  open var angularDamping: CGFloat = 0.1 { didSet { if live { b2Body_SetAngularDamping(body, Float(angularDamping)) } } }
  open var charge: CGFloat = 0
  open var categoryBitMask: UInt32 = .max { didSet { if categoryBitMask != oldValue { refilter() } } }
  open var collisionBitMask: UInt32 = .max { didSet { if collisionBitMask != oldValue { refilter() } } }
  open var contactTestBitMask: UInt32 = 0
  open var fieldBitMask: UInt32 = .max
  /// In square meters.
  open var area: CGFloat { shapes.reduce(0) { $0 + $1.area } / (ppm * ppm) }
  open var mass: CGFloat { get { area * density } set { if area > 0 { density = newValue / area } } }
  open var isResting = false
  private var speedNow = CGVector.zero, turnNow: CGFloat = 0
  open var velocity: CGVector { get { speedNow } set { speedNow = newValue; if live { b2Body_SetLinearVelocity(body, vec(newValue)) } } }
  open var angularVelocity: CGFloat { get { turnNow } set { turnNow = newValue; if live { b2Body_SetAngularVelocity(body, Float(newValue)) } } }
  open var joints: [SKPhysicsJoint] { joined }
  open func allContactedBodies() -> [SKPhysicsBody] { world?.touching(self) ?? [] }

  private var kind: b2BodyType { isDynamic ? b2_dynamicBody : b2_staticBody }
  private func push() { b2Body_SetLinearVelocity(body, vec(speedNow)); b2Body_SetAngularVelocity(body, Float(turnNow)) }
  /// A changed filter makes Box2D look for contacts again. The masks themselves are read by the world.
  private func refilter() {
    guard live else { return }
    for shape in made { var filter = b2Shape_GetFilter(shape); filter.categoryBits ^= 1 << 40; b2Shape_SetFilter(shape, filter) }
  }

  // MARK: Pushing. Outside a scene, an impulse changes the velocity and forces do nothing.

  /// Pushes for a body that is in a scene but joins the physics only with the next frame.
  private var waiting: [(SKPhysicsBody) -> Void] = []
  /// Whether a push has to wait. Otherwise the caller does it now.
  private func waits(_ push: @escaping (SKPhysicsBody) -> Void) -> Bool {
    guard !live, owner?.scene != nil else { return false }
    if waiting.count < 100 { waiting.append(push) }
    return true
  }

  open func applyForce(_ force: CGVector) { if waits({ $0.applyForce(force) }) { return }; if live { b2Body_ApplyForceToCenter(body, vec(force), true) } }
  open func applyForce(_ force: CGVector, at place: CGPoint) { if waits({ $0.applyForce(force, at: place) }) { return }; if live { b2Body_ApplyForce(body, vec(force), vec(place), true) } }
  open func applyTorque(_ torque: CGFloat) { if waits({ $0.applyTorque(torque) }) { return }; if live { b2Body_ApplyTorque(body, Float(torque), true) } }
  open func applyImpulse(_ impulse: CGVector) {
    guard isDynamic, mass > 0 else { return }
    velocity = CGVector(dx: speedNow.dx + impulse.dx / mass, dy: speedNow.dy + impulse.dy / mass)
  }
  open func applyImpulse(_ impulse: CGVector, at place: CGPoint) {
    if waits({ $0.applyImpulse(impulse, at: place) }) { return }
    guard live else { return applyImpulse(impulse) }
    b2Body_ApplyLinearImpulse(body, vec(impulse), vec(place), true); pull()
  }
  open func applyAngularImpulse(_ impulse: CGFloat) { if waits({ $0.applyAngularImpulse(impulse) }) { return }; if live { b2Body_ApplyAngularImpulse(body, Float(impulse), true); pull() } }
  private func pull() {
    let v = b2Body_GetLinearVelocity(body)
    speedNow = CGVector(dx: CGFloat(v.x) * ppm, dy: CGFloat(v.y) * ppm); turnNow = CGFloat(b2Body_GetAngularVelocity(body))
  }

  // MARK: In the world

  fileprivate func enter(_ world: SKPhysicsWorld, _ id: b2WorldId, at t: CGAffineTransform) {
    self.world = world
    if let owner { fit(owner) }
    var def = b2DefaultBodyDef()
    def.type = kind; def.position = vec(CGPoint(x: t.tx, y: t.ty)); def.rotation = b2MakeRot(Float(turn(t)))
    def.linearVelocity = vec(speedNow); def.angularVelocity = Float(turnNow)
    def.linearDamping = Float(linearDamping); def.angularDamping = Float(angularDamping); def.gravityScale = affectedByGravity ? 1 : 0
    def.fixedRotation = !allowsRotation; def.isBullet = usesPreciseCollisionDetection
    body = b2CreateBody(id, &def)
    fill()
    let pushes = waiting; waiting = []
    for push in pushes { push(self) }
  }
  private func fill() {
    var shape = b2DefaultShapeDef()
    shape.density = Float(density); shape.material.friction = Float(friction); shape.material.restitution = Float(restitution)
    shape.enableContactEvents = true; shape.userData = Unmanaged.passUnretained(self).toOpaque()
    made = shapes.compactMap { make($0, &shape) }
  }
  private func make(_ kind: Shape, _ def: inout b2ShapeDef) -> b2ShapeId? {
    switch kind {
    case .circle(let center, let r):
      var circle = b2Circle(center: vec(center), radius: Float(max(r, 0.5) / ppm))
      return b2CreateCircleShape(body, &def, &circle)
    case .edge(let a, let b):
      guard hypot(a.x - b.x, a.y - b.y) > 0.75 else { return nil }
      var line = b2Segment(point1: vec(a), point2: vec(b))
      return b2CreateSegmentShape(body, &def, &line)
    case .polygon(let corners):
      let points = corners.map { vec($0) }
      var hull = b2ComputeHull(points, Int32(min(points.count, 8)))
      guard hull.count > 2 else { return nil }
      var polygon = b2MakePolygon(&hull, 0)
      return b2CreatePolygonShape(body, &def, &polygon)
    }
  }
  func leave() {
    guard let world else { return }
    for joint in joined { world.remove(joint) }
    world.forget(self)
    if b2Body_IsValid(body) { b2DestroyBody(body) }
    body = b2_nullBodyId; made = []; self.world = nil
  }
  fileprivate func place(_ t: CGAffineTransform) {
    if let owner { fit(owner) }
    b2Body_SetTransform(body, vec(CGPoint(x: t.tx, y: t.ty)), b2MakeRot(Float(turn(t))))
  }
  /// Gives the node its new place after a step.
  fileprivate func follow() {
    guard let node = owner else { return }
    if pinned { b2Body_SetLinearVelocity(body, b2Vec2(x: 0, y: 0)); let t = node.worldTransform; b2Body_SetTransform(body, vec(CGPoint(x: t.tx, y: t.ty)), b2Body_GetRotation(body)); speedNow = .zero; turnNow = CGFloat(b2Body_GetAngularVelocity(body)) }
    else { pull() }
    isResting = hypot(speedNow.dx, speedNow.dy) < 1 && abs(turnNow) < 0.01
    let outer = node.parent?.worldTransform ?? .identity
    if !pinned { node.position = point(b2Body_GetPosition(body)).applying(outer.inverted()) }
    let turn = remainder(angle - atan2(outer.b, outer.a) - node.zRotation, 2 * .pi)
    if abs(turn) > 1e-6 { node.zRotation += turn }
    node.moved = false
  }
  fileprivate var angle: CGFloat { CGFloat(b2Rot_GetAngle(b2Body_GetRotation(body))) }
  fileprivate func push(_ force: CGVector) { b2Body_ApplyForceToCenter(body, vec(force), true) }
  fileprivate var id: b2BodyId { body }
  fileprivate var box: CGRect {
    made.reduce(CGRect.null) { box, shape in
      let b = b2Shape_GetAABB(shape), a = point(b.lowerBound), c = point(b.upperBound)
      return box.union(CGRect(x: a.x, y: a.y, width: c.x - a.x, height: c.y - a.y))
    }
  }
  fileprivate func proxies() -> [b2ShapeProxy] {
    shapes.compactMap {
      let points: [b2Vec2], r: Float
      switch $0 {
      case .circle(let center, let radius): (points, r) = ([vec(center)], Float(radius / ppm))
      case .edge(let a, let b): (points, r) = ([vec(a), vec(b)], 0)
      case .polygon(let p): (points, r) = (p.prefix(8).map { vec($0) }, 0)
      }
      return b2MakeProxy(points, Int32(points.count), r)
    }
  }
  /// Where the two overlap, if they do.
  fileprivate func overlap(_ other: SKPhysicsBody) -> (CGPoint, CGVector)? {
    guard box.intersects(other.box) else { return nil }
    let here = b2Body_GetTransform(body), there = b2Body_GetTransform(other.body), others = other.proxies()
    for a in proxies() { for b in others {
      var input = b2DistanceInput(), cache = b2SimplexCache()
      input.proxyA = a; input.proxyB = b; input.transformA = here; input.transformB = there; input.useRadii = true
      let result = b2ShapeDistance(&input, &cache, nil, 0)
      if result.distance <= 0.0005 {
        let p = point(result.pointA), q = point(result.pointB)
        return (CGPoint(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2), CGVector(dx: CGFloat(result.normal.x), dy: CGFloat(result.normal.y)))
      }
    } }
    return nil
  }
  func holds(_ place: CGPoint) -> Bool {
    guard live else { return false }
    var input = b2DistanceInput(), cache = b2SimplexCache()
    input.proxyB = b2MakeProxy([vec(place)], 1, 0); input.transformA = b2Body_GetTransform(body); input.transformB = b2Transform_identity; input.useRadii = true
    return proxies().contains { input.proxyA = $0; return b2ShapeDistance(&input, &cache, nil, 0).distance <= 0 }
  }
  fileprivate static func of(_ shape: b2ShapeId) -> SKPhysicsBody? {
    guard b2Shape_IsValid(shape), let data = b2Shape_GetUserData(shape) else { return nil }
    return Unmanaged<SKPhysicsBody>.fromOpaque(data).takeUnretainedValue()
  }
  func collides(_ other: SKPhysicsBody) -> Bool { collisionBitMask & other.categoryBitMask != 0 || other.collisionBitMask & categoryBitMask != 0 }
  func reports(_ other: SKPhysicsBody) -> Bool { contactTestBitMask & other.categoryBitMask != 0 || other.contactTestBitMask & categoryBitMask != 0 }
}
extension CGAffineTransform {
  fileprivate func withRotation(_ angle: CGFloat) -> CGAffineTransform { CGAffineTransform(a: cos(angle), b: sin(angle), c: -sin(angle), d: cos(angle), tx: tx, ty: ty) }
}

/// Cuts a simple outline into convex parts, by triangles that are joined again where that stays convex.
func convexParts(_ outline: [CGPoint]) -> [[CGPoint]] {
  guard outline.count > 2 else { return [] }
  func turn(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGFloat { (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x) }
  var p = outline, sum: CGFloat = 0
  for i in p.indices { let a = p[i], b = p[(i + 1) % p.count]; sum += a.x * b.y - b.x * a.y }
  if sum < 0 { p.reverse() }
  func convex(_ p: [CGPoint]) -> Bool { p.indices.allSatisfy { turn(p[$0], p[($0 + 1) % p.count], p[($0 + 2) % p.count]) >= -1e-9 } }
  if convex(p) { return split(thinned(p, to: 32)) }
  var parts: [[CGPoint]] = []
  while p.count > 3 {
    let n = p.count
    let ear = p.indices.first { i in
      let a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n]
      guard turn(a, b, c) > 0 else { return false }
      return !p.contains { q in q != a && q != b && q != c && turn(a, b, q) >= 0 && turn(b, c, q) >= 0 && turn(c, a, q) >= 0 }
    } ?? 0
    parts.append([p[(ear + n - 1) % n], p[ear], p[(ear + 1) % n]]); p.remove(at: ear)
  }
  parts.append(p)
  var joined: [[CGPoint]] = []
  for part in parts {
    if let last = joined.last, last.count < 8 {
      let hull = convexHull(last + part)
      if hull.count <= 8, area(hull) - area(last) - area(part) < 1e-6 * area(hull) { joined[joined.count - 1] = hull; continue }
    }
    joined.append(part)
  }
  return joined
}

private struct Pair: Hashable {
  let a: ObjectIdentifier, b: ObjectIdentifier
  init(_ x: SKPhysicsBody, _ y: SKPhysicsBody) { let i = ObjectIdentifier(x), j = ObjectIdentifier(y); (a, b) = i < j ? (i, j) : (j, i) }
}

@preconcurrency @MainActor open class SKPhysicsWorld: NSObject {
  open var gravity = CGVector(dx: 0, dy: -9.8) { didSet { b2World_SetGravity(id, b2Vec2(x: Float(gravity.dx), y: Float(gravity.dy))) } }
  open var speed: CGFloat = 1
  open weak var contactDelegate: (any SKPhysicsContactDelegate)?
  unowned let scene: SKScene
  private let worldNumber: UInt32
  nonisolated private var id: b2WorldId { b2LoadWorldId(worldNumber) }
  private var bodies: [ObjectIdentifier: SKPhysicsBody] = [:], fields: [SKFieldNode] = []
  /// How many shapes of each pair touch, and the pairs that only overlap.
  private var touches: [Pair: (a: SKPhysicsBody, b: SKPhysicsBody, count: Int)] = [:], overlaps: [Pair: (a: SKPhysicsBody, b: SKPhysicsBody)] = [:]
  private var left = 0.0, stepping = false

  init(_ scene: SKScene) {
    self.scene = scene
    var def = b2DefaultWorldDef()
    def.gravity = b2Vec2(x: 0, y: -9.8); def.enableSleep = false; def.restitutionThreshold = 0.2
    worldNumber = b2StoreWorldId(b2CreateWorld(&def))
    super.init()
    b2World_SetCustomFilterCallback(id, { a, b, _ in
      guard let a = b2Shape_GetUserData(a), let b = b2Shape_GetUserData(b) else { return true }
      let x = UnsafeSend(Unmanaged<SKPhysicsBody>.fromOpaque(a).takeUnretainedValue()), y = UnsafeSend(Unmanaged<SKPhysicsBody>.fromOpaque(b).takeUnretainedValue())
      return MainActor.assumeIsolated { x.value.collides(y.value) }
    }, nil)
  }
  deinit { b2DestroyWorld(id) }

  func forget(_ body: SKPhysicsBody) {
    bodies[ObjectIdentifier(body)] = nil
    touches = touches.filter { $0.value.a !== body && $0.value.b !== body }
    overlaps = overlaps.filter { $0.value.a !== body && $0.value.b !== body }
  }
  func touching(_ body: SKPhysicsBody) -> [SKPhysicsBody] {
    (touches.values.map { ($0.a, $0.b) } + overlaps.values.map { ($0.a, $0.b) }).compactMap { $0.0 === body ? $0.1 : $0.1 === body ? $0.0 : nil }
  }

  func advance(_ seconds: Double) {
    // Nodes that moved, came or changed body since the last frame.
    fields = []
    func visit(_ node: SKNode, _ outer: CGAffineTransform, _ carried: Bool) {
      let isScene = node is SKScene, t = isScene ? .identity : node.transform.concatenating(outer), moved = carried || node.moved
      if let field = node as? SKFieldNode, field.isEnabled { fields.append(field) }
      if let body = node.physicsBody {
        if body.world !== self { body.leave(); body.enter(self, id, at: t); bodies[ObjectIdentifier(body)] = body }
        else if moved { body.place(t) }
      }
      node.moved = false
      for child in node.children { visit(child, t, moved && !isScene) }
    }
    visit(scene, .identity, false)
    guard !bodies.isEmpty, speed > 0 else { return }

    let step = 1.0 / 60
    left += min(seconds, 0.1) * Double(speed)
    var begun: [SKPhysicsContact] = [], ended: [SKPhysicsContact] = []
    while left >= step / 2 {
      left -= step
      for field in fields { field.push(bodies.values.filter { $0.isDynamic && $0.fieldBitMask & field.categoryBitMask != 0 }) }
      b2World_Step(id, Float(step), 4)
      collect(&begun, &ended)
    }
    for body in bodies.values where body.isDynamic { body.follow() }
    for contact in begun { contactDelegate?.didBegin(contact) }
    for contact in ended { contactDelegate?.didEnd(contact) }
  }

  private func collect(_ begun: inout [SKPhysicsContact], _ ended: inout [SKPhysicsContact]) {
    let events = b2World_GetContactEvents(id)
    for i in 0..<Int(events.beginCount) {
      let event = events.beginEvents[i]
      guard let a = SKPhysicsBody.of(event.shapeIdA), let b = SKPhysicsBody.of(event.shapeIdB) else { continue }
      let pair = Pair(a, b), count = touches[pair]?.count ?? 0
      touches[pair] = (a, b, count + 1)
      guard count == 0, a.reports(b) else { continue }
      let m = event.manifold, n = CGVector(dx: CGFloat(m.normal.x), dy: CGFloat(m.normal.y))
      let v = m.points.0.normalVelocity, masses = [a, b].filter(\.isDynamic).map { 1 / max($0.mass, 1e-6) }.reduce(0, +)
      begun.append(SKPhysicsContact(a, b, point(m.points.0.point), n, masses > 0 ? CGFloat(abs(v)) * ppm / masses : 0))
    }
    for i in 0..<Int(events.endCount) {
      let event = events.endEvents[i]
      guard let a = SKPhysicsBody.of(event.shapeIdA), let b = SKPhysicsBody.of(event.shapeIdB) else { continue }
      let pair = Pair(a, b)
      guard let count = touches[pair]?.count else { continue }
      if count > 1 { touches[pair]?.count = count - 1; continue }
      touches[pair] = nil
      if a.reports(b) { ended.append(SKPhysicsContact(a, b, .zero, .zero, 0)) }
    }
    // Bodies that report each other but pass through each other. Box2D knows nothing of these.
    let testing = bodies.values.filter { $0.contactTestBitMask != 0 }
    for a in testing { for b in bodies.values where a !== b && (a.isDynamic || b.isDynamic) && a.contactTestBitMask & b.categoryBitMask != 0 && !a.collides(b) {
      let pair = Pair(a, b)
      if let (place, normal) = a.overlap(b) {
        if overlaps[pair] == nil { overlaps[pair] = (a, b); begun.append(SKPhysicsContact(a, b, place, normal, 0)) }
      }
    } }
    for (pair, two) in overlaps where two.a.overlap(two.b) == nil {
      overlaps[pair] = nil
      ended.append(SKPhysicsContact(two.a, two.b, .zero, .zero, 0))
    }
  }

  // MARK: Joints

  open func add(_ joint: SKPhysicsJoint) {
    advance(0)  // bodies that were just added
    guard !joint.exists, joint.bodyA.live, joint.bodyB.live else { return }
    joint.make(id); joint.bodyA.joined.append(joint); joint.bodyB.joined.append(joint)
  }
  open func remove(_ joint: SKPhysicsJoint) {
    joint.destroy()
    for body in [joint.bodyA, joint.bodyB] { body.joined.removeAll { $0 === joint } }
  }
  open func removeAllJoints() { for body in bodies.values { for joint in body.joined { remove(joint) } } }

  // MARK: Questions

  open func body(at point: CGPoint) -> SKPhysicsBody? { bodies.values.first { $0.holds(point) } }
  open func body(in rect: CGRect) -> SKPhysicsBody? { bodies.values.first { $0.box.intersects(rect) } }
  open func body(alongRayStart start: CGPoint, end: CGPoint) -> SKPhysicsBody? {
    let result = b2World_CastRayClosest(id, vec(start), vec(CGPoint(x: end.x - start.x, y: end.y - start.y)), b2DefaultQueryFilter())
    return result.hit ? SKPhysicsBody.of(result.shapeId) : nil
  }
  open func enumerateBodies(at point: CGPoint, using block: @escaping (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { tell(bodies.values.filter { $0.holds(point) }, block) }
  open func enumerateBodies(in rect: CGRect, using block: @escaping (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { tell(bodies.values.filter { $0.box.intersects(rect) }, block) }
  private func tell(_ found: [SKPhysicsBody], _ block: (SKPhysicsBody, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop = ObjCBool(false); for body in found where !stop.boolValue { block(body, &stop) } }
  open func enumerateBodies(alongRayStart start: CGPoint, end: CGPoint, using block: @escaping (SKPhysicsBody, CGPoint, CGVector, UnsafeMutablePointer<ObjCBool>) -> Void) {
    final class Hits { var all: [(SKPhysicsBody, b2Vec2, b2Vec2)] = [] }
    let hits = Hits()
    _ = b2World_CastRay(id, vec(start), vec(CGPoint(x: end.x - start.x, y: end.y - start.y)), b2DefaultQueryFilter(), { shape, place, normal, _, context in
      let hits = UnsafeSend(Unmanaged<Hits>.fromOpaque(context!).takeUnretainedValue())
      return MainActor.assumeIsolated { if let body = SKPhysicsBody.of(shape) { hits.value.all.append((body, place, normal)) }; return 1 }
    }, Unmanaged.passUnretained(hits).toOpaque())
    var stop = ObjCBool(false)
    for (body, place, normal) in hits.all where !stop.boolValue { block(body, point(place), CGVector(dx: CGFloat(normal.x), dy: CGFloat(normal.y)), &stop) }
  }
  open func sampleFields(at position: SIMD3<Float>) -> SIMD3<Float> { .zero }
  /// For `showsPhysics`.
  var outlinesNow: [(CGAffineTransform, SKPhysicsBody)] { bodies.values.compactMap { body in body.node.map { ($0.worldTransform.withRotation(body.angle), body) } } }
}

@preconcurrency @MainActor open class SKPhysicsJoint: NSObject {
  open var bodyA: SKPhysicsBody, bodyB: SKPhysicsBody
  open var reactionForce: CGVector { guard exists else { return .zero }; let f = b2Joint_GetConstraintForce(joint); return CGVector(dx: CGFloat(f.x) * ppm, dy: CGFloat(f.y) * ppm) }
  open var reactionTorque: CGFloat { exists ? CGFloat(b2Joint_GetConstraintTorque(joint)) : 0 }
  private var jointNumber: UInt64 = 0
  private var joint: b2JointId { get { b2LoadJointId(jointNumber) } set { jointNumber = b2StoreJointId(newValue) } }
  var exists: Bool { b2Joint_IsValid(joint) }
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody) { (bodyA, bodyB) = (a, b) }
  fileprivate func create(_ world: b2WorldId) -> b2JointId { b2_nullJointId }
  fileprivate func make(_ world: b2WorldId) { joint = create(world) }
  func destroy() { if exists { b2DestroyJoint(joint) }; joint = b2_nullJointId }
  /// Makes the joint again after a setting changed.
  func renew() { if exists, let world = bodyA.world { world.remove(self); world.add(self) } }
  fileprivate func local(_ body: SKPhysicsBody, _ place: CGPoint) -> b2Vec2 { b2Body_GetLocalPoint(body.id, vec(place)) }
  fileprivate var turn: Float { Float(bodyB.angle - bodyA.angle) }
}
open class SKPhysicsJointPin: SKPhysicsJoint {
  private let anchor: CGPoint
  open var shouldEnableLimits = false { didSet { renew() } }
  open var lowerAngleLimit: CGFloat = 0 { didSet { renew() } }
  open var upperAngleLimit: CGFloat = 0 { didSet { renew() } }
  open var frictionTorque: CGFloat = 0 { didSet { renew() } }
  open var rotationSpeed: CGFloat = 0 { didSet { renew() } }
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ anchor: CGPoint) { self.anchor = anchor; super.init(a, b) }
  open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor: CGPoint) -> SKPhysicsJointPin { SKPhysicsJointPin(a, b, anchor) }
  fileprivate override func create(_ world: b2WorldId) -> b2JointId {
    var def = b2DefaultRevoluteJointDef()
    def.bodyIdA = bodyA.id; def.bodyIdB = bodyB.id; def.localAnchorA = local(bodyA, anchor); def.localAnchorB = local(bodyB, anchor); def.referenceAngle = turn
    def.enableLimit = shouldEnableLimits; def.lowerAngle = Float(lowerAngleLimit); def.upperAngle = Float(max(lowerAngleLimit, upperAngleLimit))
    def.enableMotor = frictionTorque > 0 || rotationSpeed != 0; def.maxMotorTorque = Float(rotationSpeed != 0 ? max(frictionTorque, 1000) : frictionTorque); def.motorSpeed = Float(rotationSpeed)
    return b2CreateRevoluteJoint(world, &def)
  }
}
open class SKPhysicsJointFixed: SKPhysicsJoint {
  private let anchor: CGPoint
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ anchor: CGPoint) { self.anchor = anchor; super.init(a, b) }
  open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor: CGPoint) -> SKPhysicsJointFixed { SKPhysicsJointFixed(a, b, anchor) }
  fileprivate override func create(_ world: b2WorldId) -> b2JointId {
    var def = b2DefaultWeldJointDef()
    def.bodyIdA = bodyA.id; def.bodyIdB = bodyB.id; def.localAnchorA = local(bodyA, anchor); def.localAnchorB = local(bodyB, anchor); def.referenceAngle = turn
    return b2CreateWeldJoint(world, &def)
  }
}
open class SKPhysicsJointSpring: SKPhysicsJoint {
  private let anchors: (CGPoint, CGPoint)
  open var damping: CGFloat = 0 { didSet { renew() } }
  open var frequency: CGFloat = 0 { didSet { renew() } }
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ x: CGPoint, _ y: CGPoint) { anchors = (x, y); super.init(a, b) }
  open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchorA: CGPoint, anchorB: CGPoint) -> SKPhysicsJointSpring { SKPhysicsJointSpring(a, b, anchorA, anchorB) }
  fileprivate override func create(_ world: b2WorldId) -> b2JointId {
    var def = b2DefaultDistanceJointDef()
    def.bodyIdA = bodyA.id; def.bodyIdB = bodyB.id; def.localAnchorA = local(bodyA, anchors.0); def.localAnchorB = local(bodyB, anchors.1)
    def.length = Float(max(hypot(anchors.0.x - anchors.1.x, anchors.0.y - anchors.1.y) / ppm, 0.005)); def.enableSpring = frequency > 0; def.hertz = Float(frequency); def.dampingRatio = Float(damping)
    return b2CreateDistanceJoint(world, &def)
  }
}
open class SKPhysicsJointLimit: SKPhysicsJoint {
  private let anchors: (CGPoint, CGPoint)
  open var maxLength: CGFloat { didSet { renew() } }
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ x: CGPoint, _ y: CGPoint) { anchors = (x, y); maxLength = hypot(x.x - y.x, x.y - y.y); super.init(a, b) }
  open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchorA: CGPoint, anchorB: CGPoint) -> SKPhysicsJointLimit { SKPhysicsJointLimit(a, b, anchorA, anchorB) }
  fileprivate override func create(_ world: b2WorldId) -> b2JointId {
    var def = b2DefaultDistanceJointDef()
    def.bodyIdA = bodyA.id; def.bodyIdB = bodyB.id; def.localAnchorA = local(bodyA, anchors.0); def.localAnchorB = local(bodyB, anchors.1)
    def.length = Float(max(maxLength / ppm, 0.005)); def.enableSpring = true; def.hertz = 0; def.enableLimit = true; def.minLength = 0; def.maxLength = def.length
    return b2CreateDistanceJoint(world, &def)
  }
}
open class SKPhysicsJointSliding: SKPhysicsJoint {
  private let anchor: CGPoint, axis: CGVector
  open var shouldEnableLimits = false { didSet { renew() } }
  open var lowerDistanceLimit: CGFloat = 0 { didSet { renew() } }
  open var upperDistanceLimit: CGFloat = 0 { didSet { renew() } }
  init(_ a: SKPhysicsBody, _ b: SKPhysicsBody, _ anchor: CGPoint, _ axis: CGVector) { self.anchor = anchor; self.axis = axis; super.init(a, b) }
  open class func joint(withBodyA a: SKPhysicsBody, bodyB b: SKPhysicsBody, anchor: CGPoint, axis: CGVector) -> SKPhysicsJointSliding { SKPhysicsJointSliding(a, b, anchor, axis) }
  fileprivate override func create(_ world: b2WorldId) -> b2JointId {
    var def = b2DefaultPrismaticJointDef()
    let long = max(hypot(axis.dx, axis.dy), 1e-6)
    def.bodyIdA = bodyA.id; def.bodyIdB = bodyB.id; def.localAnchorA = local(bodyA, anchor); def.localAnchorB = local(bodyB, anchor); def.referenceAngle = turn
    def.localAxisA = b2Body_GetLocalVector(bodyA.id, b2Vec2(x: Float(axis.dx / long), y: Float(axis.dy / long)))
    def.enableLimit = shouldEnableLimits; def.lowerTranslation = Float(lowerDistanceLimit / ppm); def.upperTranslation = Float(max(lowerDistanceLimit, upperDistanceLimit) / ppm)
    return b2CreatePrismaticJoint(world, &def)
  }
}

/// A region that pushes bodies.
@preconcurrency @MainActor open class SKFieldNode: SKNode {
  enum Kind { case none, linear(SIMD3<Float>), radial, spring, drag, vortex, noise, electric, magnetic, picture([UInt8], Int, Int, CGSize), velocity(SIMD3<Float>), custom(SKFieldForceEvaluator) }
  var kind = Kind.none
  open var isEnabled = true, isExclusive = false, strength: Float = 1, falloff: Float = 0, minimumRadius: Float = 0.001, categoryBitMask: UInt32 = .max
  open var animationSpeed: Float = 0, smoothness: Float = 0, direction = SIMD3<Float>(), region: SKRegion?, texture: SKTexture?
  private class func make(_ kind: Kind) -> SKFieldNode { let node = SKFieldNode(); node.kind = kind; return node }
  open class func linearGravityField(withVector direction: SIMD3<Float>) -> SKFieldNode { make(.linear(direction)) }
  open class func radialGravityField() -> SKFieldNode { make(.radial) }
  open class func springField() -> SKFieldNode { make(.spring) }
  open class func dragField() -> SKFieldNode { make(.drag) }
  open class func vortexField() -> SKFieldNode { make(.vortex) }
  open class func velocityField(withVector direction: SIMD3<Float>) -> SKFieldNode { make(.velocity(direction)) }
  open class func noiseField(withSmoothness smoothness: CGFloat, animationSpeed speed: CGFloat) -> SKFieldNode { make(.noise) }
  open class func turbulenceField(withSmoothness smoothness: CGFloat, animationSpeed speed: CGFloat) -> SKFieldNode { make(.noise) }
  open class func customField(evaluationBlock block: @escaping SKFieldForceEvaluator) -> SKFieldNode { make(.custom(block)) }
  open class func electricField() -> SKFieldNode { let node = make(.electric); node.falloff = 2; return node }
  open class func magneticField() -> SKFieldNode { let node = make(.magnetic); node.falloff = 2; return node }
  /// The pixels are ways to go, and the field is as large as the picture.
  open class func velocityField(with velocityTexture: SKTexture) -> SKFieldNode {
    guard let image = velocityTexture.image, let bytes = SKTexture.bytes(image) else { return make(.none) }
    let node = make(.picture(bytes, image.width, image.height, velocityTexture.size())); node.texture = velocityTexture; node.region = SKRegion(size: velocityTexture.size()); return node
  }
  override func blank() -> SKNode { SKFieldNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKFieldNode else { return }
    (kind, strength, falloff, region) = (other.kind, other.strength, other.falloff, other.region)
  }

  func push(_ bodies: [SKPhysicsBody]) {
    let back = worldTransform.inverted(), out = worldTransform
    for body in bodies {
      guard let node = body.node, let scene = node.scene else { continue }
      let place = node.convert(.zero, to: scene).applying(back)
      if let region, !region.contains(place) { continue }
      let far = max(hypot(place.x, place.y) / ppm, CGFloat(minimumRadius)), s = CGFloat(strength) * (falloff == 0 ? 1 : pow(far, -CGFloat(falloff)))
      let way = CGVector(dx: -place.x / ppm / far, dy: -place.y / ppm / far), v = body.velocity, m = body.mass
      var force: CGVector  // in newtons, the way SpriteKit counts them here
      switch kind {
      case .none: continue
      case .linear(let d): force = CGVector(dx: CGFloat(d.x) * s * m, dy: CGFloat(d.y) * s * m)
      case .radial: force = CGVector(dx: way.dx * s * m, dy: way.dy * s * m)
      case .spring: force = CGVector(dx: way.dx * far * s, dy: way.dy * far * s)
      case .drag: force = CGVector(dx: -v.dx / ppm * s, dy: -v.dy / ppm * s)
      case .vortex: force = CGVector(dx: -way.dy * s * m, dy: way.dx * s * m)
      case .noise: force = CGVector(dx: .random(in: -1...1) * s * m, dy: .random(in: -1...1) * s * m)
      case .velocity(let d): body.velocity = CGVector(dx: CGFloat(d.x) * s, dy: CGFloat(d.y) * s); continue
      case .electric: force = CGVector(dx: way.dx * s * body.charge, dy: way.dy * s * body.charge)
      // Across the way that the body goes, as with a field that points at the viewer
      case .magnetic: force = CGVector(dx: -v.dy / ppm * s * body.charge, dy: v.dx / ppm * s * body.charge)
      case .picture(let bytes, let w, let h, let size):
        let x = min(max(Int((place.x / size.width + 0.5) * CGFloat(w)), 0), w - 1), y = min(max(Int((0.5 - place.y / size.height) * CGFloat(h)), 0), h - 1), i = (y * w + x) * 4
        body.velocity = CGVector(dx: (CGFloat(bytes[i]) / 127.5 - 1) * s * ppm, dy: (CGFloat(bytes[i + 1]) / 127.5 - 1) * s * ppm); continue
      case .custom(let f):
        let r = f(SIMD3(Float(place.x), Float(place.y), 0), SIMD3(Float(v.dx), Float(v.dy), 0), Float(m), Float(body.charge), 1 / 60)
        force = CGVector(dx: CGFloat(r.x), dy: CGFloat(r.y))
      }
      let turned = CGPoint(x: force.dx, y: force.dy).applying(CGAffineTransform(a: out.a, b: out.b, c: out.c, d: out.d, tx: 0, ty: 0))
      force = CGVector(dx: turned.x * ppm, dy: turned.y * ppm)
      body.push(force)
    }
  }
}
public typealias SKFieldForceEvaluator = (SIMD3<Float>, SIMD3<Float>, Float, Float, TimeInterval) -> SIMD3<Float>
open class SKRegion: NSObject {
  public let path: CGPath?
  private let test: (CGPoint) -> Bool
  public init(radius: Float) { path = CGPath(ellipseIn: CGRect(x: -CGFloat(radius), y: -CGFloat(radius), width: 2 * CGFloat(radius), height: 2 * CGFloat(radius)), transform: nil); test = { hypot($0.x, $0.y) <= CGFloat(radius) } }
  public init(size: CGSize) { path = CGPath(rect: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height), transform: nil); test = { abs($0.x) <= size.width / 2 && abs($0.y) <= size.height / 2 } }
  public init(path: CGPath) { self.path = path; test = { path.contains($0) } }
  open class func infinite() -> SKRegion { SKRegion(size: CGSize(width: 1e9, height: 1e9)) }
  private init(_ test: @escaping (CGPoint) -> Bool) { path = nil; self.test = test }
  open func inverse() -> SKRegion { let test = test; return SKRegion { !test($0) } }
  open func byUnion(with region: SKRegion) -> SKRegion { let a = test, b = region.test; return SKRegion { a($0) || b($0) } }
  open func byDifference(from region: SKRegion) -> SKRegion { let a = test, b = region.test; return SKRegion { a($0) && !b($0) } }
  open func byIntersection(with region: SKRegion) -> SKRegion { let a = test, b = region.test; return SKRegion { a($0) && b($0) } }
  open func contains(_ point: CGPoint) -> Bool { test(point) }
}
