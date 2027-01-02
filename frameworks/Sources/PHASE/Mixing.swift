import AVFoundation
import CoreAudioTypes
import Foundation
import simd

// From the sounds of an app to two ears.

extension simd_float4x4 { var place: SIMD3<Float> { SIMD3(columns.3.x, columns.3.y, columns.3.z) } }
/// What counts for all sounds of a round
struct Scene { let now: Double, solo: Bool, walls: [PHASEOccluder], perMeter: Double, binaural: Bool }

/// Where sound comes from, at its own rate.
protocol Feed: AnyObject {
  var rate: Double { get }
  var channels: Int { get }
  var layout: AVAudioChannelLayout? { get }
  var isOver: Bool { get }
  func seek(_ seconds: Double)
  /// Time goes on without being heard.
  func skip(_ frames: Int)
  func read(_ count: Int, _ to: [UnsafeMutablePointer<Float>])
}
final class Sampler: Feed {
  private let asset: PHASESoundAsset, loops: Bool, window: PHASESoundAsset.Window
  private var at = 0
  init(_ asset: PHASESoundAsset, _ loops: Bool) { self.asset = asset; self.loops = loops; window = .init(asset) }
  var rate: Double { asset.rate }
  var channels: Int { asset.channels }
  var layout: AVAudioChannelLayout? { asset.layout }
  var isOver: Bool { !loops && at >= asset.frames }
  func seek(_ seconds: Double) { let frame = Int(min(seconds * rate, 1e15)); at = loops ? frame % asset.frames : min(frame, asset.frames) }
  func skip(_ frames: Int) { at = loops ? (at + frames) % asset.frames : min(at + frames, asset.frames) }
  func anywhere() { at = Int.random(in: 0..<asset.frames) }
  func read(_ count: Int, _ to: [UnsafeMutablePointer<Float>]) {
    for i in 0..<count {
      if at >= asset.frames { if loops { at = 0 } else { for c in to { (c + i).update(repeating: 0, count: count - i) }; return } }
      for c in to.indices { to[c][i] = window.sample(c, at) * asset.gain }; at += 1
    }
  }
}
final class Floats {
  let data: UnsafeMutablePointer<Float>, count: Int
  init(_ count: Int) { data = .allocate(capacity: count); data.initialize(repeating: 0, count: count); self.count = count }
  deinit { data.deallocate() }
  func clear(_ n: Int) { data.update(repeating: 0, count: min(n, count)) }
}

/// A playing node: reads its sound, changes the speed, and spreads it to the ears.
final class Voice {
  let node: PHASEGeneratorNodeDefinition
  private let feed: any Feed, mixer: PHASEMixer, gainParameter: PHASENumberMetaParameter?, rateParameter: PHASENumberMetaParameter?, blends: [() -> Double]
  private(set) var isCulled = false
  private var isGone = false, wasSeen = false
  // Another speed, with a curve through four samples
  private var speed = 1.0, place = 0.0, history: [SIMD4<Float>], read: [Floats] = [], made: [Floats] = [], rest = 0
  /// Where the loudness is, and where it goes until the end of the next round
  private struct Target { var left = SIMD3<Float>.zero, right = SIMD3<Float>.zero, room: Float = 0, early: Float = 0, late = SIMD2<Float>.zero, matrix: [SIMD2<Float>] = [] }
  private var now: Target?, next = Target(), low: Float = 0, middle: Float = 0
  private let line = Floats(128)
  private var written = 0

  init(_ node: PHASEGeneratorNodeDefinition, _ feed: any Feed, _ mixer: PHASEMixer, _ gain: PHASENumberMetaParameter?, _ rate: PHASENumberMetaParameter?, _ blends: [() -> Double]) {
    self.node = node; self.feed = feed; self.mixer = mixer; gainParameter = gain; rateParameter = rate; self.blends = blends; history = .init(repeating: .zero, count: feed.channels)
    made = (0..<feed.channels).map { _ in Floats(512) }; read = (0..<feed.channels).map { _ in Floats(2100) }
  }
  /// After the last sample, the curve still needs a few rounds of silence.
  var isOver: Bool { isGone || feed.isOver && rest > 3 }
  func seek(_ seconds: Double) { feed.seek(seconds); rest = 0; place = 0; for c in history.indices { history[c] = .zero } }

  /// Works out the loudness for the next round.
  func place(_ scene: Scene, _ engine: PHASEEngine) {
    var gain = node.loudness * (gainParameter.map { max(0, min(1, $0.number)) } ?? 1) * mixer.loudness, rate = node.rate * (rateParameter?.number ?? 1)
    for blend in blends { gain *= blend() }
    if let group = node.group {
      let about = engine.loudness(group, scene.now); gain *= group.isMuted || scene.solo && !group.isSoloed ? 0 : about.gain; rate *= about.rate
      for duck in engine.ducks { gain *= duck.gain(of: group, scene.now) }
    }
    speed = max(0.05, min(8, rate)) * feed.rate / PHASEEngine.rate; next = Target()
    let feedLayout = feed.layout
    switch mixer.definition {
    case let spatial as PHASESpatialMixerDefinition: place(spatial, gain, scene)
    case let ambient as PHASEAmbientMixerDefinition:
      let loud = gain * (mixer.listener?.gain ?? 1), turn = mixer.listener.map { Self.turn($0.worldTransform).inverse } ?? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), places = Self.angles(feedLayout ?? ambient.inputChannelLayout, feed.channels)
      let many = places.compactMap { $0 }.count
      next.matrix = places.map { angle in
        guard let angle else { return .zero }  // the one for low tones
        let a = angle * .pi / 180, way = turn.act(ambient.orientation.act(SIMD3(sin(a), 0, -cos(a)))), ears = Self.ears(way.x, 1)
        return ears * Float(loud) * (0.85 - 0.15 * way.z) / (many > 1 ? 1.5 : 1)
      }
    default:
      let places = Self.angles((mixer.definition as? PHASEChannelMixerDefinition)?.inputChannelLayout ?? feedLayout, feed.channels)
      next.matrix = places.map { angle in angle.map { ($0 < 0 ? SIMD2(1, 0) : $0 > 0 ? SIMD2(0, 1) : SIMD2(repeating: places.count == 1 ? 1 : 0.7071)) * (abs($0) > 60 ? 0.7071 : 1) * Float(gain) } ?? .zero }
    }
  }
  private func place(_ about: PHASESpatialMixerDefinition, _ gain: Double, _ scene: Scene) {
    guard let listener = mixer.listener, let source = mixer.source else {  // not told where it is: in the middle
      next.left = SIMD3(repeating: Float(gain)); next.right = next.left; return
    }
    let ear = listener.worldTransform, mouth = source.worldTransform, from = mouth.place, to = ear.place
    // A source with a shape sounds from its nearest side.
    var nearest = from
    if let box = source.shapes.first.map({ first in source.shapes.dropFirst().reduce((first.low, first.high)) { (simd_min($0.0, $1.low), simd_max($0.1, $1.high)) } }) {
      let inside = mouth.inverse * SIMD4(to, 1), at = mouth * SIMD4(simd_clamp(SIMD3(inside.x, inside.y, inside.z), box.0, box.1), 1); nearest = SIMD3(at.x, at.y, at.z)
    }
    let way = nearest - to, far = Double(simd_length(way)), model = about.distanceModelParameters
    var spread = model?.gain(far, scene.perMeter) ?? PHASEDistanceModelParameters.spread(far / scene.perMeter, 1)
    if let end = model?.fadeOutParameters?.cullDistance { spread *= max(0, min(1, (end - far) / min(1, end / 10))); cull(far >= end) } else if isCulled { cull(false) }
    let heard = far < 1e-5 ? SIMD3<Float>(0, 0, -1) : simd_normalize(Self.turn(ear).inverse.act(way)), loud = gain * source.gain * listener.gain * spread
    var bands = SIMD3<Double>.one
    if let model = about.sourceDirectivityModelParameters, far > 1e-5 { bands *= model.gains(Double(simd_dot(Self.turn(mouth).act(SIMD3(0, 0, -1)), -simd_normalize(way)))) }
    if let model = about.listenerDirectivityModelParameters { bands *= model.gains(Double(-heard.z)) }
    // Air swallows high tones: about 0.1 dB for each meter at 8,000 Hz.
    bands.z *= pow(10, -0.1 * min(far / scene.perMeter, 1000) / 20)
    var through = SIMD3<Float>.one
    for wall in scene.walls where !wall.shapes.isEmpty {
      let back = wall.worldTransform.inverse, a = back * SIMD4(to, 1), b = back * SIMD4(nearest, 1)
      for shape in wall.shapes { if let part = shape.passes(SIMD3(a.x, a.y, a.z), SIMD3(b.x, b.y, b.z)) { through *= part } }
    }
    let direct = Float(loud * mixer.send(.directPathTransmission)) * SIMD3<Float>(bands) * through, ears = Self.ears(heard.x, scene.binaural ? 0.6 : 1)
    next.left = direct * ears.x; next.right = direct * ears.y
    if scene.binaural {
      // The head stands in the way of high tones, and the far ear hears everything up to 0.66 ms later.
      let side = heard.x, back = 1 - 0.25 * max(0, heard.z)
      next.left *= SIMD3(1, 1 - 0.3 * max(0, side), (1 - 0.7 * max(0, side)) * back); next.right *= SIMD3(1, 1 - 0.3 * max(0, -side), (1 - 0.7 * max(0, -side)) * back)
      let late = Float(0.00066 * PHASEEngine.rate) * abs(asin(max(-1, min(1, side)))) / (.pi / 2); next.late = side > 0 ? SIMD2(late, 0) : SIMD2(0, late)
    }
    // The room is filled more evenly than the way from the source: with distance the echo fades half as fast.
    let filled = gain * source.gain * listener.gain * spread.squareRoot()
    next.room = Float(filled * mixer.send(.lateReverb)); next.early = Float(loud * mixer.send(.earlyReflections))
  }
  private func cull(_ far: Bool) {
    guard let node = node as? PHASESamplerNodeDefinition, node.cullOption != .doNotCull else { return }
    if far, !isCulled { isCulled = true; if node.cullOption == .terminate { isGone = true } }
    else if !far, isCulled { isCulled = false; if node.cullOption == .sleepWakeAtZero { seek(0) } else if node.cullOption == .sleepWakeAtRandomOffset { (feed as? Sampler)?.anywhere() } }
  }
  /// Equally loud wherever it is from: 1 on both sides in the middle.
  private static func ears(_ side: Float, _ width: Float) -> SIMD2<Float> { let angle = (max(-1, min(1, side)) * width + 1) * .pi / 4; return SIMD2(cos(angle), sin(angle)) * Float(2).squareRoot() }
  private static func turn(_ m: simd_float4x4) -> simd_quatf {
    func unit(_ v: SIMD4<Float>) -> SIMD3<Float> { let v = SIMD3(v.x, v.y, v.z), l = simd_length(v); return l > 0 ? v / l : v }
    return simd_quatf(simd_float3x3(unit(m.columns.0), unit(m.columns.1), unit(m.columns.2)))
  }
  /// Where the speakers of a layout stand, in degrees to the right. Nil is the one for low tones.
  private static func angles(_ layout: AVAudioChannelLayout?, _ count: Int) -> [Float?] {
    let usual: [Float?] = switch count { case 1: [0]; case 2: [-30, 30]; case 3: [-30, 30, 0]; case 4: [-45, 45, -135, 135]; case 5: [-30, 30, 0, -110, 110]; case 6: [-30, 30, 0, nil, -110, 110]; case 7: [-30, 30, 0, nil, -110, 110, 180]; case 8: [-30, 30, 0, nil, -90, 90, -150, 150]; default: (0..<count).map { $0 % 2 == 0 ? -30 : 30 } }
    guard let layout, Int(layout.channelCount) == count, layout.layoutTag == kAudioChannelLayoutTag_UseChannelDescriptions else { return usual }
    return withUnsafePointer(to: layout.layout.pointee.mChannelDescriptions) { _ in
      let first = UnsafeRawPointer(layout.layout) + MemoryLayout<AudioChannelLayout>.offset(of: \.mChannelDescriptions)!
      return (0..<count).map { i in
        switch first.loadUnaligned(fromByteOffset: i * MemoryLayout<AudioChannelDescription>.stride, as: AudioChannelDescription.self).mChannelLabel {
        case 1: -30; case 2: 30; case 3, 42: 0; case 4, 37: nil; case 5: -110; case 6: 110; case 7: -15; case 8: 15; case 9: 180; case 10: -90; case 11: 90; case 33: -150; case 34: 150; default: usual[i]
        }
      }
    }
  }

  /// The next frames, added to the mix.
  func sound(_ mix: Mix, _ from: Int, _ frames: Int) {
    let count = frames - from, steps = speed * Double(count) + place, needed = Int(steps)
    defer { now = next }
    if isCulled {
      // Only one that keeps to the time goes on. The others sleep.
      if (node as? PHASESamplerNodeDefinition)?.cullOption == .sleepWakeAtRealtimeOffset { feed.skip(needed) }; place = steps - Double(needed); if feed.isOver { isGone = true }; return
    }
    if needed > read[0].count { read = read.map { _ in Floats(needed + 512) } }
    let ending = feed.isOver; if needed > 0 { feed.read(needed, read.map(\.data)) }; if ending { rest += needed }
    for c in made.indices {
      var h = history[c], x = place, i = 0; let from = read[c].data, to = made[c].data
      for n in 0..<count {
        while x >= 1 { x -= 1; h = SIMD4(h.y, h.z, h.w, from[i]); i += 1 }
        if x == 0 { to[n] = h.y } else {
          let t = Float(x), a = (3 * (h.y - h.z) + h.w - h.x) / 2, b = h.x + 2 * h.z - (5 * h.y + h.w) / 2, c = (h.z - h.x) / 2; to[n] = ((a * t + b) * t + c) * t + h.y
        }
        x += speed
      }
      while x >= 1, i < needed { x -= 1; h = SIMD4(h.y, h.z, h.w, from[i]); i += 1 }
      history[c] = h
    }
    place = max(0, steps - Double(needed))
    let old = now ?? next, step = 1 / Float(count), left = mix.left.data + from, right = mix.right.data + from
    if !next.matrix.isEmpty {
      for c in made.indices where c < next.matrix.count {
        let a = c < old.matrix.count ? old.matrix[c] : next.matrix[c], change = (next.matrix[c] - a) * step; var g = a; let s = made[c].data
        for n in 0..<count { g += change; left[n] += s[n] * g.x; right[n] += s[n] * g.y }
      }
      return
    }
    // One sound from one place, in three bands: below 500 Hz, up to 4,000, and above
    let share = 1 / Float(made.count), toRoom = mix.send.data + from, toEarly = mix.early.data + from
    var l = old.left, r = old.right, room = old.room, early = old.early, late = old.late
    let dl = (next.left - l) * step, dr = (next.right - r) * step, droom = (next.room - room) * step, dearly = (next.early - early) * step, dlate = (next.late - late) * step
    let wide = old.late != .zero || next.late != .zero, lows = Float(1 - exp(-2 * .pi * 500 / PHASEEngine.rate)), middles = Float(1 - exp(-2 * .pi * 4000 / PHASEEngine.rate))
    for n in 0..<count {
      var s: Float = 0; for c in made { s += c.data[n] }; s *= share
      low += (s - low) * lows; let above = s - low; middle += (above - middle) * middles; let bands = SIMD3(low, middle, above - middle)
      l += dl; r += dr; room += droom; early += dearly
      if wide {
        // What each ear hears is kept for the moment that it gets there.
        late += dlate; line.data[written & 63] = (bands * l).sum(); line.data[64 + (written & 63)] = (bands * r).sum()
        left[n] += back(0, late.x); right[n] += back(64, late.y); written += 1
      } else { left[n] += (bands * l).sum(); right[n] += (bands * r).sum() }
      toRoom[n] += s * room; toEarly[n] += s * early
    }
  }
  private func back(_ base: Int, _ frames: Float) -> Float {
    let whole = Int(frames), part = frames - Float(whole), a = line.data[base + ((written - whole) & 63)], b = line.data[base + ((written - whole - 1) & 63)]; return a + (b - a) * part
  }
}

/// Where the voices of a round come together.
final class Mix {
  let left = Floats(512), right = Floats(512), send = Floats(512), early = Floats(512)
  var echoes = false
  private var count = 0
  private let line = Floats(4096), waiting = Floats(16384)
  private var at = 0, put = 0, taken = 0
  func begin(_ frames: Int) { count = frames; for one in [left, right, send, early] { one.clear(frames) } }
  /// The nearest walls answer first: a few single echoes, from side to side.
  private static let walls: [(frames: Int, left: Float, right: Float)] = [(530, 0.32, 0.12), (790, 0.1, 0.28), (1130, 0.22, 0.08), (1490, 0.07, 0.19)]
  func finish(_ toLeft: UnsafeMutablePointer<Float>, _ toRight: UnsafeMutablePointer<Float>) {
    for n in 0..<count {
      var l = left.data[n], r = right.data[n]; line.data[at & 4095] = early.data[n]
      if echoes { for wall in Self.walls { let s = line.data[(at - wall.frames) & 4095]; l += s * wall.left; r += s * wall.right } }
      at += 1; toLeft[n] = l; toRight[n] = r; waiting.data[put & 16383] = echoes ? send.data[n] : 0; put += 1
    }
    if put - taken > 16384 { taken = put - 16384 }
  }
  func takeEcho(_ frames: Int, _ toLeft: UnsafeMutablePointer<Float>, _ toRight: UnsafeMutablePointer<Float>) {
    for n in 0..<frames { var s: Float = 0; if taken < put { s = waiting.data[taken & 16383]; taken += 1 }; toLeft[n] = s; toRight[n] = s }
  }
}
