import CoreGraphics
import UIKit

public enum SKBlendMode: Int, Sendable { case alpha, add, subtract, multiply, multiplyX2, screen, replace, multiplyAlpha
  var cg: CGBlendMode {
    switch self {
    case .alpha: .normal
    case .add: .plusLighter
    case .subtract: .difference
    case .multiply, .multiplyX2, .multiplyAlpha: .multiply
    case .screen: .screen
    case .replace: .copy
    }
  }
}
public enum SKSceneScaleMode: Int, Sendable { case fill, aspectFill, aspectFit, resizeFill }
public enum SKTextureFilteringMode: Int, Sendable { case nearest, linear }
public enum SKActionTimingMode: Int, Sendable { case linear, easeIn, easeOut, easeInEaseOut }
public enum SKTransitionDirection: Int, Sendable { case up, down, right, left }
public enum SKInterpolationMode: Int, Sendable { case linear, spline, step }
public enum SKRepeatMode: Int, Sendable { case clamp, loop }
public enum SKLabelHorizontalAlignmentMode: Int, Sendable { case center, left, right }
public enum SKLabelVerticalAlignmentMode: Int, Sendable { case baseline, center, top, bottom }
public typealias SKActionTimingFunction = (Float) -> Float

typealias RGBA = SIMD4<Float>
func rgba(_ color: UIColor) -> RGBA {
  var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
  color.getRed(&r, green: &g, blue: &b, alpha: &a)
  return RGBA(Float(r), Float(g), Float(b), Float(a))
}
func uiColor(_ c: RGBA) -> UIColor { UIColor(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: CGFloat(c.w)) }

open class SKRange: NSObject, NSCopying {
  open var lowerLimit: CGFloat, upperLimit: CGFloat
  public init(lowerLimit lower: CGFloat, upperLimit upper: CGFloat) { (lowerLimit, upperLimit) = (lower, upper) }
  public convenience init(lowerLimit lower: CGFloat) { self.init(lowerLimit: lower, upperLimit: .infinity) }
  public convenience init(upperLimit upper: CGFloat) { self.init(lowerLimit: -.infinity, upperLimit: upper) }
  public convenience init(constantValue value: CGFloat) { self.init(lowerLimit: value, upperLimit: value) }
  public convenience init(value: CGFloat, variance: CGFloat) { self.init(lowerLimit: value - variance, upperLimit: value + variance) }
  open class func withNoLimits() -> SKRange { SKRange(lowerLimit: -.infinity, upperLimit: .infinity) }
  open func copy(with zone: NSZone? = nil) -> Any { SKRange(lowerLimit: lowerLimit, upperLimit: upperLimit) }
  func clamp(_ value: CGFloat) -> CGFloat { min(max(value, lowerLimit), upperLimit) }
}

open class SKConstraint: NSObject, NSCopying {
  open var enabled = true
  open var referenceNode: SKNode?
  enum Kind {
    case position(x: SKRange?, y: SKRange?), rotation(SKRange)
    case distance(SKRange, () -> (CGPoint, SKNode?)?), orient(() -> (CGPoint, SKNode?)?, SKRange)
  }
  let kind: Kind
  init(_ kind: Kind) { self.kind = kind }
  open class func positionX(_ range: SKRange) -> Self { make(.position(x: range, y: nil)) }
  open class func positionY(_ range: SKRange) -> Self { make(.position(x: nil, y: range)) }
  open class func positionX(_ xRange: SKRange, y yRange: SKRange) -> Self { make(.position(x: xRange, y: yRange)) }
  open class func zRotation(_ range: SKRange) -> Self { make(.rotation(range)) }
  open class func distance(_ range: SKRange, to node: SKNode) -> Self { make(.distance(range) { [weak node] in node.map { (.zero, $0) } }) }
  open class func distance(_ range: SKRange, to point: CGPoint) -> Self { make(.distance(range) { (point, nil) }) }
  open class func distance(_ range: SKRange, to point: CGPoint, in node: SKNode) -> Self { make(.distance(range) { [weak node] in node.map { (point, $0) } }) }
  open class func orient(to node: SKNode, offset: SKRange) -> Self { make(.orient({ [weak node] in node.map { (.zero, $0) } }, offset)) }
  open class func orient(to point: CGPoint, offset: SKRange) -> Self { make(.orient({ (point, nil) }, offset)) }
  open class func orient(to point: CGPoint, in node: SKNode, offset: SKRange) -> Self { make(.orient({ [weak node] in node.map { (point, $0) } }, offset)) }
  private class func make(_ kind: Kind) -> Self { unsafeDowncast(SKConstraint(kind), to: self) }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKConstraint(kind); copy.enabled = enabled; copy.referenceNode = referenceNode; return copy }

  @MainActor func apply(_ node: SKNode) {
    guard let parent = node.parent else { return }
    func place(_ target: (CGPoint, SKNode?)) -> CGPoint { target.1.map { parent.convert(target.0, from: $0) } ?? target.0 }
    switch kind {
    case .position(let x, let y):
      var p = referenceNode.map { $0.convert(node.position, from: parent) } ?? node.position
      if let x { p.x = x.clamp(p.x) }
      if let y { p.y = y.clamp(p.y) }
      node.position = referenceNode.map { parent.convert(p, from: $0) } ?? p
    case .rotation(let range): node.zRotation = range.clamp(node.zRotation)
    case .distance(let range, let target):
      guard let target = target().map(place) else { return }
      let dx = node.position.x - target.x, dy = node.position.y - target.y, far = hypot(dx, dy), near = range.clamp(far)
      guard near != far else { return }
      node.position = far == 0 ? CGPoint(x: target.x + near, y: target.y) : CGPoint(x: target.x + dx / far * near, y: target.y + dy / far * near)
    case .orient(let target, let range):
      guard let target = target().map(place) else { return }
      let angle = atan2(target.y - node.position.y, target.x - node.position.x), offset = remainder(node.zRotation - angle, 2 * .pi)
      node.zRotation = angle + range.clamp(offset)
    }
  }
}

/// Values at times between 0 and 1.
open class SKKeyframeSequence: NSObject, NSCopying {
  var frames: [(value: Any, time: CGFloat)] = []
  open var interpolationMode = SKInterpolationMode.linear, repeatMode = SKRepeatMode.clamp
  public init(keyframeValues values: [Any], times: [NSNumber]) { frames = zip(values, times).map { ($0, CGFloat($1.doubleValue)) } }
  public convenience init(capacity: Int) { self.init(keyframeValues: [], times: []) }
  open func count() -> Int { frames.count }
  open func addKeyframeValue(_ value: Any, time: CGFloat) { frames.append((value, time)); frames.sort { $0.time < $1.time } }
  open func removeLastKeyframe() { _ = frames.popLast() }
  open func removeKeyframe(at index: Int) { frames.remove(at: index) }
  open func getKeyframeValue(for index: Int) -> Any { frames[index].value }
  open func getKeyframeTime(for index: Int) -> CGFloat { frames[index].time }
  open func setKeyframeValue(_ value: Any, for index: Int) { frames[index].value = value }
  open func setKeyframeTime(_ time: CGFloat, for index: Int) { frames[index].time = time }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = SKKeyframeSequence(keyframeValues: frames.map(\.value), times: frames.map { NSNumber(value: Double($0.time)) })
    copy.interpolationMode = interpolationMode; copy.repeatMode = repeatMode
    return copy
  }
  open func sample(atTime time: CGFloat) -> Any? {
    let c = components(time)
    guard let c else { return nil }
    return frames.first?.value is UIColor ? uiColor(c) : NSNumber(value: Double(c.x))
  }
  /// A color's four parts, or a number in the first one.
  func components(_ time: CGFloat) -> RGBA? {
    guard let first = frames.first, let last = frames.last else { return nil }
    var t = time
    if repeatMode == .loop, last.time > 0 { t = time.truncatingRemainder(dividingBy: last.time) }
    if t <= first.time { return Self.parts(first.value) }
    guard let next = frames.firstIndex(where: { $0.time > t }) else { return Self.parts(last.value) }
    let a = frames[next - 1], b = frames[next]
    var f = Float((t - a.time) / (b.time - a.time))
    if interpolationMode == .step { f = 0 } else if interpolationMode == .spline { f = f * f * (3 - 2 * f) }
    let from = Self.parts(a.value)
    return from + (Self.parts(b.value) - from) * f
  }
  private static func parts(_ value: Any) -> RGBA {
    if let color = value as? UIColor { return rgba(color) }
    return RGBA(Float((value as? NSNumber)?.doubleValue ?? (value as? CGFloat).map(Double.init) ?? value as? Double ?? 0), 0, 0, 0)
  }
}

public enum SKUniformType: Int, Sendable { case none, float, floatVector2, floatVector3, floatVector4, floatMatrix2, floatMatrix3, floatMatrix4, texture }
open class SKUniform: NSObject {
  public let name: String
  open var uniformType = SKUniformType.none, floatValue: Float = 0, textureValue: SKTexture?
  open var vectorFloat2Value = SIMD2<Float>(), vectorFloat3Value = SIMD3<Float>(), vectorFloat4Value = SIMD4<Float>()
  public init(name: String) { self.name = name }
  public convenience init(name: String, float value: Float) { self.init(name: name); floatValue = value; uniformType = .float }
  public convenience init(name: String, texture: SKTexture?) { self.init(name: name); textureValue = texture; uniformType = .texture }
  public convenience init(name: String, vectorFloat2 value: SIMD2<Float>) { self.init(name: name); vectorFloat2Value = value; uniformType = .floatVector2 }
  public convenience init(name: String, vectorFloat3 value: SIMD3<Float>) { self.init(name: name); vectorFloat3Value = value; uniformType = .floatVector3 }
  public convenience init(name: String, vectorFloat4 value: SIMD4<Float>) { self.init(name: name); vectorFloat4Value = value; uniformType = .floatVector4 }
}
/// Kept but not run: nodes with a shader show their normal picture.
open class SKShader: NSObject {
  open var source: String?, uniforms: [SKUniform] = []
  public override init() {}
  public init(source: String) { self.source = source }
  public init(source: String, uniforms: [SKUniform]) { self.source = source; self.uniforms = uniforms }
  public convenience init(fileNamed name: String) {
    let base = name.hasSuffix(".fsh") ? String(name.dropLast(4)) : name
    self.init(source: Bundle.main.url(forResource: base, withExtension: "fsh").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
  }
  open func addUniform(_ uniform: SKUniform) { uniforms.append(uniform) }
  open func uniformNamed(_ name: String) -> SKUniform? { uniforms.first { $0.name == name } }
  open func removeUniformNamed(_ name: String) { uniforms.removeAll { $0.name == name } }
}

public typealias SKColor = UIColor
