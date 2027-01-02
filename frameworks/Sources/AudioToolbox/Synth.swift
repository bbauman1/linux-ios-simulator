import Foundation

/// Plays notes: with the zones of an instrument, with a whole bank by the programs that are asked for, or with a struck string of our own where nothing was loaded.
@_spi(Simulator) public final class Synth: @unchecked Sendable {
  private struct Channel { var program = 0, msb = 0, lsb = 0, bend = 8192, range = 2.0, volume = 100, loud = 127, side = 64, wheel = 0, pressure = 0, pedal = false, chosen = 0x3FFF, zones: [Zone]? }
  private struct Voice {
    var key: Int, channel: Int, loud: Float, zone: Zone? = nil, place = 0.0, time = 0.0, released: Double? = nil, held = false, age = 0
    var low = (0.0, 0.0), last: Float = 0, started = false, cut = false, over = false, level = 0.0, left: Float = 0, right: Float = 0
  }
  private struct Event { let at: Int, status, one, two: UInt8 }
  private let lock = NSLock(); private var voices = [Voice](), channels = Array(repeating: Channel(), count: 16), all: [Zone]?, bank: SoundBank?, waiting = [Event](), notes = 0
  /// In decibels, hundredths of a semitone, and from -1 to 1
  public var gain: Float = 0, cents: Float = 0, pan: Float = 0
  /// The sampler's own parameters
  func set(_ id: UInt32, _ value: Float) { switch id { case kAUSamplerParam_Gain: gain = value; case kAUSamplerParam_CoarseTuning: coarse = value; case kAUSamplerParam_FineTuning: fine = value; default: pan = max(-1, min(1, value / 100)) }; if id == kAUSamplerParam_CoarseTuning || id == kAUSamplerParam_FineTuning { cents = coarse * 100 + fine } }
  private var coarse: Float = 0, fine: Float = 0
  /// A sampler has one instrument for all channels, and doesn't change it when a program is asked for.
  private let follows: Bool
  public init(followsPrograms: Bool) { follows = followsPrograms }

  // MARK: Loading. An answer other than 0 leaves what was there.

  private func load(_ body: () throws -> [Zone]) -> OSStatus { do { let new = try body(); lock.withLock { all = new; voices = [] }; return noErr } catch { return (error as? BankError)?.status ?? kAudio_ParamError } }
  public func load(files: [URL]) -> OSStatus { load { try Instruments.files(files) } }
  public func load(any url: URL) -> OSStatus { load { try Instruments.any(url) } }
  public func load(preset: [String: Any]) -> OSStatus { load { try Instruments.preset(preset, nil) } }
  public func load(_ url: URL, program: Int, msb: Int, lsb: Int) -> OSStatus {
    load { let bank = try SoundBank.open(url); guard let index = bank.index(msb: msb, lsb: lsb, program: program) else { throw BankError.noPreset }; return try bank.zones(index) }
  }
  /// The bank whose instruments the channels choose from
  public func use(bank url: URL) -> OSStatus { do { let new = try SoundBank.open(url); lock.withLock { bank = new; voices = []; for i in channels.indices { channels[i].zones = nil } }; return noErr } catch { return (error as? BankError)?.status ?? kAudio_ParamError } }
  public func reset() { lock.withLock { voices = []; waiting = [] } }

  // MARK: Notes

  /// What MIDI says, `offset` frames after the start of the next round.
  public func event(_ status: UInt8, _ one: UInt8, _ two: UInt8, offset: Int = 0) { lock.withLock { if offset > 0 { waiting.append(Event(at: offset, status: status, one: one, two: two)) } else { take(status, Int(one & 127), Int(two & 127)) } } }
  private func take(_ status: UInt8, _ one: Int, _ two: Int) {
    let n = Int(status & 15)
    switch status >> 4 {
    case 9 where two > 0: start(one, two, n)
    case 8, 9: for i in voices.indices where voices[i].key == one && voices[i].channel == n && voices[i].released == nil { if channels[n].pedal { voices[i].held = true } else { voices[i].released = voices[i].time } }
    case 11: control(one, two, n)
    case 12: channels[n].program = one; channels[n].zones = nil
    case 13: channels[n].pressure = two > 0 ? two : one
    case 14: channels[n].bend = two << 7 | one
    default: break
    }
  }
  private func control(_ which: Int, _ value: Int, _ n: Int) {
    switch which {
    case 0: channels[n].msb = value; channels[n].zones = nil
    case 32: channels[n].lsb = value; channels[n].zones = nil
    case 1: channels[n].wheel = value
    case 7: channels[n].volume = value
    case 10: channels[n].side = value
    case 11: channels[n].loud = value
    case 64: channels[n].pedal = value >= 64; if value < 64 { for i in voices.indices where voices[i].channel == n && voices[i].held { voices[i].held = false; voices[i].released = voices[i].time } }
    case 101: channels[n].chosen = channels[n].chosen & 127 | value << 7
    case 100: channels[n].chosen = channels[n].chosen & ~127 | value
    case 6 where channels[n].chosen == 0: channels[n].range = Double(value)
    case 120: voices.removeAll { $0.channel == n }
    case 121: let old = channels[n]; channels[n] = Channel(program: old.program, msb: old.msb, lsb: old.lsb, volume: old.volume, side: old.side, zones: old.zones)
    case 123...127: for i in voices.indices where voices[i].channel == n && voices[i].released == nil { if channels[n].pedal { voices[i].held = true } else { voices[i].released = voices[i].time } }
    default: break
    }
  }
  private func zones(_ n: Int) -> [Zone]? {
    guard follows, let bank else { return all }; if let known = channels[n].zones { return known }
    // The tenth channel has the drums.
    let one = channels[n], found = n == 9 || one.msb == 120 ? bank.index(msb: 120, lsb: 0, program: one.program) : bank.index(msb: one.msb == 0 ? 121 : one.msb, lsb: one.lsb, program: one.program) ?? bank.index(msb: 121, lsb: 0, program: one.program)
    let new = found.flatMap { try? bank.zones($0) } ?? []; channels[n].zones = new; return new
  }
  private func start(_ key: Int, _ velocity: Int, _ n: Int) {
    notes += 1; func loud(_ v: Int) -> Float { Float(v * v) / 16129 }
    // A key that is struck again while it is down starts anew.
    for i in voices.indices where voices[i].channel == n && voices[i].key == key && voices[i].released == nil { voices[i].cut = true }
    guard let zones = zones(n) else { return add(Voice(key: key, channel: n, loud: Float(velocity) / 127, age: notes)) }
    for zone in zones where zone.keys.contains(key) && zone.velocities.contains(velocity) {
      if zone.exclusive > 0 { for i in voices.indices where voices[i].channel == n && voices[i].zone?.exclusive == zone.exclusive && voices[i].age != notes { voices[i].cut = true } }
      var new = Voice(key: key, channel: n, loud: loud(zone.fixedVelocity ?? velocity), zone: zone, age: notes); new.place = Double(zone.start); add(new)
    }
  }
  private func add(_ new: Voice) {
    // Beyond that many, the oldest one that was let go has to end, or else the oldest.
    if voices.count > 95 { voices.remove(at: voices.firstIndex { $0.released != nil } ?? 0) }; voices.append(new)
  }

  // MARK: Sound

  /// Adds what is heard in the next frames.
  public func render(_ out: [UnsafeMutablePointer<Float>], _ frames: Int, _ rate: Double) {
    guard !out.isEmpty, frames > 0, rate > 0 else { return }; lock.lock(); defer { lock.unlock() }
    let events = waiting.filter { $0.at < frames }.sorted { $0.at < $1.at }; waiting = waiting.filter { $0.at >= frames }.map { Event(at: $0.at - frames, status: $0.status, one: $0.one, two: $0.two) }
    var done = 0; for one in events { make(out, done, one.at, rate); done = one.at; take(one.status, Int(one.one & 127), Int(one.two & 127)) }; make(out, done, frames, rate)
  }
  private func make(_ out: [UnsafeMutablePointer<Float>], _ from: Int, _ to: Int, _ rate: Double) {
    guard to > from, !voices.isEmpty else { return }; 
    // Apple's sampler is 4.29 decibels quieter than its recordings. What moves a sound to a side adds up, and both sides have the same power together.
    let gain = pow(10, (max(-90, min(12, gain)) - 4.29) / 20)
    for i in voices.indices {
      let one = channels[voices[i].channel], up = (Double(one.bend) - 8192) / 8192 * one.range * 100 + Double(cents), loud = Float(one.volume * one.volume * one.loud * one.loud) / (100 * 100 * 127 * 127), side = Float(max(one.side, 1) - 64) / 63
      let angle = (max(-1, min(1, side + pan + (voices[i].zone?.side ?? 0))) + 1) * .pi / 4, left = gain * loud * cosf(angle), right = gain * loud * sinf(angle); let wheel = Double(max(one.wheel, one.pressure)) / 127 * 50
      if let zone = voices[i].zone { play(&voices[i], zone, out, from, to, rate, up, left, right, wheel) } else { strike(&voices[i], out, from, to, rate, up, left, right) }
    }
    voices.removeAll(where: \.over)
  }
  /// A struck string: overtones that fade faster the higher they are.
  private func strike(_ v: inout Voice, _ out: [UnsafeMutablePointer<Float>], _ from: Int, _ to: Int, _ rate: Double, _ up: Double, _ left: Float, _ right: Float) {
    let hertz = 440 * pow(2, (Double(v.key) - 69 + up / 100) / 12), begin = v.time
    for i in 0..<(to - from) {
      let t = begin + Double(i) / rate; var sum: Float = 0
      for tone in 1...4 where hertz * Double(tone) < rate / 2 { sum += 0.25 / Float(tone * tone) * sinf(Float((t * hertz * Double(tone)).truncatingRemainder(dividingBy: 1) * 2 * .pi)) * expf(-Float(t * 1.2 * Double(tone) * max(0.5, hertz / 440))) }
      sum *= v.loud * Float(min(1, t * 400)) * (v.released.map { expf(-Float(t - $0) * 25) } ?? 1)
      if out.count == 1 { out[0][from + i] += sum * (left + right) / 2 } else { out[0][from + i] += sum * left; out[1][from + i] += sum * right }
    }
    v.time += Double(to - from) / rate; if begin * 1.2 * max(0.5, hertz / 440) > 12 || v.released.map({ v.time - $0 > 0.4 }) ?? false { v.over = true }; if v.cut { v.over = true }
  }
  /// The level of an envelope, from 0 to 1. Going down is even in decibels if `falls`, or else straight.
  private static func level(_ e: Envelope, _ time: Double, _ key: Int, falls: Bool) -> Double {
    var t = time - e.delay; if t < 0 { return 0 }; if t < e.attack { return t / e.attack }; t -= e.attack
    let hold = e.hold * (e.keyToHold == 0 ? 1 : pow(2, e.keyToHold * Double(60 - key) / 1200)), decay = e.decay * (e.keyToDecay == 0 ? 1 : pow(2, e.keyToDecay * Double(60 - key) / 1200))
    if t < hold { return 1 }; t -= hold; guard decay > 0 else { return e.sustain }
    return max(e.sustain, falls ? pow(10, -t / decay * 96 / 20) : 1 - t / decay)
  }
  private func play(_ v: inout Voice, _ zone: Zone, _ out: [UnsafeMutablePointer<Float>], _ from: Int, _ to: Int, _ rate: Double, _ up: Double, _ left: Float, _ right: Float, _ wheel: Double) {
    let key = zone.fixedKey ?? v.key, samples = zone.wave.samples, cents = (Double(key) - zone.root) * zone.perKey + zone.cents + up, speed = zone.wave.rate / rate
    let filters = zone.filter < 13500 || zone.otherToFilter != 0 || zone.tremolo.filter != 0 || zone.peak > 0, span = Double(zone.loopEnd - zone.loopStart)
    var at = from
    while at < to, !v.over {
      // Everything that changes slowly is worked out for 32 frames at a time.
      let many = min(32, to - at), t = v.time + Double(many) / rate; var bent = cents, loud = Self.level(zone.loudness, t, key, falls: true), cut = zone.filter
      if let end = v.released {
        loud = Self.level(zone.loudness, end, key, falls: true) * pow(10, -(t - end) / max(zone.loudness.release, 0.006) * 96 / 20); if loud < 2e-5, v.level < 2e-5 || t - end > 0.006 { v.over = true }
      } else if loud < 2e-5, t > zone.loudness.delay + zone.loudness.attack + zone.loudness.hold, zone.loudness.sustain < 2e-5 { v.over = true }
      if zone.otherToPitch != 0 || zone.otherToFilter != 0 {
        var other = Self.level(zone.other, v.released ?? t, key, falls: false); if let end = v.released { other = max(0, other - (t - end) / max(zone.other.release, 0.001)) }
        bent += other * zone.otherToPitch; cut += other * zone.otherToFilter
      }
      /// Up and down in a straight line, beginning in the middle
      func wave(_ delay: Double, _ hertz: Double) -> Double { guard t > delay else { return 0 }; let p = ((t - delay) * hertz + 0.25).truncatingRemainder(dividingBy: 1); return p < 0.5 ? p * 4 - 1 : 3 - p * 4 }
      if zone.vibrato.cents != 0 || wheel != 0 { bent += wave(zone.vibrato.delay, zone.vibrato.hertz) * (zone.vibrato.cents + wheel) }
      if zone.tremolo.cents != 0 || zone.tremolo.filter != 0 || zone.tremolo.decibels != 0 { let now = wave(zone.tremolo.delay, zone.tremolo.hertz); bent += now * zone.tremolo.cents; cut += now * zone.tremolo.filter; loud *= pow(10, now * zone.tremolo.decibels / 20) }
      let step = speed * pow(2, bent / 1200), old = v.level; v.level = loud
      let loops = zone.loop == .always || zone.loop == .untilReleased && v.released == nil, count = zone.end
      // A low-pass filter of the second order
      var b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0
      if filters { let w = 2 * .pi * min(hertz(cents: max(1500, min(13500, cut))), rate * 0.45) / rate, alpha = sin(w) / (2 * pow(10, (zone.peak - 3.01) / 20)), c = cos(w), a0 = 1 + alpha; b1 = (1 - c) / a0; b0 = b1 / 2; b2 = b0; a1 = -2 * c / a0; a2 = (1 - alpha) / a0 }
      let now = v.cut ? 0 : zone.loud * v.loud, gainLeft = now * left, gainRight = now * right; if !v.started { v.started = true; v.left = gainLeft; v.right = gainRight }
      let l0 = v.left, r0 = v.right; v.left = gainLeft; v.right = gainRight; var place = v.place, low = v.low
      for i in 0..<many {
        if loops { if place >= Double(zone.loopEnd) { place -= span * ((place - Double(zone.loopEnd)) / span + 1).rounded(.down) } } else if place >= Double(count) { v.over = true; break }
        let k = Int(place), x = Float(place - Double(k))
        /// The sample at a place near this one, where a loop goes on with its start
        @inline(__always) func sample(_ n: Int) -> Float { let m = loops && n >= zone.loopEnd ? n - (zone.loopEnd - zone.loopStart) : n; return m < 0 ? samples[0] : m < count ? samples[m] : 0 }
        let p = sample(k - 1), q = sample(k), r = sample(k + 1), s = sample(k + 2)
        var y = x == 0 ? q : q + 0.5 * x * (r - p + x * (2 * p - 5 * q + 4 * r - s + x * (3 * (q - r) + s - p)))
        if filters { let input = Double(y), made = b0 * input + low.0; low.0 = b1 * input - a1 * made + low.1; low.1 = b2 * input - a2 * made; y = Float(made) }
        let part = Float(i + 1) / Float(many); y *= Float(old) + Float(loud - old) * part
        let l = l0 + (gainLeft - l0) * part, r1 = r0 + (gainRight - r0) * part
        if out.count == 1 { out[0][at + i] += y * (l + r1) / 2 } else { out[0][at + i] += y * l; out[1][at + i] += y * r1 }
        place += step
      }
      v.place = place; v.low = low; v.time = t; at += many; if v.cut { v.over = true }
    }
  }
}
