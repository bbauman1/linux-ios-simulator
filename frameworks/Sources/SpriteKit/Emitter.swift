import CoreGraphics
import UIKit

/// Particles. They live in the space of `targetNode`, or of the emitter itself.
@preconcurrency @MainActor open class SKEmitterNode: SKNode {
  open var particleTexture: SKTexture?, particleBlendMode = SKBlendMode.alpha
  open var particleBirthRate: CGFloat = 0, numParticlesToEmit = 0, particleLifetime: CGFloat = 0, particleLifetimeRange: CGFloat = 0
  open var particlePosition = CGPoint.zero, particlePositionRange = CGVector.zero, particleZPosition: CGFloat = 0
  open var particleSpeed: CGFloat = 0, particleSpeedRange: CGFloat = 0, emissionAngle: CGFloat = 0, emissionAngleRange: CGFloat = 0, xAcceleration: CGFloat = 0, yAcceleration: CGFloat = 0
  open var particleSize = CGSize.zero, particleScale: CGFloat = 1, particleScaleRange: CGFloat = 0, particleScaleSpeed: CGFloat = 0
  open var particleRotation: CGFloat = 0, particleRotationRange: CGFloat = 0, particleRotationSpeed: CGFloat = 0
  open var particleAlpha: CGFloat = 1, particleAlphaRange: CGFloat = 0, particleAlphaSpeed: CGFloat = 0
  open var particleColor = UIColor.white, particleColorBlendFactor: CGFloat = 0, particleColorBlendFactorRange: CGFloat = 0, particleColorBlendFactorSpeed: CGFloat = 0
  open var particleColorRedRange: CGFloat = 0, particleColorGreenRange: CGFloat = 0, particleColorBlueRange: CGFloat = 0, particleColorAlphaRange: CGFloat = 0
  open var particleColorRedSpeed: CGFloat = 0, particleColorGreenSpeed: CGFloat = 0, particleColorBlueSpeed: CGFloat = 0, particleColorAlphaSpeed: CGFloat = 0
  open var particleColorSequence: SKKeyframeSequence?, particleAlphaSequence: SKKeyframeSequence?, particleScaleSequence: SKKeyframeSequence?, particleColorBlendFactorSequence: SKKeyframeSequence?
  open var particleAction: SKAction?, fieldBitMask: UInt32 = 0, shader: SKShader?
  open weak var targetNode: SKNode?
  open var particleRenderOrder = SKParticleRenderOrder.oldestFirst, particleZPositionRange: CGFloat = 0, particleZPositionSpeed: CGFloat = 0

  private struct Particle {
    var place: CGPoint, speed: CGVector, age: CGFloat, life: CGFloat, scale: CGFloat, turn: CGFloat, alpha: CGFloat, color: RGBA, blend: CGFloat
  }
  private var alive: [Particle] = [], due: CGFloat = 0, born = 0

  @preconcurrency @MainActor public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  override func read(_ file: SceneArchive.Object) {
    super.read(file)
    isPaused = false  // the editor stores its own state
    func n(_ key: String) -> CGFloat { file.number(key) ?? 0 }
    particleTexture = file.object("_particleTexture").flatMap(SceneArchive.texture)
    particleBlendMode = SKBlendMode(rawValue: Int(n("_particleBlendMode"))) ?? .alpha
    particleBirthRate = n("_birthrate"); numParticlesToEmit = Int(n("_numParticlesToEmit"))
    particleLifetime = n("_lifetime"); particleLifetimeRange = n("_lifetimeVariance")
    particlePosition = file.point("_startPosition") ?? .zero
    if let range = file.point("_startPositionVariance") { particlePositionRange = CGVector(dx: range.x, dy: range.y) }
    particleZPosition = n("_startZPosition")
    particleSpeed = n("_startSpeed"); particleSpeedRange = n("_startSpeedVariance"); emissionAngle = n("_emissionAngle"); emissionAngleRange = n("_emissionAngleVariance")
    if let pull = file.point("_acceleration") { (xAcceleration, yAcceleration) = (pull.x, pull.y) }
    particleSize = file.size("_startSize") ?? .zero
    particleScale = file.number("_startScale") ?? 1; particleScaleRange = n("_startScaleVariance"); particleScaleSpeed = n("_scaleSpeed")
    particleRotation = n("_startRotation"); particleRotationRange = n("_startRotationVariance"); particleRotationSpeed = n("_rotationSpeed")
    particleAlpha = file.number("_startOpacity") ?? 1; particleAlphaRange = n("_startOpacityVariance"); particleAlphaSpeed = n("_opacitySpeed")
    particleColor = file.color("_startColor").map(uiColor) ?? .white
    particleColorBlendFactor = n("_startColorMix"); particleColorBlendFactorRange = n("_startColorBlendVariance"); particleColorBlendFactorSpeed = n("_colorBlendSpeed")
    (particleColorRedRange, particleColorGreenRange, particleColorBlueRange, particleColorAlphaRange) = (n("_startColorVarianceR"), n("_startColorVarianceG"), n("_startColorVarianceB"), n("_startColorVarianceA"))
    (particleColorRedSpeed, particleColorGreenSpeed, particleColorBlueSpeed, particleColorAlphaSpeed) = (n("_colorSpeedR"), n("_colorSpeedG"), n("_colorSpeedB"), n("_colorSpeedA"))
    func sequence(_ key: String) -> SKKeyframeSequence? {
      guard let s = file.object(key), let values = s.object("_values")?.plain, let times = s.object("_times")?.plain, !values.isEmpty else { return nil }
      let result = SKKeyframeSequence(keyframeValues: values.map { ($0 as? Double) ?? ($0 as? Int).map(Double.init) ?? $0 }, times: times.map { NSNumber(value: ($0 as? Double) ?? ($0 as? Int).map(Double.init) ?? 0) })
      result.interpolationMode = SKInterpolationMode(rawValue: Int((s.number("_interpolationMode") ?? 1) - 1)) ?? .linear
      return result
    }
    particleColorSequence = sequence("_particleColorSequence"); particleAlphaSequence = sequence("_particleAlphaSequence")
    particleScaleSequence = sequence("_particleScaleSequence"); particleColorBlendFactorSequence = sequence("_particleColorBlendFactorSequence")
  }
  override func blank() -> SKNode { SKEmitterNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let o = other as? SKEmitterNode else { return }
    (particleTexture, particleBlendMode, particleBirthRate, numParticlesToEmit) = (o.particleTexture, o.particleBlendMode, o.particleBirthRate, o.numParticlesToEmit)
    (particleLifetime, particleLifetimeRange, particlePosition, particlePositionRange, particleZPosition) = (o.particleLifetime, o.particleLifetimeRange, o.particlePosition, o.particlePositionRange, o.particleZPosition)
    (particleSpeed, particleSpeedRange, emissionAngle, emissionAngleRange, xAcceleration, yAcceleration) = (o.particleSpeed, o.particleSpeedRange, o.emissionAngle, o.emissionAngleRange, o.xAcceleration, o.yAcceleration)
    (particleSize, particleScale, particleScaleRange, particleScaleSpeed) = (o.particleSize, o.particleScale, o.particleScaleRange, o.particleScaleSpeed)
    (particleRotation, particleRotationRange, particleRotationSpeed) = (o.particleRotation, o.particleRotationRange, o.particleRotationSpeed)
    (particleAlpha, particleAlphaRange, particleAlphaSpeed) = (o.particleAlpha, o.particleAlphaRange, o.particleAlphaSpeed)
    (particleColor, particleColorBlendFactor, particleColorBlendFactorRange, particleColorBlendFactorSpeed) = (o.particleColor, o.particleColorBlendFactor, o.particleColorBlendFactorRange, o.particleColorBlendFactorSpeed)
    (particleColorRedRange, particleColorGreenRange, particleColorBlueRange, particleColorAlphaRange) = (o.particleColorRedRange, o.particleColorGreenRange, o.particleColorBlueRange, o.particleColorAlphaRange)
    (particleColorRedSpeed, particleColorGreenSpeed, particleColorBlueSpeed, particleColorAlphaSpeed) = (o.particleColorRedSpeed, o.particleColorGreenSpeed, o.particleColorBlueSpeed, o.particleColorAlphaSpeed)
    (particleColorSequence, particleAlphaSequence, particleScaleSequence, particleColorBlendFactorSequence) = (o.particleColorSequence, o.particleAlphaSequence, o.particleScaleSequence, o.particleColorBlendFactorSequence)
  }

  open func resetSimulation() { alive = []; due = 0; born = 0 }
  open func advanceSimulationTime(_ seconds: TimeInterval) {
    var left = seconds
    while left > 0 { let step = min(left, 1.0 / 30); advance(step); left -= step }
  }

  private var home: SKNode { targetNode ?? self }
  private func birth(_ early: CGFloat) -> Particle {
    func around(_ middle: CGFloat, _ range: CGFloat) -> CGFloat { range == 0 ? middle : middle + .random(in: -abs(range) / 2...abs(range) / 2) }
    var place = CGPoint(x: around(particlePosition.x, particlePositionRange.dx), y: around(particlePosition.y, particlePositionRange.dy))
    let angle = around(emissionAngle, emissionAngleRange), fast = around(particleSpeed, particleSpeedRange)
    var speed = CGVector(dx: cos(angle) * fast, dy: sin(angle) * fast), scale = around(particleScale, particleScaleRange)
    if let targetNode, targetNode !== self {
      let t = worldTransform.concatenating(targetNode.worldTransform.inverted())
      place = place.applying(t)
      let turned = CGPoint(x: speed.dx, y: speed.dy).applying(CGAffineTransform(a: t.a, b: t.b, c: t.c, d: t.d, tx: 0, ty: 0))
      speed = CGVector(dx: turned.x, dy: turned.y); scale *= hypot(t.a, t.b)
    }
    let c = rgba(particleColor), ranges = RGBA(Float(around(0, particleColorRedRange)), Float(around(0, particleColorGreenRange)), Float(around(0, particleColorBlueRange)), Float(around(0, particleColorAlphaRange)))
    return Particle(place: place, speed: speed, age: early, life: around(particleLifetime, particleLifetimeRange), scale: scale, turn: around(particleRotation, particleRotationRange),
                    alpha: around(particleAlpha, particleAlphaRange), color: c + ranges, blend: around(particleColorBlendFactor, particleColorBlendFactorRange))
  }
  override func advance(_ time: Double) {
    let t = CGFloat(time)
    guard t > 0 else { return }
    let colors = RGBA(Float(particleColorRedSpeed), Float(particleColorGreenSpeed), Float(particleColorBlueSpeed), Float(particleColorAlphaSpeed)) * Float(t)
    for i in alive.indices {
      alive[i].age += t
      alive[i].place.x += alive[i].speed.dx * t; alive[i].place.y += alive[i].speed.dy * t
      alive[i].speed.dx += xAcceleration * t; alive[i].speed.dy += yAcceleration * t
      alive[i].scale += particleScaleSpeed * t; alive[i].turn += particleRotationSpeed * t; alive[i].alpha += particleAlphaSpeed * t
      alive[i].color += colors; alive[i].blend += particleColorBlendFactorSpeed * t
    }
    alive.removeAll { $0.age >= $0.life }
    due += particleBirthRate * t
    while due >= 1 {
      due -= 1
      guard numParticlesToEmit == 0 || born < numParticlesToEmit else { due = 0; break }
      born += 1
      if alive.count < 5000 { alive.append(birth(0)) }
    }
  }

  override func draw(_ context: CGContext, alpha: CGFloat) {
    guard !alive.isEmpty else { return }
    if let targetNode, targetNode !== self { context.concatenate(targetNode.worldTransform.concatenating(worldTransform.inverted())) }
    let texture = particleTexture, size = particleSize == .zero ? texture?.size() ?? CGSize(width: 8, height: 8) : particleSize
    context.setBlendMode(particleBlendMode.cg)
    context.interpolationQuality = .low
    for p in particleRenderOrder == .oldestLast ? alive.reversed() : alive {
      let t = p.life > 0 ? p.age / p.life : 0
      let scale = particleScaleSequence?.components(t).map { CGFloat($0.x) } ?? p.scale
      let color = particleColorSequence?.components(t) ?? p.color, blend = Float(min(max(particleColorBlendFactorSequence?.components(t).map { CGFloat($0.x) } ?? p.blend, 0), 1))
      let shown = min(max(particleAlphaSequence?.components(t).map { CGFloat($0.x) } ?? p.alpha, 0), 1) * alpha * CGFloat(1 - blend + min(max(color.w, 0), 1) * blend)
      guard scale > 0, shown > 0.003 else { continue }
      let w = size.width * scale, h = size.height * scale
      context.setAlpha(shown)
      func body(_ rect: CGRect) {
        if let texture, let image = texture.tinted(SIMD3(1, 1, 1) * (1 - blend) + SIMD3(color.x, color.y, color.z) * blend) { context.draw(image, in: rect) }
        else { context.setFillColor(uiColor(color).withAlphaComponent(1).cgColor); context.fill(rect) }
      }
      if p.turn == 0 { body(CGRect(x: p.place.x - w / 2, y: p.place.y - h / 2, width: w, height: h)) } else {
        context.saveGState(); context.translateBy(x: p.place.x, y: p.place.y); context.rotate(by: p.turn)
        body(CGRect(x: -w / 2, y: -h / 2, width: w, height: h)); context.restoreGState()
      }
    }
  }
}
