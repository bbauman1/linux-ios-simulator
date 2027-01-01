// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
@_exported import Foundation
import FoundationNetworking
import CoreGraphics
import CoreVideo
import CoreMedia
import CoreAudioTypes
import UniformTypeIdentifiers
import CoreImage
import CoreFoundation
import ImageIO

extension AVAudioSession {
  public var intendedSpatialExperience: any AVAudioSessionSpatialExperience { get { _simKept(self, "intendedSpatialExperience") ?? _missing() } set { _simKeep(self, "intendedSpatialExperience", newValue) } }
  public var isNowPlayingCandidate: Bool { get { _simKept(self, "isNowPlayingCandidate") ?? false } set { _simKeep(self, "isNowPlayingCandidate", newValue) } }
  public static var didBecomeActiveNotification: NSNotification.Name { Notification.Name("AVAudioSessionDidBecomeActiveNotification") }
  public static var didBecomeInactiveNotification: NSNotification.Name { Notification.Name("AVAudioSessionDidBecomeInactiveNotification") }
  public static var resumptionRecommendationNotification: NSNotification.Name { Notification.Name("AVAudioSessionResumptionRecommendationNotification") }
  public static var deactivationContextKey: String { "" }
  public static var resumptionContextKey: String { "" }
  public var renderingMode: AVAudioSession.RenderingMode { get { _simKept(self, "renderingMode") ?? .monoStereo } set { _simKeep(self, "renderingMode", newValue) } }
  public static var renderingModeChangeNotification: NSNotification.Name { Notification.Name("AVAudioSessionRenderingModeChangeNotification") }
  public var supportedOutputChannelLayouts: [AVAudioChannelLayout] { get { _simKept(self, "supportedOutputChannelLayouts") ?? [] } set { _simKeep(self, "supportedOutputChannelLayouts", newValue) } }
  public static var renderingCapabilitiesChangeNotification: NSNotification.Name { Notification.Name("AVAudioSessionRenderingCapabilitiesChangeNotification") }
  public static var spatialPlaybackCapabilitiesChangedNotification: NSNotification.Name { Notification.Name("AVAudioSessionSpatialPlaybackCapabilitiesChangedNotification") }
  public var allowHapticsAndSystemSoundsDuringRecording: Bool { get { _simKept(self, "allowHapticsAndSystemSoundsDuringRecording") ?? false } set { _simKeep(self, "allowHapticsAndSystemSoundsDuringRecording", newValue) } }
  public static var availableInputsChangeNotification: NSNotification.Name { Notification.Name("AVAudioSessionAvailableInputsChangeNotification") }
  public var prefersNoInterruptionsFromSystemAlerts: Bool { get { _simKept(self, "prefersNoInterruptionsFromSystemAlerts") ?? false } set { _simKeep(self, "prefersNoInterruptionsFromSystemAlerts", newValue) } }
  public var prefersInterruptionOnRouteDisconnect: Bool { get { _simKept(self, "prefersInterruptionOnRouteDisconnect") ?? false } set { _simKeep(self, "prefersInterruptionOnRouteDisconnect", newValue) } }
  public var promptStyle: AVAudioSession.PromptStyle { get { _simKept(self, "promptStyle") ?? .none } set { _simKeep(self, "promptStyle", newValue) } }
  public var inputOrientation: AVAudioSession.StereoOrientation { get { _simKept(self, "inputOrientation") ?? .none } set { _simKeep(self, "inputOrientation", newValue) } }
  public var preferredInputOrientation: AVAudioSession.StereoOrientation { get { _simKept(self, "preferredInputOrientation") ?? .none } set { _simKeep(self, "preferredInputOrientation", newValue) } }
  public var isMicrophoneInjectionAvailable: Bool { get { _simKept(self, "isMicrophoneInjectionAvailable") ?? false } set { _simKeep(self, "isMicrophoneInjectionAvailable", newValue) } }
  public var preferredMicrophoneInjectionMode: AVAudioSession.MicrophoneInjectionMode { get { _simKept(self, "preferredMicrophoneInjectionMode") ?? .none } set { _simKeep(self, "preferredMicrophoneInjectionMode", newValue) } }
  public static var microphoneInjectionCapabilitiesChangeNotification: NSNotification.Name { Notification.Name("AVAudioSessionMicrophoneInjectionCapabilitiesChangeNotification") }
  public var isEchoCancelledInputAvailable: Bool { get { _simKept(self, "isEchoCancelledInputAvailable") ?? false } set { _simKeep(self, "isEchoCancelledInputAvailable", newValue) } }
  public var isEchoCancelledInputEnabled: Bool { get { _simKept(self, "isEchoCancelledInputEnabled") ?? false } set { _simKeep(self, "isEchoCancelledInputEnabled", newValue) } }
  public var prefersEchoCancelledInput: Bool { get { _simKept(self, "prefersEchoCancelledInput") ?? false } set { _simKeep(self, "prefersEchoCancelledInput", newValue) } }
  public var isOutputMuted: Bool { get { _simKept(self, "isOutputMuted") ?? false } set { _simKeep(self, "isOutputMuted", newValue) } }
  public static var outputMuteStateChangeNotification: NSNotification.Name { Notification.Name("AVAudioSessionOutputMuteStateChangeNotification") }
  public static var muteStateKey: String { "" }
  public static var userIntentToUnmuteOutputNotification: NSNotification.Name { Notification.Name("AVAudioSessionUserIntentToUnmuteOutputNotification") }
  public var inputGain: Float { get { _simKept(self, "inputGain") ?? 0 } set { _simKeep(self, "inputGain", newValue) } }
  public var isInputGainSettable: Bool { get { _simKept(self, "isInputGainSettable") ?? false } set { _simKeep(self, "isInputGainSettable", newValue) } }
  public var preferredInputNumberOfChannels: Int { get { _simKept(self, "preferredInputNumberOfChannels") ?? 0 } set { _simKeep(self, "preferredInputNumberOfChannels", newValue) } }
  public var maximumInputNumberOfChannels: Int { get { _simKept(self, "maximumInputNumberOfChannels") ?? 0 } set { _simKeep(self, "maximumInputNumberOfChannels", newValue) } }
  public var preferredOutputNumberOfChannels: Int { get { _simKept(self, "preferredOutputNumberOfChannels") ?? 0 } set { _simKeep(self, "preferredOutputNumberOfChannels", newValue) } }
  public var maximumOutputNumberOfChannels: Int { get { _simKept(self, "maximumOutputNumberOfChannels") ?? 0 } set { _simKeep(self, "maximumOutputNumberOfChannels", newValue) } }
  public var supportsMultichannelContent: Bool { get { _simKept(self, "supportsMultichannelContent") ?? false } set { _simKeep(self, "supportsMultichannelContent", newValue) } }
  public var currentHardwareInputNumberOfChannels: Int { get { _simKept(self, "currentHardwareInputNumberOfChannels") ?? 0 } set { _simKeep(self, "currentHardwareInputNumberOfChannels", newValue) } }
  public var currentHardwareOutputNumberOfChannels: Int { get { _simKept(self, "currentHardwareOutputNumberOfChannels") ?? 0 } set { _simKeep(self, "currentHardwareOutputNumberOfChannels", newValue) } }
  public var currentHardwareSampleRate: Double { get { _simKept(self, "currentHardwareSampleRate") ?? 0 } set { _simKeep(self, "currentHardwareSampleRate", newValue) } }
  public var inputIsAvailable: Bool { get { _simKept(self, "inputIsAvailable") ?? false } set { _simKeep(self, "inputIsAvailable", newValue) } }
  public var preferredHardwareSampleRate: Double { get { _simKept(self, "preferredHardwareSampleRate") ?? 0 } set { _simKeep(self, "preferredHardwareSampleRate", newValue) } }
  public var delegate: (any AVAudioSessionDelegate)? { get { _simKept(self, "delegate") ?? nil } set { _simKeep(self, "delegate", newValue, weak: true) } }
  public func setIntendedSpatialExperience(_ a: any AVAudioSessionSpatialExperience) throws { throw _unavailable() }
  public func setIsNowPlayingCandidate(_ a: Bool) throws { throw _unavailable() }
  public func deactivate(options: AVAudioSessionDeactivationOptions = [], completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  public func prepareRouteSelectionForPlayback(completionHandler: @escaping (Bool, AVAudioSession.RouteSelection) -> Void) { completionHandler(false, .none) }
  public func setPrefersNoInterruptionsFromSystemAlerts(_ a: Bool) throws { throw _unavailable() }
  public func setPrefersInterruptionOnRouteDisconnect(_ a: Bool) throws { throw _unavailable() }
  public func setPreferredInputOrientation(_ a: AVAudioSession.StereoOrientation) throws { throw _unavailable() }
  public func setPreferredMicrophoneInjectionMode(_ a: AVAudioSession.MicrophoneInjectionMode) throws { throw _unavailable() }
  public func setPrefersEchoCancelledInput(_ a: Bool) throws { throw _unavailable() }
  public func setOutputMuted(_ a: Bool) throws { throw _unavailable() }
  public func setInputGain(_ a: Float) throws { throw _unavailable() }
  public func setSupportsMultichannelContent(_ a: Bool) throws { throw _unavailable() }
  public func setAggregatedIOPreference(_ a: AVAudioSession.IOType) throws { throw _unavailable() }
  public func setPreferredHardwareSampleRate(_ a: Double) throws { throw _unavailable() }
  @discardableResult public func deactivate(options: AVAudioSessionDeactivationOptions = []) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in deactivate(options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  public func prepareRouteSelectionForPlayback() async -> (Bool, AVAudioSession.RouteSelection) { await withCheckedContinuation { (done: CheckedContinuation<(Bool, AVAudioSession.RouteSelection), Never>) in prepareRouteSelectionForPlayback(completionHandler: { x, y in done.resume(returning: (x, y)) }) } }
}
extension AVAudioSession.Category {
}
extension AVAudioSession.CategoryOptions {
}
extension AVAudioSession.Mode {
}
extension AVAudioSession.RouteSharingPolicy {
  public static var longForm: AVAudioSession.RouteSharingPolicy { .`default` }
}
extension AVAudioSessionPortDescription {
  public var bluetoothMicrophoneExtension: AVAudioSessionPortExtensionBluetoothMicrophone? { get { _simKept(self, "bluetoothMicrophoneExtension") ?? nil } set { _simKeep(self, "bluetoothMicrophoneExtension", newValue) } }
}
extension AVAudioSession.Port {
}
extension AVAudioSession.Location {
}
extension AVAudioApplication {
  public var microphoneInjectionPermission: AVAudioApplication.MicrophoneInjectionPermission { get { _simKept(self, "microphoneInjectionPermission") ?? .serviceDisabled } set { _simKeep(self, "microphoneInjectionPermission", newValue) } }
  public var isInputMuted: Bool { get { _simKept(self, "isInputMuted") ?? false } set { _simKeep(self, "isInputMuted", newValue) } }
  public static var inputMuteStateChangeNotification: NSNotification.Name { Notification.Name("AVAudioApplicationInputMuteStateChangeNotification") }
  public static var muteStateKey: String { "" }
  public static func requestMicrophoneInjectionPermission(completionHandler: @escaping (AVAudioApplication.MicrophoneInjectionPermission) -> Void) { completionHandler(.serviceDisabled) }
  public func setInputMuted(_ a: Bool) throws { throw _unavailable() }
  public func setInputMuteStateChangeHandler(_ a: ((Bool) -> Bool)?) throws { throw _unavailable() }
  public static func requestMicrophoneInjectionPermission() async -> AVAudioApplication.MicrophoneInjectionPermission { await withCheckedContinuation { (done: CheckedContinuation<AVAudioApplication.MicrophoneInjectionPermission, Never>) in requestMicrophoneInjectionPermission(completionHandler: { x in done.resume(returning: x) }) } }
}
extension AVAudioPlayer {
  public var intendedSpatialExperience: any SpatialAudioExperience { get { _simKept(self, "intendedSpatialExperience") ?? _missing() } set { _simKeep(self, "intendedSpatialExperience", newValue) } }
}
extension AVAudioPCMBuffer {
  @discardableResult public func withUnsafeAudioBufferList<R>(_ body: (UnsafePointer<AudioBufferList>) throws -> R) rethrows -> R { try body(audioBufferList) }
}
extension AVAudioConverter {
  public var channelMap: [NSNumber] { get { _simKept(self, "channelMap") ?? [] } set { _simKeep(self, "channelMap", newValue) } }
  public var dither: Bool { get { _simKept(self, "dither") ?? false } set { _simKeep(self, "dither", newValue) } }
  public var magicCookie: Data? { get { _simKept(self, "magicCookie") ?? nil } set { _simKeep(self, "magicCookie", newValue) } }
  public var maximumOutputPacketSize: Int { get { _simKept(self, "maximumOutputPacketSize") ?? 0 } set { _simKeep(self, "maximumOutputPacketSize", newValue) } }
  public var applicableEncodeBitRates: [NSNumber]? { get { _simKept(self, "applicableEncodeBitRates") ?? nil } set { _simKeep(self, "applicableEncodeBitRates", newValue) } }
  public var availableEncodeBitRates: [NSNumber]? { get { _simKept(self, "availableEncodeBitRates") ?? nil } set { _simKeep(self, "availableEncodeBitRates", newValue) } }
  public var availableEncodeChannelLayoutTags: [NSNumber]? { get { _simKept(self, "availableEncodeChannelLayoutTags") ?? nil } set { _simKeep(self, "availableEncodeChannelLayoutTags", newValue) } }
  public var bitRate: Int { get { _simKept(self, "bitRate") ?? 0 } set { _simKeep(self, "bitRate", newValue) } }
  public var bitRateStrategy: String? { get { _simKept(self, "bitRateStrategy") ?? nil } set { _simKeep(self, "bitRateStrategy", newValue) } }
  public var sampleRateConverterAlgorithm: String? { get { _simKept(self, "sampleRateConverterAlgorithm") ?? nil } set { _simKeep(self, "sampleRateConverterAlgorithm", newValue) } }
  public var applicableEncodeSampleRates: [NSNumber]? { get { _simKept(self, "applicableEncodeSampleRates") ?? nil } set { _simKeep(self, "applicableEncodeSampleRates", newValue) } }
  public var availableEncodeSampleRates: [NSNumber]? { get { _simKept(self, "availableEncodeSampleRates") ?? nil } set { _simKeep(self, "availableEncodeSampleRates", newValue) } }
  public var primeInfo: AVAudioConverterPrimeInfo { get { _simKept(self, "primeInfo") ?? AVAudioConverterPrimeInfo() } set { _simKeep(self, "primeInfo", newValue) } }
  public var audioSyncPacketFrequency: Int { get { _simKept(self, "audioSyncPacketFrequency") ?? 0 } set { _simKeep(self, "audioSyncPacketFrequency", newValue) } }
  public var contentSource: AVAudioContentSource { get { _simKept(self, "contentSource") ?? .appleAV_Spatial_Live } set { _simKeep(self, "contentSource", newValue) } }
  public var dynamicRangeControlConfiguration: AVAudioDynamicRangeControlConfiguration { get { _simKept(self, "dynamicRangeControlConfiguration") ?? .none } set { _simKeep(self, "dynamicRangeControlConfiguration", newValue) } }
}
extension AVAudioTime {
  public var audioTimeStamp: AudioTimeStamp {
    var one = AudioTimeStamp(); one.mSampleTime = Double(sampleTime); one.mHostTime = hostTime
    if isSampleTimeValid { one.mFlags.insert(.sampleTimeValid) }; if isHostTimeValid { one.mFlags.insert(.hostTimeValid) }; return one
  }
  /// Fills in the time that is missing, from a moment at which both are known.
  public func extrapolateTime(fromAnchor anchor: AVAudioTime) -> AVAudioTime? {
    guard anchor.isHostTimeValid, anchor.isSampleTimeValid, anchor.sampleRate > 0, isHostTimeValid || isSampleTimeValid else { return nil }; if isHostTimeValid, isSampleTimeValid { return self }
    if isSampleTimeValid { return AVAudioTime(hostTime: UInt64(max(0, Double(anchor.hostTime) + Double(sampleTime - anchor.sampleTime) / anchor.sampleRate * 1e9)), sampleTime: sampleTime, atRate: anchor.sampleRate) }
    return AVAudioTime(hostTime: hostTime, sampleTime: anchor.sampleTime + Int64(((Double(hostTime) - Double(anchor.hostTime)) / 1e9 * anchor.sampleRate).rounded()), atRate: anchor.sampleRate)
  }
}
extension AVAudioEngine {
  public var musicSequence: MusicSequence? { get { _simKept(self, "musicSequence") ?? nil } set { _simKeep(self, "musicSequence", newValue) } }
  public func connectMIDI(_ a: AVAudioNode, to: AVAudioNode, format: AVAudioFormat? = nil, eventListBlock: AUMIDIEventListBlock? = nil) {  }
  public func connectMIDI(_ a: AVAudioNode, to: [AVAudioNode], format: AVAudioFormat? = nil, eventListBlock: AUMIDIEventListBlock? = nil) {  }
  public func disconnectMIDI(_ a: AVAudioNode, from: AVAudioNode) {  }
  public func disconnectMIDI(_ a: AVAudioNode, from: [AVAudioNode]) {  }
  public func disconnectMIDIInput(_ a: AVAudioNode) {  }
  public func disconnectMIDIOutput(_ a: AVAudioNode) {  }
  public func connectMIDI(_ a: AVAudioNode, to: AVAudioNode, format: AVAudioFormat? = nil, block: AUMIDIOutputEventBlock? = nil) {  }
  public func connectMIDI(_ a: AVAudioNode, to: [AVAudioNode], format: AVAudioFormat? = nil, block: AUMIDIOutputEventBlock? = nil) {  }
  public func withMusicSequence<R, E>(_ a: (MusicSequence?) throws(E) -> R) throws(E) -> R { _missing("withMusicSequence") }
}
extension AVAudioInputNode {
  public var voiceProcessingOtherAudioDuckingConfiguration: AVAudioVoiceProcessingOtherAudioDuckingConfiguration { get { _simKept(self, "voiceProcessingOtherAudioDuckingConfiguration") ?? .init() } set { _simKeep(self, "voiceProcessingOtherAudioDuckingConfiguration", newValue) } }
  public func setMutedSpeechActivityEventListener(_ a: ((AVAudioVoiceProcessingSpeechActivityEvent) -> Void)?) -> Bool { a?(.started); return false }
}
extension AVAudioOutputNode {
  public var intendedSpatialExperience: any SpatialAudioExperience { get { _simKept(self, "intendedSpatialExperience") ?? _missing() } set { _simKeep(self, "intendedSpatialExperience", newValue) } }
}
extension AVAudioIONode {
  public func withAudioUnit<R, E>(_ a: (AudioUnit?) throws(E) -> R) throws(E) -> R { _missing("withAudioUnit") }
}
extension AVAudioNode {
  public func withAUAudioUnit<R, E>(_ a: (AUAudioUnit) throws(E) -> R) throws(E) -> R { _missing("withAUAudioUnit") }
}
extension AVAudioPlayerNode {
  public func playAudio() throws { throw _unavailable() }
  public func playAudio(at: AVAudioTime? = nil) throws { throw _unavailable() }
}
extension AVAudioUnit {
  public func withAudioUnit<R, E>(_ a: (AudioUnit) throws(E) -> R) throws(E) -> R { _missing("withAudioUnit") }
}
extension AVAudioUnitComponent {
  public var availableArchitectures: [NSNumber] { get { _simKept(self, "availableArchitectures") ?? [] } set { _simKeep(self, "availableArchitectures", newValue) } }
  public var configurationDictionary: [String : Any] { get { _simKept(self, "configurationDictionary") ?? [:] } set { _simKeep(self, "configurationDictionary", newValue) } }
  public var hasCustomView: Bool { get { _simKept(self, "hasCustomView") ?? false } set { _simKeep(self, "hasCustomView", newValue) } }
  public var passesAUVal: Bool { get { _simKept(self, "passesAUVal") ?? false } set { _simKeep(self, "passesAUVal", newValue) } }
  public var componentURL: URL? { get { _simKept(self, "componentURL") ?? nil } set { _simKeep(self, "componentURL", newValue) } }
  public var iconURL: URL? { get { _simKept(self, "iconURL") ?? nil } set { _simKeep(self, "iconURL", newValue) } }
  public var icon: UIImage? { get { _simKept(self, "icon") ?? nil } set { _simKeep(self, "icon", newValue) } }
  public func supportsNumberInputChannels(_ a: Int, outputChannels: Int) -> Bool { false }
}
extension AVAudioUnitComponentManager {
  public static var registrationsChangedNotification: NSNotification.Name { Notification.Name("AVAudioUnitComponentManagerRegistrationsChangedNotification") }
}
extension AVAudioUnitMIDIInstrument {
  public func sendMIDISysExEvent(_ a: Data) {  }
  public func send(_ a: UnsafePointer<MIDIEventList>) {  }
}
extension AVAudioEnvironmentNode {
}
extension AVSpeechSynthesisVoice {
  public var voiceTraits: AVSpeechSynthesisVoice.Traits { get { _simKept(self, "voiceTraits") ?? [] } set { _simKeep(self, "voiceTraits", newValue) } }
  public var audioFileSettings: [String : Any] { get { _simKept(self, "audioFileSettings") ?? [:] } set { _simKeep(self, "audioFileSettings", newValue) } }
}
extension AVSpeechSynthesizer {
  public var outputChannels: [AVAudioSessionChannelDescription]? { get { _simKept(self, "outputChannels") ?? nil } set { _simKeep(self, "outputChannels", newValue) } }
  public static var personalVoiceAuthorizationStatus: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus { .notDetermined }
  public static var availableVoicesDidChangeNotification: NSNotification.Name { Notification.Name("AVSpeechSynthesizerAvailableVoicesDidChangeNotification") }
  public static func requestPersonalVoiceAuthorization(completionHandler: @escaping (AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus) -> Void) { completionHandler(.notDetermined) }
  public static func requestPersonalVoiceAuthorization() async -> AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus { await withCheckedContinuation { (done: CheckedContinuation<AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus, Never>) in requestPersonalVoiceAuthorization(completionHandler: { x in done.resume(returning: x) }) } }
}
