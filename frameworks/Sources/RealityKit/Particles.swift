import Foundation
import SceneKit
import UIKit
import simd

/// Fire, rain, sparks: many small pictures. Our SceneKit moves and draws them. Apple doesn't publish what a new emitter and the
/// ready-made ones hold, so those values are our own.
public struct ParticleEmitterComponent: Component, Visible, @unchecked Sendable {
  public enum BirthDirection: Hashable, Sendable { case local, normal, world }
  public enum BirthLocation: Hashable, Sendable { case surface, vertices(count: SIMD3<UInt>), volume }
  public enum EmitterShape: Hashable, Sendable { case box, cone, cylinder, plane, point, sphere, torus }
  public enum SimulationSpace: Hashable, Sendable { case global, local }
  public enum SimulationState: Hashable, Sendable { case pause, play, stop }
  public enum SpawnOccasion: Hashable, Sendable { case onBirth, onDeath, onUpdate }
  public enum Timing: Hashable, Sendable {
    public struct VariableDuration: Hashable, Sendable {
      public var duration: TimeInterval, variation: TimeInterval?
      public init(duration: TimeInterval, variation: TimeInterval? = nil) { self.duration = duration; self.variation = variation }
    }
    case once(warmUp: TimeInterval? = nil, emit: VariableDuration)
    case repeating(warmUp: TimeInterval? = nil, emit: VariableDuration, idle: VariableDuration? = nil)
  }
  public struct ParticleEmitter: @unchecked Sendable {
    public typealias Color = UIColor
    public enum BillboardMode: Hashable, Sendable { case billboard, billboardYAligned, free(axis: SIMD3<Float>, variation: Float) }
    public enum BlendMode: Hashable, Sendable { case additive, alpha, opaque }
    public enum OpacityCurve: Hashable, Sendable { case constant, easeFadeIn, easeFadeOut, gradualFadeInOut, linearFadeIn, linearFadeOut, quickFadeInOut }
    public enum SortOrder: Hashable, Sendable { case decreasingAge, decreasingDepth, decreasingID, increasingAge, increasingDepth, increasingID, unsorted }
    public enum ParticleColor: Equatable, @unchecked Sendable {
      public enum ColorValue: Equatable, @unchecked Sendable { case single(Color), random(a: Color, b: Color) }
      case constant(ColorValue), evolving(start: ColorValue, end: ColorValue)
    }
    public struct ImageSequence: Hashable, Sendable {
      public enum AnimationRepeatMode: Hashable, Sendable { case autoReverse, looping, playOnce }
      public var animationMode = AnimationRepeatMode.looping, rowCount = 1, columnCount = 1, frameRate: Float = 0, frameRateVariation: Float = 0, initialFrame = 0, initialFrameVariation = 0
      public init() {}
    }
    public var birthRate: Float = 100, birthRateVariation: Float = 0, lifeSpan = 1.0, lifeSpanVariation = 0.2
    public var size: Float = 0.02, sizeVariation: Float = 0, sizeMultiplierAtEndOfLifespan: Float = 0.1, sizeMultiplierAtEndOfLifespanPower: Float = 1
    public var color = ParticleColor.constant(.single(.white)), colorEvolutionPower: Float = 1, opacityCurve = OpacityCurve.quickFadeInOut, blendMode = BlendMode.alpha
    public var image: TextureResource?, imageSequence: ImageSequence?, isLightingEnabled = false, sortOrder = SortOrder.increasingDepth, billboardMode = BillboardMode.billboard, stretchFactor: Float = 0
    public var angle: Float = 0, angleVariation: Float = 0, angularSpeed: Float = 0, angularSpeedVariation: Float = 0, spreadingAngle: Float = 0, mass: Float = 1, massVariation: Float = 0
    public var acceleration = SIMD3<Float>.zero, dampingFactor: Float = 0, attractionCenter = SIMD3<Float>.zero, attractionStrength: Float = 0
    public var vortexDirection = SIMD3<Float>(0, 1, 0), vortexStrength: Float = 0, noiseStrength: Float = 0, noiseScale: Float = 1, noiseAnimationSpeed: Float = 0
    public init() {}
  }
  public struct Presets: Sendable {
    public static var rain: ParticleEmitterComponent {
      falling([3, 0.01, 3], 400, speed: 3) { $0.size = 0.006; $0.stretchFactor = 0.02; $0.lifeSpan = 1; $0.acceleration = [0, -9.8, 0]; $0.color = .constant(.single(UIColor(red: 0.75, green: 0.85, blue: 1, alpha: 0.6))) }
    }
    public static var snow: ParticleEmitterComponent {
      falling([3, 0.01, 3], 150, speed: 0.4) { $0.size = 0.02; $0.sizeVariation = 0.008; $0.lifeSpan = 6; $0.noiseStrength = 0.15; $0.sizeMultiplierAtEndOfLifespan = 1 }
    }
    public static var fireworks: ParticleEmitterComponent {
      var c = ParticleEmitterComponent(); c.emitterShape = .point; c.speed = 2.5; c.emissionDirection = [0, 1, 0]; c.birthDirection = .local
      c.mainEmitter.birthRate = 2; c.mainEmitter.lifeSpan = 1; c.mainEmitter.spreadingAngle = 0.3; c.mainEmitter.size = 0.03; c.mainEmitter.acceleration = [0, -1.5, 0]; c.mainEmitter.blendMode = .additive
      var burst = ParticleEmitter(); burst.birthRate = 150; burst.lifeSpan = 1; burst.lifeSpanVariation = 0.4; burst.size = 0.015; burst.spreadingAngle = .pi; burst.acceleration = [0, -0.8, 0]; burst.dampingFactor = 1; burst.blendMode = .additive
      burst.color = .evolving(start: .random(a: .systemYellow, b: .systemPink), end: .single(.systemOrange)); c.spawnedEmitter = burst; c.spawnOccasion = .onDeath; c.spawnVelocityFactor = 1; return c
    }
    public static var impact: ParticleEmitterComponent {
      var c = ParticleEmitterComponent(); c.emitterShape = .sphere; c.emitterShapeSize = [0.05, 0.05, 0.05]; c.speed = 0.6; c.speedVariation = 0.3; c.timing = .once(emit: .init(duration: 0.1))
      c.mainEmitter.birthRate = 800; c.mainEmitter.lifeSpan = 0.7; c.mainEmitter.size = 0.05; c.mainEmitter.sizeMultiplierAtEndOfLifespan = 2; c.mainEmitter.dampingFactor = 3
      c.mainEmitter.color = .evolving(start: .single(UIColor(white: 0.8, alpha: 0.7)), end: .single(UIColor(white: 0.5, alpha: 0))); return c
    }
    public static var magic: ParticleEmitterComponent {
      var c = ParticleEmitterComponent(); c.emitterShape = .sphere; c.emitterShapeSize = [0.2, 0.2, 0.2]; c.birthLocation = .volume; c.speed = 0.1
      c.mainEmitter.birthRate = 120; c.mainEmitter.lifeSpan = 1.5; c.mainEmitter.size = 0.02; c.mainEmitter.vortexStrength = 1; c.mainEmitter.blendMode = .additive
      c.mainEmitter.color = .evolving(start: .random(a: .systemPurple, b: .systemBlue), end: .single(.systemTeal)); return c
    }
    public static var sparks: ParticleEmitterComponent {
      var c = ParticleEmitterComponent(); c.emitterShape = .point; c.birthDirection = .local; c.emissionDirection = [0, 1, 0]; c.speed = 1.5; c.speedVariation = 0.6
      c.mainEmitter.birthRate = 250; c.mainEmitter.lifeSpan = 0.6; c.mainEmitter.lifeSpanVariation = 0.3; c.mainEmitter.size = 0.008; c.mainEmitter.stretchFactor = 0.05; c.mainEmitter.spreadingAngle = 1; c.mainEmitter.acceleration = [0, -3, 0]
      c.mainEmitter.blendMode = .additive; c.mainEmitter.color = .evolving(start: .single(.systemYellow), end: .single(.systemRed)); return c
    }
    private static func falling(_ size: SIMD3<Float>, _ rate: Float, speed: Float, _ change: (inout ParticleEmitter) -> Void) -> ParticleEmitterComponent {
      var c = ParticleEmitterComponent(); c.emitterShape = .box; c.emitterShapeSize = size; c.birthLocation = .volume; c.birthDirection = .world; c.emissionDirection = [0, -1, 0]; c.speed = speed; c.mainEmitter.birthRate = rate; change(&c.mainEmitter); return c
    }
  }
  public var mainEmitter = ParticleEmitter(), spawnedEmitter: ParticleEmitter?
  public var emitterShape = EmitterShape.plane, emitterShapeSize = SIMD3<Float>(0.1, 0.1, 0.1), torusInnerRadius: Float = 0.25, radialAmount: Float = .pi * 2
  public var birthLocation = BirthLocation.surface, birthDirection = BirthDirection.normal, emissionDirection = SIMD3<Float>(0, 1, 0), speed: Float = 0.5, speedVariation: Float = 0
  public var timing = Timing.repeating(emit: .init(duration: 1)), isEmitting = true, simulationState = SimulationState.play, burstCount = 100, burstCountVariation = 0
  public var fieldSimulationSpace = SimulationSpace.global, particlesInheritTransform = false
  public var spawnOccasion = SpawnOccasion.onDeath, spawnVelocityFactor: Float = 0, spawnSpreadFactor: Float = 0, spawnSpreadFactorVariation: Float = 0, spawnInheritsParentColor = false
  private var bursts = 0, starts = 0
  public init() {}
  /// `burstCount` particles at once, when the component is next set on its entity
  public mutating func burst() { bursts += 1 }
  public mutating func restart() { starts += 1 }

  func show(on entity: Entity) {
    let cloud = entity.cloud ?? { let new = RunningEmitter(entity); entity.cloud = new; return new }()
    let main = cloud.main
    fill(main, mainEmitter, entity, speed: speed, vary: speedVariation)
    main.birthDirection = birthDirection == .normal && emitterShape != .point ? .surfaceNormal : .constant
    main.emittingDirection = SCNVector3(birthDirection == .world ? entity.transformMatrix(relativeTo: nil).inverse.direction(emissionDirection) : emissionDirection)
    if birthDirection == .normal, emitterShape == .point { main.birthDirection = .random }
    main.birthLocation = switch birthLocation { case .surface: .surface; case .vertices: .vertex; case .volume: .volume }
    if cloud.shape != emitterShape || cloud.size != emitterShapeSize || cloud.hole != torusInnerRadius {
      (cloud.shape, cloud.size, cloud.hole) = (emitterShape, emitterShapeSize, torusInnerRadius); main.emitterShape = geometry()
    }
    main.isLocal = particlesInheritTransform
    func time(_ warm: TimeInterval?, _ on: Timing.VariableDuration, _ off: Timing.VariableDuration?) {
      main.warmupDuration = warm ?? 0; main.emissionDuration = max(on.duration, 1e-3); main.emissionDurationVariation = on.variation ?? 0; main.idleDuration = off?.duration ?? 0; main.idleDurationVariation = off?.variation ?? 0
    }
    switch timing { case .once(let w, let e): time(w, e, nil); main.loops = false; case .repeating(let w, let e, let i): time(w, e, i); main.loops = true }
    if !isEmitting { main.birthRate = 0; main.birthRateVariation = 0 }
    if let spawnedEmitter {
      let child = cloud.child ?? SCNParticleSystem(); cloud.child = child
      fill(child, spawnedEmitter, entity, speed: speed * max(spawnVelocityFactor, 0), vary: speedVariation); child.birthDirection = spawnedEmitter.spreadingAngle >= .pi ? .random : .constant
      child.loops = false; child.emissionDuration = 0   // all at once
      if spawnedEmitter.spreadingAngle >= .pi { child.spreadingAngle = 0 }
    } else { cloud.child = nil }
    main.systemSpawnedOnDying = spawnOccasion == .onDeath ? cloud.child : nil; main.systemSpawnedOnLiving = spawnOccasion == .onUpdate ? cloud.child : nil
    if spawnOccasion == .onBirth, let child = cloud.child { main.handle(.birth, forProperties: [.position]) { [weak entity] data, stride, _, count in
      guard let entity, let scene = entity.scene else { return }
      for i in 0..<min(count, 16) { let p = data[0].advanced(by: i * stride[0]).assumingMemoryBound(to: Float.self); let at = SIMD3(p[0], p[1], p[2]); scene.stage.addParticleSystem(child, transform: SCNMatrix4(Transform(translation: at).matrix)) }
    } }
    cloud.run(simulationState, starts: starts, bursts: bursts) { let one = main.copy() as! SCNParticleSystem; one.loops = false; one.warmupDuration = 0; one.emissionDuration = 0; one.birthRate = CGFloat(burstCount); one.birthRateVariation = CGFloat(burstCountVariation); return one }
  }
  static func hide(on entity: Entity) { entity.cloud?.end(); entity.cloud = nil }

  private func geometry() -> SCNGeometry? {
    let s = emitterShapeSize, x = CGFloat(s.x), y = CGFloat(s.y), z = CGFloat(s.z)
    switch emitterShape {
    case .point: return nil
    case .box: return SCNBox(width: x, height: y, length: z, chamferRadius: 0)
    case .sphere: return SCNSphere(radius: max(x, y, z) / 2)
    case .cone: return SCNCone(topRadius: 0, bottomRadius: max(x, z) / 2, height: y)
    case .cylinder: return SCNCylinder(radius: max(x, z) / 2, height: y)
    case .torus: let hole = CGFloat(torusInnerRadius) * max(x, z) / 2; return SCNTorus(ringRadius: max(x, z) / 2 - hole / 2, pipeRadius: hole / 2)
    case .plane:   // lies flat
      let corners = [SCNVector3(-s.x / 2, 0, -s.z / 2), SCNVector3(-s.x / 2, 0, s.z / 2), SCNVector3(s.x / 2, 0, s.z / 2), SCNVector3(s.x / 2, 0, -s.z / 2)], up = SCNVector3(0, 1, 0)
      return SCNGeometry(sources: [SCNGeometrySource(vertices: corners), SCNGeometrySource(normals: [up, up, up, up])], elements: [SCNGeometryElement(indices: [0, 1, 2, 0, 2, 3] as [Int32], primitiveType: .triangles)])
    }
  }
  private func fill(_ to: SCNParticleSystem, _ e: ParticleEmitter, _ entity: Entity, speed: Float, vary: Float) {
    let degree = CGFloat(180 / Float.pi)
    to.birthRate = CGFloat(e.birthRate); to.birthRateVariation = CGFloat(e.birthRateVariation); to.particleLifeSpan = e.lifeSpan; to.particleLifeSpanVariation = e.lifeSpanVariation
    to.particleVelocity = CGFloat(speed); to.particleVelocityVariation = CGFloat(vary); to.particleSize = CGFloat(e.size); to.particleSizeVariation = CGFloat(e.sizeVariation)
    to.particleAngle = CGFloat(e.angle) * degree; to.particleAngleVariation = CGFloat(e.angleVariation) * degree; to.particleAngularVelocity = CGFloat(e.angularSpeed) * degree; to.particleAngularVelocityVariation = CGFloat(e.angularSpeedVariation) * degree
    to.spreadingAngle = CGFloat(e.spreadingAngle) * degree; to.particleMass = CGFloat(e.mass); to.particleMassVariation = CGFloat(e.massVariation); to.acceleration = SCNVector3(e.acceleration); to.dampingFactor = CGFloat(e.dampingFactor)
    to.stretchFactor = CGFloat(e.stretchFactor)
    let lit = e.isLightingEnabled; if to.isLightingEnabled != lit { to.isLightingEnabled = lit }
    let blend: SCNParticleBlendMode = switch e.blendMode { case .additive: .additive; case .alpha: .alpha; case .opaque: .replace }; if to.blendMode != blend { to.blendMode = blend }
    let picture = e.image?.image ?? dot; if (to.particleImage as AnyObject?) !== picture { to.particleImage = picture }
    to.sortingMode = switch e.sortOrder { case .unsorted: .none; case .increasingDepth, .decreasingDepth: .distance; case .decreasingAge, .increasingID: .oldestFirst; case .increasingAge, .decreasingID: .youngestFirst }
    switch e.billboardMode { case .billboard: to.orientationMode = .billboardScreenAligned; case .billboardYAligned: to.orientationMode = .billboardYAligned; case .free(let axis, _): to.orientationMode = .free; to.orientationDirection = SCNVector3(axis) }
    if let q = e.imageSequence {
      to.imageSequenceRowCount = max(1, q.rowCount); to.imageSequenceColumnCount = max(1, q.columnCount); to.imageSequenceFrameRate = CGFloat(q.frameRate); to.imageSequenceFrameRateVariation = CGFloat(q.frameRateVariation)
      to.imageSequenceInitialFrame = CGFloat(q.initialFrame); to.imageSequenceInitialFrameVariation = CGFloat(q.initialFrameVariation); to.imageSequenceAnimationMode = switch q.animationMode { case .autoReverse: .autoReverse; case .looping: .repeat; case .playOnce: .clamp }
    } else { to.imageSequenceRowCount = 1; to.imageSequenceColumnCount = 1; to.imageSequenceFrameRate = 0 }

    // What changes over a life. Colors are mixed here, as each particle may have its own.
    func key(_ values: [Any], _ times: [Double]) -> SCNParticlePropertyController { let k = CAKeyframeAnimation(); k.values = values; k.keyTimes = times.map { NSNumber(value: $0) }; return SCNParticlePropertyController(animation: k) }
    let fade: [(Double, Double)]? = switch e.opacityCurve {
    case .constant: nil
    case .linearFadeIn: [(0, 0), (1, 1)]
    case .linearFadeOut: [(0, 1), (1, 0)]
    case .easeFadeIn: [(0, 0), (0.25, 0.16), (0.5, 0.5), (0.75, 0.84), (1, 1)]
    case .easeFadeOut: [(0, 1), (0.25, 0.84), (0.5, 0.5), (0.75, 0.16), (1, 0)]
    case .gradualFadeInOut: [(0, 0), (0.5, 1), (1, 0)]
    case .quickFadeInOut: [(0, 0), (0.1, 1), (0.9, 1), (1, 0)]
    }
    var controls: [SCNParticleSystem.ParticleProperty: SCNParticlePropertyController] = [:]
    if let fade { controls[.opacity] = key(fade.map(\.1), fade.map(\.0)) }
    to.propertyControllers = controls
    to.removeAllModifiers(); to.particleColor = .white
    let born: ParticleEmitter.ParticleColor.ColorValue, dies: ParticleEmitter.ParticleColor.ColorValue?
    switch e.color { case .constant(let c): born = c; dies = nil; case .evolving(let a, let b): born = a; dies = b }
    let from = ends(born), until = dies.map(ends), end = e.sizeMultiplierAtEndOfLifespan, power = max(0.01, e.sizeMultiplierAtEndOfLifespanPower), mix = max(0.01, e.colorEvolutionPower)
    let size = e.size, off = e.sizeVariation, local = to.isLocal || particlesInheritTransform, start = clockTime()
    // Two numbers that nothing else here needs: `charge` counts how old a particle is, and `friction` is its luck, for color and size.
    to.particleCharge = 0; to.particleFriction = 0.5; to.particleFrictionVariation = 0.5
    to.addModifier(forProperties: [.charge, .size, .color, .life, .friction], at: .postDynamics) { data, stride, first, last, step in
      for i in first..<last {
        func at(_ n: Int) -> UnsafeMutablePointer<Float> { data[n].advanced(by: i * stride[n]).assumingMemoryBound(to: Float.self) }
        let age = at(0); age[0] += step; let all = max(age[0] + at(3)[0], 1e-4), t = min(1, age[0] / all)
        let luck = at(4)[0]
        at(1)[0] = max(0, size + off * (2 * luck - 1)) * (1 + (end - 1) * powf(t, power))
        var c = simd_mix(from.0, from.1, SIMD4(repeating: luck)); if let until { c = simd_mix(c, simd_mix(until.0, until.1, SIMD4(repeating: luck)), SIMD4(repeating: powf(t, mix))) }
        let to = at(2); to[0] = c.x; to[1] = c.y; to[2] = c.z; to[3] = c.w
      }
    }
    guard e.attractionStrength != 0 || e.vortexStrength != 0 || e.noiseStrength != 0 else { return }
    let axis = simd_length_squared(e.vortexDirection) > 0 ? simd_normalize(e.vortexDirection) : SIMD3<Float>(0, 1, 0)
    to.addModifier(forProperties: [.position, .velocity], at: .preDynamics) { [weak entity] data, stride, first, last, step in
      let m = local ? matrix_identity_float4x4 : entity?.transformMatrix(relativeTo: nil) ?? matrix_identity_float4x4, back = m.inverse, time = Float(clockTime() - start) * e.noiseAnimationSpeed
      for i in first..<last {
        let p = data[0].advanced(by: i * stride[0]).assumingMemoryBound(to: Float.self), v = data[1].advanced(by: i * stride[1]).assumingMemoryBound(to: Float.self)
        let here = back.point(SIMD3(p[0], p[1], p[2])); var push = (e.attractionCenter - here) * e.attractionStrength + simd_cross(axis, here) * e.vortexStrength
        if e.noiseStrength != 0 { let q = here * max(e.noiseScale, 1e-3) * 6 + SIMD3(repeating: time); push += SIMD3(sinf(q.y * 1.7 + q.z), sinf(q.z * 1.3 + q.x + 2), sinf(q.x * 1.9 + q.y + 4)) * e.noiseStrength }
        let w = m.direction(push) * step; v[0] += w.x; v[1] += w.y; v[2] += w.z
      }
    }
  }
}
private func ends(_ value: ParticleEmitterComponent.ParticleEmitter.ParticleColor.ColorValue) -> (SIMD4<Float>, SIMD4<Float>) {
  func parts(_ c: UIColor) -> SIMD4<Float> { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); _ = c.getRed(&r, green: &g, blue: &b, alpha: &a); return SIMD4(Float(r), Float(g), Float(b), Float(a)) }
  switch value { case .single(let c): return (parts(c), parts(c)); case .random(let a, let b): return (parts(a), parts(b)) }
}
/// A soft dot, for emitters without a picture
nonisolated(unsafe) private let dot: CGImage = UIGraphicsImageRenderer(size: CGSize(width: 32, height: 32)).image { c in
  let colors = [UIColor.white.cgColor, UIColor(white: 1, alpha: 0.8).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
  c.cgContext.drawRadialGradient(CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.4, 1])!, startCenter: CGPoint(x: 16, y: 16), startRadius: 0, endCenter: CGPoint(x: 16, y: 16), endRadius: 16, options: [])
}.cgImage!

/// The emitter of one entity while it runs, which goes on when the component changes
final class RunningEmitter {
  let main = SCNParticleSystem()
  var child: SCNParticleSystem?, shape: ParticleEmitterComponent.EmitterShape?, size = SIMD3<Float>.zero, hole: Float = 0
  private let node = SCNNode()
  private var isOn = false, starts = 0, bursts = 0
  init(_ entity: Entity) { entity.node.addChildNode(node) }
  func run(_ state: ParticleEmitterComponent.SimulationState, starts: Int, bursts: Int, burst: () -> SCNParticleSystem) {
    main.speedFactor = state == .pause ? 0 : 1; child?.speedFactor = main.speedFactor
    if state == .stop { node.removeAllParticleSystems(); isOn = false } else if !isOn { isOn = true; main.reset(); node.addParticleSystem(main) } else if starts != self.starts { main.reset() }
    if bursts > self.bursts, state != .stop { node.addParticleSystem(burst()) }
    (self.starts, self.bursts) = (starts, bursts)
  }
  func end() { node.removeAllParticleSystems(); node.removeFromParentNode() }
}
