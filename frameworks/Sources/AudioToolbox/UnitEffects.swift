import CoreAudioTypes
import CoreFoundation
import Foundation
internal import SimSound

// What audio units compute: their parameters, and the effects themselves. They follow the usual textbook methods, so they sound like Apple's in kind, not to
// the sample. The equalizers, the delay and the pitch are exact where a method has one right answer.

public let kAudioUnitProperty_MatrixLevels: AudioUnitPropertyID = 3006
public let kAudioUnitProperty_MatrixDimensions: AudioUnitPropertyID = 3009
public let kAUNBandEQProperty_NumberOfBands: AudioUnitPropertyID = 2200
public let kAUNBandEQProperty_MaxNumberOfBands: AudioUnitPropertyID = 2201
public let kAUNBandEQProperty_BiquadCoefficients: AudioUnitPropertyID = 2203

// MARK: Parameters

public struct AudioUnitParameterInfo: @unchecked Sendable {
  public var name: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var unitName: Unmanaged<CFString>?, clumpID: UInt32 = 0, cfNameString: Unmanaged<CFString>?, unit = AudioUnitParameterUnit.generic, minValue: AudioUnitParameterValue = 0, maxValue: AudioUnitParameterValue = 0, defaultValue: AudioUnitParameterValue = 0, flags: AudioUnitParameterOptions = []
  public init() {}
}
/// A parameter of a unit: what it may be, and what it is at first.
struct Knob {
  let id: AudioUnitParameterID, name: String, least: Float, most: Float, normal: Float, unit: AudioUnitParameterUnit
  init(_ id: AudioUnitParameterID, _ name: String, _ range: ClosedRange<Float>, _ normal: Float, _ unit: AudioUnitParameterUnit) { self.id = id; self.name = name; least = range.lowerBound; most = range.upperBound; self.normal = normal; self.unit = unit }
  var readsOnly: Bool { name.hasPrefix("*") }
  var title: String { readsOnly ? String(name.dropFirst()) : name }
  static let hertz: ClosedRange<Float> = 10...22050, percent: ClosedRange<Float> = 0...100
  static func all(_ kind: OSType, bands: Int = 1) -> [Knob] {
    switch kind {
    case kAudioUnitSubType_LowPassFilter, kAudioUnitSubType_HighPassFilter: [.init(0, "cutoff frequency", hertz, 6900, .hertz), .init(1, "resonance", -20...40, 0, .decibels)]
    case kAudioUnitSubType_BandPassFilter: [.init(0, "center frequency", 20...22050, 5000, .hertz), .init(1, "bandwidth", 100...12000, 600, .cents)]
    case kAudioUnitSubType_HighShelfFilter: [.init(0, "cut-off frequency", 10000...22050, 10000, .hertz), .init(1, "gain", -40...40, 0, .decibels)]
    case kAudioUnitSubType_LowShelfFilter: [.init(0, "cutoff frequency", 10...200, 80, .hertz), .init(1, "gain", -40...40, 0, .decibels)]
    case kAudioUnitSubType_ParametricEQ: [.init(0, "center frequency", 20...22050, 2000, .hertz), .init(1, "Q", 0.1...20, 1, .hertz), .init(2, "gain", -20...20, 0, .decibels)]
    case kAudioUnitSubType_NBandEQ:
      [.init(0, "global gain", -96...24, 0, .decibels)] + (0..<UInt32(bands)).flatMap { band -> [Knob] in [
        .init(1000 + band, "bypass band \(band)", 0...1, 1, .boolean), .init(2000 + band, "filter type \(band)", 0...10, 0, .indexed), .init(3000 + band, "frequency \(band)", 20...22050, 1000, .hertz),
        .init(4000 + band, "gain \(band)", -96...24, 0, .decibels), .init(5000 + band, "bandwidth \(band)", 0.05...5, 0.5, .octaves)] }
    case kAudioUnitSubType_PeakLimiter: [.init(0, "attack time", 0.001...0.03, 0.012, .seconds), .init(1, "decay time", 0.001...0.06, 0.024, .seconds), .init(2, "pre-gain", -40...40, 0, .decibels)]
    case kAudioUnitSubType_DynamicsProcessor:
      [.init(0, "compression threshold", -40...20, -20, .decibels), .init(1, "head room", 0.1...40, 5, .decibels), .init(2, "expansion ratio", 1...50, 2, .rate), .init(3, "expansion threshold", -120...0, -100, .decibels), .init(4, "attack time", 0.0001...0.2, 0.001, .seconds),
       .init(5, "release time", 0.01...3, 0.05, .seconds), .init(6, "overall gain", -40...40, 0, .decibels), .init(1000, "*compression amount", -40...40, 0, .decibels), .init(2000, "*input amplitude", -120...40, -120, .decibels), .init(3000, "*output amplitude", -120...40, -120, .decibels)]
    case kAudioUnitSubType_Distortion:
      [.init(0, "delay", 0.1...500, 0.1, .milliseconds), .init(1, "decay", 0.1...50, 1, .rate), .init(2, "delay mix", percent, 50, .percent), .init(3, "decimation", percent, 50, .percent), .init(4, "rounding", percent, 0, .percent), .init(5, "decimation mix", percent, 50, .percent),
       .init(6, "linear term", 0...1, 1, .linearGain), .init(7, "squared term", 0...20, 0, .linearGain), .init(8, "cubic term", 0...20, 0, .linearGain), .init(9, "polynomial mix", percent, 50, .percent), .init(10, "ring mod freq 1", 0.5...8000, 100, .hertz), .init(11, "ring mod freq 2", 0.5...8000, 100, .hertz),
       .init(12, "ring mod balance", percent, 50, .percent), .init(13, "ring mod mix", percent, 0, .percent), .init(14, "soft clip gain", -80...20, -6, .decibels), .init(15, "final mix", percent, 50, .equalPowerCrossfade)]
    case kAudioUnitSubType_Delay: [.init(0, "dry/wet mix", percent, 50, .equalPowerCrossfade), .init(1, "delay time", 0...2, 1, .seconds), .init(2, "feedback", -100...100, 50, .percent), .init(3, "lowpass cutoff frequency", 10...22050, 15000, .hertz)]
    case kAudioUnitSubType_Reverb2:
      [.init(0, "dry/wet mix", percent, 100, .equalPowerCrossfade), .init(1, "gain", -20...20, 0, .decibels), .init(2, "min delay time", 0.0001...1, 0.008, .seconds), .init(3, "max delay time", 0.0001...1, 0.05, .seconds), .init(4, "decay time at 0 Hz", 0.001...20, 1, .seconds),
       .init(5, "decay time at Nyquist", 0.001...20, 0.5, .seconds), .init(6, "randomize reflections", 1...1000, 1, .indexed)]
    case kAudioUnitSubType_NewTimePitch, kAudioUnitSubType_AUiPodTimeOther: [.init(0, "rate", 1 / 32...32, 1, .rate), .init(1, "pitch", -2400...2400, 0, .cents), .init(4, "overlap", 3...32, 8, .generic), .init(6, "enable peak locking", 0...1, 1, .boolean)]
    case kAudioUnitSubType_Varispeed: [.init(0, "playback rate", 0.25...4, 1, .rate), .init(1, "playback cents", -2400...2400, 0, .cents)]
    default: []
    }
  }
}

// MARK: Effects

/// Changes sound in place, some frames at a time. `value` gives a parameter.
class Processor {
  func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {}
  /// How long something is still heard after the sound is over.
  func tail(_ value: (UInt32) -> Double) -> Double { 0 }
  static func make(_ kind: OSType) -> Processor? {
    switch kind {
    case kAudioUnitSubType_LowPassFilter, kAudioUnitSubType_HighPassFilter, kAudioUnitSubType_BandPassFilter, kAudioUnitSubType_HighShelfFilter, kAudioUnitSubType_LowShelfFilter, kAudioUnitSubType_ParametricEQ, kAudioUnitSubType_NBandEQ: Equalizer(kind)
    case kAudioUnitSubType_PeakLimiter: Limiter()
    case kAudioUnitSubType_DynamicsProcessor: Dynamics()
    case kAudioUnitSubType_Distortion: Distortion()
    case kAudioUnitSubType_Delay: Echo()
    case kAudioUnitSubType_Reverb2: Room()
    default: nil
    }
  }
}
private func decibels(_ value: Double) -> Float { Float(pow(10, value / 20)) }

/// A filter with two poles and two zeros, after Robert Bristow-Johnson's cookbook.
private struct Biquad {
  enum Shape: Int { case peak, low, high, resonantLow, resonantHigh, band, stop, lowShelf, highShelf, resonantLowShelf, resonantHighShelf }
  private var b0 = 1.0, b1 = 0.0, b2 = 0.0, a1 = 0.0, a2 = 0.0, kept: [(Double, Double)] = [], made: [Double] = []
  /// `narrow` is 1 / (2 Q), or the width in octaves if `octaves` is set.
  mutating func set(_ shape: Shape, _ hertz: Double, _ narrow: Double, octaves: Bool = false, _ gain: Double, _ rate: Double) {
    let wanted = [Double(shape.rawValue), hertz, narrow, octaves ? 1 : 0, gain, rate]; guard wanted != made else { return }; made = wanted
    let w = 2 * .pi * max(1, min(hertz, rate * 0.49)) / rate, c = cos(w), s = sin(w), a = pow(10, gain / 40), wide = octaves ? s * sinh(log(2) / 2 * max(0.01, narrow) * w / s) : s * narrow, plain = s * 0.5.squareRoot(), root = 2 * a.squareRoot()
    var b: (Double, Double, Double), d: (Double, Double, Double)
    switch shape {
    case .peak: b = (1 + wide * a, -2 * c, 1 - wide * a); d = (1 + wide / a, -2 * c, 1 - wide / a)
    case .low, .resonantLow: let q = shape == .low ? plain : wide; b = ((1 - c) / 2, 1 - c, (1 - c) / 2); d = (1 + q, -2 * c, 1 - q)
    case .high, .resonantHigh: let q = shape == .high ? plain : wide; b = ((1 + c) / 2, -1 - c, (1 + c) / 2); d = (1 + q, -2 * c, 1 - q)
    case .band: b = (wide, 0, -wide); d = (1 + wide, -2 * c, 1 - wide)
    case .stop: b = (1, -2 * c, 1); d = (1 + wide, -2 * c, 1 - wide)
    case .lowShelf, .resonantLowShelf:
      let q = root * (shape == .lowShelf ? plain : wide); b = (a * (a + 1 - (a - 1) * c + q), 2 * a * (a - 1 - (a + 1) * c), a * (a + 1 - (a - 1) * c - q)); d = (a + 1 + (a - 1) * c + q, -2 * (a - 1 + (a + 1) * c), a + 1 + (a - 1) * c - q)
    case .highShelf, .resonantHighShelf:
      let q = root * (shape == .highShelf ? plain : wide); b = (a * (a + 1 + (a - 1) * c + q), -2 * a * (a - 1 + (a + 1) * c), a * (a + 1 + (a - 1) * c - q)); d = (a + 1 - (a - 1) * c + q, 2 * (a - 1 - (a + 1) * c), a + 1 - (a - 1) * c - q)
    }
    b0 = b.0 / d.0; b1 = b.1 / d.0; b2 = b.2 / d.0; a1 = d.1 / d.0; a2 = d.2 / d.0
  }
  mutating func run(_ sound: inout [[Float]]) {
    if kept.count != sound.count { kept = sound.map { _ in (0, 0) } }
    for c in sound.indices {
      var (x, y) = kept[c]
      sound[c].withUnsafeMutableBufferPointer { samples in for i in samples.indices { let now = Double(samples[i]), out = b0 * now + x; x = b1 * now - a1 * out + y; y = b2 * now - a2 * out; samples[i] = Float(out) } }
      kept[c] = abs(x) + abs(y) < 1e-20 ? (0, 0) : (x, y)
    }
  }
}
private final class Equalizer: Processor {
  private let kind: OSType
  private var filters: [Biquad] = [Biquad()]
  init(_ kind: OSType) { self.kind = kind }
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    let hertz = value(0)
    switch kind {
    // The resonance is in decibels over the flat curve.
    case kAudioUnitSubType_LowPassFilter: filters[0].set(.resonantLow, hertz, 0.5.squareRoot() / pow(10, value(1) / 20), 0, rate)
    case kAudioUnitSubType_HighPassFilter: filters[0].set(.resonantHigh, hertz, 0.5.squareRoot() / pow(10, value(1) / 20), 0, rate)
    case kAudioUnitSubType_BandPassFilter: filters[0].set(.band, hertz, value(1) / 1200, octaves: true, 0, rate)
    case kAudioUnitSubType_HighShelfFilter: filters[0].set(.highShelf, hertz, 0, value(1), rate)
    case kAudioUnitSubType_LowShelfFilter: filters[0].set(.lowShelf, hertz, 0, value(1), rate)
    case kAudioUnitSubType_ParametricEQ: filters[0].set(.peak, hertz, 1 / (2 * max(value(1), 0.01)), value(2), rate)
    default:
      let bands = Int(value(.max)); if filters.count != bands { filters = .init(repeating: Biquad(), count: bands) }
      for band in filters.indices { let n = UInt32(band); if value(1000 + n) == 0 { filters[band].set(Biquad.Shape(rawValue: Int(value(2000 + n))) ?? .peak, value(3000 + n), value(5000 + n), octaves: true, value(4000 + n), rate); filters[band].run(&sound) } }
      let loud = decibels(value(0)); if loud != 1 { for c in sound.indices { for i in sound[c].indices { sound[c][i] *= loud } } }; return
    }
    filters[0].run(&sound)
  }
}

/// Follows how loud the loudest channel is and turns down what is over.
private final class Limiter: Processor {
  private var down: Float = 1
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    let before = decibels(value(2)), quick = Float(1 - exp(-1 / (max(value(0), 0.0001) * 0.2 * rate))), slow = Float(1 - exp(-1 / (max(value(1), 0.0001) * rate))), top: Float = 0.99
    for i in sound.first?.indices ?? 0..<0 {
      var loud: Float = 0; for c in sound.indices { sound[c][i] *= before; loud = max(loud, abs(sound[c][i])) }
      let wanted = loud > top ? top / loud : 1; down += (wanted - down) * (wanted < down ? quick : slow)
      for c in sound.indices { sound[c][i] = max(-top, min(top, sound[c][i] * down)) }
    }
  }
}
/// Over the threshold sound gets louder more slowly, so that it stays within the headroom. Under the other threshold it gets quieter faster.
private final class Dynamics: Processor {
  private var heard: Float = 0, shown = (0.0, -120.0, -120.0)
  func shown(_ id: UInt32) -> Double { id < 2000 ? shown.0 : id < 3000 ? shown.1 : shown.2 }
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    let threshold = value(0), room = max(value(1), 0.1), ratio = max(value(2), 1), floor = value(3), quick = Float(1 - exp(-1 / (max(value(4), 0.0001) * rate))), slow = Float(1 - exp(-1 / (max(value(5), 0.001) * rate))), more = value(6)
    var gain = decibels(more), change = 0.0, made: Float = 0; let step = 16, count = sound.first?.count ?? 0
    for i in 0..<count {
      var loud: Float = 0; for c in sound.indices { loud = max(loud, abs(sound[c][i])) }
      heard += (loud - heard) * (loud > heard ? quick : slow)
      if i % step == 0 {
        let level = 20 * log10(Double(max(heard, 1e-6))), over = level - threshold
        change = over > 0 ? room * (1 - exp(-over / room)) - over : level < floor ? (level - floor) * (ratio - 1) : 0; gain = decibels(change + more)
      }
      for c in sound.indices { sound[c][i] *= gain; made = max(made, abs(sound[c][i])) }
    }
    shown = (-change, 20 * log10(Double(max(heard, 1e-6))), 20 * log10(Double(max(made, 1e-6))))
  }
}
/// Coarser steps, a curve, two tones that multiply the sound, a soft limit, and a short echo.
private final class Distortion: Processor {
  private var lines: [[Float]] = [], at = 0, held: [Float] = [], wait: Float = 0, turns = (0.0, 0.0)
  override func tail(_ value: (UInt32) -> Double) -> Double { value(0) / 1000 }
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    func part(_ id: UInt32) -> Float { Float(value(id) / 100) }
    let length = max(1, Int(value(0) / 1000 * rate)); if lines.count != sound.count || lines.first?.count != length { lines = sound.map { _ in .init(repeating: 0, count: length) }; at = 0 }
    if held.count != sound.count { held = sound.map { _ in 0 } }
    let echo = part(2), fade = Float(exp(-value(1) * 0.1)), rough = part(3), roundness = part(4), roughMix = part(5), one = Float(value(6)), two = Float(value(7)), three = Float(value(8)), curve = part(9), balance = part(12), ring = part(13), soft = decibels(value(14)), wet = part(15)
    let hold = 1 + rough * rough * 30, steps = pow(2, 15 - 13 * rough), turn1 = 2 * Double.pi * value(10) / rate, turn2 = 2 * Double.pi * value(11) / rate
    for i in sound.first?.indices ?? 0..<0 {
      wait -= 1; let fresh = wait <= 0; if fresh { wait += hold }
      let tone = ring > 0 ? Float(sin(turns.0)) * (1 - balance) + Float(sin(turns.1)) * balance : 0; turns.0 = (turns.0 + turn1).truncatingRemainder(dividingBy: 2 * .pi); turns.1 = (turns.1 + turn2).truncatingRemainder(dividingBy: 2 * .pi)
      for c in sound.indices {
        let dry = sound[c][i]; var x = dry
        if fresh { let coarse = (x * steps).rounded() / steps; held[c] = coarse + (x - coarse) * roundness }
        x += (held[c] - x) * roughMix
        x += (one * x + two * x * x + three * x * x * x - x) * curve
        x *= 1 - ring + tone * ring
        x = tanhf(x * soft) / max(tanhf(soft), 0.0001) * min(soft, 1)
        let late = lines[c][at]; x += (late - x) * echo * 0.5; lines[c][at] = abs(x) < 1e-15 ? 0 : x * fade
        sound[c][i] = dry + (x - dry) * wet
      }
      at += 1; if at == length { at = 0 }
    }
  }
}
private final class Echo: Processor {
  private var lines: [[Float]] = [], soft: [Float] = [], at = 0
  override func tail(_ value: (UInt32) -> Double) -> Double { value(1) }
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    let wet = Float(value(0) / 100), back = Float(value(2) / 100), keep = Float(exp(-2 * .pi * value(3) / rate)), length = max(1, Int(value(1) * rate))
    if lines.count != sound.count { soft = sound.map { _ in 0 }; lines = sound.map { _ in .init(repeating: 0, count: length) }; at = 0 }
    // Another time keeps what was heard before, as far as it fits.
    if lines[0].count != length { for c in lines.indices { let old = Array(lines[c][at...] + lines[c][..<at]); lines[c] = old.count > length ? Array(old.suffix(length)) : .init(repeating: 0, count: length - old.count) + old }; at = 0 }
    for i in sound.first?.indices ?? 0..<0 {
      for c in sound.indices { soft[c] = lines[c][at] * (1 - keep) + soft[c] * keep; let now = sound[c][i], next = now + soft[c] * back; lines[c][at] = abs(next) < 1e-15 ? 0 : next; sound[c][i] = now * (1 - wet) + soft[c] * wet }
      at += 1; if at == length { at = 0 }
    }
  }
}
/// Eight echoes that feed each other. Low and high tones fade in their own times.
private final class Room: Processor {
  private var lines: [[Float]] = [], places = [Int](repeating: 0, count: 8), soft = [Float](repeating: 0, count: 8), about: [Double] = []
  override func tail(_ value: (UInt32) -> Double) -> Double { max(value(4), value(5)) }
  override func run(_ sound: inout [[Float]], _ rate: Double, _ value: (UInt32) -> Double) {
    let wet = Float(value(0) / 100), loud = decibels(value(1)), near = min(value(2), value(3)), far = max(value(2), value(3)), low = max(value(4), 0.001), high = max(value(5), 0.001), wanted = [near, far, value(6), rate]
    if wanted != about {
      about = wanted; var seed = UInt32(value(6)) &* 2_654_435_761
      lines = (0..<8).map { i in seed = seed &* 1_664_525 &+ 1_013_904_223; let shift = Double(seed >> 16) / 65536 * 0.6 + 0.2; return .init(repeating: 0, count: max(16, Int((near + (far - near) * (Double(i) + shift) / 8) * rate) | 1)) }
      places = .init(repeating: 0, count: 8)
    }
    var gain = [Float](repeating: 0, count: 8), dull = gain, out = gain
    for i in 0..<8 { let time = Double(lines[i].count) / rate, a = pow(10, -3 * time / low), b = min(pow(10, -3 * time / high), a), p = (a - b) / (a + b); gain[i] = Float(a); dull[i] = Float(p) }
    let two = sound.count > 1
    for i in sound.first?.indices ?? 0..<0 {
      let left = sound[0][i], right = two ? sound[1][i] : left; var sum: Float = 0
      for k in 0..<8 { soft[k] = lines[k][places[k]] * (1 - dull[k]) + soft[k] * dull[k]; out[k] = soft[k] * gain[k]; sum += out[k] }
      sum /= 4; for k in 0..<8 { let next = (k & 1 == 0 ? left : right) * 0.5 + out[k] - sum; lines[k][places[k]] = abs(next) < 1e-15 ? 0 : next; places[k] += 1; if places[k] == lines[k].count { places[k] = 0 } }
      let a = (out[0] - out[2] + out[4] - out[6]) * 0.7 * loud, b = (out[1] - out[3] + out[5] - out[7]) * 0.7 * loud
      sound[0][i] = left * (1 - wet) + (two ? a : (a + b) / 2) * wet; if two { sound[1][i] = right * (1 - wet) + b * wet }
    }
  }
}
extension Processor { func meter(_ id: UInt32) -> Double? { id < 1000 ? nil : (self as? Dynamics)?.shown(id) } }

// MARK: Speed and pitch

/// Reads on at another speed and pitch.
final class Stretcher {
  private var stretch: OpaquePointer?, turn: OpaquePointer?, about = (0, 0.0)
  deinit { simsound_stretch_close(stretch); simsound_rate_close(turn) }
  func run(_ channels: Int, _ frames: Int, _ rate: Double, speed: Double, cents: Double, from: (Int) -> [[Float]]?) -> [[Float]]? {
    if stretch == nil || about != (channels, rate) { simsound_stretch_close(stretch); simsound_rate_close(turn); stretch = simsound_stretch_open(UInt32(channels), rate); turn = simsound_rate_open(UInt32(channels)); about = (channels, rate) }
    let step = pow(2, cents / 1200), pace = speed / step, middle = Int(simsound_rate_needs(turn, step, UInt32(frames)))
    guard let given = from(Int(simsound_stretch_needs(stretch, pace, UInt32(middle)))) else { return nil }
    let calm = Self.with(given, channels, middle) { simsound_stretch_run(stretch, pace, $0, $1, $2, UInt32(middle)) }
    return Self.with(calm, channels, frames) { simsound_rate_run(turn, step, $0, $1, $2, UInt32(frames)) }
  }
  private static func with(_ from: [[Float]], _ channels: Int, _ frames: Int, _ body: (UnsafePointer<UnsafePointer<Float>?>?, UInt32, UnsafePointer<UnsafeMutablePointer<Float>?>?) -> Void) -> [[Float]] {
    let count = from.first?.count ?? 0, a = UnsafeMutablePointer<Float>.allocate(capacity: max(1, channels * count)), b = UnsafeMutablePointer<Float>.allocate(capacity: max(1, channels * frames)); defer { a.deallocate(); b.deallocate() }
    for c in 0..<channels { from[min(c, from.count - 1)].withUnsafeBufferPointer { if count > 0 { (a + c * count).initialize(from: $0.baseAddress!, count: count) } } }
    b.initialize(repeating: 0, count: channels * frames)
    let ins = (0..<channels).map { UnsafePointer<Float>?(a + $0 * count) }, outs = (0..<channels).map { UnsafeMutablePointer<Float>?(b + $0 * frames) }
    ins.withUnsafeBufferPointer { i in outs.withUnsafeBufferPointer { o in body(i.baseAddress, UInt32(count), o.baseAddress) } }
    return (0..<channels).map { Array(UnsafeBufferPointer(start: b + $0 * frames, count: frames)) }
  }
}
