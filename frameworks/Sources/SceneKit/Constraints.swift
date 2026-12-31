import Foundation
import QuartzCore
import simd

/// Bends the joints between a root and this node, a hand or a foot for example, until the node is at a place in the scene.
open class SCNIKConstraint: SCNConstraint {
  open private(set) var chainRootNode: SCNNode
  private var limits: [ObjectIdentifier: CGFloat] = [:]
  nonisolated(unsafe) static var exist = false
  public init(chainRootNode: SCNNode) { self.chainRootNode = chainRootNode; super.init(); SCNIKConstraint.exist = true }
  public required init?(coder: NSCoder) { nil }
  open class func inverseKinematicsConstraint(chainRootNode: SCNNode) -> Self { unsafeDowncast(SCNIKConstraint(chainRootNode: chainRootNode), to: self) }
  private var aim = SIMD3<Float>.zero
  /// In the scene's coordinates. A transaction moves it.
  open var targetPosition: SCNVector3 {
    get { SCNVector3(aim) }
    set { let old = tweens.seen("aim", SIMD4(aim, 0)); aim = SIMD3(newValue); tweens.change("aim", from: old) }
  }
  /// In degrees, away from the joint's own orientation.
  open func maxAllowedRotationAngle(forJoint node: SCNNode) -> CGFloat { limits[ObjectIdentifier(node)] ?? 180 }
  open func setMaxAllowedRotationAngle(_ angle: CGFloat, forJoint node: SCNNode) { limits[ObjectIdentifier(node)] = angle; Changes.note() }

  /// Works out all bent joints below a node, before a picture is taken.
  static func solve(_ root: SCNNode, _ time: Double) {
    guard exist else { return }
    var ends: [(SCNNode, SCNIKConstraint)] = []
    func visit(_ n: SCNNode) { n.bent = nil; for c in n.constraints ?? [] where c.isEnabled { if let c = c as? SCNIKConstraint { ends.append((n, c)) } }; for c in n.childNodes { visit(c) } }
    visit(root); for (node, c) in ends { c.bend(node, time) }
  }
  private func bend(_ end: SCNNode, _ time: Double) {
    var joints: [SCNNode] = [], at = end.parent
    while let n = at { joints.append(n); if n === chainRootNode { break }; at = n.parent }
    let power = influence(at: time); guard joints.last === chainRootNode, power > 0 else { return }
    let base = chainRootNode.parent?.drawnWorld(at: time) ?? .same, tip = end.seen(at: time).position, goal = tweens.seen("aim", SIMD4(aim, 0), at: time).xyz
    let own = joints.map { $0.seen(at: time) }; var turns = own.map(\.orientation)
    /// The world of each joint, from the root down
    func worlds() -> [simd_float4x4] {
      var out = Array(repeating: simd_float4x4.same, count: joints.count), m = base
      for i in joints.indices.reversed() { var p = own[i]; p.orientation = turns[i]; out[i] = m * p.matrix; m = m * joints[i].local(p) }
      return out
    }
    func place(_ i: Int, _ all: [simd_float4x4]) -> SIMD3<Float> { (all[i] * (joints[i].simdPivot.inverse)).point(tip) }
    var close = Float.infinity
    for _ in 0..<40 {
      for i in joints.indices {
        let all = worlds(), hand = place(0, all), middle = all[i].columns.3.xyz, from = hand - middle, to = goal - middle
        guard simd_length_squared(from) > 1e-12, simd_length_squared(to) > 1e-12 else { continue }
        let up = i + 1 < joints.count ? (all[i + 1] * joints[i + 1].simdPivot.inverse).parts.turn : base.parts.turn
        var q = up.inverse * turn(from: from, to: to) * up * turns[i]
        let most = Float(maxAllowedRotationAngle(forJoint: joints[i])) * .pi / 180
        if most < .pi { var off = q * own[i].orientation.inverse; if off.real < 0 { off = simd_quatf(vector: -off.vector) }; if off.angle > most { q = simd_quatf(angle: most, axis: off.axis) * own[i].orientation } }
        turns[i] = simd_normalize(q)
      }
      let left = simd_length(place(0, worlds()) - goal); if left < 1e-4 || abs(close - left) < 1e-6 { break }; close = left
    }
    for i in joints.indices { joints[i].bent = power < 1 ? simd_slerp(own[i].orientation, turns[i], power) : turns[i] }
  }
}

/// A constraint that has to know where its node was before.
open class _SCNMovingConstraint: SCNConstraint {
  struct Past { var time: Double, place: SIMD3<Float>, speed = SIMD3<Float>.zero, settled = false }
  private var past: [ObjectIdentifier: Past] = [:]
  func next(_ goal: SIMD3<Float>, _ past: Past, _ seconds: Float, _ node: SCNNode, _ time: Double) -> (SIMD3<Float>, SIMD3<Float>) { (goal, .zero) }
  final override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    let id = ObjectIdentifier(node), goal = world.columns.3.xyz; var now = past[id] ?? Past(time: time, place: goal)
    let seconds = Float(time - now.time)
    if seconds > 0 {
      let (place, speed) = next(goal, now, min(seconds, 0.1), node, time)
      now = Past(time: time, place: place, speed: speed, settled: simd_length(place - now.place) < 1e-5 && simd_length(speed) < 1e-4)
    }
    past[id] = now; let power = influence(at: time)
    var out = world; out.columns.3 = SIMD4(goal + (now.place - goal) * power, 1); return out
  }
  override func moving(_ node: SCNNode, at time: Double) -> Bool { super.moving(node, at: time) || past[ObjectIdentifier(node)].map { !$0.settled } ?? true }
}
/// Lets a node follow softly, with a largest speed and a largest change of speed.
open class SCNAccelerationConstraint: _SCNMovingConstraint {
  open var maximumLinearAcceleration = CGFloat.greatestFiniteMagnitude, maximumLinearVelocity = CGFloat.greatestFiniteMagnitude, decelerationDistance: CGFloat = 0, damping: CGFloat = 0.1
  override func next(_ goal: SIMD3<Float>, _ past: Past, _ dt: Float, _ node: SCNNode, _ time: Double) -> (SIMD3<Float>, SIMD3<Float>) {
    let way = goal - past.place, far = simd_length(way); if far < 1e-6, simd_length(past.speed) < 1e-4 { return (goal, .zero) }
    var want = way / dt, most = Float(min(maximumLinearVelocity, 1e30)); if decelerationDistance > 0, far < Float(decelerationDistance) { most = min(most, simd_length(want)) * far / Float(decelerationDistance) }
    if simd_length(want) > most { want = simd_normalize(want) * most }
    var change = want - past.speed; let power = Float(min(maximumLinearAcceleration, 1e30)) * dt; if simd_length(change) > power { change = simd_normalize(change) * power }
    let speed = (past.speed + change) * max(0, 1 - Float(damping)); return (past.place + speed * dt, speed)
  }
}
/// Lets a node slide along what it runs into, like a ball of some radius.
open class SCNSliderConstraint: _SCNMovingConstraint {
  open var collisionCategoryBitMask = 0, radius: CGFloat = 1, offset = SCNVector3Zero
  override func next(_ goal: SIMD3<Float>, _ past: Past, _ dt: Float, _ node: SCNNode, _ time: Double) -> (SIMD3<Float>, SIMD3<Float>) {
    var place = past.place; let off = SIMD3<Float>(offset), r = Float(radius); guard let root = node.scene?.rootNode, collisionCategoryBitMask != 0 else { return (goal, .zero) }
    for _ in 0..<4 {
      let way = goal - place, far = simd_length(way); if far < 1e-6 { break }
      let from = place + off, d = way / far
      guard let hit = root.meetOthers(from, from + d * (far + r), [node], mask: collisionCategoryBitMask) else { place = goal; break }
      let n = hit.simdWorldNormal, gap = max(0, simd_dot(from - hit.simdWorldCoordinates, n) - r), into = -simd_dot(d, n)
      if into <= 1e-4 { place = goal; break }
      let step = min(far, gap / into); place += d * step; if step >= far { break }
      // The rest of the way goes along the wall.
      let rest = goal - place, along = rest - n * simd_dot(rest, n); if simd_length(along) < 1e-6 { break }
      if root.meetOthers(place + off, place + off + along + simd_normalize(along) * r, [node], mask: collisionCategoryBitMask) == nil { place += along; break }
      place += along * 0.25
    }
    return (place, .zero)
  }
}

public protocol SCNAvoidOccluderConstraintDelegate: NSObjectProtocol {
  func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, shouldAvoidOccluder occluder: SCNNode, for node: SCNNode) -> Bool
  func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, didAvoidOccluder occluder: SCNNode, for node: SCNNode)
}
extension SCNAvoidOccluderConstraintDelegate {
  public func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, shouldAvoidOccluder occluder: SCNNode, for node: SCNNode) -> Bool { true }
  public func avoidOccluderConstraint(_ constraint: SCNAvoidOccluderConstraint, didAvoidOccluder occluder: SCNNode, for node: SCNNode) {}
}
/// Moves a node, mostly a camera, in front of what stands between it and its target.
open class SCNAvoidOccluderConstraint: SCNConstraint {
  open weak var delegate: (any SCNAvoidOccluderConstraintDelegate)?
  open var target: SCNNode? { didSet { Changes.note() } }
  open var occluderCategoryBitMask = 1, bias: CGFloat = 1e-5
  public convenience init(target: SCNNode?) { self.init(); self.target = target }
  override func apply(_ world: simd_float4x4, _ node: SCNNode, _ time: Double) -> simd_float4x4 {
    guard let target, let root = node.scene?.rootNode else { return world }
    let from = target.drawnWorld(at: time).columns.3.xyz, to = world.columns.3.xyz; guard simd_length(to - from) > 1e-6 else { return world }
    // From the node to its target, so that the last thing in between counts.
    guard let hit = root.meetOthers(from, to, [node, target], mask: occluderCategoryBitMask), delegate?.avoidOccluderConstraint(self, shouldAvoidOccluder: hit.node, for: node) ?? true else { return world }
    let place = hit.simdWorldCoordinates + simd_normalize(from - to) * Float(bias); var out = world; out.columns.3 = SIMD4(to + (place - to) * influence(at: time), 1)
    delegate?.avoidOccluderConstraint(self, didAvoidOccluder: hit.node, for: node); return out
  }
}

extension SCNNode {
  /// Where a line in the world first hits something that isn't one of these nodes or below one.
  func meetOthers(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ but: [SCNNode], mask: Int) -> SCNHitTestResult? {
    meet(a, b, [SCNHitTestOption.searchMode.rawValue: NSNumber(value: SCNHitTestSearchMode.all.rawValue), SCNHitTestOption.categoryBitMask.rawValue: mask]).first { hit in
      var n: SCNNode? = hit.node; while let one = n { if but.contains(where: { $0 === one }) { return false }; n = one.parent }; return true
    }
  }
}
