import Foundation
import simd

// Curves, and numbers and words that an app changes while something plays.

extension PHASECurveType {
  /// How much of a change is done after a part of its time.
  func callAsFunction(_ x: Double) -> Double {
    let x = max(0, min(1, x)), rest = 1 - x
    return switch self {
    case .linear: x
    case .squared: x * x
    case .inverseSquared: 1 - rest * rest
    case .cubed: x * x * x
    case .inverseCubed: 1 - rest * rest * rest
    case .sine: sin(x * .pi / 2)
    case .inverseSine: 1 - cos(x * .pi / 2)
    case .sigmoid: (1 - cos(x * .pi)) / 2
    case .inverseSigmoid: acos(1 - 2 * x) / .pi
    case .holdStartValue: x < 1 ? 0 : 1
    case .jumpToEndValue: x > 0 ? 1 : 0
    }
  }
}
/// A number on its way to another one, in seconds of the engine's sound.
struct Fade {
  var from: Double, to: Double, start = 0.0, length = 0.0, curve = PHASECurveType.linear
  init(_ value: Double) { from = value; to = value }
  init(_ from: Double, _ to: Double, _ start: Double, _ length: Double, _ curve: PHASECurveType = .linear) { self.from = from; self.to = to; self.start = start; self.length = length; self.curve = curve }
  func done(_ now: Double) -> Double { length <= 0 ? 1 : curve((now - start) / length) }
  func isOver(_ now: Double) -> Bool { length <= 0 || now >= start + length }
  func callAsFunction(_ now: Double) -> Double { isOver(now) ? to : from + (to - from) * done(now) }
}

open class PHASENumericPair: NSObject, @unchecked Sendable {
  open var first: Double, second: Double
  public init(firstValue first: Double, secondValue second: Double) { self.first = first; self.second = second }
}
open class PHASEEnvelopeSegment: NSObject, @unchecked Sendable {
  open var endPoint: simd_double2, curveType: PHASECurveType
  public init(endPoint: simd_double2, curveType: PHASECurveType) { self.endPoint = endPoint; self.curveType = curveType }
}
open class PHASEEnvelope: NSObject, @unchecked Sendable {
  public let startPoint: simd_double2, segments: [PHASEEnvelopeSegment], domain: PHASENumericPair, range: PHASENumericPair
  /// Nil if a segment ends before the start.
  public init?(startPoint: simd_double2, segments: [PHASEEnvelopeSegment]) {
    let sorted = segments.isEmpty ? [PHASEEnvelopeSegment(endPoint: startPoint, curveType: .linear)] : segments.sorted { $0.endPoint.x < $1.endPoint.x }
    guard sorted[0].endPoint.x >= startPoint.x else { return nil }
    self.startPoint = startPoint; self.segments = sorted
    let heights = [startPoint.y] + sorted.map(\.endPoint.y)
    domain = PHASENumericPair(firstValue: startPoint.x, secondValue: sorted.last!.endPoint.x); range = PHASENumericPair(firstValue: heights.min()!, secondValue: heights.max()!)
  }
  open func evaluate(x: Double) -> Double {
    guard x > startPoint.x else { return startPoint.y }
    var last = startPoint
    for segment in segments {
      let end = segment.endPoint
      if x < end.x { return last.y + (end.y - last.y) * segment.curveType((x - last.x) / (end.x - last.x)) }
      last = end
    }
    return last.y
  }
}

// MARK: Definitions of parameters

open class PHASEDefinition: NSObject, @unchecked Sendable {
  public let identifier: String
  init(_ identifier: String?) { self.identifier = identifier ?? UUID().uuidString }
}
open class PHASEMetaParameterDefinition: PHASEDefinition, @unchecked Sendable {
  public let value: Any
  init(_ value: Any, _ identifier: String?) { self.value = value; super.init(identifier) }
}
open class PHASENumberMetaParameterDefinition: PHASEMetaParameterDefinition, @unchecked Sendable {
  public let minimum: Double, maximum: Double
  init(_ value: Double, _ minimum: Double, _ maximum: Double, _ identifier: String?) { self.minimum = minimum; self.maximum = max(minimum, maximum); super.init(max(minimum, min(self.maximum, value)), identifier) }
  public convenience init(value: Double) { self.init(value, -.greatestFiniteMagnitude, .greatestFiniteMagnitude, nil) }
  public convenience init(value: Double, identifier: String) { self.init(value, -.greatestFiniteMagnitude, .greatestFiniteMagnitude, identifier) }
  public convenience init(value: Double, minimum: Double, maximum: Double) { self.init(value, minimum, maximum, nil) }
  public convenience init(value: Double, minimum: Double, maximum: Double, identifier: String) { self.init(value, minimum, maximum, identifier) }
}
open class PHASEStringMetaParameterDefinition: PHASEMetaParameterDefinition, @unchecked Sendable {
  public init(value: String) { super.init(value, nil) }
  public init(value: String, identifier: String) { super.init(value, identifier) }
}
open class PHASEMappedMetaParameterDefinition: PHASENumberMetaParameterDefinition, @unchecked Sendable {
  public let inputMetaParameterDefinition: PHASENumberMetaParameterDefinition, envelope: PHASEEnvelope
  private init(_ input: PHASENumberMetaParameterDefinition, _ envelope: PHASEEnvelope, _ identifier: String?) {
    inputMetaParameterDefinition = input; self.envelope = envelope
    super.init(envelope.evaluate(x: input.value as! Double), envelope.range.first, envelope.range.second, identifier)
  }
  public convenience init(inputMetaParameterDefinition: PHASENumberMetaParameterDefinition, envelope: PHASEEnvelope) { self.init(inputMetaParameterDefinition, envelope, nil) }
  public convenience init(inputMetaParameterDefinition: PHASENumberMetaParameterDefinition, envelope: PHASEEnvelope, identifier: String) { self.init(inputMetaParameterDefinition, envelope, identifier) }
}

// MARK: Parameters

open class PHASEMetaParameter: NSObject, @unchecked Sendable {
  public let identifier: String
  weak var engine: PHASEEngine?
  private var kept: Any
  init(_ definition: PHASEMetaParameterDefinition, _ engine: PHASEEngine?) { identifier = definition.identifier; kept = definition.value; self.engine = engine }
  open var value: Any { get { guarded.withLock { kept } } set { guarded.withLock { kept = newValue } } }
}
open class PHASEStringMetaParameter: PHASEMetaParameter, @unchecked Sendable {}
open class PHASENumberMetaParameter: PHASEMetaParameter, @unchecked Sendable {
  public let minimum: Double, maximum: Double
  private var fade: Fade
  /// What it is made from, for one that follows another
  private let input: PHASENumberMetaParameter?, envelope: PHASEEnvelope?
  init(_ definition: PHASENumberMetaParameterDefinition, _ engine: PHASEEngine?, _ input: PHASENumberMetaParameter? = nil) {
    minimum = definition.minimum; maximum = definition.maximum; fade = Fade(definition.value as! Double); self.input = input; envelope = (definition as? PHASEMappedMetaParameterDefinition)?.envelope
    super.init(definition, engine)
  }
  var number: Double { guarded.withLock { if let input, let envelope { envelope.evaluate(x: input.number) } else { fade(engine?.seconds ?? .infinity) } } }
  private func inside(_ value: Double) -> Double { max(minimum, min(maximum, value)) }
  open override var value: Any {
    get { number }
    set {
      let new: Double? = switch newValue { case let it as Double: it; case let it as Float: Double(it); case let it as Int: Double(it); case let it as NSNumber: it.doubleValue; default: nil }
      if let new { guarded.withLock { fade = Fade(inside(new)) } }
    }
  }
  /// Goes to a value in a time, which the engine's `unitsPerSecond` scales.
  open func fade(value: Double, duration: TimeInterval) {
    guarded.withLock { let now = engine?.seconds ?? 0; fade = Fade(fade(now), inside(value), now, duration / (engine?.unitsPerSecond ?? 1)) }
  }
}
