import CoreGraphics
import CoreImage
import UIKit
import simd

/// How far a joint may turn when something reaches for a place
open class SKReachConstraints: NSObject, NSCopying {
  open var lowerAngleLimit: CGFloat, upperAngleLimit: CGFloat
  public init(lowerAngleLimit: CGFloat, upperAngleLimit: CGFloat) { (self.lowerAngleLimit, self.upperAngleLimit) = (lowerAngleLimit, upperAngleLimit) }
  open func copy(with zone: NSZone? = nil) -> Any { SKReachConstraints(lowerAngleLimit: lowerAngleLimit, upperAngleLimit: upperAngleLimit) }
}

/// The joints between a hand and the root of its arm
@MainActor private struct Arm {
  let hand: SKNode, joints: [SKNode], start: [CGFloat]
  init?(_ hand: SKNode, _ root: SKNode) {
    var joints: [SKNode] = [], node = hand.parent
    while let here = node { joints.append(here); if here === root { break }; node = here.parent }
    guard joints.last === root else { return nil }
    (self.hand, self.joints, start) = (hand, joints, joints.map { Self.within($0.reachConstraints, $0.zRotation) })
  }
  /// Limits hold from the first frame on.
  private static func within(_ limits: SKReachConstraints?, _ angle: CGFloat) -> CGFloat {
    limits.map { min(max(angle, min($0.lowerAngleLimit, $0.upperAngleLimit)), max($0.lowerAngleLimit, $0.upperAngleLimit)) } ?? angle
  }
  /// Where the joints would be with the hand as near as it gets to a place of the scene. Leaves them as they were.
  func angles(_ target: CGPoint) -> [CGFloat] {
    let before = joints.map(\.zRotation); defer { for (joint, angle) in zip(joints, before) { joint.zRotation = angle } }
    for (joint, angle) in zip(joints, start) { joint.zRotation = angle }
    func place(_ node: SKNode) -> CGPoint { CGPoint.zero.applying(node.worldTransform) }
    for _ in 0..<13 {
      for joint in joints {
        // Each joint in turn, the nearest to the hand first, points the hand at the place.
        let back = (joint.parent?.worldTransform ?? .identity).inverted(), at = joint.position, now = place(hand).applying(back), goal = target.applying(back)
        guard hypot(now.x - at.x, now.y - at.y) > 1e-6, hypot(goal.x - at.x, goal.y - at.y) > 1e-6 else { continue }
        joint.zRotation = Self.within(joint.reachConstraints, joint.zRotation + remainder(atan2(goal.y - at.y, goal.x - at.x) - atan2(now.y - at.y, now.x - at.x), 2 * .pi))
      }
      let hand = place(hand); if hypot(hand.x - target.x, hand.y - target.y) < 1 { break }
    }
    return joints.map(\.zRotation)
  }
}

extension SKAction {
  /// Turns the nodes between this one and `rootNode`, so that it comes to a place of the scene. For a node the place is its own, also while it moves.
  private class func reach(_ rootNode: SKNode, _ duration: TimeInterval, _ place: @escaping @MainActor () -> CGPoint) -> SKAction {
    SKAction(.timed { node in
      guard let arm = Arm(node, rootNode) else { return { _, _ in } }
      return { t, _ in let goal = arm.angles(place()); for (i, joint) in arm.joints.enumerated() { joint.zRotation = arm.start[i] + (goal[i] - arm.start[i]) * t } }
    }, duration)
  }
  private class func reach(_ rootNode: SKNode, velocity: CGFloat, _ place: @escaping @MainActor () -> CGPoint) -> SKAction {
    SKAction(.open { node in
      guard let arm = Arm(node, rootNode) else { return { _ in true } }
      // The distance at the beginning says how long it takes. The joints turn evenly.
      let from = CGPoint.zero.applying(node.worldTransform), to = place(), all = hypot(to.x - from.x, to.y - from.y) / max(abs(velocity), 0.001); var time: CGFloat = 0
      return { seconds in
        time += CGFloat(seconds); let t = all > 0 ? min(time / all, 1) : 1, goal = arm.angles(place())
        for (i, joint) in arm.joints.enumerated() { joint.zRotation = arm.start[i] + (goal[i] - arm.start[i]) * t }
        return t >= 1
      }
    })
  }
  @MainActor private static func place(_ node: SKNode) -> CGPoint { CGPoint.zero.applying(node.worldTransform) }
  public class func reach(to position: CGPoint, rootNode root: SKNode, duration: TimeInterval) -> SKAction { reach(root, duration) { position } }
  public class func reach(to node: SKNode, rootNode root: SKNode, duration: TimeInterval) -> SKAction { reach(root, duration) { place(node) } }
  public class func reach(to position: CGPoint, rootNode root: SKNode, velocity: CGFloat) -> SKAction { reach(root, velocity: velocity) { position } }
  public class func reach(to node: SKNode, rootNode root: SKNode, velocity: CGFloat) -> SKAction { reach(root, velocity: velocity) { place(node) } }
}

/// Tilts its children toward and away from the viewer. Nothing gets smaller with the distance.
@preconcurrency @MainActor open class SKTransformNode: SKNode {
  open var xRotation: CGFloat = 0 { didSet { given = nil; if xRotation != oldValue { moved = true } } }
  open var yRotation: CGFloat = 0 { didSet { given = nil; if yRotation != oldValue { moved = true } } }
  open override var zRotation: CGFloat { didSet { given = nil } }
  /// Set as a whole. The three angles then keep what they had.
  private var given: matrix_float3x3? { didSet { moved = true } }
  private var turn: matrix_float3x3 { given ?? matrix_float3x3(angled) }
  override func blank() -> SKNode { SKTransformNode() }
  override func take(_ other: SKNode) { super.take(other); if let other = other as? SKTransformNode { (xRotation, yRotation) = (other.xRotation, other.yRotation); given = other.given } }
  override func read(_ file: SceneArchive.Object) { super.read(file); xRotation = file.number("_xRotation") ?? 0; yRotation = file.number("_yRotation") ?? 0 }
  override var transform: CGAffineTransform {
    // Measured: it uses the matrix's rows, so a turn about the z axis goes clockwise here, unlike any other node's.
    let m = turn
    return CGAffineTransform(a: CGFloat(m.columns.0.x) * xScale, b: CGFloat(m.columns.1.x) * xScale, c: CGFloat(m.columns.0.y) * yScale, d: CGFloat(m.columns.1.y) * yScale, tx: position.x, ty: position.y)
  }
  private var angled: simd_quatf {
    simd_quatf(angle: Float(zRotation), axis: SIMD3(0, 0, 1)) * simd_quatf(angle: Float(yRotation), axis: SIMD3(0, 1, 0)) * simd_quatf(angle: Float(xRotation), axis: SIMD3(1, 0, 0))
  }
  open func quaternion() -> simd_quatf { given.map { simd_quatf($0) } ?? angled }
  open func rotationMatrix() -> matrix_float3x3 { turn }
  open func eulerAngles() -> vector_float3 {
    guard let m = given else { return SIMD3(Float(xRotation), Float(yRotation), Float(zRotation)) }
    let up = asin(min(max(-m.columns.0.z, -1), 1))
    // Looking along the y axis, only the sum of the other two angles counts.
    return abs(cos(up)) < 1e-4 ? SIMD3(atan2(-m.columns.2.y, m.columns.1.y), up, 0) : SIMD3(atan2(m.columns.1.z, m.columns.2.z), up, atan2(m.columns.0.y, m.columns.0.x))
  }
  open func setEulerAngles(_ euler: vector_float3) { xRotation = CGFloat(euler.x); yRotation = CGFloat(euler.y); zRotation = CGFloat(euler.z) }
  open func setQuaternion(_ quaternion: simd_quatf) { given = matrix_float3x3(quaternion) }
  open func setRotationMatrix(_ m: matrix_float3x3) { given = m }
}

/// A texture whose pixels the app writes again and again
open class SKMutableTexture: SKTexture, @unchecked Sendable {
  private var pixels: [UInt8], width: Int, height: Int
  private let lock = NSLock()
  public init(size: CGSize) {
    width = max(Int(size.width), 1); height = max(Int(size.height), 1); pixels = [UInt8](repeating: 0, count: width * height * 4)
    super.init(SKTexture.picture(pixels, width, height), points: CGSize(width: width, height: height), part: CGRect(x: 0, y: 0, width: 1, height: 1))
  }
  /// Every format is kept as eight bits for each of red, green, blue and alpha.
  public convenience init(size: CGSize, pixelFormat format: Int32) { self.init(size: size) }
  open func modifyPixelData(_ block: @escaping @Sendable (UnsafeMutableRawPointer?, Int) -> Void) {
    DispatchQueue.main.async { [self] in
      pixels.withUnsafeMutableBytes { block($0.baseAddress, $0.count) }
      show(SKTexture.picture(pixels, width, height))
    }
  }
}

public enum SKNodeFocusBehavior: Int, Sendable { case none = 0, occluding, focusable }
public enum SKParticleRenderOrder: UInt, Sendable { case oldestLast = 0, oldestFirst, dontCare }

extension SKTexture {
  /// Bright parts stand out, dark ones lie deep.
  func bumps(_ smoothness: CGFloat, _ contrast: CGFloat) -> CGImage? {
    guard let image, let bytes = SKTexture.bytes(image) else { return nil }
    let w = image.width, h = image.height
    var high = [Float](repeating: 0, count: w * h)
    for i in high.indices {
      let r = Float(bytes[4 * i]) * 0.299, g = Float(bytes[4 * i + 1]) * 0.587, b = Float(bytes[4 * i + 2]) * 0.114
      high[i] = (r + g + b) / 255
    }
    /// The heights left, right, above and below
    func around(_ all: [Float], _ x: Int, _ y: Int) -> SIMD4<Float> {
      let row = y * w, up = max(y - 1, 0) * w, down = min(y + 1, h - 1) * w
      return SIMD4(all[row + max(x - 1, 0)], all[row + min(x + 1, w - 1)], all[up + x], all[down + x])
    }
    let rounds = Int((min(max(Double(smoothness), 0), 1) * 8).rounded())
    for _ in 0..<rounds {
      let old = high
      for y in 0..<h { for x in 0..<w { high[y * w + x] = old[y * w + x] * 0.5 + around(old, x, y).sum() * 0.125 } }
    }
    var out = [UInt8](repeating: 255, count: w * h * 4)
    let steep = Float(contrast) * 2
    for y in 0..<h { for x in 0..<w {
      let a = around(high, x, y), slope = SIMD3<Float>((a.x - a.y) * steep, (a.w - a.z) * steep, 1)
      let n = (simd_normalize(slope) + 1) * 127.5, at = (y * w + x) * 4
      out[at] = UInt8(n.x); out[at + 1] = UInt8(n.y); out[at + 2] = UInt8(n.z)
    } }
    return SKTexture.picture(out, w, h)
  }
}
