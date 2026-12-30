// Names of AVFAudio that the other files here lack, from Apple's public documentation. Functions do nothing yet, and say so once.
@_exported import Foundation
import FoundationNetworking
import CoreGraphics
import CoreVideo
import CoreMedia
import CoreAudioTypes
import UniformTypeIdentifiers
import simd
import CoreImage
import CoreFoundation
import ImageIO


extension AVAudioSession {
  public func activate(options: AVAudioSessionActivationOptions, completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  public func setActive(_ a: Bool, withFlags: Int) throws { throw _unavailable() }
  public func requestRecordPermission(_ a: @escaping (Bool) -> Void) { _idle(); return a(false) }
  @discardableResult public func activate(options: AVAudioSessionActivationOptions) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in activate(options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
public protocol AVAudioSessionSpatialExperience {
  static func fixed(soundStageSize: AVAudioSession.SoundStageSize) -> Self
  static func headTracked(soundStageSize: AVAudioSession.SoundStageSize, anchoringStrategy: AVAudioSession.AnchoringStrategy) -> Self
  static var bypassed: AVAudioSession.BypassedSpatialExperience { get }
}
extension AVAudioSession { public struct FixedSpatialExperience: @unchecked Sendable {
  public var soundStageSize: AVAudioSession.SoundStageSize = .automatic
  init() {}
} }
extension AVAudioSession { public struct HeadTrackedSpatialExperience: @unchecked Sendable {
  public var anchoringStrategy: AVAudioSession.AnchoringStrategy = .automatic
  public var soundStageSize: AVAudioSession.SoundStageSize = .automatic
  init() {}
} }
extension AVAudioSession { public struct BypassedSpatialExperience: @unchecked Sendable {
  init() {}
} }
extension AVAudioSession { public enum SoundStageSize: Int, Sendable {
  case automatic
  case small
  case medium
  case large
} }
extension AVAudioSession { public enum AnchoringStrategy: Sendable {
  case automatic
  case front
  case scene(identifier: String)
} }
extension AVAudioSession.SetActiveOptions {
}
public struct AVAudioSessionActivationOptions: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
}
public struct AVAudioSessionDeactivationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let notifyOthersOnDeactivation = AVAudioSessionDeactivationOptions(rawValue: 1 << 0)
}
extension AVAudioSession { public struct DidBecomeActiveMessage: @unchecked Sendable {
  init() {}
} }
extension AVAudioSession { public struct DidBecomeInactiveMessage: @unchecked Sendable {
  public var deactivationResult: AVAudioSession.DeactivationResult = .appDeactivated
  init() {}
} }
extension AVAudioSession { public struct ResumptionRecommendationMessage: @unchecked Sendable {
  public var recommendation: AVAudioSession.ResumptionRecommendation = .shouldResume
  init() {}
} }
extension AVAudioSession { public enum DeactivationResult: Sendable {
  case appDeactivated
  case systemInterruption(AVAudioSession.InterruptionContext)
} }
extension AVAudioSession { open class DeactivationContext: NSObject, @unchecked Sendable {
  open var source: AVAudioSession.DeactivationSource = .app
  open var interruptionContext: AVAudioSession.InterruptionContext? = nil
} }
extension AVAudioSession { public enum DeactivationSource: Int, Sendable {
  case app
  case system
} }
extension AVAudioSession { open class InterruptionContext: NSObject, @unchecked Sendable {
  open var reason: AVAudioSession.InterruptionReason = .`default`
} }
extension AVAudioSession { open class ResumptionContext: NSObject, @unchecked Sendable {
  open var recommendation: AVAudioSession.ResumptionRecommendation = .shouldResume
} }
extension AVAudioSession { public enum ResumptionRecommendation: Int, Sendable {
  case shouldResume
  case shouldNotResume
} }
extension AVAudioSession.Category {
}
extension AVAudioSession.CategoryOptions {
}
extension AVAudioSession.Mode {
}
extension AVAudioSession { public enum RenderingMode: Int, Sendable {
  case monoStereo
  case surround
  case spatialAudio
  case dolbyAudio
  case dolbyAtmos
  case notApplicable
} }
extension AVAudioSessionPortDescription {
}
extension AVAudioSession.Port {
}
open class AVAudioSessionPortExtensionBluetoothMicrophone: NSObject, @unchecked Sendable {
  private var _farFieldCapture: AVAudioSessionCapability?; open var farFieldCapture: AVAudioSessionCapability { get { if let it = _farFieldCapture { return it }; let it: AVAudioSessionCapability = AVAudioSessionCapability(); _farFieldCapture = it; return it } set { _farFieldCapture = newValue } }
  private var _highQualityRecording: AVAudioSessionCapability?; open var highQualityRecording: AVAudioSessionCapability { get { if let it = _highQualityRecording { return it }; let it: AVAudioSessionCapability = AVAudioSessionCapability(); _highQualityRecording = it; return it } set { _highQualityRecording = newValue } }
}
open class AVAudioSessionCapability: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var isSupported: Bool = false
}
extension AVAudioSessionDataSourceDescription {
}
extension AVAudioSession.Location {
}
extension AVAudioSession.Orientation {
}
extension AVAudioSession.PolarPattern {
}
extension AVAudioSession { public enum RouteSelection: Int, Sendable {
  case none
  case local
  case external
} }
extension AVAudioSession.InterruptionOptions {
}
extension AVAudioSession { public enum InterruptionReason: UInt, Sendable {
  case `default`
  case builtInMicMuted
  case routeDisconnected
  case sceneWasBackgrounded
  case appWasSuspended
} }
extension AVAudioSession { public enum PromptStyle: UInt, Sendable {
  case none
  case short
  case normal
} }
extension AVAudioSession { public enum StereoOrientation: Int, Sendable {
  case none
  case portrait
  case portraitUpsideDown
  case landscapeRight
  case landscapeLeft
} }
extension AVAudioSession { public enum MicrophoneInjectionMode: Int, Sendable {
  case none
  case spokenAudio
} }
extension AVAudioSession { public enum IOType: UInt, Sendable {
  case notSpecified
  case aggregated
} }
public protocol AVAudioSessionDelegate: NSObjectProtocol {
  func beginInterruption()
  func endInterruption()
  func endInterruption(withFlags: Int)
  func inputIsAvailableChanged(_ a: Bool)
}
extension AVAudioSessionDelegate {
  public func beginInterruption() {  }
  public func endInterruption() {  }
  public func endInterruption(withFlags: Int) {  }
  public func inputIsAvailableChanged(_ a: Bool) {  }
}
extension AVAudioApplication {
  public static func requestRecordPermission(completionHandler: @escaping (Bool) -> Void) { _idle(); return completionHandler(false) }
}
extension AVAudioApplication { public enum MicrophoneInjectionPermission: Int, Sendable {
  case serviceDisabled
  case undetermined
  case granted
  case denied
} }
open class AVAudioRoutingArbiter: NSObject, @unchecked Sendable {
  public static let shared: AVAudioRoutingArbiter = AVAudioRoutingArbiter()
  open func begin(category: AVAudioRoutingArbiter.Category, completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  open func leave() { _idle() }
  @discardableResult open func begin(category: AVAudioRoutingArbiter.Category) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in begin(category: category, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension AVAudioRoutingArbiter { public enum Category: Int, Sendable {
  case playback
  case playAndRecord
  case playAndRecordVoice
} }
extension AVAudioPlayer {
}
extension AVAudioPlayerDelegate {
  public func audioPlayerBeginInterruption(_ a: AVAudioPlayer) {  }
  public func audioPlayerEndInterruption(_ a: AVAudioPlayer) {  }
  public func audioPlayerEndInterruption(_ a: AVAudioPlayer, withOptions: Int) {  }
  public func audioPlayerEndInterruption(_ a: AVAudioPlayer, withFlags: Int) {  }
}
extension AVAudioRecorder {
}
extension AVAudioRecorderDelegate {
  public func audioRecorderBeginInterruption(_ a: AVAudioRecorder) {  }
  public func audioRecorderEndInterruption(_ a: AVAudioRecorder) {  }
  public func audioRecorderEndInterruption(_ a: AVAudioRecorder, withOptions: Int) {  }
  public func audioRecorderEndInterruption(_ a: AVAudioRecorder, withFlags: Int) {  }
}
extension AVMIDIPlayer {
}
extension AVAudioFile {
}
extension AVAudioPCMBuffer {
}
open class AVAudioCompressedBuffer: NSObject, @unchecked Sendable {
  open var byteCapacity: UInt32 = 0
  open var byteLength: UInt32 = 0
  private var _data: UnsafeMutableRawPointer?; open var data: UnsafeMutableRawPointer { get { _data ?? _missing() } set { _data = newValue } }
  open var maximumPacketSize: Int = 0
  private var _packetCapacity: AVAudioPacketCount?; open var packetCapacity: AVAudioPacketCount { get { _packetCapacity ?? _missing() } set { _packetCapacity = newValue } }
  private var _packetCount: AVAudioPacketCount?; open var packetCount: AVAudioPacketCount { get { _packetCount ?? _missing() } set { _packetCount = newValue } }
  open var packetDescriptions: UnsafeMutablePointer<AudioStreamPacketDescription>? = nil
  open var packetDependencies: [AudioStreamPacketDependencyDescription]? = nil
  public convenience init(format: AVAudioFormat, packetCapacity: AVAudioPacketCount) { self.init(); self.packetCapacity = packetCapacity }
  public convenience init(format: AVAudioFormat, packetCapacity: AVAudioPacketCount, maximumPacketSize: Int) { self.init(); self.packetCapacity = packetCapacity; self.maximumPacketSize = maximumPacketSize }
  public convenience init(copying: AVAudioCompressedBuffer) { self.init() }
}
extension AVAudioFormat {
}
extension AVAudioChannelLayout {
}
extension AVAudioConverter {
}
public struct AVAudioConverterPrimeInfo: @unchecked Sendable {
  private var _leadingFrames: AVAudioFrameCount?; public var leadingFrames: AVAudioFrameCount { get { _leadingFrames ?? _missing() } set { _leadingFrames = newValue } }
  private var _trailingFrames: AVAudioFrameCount?; public var trailingFrames: AVAudioFrameCount { get { _trailingFrames ?? _missing() } set { _trailingFrames = newValue } }
  public init() {  }
  public init(leadingFrames: AVAudioFrameCount, trailingFrames: AVAudioFrameCount) { self.leadingFrames = leadingFrames; self.trailingFrames = trailingFrames }
}
public enum AVAudioContentSource: Int, Sendable {
  case appleAV_Spatial_Live
  case appleAV_Spatial_Offline
  case appleAV_Traditional_Live
  case appleAV_Traditional_Offline
  case av_Spatial_Live
  case av_Spatial_Offline
  case av_Traditional_Live
  case av_Traditional_Offline
  case appleCapture_Spatial_Enhanced
  case appleCapture_Spatial
  case appleCapture_Traditional
  case capture_Spatial_Enhanced
  case capture_Spatial
  case capture_Traditional
  case appleMusic_Spatial
  case appleMusic_Traditional
  case music_Spatial
  case music_Traditional
  case applePassthrough
  case passthrough
  case reserved
  case unspecified
  case alarm_Spatial
  case alarm_Traditional
  case feedbackSound_Spatial
  case feedbackSound_Traditional
  case otherSystemSound_Spatial
  case otherSystemSound_Traditional
  case podcast_Audiobook_Spatial
  case podcast_Audiobook_Traditional
  case ringtone_Spatial
  case ringtone_Traditional
  case spokenResponse_Spatial
  case spokenResponse_Traditional
}
public enum AVAudioDynamicRangeControlConfiguration: Int, Sendable {
  case capture
  case movie
  case music
  case none
  case speech
}
extension AVAudioTime {
}
extension AVAudioEngine {
  public func connectNode(_ a: AVAudioNode, to: [AVAudioConnectionPoint], fromBus: AVAudioNodeBus, format: AVAudioFormat? = nil) throws { throw _unavailable() }
}
public enum AVAudioEngineManualRenderingError: OSStatus, Swift.Error, Sendable {
  case initialized
  case invalidMode
  case notRunning
}
extension AVAudioConnectionPoint {
}
extension AVAudioInputNode {
}
public struct AVAudioVoiceProcessingOtherAudioDuckingConfiguration: @unchecked Sendable {
  private var _enableAdvancedDucking: ObjCBool?; public var enableAdvancedDucking: ObjCBool { get { _enableAdvancedDucking ?? _missing() } set { _enableAdvancedDucking = newValue } }
  public var duckingLevel: AVAudioVoiceProcessingOtherAudioDuckingConfiguration.Level = .`default`
  public init() {  }
  public init(enableAdvancedDucking: ObjCBool, duckingLevel: AVAudioVoiceProcessingOtherAudioDuckingConfiguration.Level) { self.enableAdvancedDucking = enableAdvancedDucking; self.duckingLevel = duckingLevel }
}
extension AVAudioVoiceProcessingOtherAudioDuckingConfiguration { public enum Level: Int, Sendable {
  case `default`
  case max
  case mid
  case min
} }
public enum AVAudioVoiceProcessingSpeechActivityEvent: Int, Sendable {
  case started
  case ended
}
extension AVAudioIONode {
}
extension AVAudioNode {
}
extension AVAudioPlayerNode {
  public func scheduleBuffer(_ a: AVAudioPCMBuffer) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in scheduleBuffer(a, completionHandler: { _idle(); return done.resume(returning: ()) }) } }
}
extension AVAudioPlayerNodeBufferOptions {
}
extension AVAudioSequencer {
}
extension AVMusicTrack {
}
extension AVMusicUserEvent {
}
extension AVParameterEvent {
}
extension AVAUPresetEvent {
}
extension AVExtendedTempoEvent {
}
extension AVExtendedNoteOnEvent {
}
extension AVMIDINoteEvent {
}
extension AVMIDIMetaEvent {
}
extension AVMIDISysexEvent {
}
extension AVMIDIChannelPressureEvent {
}
extension AVMIDIProgramChangeEvent {
}
extension AVMIDIPolyPressureEvent {
}
extension AVMIDIPitchBendEvent {
}
extension AVMIDIControlChangeEvent {
}
extension AVMusicSequenceLoadOptions {
}
extension AVAudioSequencer.InfoDictionaryKey {
}
extension AVAudioUnitSampler {
}
extension AVAudioMixing {
  public var volume: Float { 0 }
}
extension AVAudioStereoMixing {
  public var pan: Float { 0 }
}
extension AVAudioUnit {
}
extension AVAudioUnitComponent {
}
extension AVAudioUnitComponent { public struct TagsDidChangeMessage: @unchecked Sendable {
  init() {}
} }
extension AVAudioUnitComponentManager {
  public static func shared() -> Self { _missing("shared") }
}
extension AVAudioUnitComponentManager { public struct RegistrationsChangedMessage: @unchecked Sendable {
  init() {}
} }
extension AVAudioUnitEQ {
}
extension AVAudioUnitDistortion {
}
extension AVAudioUnitReverb {
}
extension AVAudioUnitEffect {
}
extension AVAudioUnitTimeEffect {
}
extension AVAudioUnitGenerator {
}
extension AVAudioUnitMIDIInstrument {
}
extension AVAudioSourceNode {
}
extension AVAudioSinkNode {
}
extension AVAudioEnvironmentReverbParameters {
}
extension AVAudio3DMixing {
}
extension AVAudio3DPoint {
}
extension AVAudio3DVectorOrientation {
}
extension AVAudio3DAngularOrientation {
}
extension AVSpeechUtterance {
}
extension AVSpeechSynthesisVoice {
}
extension AVSpeechSynthesisVoice { public struct Traits: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let isNoveltyVoice = Traits(rawValue: 1 << 0)
  public static let isPersonalVoice = Traits(rawValue: 1 << 1)
} }
extension AVSpeechSynthesizer {
}
extension AVSpeechSynthesizerDelegate {
  public func speechSynthesizer(_ a: AVSpeechSynthesizer, willSpeak: AVSpeechSynthesisMarker, utterance: AVSpeechUtterance) {  }
}
open class AVSpeechSynthesisMarker: NSObject, @unchecked Sendable {
  open var mark: AVSpeechSynthesisMarker.Mark = .word
  open var bookmarkName: String = ""
  open var phoneme: String = ""
  open var textRange: NSRange = NSRange()
  open var byteSampleOffset: Int = 0
  public convenience init(markerType: AVSpeechSynthesisMarker.Mark, forTextRange: NSRange, atByteSampleOffset: Int) { self.init() }
  public convenience init(wordRange: NSRange, atByteSampleOffset: Int) { self.init() }
  public convenience init(sentenceRange: NSRange, atByteSampleOffset: Int) { self.init() }
  public convenience init(paragraphRange: NSRange, atByteSampleOffset: Int) { self.init() }
  public convenience init(phonemeString: String, atByteSampleOffset: Int) { self.init() }
  public convenience init(bookmarkName: String, atByteSampleOffset: Int) { self.init(); self.bookmarkName = bookmarkName }
}
extension AVSpeechSynthesisMarker { public enum Mark: Int, Sendable {
  case word
  case sentence
  case paragraph
  case phoneme
  case bookmark
} }
extension AVSpeechSynthesizer { public enum PersonalVoiceAuthorizationStatus: UInt, Sendable {
  case authorized
  case denied
  case notDetermined
  case unsupported
} }
open class AVSpeechSynthesisProviderAudioUnit: NSObject, @unchecked Sendable {
  open var speechVoices: [AVSpeechSynthesisProviderVoice] = []
  open func synthesizeSpeechRequest(_ a: AVSpeechSynthesisProviderRequest) { _idle() }
  open func cancelSpeechRequest() { _idle() }
}
open class AVSpeechSynthesisProviderRequest: NSObject, @unchecked Sendable {
  open var ssmlRepresentation: String = ""
  private var _voice: AVSpeechSynthesisProviderVoice?; open var voice: AVSpeechSynthesisProviderVoice { get { if let it = _voice { return it }; let it: AVSpeechSynthesisProviderVoice = AVSpeechSynthesisProviderVoice(); _voice = it; return it } set { _voice = newValue } }
  public convenience init(ssmlRepresentation: String, voice: AVSpeechSynthesisProviderVoice) { self.init(); self.ssmlRepresentation = ssmlRepresentation; self.voice = voice }
  public convenience init(SSMLRepresentation: String, voice: AVSpeechSynthesisProviderVoice) { self.init(); self.voice = voice }
}
open class AVSpeechSynthesisProviderVoice: NSObject, @unchecked Sendable {
  open var age: Int = 0
  open var gender: AVSpeechSynthesisVoiceGender = .unspecified
  open var identifier: String = ""
  open var name: String = ""
  open var primaryLanguages: [String] = []
  open var supportedLanguages: [String] = []
  open var version: String = ""
  open var voiceSize: Int64 = 0
  public convenience init(name: String, identifier: String, primaryLanguages: [String], supportedLanguages: [String]) { self.init(); self.name = name; self.identifier = identifier; self.primaryLanguages = primaryLanguages; self.supportedLanguages = supportedLanguages }
  public static func updateSpeechVoices() { _idle() }
}
public let AVAudioSessionSetActiveFlags_NotifyOthersOnDeactivation: Int = 0
public let AVAudioSessionRenderingModeNewRenderingModeKey: String = "AVAudioSessionRenderingModeNewRenderingModeKey"
public let AVAudioSessionSpatialAudioEnabledKey: String = "AVAudioSessionSpatialAudioEnabledKey"
public let AVAudioSessionInterruptionWasSuspendedKey: String = "AVAudioSessionInterruptionWasSuspendedKey"
public let AVAudioSessionMicrophoneInjectionIsAvailableKey: String = "AVAudioSessionMicrophoneInjectionIsAvailableKey"
public let AVAudioSessionInterruptionFlags_ShouldResume: Int = 0
public let AVAudioFileTypeKey: String = "AVAudioFileTypeKey"
public let AVSampleRateConverterAlgorithm_Normal: String = "AVSampleRateConverterAlgorithm_Normal"
public let AVSampleRateConverterAlgorithm_MinimumPhase: String = "AVSampleRateConverterAlgorithm_MinimumPhase"
public let AVSampleRateConverterAlgorithm_Mastering: String = "AVSampleRateConverterAlgorithm_Mastering"
public let AVEncoderASPFrequencyKey: String = "AVEncoderASPFrequencyKey"
public let AVEncoderContentSourceKey: String = "AVEncoderContentSourceKey"
public let AVEncoderDynamicRangeControlConfigurationKey: String = "AVEncoderDynamicRangeControlConfigurationKey"
public let AVSpeechSynthesisIPANotationAttribute: String = "AVSpeechSynthesisIPANotationAttribute"
public let AVSpeechSynthesisVoiceIdentifierAlex: String = "AVSpeechSynthesisVoiceIdentifierAlex"
public let AVAUDIOENGINE_HAVE_AUAUDIOUNIT: Int32 = 0
public let AVAUDIOENGINE_HAVE_MUSICPLAYER: Int32 = 0
public let AVAUDIOFORMAT_HAVE_CMFORMATDESCRIPTION: Int32 = 0
public let AVAUDIOIONODE_HAVE_AUDIOUNIT: Int32 = 0
public let AVAUDIONODE_HAVE_AUAUDIOUNIT: Int32 = 0
public let AVAUDIOUNITCOMPONENT_HAVE_AUDIOCOMPONENT: Int32 = 0
public let AVAUDIOUNIT_HAVE_AUDIOUNIT: Int32 = 0
