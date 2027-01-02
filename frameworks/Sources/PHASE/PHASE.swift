// The names of Apple's PHASE, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreAudioTypes
import AVFoundation
@_exported import simd
import ModelIO
import Photos

func _missing<T>(_ what: String = #function) -> T { fatalError("PHASE: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class PHASEEngine: NSObject, @unchecked Sendable {
  private var _assetRegistry: PHASEAssetRegistry?; open var assetRegistry: PHASEAssetRegistry { get { if let it = _assetRegistry { return it }; let it: PHASEAssetRegistry = PHASEAssetRegistry(); _assetRegistry = it; return it } set { _assetRegistry = newValue } }
  private var _rootObject: PHASEObject?; open var rootObject: PHASEObject { get { if let it = _rootObject { return it }; let it: PHASEObject = PHASEObject(); _rootObject = it; return it } set { _rootObject = newValue } }
  open var defaultReverbPreset: PHASEReverbPreset = .none
  private var _defaultMedium: PHASEMedium?; open var defaultMedium: PHASEMedium { get { if let it = _defaultMedium { return it }; let it: PHASEMedium = PHASEMedium(); _defaultMedium = it; return it } set { _defaultMedium = newValue } }
  open var outputSpatializationMode: PHASESpatializationMode = .automatic
  open var renderingState: PHASESoundEvent.RenderingState = .paused
  open var lastRenderTime: AVAudioTime? = nil
  open var groups: [String : PHASEGroup] = [:]
  open var activeGroupPreset: PHASEGroupPreset? = nil
  open var duckers: [PHASEDucker] = []
  open var soundEvents: [PHASESoundEvent] = []
  open var unitsPerMeter: Double = 0
  open var unitsPerSecond: Double = 0
  public convenience init(updateMode: PHASEEngine.UpdateMode) { self.init() }
  public convenience init(updateMode: PHASEEngine.UpdateMode, renderingMode: PHASEEngine.RenderingMode) { self.init() }
  open func pause() {  }
  open func start() throws { throw _unavailable() }
  open func stop() {  }
  open func update() {  }
}
extension PHASEEngine { public enum UpdateMode: Int, Sendable {
  case automatic
  case manual
} }
extension PHASEEngine { public enum RenderingMode: Int, Sendable {
  case local
  case client
} }
open class PHASEAssetRegistry: NSObject, @unchecked Sendable {
  open var globalMetaParameters: [String : PHASEMetaParameter] = [:]
  open func registerSoundAsset(data: Data, identifier: String? = nil, format: AVAudioFormat, normalizationMode: PHASENormalizationMode) throws -> PHASESoundAsset { throw _unavailable() }
  open func unregisterAsset(identifier: String, completion: ((Bool) -> Void)? = nil) { completion?(false) }
  open func registerSoundEventAsset(rootNode: PHASESoundEventNodeDefinition, identifier: String? = nil) throws -> PHASESoundEventNodeAsset { throw _unavailable() }
  open func asset(forIdentifier: String) -> PHASEAsset? { nil }
  open func registerGlobalMetaParameter(metaParameterDefinition: PHASEMetaParameterDefinition) throws -> PHASEGlobalMetaParameterAsset { throw _unavailable() }
  @discardableResult open func unregisterAsset(identifier: String) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in unregisterAsset(identifier: identifier, completion: { x in done.resume(returning: x) }) } }
}
public enum PHASENormalizationMode: Int, Sendable {
  case dynamic = 1
  case none = 0
}
public enum PHASESpatializationMode: Int, Sendable {
  case automatic
  case alwaysUseBinaural
  case alwaysUseChannelBased
}
public enum PHASEReverbPreset: Int, Sendable {
  case cathedral = 1917023336
  case largeChamber = 1917600616
  case largeHall = 1917601841
  case largeHall2 = 1917601842
  case largeRoom = 1917604401
  case largeRoom2 = 1917604402
  case mediumChamber = 1917666152
  case mediumHall = 1917667377
  case mediumHall2 = 1917667378
  case mediumHall3 = 1917667379
  case mediumRoom = 1917669997
  case none = 1917742958
  case smallRoom = 1918063213
}
open class PHASEMedium: NSObject, @unchecked Sendable {
  public convenience init(engine: PHASEEngine, preset: PHASEMedium.Preset) { self.init() }
}
extension PHASEMedium { public enum Preset: Int, Sendable {
  case air
} }
open class PHASESource: PHASEObject, @unchecked Sendable {
  open var gain: Double = 0
  open var shapes: [PHASEShape] = []
  public convenience init(engine: PHASEEngine) { self.init() }
  public convenience init(engine: PHASEEngine, shapes: [PHASEShape]) { self.init(); self.shapes = shapes }
}
open class PHASEListener: PHASEObject, @unchecked Sendable {
  open var gain: Double = 0
  open var automaticHeadTrackingFlags: PHASEAutomaticHeadTrackingFlags = []
  public convenience init(engine: PHASEEngine) { self.init() }
}
open class PHASEOccluder: PHASEObject, @unchecked Sendable {
  open var shapes: [PHASEShape] = []
  public convenience init(engine: PHASEEngine, shapes: [PHASEShape]) { self.init(); self.shapes = shapes }
}
open class PHASEObject: NSObject, @unchecked Sendable {
  open var children: [PHASEObject] = []
  open var parent: PHASEObject? = nil
  open var transform: simd_float4x4 = matrix_identity_float4x4
  open var worldTransform: simd_float4x4 = matrix_identity_float4x4
  public static var forward: simd_float3 { .zero }
  public static var right: simd_float3 { .zero }
  public static var up: simd_float3 { .zero }
  public convenience init(engine: PHASEEngine) { self.init() }
  open func addChild(_ a: PHASEObject) throws { throw _unavailable() }
  open func removeChild(_ a: PHASEObject) {  }
  open func removeChildren() {  }
}
open class PHASEShape: NSObject, @unchecked Sendable {
  open var elements: [PHASEShape.Element] = []
  public convenience init(engine: PHASEEngine, mesh: MDLMesh) { self.init() }
  public convenience init(engine: PHASEEngine, mesh: MDLMesh, materials: [PHASEMaterial]) { self.init() }
}
extension PHASEShape { open class Element: NSObject, @unchecked Sendable {
  open var material: PHASEMaterial? = nil
} }
open class PHASEMaterial: NSObject, @unchecked Sendable {
  public convenience init(engine: PHASEEngine, preset: PHASEMaterialPreset) { self.init() }
}
public enum PHASEMaterialPreset: Int, Sendable {
  case brick = 1833071211
  case cardboard = 1833136740
  case concrete = 1833132914
  case drywall = 1833202295
  case glass = 1833397363
  case wood = 1834448228
}
open class PHASEMixerParameters: NSObject, @unchecked Sendable {
  open func addAmbientMixerParameters(identifier: String, listener: PHASEListener) {  }
  open func addSpatialMixerParameters(identifier: String, source: PHASESource, listener: PHASEListener) {  }
}
open class PHASESoundAsset: PHASEAsset, @unchecked Sendable {
  open var data: Data? = nil
  open var url: URL? = nil
  open var type: PHASEAsset.AssetType = .resident
}
open class PHASESoundEvent: NSObject, @unchecked Sendable {
  open var mixers: [String : PHASEMixer] = [:]
  open var metaParameters: [String : PHASEMetaParameter] = [:]
  open var prepareState: PHASESoundEvent.PrepareState = .prepareInProgress
  open var renderingState: PHASESoundEvent.RenderingState = .paused
  open var pushStreamNodes: [String : PHASEPushStreamNode] = [:]
  open var isIndefinite: Bool = false
  open var pullStreamNodes: [String : PHASEPullStreamNode] = [:]
  public convenience init(engine: PHASEEngine, assetIdentifier: String) throws { self.init() }
  public convenience init(engine: PHASEEngine, assetIdentifier: String, mixerParameters: PHASEMixerParameters) throws { self.init() }
  open func prepare(completion: ((PHASESoundEvent.PrepareHandlerReason) -> Void)? = nil) { completion?(.prepared) }
  open func start(completion: ((PHASESoundEvent.StartHandlerReason) -> Void)? = nil) { completion?(.finishedPlaying) }
  open func seek(to: Double, completion: ((PHASESoundEvent.SeekHandlerReason) -> Void)? = nil) { completion?(.seekSuccessful) }
  open func pause() {  }
  open func resume() {  }
  open func stopAndInvalidate() {  }
  open func resume(at: AVAudioTime? = nil) {  }
  open func seek(to: Double, resumeAt: AVAudioTime, completion: ((PHASESoundEvent.SeekHandlerReason) -> Void)? = nil) { completion?(.seekSuccessful) }
  open func start(at: AVAudioTime? = nil, completion: ((PHASESoundEvent.StartHandlerReason) -> Void)? = nil) { completion?(.finishedPlaying) }
  open func prepare() async -> PHASESoundEvent.PrepareHandlerReason { await withCheckedContinuation { (done: CheckedContinuation<PHASESoundEvent.PrepareHandlerReason, Never>) in prepare(completion: { x in done.resume(returning: x) }) } }
  open func start() async -> PHASESoundEvent.StartHandlerReason { await withCheckedContinuation { (done: CheckedContinuation<PHASESoundEvent.StartHandlerReason, Never>) in start(completion: { x in done.resume(returning: x) }) } }
  open func seek(to: Double) async -> PHASESoundEvent.SeekHandlerReason { await withCheckedContinuation { (done: CheckedContinuation<PHASESoundEvent.SeekHandlerReason, Never>) in seek(to: to, completion: { x in done.resume(returning: x) }) } }
  open func seek(to: Double, resumeAt: AVAudioTime) async -> PHASESoundEvent.SeekHandlerReason { await withCheckedContinuation { (done: CheckedContinuation<PHASESoundEvent.SeekHandlerReason, Never>) in seek(to: to, resumeAt: resumeAt, completion: { x in done.resume(returning: x) }) } }
  open func start(at: AVAudioTime? = nil) async -> PHASESoundEvent.StartHandlerReason { await withCheckedContinuation { (done: CheckedContinuation<PHASESoundEvent.StartHandlerReason, Never>) in start(at: at, completion: { x in done.resume(returning: x) }) } }
}
extension PHASESoundEvent { public enum PrepareHandlerReason: Int, Sendable {
  case prepared
  case terminated
  case failure
} }
extension PHASESoundEvent { public enum PrepareState: Int, Sendable {
  case prepareInProgress
  case prepareNotStarted
  case prepared
} }
extension PHASESoundEvent { public enum RenderingState: Int, Sendable {
  case paused
  case started
  case stopped
} }
extension PHASESoundEvent { public enum StartHandlerReason: Int, Sendable {
  case finishedPlaying
  case terminated
  case failure
} }
extension PHASESoundEvent { public enum SeekHandlerReason: Int, Sendable {
  case seekSuccessful
  case failureSeekAlreadyInProgress
  case failure
} }
open class PHASESoundEventNodeDefinition: PHASEDefinition, @unchecked Sendable {
  open var children: [PHASESoundEventNodeDefinition] = []
}
open class PHASEDefinition: NSObject, @unchecked Sendable {
  open var identifier: String = ""
}
open class PHASESoundEventNodeAsset: PHASEAsset, @unchecked Sendable {
}
open class PHASEAsset: NSObject, @unchecked Sendable {
  open var identifier: String = ""
}
extension PHASEAsset { public enum AssetType: Int, Sendable {
  case resident
  case streamed
} }
open class PHASESamplerNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  open var assetIdentifier: String = ""
  open var cullOption: PHASECullOption = .terminate
  open var playbackMode: PHASEPlaybackMode = .oneShot
  public convenience init(soundAssetIdentifier: String, mixerDefinition: PHASEMixerDefinition) { self.init() }
  public convenience init(soundAssetIdentifier: String, mixerDefinition: PHASEMixerDefinition, identifier: String) { self.init() }
}
public enum PHASECullOption: Int, Sendable {
  case terminate = 0
  case doNotCull = 4
  case sleepWakeAtRealtimeOffset = 3
  case sleepWakeAtZero = 1
  case sleepWakeAtRandomOffset = 2
}
public enum PHASEPlaybackMode: Int, Sendable {
  case oneShot
  case looping
}
open class PHASEPushStreamNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  private var _format: AVAudioFormat?; open var format: AVAudioFormat { get { _format ?? _missing() } set { _format = newValue } }
  open var normalize: Bool = false
  public convenience init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat) { self.init(); self.format = format }
  public convenience init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat, identifier: String) { self.init(); self.format = format }
}
open class PHASEPushStreamNode: PHASEStreamNode, @unchecked Sendable {
  open func scheduleBuffer(buffer: AVAudioPCMBuffer) {  }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, time: AVAudioTime? = nil, options: PHASEPushStreamBufferOptions = []) {  }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, time: AVAudioTime? = nil, options: PHASEPushStreamBufferOptions = [], completionCallbackType: PHASEPushStreamCompletionCallbackCondition, completionHandler: @escaping (PHASEPushStreamCompletionCallbackCondition) -> Void) { completionHandler(.dataRendered) }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, completionCallbackType: PHASEPushStreamCompletionCallbackCondition, completionHandler: @escaping (PHASEPushStreamCompletionCallbackCondition) -> Void) { completionHandler(.dataRendered) }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, time: AVAudioTime? = nil, options: PHASEPushStreamBufferOptions = [], completionCallbackType: PHASEPushStreamCompletionCallbackCondition) async -> PHASEPushStreamCompletionCallbackCondition { await withCheckedContinuation { (done: CheckedContinuation<PHASEPushStreamCompletionCallbackCondition, Never>) in scheduleBuffer(buffer: buffer, time: time, options: options, completionCallbackType: completionCallbackType, completionHandler: { x in done.resume(returning: x) }) } }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, completionCallbackType: PHASEPushStreamCompletionCallbackCondition) async -> PHASEPushStreamCompletionCallbackCondition { await withCheckedContinuation { (done: CheckedContinuation<PHASEPushStreamCompletionCallbackCondition, Never>) in scheduleBuffer(buffer: buffer, completionCallbackType: completionCallbackType, completionHandler: { x in done.resume(returning: x) }) } }
}
public enum PHASEPushStreamCompletionCallbackCondition: Int, Sendable {
  case dataRendered
}
public struct PHASEPushStreamBufferOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `default` = PHASEPushStreamBufferOptions(rawValue: 1 << 0)
  public static let interrupts = PHASEPushStreamBufferOptions(rawValue: 4)
  public static let interruptsAtLoop = PHASEPushStreamBufferOptions(rawValue: 8)
  public static let loops = PHASEPushStreamBufferOptions(rawValue: 2)
}
public enum PHASECalibrationMode: Int, Sendable {
  case absoluteSpl = 2
  case none = 0
  case relativeSpl = 1
}
open class PHASEGeneratorNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  open var calibrationMode: PHASECalibrationMode = .none
  open var level: Double = 0
  private var _mixerDefinition: PHASEMixerDefinition?; open var mixerDefinition: PHASEMixerDefinition { get { if let it = _mixerDefinition { return it }; let it: PHASEMixerDefinition = PHASEMixerDefinition(); _mixerDefinition = it; return it } set { _mixerDefinition = newValue } }
  open var group: PHASEGroup? = nil
  open var rate: Double = 0
  open var rateMetaParameterDefinition: PHASENumberMetaParameterDefinition? = nil
  open var gainMetaParameterDefinition: PHASENumberMetaParameterDefinition? = nil
  open func setCalibrationMode(calibrationMode: PHASECalibrationMode, level: Double) {  }
}
open class PHASESwitchNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  private var _switchMetaParameterDefinition: PHASEStringMetaParameterDefinition?; open var switchMetaParameterDefinition: PHASEStringMetaParameterDefinition { get { if let it = _switchMetaParameterDefinition { return it }; let it: PHASEStringMetaParameterDefinition = PHASEStringMetaParameterDefinition(); _switchMetaParameterDefinition = it; return it } set { _switchMetaParameterDefinition = newValue } }
  public convenience init(switchMetaParameterDefinition: PHASEStringMetaParameterDefinition) { self.init(); self.switchMetaParameterDefinition = switchMetaParameterDefinition }
  public convenience init(switchMetaParameterDefinition: PHASEStringMetaParameterDefinition, identifier: String) { self.init(); self.switchMetaParameterDefinition = switchMetaParameterDefinition }
  open func addSubtree(_ a: PHASESoundEventNodeDefinition, switchValue: String) {  }
}
open class PHASERandomNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  open var uniqueSelectionQueueLength: Int = 0
  public convenience init(identifier: String) { self.init() }
  open func addSubtree(_ a: PHASESoundEventNodeDefinition, weight: NSNumber) {  }
}
open class PHASEBlendNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  open var blendParameterDefinition: PHASENumberMetaParameterDefinition? = nil
  open var spatialMixerDefinitionForDistance: PHASESpatialMixerDefinition? = nil
  public convenience init(blendMetaParameterDefinition: PHASENumberMetaParameterDefinition) { self.init() }
  public convenience init(blendMetaParameterDefinition: PHASENumberMetaParameterDefinition, identifier: String) { self.init() }
  public convenience init(spatialMixerDefinition: PHASESpatialMixerDefinition) { self.init() }
  public convenience init(spatialMixerDefinition: PHASESpatialMixerDefinition, identifier: String) { self.init() }
  public convenience init(distanceBlendWithSpatialMixerDefinition: PHASESpatialMixerDefinition) { self.init() }
  public convenience init(distanceBlendWithSpatialMixerDefinition: PHASESpatialMixerDefinition, identifier: String) { self.init() }
  open func addRange(envelope: PHASEEnvelope, subtree: PHASESoundEventNodeDefinition) {  }
  open func addRangeForInputValuesAbove(value: Double, fullGainAtValue: Double, fadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {  }
  open func addRangeForInputValuesBelow(value: Double, fullGainAtValue: Double, fadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {  }
  open func addRangeForInputValuesBetween(lowValue: Double, highValue: Double, fullGainAtLowValue: Double, fullGainAtHighValue: Double, lowFadeCurveType: PHASECurveType, highFadeCurveType: PHASECurveType, subtree: PHASESoundEventNodeDefinition) {  }
}
open class PHASEContainerNodeDefinition: PHASESoundEventNodeDefinition, @unchecked Sendable {
  public convenience init(identifier: String) { self.init() }
  public static func new() -> Self { _missing("new") }
  open func addSubtree(_ a: PHASESoundEventNodeDefinition) {  }
}
open class PHASEChannelMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
}
open class PHASEAmbientMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
  private var _orientation: simd_quatf?; open var orientation: simd_quatf { get { if let it = _orientation { return it }; let it: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1); _orientation = it; return it } set { _orientation = newValue } }
}
open class PHASEMixerDefinition: PHASEDefinition, @unchecked Sendable {
  open var gain: Double = 0
  open var gainMetaParameterDefinition: PHASENumberMetaParameterDefinition? = nil
}
open class PHASEMixer: NSObject, @unchecked Sendable {
  open var gain: Double = 0
  open var gainMetaParameter: PHASEMetaParameter? = nil
  open var identifier: String = ""
}
open class PHASESpatialMixerDefinition: PHASEMixerDefinition, @unchecked Sendable {
  private var _spatialPipeline: PHASESpatialPipeline?; open var spatialPipeline: PHASESpatialPipeline { get { if let it = _spatialPipeline { return it }; let it: PHASESpatialPipeline = PHASESpatialPipeline(); _spatialPipeline = it; return it } set { _spatialPipeline = newValue } }
  open var distanceModelParameters: PHASEDistanceModelParameters? = nil
  open var listenerDirectivityModelParameters: PHASEDirectivityModelParameters? = nil
  open var sourceDirectivityModelParameters: PHASEDirectivityModelParameters? = nil
  public convenience init(spatialPipeline: PHASESpatialPipeline) { self.init(); self.spatialPipeline = spatialPipeline }
  public convenience init(spatialPipeline: PHASESpatialPipeline, identifier: String) { self.init(); self.spatialPipeline = spatialPipeline }
}
open class PHASESpatialPipeline: NSObject, @unchecked Sendable {
  open var flags: PHASESpatialPipeline.Flags = []
  open var entries: [PHASESpatialCategory : PHASESpatialPipelineEntry] = [:]
  public convenience init?(flags: PHASESpatialPipeline.Flags) { self.init(); self.flags = flags }
}
extension PHASESpatialPipeline { public struct Flags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let directPathTransmission = Flags(rawValue: 1 << 0)
  public static let earlyReflections = Flags(rawValue: 1 << 1)
  public static let lateReverb = Flags(rawValue: 1 << 2)
} }
open class PHASESpatialPipelineEntry: NSObject, @unchecked Sendable {
  open var sendLevel: Double = 0
  open var sendLevelMetaParameterDefinition: PHASENumberMetaParameterDefinition? = nil
}
public struct PHASESpatialCategory: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let directPathTransmission = PHASESpatialCategory(rawValue: "PHASEDirectPathTransmission")
  public static let earlyReflections = PHASESpatialCategory(rawValue: "PHASEEarlyReflections")
  public static let lateReverb = PHASESpatialCategory(rawValue: "PHASELateReverb")
}
open class PHASEGeometricSpreadingDistanceModelParameters: PHASEDistanceModelParameters, @unchecked Sendable {
  open var rolloffFactor: Double = 0
}
open class PHASEEnvelopeDistanceModelParameters: PHASEDistanceModelParameters, @unchecked Sendable {
  private var _envelope: PHASEEnvelope?; open var envelope: PHASEEnvelope { get { if let it = _envelope { return it }; let it: PHASEEnvelope = PHASEEnvelope(); _envelope = it; return it } set { _envelope = newValue } }
  public convenience init(envelope: PHASEEnvelope) { self.init(); self.envelope = envelope }
}
open class PHASEDistanceModelFadeOutParameters: NSObject, @unchecked Sendable {
  open var cullDistance: Double = 0
  public convenience init(cullDistance: Double) { self.init(); self.cullDistance = cullDistance }
}
open class PHASEDistanceModelParameters: NSObject, @unchecked Sendable {
  open var fadeOutParameters: PHASEDistanceModelFadeOutParameters? = nil
}
open class PHASECardioidDirectivityModelParameters: PHASEDirectivityModelParameters, @unchecked Sendable {
  open var subbandParameters: [PHASECardioidDirectivityModelSubbandParameters] = []
  public convenience init(subbandParameters: [PHASECardioidDirectivityModelSubbandParameters]) { self.init(); self.subbandParameters = subbandParameters }
}
open class PHASECardioidDirectivityModelSubbandParameters: NSObject, @unchecked Sendable {
  open var frequency: Double = 0
  open var pattern: Double = 0
  open var sharpness: Double = 0
}
open class PHASEConeDirectivityModelParameters: PHASEDirectivityModelParameters, @unchecked Sendable {
  open var subbandParameters: [PHASEConeDirectivityModelSubbandParameters] = []
  public convenience init(subbandParameters: [PHASEConeDirectivityModelSubbandParameters]) { self.init(); self.subbandParameters = subbandParameters }
}
open class PHASEConeDirectivityModelSubbandParameters: NSObject, @unchecked Sendable {
  open var frequency: Double = 0
  open var innerAngle: Double = 0
  open var outerAngle: Double = 0
  open var outerGain: Double = 0
  open func setAngles(innerAngle: Double, outerAngle: Double) {  }
}
open class PHASEDirectivityModelParameters: NSObject, @unchecked Sendable {
}
open class PHASEEnvelope: NSObject, @unchecked Sendable {
  open var segments: [PHASEEnvelopeSegment] = []
  private var _startPoint: simd_double2?; open var startPoint: simd_double2 { get { if let it = _startPoint { return it }; let it: simd_double2 = .init(); _startPoint = it; return it } set { _startPoint = newValue } }
  private var _domain: PHASENumericPair?; open var domain: PHASENumericPair { get { if let it = _domain { return it }; let it: PHASENumericPair = PHASENumericPair(); _domain = it; return it } set { _domain = newValue } }
  private var _range: PHASENumericPair?; open var range: PHASENumericPair { get { if let it = _range { return it }; let it: PHASENumericPair = PHASENumericPair(); _range = it; return it } set { _range = newValue } }
  public convenience init?(startPoint: simd_double2, segments: [PHASEEnvelopeSegment]) { self.init(); self.startPoint = startPoint; self.segments = segments }
  open func evaluate(x: Double) -> Double { 0 }
}
open class PHASEEnvelopeSegment: NSObject, @unchecked Sendable {
  open var curveType: PHASECurveType = .linear
  private var _endPoint: simd_double2?; open var endPoint: simd_double2 { get { if let it = _endPoint { return it }; let it: simd_double2 = .init(); _endPoint = it; return it } set { _endPoint = newValue } }
  public convenience init(endPoint: simd_double2, curveType: PHASECurveType) { self.init(); self.endPoint = endPoint; self.curveType = curveType }
}
public enum PHASECurveType: Int, Sendable {
  case linear = 1668435054
  case squared = 1668436849
  case inverseSquared = 1668434257
  case cubed = 1668432757
  case inverseCubed = 1668434243
  case sine = 1668436846
  case inverseSine = 1668434259
  case sigmoid = 1668436839
  case inverseSigmoid = 1668434247
  case holdStartValue = 1668434003
  case jumpToEndValue = 1668434501
}
open class PHASENumericPair: NSObject, @unchecked Sendable {
  open var first: Double = 0
  open var second: Double = 0
  public convenience init(firstValue: Double, secondValue: Double) { self.init() }
}
open class PHASEMetaParameter: NSObject, @unchecked Sendable {
  open var value: Any = ()
  open var identifier: String = ""
}
open class PHASEMetaParameterDefinition: PHASEDefinition, @unchecked Sendable {
  open var value: Any = ()
}
open class PHASEGlobalMetaParameterAsset: PHASEAsset, @unchecked Sendable {
}
open class PHASENumberMetaParameter: PHASEMetaParameter, @unchecked Sendable {
  open var minimum: Double = 0
  open var maximum: Double = 0
  open func fade(value: Double, duration: TimeInterval) {  }
}
open class PHASENumberMetaParameterDefinition: PHASEMetaParameterDefinition, @unchecked Sendable {
  open var minimum: Double = 0
  open var maximum: Double = 0
  public convenience init(value: Double) { self.init() }
  public convenience init(value: Double, identifier: String) { self.init() }
  public convenience init(value: Double, minimum: Double, maximum: Double) { self.init(); self.minimum = minimum; self.maximum = maximum }
  public convenience init(value: Double, minimum: Double, maximum: Double, identifier: String) { self.init(); self.minimum = minimum; self.maximum = maximum }
}
open class PHASEStringMetaParameter: PHASEMetaParameter, @unchecked Sendable {
}
open class PHASEStringMetaParameterDefinition: PHASEMetaParameterDefinition, @unchecked Sendable {
  public convenience init(value: String) { self.init() }
  public convenience init(value: String, identifier: String) { self.init() }
}
open class PHASEMappedMetaParameterDefinition: PHASENumberMetaParameterDefinition, @unchecked Sendable {
  private var _inputMetaParameterDefinition: PHASENumberMetaParameterDefinition?; open var inputMetaParameterDefinition: PHASENumberMetaParameterDefinition { get { if let it = _inputMetaParameterDefinition { return it }; let it: PHASENumberMetaParameterDefinition = PHASENumberMetaParameterDefinition(); _inputMetaParameterDefinition = it; return it } set { _inputMetaParameterDefinition = newValue } }
  private var _envelope: PHASEEnvelope?; open var envelope: PHASEEnvelope { get { if let it = _envelope { return it }; let it: PHASEEnvelope = PHASEEnvelope(); _envelope = it; return it } set { _envelope = newValue } }
  public convenience init(inputMetaParameterDefinition: PHASENumberMetaParameterDefinition, envelope: PHASEEnvelope) { self.init(); self.inputMetaParameterDefinition = inputMetaParameterDefinition; self.envelope = envelope }
  public convenience init(inputMetaParameterDefinition: PHASENumberMetaParameterDefinition, envelope: PHASEEnvelope, identifier: String) { self.init(); self.inputMetaParameterDefinition = inputMetaParameterDefinition; self.envelope = envelope }
}
open class PHASEGroup: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var gain: Double = 0
  open var rate: Double = 0
  open var isMuted: Bool = false
  open var isSoloed: Bool = false
  public convenience init(identifier: String) { self.init(); self.identifier = identifier }
  open func register(engine: PHASEEngine) {  }
  open func unregisterFromEngine() {  }
  open func fadeGain(gain: Double, duration: Double, curveType: PHASECurveType) {  }
  open func fadeRate(rate: Double, duration: Double, curveType: PHASECurveType) {  }
  open func mute() {  }
  open func unmute() {  }
  open func solo() {  }
  open func unsolo() {  }
}
open class PHASEGroupPreset: NSObject, @unchecked Sendable {
  open var settings: [String : PHASEGroupPresetSetting] = [:]
  open var timeToTarget: Double = 0
  open var timeToReset: Double = 0
  public convenience init(engine: PHASEEngine, settings: [String : PHASEGroupPresetSetting], timeToTarget: Double, timeToReset: Double) { self.init(); self.settings = settings; self.timeToTarget = timeToTarget; self.timeToReset = timeToReset }
  open func activate() {  }
  open func activate(timeToTargetOverride: Double) {  }
  open func deactivate() {  }
  open func deactivate(timeToResetOverride: Double) {  }
}
open class PHASEGroupPresetSetting: NSObject, @unchecked Sendable {
  open var gain: Double = 0
  open var gainCurveType: PHASECurveType = .linear
  open var rate: Double = 0
  open var rateCurveType: PHASECurveType = .linear
  public convenience init(gain: Double, rate: Double, gainCurveType: PHASECurveType, rateCurveType: PHASECurveType) { self.init(); self.gain = gain; self.rate = rate; self.gainCurveType = gainCurveType; self.rateCurveType = rateCurveType }
}
open class PHASEDucker: NSObject, @unchecked Sendable {
  open var sourceGroups: Set<PHASEGroup> = []
  open var targetGroups: Set<PHASEGroup> = []
  open var gain: Double = 0
  open var identifier: String = ""
  open var isActive: Bool = false
  open var attackTime: Double = 0
  open var attackCurve: PHASECurveType = .linear
  open var releaseTime: Double = 0
  open var releaseCurve: PHASECurveType = .linear
  public convenience init(engine: PHASEEngine, sourceGroups: Set<PHASEGroup>, targetGroups: Set<PHASEGroup>, gain: Double, attackTime: Double, releaseTime: Double, attackCurve: PHASECurveType, releaseCurve: PHASECurveType) { self.init(); self.sourceGroups = sourceGroups; self.targetGroups = targetGroups; self.gain = gain; self.attackTime = attackTime; self.releaseTime = releaseTime; self.attackCurve = attackCurve; self.releaseCurve = releaseCurve }
  open func activate() {  }
  open func deactivate() {  }
}
public struct PHASEError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASEErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var initializeFailed: PHASEError.Code { .initializeFailed }
  public static var invalidObject: PHASEError.Code { .invalidObject }
}
extension PHASEError { public enum Code: Int, Sendable {
  /// `catch PHASEError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASEError)?.code == code }
  case initializeFailed
  case invalidObject
} }
public struct PHASEAssetError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASEAssetErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var alreadyExists: PHASEAssetError.Code { .alreadyExists }
  public static var badParameters: PHASEAssetError.Code { .badParameters }
  public static var failedToLoad: PHASEAssetError.Code { .failedToLoad }
  public static var generalError: PHASEAssetError.Code { .generalError }
  public static var invalidEngineInstance: PHASEAssetError.Code { .invalidEngineInstance }
  public static var memoryAllocation: PHASEAssetError.Code { .memoryAllocation }
}
extension PHASEAssetError { public enum Code: Int, Sendable {
  /// `catch PHASEAssetError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASEAssetError)?.code == code }
  case alreadyExists
  case badParameters
  case failedToLoad
  case generalError
  case invalidEngineInstance
  case memoryAllocation
} }
public struct PHASESoundEventError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PHASESoundEventErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var apiMisuse: PHASESoundEventError.Code { .apiMisuse }
  public static var badData: PHASESoundEventError.Code { .badData }
  public static var invalidInstance: PHASESoundEventError.Code { .invalidInstance }
  public static var notFound: PHASESoundEventError.Code { .notFound }
  public static var outOfMemory: PHASESoundEventError.Code { .outOfMemory }
  public static var systemNotInitialized: PHASESoundEventError.Code { .systemNotInitialized }
}
extension PHASESoundEventError { public enum Code: Int, Sendable {
  /// `catch PHASESoundEventError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHASESoundEventError)?.code == code }
  case apiMisuse
  case badData
  case invalidInstance
  case notFound
  case outOfMemory
  case systemNotInitialized
} }
open class PHASEPullStreamNode: PHASEStreamNode, @unchecked Sendable {
}
open class PHASEPullStreamNodeDefinition: PHASEGeneratorNodeDefinition, @unchecked Sendable {
  private var _format: AVAudioFormat?; open var format: AVAudioFormat { get { _format ?? _missing() } set { _format = newValue } }
  open var normalize: Bool = false
  public convenience init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat) { self.init(); self.format = format }
  public convenience init(mixerDefinition: PHASEMixerDefinition, format: AVAudioFormat, identifier: String) { self.init(); self.format = format }
}
open class PHASEStreamNode: NSObject, @unchecked Sendable {
  private var _format: AVAudioFormat?; open var format: AVAudioFormat { get { _format ?? _missing() } set { _format = newValue } }
  open var gainMetaParameter: PHASENumberMetaParameter? = nil
  private var _mixer: PHASEMixer?; open var mixer: PHASEMixer { get { if let it = _mixer { return it }; let it: PHASEMixer = PHASEMixer(); _mixer = it; return it } set { _mixer = newValue } }
  open var rateMetaParameter: PHASENumberMetaParameter? = nil
}
public struct PHASEAutomaticHeadTrackingFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let orientation = PHASEAutomaticHeadTrackingFlags(rawValue: 1 << 0)
  public static let position = PHASEAutomaticHeadTrackingFlags(rawValue: 1 << 1)
}
public let PHASEErrorDomain: String = "PHASEErrorDomain"
public let PHASEAssetErrorDomain: String = "PHASEAssetErrorDomain"
public let PHASESoundEventErrorDomain: String = "PHASESoundEventErrorDomain"
