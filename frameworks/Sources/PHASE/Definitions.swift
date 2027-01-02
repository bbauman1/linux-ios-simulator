import AVFoundation
import Foundation
import simd

// The trees of nodes and the mixers that an app describes its sounds with.

open class PHASESoundEventNodeDefinition: PHASEDefinition, @unchecked Sendable {
  open fileprivate(set) var children: [PHASESoundEventNodeDefinition] = []
}
open class PHASEContainerNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  public init() { super.init(nil) }
  public init(identifier: String) { super.init(identifier) }
  public required init(_new: Void) { super.init(nil) }
  /*override*/ open class func new() -> Self { Self(_new: ()) }
  open func addSubtree(_ subtree: PHASESoundEventNodeDefinition) { children.append(subtree) }
}
open class PHASESwitchNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  public let switchMetaParameterDefinition: PHASEStringMetaParameterDefinition
  var ways: [String: PHASESoundEventNodeDefinition] = [:]
  private init(_ parameter: PHASEStringMetaParameterDefinition, _ identifier: String?) { switchMetaParameterDefinition = parameter; super.init(identifier) }
  public convenience init(switchMetaParameterDefinition: PHASEStringMetaParameterDefinition) { self.init(switchMetaParameterDefinition, nil) }
  public convenience init(switchMetaParameterDefinition: PHASEStringMetaParameterDefinition, identifier: String) { self.init(switchMetaParameterDefinition, identifier) }
  open func addSubtree(_ subtree: PHASESoundEventNodeDefinition, switchValue: String) { children.append(subtree); ways[switchValue] = subtree }
}
open class PHASERandomNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  private var weights: [Double] = [], last: [Int] = []
  /// How many other children have to come before one is chosen again.
  open var uniqueSelectionQueueLength = 0
  public init() { super.init(nil) }
  public init(identifier: String) { super.init(identifier) }
  open func addSubtree(_ subtree: PHASESoundEventNodeDefinition, weight: NSNumber) { children.append(subtree); weights.append(max(0, weight.doubleValue)) }
  func choose() -> PHASESoundEventNodeDefinition? {
    last = Array(last.suffix(max(0, min(uniqueSelectionQueueLength, children.count - 1))))
    let open = children.indices.filter { !last.contains($0) && weights[$0] > 0 }; guard !open.isEmpty else { return nil }
    var left = Double.random(in: 0..<open.reduce(0) { $0 + weights[$1] }), found = open.last!
    for i in open { if left < weights[i] { found = i; break }; left -= weights[i] }
    last.append(found); return children[found]
  }
}
open class PHASEBlendNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  public let blendParameterDefinition: PHASENumberMetaParameterDefinition?, spatialMixerDefinitionForDistance: PHASESpatialMixerDefinition?
  var envelopes: [PHASEEnvelope] = []
  private init(_ parameter: PHASENumberMetaParameterDefinition?, _ mixer: PHASESpatialMixerDefinition?, _ identifier: String?) { blendParameterDefinition = parameter; spatialMixerDefinitionForDistance = mixer; super.init(identifier) }
  public convenience init(blendMetaParameterDefinition: PHASENumberMetaParameterDefinition) { self.init(blendMetaParameterDefinition, nil, nil) }
  public convenience init(blendMetaParameterDefinition: PHASENumberMetaParameterDefinition, identifier: String) { self.init(blendMetaParameterDefinition, nil, identifier) }
  public convenience init(spatialMixerDefinition: PHASESpatialMixerDefinition) { self.init(nil, spatialMixerDefinition, nil) }
  public convenience init(spatialMixerDefinition: PHASESpatialMixerDefinition, identifier: String) { self.init(nil, spatialMixerDefinition, identifier) }
  public convenience init(distanceBlendWithSpatialMixerDefinition spatialMixerDefinition: PHASESpatialMixerDefinition) { self.init(nil, spatialMixerDefinition, nil) }
  public convenience init(distanceBlendWithSpatialMixerDefinition spatialMixerDefinition: PHASESpatialMixerDefinition, identifier: String) { self.init(nil, spatialMixerDefinition, identifier) }
  open func addRange(envelope: PHASEEnvelope, subtree: PHASESoundEventNodeDefinition) { children.append(subtree); envelopes.append(envelope) }
  private func add(_ subtree: PHASESoundEventNodeDefinition, _ first: (Double, Double), _ rest: [(Double, Double, PHASECurveType)]) {
    guard let envelope = PHASEEnvelope(startPoint: .init(first.0, first.1), segments: rest.map { .init(endPoint: .init($0.0, $0.1), curveType: $0.2) }) else { return NSLog("PHASE: a range of a blend node ends before it starts") }
    addRange(envelope: envelope, subtree: subtree)
  }
  open func addRangeForInputValuesBelow(value: Double, fullGainAtValue: Double, fadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {
    add(subtree, (min(value, fullGainAtValue), 1), [(value, 0, fadeCurveType)])
  }
  open func addRangeForInputValuesBetween(lowValue: Double, highValue: Double, fullGainAtLowValue: Double, fullGainAtHighValue: Double, lowFadeCurveType: PHASECurveType, highFadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {
    add(subtree, (lowValue, 0), [(fullGainAtLowValue, 1, lowFadeCurveType), (fullGainAtHighValue, 1, .linear), (highValue, 0, highFadeCurveType)])
  }
  open func addRangeForInputValuesAbove(value: Double, fullGainAtValue: Double, fadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {
    add(subtree, (value, 0), [(max(value, fullGainAtValue), 1, fadeCurveType)])
  }
}

// MARK: Nodes that make sound

open class PHASEGeneratorNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  public let mixerDefinition: PHASEMixerDefinition
  open private(set) var calibrationMode = PHASECalibrationMode.none, level = 1.0
  open weak var group: PHASEGroup?
  private var speed = 1.0
  open var rate: Double { get { speed } set { speed = max(0.25, min(4, newValue)) } }
  open var rateMetaParameterDefinition: PHASENumberMetaParameterDefinition?, gainMetaParameterDefinition: PHASENumberMetaParameterDefinition?
  fileprivate init(_ mixer: PHASEMixerDefinition, _ identifier: String?) { mixerDefinition = mixer; super.init(identifier) }
  /// Without calibration the level is from 0 to 1, relative ones are decibels, and absolute ones are the loudness in the room.
  open func setCalibrationMode(calibrationMode: PHASECalibrationMode, level: Double) {
    self.calibrationMode = calibrationMode
    self.level = switch calibrationMode { case .none: max(0, min(1, level)); case .relativeSpl: max(-200, min(12, level)); case .absoluteSpl: max(0, min(120, level)) }
  }
  /// No speaker is measured here: 85 dB, the loudness that films are mixed at, leaves a sound as it is.
  var loudness: Double { switch calibrationMode { case .none: level; case .relativeSpl: pow(10, level / 20); case .absoluteSpl: level <= 0 ? 0 : pow(10, (level - 85) / 20) } }
}
open class PHASESamplerNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  public let assetIdentifier: String
  open var cullOption = PHASECullOption.sleepWakeAtRealtimeOffset, playbackMode = PHASEPlaybackMode.oneShot
  public init(soundAssetIdentifier: String, mixerDefinition: PHASEMixerDefinition) { assetIdentifier = soundAssetIdentifier; super.init(mixerDefinition, nil) }
  public init(soundAssetIdentifier: String, mixerDefinition: PHASEMixerDefinition, identifier: String) { assetIdentifier = soundAssetIdentifier; super.init(mixerDefinition, identifier) }
}
open class PHASEPushStreamNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  public let format: AVAudioFormat
  open var normalize = false
  public init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat) { self.format = format; super.init(mixerDefinition, nil) }
  public init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat, identifier: String) { self.format = format; super.init(mixerDefinition, identifier) }
}
open class PHASEPullStreamNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  public let format: AVAudioFormat
  open var normalize = false
  public init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat) { self.format = format; super.init(mixerDefinition, nil) }
  public init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat, identifier: String) { self.format = format; super.init(mixerDefinition, identifier) }
}

// MARK: Mixers

open class PHASEMixerDefinition: PHASEDefinition, @unchecked Sendable {
  private var loud = 1.0
  open var gain: Double { get { loud } set { loud = max(0, min(1, newValue)) } }
  open var gainMetaParameterDefinition: PHASENumberMetaParameterDefinition?
}
open class PHASEChannelMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
  public let inputChannelLayout: AVAudioChannelLayout
  public init(channelLayout layout: AVAudioChannelLayout) { inputChannelLayout = layout; super.init(nil) }
  public init(channelLayout layout: AVAudioChannelLayout, identifier: String) { inputChannelLayout = layout; super.init(identifier) }
}
open class PHASEAmbientMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
  public let inputChannelLayout: AVAudioChannelLayout, orientation: simd_quatf
  public init(channelLayout layout: AVAudioChannelLayout, orientation: simd_quatf) { inputChannelLayout = layout; self.orientation = orientation; super.init(nil) }
  public init(channelLayout layout: AVAudioChannelLayout, orientation: simd_quatf, identifier: String) { inputChannelLayout = layout; self.orientation = orientation; super.init(identifier) }
}
open class PHASESpatialMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
  public let spatialPipeline: PHASESpatialPipeline
  open var distanceModelParameters: PHASEDistanceModelParameters?
  open var listenerDirectivityModelParameters: PHASEDirectivityModelParameters?, sourceDirectivityModelParameters: PHASEDirectivityModelParameters?
  public init(spatialPipeline: PHASESpatialPipeline) { self.spatialPipeline = spatialPipeline; super.init(nil) }
  public init(spatialPipeline: PHASESpatialPipeline, identifier: String) { self.spatialPipeline = spatialPipeline; super.init(identifier) }
}
open class PHASESpatialPipeline: NSObject, @unchecked Sendable {
  public let flags: Flags, entries: [PHASESpatialCategory: PHASESpatialPipelineEntry]
  /// Nil without any flag.
  public init?(flags: Flags) {
    let known: [(Flags, PHASESpatialCategory)] = [(.directPathTransmission, .directPathTransmission), (.earlyReflections, .earlyReflections), (.lateReverb, .lateReverb)]
    let wanted = known.filter { flags.contains($0.0) }; guard !wanted.isEmpty else { return nil }
    self.flags = flags; entries = Dictionary(uniqueKeysWithValues: wanted.map { ($0.1, PHASESpatialPipelineEntry()) })
  }
}
open class PHASESpatialPipelineEntry: NSObject, @unchecked Sendable {
  private var level = 1.0
  open var sendLevel: Double { get { level } set { level = max(0, min(1, newValue)) } }
  open var sendLevelMetaParameterDefinition: PHASENumberMetaParameterDefinition?
}
/// Who hears what from where, for the mixers of a sound event.
open class PHASEMixerParameters: NSObject, @unchecked Sendable {
  var places: [String: (source: PHASESource?, listener: PHASEListener)] = [:]
  open func addAmbientMixerParameters(identifier: String, listener: PHASEListener) { places[identifier] = (nil, listener) }
  open func addSpatialMixerParameters(identifier: String, source: PHASESource, listener: PHASEListener) { places[identifier] = (source, listener) }
}

// MARK: Loudness with distance

open class PHASEDistanceModelFadeOutParameters: NSObject, @unchecked Sendable {
  public let cullDistance: Double
  public init(cullDistance: Double) { self.cullDistance = max(1, cullDistance) }
}
open class PHASEDistanceModelParameters: NSObject, @unchecked Sendable {
  open var fadeOutParameters: PHASEDistanceModelFadeOutParameters?
  /// For a distance in the app's units
  func gain(_ distance: Double, _ unitsPerMeter: Double) -> Double { Self.spread(distance / unitsPerMeter, 1) }
  /// 6 dB less for each doubling beyond a meter, times the factor
  static func spread(_ meters: Double, _ factor: Double) -> Double { pow(max(1, meters), -factor) }
}
open class PHASEGeometricSpreadingDistanceModelParameters: PHASEDistanceModelParameters, @unchecked Sendable {
  private var factor = 1.0
  open var rolloffFactor: Double { get { factor } set { factor = max(0, newValue) } }
  override func gain(_ distance: Double, _ unitsPerMeter: Double) -> Double { Self.spread(distance / unitsPerMeter, factor) }
}
open class PHASEEnvelopeDistanceModelParameters: PHASEDistanceModelParameters, @unchecked Sendable {
  public let envelope: PHASEEnvelope
  public init(envelope: PHASEEnvelope) { self.envelope = envelope }
  override func gain(_ distance: Double, _ unitsPerMeter: Double) -> Double { max(0, min(1, envelope.evaluate(x: distance))) }
}

// MARK: Loudness with direction

open class PHASEDirectivityModelParameters: NSObject, @unchecked Sendable {
  /// What is heard of low, middle and high tones at an angle (its cosine) to the front.
  func gains(_ cosine: Double) -> SIMD3<Double> { .one }
  /// Between the frequencies that the app gave, the loudness changes evenly.
  fileprivate static func blend(_ bands: [(frequency: Double, gain: Double)]) -> SIMD3<Double> {
    let bands = bands.sorted { $0.frequency < $1.frequency }; guard let first = bands.first, let last = bands.last else { return .one }
    func at(_ frequency: Double) -> Double {
      guard let next = bands.firstIndex(where: { $0.frequency > frequency }) else { return last.gain }; guard next > 0 else { return first.gain }
      let a = bands[next - 1], b = bands[next]; return a.gain + (b.gain - a.gain) * log(frequency / a.frequency) / log(b.frequency / a.frequency)
    }
    return SIMD3(at(250), at(1400), at(8000))
  }
}
open class PHASECardioidDirectivityModelSubbandParameters: NSObject, @unchecked Sendable {
  private var shape = 0.0, narrow = 1.0
  open var frequency = 1000.0
  /// 0 sounds everywhere, 0.5 is a heart, and 1 is an eight.
  open var pattern: Double { get { shape } set { shape = max(0, min(1, newValue)) } }
  open var sharpness: Double { get { narrow } set { narrow = max(1, newValue) } }
}
open class PHASECardioidDirectivityModelParameters: PHASEDirectivityModelParameters, @unchecked Sendable {
  public let subbandParameters: [PHASECardioidDirectivityModelSubbandParameters]
  public init(subbandParameters: [PHASECardioidDirectivityModelSubbandParameters]) { self.subbandParameters = subbandParameters }
  override func gains(_ cosine: Double) -> SIMD3<Double> { Self.blend(subbandParameters.map { ($0.frequency, pow(abs(1 - $0.pattern + $0.pattern * cosine), $0.sharpness)) }) }
}
open class PHASEConeDirectivityModelSubbandParameters: NSObject, @unchecked Sendable {
  private var outside = 1.0
  open var frequency = 1000.0
  open private(set) var innerAngle = 360.0, outerAngle = 360.0
  open var outerGain: Double { get { outside } set { outside = max(0, min(1, newValue)) } }
  /// Whole angles of the cones, in degrees
  open func setAngles(innerAngle: Double, outerAngle: Double) { self.innerAngle = max(0, min(360, innerAngle)); self.outerAngle = max(self.innerAngle, min(360, outerAngle)) }
}
open class PHASEConeDirectivityModelParameters: PHASEDirectivityModelParameters, @unchecked Sendable {
  public let subbandParameters: [PHASEConeDirectivityModelSubbandParameters]
  public init(subbandParameters: [PHASEConeDirectivityModelSubbandParameters]) { self.subbandParameters = subbandParameters }
  override func gains(_ cosine: Double) -> SIMD3<Double> {
    let angle = acos(max(-1, min(1, cosine))) * 360 / .pi
    return Self.blend(subbandParameters.map { band in
      let out = angle <= band.innerAngle ? 0 : angle >= band.outerAngle ? 1 : (angle - band.innerAngle) / (band.outerAngle - band.innerAngle)
      return (band.frequency, 1 + (band.outerGain - 1) * out)
    })
  }
}
