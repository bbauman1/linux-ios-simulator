import CoreGraphics
import UIKit
internal import SimSound

/// A description of a change. An `ActionRunner` carries it out on one node, so the same action can run on many.
open class SKAction: NSObject, NSCopying {
  indirect enum Kind {
    /// Called when it starts; what it gives back gets the eased progress and the seconds since the start.
    case timed(@MainActor (SKNode) -> (_ progress: CGFloat, _ time: CGFloat) -> Void)
    case instant(@MainActor (SKNode) -> Void)
    case wait
    /// Called in every step with its seconds, until it gives back true
    case open(@MainActor (SKNode) -> (_ seconds: Double) -> Bool)
    case sequence([SKAction]), group([SKAction]), loop(SKAction, Int?)
    case child(SKAction, String)
  }
  let kind: Kind
  /// Makes the opposite action. Nil for the ones that have none, which stay as they are.
  var opposite: (() -> SKAction)?
  open var duration: TimeInterval
  open var timingMode = SKActionTimingMode.linear
  open var timingFunction: SKActionTimingFunction = { $0 }
  open var speed: CGFloat = 1

  init(_ kind: Kind, _ duration: TimeInterval = 0, opposite: (() -> SKAction)? = nil) { self.kind = kind; self.duration = duration; self.opposite = opposite }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = SKAction(kind, duration, opposite: opposite)
    copy.timingMode = timingMode; copy.timingFunction = timingFunction; copy.speed = speed
    return copy
  }
  open func reversed() -> SKAction {
    guard let action = opposite?() else { return copy() as! SKAction }
    action.timingMode = timingMode; action.timingFunction = timingFunction; action.speed = speed
    return action
  }
  func eased(_ t: CGFloat) -> CGFloat {
    let t: CGFloat = switch timingMode {
    case .linear: t
    case .easeIn: t * t
    case .easeOut: t * (2 - t)
    case .easeInEaseOut: t * t * (3 - 2 * t)
    }
    return CGFloat(timingFunction(Float(t)))
  }

  // MARK: Building blocks

  /// Adds up to `amount`, so that several can change the same value at once.
  private class func by(_ amount: CGFloat, _ duration: TimeInterval, _ path: ReferenceWritableKeyPath<SKNode, CGFloat>) -> SKAction {
    SKAction(.timed { node in
      var last: CGFloat = 0
      return { t, _ in node[keyPath: path] += (t - last) * amount; last = t }
    }, duration) { by(-amount, duration, path) }
  }
  private class func to(_ value: CGFloat, _ duration: TimeInterval, _ path: ReferenceWritableKeyPath<SKNode, CGFloat>) -> SKAction {
    SKAction(.timed { node in
      let start = node[keyPath: path]
      return { t, _ in node[keyPath: path] = start + (value - start) * t }
    }, duration)
  }
  private class func both(_ a: SKAction, _ b: SKAction) -> SKAction {
    guard case .timed(let first) = a.kind, case .timed(let second) = b.kind else { return a }
    return SKAction(.timed { node in let x = first(node), y = second(node); return { x($0, $1); y($0, $1) } }, a.duration,
                    opposite: a.opposite == nil ? nil : { both(a.opposite!(), b.opposite!()) })
  }
  private class func sprite(_ duration: TimeInterval, _ body: @escaping @MainActor (SKSpriteNode) -> (CGFloat, CGFloat) -> Void) -> SKAction {
    SKAction(.timed { node in (node as? SKSpriteNode).map(body) ?? { _, _ in } }, duration)
  }
  private class func body(_ duration: TimeInterval, _ push: @escaping @MainActor (SKPhysicsBody, SKNode, CGFloat) -> Void) -> SKAction {
    SKAction(.timed { node in
      var last: CGFloat = 0
      return { _, time in if let body = node.physicsBody { push(body, node, duration > 0 ? (time - last) / duration : 1) }; last = time }
    }, duration)
  }

  // MARK: Moving

  open class func move(by delta: CGVector, duration: TimeInterval) -> SKAction { moveBy(x: delta.dx, y: delta.dy, duration: duration) }
  open class func moveBy(x: CGFloat, y: CGFloat, duration: TimeInterval) -> SKAction { both(by(x, duration, \.position.x), by(y, duration, \.position.y)) }
  open class func move(to location: CGPoint, duration: TimeInterval) -> SKAction { both(to(location.x, duration, \.position.x), to(location.y, duration, \.position.y)) }
  open class func moveTo(x: CGFloat, duration: TimeInterval) -> SKAction { to(x, duration, \.position.x) }
  open class func moveTo(y: CGFloat, duration: TimeInterval) -> SKAction { to(y, duration, \.position.y) }
  open class func rotate(byAngle radians: CGFloat, duration: TimeInterval) -> SKAction { by(radians, duration, \.zRotation) }
  open class func rotate(toAngle radians: CGFloat, duration: TimeInterval) -> SKAction { to(radians, duration, \.zRotation) }
  open class func rotate(toAngle radians: CGFloat, duration: TimeInterval, shortestUnitArc: Bool) -> SKAction {
    guard shortestUnitArc else { return rotate(toAngle: radians, duration: duration) }
    return SKAction(.timed { node in
      let start = node.zRotation, turn = remainder(radians - start, 2 * .pi)
      return { t, _ in node.zRotation = t < 1 ? start + turn * t : radians }
    }, duration)
  }
  open class func speed(by speed: CGFloat, duration: TimeInterval) -> SKAction { by(speed, duration, \.speed) }
  open class func speed(to speed: CGFloat, duration: TimeInterval) -> SKAction { to(speed, duration, \.speed) }

  // MARK: Size

  open class func scale(by scale: CGFloat, duration: TimeInterval) -> SKAction { scaleX(by: scale, y: scale, duration: duration) }
  open class func scaleX(by xScale: CGFloat, y yScale: CGFloat, duration: TimeInterval) -> SKAction {
    SKAction(.timed { node in
      let x = node.xScale, y = node.yScale
      return { t, _ in node.xScale = x * (1 + (xScale - 1) * t); node.yScale = y * (1 + (yScale - 1) * t) }
    }, duration) { scaleX(by: 1 / xScale, y: 1 / yScale, duration: duration) }
  }
  open class func scale(to scale: CGFloat, duration: TimeInterval) -> SKAction { scaleX(to: scale, y: scale, duration: duration) }
  open class func scaleX(to xScale: CGFloat, y yScale: CGFloat, duration: TimeInterval) -> SKAction { both(to(xScale, duration, \.xScale), to(yScale, duration, \.yScale)) }
  open class func scaleX(to scale: CGFloat, duration: TimeInterval) -> SKAction { to(scale, duration, \.xScale) }
  open class func scaleY(to scale: CGFloat, duration: TimeInterval) -> SKAction { to(scale, duration, \.yScale) }
  open class func scale(to size: CGSize, duration: TimeInterval) -> SKAction {
    sprite(duration) { node in
      let x = node.xScale, y = node.yScale, now = node.size
      let toX = now.width == 0 ? x : x * size.width / now.width, toY = now.height == 0 ? y : y * size.height / now.height
      return { t, _ in node.xScale = x + (toX - x) * t; node.yScale = y + (toY - y) * t }
    }
  }
  open class func resize(byWidth width: CGFloat, height: CGFloat, duration: TimeInterval) -> SKAction {
    let action = sprite(duration) { node in
      var last: CGFloat = 0
      return { t, _ in node.size.width += (t - last) * width; node.size.height += (t - last) * height; last = t }
    }
    action.opposite = { resize(byWidth: -width, height: -height, duration: duration) }
    return action
  }
  open class func resize(toWidth width: CGFloat, height: CGFloat, duration: TimeInterval) -> SKAction { resize(width, height, duration) }
  open class func resize(toWidth width: CGFloat, duration: TimeInterval) -> SKAction { resize(width, nil, duration) }
  open class func resize(toHeight height: CGFloat, duration: TimeInterval) -> SKAction { resize(nil, height, duration) }
  private class func resize(_ width: CGFloat?, _ height: CGFloat?, _ duration: TimeInterval) -> SKAction {
    sprite(duration) { node in
      let start = node.size
      return { t, _ in
        if let width { node.size.width = start.width + (width - start.width) * t }
        if let height { node.size.height = start.height + (height - start.height) * t }
      }
    }
  }

  // MARK: Looks

  open class func fadeIn(withDuration duration: TimeInterval) -> SKAction { let a = to(1, duration, \.alpha); a.opposite = { fadeOut(withDuration: duration) }; return a }
  open class func fadeOut(withDuration duration: TimeInterval) -> SKAction { let a = to(0, duration, \.alpha); a.opposite = { fadeIn(withDuration: duration) }; return a }
  open class func fadeAlpha(by factor: CGFloat, duration: TimeInterval) -> SKAction { by(factor, duration, \.alpha) }
  open class func fadeAlpha(to alpha: CGFloat, duration: TimeInterval) -> SKAction { to(alpha, duration, \.alpha) }
  open class func hide() -> SKAction { SKAction(.instant { $0.isHidden = true }) { unhide() } }
  open class func unhide() -> SKAction { SKAction(.instant { $0.isHidden = false }) { hide() } }
  open class func setTexture(_ texture: SKTexture) -> SKAction { setTexture(texture, resize: false) }
  open class func setTexture(_ texture: SKTexture, resize: Bool) -> SKAction {
    SKAction(.instant { node in
      guard let node = node as? SKSpriteNode else { return }
      node.texture = texture
      if resize { node.size = texture.size() }
    })
  }
  open class func animate(with textures: [SKTexture], timePerFrame seconds: TimeInterval) -> SKAction { animate(with: textures, timePerFrame: seconds, resize: false, restore: true) }
  open class func animate(with textures: [SKTexture], timePerFrame seconds: TimeInterval, resize: Bool, restore: Bool) -> SKAction {
    let action = sprite(seconds * Double(textures.count)) { node in
      let start = node.texture, size = node.size
      return { t, time in
        guard !textures.isEmpty else { return }
        if t >= 1, restore { node.texture = start; if resize { node.size = size }; return }
        let texture = textures[min(max(Int(Double(t) * Double(textures.count)), 0), textures.count - 1)]
        guard node.texture !== texture else { return }
        node.texture = texture
        if resize { node.size = texture.size() }
      }
    }
    action.opposite = { animate(with: textures.reversed(), timePerFrame: seconds, resize: resize, restore: restore) }
    return action
  }
  open class func setNormalTexture(_ texture: SKTexture) -> SKAction { setNormalTexture(texture, resize: false) }
  open class func setNormalTexture(_ texture: SKTexture, resize: Bool) -> SKAction {
    SKAction(.instant { node in if let node = node as? SKSpriteNode { node.normalTexture = texture; if resize { node.size = texture.size() } } })
  }
  open class func animate(withNormalTextures textures: [SKTexture], timePerFrame seconds: TimeInterval) -> SKAction { animate(withNormalTextures: textures, timePerFrame: seconds, resize: false, restore: true) }
  open class func animate(withNormalTextures textures: [SKTexture], timePerFrame seconds: TimeInterval, resize: Bool, restore: Bool) -> SKAction {
    let action = sprite(seconds * Double(textures.count)) { node in
      let start = node.normalTexture, size = node.size
      return { t, _ in
        guard !textures.isEmpty else { return }
        if t >= 1, restore { node.normalTexture = start; if resize { node.size = size }; return }
        let texture = textures[min(max(Int(Double(t) * Double(textures.count)), 0), textures.count - 1)]
        node.normalTexture = texture; if resize { node.size = texture.size() }
      }
    }
    action.opposite = { animate(withNormalTextures: textures.reversed(), timePerFrame: seconds, resize: resize, restore: restore) }
    return action
  }
  open class func colorize(with color: UIColor, colorBlendFactor: CGFloat, duration: TimeInterval) -> SKAction {
    sprite(duration) { node in
      let from = rgba(node.color), to = rgba(color), start = node.colorBlendFactor
      return { t, _ in node.color = uiColor(from + (to - from) * Float(t)); node.colorBlendFactor = start + (colorBlendFactor - start) * t }
    }
  }
  open class func colorize(withColorBlendFactor colorBlendFactor: CGFloat, duration: TimeInterval) -> SKAction {
    sprite(duration) { node in
      let start = node.colorBlendFactor
      return { t, _ in node.colorBlendFactor = start + (colorBlendFactor - start) * t }
    }
  }

  // MARK: Paths

  open class func follow(_ path: CGPath, duration: TimeInterval) -> SKAction { follow(path, asOffset: true, orientToPath: true, duration: duration) }
  open class func follow(_ path: CGPath, asOffset offset: Bool, orientToPath orient: Bool, duration: TimeInterval) -> SKAction {
    let track = Track(path)
    return follow(track, offset, orient, duration)
  }
  open class func follow(_ path: CGPath, speed: CGFloat) -> SKAction { follow(path, asOffset: true, orientToPath: true, speed: speed) }
  open class func follow(_ path: CGPath, asOffset offset: Bool, orientToPath orient: Bool, speed: CGFloat) -> SKAction {
    let track = Track(path)
    return follow(track, offset, orient, speed > 0 ? Double(track.length / speed) : 0)
  }
  private class func follow(_ track: Track, _ offset: Bool, _ orient: Bool, _ duration: TimeInterval) -> SKAction {
    SKAction(.timed { node in
      let start = offset ? node.position : .zero
      return { t, _ in
        let (point, angle) = track.at(t)
        node.position = CGPoint(x: start.x + point.x, y: start.y + point.y)
        if orient { node.zRotation = angle - .pi / 2 }
      }
    }, duration) { follow(track.reversed, offset, orient, duration) }
  }

  // MARK: Physics

  open class func applyForce(_ force: CGVector, duration: TimeInterval) -> SKAction {
    body(duration) { body, _, part in body.applyImpulse(CGVector(dx: force.dx * part * duration, dy: force.dy * part * duration)) }
  }
  open class func applyForce(_ force: CGVector, at point: CGPoint, duration: TimeInterval) -> SKAction {
    body(duration) { body, node, part in
      guard let scene = node.scene else { return }
      body.applyImpulse(CGVector(dx: force.dx * part * duration, dy: force.dy * part * duration), at: scene.convert(point, from: node))
    }
  }
  open class func applyTorque(_ torque: CGFloat, duration: TimeInterval) -> SKAction { body(duration) { body, _, part in body.applyAngularImpulse(torque * part * duration) } }
  open class func applyImpulse(_ impulse: CGVector, duration: TimeInterval) -> SKAction { body(duration) { body, _, part in body.applyImpulse(CGVector(dx: impulse.dx * part, dy: impulse.dy * part)) } }
  open class func applyImpulse(_ impulse: CGVector, at point: CGPoint, duration: TimeInterval) -> SKAction {
    body(duration) { body, node, part in if let scene = node.scene { body.applyImpulse(CGVector(dx: impulse.dx * part, dy: impulse.dy * part), at: scene.convert(point, from: node)) } }
  }
  private class func change(_ path: ReferenceWritableKeyPath<SKPhysicsBody, CGFloat>, _ duration: TimeInterval, _ goal: @escaping (CGFloat) -> CGFloat) -> SKAction {
    SKAction(.timed { node in
      guard let body = node.physicsBody else { return { _, _ in } }
      let from = body[keyPath: path], to = goal(from); return { t, _ in body[keyPath: path] = from + (to - from) * t }
    }, duration)
  }
  open class func changeMass(to v: Float, duration: TimeInterval) -> SKAction { change(\.mass, duration) { _ in CGFloat(v) } }
  open class func changeMass(by v: Float, duration: TimeInterval) -> SKAction { let a = change(\.mass, duration) { $0 + CGFloat(v) }; a.opposite = { changeMass(by: -v, duration: duration) }; return a }
  open class func changeCharge(to v: Float, duration: TimeInterval) -> SKAction { change(\.charge, duration) { _ in CGFloat(v) } }
  open class func changeCharge(by v: Float, duration: TimeInterval) -> SKAction { let a = change(\.charge, duration) { $0 + CGFloat(v) }; a.opposite = { changeCharge(by: -v, duration: duration) }; return a }
  private class func field(_ duration: TimeInterval, _ key: ReferenceWritableKeyPath<SKFieldNode, Float> = \.falloff, _ goal: @escaping (Float) -> Float) -> SKAction {
    SKAction(.timed { node in
      guard let node = node as? SKFieldNode else { return { _, _ in } }
      let from = node[keyPath: key], to = goal(from); return { t, _ in node[keyPath: key] = from + (to - from) * Float(t) }
    }, duration)
  }
  open class func falloff(to falloff: Float, duration: TimeInterval) -> SKAction { field(duration) { _ in falloff } }
  open class func strength(to strength: Float, duration: TimeInterval) -> SKAction { field(duration, \.strength) { _ in strength } }
  open class func strength(by strength: Float, duration: TimeInterval) -> SKAction { let a = field(duration, \.strength) { $0 + strength }; a.opposite = { Self.strength(by: -strength, duration: duration) }; return a }
  open class func falloff(by falloff: Float, duration: TimeInterval) -> SKAction { let a = field(duration) { $0 + falloff }; a.opposite = { Self.falloff(by: -falloff, duration: duration) }; return a }
  open class func applyAngularImpulse(_ impulse: CGFloat, duration: TimeInterval) -> SKAction { body(duration) { body, _, part in body.applyAngularImpulse(impulse * part) } }

  // MARK: Everything else

  open class func wait(forDuration seconds: TimeInterval) -> SKAction { SKAction(.wait, seconds) }
  open class func wait(forDuration seconds: TimeInterval, withRange range: TimeInterval) -> SKAction { SKAction(.wait, max(0, seconds + .random(in: -abs(range) / 2...abs(range) / 2))) }
  open class func removeFromParent() -> SKAction { SKAction(.instant { $0.removeFromParent() }) }
  open class func run(_ block: @escaping () -> Void) -> SKAction { SKAction(.instant { _ in block() }) }
  open class func run(_ block: @escaping () -> Void, queue: DispatchQueue) -> SKAction { let block = UnsafeSend(block); return SKAction(.instant { _ in queue.async { block.value() } }) }
  open class func run(_ action: SKAction, onChildWithName name: String) -> SKAction { SKAction(.child(action, name), action.duration) { run(action.reversed(), onChildWithName: name) } }
  open class func customAction(withDuration seconds: TimeInterval, actionBlock block: @escaping (SKNode, CGFloat) -> Void) -> SKAction {
    SKAction(.timed { node in { _, time in block(node, time) } }, seconds)
  }
  open class func perform(_ selector: Selector, onTarget target: Any) -> SKAction { SKAction(.instant { _ in _ = (target as? NSObject)?.perform(selector) }) }
  open class func sequence(_ actions: [SKAction]) -> SKAction {
    SKAction(.sequence(actions), actions.reduce(0) { $0 + $1.length }) { sequence(actions.reversed().map { $0.reversed() }) }
  }
  open class func group(_ actions: [SKAction]) -> SKAction { SKAction(.group(actions), actions.map(\.length).max() ?? 0) { group(actions.map { $0.reversed() }) } }
  open class func `repeat`(_ action: SKAction, count: Int) -> SKAction { SKAction(.loop(action, count), action.length * Double(count)) { `repeat`(action.reversed(), count: count) } }
  open class func repeatForever(_ action: SKAction) -> SKAction { SKAction(.loop(action, nil), .infinity) { repeatForever(action.reversed()) } }
  private var length: TimeInterval { speed > 0 ? duration / Double(speed) : .infinity }

  // MARK: Sound

  /// The file is read now, so that it is heard at once when the action runs.
  open class func playSoundFileNamed(_ name: String, waitForCompletion wait: Bool) -> SKAction {
    guard let url = GameSound.find(name) else { return SKAction(.wait) }
    let ready = GameSound(url)
    let start = SKAction(.instant { _ in ready.copy().playOnce() })
    return wait ? group([start, SKAction(.wait, SoundLength.of(url))]) : start
  }
  private class func sound(_ duration: TimeInterval = 0, _ change: @escaping @MainActor (SKAudioNode, GameSound) -> (CGFloat) -> Void) -> SKAction {
    SKAction(.timed { node in
      guard let node = node as? SKAudioNode, let sound = node.sound else { return { _, _ in } }
      let step = change(node, sound); return { t, _ in step(t) }
    }, duration)
  }
  open class func play() -> SKAction { sound { node, sound in { _ in node.held = false; sound.play(looped: node.autoplayLooped); node.watch() } } }
  open class func pause() -> SKAction { sound { node, sound in { _ in node.asked = true; node.held = false; sound.pause() } } }
  open class func stop() -> SKAction { sound { node, sound in { _ in node.asked = true; node.held = false; sound.stop() } } }
  open class func changeVolume(to volume: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in let from = sound.volume; return { sound.volume = from + (volume - from) * Float($0) } } }
  open class func changeVolume(by volume: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in let from = sound.volume; return { sound.volume = from + volume * Float($0) } } }
  open class func changePlaybackRate(to rate: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in { if $0 >= 1 { sound.rate = rate } } } }
  open class func changePlaybackRate(by rate: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in { if $0 >= 1 { sound.rate += rate } } } }
  open class func stereoPan(to pan: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in let from = sound.pan; return { sound.pan = from + (pan - from) * Float($0) } } }
  open class func stereoPan(by pan: Float, duration: TimeInterval) -> SKAction { sound(duration) { _, sound in let from = sound.pan; return { sound.pan = from + pan * Float($0) } } }

  // The place of a sound in the scene makes no difference yet, and neither do walls and rooms. These only take their time.
  open class func changeReverb(to reverb: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }
  open class func changeReverb(by reverb: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }
  open class func changeObstruction(to obstruction: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }
  open class func changeObstruction(by obstruction: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }
  open class func changeOcclusion(to occlusion: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }
  open class func changeOcclusion(by occlusion: Float, duration: TimeInterval) -> SKAction { SKAction(.wait, duration) }

  /// An action from an .sks file isn't read; it takes no time.
  public convenience init?(named name: String) { return nil }
  public convenience init?(named name: String, duration: TimeInterval) { return nil }
  public convenience init?(named name: String, from url: URL) { return nil }
  public convenience init?(named name: String, from url: URL, duration: TimeInterval) { return nil }
}

struct UnsafeSend<T>: @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

@MainActor final class ActionRunner {
  let action: SKAction, done: (() -> Void)?
  var cancelled = false
  private var time = 0.0, tick: ((CGFloat, CGFloat) -> Void)?, parts: [ActionRunner]?, index = 0, started = false
  init(_ action: SKAction, done: (() -> Void)? = nil) { self.action = action; self.done = done }

  /// Goes on for `seconds`. Gives back the seconds it didn't need once it has finished, and nil before.
  /// An action of a node begins in the frame that first sees it, which is its time 0.
  var isNew = false
  func step(_ node: SKNode, _ seconds: Double) -> Double? {
    guard !cancelled else { return nil }
    let speed = Double(action.speed), seconds = isNew ? 0 : seconds * speed; isNew = false
    guard let left = advance(node, seconds) else { return nil }
    return speed > 0 ? left / speed : 0
  }
  private func advance(_ node: SKNode, _ seconds: Double) -> Double? {
    switch action.kind {
    case .instant(let run): run(node); return seconds
    case .open(let begin):
      if until == nil { until = begin(node) }
      return until!(seconds) ? 0 : nil
    case .wait: time += seconds; return time >= action.duration ? time - action.duration : nil
    case .timed(let begin):
      if tick == nil { tick = begin(node) }
      time += seconds
      let ended = time >= action.duration, now = min(time, action.duration)
      tick?(ended ? action.eased(1) : action.eased(CGFloat(now / action.duration)), CGFloat(now))
      return ended ? time - action.duration : nil
    case .sequence(let actions):
      var left = seconds
      while index < actions.count {
        if parts == nil { parts = [ActionRunner(actions[index])] }
        guard let rest = parts![0].step(node, left), !cancelled else { return nil }
        left = rest; index += 1; parts = nil
      }
      return left
    case .group(let actions):
      if !started { parts = actions.map { ActionRunner($0) }; started = true; time = .infinity }
      var running: [ActionRunner] = []
      for part in parts ?? [] { if let rest = part.step(node, seconds) { time = min(time, rest) } else { running.append(part) } }
      parts = running
      guard running.isEmpty else { time = .infinity; return nil }
      return time.isFinite ? time : seconds
    case .loop(let inner, let count):
      var left = seconds
      while count.map({ index < $0 }) ?? true {
        if parts == nil { parts = [ActionRunner(inner)] }
        let before = left
        guard let rest = parts![0].step(node, left), !cancelled else { return nil }
        left = rest; index += 1; parts = nil
        // An endless loop of actions without a length runs once a frame.
        if count == nil, left >= before { return nil }
      }
      return left
    case .child(let inner, let name):
      if !started { started = true; parts = [ActionRunner(inner)]; found = node.childNode(withName: name) }
      guard let found else { return seconds }
      return parts![0].step(found, seconds)
    }
  }
  private weak var found: SKNode?
  private var until: ((Double) -> Bool)?
}

/// A path as short straight lines, with the way walked up to each point.
final class Track {
  private(set) var points: [(point: CGPoint, way: CGFloat)] = []
  var length: CGFloat { points.last?.way ?? 0 }
  init(_ path: CGPath) { for piece in outlines(path) { for point in piece { add(point) } } }
  private init(points: [CGPoint]) { points.forEach(add) }
  private func add(_ p: CGPoint) {
    guard let last = points.last else { return points.append((p, 0)) }
    let step = hypot(p.x - last.point.x, p.y - last.point.y)
    if step > 0 { points.append((p, last.way + step)) }
  }
  var reversed: Track { Track(points: points.reversed().map(\.point)) }
  func at(_ t: CGFloat) -> (CGPoint, CGFloat) {
    guard points.count > 1 else { return (points.first?.point ?? .zero, 0) }
    let way = min(max(t, 0), 1) * length
    var low = 1, high = points.count - 1
    while low < high { let middle = (low + high) / 2; if points[middle].way < way { low = middle + 1 } else { high = middle } }
    let a = points[low - 1], b = points[low], f = (way - a.way) / (b.way - a.way)
    return (CGPoint(x: a.point.x + (b.point.x - a.point.x) * f, y: a.point.y + (b.point.y - a.point.y) * f), atan2(b.point.y - a.point.y, b.point.x - a.point.x))
  }
}

/// The subpaths as lines. Curves become 16 pieces.
func outlines(_ path: CGPath) -> [[CGPoint]] {
  var all: [[CGPoint]] = [], now: [CGPoint] = []
  func curve(_ f: (CGFloat) -> CGPoint) { for i in 1...16 { now.append(f(CGFloat(i) / 16)) } }
  path.applyWithBlock { element in
    let p = element.pointee.points
    switch element.pointee.type {
    case .moveToPoint: if now.count > 1 { all.append(now) }; now = [p[0]]
    case .addLineToPoint: now.append(p[0])
    case .addQuadCurveToPoint:
      let a = now.last ?? .zero, b = p[0], c = p[1]
      curve { t in let u = 1 - t; return CGPoint(x: u * u * a.x + 2 * u * t * b.x + t * t * c.x, y: u * u * a.y + 2 * u * t * b.y + t * t * c.y) }
    case .addCurveToPoint:
      let a = now.last ?? .zero, b = p[0], c = p[1], d = p[2]
      curve { t in
        let u = 1 - t, e = u * u * u, f = 3 * u * u * t, g = 3 * u * t * t, h = t * t * t
        return CGPoint(x: e * a.x + f * b.x + g * c.x + h * d.x, y: e * a.y + f * b.y + g * c.y + h * d.y)
      }
    case .closeSubpath: if let first = now.first { if now.last != first { now.append(first) }; if now.count > 1 { all.append(now) }; now = [first] }
    @unknown default: break
    }
  }
  if now.count > 1 { all.append(now) }
  return all
}

/// One sound of a game.
final class GameSound: @unchecked Sendable {
  let url: URL
  private let player: OpaquePointer
  private var place = 0.0, since: Date?, looped = false, seconds: TimeInterval?
  var volume: Float = 1 { didSet { mix() } }
  var pan: Float = 0 { didSet { mix() } }
  var rate: Float = 1 { didSet { if since != nil, rate != oldValue { place = now(oldValue); start() } } }
  static func find(_ name: String) -> URL? {
    let parts = name as NSString
    return Bundle.main.url(forResource: parts.deletingPathExtension, withExtension: parts.pathExtension.isEmpty ? "caf" : parts.pathExtension) ?? (name.hasPrefix("/") && FileManager.default.fileExists(atPath: name) ? URL(fileURLWithPath: name) : nil)
  }
  init(_ url: URL) { self.url = url; player = simsound_player_open(url.isFileURL ? url.path : url.absoluteString); simsound_player_prepare(player, 0) }
  deinit { simsound_player_close(player) }
  func copy() -> GameSound { let new = GameSound(url); (new.volume, new.pan) = (volume, pan); return new }
  private func mix() { simsound_player_set_volume(player, volume, pan, 0) }
  private var length: TimeInterval { seconds ?? { let l = SoundLength.of(url); seconds = l; return l }() }
  var isPlaying: Bool { since.map { looped || place - $0.timeIntervalSinceNow * Double(rate) < length } ?? false }
  private func now(_ rate: Float) -> Double {
    guard let since else { return place }
    let at = place - since.timeIntervalSinceNow * Double(rate)
    return length > 0 && at > length ? looped ? at.truncatingRemainder(dividingBy: length) : 0 : at
  }
  private func start() { since = Date(); simsound_player_play(player, place, Double(rate), looped ? -1 : 0) }
  func play(looped: Bool) { guard since == nil || !looped else { return }; if since != nil { place = 0 }; self.looped = looped; start() }
  func pause() { place = now(rate); since = nil; simsound_player_pause(player) }
  func stop() { place = 0; since = nil; simsound_player_pause(player) }
  /// Plays to the end, even if nobody else keeps this.
  func playOnce() {
    simsound_player_on_end(player, { context in
      let me = Unmanaged<GameSound>.fromOpaque(context!).takeRetainedValue(); DispatchQueue.main.async { _ = me }
    }, Unmanaged.passRetained(self).toOpaque())
    play(looped: false)
  }
}

/// How long a sound file is. WAV and CAF files say so in their headers.
enum SoundLength {
  static func of(_ url: URL) -> TimeInterval { let quick = header(url); return quick > 0 ? quick : simsound_length(url.isFileURL ? url.path : url.absoluteString) }
  private static func header(_ url: URL) -> TimeInterval {
    guard url.isFileURL, let data = try? Data(contentsOf: url), data.count > 64 else { return 0 }
    let bytes = [UInt8](data)
    func big(_ at: Int, _ count: Int) -> Int { at + count <= bytes.count ? bytes[at..<at + count].reduce(0) { $0 << 8 | Int($1) } : 0 }
    func little(_ at: Int) -> Int { at + 4 <= bytes.count ? (0..<4).reduce(0) { $0 | Int(bytes[at + $1]) << (8 * $1) } : 0 }
    func tag(_ at: Int) -> String { at + 4 <= bytes.count ? String(decoding: bytes[at..<at + 4], as: UTF8.self) : "" }
    if tag(0) == "RIFF" {
      var at = 12, rate = 0
      while at + 8 <= bytes.count {
        if tag(at) == "fmt " { rate = little(at + 16) }
        if tag(at) == "data" { return rate > 0 ? Double(little(at + 4)) / Double(rate) : 0 }
        at += 8 + little(at + 4) + (little(at + 4) & 1)
      }
    } else if tag(0) == "caff" {
      let rate = Double(bitPattern: UInt64(truncatingIfNeeded: big(20, 8))), packet = big(36, 4), frames = big(40, 4)
      var at = 8
      while at + 12 <= bytes.count {
        let size = big(at + 4, 8)
        if tag(at) == "data", packet > 0, rate > 0 { return Double((size < 0 || size > bytes.count ? bytes.count - at - 12 : size - 4) / packet * max(frames, 1)) / rate }
        if tag(at) == "pakt", rate > 0 { return Double(big(at + 20, 8)) / rate }
        guard size >= 0, size < bytes.count else { break }
        at += 12 + size
      }
    }
    return 0
  }
}
