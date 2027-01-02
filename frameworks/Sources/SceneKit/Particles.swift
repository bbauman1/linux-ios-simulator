import Foundation
import QuartzCore
import UIKit
import simd

/// Fire, smoke, sparks and rain: many small pictures, each with a place, a speed and a life of its own.
public typealias SCNParticleEventBlock = (UnsafeMutablePointer<UnsafeMutableRawPointer>, UnsafeMutablePointer<Int>, UnsafeMutablePointer<UInt32>?, Int) -> Void
public typealias SCNParticleModifierBlock = (UnsafeMutablePointer<UnsafeMutableRawPointer>, UnsafeMutablePointer<Int>, Int, Int, Float) -> Void

public enum SCNParticleBirthLocation: Int, Sendable { case surface, volume, vertex }
public enum SCNParticleBirthDirection: Int, Sendable { case constant, surfaceNormal, random }
public enum SCNParticleImageSequenceAnimationMode: Int, Sendable { case `repeat`, clamp, autoReverse }
public enum SCNParticleBlendMode: Int, Sendable { case additive, subtract, multiply, screen, alpha, replace }
public enum SCNParticleOrientationMode: Int, Sendable { case billboardScreenAligned, billboardViewAligned, free, billboardYAligned }
public enum SCNParticleSortingMode: Int, Sendable { case none, projectedDepth, distance, oldestFirst, youngestFirst }
public enum SCNParticleEvent: Int, Sendable { case birth, death, collision }
public enum SCNParticleModifierStage: Int, Sendable { case preDynamics, postDynamics, preCollision, postCollision }
public enum SCNParticleInputMode: Int, Sendable { case overLife, overDistance, overOtherProperty }

/// Changes a property while a particle lives, along an animation.
open class SCNParticlePropertyController: NSObject, NSCopying, @unchecked Sendable {
  open var animation: CAAnimation { didSet { curve = nil } }
  open var inputMode = SCNParticleInputMode.overLife, inputScale: CGFloat = 1, inputBias: CGFloat = 0, inputProperty: SCNParticleSystem.ParticleProperty?
  open weak var inputOrigin: SCNNode?
  private var curve: ([Float], [SIMD4<Float>])?
  public init(animation: CAAnimation) { self.animation = animation; super.init() }
  public required init?(coder: NSCoder) { nil }
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNParticlePropertyController(animation: animation); (c.inputMode, c.inputScale, c.inputBias, c.inputOrigin, c.inputProperty) = (inputMode, inputScale, inputBias, inputOrigin, inputProperty); return c
  }
  private static func number(_ any: Any?) -> SIMD4<Float>? {
    switch any {
    case nil: return nil
    case let n as NSNumber: return SIMD4(repeating: n.floatValue)
    case let n as any BinaryFloatingPoint: return SIMD4(repeating: Float(n))
    case let n as any BinaryInteger: return SIMD4(repeating: Float(n))
    case let c as UIColor: return c.rgba
    case let v as SCNVector3: return SIMD4(SIMD3<Float>(v), 0)
    case let v as SCNVector4: return SIMD4<Float>(v)
    case let v?: if CFGetTypeID(v as AnyObject) == CGColor.typeID { return UIColor(cgColor: v as! CGColor).rgba }; return nil
    }
  }
  /// The animation at a point: between 0 and 1 for a life, seconds of the animation for the rest.
  func value(_ input: Float) -> SIMD4<Float>? {
    let made: ([Float], [SIMD4<Float>]) = curve ?? {
      var times: [Float] = [], values: [SIMD4<Float>] = []
      if let k = animation as? CAKeyframeAnimation {
        values = (k.values ?? []).compactMap(Self.number); times = (k.keyTimes ?? []).map(\.floatValue)
        if times.count != values.count { times = values.indices.map { Float($0) / Float(max(values.count - 1, 1)) } }
      } else if let b = animation as? CABasicAnimation, let to = Self.number(b.toValue) ?? Self.number(b.fromValue) { times = [0, 1]; values = [Self.number(b.fromValue) ?? .zero, to] }
      return (times, values)
    }()
    curve = made
    guard let first = made.1.first, let last = made.1.last else { return nil }
    var t = input * Float(inputScale) + Float(inputBias)
    if inputMode != .overLife, animation.duration > 0 { t /= Float(animation.duration) }
    if let f = animation.timingFunction { t = easing(f)(max(0, min(1, t))) }
    guard let i = made.0.firstIndex(where: { $0 > t }) else { return last }; if i == 0 { return first }
    let (a, b) = (made.0[i - 1], made.0[i]); if (animation as? CAKeyframeAnimation)?.calculationMode == .discrete { return made.1[i - 1] }
    return simd_mix(made.1[i - 1], made.1[i], SIMD4(repeating: (t - a) / (b - a)))
  }
}

open class SCNParticleSystem: NSObject, NSCopying, @unchecked Sendable {
  public struct ParticleProperty: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    // The names that files of Apple's editor use ("Color" and "Size"); the others follow them.
    public static let position = Self(rawValue: "Position"), angle = Self(rawValue: "Angle"), rotationAxis = Self(rawValue: "RotationAxis"), velocity = Self(rawValue: "Velocity"), angularVelocity = Self(rawValue: "AngularVelocity")
    public static let life = Self(rawValue: "Life"), color = Self(rawValue: "Color"), opacity = Self(rawValue: "Opacity"), size = Self(rawValue: "Size"), frame = Self(rawValue: "Frame"), frameRate = Self(rawValue: "FrameRate")
    public static let bounce = Self(rawValue: "Bounce"), charge = Self(rawValue: "Charge"), friction = Self(rawValue: "Friction"), contactPoint = Self(rawValue: "ContactPoint"), contactNormal = Self(rawValue: "ContactNormal")
    /// How many numbers it has.
    var width: Int { switch self { case .position, .rotationAxis, .velocity, .contactPoint, .contactNormal: 3; case .color: 4; default: 1 } }
  }

  open var emissionDuration: CGFloat = 1, emissionDurationVariation: CGFloat = 0, idleDuration: CGFloat = 0, idleDurationVariation: CGFloat = 0, loops = true, warmupDuration: CGFloat = 0
  open var birthRate: CGFloat = 1, birthRateVariation: CGFloat = 0
  open var emitterShape: SCNGeometry?, birthLocation = SCNParticleBirthLocation.surface, birthDirection = SCNParticleBirthDirection.constant, emittingDirection = SCNVector3(0, 1, 0), spreadingAngle: CGFloat = 0
  open var particleAngle: CGFloat = 0, particleAngleVariation: CGFloat = 0, particleVelocity: CGFloat = 0, particleVelocityVariation: CGFloat = 0, particleAngularVelocity: CGFloat = 0, particleAngularVelocityVariation: CGFloat = 0
  open var particleLifeSpan: CGFloat = 1, particleLifeSpanVariation: CGFloat = 0, particleSize: CGFloat = 1, particleSizeVariation: CGFloat = 0, particleIntensity: CGFloat = 1, particleIntensityVariation: CGFloat = 0
  open var particleColor: UIColor = .white, particleColorVariation = SCNVector4(0, 0, 0, 0), fresnelExponent: CGFloat = 0, stretchFactor: CGFloat = 0
  open var particleImage: Any? { didSet { made = nil } }
  open var imageSequenceRowCount = 1, imageSequenceColumnCount = 1, imageSequenceInitialFrame: CGFloat = 0, imageSequenceInitialFrameVariation: CGFloat = 0, imageSequenceFrameRate: CGFloat = 0, imageSequenceFrameRateVariation: CGFloat = 0
  open var imageSequenceAnimationMode = SCNParticleImageSequenceAnimationMode.repeat
  open var isAffectedByGravity = false, isAffectedByPhysicsFields = false, colliderNodes: [SCNNode]?, particleDiesOnCollision = false, acceleration = SCNVector3(0, 0, 0), dampingFactor: CGFloat = 0
  open var particleMass: CGFloat = 1, particleMassVariation: CGFloat = 0, particleCharge: CGFloat = 0, particleChargeVariation: CGFloat = 0, particleBounce: CGFloat = 0.7, particleBounceVariation: CGFloat = 0, particleFriction: CGFloat = 1, particleFrictionVariation: CGFloat = 0
  open var systemSpawnedOnCollision: SCNParticleSystem?, systemSpawnedOnDying: SCNParticleSystem?, systemSpawnedOnLiving: SCNParticleSystem?
  open var blendMode = SCNParticleBlendMode.additive { didSet { made = nil } }
  open var isLightingEnabled = false { didSet { made = nil } }
  open var writesToDepthBuffer = false { didSet { made = nil } }
  open var orientationMode = SCNParticleOrientationMode.billboardScreenAligned, sortingMode = SCNParticleSortingMode.none, orientationDirection = SCNVector3(0, 0, 0), isBlackPassEnabled = false
  open var isLocal = false, speedFactor: CGFloat = 1, propertyControllers: [ParticleProperty: SCNParticlePropertyController]?

  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  /// Reads a .scnp file of the app.
  public convenience init?(named name: String, inDirectory directory: String?) {
    let full = (name as NSString).pathExtension.isEmpty ? name + ".scnp" : name
    guard let path = Bundle.main.path(forResource: full, ofType: nil, inDirectory: directory) else { return nil }
    self.init(); do { try SceneFile.particles(URL(fileURLWithPath: path), self) } catch { return nil }
  }

  var handlers: [(event: SCNParticleEvent, names: [ParticleProperty], block: SCNParticleEventBlock)] = [], modifiers: [(stage: SCNParticleModifierStage, names: [ParticleProperty], block: SCNParticleModifierBlock)] = []
  /// Bumped by `reset()`.
  private(set) var round = 0
  open func reset() { round += 1; Changes.note() }
  open func handle(_ event: SCNParticleEvent, forProperties properties: [ParticleProperty], handler: @escaping SCNParticleEventBlock) { handlers.removeAll { $0.event == event }; handlers.append((event, properties, handler)) }
  open func addModifier(forProperties properties: [ParticleProperty], at stage: SCNParticleModifierStage, modifier: @escaping SCNParticleModifierBlock) { modifiers.append((stage, properties, modifier)) }
  open func removeModifiers(at stage: SCNParticleModifierStage) { modifiers.removeAll { $0.stage == stage } }
  open func removeAllModifiers() { modifiers = [] }

  open func copy(with zone: NSZone? = nil) -> Any {
    let c = SCNParticleSystem()
    let numbers: [ReferenceWritableKeyPath<SCNParticleSystem, CGFloat>] = Self.numbers.map(\.1), flags = Self.flags.map(\.1), wholes: [ReferenceWritableKeyPath<SCNParticleSystem, Int>] = [\.imageSequenceRowCount, \.imageSequenceColumnCount]
    for k in numbers { c[keyPath: k] = self[keyPath: k] }; for k in flags { c[keyPath: k] = self[keyPath: k] }; for k in wholes { c[keyPath: k] = self[keyPath: k] }
    (c.emitterShape, c.birthLocation, c.birthDirection, c.emittingDirection, c.particleColor, c.particleColorVariation, c.particleImage) = (emitterShape, birthLocation, birthDirection, emittingDirection, particleColor, particleColorVariation, particleImage)
    (c.imageSequenceAnimationMode, c.colliderNodes, c.acceleration, c.blendMode, c.orientationMode, c.sortingMode, c.orientationDirection) = (imageSequenceAnimationMode, colliderNodes, acceleration, blendMode, orientationMode, sortingMode, orientationDirection)
    (c.systemSpawnedOnCollision, c.systemSpawnedOnDying, c.systemSpawnedOnLiving) = (systemSpawnedOnCollision, systemSpawnedOnDying, systemSpawnedOnLiving)
    c.propertyControllers = propertyControllers?.mapValues { $0.copy() as! SCNParticlePropertyController }; (c.handlers, c.modifiers) = (handlers, modifiers)
    return c
  }
  public let _moves = _SCNMoves([:], rest: true)
  /// Does something while the values have what their animations say now.
  func asSeen<T>(at time: Double, _ body: () -> T) -> T {
    let paths = _moves.paths; if paths.isEmpty { return body() }
    let moved = Self.numbers.filter { paths.contains($0.0) }.map { ($0.1, self[keyPath: $0.1], CGFloat(_moves.seen($0.0, SIMD4(repeating: Float(self[keyPath: $0.1])), at: time).x)) }, color = particleColor
    for m in moved { self[keyPath: m.0] = m.2 }
    if paths.contains("particleColor") { 
      let c = _moves.seen("particleColor", linear(color.cgColor), at: time)
      func part(_ x: Float) -> CGFloat { CGFloat(x <= 0.0031308 ? max(x, 0) * 12.92 : 1.055 * pow(x, 1 / 2.4) - 0.055) }
      particleColor = UIColor(red: part(c.x), green: part(c.y), blue: part(c.z), alpha: CGFloat(c.w))
    }
    defer { for m in moved { self[keyPath: m.0] = m.1 }; particleColor = color }
    return body()
  }
  static let numbers: [(String, ReferenceWritableKeyPath<SCNParticleSystem, CGFloat>)] = [
    ("emissionDuration", \.emissionDuration), ("emissionDurationVariation", \.emissionDurationVariation), ("idleDuration", \.idleDuration), ("idleDurationVariation", \.idleDurationVariation), ("warmupDuration", \.warmupDuration),
    ("birthRate", \.birthRate), ("birthRateVariation", \.birthRateVariation), ("spreadingAngle", \.spreadingAngle), ("particleAngle", \.particleAngle), ("particleAngleVariation", \.particleAngleVariation),
    ("particleVelocity", \.particleVelocity), ("particleVelocityVariation", \.particleVelocityVariation), ("particleAngularVelocity", \.particleAngularVelocity), ("particleAngularVelocityVariation", \.particleAngularVelocityVariation),
    ("particleLifeSpan", \.particleLifeSpan), ("particleLifeSpanVariation", \.particleLifeSpanVariation), ("particleSize", \.particleSize), ("particleSizeVariation", \.particleSizeVariation),
    ("particleIntensity", \.particleIntensity), ("particleIntensityVariation", \.particleIntensityVariation), ("fresnelExponent", \.fresnelExponent), ("stretchFactor", \.stretchFactor),
    ("imageSequenceInitialFrame", \.imageSequenceInitialFrame), ("imageSequenceInitialFrameVariation", \.imageSequenceInitialFrameVariation), ("imageSequenceFrameRate", \.imageSequenceFrameRate),
    ("imageSequenceFrameRateVariation", \.imageSequenceFrameRateVariation), ("dampingFactor", \.dampingFactor), ("particleMass", \.particleMass), ("particleMassVariation", \.particleMassVariation),
    ("particleCharge", \.particleCharge), ("particleChargeVariation", \.particleChargeVariation), ("particleBounce", \.particleBounce), ("particleBounceVariation", \.particleBounceVariation),
    ("particleFriction", \.particleFriction), ("particleFrictionVariation", \.particleFrictionVariation), ("speedFactor", \.speedFactor)]
  static let flags: [(String, ReferenceWritableKeyPath<SCNParticleSystem, Bool>)] = [
    ("loops", \.loops), ("affectedByGravity", \.isAffectedByGravity), ("affectedByPhysicsFields", \.isAffectedByPhysicsFields), ("particleDiesOnCollision", \.particleDiesOnCollision),
    ("lightingEnabled", \.isLightingEnabled), ("blackPassEnabled", \.isBlackPassEnabled), ("isLocal", \.isLocal), ("writesToDepthBuffer", \.writesToDepthBuffer)]

  /// How the particles are painted.
  private var made: SCNMaterial?
  var material: SCNMaterial {
    if let made { return made }
    let m = SCNMaterial(); m.lightingModel = isLightingEnabled ? .lambert : .constant; m.isDoubleSided = true; m.writesToDepthBuffer = writesToDepthBuffer
    m.diffuse.contents = particleImage ?? UIColor.white
    m.blendMode = switch blendMode { case .additive: .add; case .subtract: .subtract; case .multiply: .multiply; case .screen: .screen; case .alpha: .alpha; case .replace: .replace }
    made = m; return m
  }
}

private extension UIColor {
  var rgba: SIMD4<Float> { var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0)); _ = getRed(&r, green: &g, blue: &b, alpha: &a); return SIMD4(Float(r), Float(g), Float(b), Float(a)) }
}

/// The particles of one system at one place.
final class Cloud {
  struct Particle {
    var place: SIMD3<Float>, speed: SIMD3<Float>, axis = SIMD3<Float>(0, 0, 1), angle: Float, spin: Float, life: Float, span: Float, size: Float, color: SIMD4<Float>, opacity: Float = 1
    var frame: Float, rate: Float, mass: Float, charge: Float, bounce: Float, friction: Float, touch = SIMD3<Float>.zero, normal = SIMD3<Float>.zero, bump = false, owed: Float = 0
  }
  let system: SCNParticleSystem, frame: simd_float4x4?, once: Bool
  private(set) var particles: [Particle] = []
  private var phase: Float = 0, long: Float = 0, idle: Float = 0, owed: Float = 0, burst = false, over = false, round: Int, warm = false, dice: UInt64, spawned: [Cloud] = [], trail: Cloud?, areas: (Mesh, [Float])?
  let shape = SCNGeometry(sources: [], elements: [])
  /// `frame` is its place in the world, or nil for that of its node.
  init(_ system: SCNParticleSystem, at frame: simd_float4x4? = nil, once: Bool = false, seed: UInt64 = 0x9E3779B97F4A7C15) { (self.system, self.frame, self.once, round, dice) = (system, frame, once, system.round, seed); begin() }

  /// Between -1 and 1. The same in every run, so that pictures can be compared.
  private func roll() -> Float { dice ^= dice << 13; dice ^= dice >> 7; dice ^= dice << 17; return Float(dice >> 40) / Float(1 << 23) - 1 }
  private func chance() -> Float { (roll() + 1) / 2 }
  private func vary(_ a: CGFloat, _ b: CGFloat) -> Float { b == 0 ? Float(a) : Float(a) + Float(b) * roll() }
  private func begin() { phase = 0; burst = false; long = max(0, vary(system.emissionDuration, system.emissionDurationVariation)); idle = max(0, vary(system.idleDuration, system.idleDurationVariation)) }
  var alive: Bool { !particles.isEmpty || (!over && system.birthRate > 0) || !spawned.isEmpty || trail != nil }

  /// Goes on by some seconds. Returns whether something is left to move.
  func step(_ seconds: Double, _ m: simd_float4x4, _ scene: SCNScene?, _ time: Double) -> Bool {
    let moves = system._moves.active(at: time), more = system.asSeen(at: time) { go(seconds, m, scene, time) }; return moves || more
  }
  private func go(_ seconds: Double, _ m: simd_float4x4, _ scene: SCNScene?, _ time: Double) -> Bool {
    if round != system.round { round = system.round; particles = []; spawned = []; trail = nil; over = false; warm = false; owed = 0; begin() }
    guard alive else { return false }
    if !warm { warm = true; var left = Double(system.warmupDuration); while left > 0 { advance(Float(min(left, 1 / 30)), m, scene, time); left -= 1 / 30 } }
    var left = seconds * Double(system.speedFactor); let most = 1.0 / 20
    // Few and longer steps after a pause, so that a slow machine doesn't fall further behind.
    let count = min(max(1, Int((left / most).rounded(.up))), 60); left /= Double(count)
    for _ in 0..<count { advance(Float(left), m, scene, time) }
    Changes.note(); return alive
  }

  private func advance(_ dt: Float, _ m: simd_float4x4, _ scene: SCNScene?, _ time: Double) {
    emit(dt, m); run(.preDynamics, dt); move(dt, m, scene, time); run(.postDynamics, dt); collide(dt, m, time)
    for i in particles.indices { particles[i].life -= dt }
    control(m, time)
    let gone = particles.indices.filter { particles[$0].life <= 0 }
    if !gone.isEmpty {
      tell(.death, gone); if let child = system.systemSpawnedOnDying { for i in gone { spawn(child, particles[i].place, m) } }
      particles.removeAll { $0.life <= 0 }
    }
    if let child = system.systemSpawnedOnLiving {
      let follower = trail ?? Cloud(child, at: .same, once: true, seed: dice | 1); trail = follower; follower.over = true
      for i in particles.indices {
        particles[i].owed += follower.vary(child.birthRate, child.birthRateVariation) * dt; let n = Int(particles[i].owed); particles[i].owed -= Float(n)
        if n > 0 { follower.add(n, simd_float4x4(position: system.isLocal ? m.point(particles[i].place) : particles[i].place, simd_quatf(vector: SIMD4(0, 0, 0, 1)), scale: .one)) }
      }
      follower.advance(dt, .same, scene, time)
      if over, particles.isEmpty, follower.particles.isEmpty { trail = nil }
    }
    for c in spawned { c.advance(dt, c.frame ?? m, scene, time) }; spawned.removeAll { !$0.alive }
  }
  private func spawn(_ child: SCNParticleSystem, _ place: SIMD3<Float>, _ m: simd_float4x4) {
    guard spawned.count < 256 else { return }; _ = roll()
    spawned.append(Cloud(child, at: simd_float4x4(position: system.isLocal ? m.point(place) : place, simd_quatf(vector: SIMD4(0, 0, 0, 1)), scale: .one), once: true, seed: dice | 1))
  }

  // MARK: Birth

  private func emit(_ dt: Float, _ m: simd_float4x4) {
    var left = dt
    while !over, left >= 0 {
      if long == 0 {   // all at once
        if !burst { burst = true; add(Int(vary(system.birthRate, system.birthRateVariation).rounded()), m) }
        if once || !system.loops { over = true } else if phase + left >= max(idle, 1 / 60) { left -= max(idle, 1 / 60) - phase; begin(); continue } else { phase += left }
        return
      }
      if phase < long {
        let part = min(left, long - phase); owed += max(0, vary(system.birthRate, system.birthRateVariation)) * part; phase += part; left -= part
        let n = Int(owed + 1e-4); owed = max(0, owed - Float(n)); add(n, m)
      }
      if phase < long { return }
      if once || !system.loops { over = true; return }
      if phase + left < long + idle { phase += left; return }
      left -= long + idle - phase; begin(); if left <= 0 { return }
    }
  }
  private func add(_ count: Int, _ m: simd_float4x4) {
    guard count > 0 else { return }
    let first = particles.count, count = min(count, max(0, 20000 - first)), turn = m.parts.turn, s = system, base = s.particleColor.rgba, off = SIMD4<Float>(s.particleColorVariation)
    for _ in 0..<count {
      var (place, normal) = start()
      var way: SIMD3<Float>
      switch s.birthDirection { case .constant: way = SIMD3(s.emittingDirection); case .surfaceNormal: way = normal; case .random: way = ball() }
      way = simd_length_squared(way) > 0 ? simd_normalize(way) : .zero
      if s.spreadingAngle > 0, way != .zero {
        let side = simd_normalize(simd_cross(way, abs(way.y) < 0.9 ? SIMD3(0, 1, 0) : SIMD3(1, 0, 0))), tilt = Float(s.spreadingAngle) * .pi / 180 * chance()
        way = simd_quatf(angle: .pi * roll(), axis: way).act(simd_quatf(angle: tilt, axis: side).act(way))
      }
      if !s.isLocal { place = m.point(place); way = turn.act(way) }
      var color = base; if off != .zero { color = varied(base, off) }
      let shine = max(0, vary(s.particleIntensity, s.particleIntensityVariation)); color = SIMD4(color.xyz * shine, color.w)
      let span = max(0.0001, vary(s.particleLifeSpan, s.particleLifeSpanVariation)), degree = Float.pi / 180
      particles.append(Particle(place: place, speed: way * vary(s.particleVelocity, s.particleVelocityVariation), axis: s.orientationMode == .free ? free() : SIMD3(0, 0, 1), angle: vary(s.particleAngle, s.particleAngleVariation) * degree,
        spin: vary(s.particleAngularVelocity, s.particleAngularVelocityVariation) * degree, life: span, span: span, size: max(0, vary(s.particleSize, s.particleSizeVariation)), color: color,
        frame: vary(s.imageSequenceInitialFrame, s.imageSequenceInitialFrameVariation), rate: vary(s.imageSequenceFrameRate, s.imageSequenceFrameRateVariation), mass: max(0.0001, vary(s.particleMass, s.particleMassVariation)),
        charge: vary(s.particleCharge, s.particleChargeVariation), bounce: vary(s.particleBounce, s.particleBounceVariation), friction: vary(s.particleFriction, s.particleFrictionVariation)))
    }
    if first < particles.count { tell(.birth, Array(first..<particles.count)) }
  }
  private func free() -> SIMD3<Float> { let d = SIMD3<Float>(system.orientationDirection); return simd_length_squared(d) > 0 ? simd_normalize(d) : ball() }
  private func ball() -> SIMD3<Float> { let z = roll(), a = Float.pi * roll(), r = sqrt(max(0, 1 - z * z)); return SIMD3(r * cos(a), r * sin(a), z) }
  /// The variation is one of hue, saturation, brightness and opacity.
  private func varied(_ c: SIMD4<Float>, _ off: SIMD4<Float>) -> SIMD4<Float> {
    let high = max(c.x, c.y, c.z), low = min(c.x, c.y, c.z), d = high - low
    var h: Float = d == 0 ? 0 : high == c.x ? (c.y - c.z) / d : high == c.y ? 2 + (c.z - c.x) / d : 4 + (c.x - c.y) / d; h = h / 6 + off.x * roll(); h -= h.rounded(.down)
    let s = max(0, min(1, (high == 0 ? 0 : d / high) + off.y * roll())), v = max(0, min(1, high + off.z * roll()))
    func f(_ n: Float) -> Float { let k = (n + h * 6).truncatingRemainder(dividingBy: 6); return v - v * s * max(0, min(k, 4 - k, 1)) }
    return SIMD4(f(5), f(3), f(1), max(0, min(1, c.w + off.w * roll())))
  }
  /// Where a particle starts, seen from the node, and which way is out there.
  private func start() -> (SIMD3<Float>, SIMD3<Float>) {
    guard let mesh = system.emitterShape?.mesh, !mesh.points.isEmpty else { return (.zero, SIMD3(0, 1, 0)) }
    if system.birthLocation == .vertex { let i = min(Int(chance() * Float(mesh.points.count)), mesh.points.count - 1); return (mesh.points[i], mesh.normals.indices.contains(i) ? mesh.normals[i] : SIMD3(0, 1, 0)) }
    let faces = mesh.parts.filter { $0.type != .line && $0.type != .point }.flatMap(\.faces)
    if areas?.0 !== mesh {
      var sum: Float = 0; let list = stride(from: 0, to: faces.count - 2, by: 3).map { i -> Float in
        let a = mesh.points[Int(faces[i])]; sum += simd_length(simd_cross(mesh.points[Int(faces[i + 1])] - a, mesh.points[Int(faces[i + 2])] - a)); return sum
      }
      areas = (mesh, list)
    }
    guard let sums = areas?.1, let whole = sums.last, whole > 0 else { return (mesh.points[0], SIMD3(0, 1, 0)) }
    let aim = chance() * whole; var low = 0, high = sums.count - 1; while low < high { let middle = (low + high) / 2; if sums[middle] < aim { low = middle + 1 } else { high = middle } }
    var u = chance(), v = chance(); if u + v > 1 { (u, v) = (1 - u, 1 - v) }
    let a = Int(faces[low * 3]), b = Int(faces[low * 3 + 1]), c = Int(faces[low * 3 + 2]), pa = mesh.points[a], pb = mesh.points[b], pc = mesh.points[c]
    var p = pa + (pb - pa) * u; p += (pc - pa) * v
    var n = simd_cross(pb - pa, pc - pa); if mesh.normals.count == mesh.points.count { n = mesh.normals[a] * (1 - u - v); n += mesh.normals[b] * u; n += mesh.normals[c] * v }
    // Inside, for shapes without dents: from the middle towards the skin.
    if system.birthLocation == .volume { let middle = (mesh.box.min + mesh.box.max) / 2; p = middle + (p - middle) * cbrt(chance()) }
    return (p, simd_length_squared(n) > 0 ? simd_normalize(n) : SIMD3(0, 1, 0))
  }

  // MARK: Movement

  private func move(_ dt: Float, _ m: simd_float4x4, _ scene: SCNScene?, _ time: Double) {
    let s = system, turn = m.parts.turn; var pull = SIMD3<Float>(s.acceleration)
    if s.isAffectedByGravity, let g = scene?.physicsWorld.gravity { let g = SIMD3<Float>(g); pull += s.isLocal ? turn.inverse.act(g) : g }
    let slow = exp(-max(0, Float(s.dampingFactor)) * dt), fields = s.isAffectedByPhysicsFields ? scene?.rootNode.fields(at: time) ?? [] : []
    for i in particles.indices {
      var p = particles[i], push = pull
      for (f, at) in fields {
        let place = s.isLocal ? m.point(p.place) : p.place, v = s.isLocal ? turn.act(p.speed) : p.speed
        if let force = f.force(mass: p.mass, charge: p.charge, at: place, moving: v, from: at, time) { push += (s.isLocal ? turn.inverse.act(force) : force) / p.mass }
      }
      p.speed = (p.speed + push * dt) * slow; p.normal = p.place; p.place += p.speed * dt; p.angle += p.spin * dt; p.frame += p.rate * dt
      particles[i] = p
    }
  }
  private func collide(_ dt: Float, _ m: simd_float4x4, _ time: Double) {
    guard let nodes = system.colliderNodes, !nodes.isEmpty else { return }
    run(.preCollision, dt)
    let back = m.inverse, turn = m.parts.turn, local = system.isLocal; var hits: [Int] = []
    for i in particles.indices {
      let from = local ? m.point(particles[i].normal) : particles[i].normal, to = local ? m.point(particles[i].place) : particles[i].place
      guard simd_length_squared(to - from) > 0, let hit = nodes.lazy.compactMap({ $0.meetWorld(from, to) }).first else { continue }
      var p = particles[i]; let n = SIMD3<Float>(hit.worldNormal), v = local ? turn.act(p.speed) : p.speed, into = n * simd_dot(v, n), along = v - into
      let after = along * max(0, 1 - (1 - p.friction)) - into * p.bounce, point = SIMD3<Float>(hit.worldCoordinates) + n * 1e-3
      p.speed = local ? turn.inverse.act(after) : after; p.place = local ? back.point(point) : point; p.touch = point; p.normal = n; p.bump = true
      if system.particleDiesOnCollision { p.life = 0 }
      particles[i] = p; hits.append(i)
      if let child = system.systemSpawnedOnCollision { spawn(child, p.place, m) }
    }
    if !hits.isEmpty { tell(.collision, hits) }
    run(.postCollision, dt)
  }

  // MARK: What the app changes

  private func read(_ p: Particle, _ name: SCNParticleSystem.ParticleProperty) -> SIMD4<Float> {
    switch name {
    case .position: SIMD4(p.place, 0); case .velocity: SIMD4(p.speed, 0); case .rotationAxis: SIMD4(p.axis, 0); case .contactPoint: SIMD4(p.touch, 0); case .contactNormal: SIMD4(p.normal, 0); case .color: p.color
    case .angle: SIMD4(repeating: p.angle); case .angularVelocity: SIMD4(repeating: p.spin); case .life: SIMD4(repeating: p.life); case .opacity: SIMD4(repeating: p.opacity); case .size: SIMD4(repeating: p.size)
    case .frame: SIMD4(repeating: p.frame); case .frameRate: SIMD4(repeating: p.rate); case .bounce: SIMD4(repeating: p.bounce); case .charge: SIMD4(repeating: p.charge); case .friction: SIMD4(repeating: p.friction)
    default: .zero
    }
  }
  private func write(_ v: SIMD4<Float>, _ name: SCNParticleSystem.ParticleProperty, _ p: inout Particle) {
    switch name {
    case .position: p.place = v.xyz; case .velocity: p.speed = v.xyz; case .rotationAxis: p.axis = v.xyz; case .color: p.color = v; case .angle: p.angle = v.x; case .angularVelocity: p.spin = v.x; case .life: p.life = v.x
    case .opacity: p.opacity = v.x; case .size: p.size = v.x; case .frame: p.frame = v.x; case .frameRate: p.rate = v.x; case .bounce: p.bounce = v.x; case .charge: p.charge = v.x; case .friction: p.friction = v.x
    default: break
    }
  }
  /// Lends the app the particles' numbers in memory of its own, and takes back what it wrote.
  private func lend(_ names: [SCNParticleSystem.ParticleProperty], _ body: (UnsafeMutablePointer<UnsafeMutableRawPointer>, UnsafeMutablePointer<Int>) -> Void) {
    let count = particles.count; guard count > 0, !names.isEmpty else { return }
    let lists = names.map { UnsafeMutablePointer<Float>.allocate(capacity: count * $0.width) }, places = UnsafeMutablePointer<UnsafeMutableRawPointer>.allocate(capacity: names.count), steps = UnsafeMutablePointer<Int>.allocate(capacity: names.count)
    defer { for l in lists { l.deallocate() }; places.deallocate(); steps.deallocate() }
    for (k, name) in names.enumerated() {
      let w = name.width; (places + k).initialize(to: UnsafeMutableRawPointer(lists[k])); (steps + k).initialize(to: w * 4)
      for i in 0..<count { let v = read(particles[i], name); for j in 0..<w { lists[k][i * w + j] = v[j] } }
    }
    body(places, steps)
    for (k, name) in names.enumerated() { let w = name.width; for i in 0..<count { var v = SIMD4<Float>.zero; for j in 0..<w { v[j] = lists[k][i * w + j] }; write(v, name, &particles[i]) } }
  }
  private func run(_ stage: SCNParticleModifierStage, _ dt: Float) { for one in system.modifiers where one.stage == stage { let n = particles.count; lend(one.names) { one.block($0, $1, 0, n, dt) } } }
  private func tell(_ event: SCNParticleEvent, _ which: [Int]) {
    for one in system.handlers where one.event == event { var list = which.map { UInt32($0) }; let n = list.count; lend(one.names) { a, b in list.withUnsafeMutableBufferPointer { one.block(a, b, $0.baseAddress, n) } } }
  }
  /// What the animations say. Size, color and opacity scale what the particle was born with; `seen` holds it, so that nothing adds up.
  private(set) var seen: [(size: Float, color: SIMD4<Float>, opacity: Float)] = []
  private func control(_ m: simd_float4x4, _ time: Double) {
    guard let all = system.propertyControllers, !all.isEmpty else { return }
    for (name, c) in all where ![.size, .color, .opacity].contains(name) {
      for i in particles.indices { if let v = c.value(input(c, particles[i], m, time)) { write(v, name, &particles[i]) } }
    }
  }
  private func input(_ c: SCNParticlePropertyController, _ p: Particle, _ m: simd_float4x4, _ time: Double) -> Float {
    switch c.inputMode {
    case .overLife: max(0, min(1, 1 - p.life / p.span))
    case .overDistance: simd_length((system.isLocal ? m.point(p.place) : p.place) - (c.inputOrigin?.drawnWorld(at: time) ?? m).columns.3.xyz)
    case .overOtherProperty: c.inputProperty.map { read(p, $0).x } ?? 0
    }
  }

  // MARK: Pictures

  /// Everything to draw: a net of flat squares in the world for each system.
  func draw(_ m: simd_float4x4, _ eye: simd_float4x4, _ time: Double, _ out: (Mesh, Cloud) -> Void) {
    if let mesh = mesh(m, eye, time) { out(mesh, self) }
    trail?.draw(.same, eye, time, out); for c in spawned { c.draw(c.frame ?? m, eye, time, out) }
  }
  private func mesh(_ m: simd_float4x4, _ eye: simd_float4x4, _ time: Double) -> Mesh? {
    guard !particles.isEmpty else { return nil }
    let s = system, mesh = Mesh(), right = eye.columns.0.xyz, up = eye.columns.1.xyz, front = eye.columns.2.xyz, from = eye.columns.3.xyz, turn = m.parts.turn
    let rows = max(1, s.imageSequenceRowCount), across = max(1, s.imageSequenceColumnCount), frames = rows * across, controls = s.propertyControllers ?? [:], aim = SIMD3<Float>(s.orientationDirection)
    var list = particles
    func far(_ p: Particle) -> Float { let w = s.isLocal ? m.point(p.place) : p.place; return s.sortingMode == .distance ? simd_length_squared(w - from) : simd_dot(from - w, front) }
    switch s.sortingMode { case .none, .oldestFirst: break; case .youngestFirst: list.reverse(); case .distance, .projectedDepth: list = list.map { (far($0), $0) }.sorted { $0.0 > $1.0 }.map(\.1) }
    mesh.part()
    for p in list {
      var size = p.size, color = p.color, clear = p.opacity
      if let c = controls[.size], let v = c.value(input(c, p, m, time)) { size *= v.x }
      if let c = controls[.color], let v = c.value(input(c, p, m, time)) { color *= v }
      if let c = controls[.opacity], let v = c.value(input(c, p, m, time)) { clear *= v.x }
      color.w = max(0, min(1, color.w * clear)); if size <= 0 || color.w <= 0 { continue }
      let place = s.isLocal ? m.point(p.place) : p.place, speed = s.isLocal ? turn.act(p.speed) : p.speed
      var x = right, y = up, n = front
      switch s.orientationMode {
      case .billboardScreenAligned: break
      case .billboardViewAligned: n = simd_length_squared(from - place) > 0 ? simd_normalize(from - place) : front; x = simd_normalize(simd_cross(up, n)); y = simd_cross(n, x)
      case .billboardYAligned: y = SIMD3(0, 1, 0); x = simd_cross(y, from - place); x = simd_length_squared(x) > 0 ? simd_normalize(x) : right; n = simd_cross(x, y)
      case .free: n = simd_length_squared(p.axis) > 0 ? simd_normalize(p.axis) : front; x = simd_normalize(simd_cross(abs(n.y) < 0.9 ? SIMD3(0, 1, 0) : SIMD3(1, 0, 0), n)); y = simd_cross(n, x)
      }
      if aim != .zero, s.orientationMode != .free { let flat = aim - n * simd_dot(aim, n); if simd_length_squared(flat) > 1e-9 { y = simd_normalize(flat); x = simd_cross(y, n) } }
      if p.angle != 0 { let c = cos(p.angle), t = sin(p.angle); (x, y) = (x * c + y * t, y * c - x * t) }
      var wide = x * (size / 2), tall = y * (size / 2)
      if s.stretchFactor > 0 { let flat = speed - n * simd_dot(speed, n), l = simd_length(flat); if l > 1e-6 { y = flat / l; x = simd_cross(y, n); wide = x * (size / 2); tall = y * (size / 2 + l * Float(s.stretchFactor) / 2) } }
      var low = SIMD2<Float>(0, 0), step = SIMD2<Float>(1, 1)
      if frames > 1 {
        var f = Int(p.frame.rounded(.down))
        switch s.imageSequenceAnimationMode { case .repeat: f = ((f % frames) + frames) % frames; case .clamp: f = max(0, min(frames - 1, f)); case .autoReverse: let r = frames * 2 - 2; f = ((f % r) + r) % r; if f >= frames { f = r - f } }
        step = SIMD2(1 / Float(across), 1 / Float(rows)); low = SIMD2(Float(f % across), Float(f / across)) * step
      }
      let a = mesh.add(place - wide + tall, n, low), b = mesh.add(place - wide - tall, n, low + SIMD2(0, step.y)), c = mesh.add(place + wide + tall, n, low + SIMD2(step.x, 0)), d = mesh.add(place + wide - tall, n, low + step)
      mesh.face(a, b, c); mesh.face(c, b, d); for _ in 0..<4 { mesh.colors.append(color) }
    }
    return mesh.points.isEmpty ? nil : mesh
  }
}

extension SCNNode {
  open var particleSystems: [SCNParticleSystem]? { let all = clouds.filter { $0.frame == nil }.map(\.system); return all.isEmpty ? nil : all }
  open func addParticleSystem(_ system: SCNParticleSystem) { clouds.append(Cloud(system)); Changes.note() }
  open func removeParticleSystem(_ system: SCNParticleSystem) { clouds.removeAll { $0.system === system && $0.frame == nil }; Changes.note() }
  open func removeAllParticleSystems() { clouds.removeAll { $0.frame == nil }; Changes.note() }

  /// The forces around, each with its place in the world.
  func fields(at time: Double) -> [(SCNPhysicsField, simd_float4x4)] {
    var out: [(SCNPhysicsField, simd_float4x4)] = []; walk { if let f = $0.physicsField, f.isActive { out.append((f, $0.drawnWorld(at: time))) }; return false }; return out
  }
  /// Where a line in the world first hits this node or one below it.
  func meetWorld(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> SCNHitTestResult? { let back = simdWorldTransform.inverse; return hitTestWithSegment(from: SCNVector3(back.point(a)), to: SCNVector3(back.point(b))).first }
}
extension SCNScene {
  open var particleSystems: [SCNParticleSystem]? { let all = rootNode.clouds.filter { $0.frame != nil }.map(\.system); return all.isEmpty ? nil : all }
  open func addParticleSystem(_ system: SCNParticleSystem, transform: SCNMatrix4) { rootNode.clouds.append(Cloud(system, at: simd_float4x4(transform))); Changes.note() }
  open func removeParticleSystem(_ system: SCNParticleSystem) { rootNode.clouds.removeAll { $0.system === system && $0.frame != nil }; Changes.note() }
  open func removeAllParticleSystems() { rootNode.clouds.removeAll { $0.frame != nil }; Changes.note() }
}
