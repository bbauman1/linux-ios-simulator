// Names of AudioToolbox that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreAudioTypes
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AudioToolbox: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("AudioToolbox: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AUAudioUnit: NSObject, @unchecked Sendable {
  private var _inputBusses: AUAudioUnitBusArray?; open var inputBusses: AUAudioUnitBusArray { get { if let it = _inputBusses { return it }; let it: AUAudioUnitBusArray = AUAudioUnitBusArray(); _inputBusses = it; return it } set { _inputBusses = newValue } }
  private var _outputBusses: AUAudioUnitBusArray?; open var outputBusses: AUAudioUnitBusArray { get { if let it = _outputBusses { return it }; let it: AUAudioUnitBusArray = AUAudioUnitBusArray(); _outputBusses = it; return it } set { _outputBusses = newValue } }
  open var midiOutputBufferSizeHint: Int = 0
  open var parameterTree: AUParameterTree? = nil
  open var allParameterValues: Bool = false
  open var contextName: String? = nil
  open var supportsMPE: Bool = false
  open var isMusicDeviceOrEffect: Bool = false
  open var virtualMIDICableCount: Int = 0
  open var midiOutputNames: [String] = []
  open var fullState: [String : Any]? = nil
  open var fullStateForDocument: [String : Any]? = nil
  open var factoryPresets: [AUAudioUnitPreset]? = nil
  open var currentPreset: AUAudioUnitPreset? = nil
  open var supportsUserPresets: Bool = false
  open var userPresets: [AUAudioUnitPreset] = []
  open var renderResourcesAllocated: Bool = false
  open var latency: TimeInterval = 0
  open var tailTime: TimeInterval = 0
  open var renderQuality: Int = 0
  open var shouldBypassEffect: Bool = false
  open var canProcessInPlace: Bool = false
  open var isRenderingOffline: Bool = false
  private var _componentDescription: AudioComponentDescription?; open var componentDescription: AudioComponentDescription { get { if let it = _componentDescription { return it }; let it: AudioComponentDescription = AudioComponentDescription(); _componentDescription = it; return it } set { _componentDescription = newValue } }
  open var componentName: String? = nil
  open var componentVersion: UInt32 = 0
  open var audioUnitName: String? = nil
  open var audioUnitShortName: String? = nil
  open var manufacturerName: String? = nil
  open var channelCapabilities: [NSNumber]? = nil
  open var channelMap: [NSNumber]? = nil
  open var canPerformInput: Bool = false
  open var canPerformOutput: Bool = false
  open var isInputEnabled: Bool = false
  open var isOutputEnabled: Bool = false
  open var deviceInputLatency: TimeInterval = 0
  open var deviceOutputLatency: TimeInterval = 0
  open var providesUserInterface: Bool = false
  open var isRunning: Bool = false
  open var isLoadedInProcess: Bool = false
  open var migrateFromPlugin: [Any] = []
  private var _intendedSpatialExperience: (any SpatialAudioExperience)?; open var intendedSpatialExperience: any SpatialAudioExperience { get { _intendedSpatialExperience ?? _missing() } set { _intendedSpatialExperience = newValue } }
  public convenience init(componentDescription: AudioComponentDescription) throws { self.init(); self.componentDescription = componentDescription }
  public convenience init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws { self.init(); self.componentDescription = componentDescription }
  public static func instantiate(with: AudioComponentDescription, options: AudioComponentInstantiationOptions = [], completionHandler: @escaping (AUAudioUnit?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func registerSubclass(_ a: AnyClass, as b: AudioComponentDescription, name: String, version: UInt32) { _idle() }
  open func setRenderResourcesAllocated(_ a: Bool) { _idle() }
  open func parametersForOverview(withCount: Int) -> [NSNumber] { _idle(); return [] }
  open func saveUserPreset(_ a: AUAudioUnitPreset) throws { throw _unavailable() }
  open func deleteUserPreset(_ a: AUAudioUnitPreset) throws { throw _unavailable() }
  open func presetState(for a: AUAudioUnitPreset) throws -> [String : Any] { throw _unavailable() }
  open func allocateRenderResources() throws { throw _unavailable() }
  open func deallocateRenderResources() { _idle() }
  open func reset() { _idle() }
  open func removeRenderObserver(_ a: Int) { _idle() }
  open func messageChannel(for a: String) -> any AUMessageChannel { _missing("messageChannel") }
  open func startHardware() throws { throw _unavailable() }
  open func stopHardware() { _idle() }
  public static func instantiate(with: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) async throws -> AUAudioUnit { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AUAudioUnit, any Error>) in instantiate(with: with, options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public protocol AUMessageChannel {
  func callAudioUnit(_ a: [AnyHashable : Any]) -> [AnyHashable : Any]
}
extension AUMessageChannel {
  public func callAudioUnit(_ a: [AnyHashable : Any]) -> [AnyHashable : Any] { [:] }
}
public enum AUAudioUnitBusType: Int, Sendable {
  case input
  case output
}
public struct AUHostTransportStateFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let changed = AUHostTransportStateFlags(rawValue: 1 << 0)
  public static let cycling = AUHostTransportStateFlags(rawValue: 1 << 1)
  public static let moving = AUHostTransportStateFlags(rawValue: 1 << 2)
  public static let recording = AUHostTransportStateFlags(rawValue: 1 << 3)
}
public enum AURenderEventType: UInt8, Sendable {
  case MIDI
  case midiSysEx
  case parameter
  case parameterRamp
  case midiEventList
}
open class AUAudioUnitBus: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var name: String? = nil
  open var index: Int = 0
  open var busType: AUAudioUnitBusType = .input
  private var _ownerAudioUnit: AUAudioUnit?; open var ownerAudioUnit: AUAudioUnit { get { if let it = _ownerAudioUnit { return it }; let it: AUAudioUnit = AUAudioUnit(); _ownerAudioUnit = it; return it } set { _ownerAudioUnit = newValue } }
  open var supportedChannelLayoutTags: [NSNumber]? = nil
  open var contextPresentationLatency: TimeInterval = 0
  open var shouldAllocateBuffer: Bool = false
  open var supportedChannelCounts: [NSNumber]? = nil
}
open class AUAudioUnitBusArray: NSObject, @unchecked Sendable {
  open var count: Int = 0
  open var isCountChangeable: Bool = false
  private var _ownerAudioUnit: AUAudioUnit?; open var ownerAudioUnit: AUAudioUnit { get { if let it = _ownerAudioUnit { return it }; let it: AUAudioUnit = AUAudioUnit(); _ownerAudioUnit = it; return it } set { _ownerAudioUnit = newValue } }
  open var busType: AUAudioUnitBusType = .input
  public convenience init(audioUnit: AUAudioUnit, busType: AUAudioUnitBusType) { self.init(); self.busType = busType }
  public convenience init(audioUnit: AUAudioUnit, busType: AUAudioUnitBusType, busses: [AUAudioUnitBus]) { self.init(); self.busType = busType }
  open func setBusCount(_ a: Int) throws { throw _unavailable() }
  open func removeObserver(fromAllBusses: NSObject, forKeyPath: String, context: UnsafeMutableRawPointer? = nil) { _idle() }
  open func replaceBusses(_ a: [AUAudioUnitBus]) { _idle() }
}
open class AUAudioUnitPreset: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var number: Int = 0
}
open class AUAudioUnitV2Bridge: NSObject, @unchecked Sendable {
}
open class AUHeadTrackingBinauralRenderer: NSObject, @unchecked Sendable {
  open var deviceUID: String? = nil
  open var isDisabled: Bool = false
  open var isHeadTracking: Bool = false
}
public protocol AUAudioUnitFactory {
  func createAudioUnit(with: AudioComponentDescription) throws -> AUAudioUnit
}
extension AUAudioUnitFactory {
  public func createAudioUnit(with: AudioComponentDescription) throws -> AUAudioUnit { throw _unavailable() }
}
open class AUParameter: NSObject, @unchecked Sendable {
  open var unit: AudioUnitParameterUnit = .absoluteCents
  open var unitName: String? = nil
  open var flags: AudioUnitParameterOptions = []
  open var valueStrings: [String]? = nil
  open var dependentParameters: [NSNumber]? = nil
}
open class AUParameterGroup: NSObject, @unchecked Sendable {
  open var allParameters: [AUParameter] = []
  open var children: [AUParameterNode] = []
}
open class AUParameterNode: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var keyPath: String = ""
  open var displayName: String = ""
  open func displayName(withLength: Int) -> String { _idle(); return "" }
}
open class AUParameterTree: NSObject, @unchecked Sendable {
  public static func createGroup(withIdentifier: String, name: String, children: [AUParameterNode]) -> AUParameterGroup { _idle(); return AUParameterGroup() }
  public static func createGroupTemplate(_ a: [AUParameterNode]) -> AUParameterGroup { _idle(); return AUParameterGroup() }
  public static func createTree(withChildren: [AUParameterNode]) -> AUParameterTree { _idle(); return AUParameterTree() }
}
extension AudioComponentInstantiationOptions {
}
extension AudioComponentDescription {
}
extension AudioComponentFlags {
}
public struct AudioComponentPlugInInterface: @unchecked Sendable {
  private var _Close: ((UnsafeMutableRawPointer) -> OSStatus)?; public var Close: (UnsafeMutableRawPointer) -> OSStatus { get { _Close ?? _missing() } set { _Close = newValue } }
  public var reserved: UnsafeMutableRawPointer? = nil
  init() {}
}
public enum AudioComponentValidationResult: UInt32, Sendable {
  case failed
  case passed
  case timedOut
  case unauthorizedError_Init
  case unauthorizedError_Open
  case unknown
}
extension AudioUnitRenderActionFlags {
}
public struct AudioUnitCocoaViewInfo: @unchecked Sendable {
  private var _mCocoaAUViewBundleLocation: Unmanaged<CFURL>?; public var mCocoaAUViewBundleLocation: Unmanaged<CFURL> { get { _mCocoaAUViewBundleLocation ?? _missing() } set { _mCocoaAUViewBundleLocation = newValue } }
  private var _mCocoaAUViewClass: Unmanaged<CFString>?; public var mCocoaAUViewClass: Unmanaged<CFString> { get { _mCocoaAUViewClass ?? _missing() } set { _mCocoaAUViewClass = newValue } }
  public init(mCocoaAUViewBundleLocation: Unmanaged<CFURL>, mCocoaAUViewClass: Unmanaged<CFString>) { self.mCocoaAUViewBundleLocation = mCocoaAUViewBundleLocation; self.mCocoaAUViewClass = mCocoaAUViewClass }
  init() {}
}
public struct ScheduledAudioSlice: @unchecked Sendable {
  private var _mBufferList: UnsafeMutablePointer<AudioBufferList>?; public var mBufferList: UnsafeMutablePointer<AudioBufferList> { get { _mBufferList ?? _missing() } set { _mBufferList = newValue } }
  private var _mCompletionProcUserData: UnsafeMutableRawPointer?; public var mCompletionProcUserData: UnsafeMutableRawPointer { get { _mCompletionProcUserData ?? _missing() } set { _mCompletionProcUserData = newValue } }
  public var mFlags: AUScheduledAudioSliceFlags = []
  public var mNumberFrames: UInt32 = 0
  public var mReserved: UInt32 = 0
  public var mReserved2: UnsafeMutableRawPointer? = nil
  private var _mTimeStamp: AudioTimeStamp?; public var mTimeStamp: AudioTimeStamp { get { _mTimeStamp ?? _missing() } set { _mTimeStamp = newValue } }
  init() {}
}
public struct AudioUnitParameterNameInfo: @unchecked Sendable {
  public var inDesiredLength: Int32 = 0
  public var outName: Unmanaged<CFString>? = nil
  public init() {  }
}
public enum AudioUnitEventType: UInt32, Sendable {
  case beginParameterChangeGesture
  case endParameterChangeGesture
  case parameterValueChange
  case propertyChange
}
public struct AudioUnitParameterOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let flag_CFNameRelease = AudioUnitParameterOptions(rawValue: 1 << 0)
  public static let flag_CanRamp = AudioUnitParameterOptions(rawValue: 1 << 1)
  public static let flag_DisplayCubeRoot = AudioUnitParameterOptions(rawValue: 1 << 2)
  public static let flag_DisplayCubed = AudioUnitParameterOptions(rawValue: 1 << 3)
  public static let flag_DisplayExponential = AudioUnitParameterOptions(rawValue: 1 << 4)
  public static let flag_DisplayLogarithmic = AudioUnitParameterOptions(rawValue: 1 << 5)
  public static let flag_DisplayMask = AudioUnitParameterOptions(rawValue: 1 << 6)
  public static let flag_DisplaySquareRoot = AudioUnitParameterOptions(rawValue: 1 << 7)
  public static let flag_DisplaySquared = AudioUnitParameterOptions(rawValue: 1 << 8)
  public static let flag_ExpertMode = AudioUnitParameterOptions(rawValue: 1 << 9)
  public static let flag_HasCFNameString = AudioUnitParameterOptions(rawValue: 1 << 10)
  public static let flag_HasClump = AudioUnitParameterOptions(rawValue: 1 << 11)
  public static let flag_IsElementMeta = AudioUnitParameterOptions(rawValue: 1 << 12)
  public static let flag_IsGlobalMeta = AudioUnitParameterOptions(rawValue: 1 << 13)
  public static let flag_IsHighResolution = AudioUnitParameterOptions(rawValue: 1 << 14)
  public static let flag_IsReadable = AudioUnitParameterOptions(rawValue: 1 << 15)
  public static let flag_IsWritable = AudioUnitParameterOptions(rawValue: 1 << 16)
  public static let flag_MeterReadOnly = AudioUnitParameterOptions(rawValue: 1 << 17)
  public static let flag_NonRealTime = AudioUnitParameterOptions(rawValue: 1 << 18)
  public static let flag_OmitFromPresets = AudioUnitParameterOptions(rawValue: 1 << 19)
  public static let flag_PlotHistory = AudioUnitParameterOptions(rawValue: 1 << 20)
  public static let flag_ValuesHaveStrings = AudioUnitParameterOptions(rawValue: 1 << 21)
}
public enum AudioUnitParameterUnit: UInt32, Sendable {
  case absoluteCents
  case BPM
  case beats
  case boolean
  case cents
  case customUnit
  case decibels
  case degrees
  case equalPowerCrossfade
  case generic
  case hertz
  case indexed
  case linearGain
  case midiController
  case midiNoteNumber
  case meters
  case milliseconds
  case mixerFaderCurve1
  case octaves
  case pan
  case percent
  case phase
  case rate
  case ratio
  case relativeSemiTones
  case sampleFrames
  case seconds
  case midi2Controller
}
public enum AudioUnitRemoteControlEvent: UInt32, Sendable {
  case rewind
  case togglePlayPause
  case toggleRecord
}
public enum AUParameterAutomationEventType: UInt32, Sendable {
  case release
  case touch
  case value
}
public enum AUParameterEventType: UInt32, Sendable {
  case parameterEvent_Immediate
  case parameterEvent_Ramped
}
public struct AUScheduledAudioSliceFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let scheduledAudioSliceFlag_BeganToRender = AUScheduledAudioSliceFlags(rawValue: 1 << 0)
  public static let scheduledAudioSliceFlag_BeganToRenderLate = AUScheduledAudioSliceFlags(rawValue: 1 << 1)
  public static let scheduledAudioSliceFlag_Complete = AUScheduledAudioSliceFlags(rawValue: 1 << 2)
  public static let scheduledAudioSliceFlag_Interrupt = AUScheduledAudioSliceFlags(rawValue: 1 << 3)
  public static let scheduledAudioSliceFlag_InterruptAtLoop = AUScheduledAudioSliceFlags(rawValue: 1 << 4)
  public static let scheduledAudioSliceFlag_Loop = AUScheduledAudioSliceFlags(rawValue: 1 << 5)
}
public struct AUParameterMIDIMappingFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let anyChannelFlag = AUParameterMIDIMappingFlags(rawValue: 1 << 0)
  public static let anyNoteFlag = AUParameterMIDIMappingFlags(rawValue: 1 << 1)
  public static let bipolar = AUParameterMIDIMappingFlags(rawValue: 1 << 2)
  public static let bipolar_On = AUParameterMIDIMappingFlags(rawValue: 1 << 3)
  public static let subRange = AUParameterMIDIMappingFlags(rawValue: 1 << 4)
  public static let toggle = AUParameterMIDIMappingFlags(rawValue: 1 << 5)
}
public struct HostCallbackInfo: @unchecked Sendable {
  public var hostUserData: UnsafeMutableRawPointer? = nil
  public init() {  }
}
public enum AUSpatialMixerAttenuationCurve: UInt32, Sendable {
  case spatialMixerAttenuationCurve_Exponential
  case spatialMixerAttenuationCurve_Inverse
  case spatialMixerAttenuationCurve_Linear
  case spatialMixerAttenuationCurve_Power
}
public struct AUSpatialMixerRenderingFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let spatialMixerRenderingFlags_DistanceAttenuation = AUSpatialMixerRenderingFlags(rawValue: 1 << 0)
  public static let spatialMixerRenderingFlags_InterAuralDelay = AUSpatialMixerRenderingFlags(rawValue: 1 << 1)
}
public enum AUSpatialMixerOutputType: UInt32, Sendable {
  case spatialMixerOutputType_BuiltInSpeakers
  case spatialMixerOutputType_ExternalSpeakers
  case spatialMixerOutputType_Headphones
}
public enum AUSpatialMixerPointSourceInHeadMode: UInt32, Sendable {
  case spatialMixerPointSourceInHeadMode_Bypass
  case spatialMixerPointSourceInHeadMode_Mono
}
public enum AUSpatialMixerSourceMode: UInt32, Sendable {
  case spatialMixerSourceMode_AmbienceBed
  case spatialMixerSourceMode_Bypass
  case spatialMixerSourceMode_PointSource
  case spatialMixerSourceMode_SpatializeIfMono
}
public enum AU3DMixerAttenuationCurve: UInt32, Sendable {
  case k3DMixerAttenuationCurve_Exponential
  case k3DMixerAttenuationCurve_Inverse
  case k3DMixerAttenuationCurve_Linear
  case k3DMixerAttenuationCurve_Power
}
public struct AU3DMixerRenderingFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let k3DMixerRenderingFlags_ConstantReverbBlend = AU3DMixerRenderingFlags(rawValue: 1 << 0)
  public static let k3DMixerRenderingFlags_DistanceAttenuation = AU3DMixerRenderingFlags(rawValue: 1 << 1)
  public static let k3DMixerRenderingFlags_DistanceDiffusion = AU3DMixerRenderingFlags(rawValue: 1 << 2)
  public static let k3DMixerRenderingFlags_DistanceFilter = AU3DMixerRenderingFlags(rawValue: 1 << 3)
  public static let k3DMixerRenderingFlags_DopplerShift = AU3DMixerRenderingFlags(rawValue: 1 << 4)
  public static let k3DMixerRenderingFlags_InterAuralDelay = AU3DMixerRenderingFlags(rawValue: 1 << 5)
  public static let k3DMixerRenderingFlags_LinearDistanceAttenuation = AU3DMixerRenderingFlags(rawValue: 1 << 6)
}
public struct MixerDistanceParams: @unchecked Sendable {
  private var _mMaxAttenuation: Float32?; public var mMaxAttenuation: Float32 { get { _mMaxAttenuation ?? _missing() } set { _mMaxAttenuation = newValue } }
  private var _mMaxDistance: Float32?; public var mMaxDistance: Float32 { get { _mMaxDistance ?? _missing() } set { _mMaxDistance = newValue } }
  private var _mReferenceDistance: Float32?; public var mReferenceDistance: Float32 { get { _mReferenceDistance ?? _missing() } set { _mReferenceDistance = newValue } }
  public init() {  }
  public init(mReferenceDistance: Float32, mMaxDistance: Float32, mMaxAttenuation: Float32) { self.mReferenceDistance = mReferenceDistance; self.mMaxDistance = mMaxDistance; self.mMaxAttenuation = mMaxAttenuation }
}
public enum AUSpatializationAlgorithm: UInt32, Sendable {
  case spatializationAlgorithm_EqualPowerPanning
  case spatializationAlgorithm_HRTF
  case spatializationAlgorithm_SoundField
  case spatializationAlgorithm_SphericalHead
  case spatializationAlgorithm_StereoPassThrough
  case spatializationAlgorithm_VectorBasedPanning
  case spatializationAlgorithm_HRTFHQ
  case spatializationAlgorithm_UseOutputType
}
public enum AUReverbRoomType: UInt32, Sendable {
  case reverbRoomType_Cathedral
  case reverbRoomType_LargeChamber
  case reverbRoomType_LargeHall
  case reverbRoomType_LargeHall2
  case reverbRoomType_LargeRoom
  case reverbRoomType_LargeRoom2
  case reverbRoomType_MediumChamber
  case reverbRoomType_MediumHall
  case reverbRoomType_MediumHall2
  case reverbRoomType_MediumHall3
  case reverbRoomType_MediumRoom
  case reverbRoomType_Plate
  case reverbRoomType_SmallRoom
  case reverbRoomType_OutdoorGeneral
}
public struct AudioOutputUnitMIDICallbacks: @unchecked Sendable {
  private var _MIDIEventProc: ((UnsafeMutableRawPointer?, UInt32, UInt32, UInt32, UInt32) -> Void)?; public var MIDIEventProc: (UnsafeMutableRawPointer?, UInt32, UInt32, UInt32, UInt32) -> Void { get { _MIDIEventProc ?? _missing() } set { _MIDIEventProc = newValue } }
  private var _MIDISysExProc: ((UnsafeMutableRawPointer?, UnsafePointer<UInt8>, UInt32) -> Void)?; public var MIDISysExProc: (UnsafeMutableRawPointer?, UnsafePointer<UInt8>, UInt32) -> Void { get { _MIDISysExProc ?? _missing() } set { _MIDISysExProc = newValue } }
  public var userData: UnsafeMutableRawPointer? = nil
  public init(userData: UnsafeMutableRawPointer? = nil, MIDIEventProc: @escaping (UnsafeMutableRawPointer?, UInt32, UInt32, UInt32, UInt32) -> Void, MIDISysExProc: @escaping (UnsafeMutableRawPointer?, UnsafePointer<UInt8>, UInt32) -> Void) { self.userData = userData; self.MIDIEventProc = MIDIEventProc; self.MIDISysExProc = MIDISysExProc }
  init() {}
}
public struct AudioOutputUnitStartAtTimeParams: @unchecked Sendable {
  public var mFlags: UInt32 = 0
  private var _mTimestamp: AudioTimeStamp?; public var mTimestamp: AudioTimeStamp { get { _mTimestamp ?? _missing() } set { _mTimestamp = newValue } }
  public init() {  }
  public init(mTimestamp: AudioTimeStamp, mFlags: UInt32) { self.mTimestamp = mTimestamp; self.mFlags = mFlags }
}
public enum AUVoiceIOSpeechActivityEvent: UInt32, Sendable {
  case hasStarted
  case hasEnded
}
public struct AUVoiceIOOtherAudioDuckingConfiguration: @unchecked Sendable {
  private var _mEnableAdvancedDucking: DarwinBoolean?; public var mEnableAdvancedDucking: DarwinBoolean { get { _mEnableAdvancedDucking ?? _missing() } set { _mEnableAdvancedDucking = newValue } }
  public var mDuckingLevel: AUVoiceIOOtherAudioDuckingLevel = .`default`
  public init() {  }
  public init(mEnableAdvancedDucking: DarwinBoolean, mDuckingLevel: AUVoiceIOOtherAudioDuckingLevel) { self.mEnableAdvancedDucking = mEnableAdvancedDucking; self.mDuckingLevel = mDuckingLevel }
}
public enum AUVoiceIOOtherAudioDuckingLevel: UInt32, Sendable {
  case `default`
  case min
  case mid
  case max
}
public struct AudioQueueChannelAssignment: @unchecked Sendable {
  public var mChannelNumber: UInt32 = 0
  private var _mDeviceUID: Unmanaged<CFString>?; public var mDeviceUID: Unmanaged<CFString> { get { _mDeviceUID ?? _missing() } set { _mDeviceUID = newValue } }
  public init(mDeviceUID: Unmanaged<CFString>, mChannelNumber: UInt32) { self.mDeviceUID = mDeviceUID; self.mChannelNumber = mChannelNumber }
  init() {}
}
public struct AudioQueueProcessingTapFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let endOfStream = AudioQueueProcessingTapFlags(rawValue: 1 << 0)
  public static let postEffects = AudioQueueProcessingTapFlags(rawValue: 1 << 1)
  public static let preEffects = AudioQueueProcessingTapFlags(rawValue: 1 << 2)
  public static let siphon = AudioQueueProcessingTapFlags(rawValue: 1 << 3)
  public static let startOfStream = AudioQueueProcessingTapFlags(rawValue: 1 << 4)
}
extension AudioQueueBuffer {
}
extension AudioQueueLevelMeterState {
}
extension AudioQueueParameterEvent {
}
extension AudioUnitConnection {
}
public struct AudioUnitEvent: @unchecked Sendable {
  public var mEventType: AudioUnitEventType = .beginParameterChangeGesture
  public init() {  }
}
public struct AudioUnitExternalBuffer: @unchecked Sendable {
  private var _buffer: UnsafeMutablePointer<UInt8>?; public var buffer: UnsafeMutablePointer<UInt8> { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public var size: UInt32 = 0
  public init(buffer: UnsafeMutablePointer<UInt8>, size: UInt32) { self.buffer = buffer; self.size = size }
  init() {}
}
public struct AudioUnitFrequencyResponseBin: @unchecked Sendable {
  private var _mFrequency: Float64?; public var mFrequency: Float64 { get { _mFrequency ?? _missing() } set { _mFrequency = newValue } }
  private var _mMagnitude: Float64?; public var mMagnitude: Float64 { get { _mMagnitude ?? _missing() } set { _mMagnitude = newValue } }
  public init() {  }
  public init(mFrequency: Float64, mMagnitude: Float64) { self.mFrequency = mFrequency; self.mMagnitude = mMagnitude }
}
public struct AudioUnitMeterClipping: @unchecked Sendable {
  private var _peakValueSinceLastCall: Float32?; public var peakValueSinceLastCall: Float32 { get { _peakValueSinceLastCall ?? _missing() } set { _peakValueSinceLastCall = newValue } }
  private var _sawInfinity: DarwinBoolean?; public var sawInfinity: DarwinBoolean { get { _sawInfinity ?? _missing() } set { _sawInfinity = newValue } }
  private var _sawNotANumber: DarwinBoolean?; public var sawNotANumber: DarwinBoolean { get { _sawNotANumber ?? _missing() } set { _sawNotANumber = newValue } }
  public init() {  }
  public init(peakValueSinceLastCall: Float32, sawInfinity: DarwinBoolean, sawNotANumber: DarwinBoolean) { self.peakValueSinceLastCall = peakValueSinceLastCall; self.sawInfinity = sawInfinity; self.sawNotANumber = sawNotANumber }
}
public struct AudioUnitMIDIControlMapping: @unchecked Sendable {
  public var midiControl: UInt8 = 0
  public var midiNRPN: UInt16 = 0
  public var scope: UInt8 = 0
  public init() {  }
}
public struct AudioUnitOtherPluginDesc: @unchecked Sendable {
  public var format: UInt32 = 0
  private var _plugin: AudioClassDescription?; public var plugin: AudioClassDescription { get { _plugin ?? _missing() } set { _plugin = newValue } }
  public init() {  }
  public init(format: UInt32, plugin: AudioClassDescription) { self.format = format; self.plugin = plugin }
}
public struct AudioUnitParameter: @unchecked Sendable {
  private var _mAudioUnit: AudioUnit?; public var mAudioUnit: AudioUnit { get { _mAudioUnit ?? _missing() } set { _mAudioUnit = newValue } }
  init() {}
}
public struct AudioUnitParameterEvent: @unchecked Sendable {
  public var eventType: AUParameterEventType = .parameterEvent_Immediate
  public init() {  }
}
public struct AudioUnitParameterHistoryInfo: @unchecked Sendable {
  private var _historyDurationInSeconds: Float32?; public var historyDurationInSeconds: Float32 { get { _historyDurationInSeconds ?? _missing() } set { _historyDurationInSeconds = newValue } }
  private var _updatesPerSecond: Float32?; public var updatesPerSecond: Float32 { get { _updatesPerSecond ?? _missing() } set { _updatesPerSecond = newValue } }
  public init() {  }
  public init(updatesPerSecond: Float32, historyDurationInSeconds: Float32) { self.updatesPerSecond = updatesPerSecond; self.historyDurationInSeconds = historyDurationInSeconds }
}
public struct AudioUnitParameterInfo: @unchecked Sendable {
  public var cfNameString: Unmanaged<CFString>? = nil
  public var clumpID: UInt32 = 0
  public var flags: AudioUnitParameterOptions = []
  private var _name: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)?; public var name: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar) { get { _name ?? _missing() } set { _name = newValue } }
  public var unit: AudioUnitParameterUnit = .absoluteCents
  public var unitName: Unmanaged<CFString>? = nil
  public init() {  }
}
public struct AudioUnitParameterStringFromValue: @unchecked Sendable {
  public var outString: Unmanaged<CFString>? = nil
  init() {}
}
public struct AudioUnitParameterValueFromString: @unchecked Sendable {
  private var _inString: Unmanaged<CFString>?; public var inString: Unmanaged<CFString> { get { _inString ?? _missing() } set { _inString = newValue } }
  init() {}
}
public struct AudioUnitParameterValueName: @unchecked Sendable {
  private var _inValue: UnsafePointer<Float32>?; public var inValue: UnsafePointer<Float32> { get { _inValue ?? _missing() } set { _inValue = newValue } }
  private var _outName: Unmanaged<CFString>?; public var outName: Unmanaged<CFString> { get { _outName ?? _missing() } set { _outName = newValue } }
  init() {}
}
public struct AudioUnitParameterValueTranslation: @unchecked Sendable {
  private var _otherDesc: AudioUnitOtherPluginDesc?; public var otherDesc: AudioUnitOtherPluginDesc { get { _otherDesc ?? AudioUnitOtherPluginDesc() } set { _otherDesc = newValue } }
  public var otherParamID: UInt32 = 0
  private var _otherValue: Float32?; public var otherValue: Float32 { get { _otherValue ?? _missing() } set { _otherValue = newValue } }
  public init() {  }
}
public struct AudioUnitPresetMAS_SettingData: @unchecked Sendable {
  public var data: UInt8 = 0
  public var dataLen: UInt32 = 0
  public var isStockSetting: UInt32 = 0
  public var settingID: UInt32 = 0
  public init() {  }
  public init(isStockSetting: UInt32, settingID: UInt32, dataLen: UInt32, data: UInt8) { self.isStockSetting = isStockSetting; self.settingID = settingID; self.dataLen = dataLen; self.data = data }
}
public struct AudioUnitPresetMAS_Settings: @unchecked Sendable {
  public var effectID: UInt32 = 0
  public var manufacturerID: UInt32 = 0
  public var numberOfSettings: UInt32 = 0
  private var _settings: AudioUnitPresetMAS_SettingData?; public var settings: AudioUnitPresetMAS_SettingData { get { _settings ?? AudioUnitPresetMAS_SettingData() } set { _settings = newValue } }
  public var settingsVersion: UInt32 = 0
  public var variantID: UInt32 = 0
  public init() {  }
  public init(manufacturerID: UInt32, effectID: UInt32, variantID: UInt32, settingsVersion: UInt32, numberOfSettings: UInt32, settings: AudioUnitPresetMAS_SettingData) { self.manufacturerID = manufacturerID; self.effectID = effectID; self.variantID = variantID; self.settingsVersion = settingsVersion; self.numberOfSettings = numberOfSettings; self.settings = settings }
}
public struct AudioUnitProperty: @unchecked Sendable {
  private var _mAudioUnit: AudioUnit?; public var mAudioUnit: AudioUnit { get { _mAudioUnit ?? _missing() } set { _mAudioUnit = newValue } }
  init() {}
}
extension AUChannelInfo {
}
public struct AUDependentParameter: @unchecked Sendable {
  public init() {  }
}
public struct AUDistanceAttenuationData: @unchecked Sendable {
  public var inNumberOfPairs: UInt32 = 0
  public init() {  }
}
public struct AUHostIdentifier: @unchecked Sendable {
  private var _hostName: Unmanaged<CFString>?; public var hostName: Unmanaged<CFString> { get { _hostName ?? _missing() } set { _hostName = newValue } }
  private var _hostVersion: AUNumVersion?; public var hostVersion: AUNumVersion { get { _hostVersion ?? AUNumVersion() } set { _hostVersion = newValue } }
  public init(hostName: Unmanaged<CFString>, hostVersion: AUNumVersion) { self.hostName = hostName; self.hostVersion = hostVersion }
  init() {}
}
public struct AUHostVersionIdentifier: @unchecked Sendable {
  private var _hostName: Unmanaged<CFString>?; public var hostName: Unmanaged<CFString> { get { _hostName ?? _missing() } set { _hostName = newValue } }
  public var hostVersion: UInt32 = 0
  public init(hostName: Unmanaged<CFString>, hostVersion: UInt32) { self.hostName = hostName; self.hostVersion = hostVersion }
  init() {}
}
public struct AUInputSamplesInOutputCallbackStruct: @unchecked Sendable {
  public var userData: UnsafeMutableRawPointer? = nil
  init() {}
}
public struct AUMIDIEvent: @unchecked Sendable {
  public var cable: UInt8 = 0
  private var _data: (UInt8, UInt8, UInt8)?; public var data: (UInt8, UInt8, UInt8) { get { _data ?? _missing() } set { _data = newValue } }
  public var eventType: AURenderEventType = .MIDI
  public var length: UInt16 = 0
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil
  public var reserved: UInt8 = 0
  public init() {  }
}
public struct AUMIDIOutputCallbackStruct: @unchecked Sendable {
  public var userData: UnsafeMutableRawPointer? = nil
  init() {}
}
public struct AUNumVersion: @unchecked Sendable {
  public var majorRev: UInt8 = 0
  public var minorAndBugRev: UInt8 = 0
  public var nonRelRev: UInt8 = 0
  public var stage: UInt8 = 0
  public init() {  }
  public init(nonRelRev: UInt8, stage: UInt8, minorAndBugRev: UInt8, majorRev: UInt8) { self.nonRelRev = nonRelRev; self.stage = stage; self.minorAndBugRev = minorAndBugRev; self.majorRev = majorRev }
}
public struct AUParameterAutomationEvent: @unchecked Sendable {
  public var eventType: AUParameterAutomationEventType = .release
  public var hostTime: UInt64 = 0
  public var reserved: UInt64 = 0
  public init() {  }
}
public struct AUParameterEvent: @unchecked Sendable {
  public var eventType: AURenderEventType = .MIDI
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil
  private var _reserved: (UInt8, UInt8, UInt8)?; public var reserved: (UInt8, UInt8, UInt8) { get { _reserved ?? _missing() } set { _reserved = newValue } }
  public init() {  }
}
public struct AUParameterMIDIMapping: @unchecked Sendable {
  public var mData1: UInt8 = 0
  public var mFlags: AUParameterMIDIMappingFlags = []
  public var mStatus: UInt8 = 0
  public var reserved1: UInt8 = 0
  public var reserved2: UInt8 = 0
  public var reserved3: UInt32 = 0
  public init() {  }
}
public struct AUPreset: @unchecked Sendable {
  public var presetName: Unmanaged<CFString>? = nil
  public var presetNumber: Int32 = 0
  public init() {  }
  public init(presetNumber: Int32, presetName: Unmanaged<CFString>? = nil) { self.presetNumber = presetNumber; self.presetName = presetName }
}
public struct AUPresetEvent: @unchecked Sendable {
  private var _preset: Unmanaged<CFPropertyList>?; public var preset: Unmanaged<CFPropertyList> { get { _preset ?? _missing() } set { _preset = newValue } }
  init() {}
}
public struct AURecordedParameterEvent: @unchecked Sendable {
  public var hostTime: UInt64 = 0
  public init() {  }
}
extension AURenderCallbackStruct {
}
public struct AURenderEvent: @unchecked Sendable {
  private var _MIDI: AUMIDIEvent?; public var MIDI: AUMIDIEvent { get { _MIDI ?? AUMIDIEvent() } set { _MIDI = newValue } }
  private var _head: AURenderEventHeader?; public var head: AURenderEventHeader { get { _head ?? AURenderEventHeader() } set { _head = newValue } }
  private var _parameter: AUParameterEvent?; public var parameter: AUParameterEvent { get { _parameter ?? AUParameterEvent() } set { _parameter = newValue } }
  private var _MIDIEventsList: AUMIDIEventList?; public var MIDIEventsList: AUMIDIEventList { get { _MIDIEventsList ?? AUMIDIEventList() } set { _MIDIEventsList = newValue } }
  public init() {  }
  public init(MIDI: AUMIDIEvent) { self.MIDI = MIDI }
  public init(MIDIEventsList: AUMIDIEventList) { self.MIDIEventsList = MIDIEventsList }
  public init(head: AURenderEventHeader) { self.head = head }
  public init(parameter: AUParameterEvent) { self.parameter = parameter }
}
public struct AURenderEventHeader: @unchecked Sendable {
  public var eventType: AURenderEventType = .MIDI
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil
  public var reserved: UInt8 = 0
  public init() {  }
}
public struct AUSamplerBankPresetData: @unchecked Sendable {
  public var bankLSB: UInt8 = 0
  public var bankMSB: UInt8 = 0
  private var _bankURL: Unmanaged<CFURL>?; public var bankURL: Unmanaged<CFURL> { get { _bankURL ?? _missing() } set { _bankURL = newValue } }
  public var presetID: UInt8 = 0
  public var reserved: UInt8 = 0
  public init(bankURL: Unmanaged<CFURL>, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8, reserved: UInt8) { self.bankURL = bankURL; self.bankMSB = bankMSB; self.bankLSB = bankLSB; self.presetID = presetID; self.reserved = reserved }
  init() {}
}
public struct AUSamplerInstrumentData: @unchecked Sendable {
  public var bankLSB: UInt8 = 0
  public var bankMSB: UInt8 = 0
  private var _fileURL: Unmanaged<CFURL>?; public var fileURL: Unmanaged<CFURL> { get { _fileURL ?? _missing() } set { _fileURL = newValue } }
  public var instrumentType: UInt8 = 0
  public var presetID: UInt8 = 0
  public init(fileURL: Unmanaged<CFURL>, instrumentType: UInt8, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8) { self.fileURL = fileURL; self.instrumentType = instrumentType; self.bankMSB = bankMSB; self.bankLSB = bankLSB; self.presetID = presetID }
  init() {}
}
public struct ExtendedNoteOnEvent: @unchecked Sendable {
  private var _duration: Float32?; public var duration: Float32 { get { _duration ?? _missing() } set { _duration = newValue } }
  private var _extendedParams: MusicDeviceNoteParams?; public var extendedParams: MusicDeviceNoteParams { get { _extendedParams ?? MusicDeviceNoteParams() } set { _extendedParams = newValue } }
  public init() {  }
}
public struct ExtendedTempoEvent: @unchecked Sendable {
  private var _bpm: Float64?; public var bpm: Float64 { get { _bpm ?? _missing() } set { _bpm = newValue } }
  public init() {  }
  public init(bpm: Float64) { self.bpm = bpm }
}
public struct MusicEventUserData: @unchecked Sendable {
  public var data: UInt8 = 0
  public var length: UInt32 = 0
  public init() {  }
  public init(length: UInt32, data: UInt8) { self.length = length; self.data = data }
}
public struct ParameterEvent: @unchecked Sendable {
  public init() {  }
}
public struct MusicDeviceNoteParams: @unchecked Sendable {
  public var argCount: UInt32 = 0
  private var _mControls: NoteParamsControlValue?; public var mControls: NoteParamsControlValue { get { _mControls ?? NoteParamsControlValue() } set { _mControls = newValue } }
  private var _mPitch: Float32?; public var mPitch: Float32 { get { _mPitch ?? _missing() } set { _mPitch = newValue } }
  private var _mVelocity: Float32?; public var mVelocity: Float32 { get { _mVelocity ?? _missing() } set { _mVelocity = newValue } }
  public init() {  }
  public init(argCount: UInt32, mPitch: Float32, mVelocity: Float32, mControls: NoteParamsControlValue) { self.argCount = argCount; self.mPitch = mPitch; self.mVelocity = mVelocity; self.mControls = mControls }
}
public struct MusicDeviceStdNoteParams: @unchecked Sendable {
  public var argCount: UInt32 = 0
  private var _mPitch: Float32?; public var mPitch: Float32 { get { _mPitch ?? _missing() } set { _mPitch = newValue } }
  private var _mVelocity: Float32?; public var mVelocity: Float32 { get { _mVelocity ?? _missing() } set { _mVelocity = newValue } }
  public init() {  }
  public init(argCount: UInt32, mPitch: Float32, mVelocity: Float32) { self.argCount = argCount; self.mPitch = mPitch; self.mVelocity = mVelocity }
}
public struct NoteParamsControlValue: @unchecked Sendable {
  public init() {  }
}
public struct MusicSequenceFileFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let eraseFile = MusicSequenceFileFlags(rawValue: 1 << 0)
}
public struct MusicSequenceLoadFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let smf_ChannelsToTracks = MusicSequenceLoadFlags(rawValue: 1 << 0)
  public static let smf_PreserveTracks = MusicSequenceLoadFlags(rawValue: 1 << 1)
}
public struct MusicTrackLoopInfo: @unchecked Sendable {
  public var numberOfLoops: Int32 = 0
  public init() {  }
}
public struct MIDIChannelMessage: @unchecked Sendable {
  public var data1: UInt8 = 0
  public var data2: UInt8 = 0
  public var reserved: UInt8 = 0
  public var status: UInt8 = 0
  public init() {  }
  public init(status: UInt8, data1: UInt8, data2: UInt8, reserved: UInt8) { self.status = status; self.data1 = data1; self.data2 = data2; self.reserved = reserved }
}
public struct MIDIMetaEvent: @unchecked Sendable {
  public var data: UInt8 = 0
  public var dataLength: UInt32 = 0
  public var metaEventType: UInt8 = 0
  public var unused1: UInt8 = 0
  public var unused2: UInt8 = 0
  public var unused3: UInt8 = 0
  public init() {  }
  public init(metaEventType: UInt8, unused1: UInt8, unused2: UInt8, unused3: UInt8, dataLength: UInt32, data: UInt8) { self.metaEventType = metaEventType; self.unused1 = unused1; self.unused2 = unused2; self.unused3 = unused3; self.dataLength = dataLength; self.data = data }
}
public struct MIDINoteMessage: @unchecked Sendable {
  public var channel: UInt8 = 0
  private var _duration: Float32?; public var duration: Float32 { get { _duration ?? _missing() } set { _duration = newValue } }
  public var note: UInt8 = 0
  public var releaseVelocity: UInt8 = 0
  public var velocity: UInt8 = 0
  public init() {  }
  public init(channel: UInt8, note: UInt8, velocity: UInt8, releaseVelocity: UInt8, duration: Float32) { self.channel = channel; self.note = note; self.velocity = velocity; self.releaseVelocity = releaseVelocity; self.duration = duration }
}
public struct MIDIRawData: @unchecked Sendable {
  public var data: UInt8 = 0
  public var length: UInt32 = 0
  public init() {  }
  public init(length: UInt32, data: UInt8) { self.length = length; self.data = data }
}
public enum MusicSequenceFileTypeID: UInt32, Sendable {
  case midiType
  case iMelodyType
  case anyType
}
public enum MusicSequenceType: UInt32, Sendable {
  case beats
  case seconds
  case samples
}
public struct AudioBalanceFade: @unchecked Sendable {
  private var _mBackFrontFade: Float32?; public var mBackFrontFade: Float32 { get { _mBackFrontFade ?? _missing() } set { _mBackFrontFade = newValue } }
  private var _mChannelLayout: UnsafePointer<AudioChannelLayout>?; public var mChannelLayout: UnsafePointer<AudioChannelLayout> { get { _mChannelLayout ?? _missing() } set { _mChannelLayout = newValue } }
  private var _mLeftRightBalance: Float32?; public var mLeftRightBalance: Float32 { get { _mLeftRightBalance ?? _missing() } set { _mLeftRightBalance = newValue } }
  public var mType: AudioBalanceFadeType = .equalPower
  public init(mLeftRightBalance: Float32, mBackFrontFade: Float32, mType: AudioBalanceFadeType, mChannelLayout: UnsafePointer<AudioChannelLayout>) { self.mLeftRightBalance = mLeftRightBalance; self.mBackFrontFade = mBackFrontFade; self.mType = mType; self.mChannelLayout = mChannelLayout }
  init() {}
}
public struct AudioFormatInfo: @unchecked Sendable {
  public var mASBD: AudioStreamBasicDescription = AudioStreamBasicDescription()
  private var _mMagicCookie: UnsafeRawPointer?; public var mMagicCookie: UnsafeRawPointer { get { _mMagicCookie ?? _missing() } set { _mMagicCookie = newValue } }
  public var mMagicCookieSize: UInt32 = 0
  public init(mASBD: AudioStreamBasicDescription, mMagicCookie: UnsafeRawPointer, mMagicCookieSize: UInt32) { self.mASBD = mASBD; self.mMagicCookie = mMagicCookie; self.mMagicCookieSize = mMagicCookieSize }
  init() {}
}
public struct AudioPanningInfo: @unchecked Sendable {
  public var mCoordinateFlags: UInt32 = 0
  private var _mCoordinates: (Float32, Float32, Float32)?; public var mCoordinates: (Float32, Float32, Float32) { get { _mCoordinates ?? _missing() } set { _mCoordinates = newValue } }
  private var _mGainScale: Float32?; public var mGainScale: Float32 { get { _mGainScale ?? _missing() } set { _mGainScale = newValue } }
  private var _mOutputChannelMap: UnsafePointer<AudioChannelLayout>?; public var mOutputChannelMap: UnsafePointer<AudioChannelLayout> { get { _mOutputChannelMap ?? _missing() } set { _mOutputChannelMap = newValue } }
  public var mPanningMode: AudioPanningMode = .panningMode_SoundField
  public init(mPanningMode: AudioPanningMode, mCoordinateFlags: UInt32, mCoordinates: (Float32, Float32, Float32), mGainScale: Float32, mOutputChannelMap: UnsafePointer<AudioChannelLayout>) { self.mPanningMode = mPanningMode; self.mCoordinateFlags = mCoordinateFlags; self.mCoordinates = mCoordinates; self.mGainScale = mGainScale; self.mOutputChannelMap = mOutputChannelMap }
  init() {}
}
public struct ExtendedAudioFormatInfo: @unchecked Sendable {
  public var mASBD: AudioStreamBasicDescription = AudioStreamBasicDescription()
  private var _mClassDescription: AudioClassDescription?; public var mClassDescription: AudioClassDescription { get { _mClassDescription ?? _missing() } set { _mClassDescription = newValue } }
  public var mMagicCookie: UnsafeRawPointer? = nil
  public var mMagicCookieSize: UInt32 = 0
  public init() {  }
  public init(mASBD: AudioStreamBasicDescription, mMagicCookie: UnsafeRawPointer? = nil, mMagicCookieSize: UInt32, mClassDescription: AudioClassDescription) { self.mASBD = mASBD; self.mMagicCookie = mMagicCookie; self.mMagicCookieSize = mMagicCookieSize; self.mClassDescription = mClassDescription }
}
public enum AudioBalanceFadeType: UInt32, Sendable {
  case equalPower
  case maxUnityGain
}
public enum AudioPanningMode: UInt32, Sendable {
  case panningMode_SoundField
  case panningMode_VectorBasedPanning
}
extension AudioBytePacketTranslationFlags {
}
extension AudioFileFlags {
}
public struct AudioFileRegionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let loopEnable = AudioFileRegionFlags(rawValue: 1 << 0)
  public static let playBackward = AudioFileRegionFlags(rawValue: 1 << 1)
  public static let playForward = AudioFileRegionFlags(rawValue: 1 << 2)
}
public struct AudioFileStreamParseFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let discontinuity = AudioFileStreamParseFlags(rawValue: 1 << 0)
}
public struct AudioFileStreamPropertyFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let cacheProperty = AudioFileStreamPropertyFlags(rawValue: 1 << 0)
  public static let propertyIsCached = AudioFileStreamPropertyFlags(rawValue: 1 << 1)
}
public struct AudioFileStreamSeekFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let offsetIsEstimated = AudioFileStreamSeekFlags(rawValue: 1 << 0)
}
public struct AudioFile_SMPTE_Time: @unchecked Sendable {
  public var mFrames: UInt8 = 0
  public var mHours: Int8 = 0
  public var mMinutes: UInt8 = 0
  public var mSeconds: UInt8 = 0
  public var mSubFrameSampleOffset: UInt32 = 0
  public init() {  }
  public init(mHours: Int8, mMinutes: UInt8, mSeconds: UInt8, mFrames: UInt8, mSubFrameSampleOffset: UInt32) { self.mHours = mHours; self.mMinutes = mMinutes; self.mSeconds = mSeconds; self.mFrames = mFrames; self.mSubFrameSampleOffset = mSubFrameSampleOffset }
}
public struct AudioFileMarker: @unchecked Sendable {
  public var mChannel: UInt16 = 0
  private var _mFramePosition: Float64?; public var mFramePosition: Float64 { get { _mFramePosition ?? _missing() } set { _mFramePosition = newValue } }
  public var mMarkerID: Int32 = 0
  public var mName: Unmanaged<CFString>? = nil
  public var mReserved: UInt16 = 0
  private var _mSMPTETime: AudioFile_SMPTE_Time?; public var mSMPTETime: AudioFile_SMPTE_Time { get { _mSMPTETime ?? AudioFile_SMPTE_Time() } set { _mSMPTETime = newValue } }
  public var mType: UInt32 = 0
  public init() {  }
  public init(mFramePosition: Float64, mName: Unmanaged<CFString>? = nil, mMarkerID: Int32, mSMPTETime: AudioFile_SMPTE_Time, mType: UInt32, mReserved: UInt16, mChannel: UInt16) { self.mFramePosition = mFramePosition; self.mName = mName; self.mMarkerID = mMarkerID; self.mSMPTETime = mSMPTETime; self.mType = mType; self.mReserved = mReserved; self.mChannel = mChannel }
}
public struct AudioFileMarkerList: @unchecked Sendable {
  private var _mMarkers: AudioFileMarker?; public var mMarkers: AudioFileMarker { get { _mMarkers ?? AudioFileMarker() } set { _mMarkers = newValue } }
  public var mNumberMarkers: UInt32 = 0
  public var mSMPTE_TimeType: UInt32 = 0
  public init() {  }
  public init(mSMPTE_TimeType: UInt32, mNumberMarkers: UInt32, mMarkers: AudioFileMarker) { self.mSMPTE_TimeType = mSMPTE_TimeType; self.mNumberMarkers = mNumberMarkers; self.mMarkers = mMarkers }
}
public struct AudioFileRegion: @unchecked Sendable {
  public var mFlags: AudioFileRegionFlags = []
  private var _mMarkers: AudioFileMarker?; public var mMarkers: AudioFileMarker { get { _mMarkers ?? AudioFileMarker() } set { _mMarkers = newValue } }
  private var _mName: Unmanaged<CFString>?; public var mName: Unmanaged<CFString> { get { _mName ?? _missing() } set { _mName = newValue } }
  public var mNumberMarkers: UInt32 = 0
  public var mRegionID: UInt32 = 0
  public init(mRegionID: UInt32, mName: Unmanaged<CFString>, mFlags: AudioFileRegionFlags, mNumberMarkers: UInt32, mMarkers: AudioFileMarker) { self.mRegionID = mRegionID; self.mName = mName; self.mFlags = mFlags; self.mNumberMarkers = mNumberMarkers; self.mMarkers = mMarkers }
  init() {}
}
public struct AudioFileRegionList: @unchecked Sendable {
  public var mNumberRegions: UInt32 = 0
  private var _mRegions: AudioFileRegion?; public var mRegions: AudioFileRegion { get { _mRegions ?? AudioFileRegion() } set { _mRegions = newValue } }
  public var mSMPTE_TimeType: UInt32 = 0
  public init() {  }
  public init(mSMPTE_TimeType: UInt32, mNumberRegions: UInt32, mRegions: AudioFileRegion) { self.mSMPTE_TimeType = mSMPTE_TimeType; self.mNumberRegions = mNumberRegions; self.mRegions = mRegions }
}
extension AudioFramePacketTranslation {
}
extension AudioBytePacketTranslation {
}
extension AudioFilePacketTableInfo {
}
public struct AudioFileTypeAndFormatID: @unchecked Sendable {
  public var mFormatID: UInt32 = 0
  public init() {  }
}
public struct AudioIndependentPacketTranslation: @unchecked Sendable {
  public var mIndependentlyDecodablePacket: Int64 = 0
  public var mPacket: Int64 = 0
  public init() {  }
  public init(mPacket: Int64, mIndependentlyDecodablePacket: Int64) { self.mPacket = mPacket; self.mIndependentlyDecodablePacket = mIndependentlyDecodablePacket }
}
public struct AudioPacketDependencyInfoTranslation: @unchecked Sendable {
  public var mIsIndependentlyDecodable: UInt32 = 0
  public var mNumberPrerollPackets: UInt32 = 0
  public var mPacket: Int64 = 0
  public init() {  }
  public init(mPacket: Int64, mIsIndependentlyDecodable: UInt32, mNumberPrerollPackets: UInt32) { self.mPacket = mPacket; self.mIsIndependentlyDecodable = mIsIndependentlyDecodable; self.mNumberPrerollPackets = mNumberPrerollPackets }
}
public struct AudioPacketRangeByteCountTranslation: @unchecked Sendable {
  public var mByteCountUpperBound: Int64 = 0
  public var mPacket: Int64 = 0
  public var mPacketCount: Int64 = 0
  public init() {  }
  public init(mPacket: Int64, mPacketCount: Int64, mByteCountUpperBound: Int64) { self.mPacket = mPacket; self.mPacketCount = mPacketCount; self.mByteCountUpperBound = mByteCountUpperBound }
}
public struct AudioPacketRollDistanceTranslation: @unchecked Sendable {
  public var mPacket: Int64 = 0
  public var mRollDistance: Int64 = 0
  public init() {  }
  public init(mPacket: Int64, mRollDistance: Int64) { self.mPacket = mPacket; self.mRollDistance = mRollDistance }
}
public struct CAFAudioDescription: @unchecked Sendable {
  public var mBitsPerChannel: UInt32 = 0
  public var mBytesPerPacket: UInt32 = 0
  public var mChannelsPerFrame: UInt32 = 0
  public var mFormatFlags: CAFFormatFlags = []
  public var mFormatID: UInt32 = 0
  public var mFramesPerPacket: UInt32 = 0
  private var _mSampleRate: Float64?; public var mSampleRate: Float64 { get { _mSampleRate ?? _missing() } set { _mSampleRate = newValue } }
  public init() {  }
  public init(mSampleRate: Float64, mFormatID: UInt32, mFormatFlags: CAFFormatFlags, mBytesPerPacket: UInt32, mFramesPerPacket: UInt32, mChannelsPerFrame: UInt32, mBitsPerChannel: UInt32) { self.mSampleRate = mSampleRate; self.mFormatID = mFormatID; self.mFormatFlags = mFormatFlags; self.mBytesPerPacket = mBytesPerPacket; self.mFramesPerPacket = mFramesPerPacket; self.mChannelsPerFrame = mChannelsPerFrame; self.mBitsPerChannel = mBitsPerChannel }
}
public struct CAFAudioFormatListItem: @unchecked Sendable {
  public var mChannelLayoutTag: UInt32 = 0
  private var _mFormat: CAFAudioDescription?; public var mFormat: CAFAudioDescription { get { _mFormat ?? CAFAudioDescription() } set { _mFormat = newValue } }
  public init() {  }
  public init(mFormat: CAFAudioDescription, mChannelLayoutTag: UInt32) { self.mFormat = mFormat; self.mChannelLayoutTag = mChannelLayoutTag }
}
public struct CAFChunkHeader: @unchecked Sendable {
  public var mChunkSize: Int64 = 0
  public var mChunkType: UInt32 = 0
  public init() {  }
  public init(mChunkType: UInt32, mChunkSize: Int64) { self.mChunkType = mChunkType; self.mChunkSize = mChunkSize }
}
public struct CAFDataChunk: @unchecked Sendable {
  public var mData: UInt8 = 0
  public var mEditCount: UInt32 = 0
  public init() {  }
  public init(mEditCount: UInt32, mData: UInt8) { self.mEditCount = mEditCount; self.mData = mData }
}
public struct CAFFileHeader: @unchecked Sendable {
  public var mFileFlags: UInt16 = 0
  public var mFileType: UInt32 = 0
  public var mFileVersion: UInt16 = 0
  public init() {  }
  public init(mFileType: UInt32, mFileVersion: UInt16, mFileFlags: UInt16) { self.mFileType = mFileType; self.mFileVersion = mFileVersion; self.mFileFlags = mFileFlags }
}
public struct CAFFormatFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let linearPCMFormatFlagIsFloat = CAFFormatFlags(rawValue: 1 << 0)
  public static let linearPCMFormatFlagIsLittleEndian = CAFFormatFlags(rawValue: 1 << 1)
}
public struct CAFInfoStrings: @unchecked Sendable {
  public var mNumEntries: UInt32 = 0
  public init() {  }
  public init(mNumEntries: UInt32) { self.mNumEntries = mNumEntries }
}
public struct CAFInstrumentChunk: @unchecked Sendable {
  private var _mBaseNote: Float32?; public var mBaseNote: Float32 { get { _mBaseNote ?? _missing() } set { _mBaseNote = newValue } }
  public var mInstrumentID: UInt32 = 0
  public var mMIDIHighNote: UInt8 = 0
  public var mMIDIHighVelocity: UInt8 = 0
  public var mMIDILowNote: UInt8 = 0
  public var mMIDILowVelocity: UInt8 = 0
  public var mReleaseRegionID: UInt32 = 0
  public var mStartRegionID: UInt32 = 0
  public var mSustainRegionID: UInt32 = 0
  private var _mdBGain: Float32?; public var mdBGain: Float32 { get { _mdBGain ?? _missing() } set { _mdBGain = newValue } }
  public init() {  }
  public init(mBaseNote: Float32, mMIDILowNote: UInt8, mMIDIHighNote: UInt8, mMIDILowVelocity: UInt8, mMIDIHighVelocity: UInt8, mdBGain: Float32, mStartRegionID: UInt32, mSustainRegionID: UInt32, mReleaseRegionID: UInt32, mInstrumentID: UInt32) { self.mBaseNote = mBaseNote; self.mMIDILowNote = mMIDILowNote; self.mMIDIHighNote = mMIDIHighNote; self.mMIDILowVelocity = mMIDILowVelocity; self.mMIDIHighVelocity = mMIDIHighVelocity; self.mdBGain = mdBGain; self.mStartRegionID = mStartRegionID; self.mSustainRegionID = mSustainRegionID; self.mReleaseRegionID = mReleaseRegionID; self.mInstrumentID = mInstrumentID }
}
public struct CAFMarker: @unchecked Sendable {
  public var mChannel: UInt32 = 0
  private var _mFramePosition: Float64?; public var mFramePosition: Float64 { get { _mFramePosition ?? _missing() } set { _mFramePosition = newValue } }
  public var mMarkerID: UInt32 = 0
  private var _mSMPTETime: CAF_SMPTE_Time?; public var mSMPTETime: CAF_SMPTE_Time { get { _mSMPTETime ?? CAF_SMPTE_Time() } set { _mSMPTETime = newValue } }
  public var mType: UInt32 = 0
  public init() {  }
  public init(mType: UInt32, mFramePosition: Float64, mMarkerID: UInt32, mSMPTETime: CAF_SMPTE_Time, mChannel: UInt32) { self.mType = mType; self.mFramePosition = mFramePosition; self.mMarkerID = mMarkerID; self.mSMPTETime = mSMPTETime; self.mChannel = mChannel }
}
public struct CAFMarkerChunk: @unchecked Sendable {
  private var _mMarkers: CAFMarker?; public var mMarkers: CAFMarker { get { _mMarkers ?? CAFMarker() } set { _mMarkers = newValue } }
  public var mNumberMarkers: UInt32 = 0
  public var mSMPTE_TimeType: UInt32 = 0
  public init() {  }
  public init(mSMPTE_TimeType: UInt32, mNumberMarkers: UInt32, mMarkers: CAFMarker) { self.mSMPTE_TimeType = mSMPTE_TimeType; self.mNumberMarkers = mNumberMarkers; self.mMarkers = mMarkers }
}
public struct CAFOverviewChunk: @unchecked Sendable {
  private var _mData: CAFOverviewSample?; public var mData: CAFOverviewSample { get { _mData ?? CAFOverviewSample() } set { _mData = newValue } }
  public var mEditCount: UInt32 = 0
  public var mNumFramesPerOVWSample: UInt32 = 0
  public init() {  }
  public init(mEditCount: UInt32, mNumFramesPerOVWSample: UInt32, mData: CAFOverviewSample) { self.mEditCount = mEditCount; self.mNumFramesPerOVWSample = mNumFramesPerOVWSample; self.mData = mData }
}
public struct CAFOverviewSample: @unchecked Sendable {
  public var mMaxValue: Int16 = 0
  public var mMinValue: Int16 = 0
  public init() {  }
  public init(mMinValue: Int16, mMaxValue: Int16) { self.mMinValue = mMinValue; self.mMaxValue = mMaxValue }
}
public struct CAFPacketTableHeader: @unchecked Sendable {
  public var mNumberPackets: Int64 = 0
  public var mNumberValidFrames: Int64 = 0
  public var mPacketDescriptions: UInt8 = 0
  public var mPrimingFrames: Int32 = 0
  public var mRemainderFrames: Int32 = 0
  public init() {  }
  public init(mNumberPackets: Int64, mNumberValidFrames: Int64, mPrimingFrames: Int32, mRemainderFrames: Int32, mPacketDescriptions: UInt8) { self.mNumberPackets = mNumberPackets; self.mNumberValidFrames = mNumberValidFrames; self.mPrimingFrames = mPrimingFrames; self.mRemainderFrames = mRemainderFrames; self.mPacketDescriptions = mPacketDescriptions }
}
public struct CAFPeakChunk: @unchecked Sendable {
  public var mEditCount: UInt32 = 0
  private var _mPeaks: CAFPositionPeak?; public var mPeaks: CAFPositionPeak { get { _mPeaks ?? CAFPositionPeak() } set { _mPeaks = newValue } }
  public init() {  }
  public init(mEditCount: UInt32, mPeaks: CAFPositionPeak) { self.mEditCount = mEditCount; self.mPeaks = mPeaks }
}
public struct CAFPositionPeak: @unchecked Sendable {
  public var mFrameNumber: UInt64 = 0
  private var _mValue: Float32?; public var mValue: Float32 { get { _mValue ?? _missing() } set { _mValue = newValue } }
  public init() {  }
  public init(mValue: Float32, mFrameNumber: UInt64) { self.mValue = mValue; self.mFrameNumber = mFrameNumber }
}
public struct CAFRegion: @unchecked Sendable {
  public var mFlags: CAFRegionFlags = []
  private var _mMarkers: CAFMarker?; public var mMarkers: CAFMarker { get { _mMarkers ?? CAFMarker() } set { _mMarkers = newValue } }
  public var mNumberMarkers: UInt32 = 0
  public var mRegionID: UInt32 = 0
  public init() {  }
  public init(mRegionID: UInt32, mFlags: CAFRegionFlags, mNumberMarkers: UInt32, mMarkers: CAFMarker) { self.mRegionID = mRegionID; self.mFlags = mFlags; self.mNumberMarkers = mNumberMarkers; self.mMarkers = mMarkers }
}
public struct CAFRegionChunk: @unchecked Sendable {
  public var mNumberRegions: UInt32 = 0
  private var _mRegions: CAFRegion?; public var mRegions: CAFRegion { get { _mRegions ?? CAFRegion() } set { _mRegions = newValue } }
  public var mSMPTE_TimeType: UInt32 = 0
  public init() {  }
  public init(mSMPTE_TimeType: UInt32, mNumberRegions: UInt32, mRegions: CAFRegion) { self.mSMPTE_TimeType = mSMPTE_TimeType; self.mNumberRegions = mNumberRegions; self.mRegions = mRegions }
}
public struct CAFRegionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let loopEnable = CAFRegionFlags(rawValue: 1 << 0)
  public static let playBackward = CAFRegionFlags(rawValue: 1 << 1)
  public static let playForward = CAFRegionFlags(rawValue: 1 << 2)
}
public struct CAFStringID: @unchecked Sendable {
  public var mStringID: UInt32 = 0
  public var mStringStartByteOffset: Int64 = 0
  public init() {  }
  public init(mStringID: UInt32, mStringStartByteOffset: Int64) { self.mStringID = mStringID; self.mStringStartByteOffset = mStringStartByteOffset }
}
public struct CAFStrings: @unchecked Sendable {
  public var mNumEntries: UInt32 = 0
  private var _mStringsIDs: CAFStringID?; public var mStringsIDs: CAFStringID { get { _mStringsIDs ?? CAFStringID() } set { _mStringsIDs = newValue } }
  public init() {  }
  public init(mNumEntries: UInt32, mStringsIDs: CAFStringID) { self.mNumEntries = mNumEntries; self.mStringsIDs = mStringsIDs }
}
public struct CAFUMIDChunk: @unchecked Sendable {
  private var _mBytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)?; public var mBytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) { get { _mBytes ?? _missing() } set { _mBytes = newValue } }
  public init() {  }
  public init(mBytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { self.mBytes = mBytes }
}
public struct CAF_SMPTE_Time: @unchecked Sendable {
  public var mFrames: Int8 = 0
  public var mHours: Int8 = 0
  public var mMinutes: Int8 = 0
  public var mSeconds: Int8 = 0
  public var mSubFrameSampleOffset: UInt32 = 0
  public init() {  }
  public init(mHours: Int8, mMinutes: Int8, mSeconds: Int8, mFrames: Int8, mSubFrameSampleOffset: UInt32) { self.mHours = mHours; self.mMinutes = mMinutes; self.mSeconds = mSeconds; self.mFrames = mFrames; self.mSubFrameSampleOffset = mSubFrameSampleOffset }
}
public struct CAF_UUID_ChunkHeader: @unchecked Sendable {
  private var _mHeader: CAFChunkHeader?; public var mHeader: CAFChunkHeader { get { _mHeader ?? CAFChunkHeader() } set { _mHeader = newValue } }
  private var _mUUID: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)?; public var mUUID: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) { get { _mUUID ?? _missing() } set { _mUUID = newValue } }
  public init() {  }
  public init(mHeader: CAFChunkHeader, mUUID: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { self.mHeader = mHeader; self.mUUID = mUUID }
}
extension AudioConverterPrimeInfo {
}
public struct AudioCodecMagicCookieInfo: @unchecked Sendable {
  public var mMagicCookie: UnsafeRawPointer? = nil
  public var mMagicCookieSize: UInt32 = 0
  public init() {  }
  public init(mMagicCookieSize: UInt32, mMagicCookie: UnsafeRawPointer? = nil) { self.mMagicCookieSize = mMagicCookieSize; self.mMagicCookie = mMagicCookie }
}
public struct AudioCodecPrimeInfo: @unchecked Sendable {
  public var leadingFrames: UInt32 = 0
  public var trailingFrames: UInt32 = 0
  public init() {  }
  public init(leadingFrames: UInt32, trailingFrames: UInt32) { self.leadingFrames = leadingFrames; self.trailingFrames = trailingFrames }
}
public struct AudioSettingsFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let expertParameter = AudioSettingsFlags(rawValue: 1 << 0)
  public static let invisibleParameter = AudioSettingsFlags(rawValue: 1 << 1)
  public static let metaParameter = AudioSettingsFlags(rawValue: 1 << 2)
  public static let userInterfaceParameter = AudioSettingsFlags(rawValue: 1 << 3)
}
public enum CAClockMessage: UInt32, Sendable {
  case armed
  case disarmed
  case propertyChanged
  case startTimeSet
  case started
  case stopped
  case wrongSMPTEFormat
}
public struct CAClockTime: @unchecked Sendable {
  public var format: CAClockTimeFormat = .absoluteSeconds
  public var reserved: UInt32 = 0
  public init() {  }
}
public enum CAClockTimeFormat: UInt32, Sendable {
  case absoluteSeconds
  case beats
  case hostTime
  case smpteSeconds
  case smpteTime
  case samples
  case seconds
}
public struct CATempoMapEntry: @unchecked Sendable {
  public init() {  }
}
public enum CAClockPropertyID: UInt32, Sendable {
  case internalTimebase
  case midiClockDestinations
  case mtcDestinations
  case mtcFreewheelTime
  case meterTrack
  case name
  case smpteFormat
  case smpteOffset
  case sendMIDISPP
  case syncMode
  case syncSource
  case tempoMap
  case timebaseSource
}
public enum CAClockSyncMode: UInt32, Sendable {
  case `internal`
  case midiClockTransport
  case mtcTransport
}
public enum CAClockTimebase: UInt32, Sendable {
  case audioDevice
  case audioOutputUnit
  case hostTime
}
public struct CABarBeatTime: @unchecked Sendable {
  public var bar: Int32 = 0
  public var beat: UInt16 = 0
  public var reserved: UInt16 = 0
  public var subbeat: UInt16 = 0
  public var subbeatDivisor: UInt16 = 0
  public init() {  }
  public init(bar: Int32, beat: UInt16, subbeat: UInt16, subbeatDivisor: UInt16, reserved: UInt16) { self.bar = bar; self.beat = beat; self.subbeat = subbeat; self.subbeatDivisor = subbeatDivisor; self.reserved = reserved }
}
public struct CAMeterTrackEntry: @unchecked Sendable {
  public var meterDenom: UInt16 = 0
  public var meterNumer: UInt16 = 0
  public init() {  }
}
public struct ExtendedControlEvent: @unchecked Sendable {
  public init() {  }
}
public typealias MagicCookieInfo = AudioCodecMagicCookieInfo
public struct AudioUnitNodeConnection: @unchecked Sendable {
  public var destInputNumber: UInt32 = 0
  public var sourceOutputNumber: UInt32 = 0
  public init() {  }
}
public struct AUNodeInteraction: @unchecked Sendable {
  public var nodeInteractionType: UInt32 = 0
  public init() {  }
}
public struct AUNodeRenderCallback: @unchecked Sendable {
  private var _cback: AURenderCallbackStruct?; public var cback: AURenderCallbackStruct { get { _cback ?? AURenderCallbackStruct() } set { _cback = newValue } }
  public init() {  }
}
public struct AUMIDIEventList: @unchecked Sendable {
  public var cable: UInt8 = 0
  public var eventType: AURenderEventType = .MIDI
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil
  public var reserved: UInt8 = 0
  public init() {  }
}
extension AudioConverterOptions {
}
public enum AUSpatialMixerPersonalizedHRTFMode: UInt32, Sendable {
  case auto
  case off
  case on
}
public protocol SpatialAudioExperience {
  static var automatic: AutomaticSpatialAudio { get }
  static var bypassed: BypassedSpatialAudio { get }
  static var fixed: FixedSpatialAudio { get }
  static var headTracked: HeadTrackedSpatialAudio { get }
  static func fixed(soundStageSize: SpatialAudioExperiences.SoundStageSize) -> Self
  static func headTracked(_ a: SpatialAudioExperiences.AnchoringStrategy, soundStageSize: SpatialAudioExperiences.SoundStageSize) -> Self
}
public struct AutomaticSpatialAudio: @unchecked Sendable {
  init() {}
}
public struct BypassedSpatialAudio: @unchecked Sendable {
  init() {}
}
public struct FixedSpatialAudio: @unchecked Sendable {
  public var soundStageSize: SpatialAudioExperiences.SoundStageSize = .automatic
  init() {}
}
public struct HeadTrackedSpatialAudio: @unchecked Sendable {
  public var anchoringStrategy: SpatialAudioExperiences.AnchoringStrategy = .automatic
  public var soundStageSize: SpatialAudioExperiences.SoundStageSize = .automatic
  init() {}
}
public enum AUAudioMixRenderingStyle: UInt32, Sendable {
  case audioMixRenderingStyle_Cinematic
  case audioMixRenderingStyle_CinematicBackgroundStem
  case audioMixRenderingStyle_CinematicForegroundStem
  case audioMixRenderingStyle_InFrame
  case audioMixRenderingStyle_InFrameBackgroundStem
  case audioMixRenderingStyle_InFrameForegroundStem
  case audioMixRenderingStyle_Standard
  case audioMixRenderingStyle_Studio
  case audioMixRenderingStyle_StudioBackgroundStem
  case audioMixRenderingStyle_StudioForegroundStem
}
public enum SpatialAudioExperiences: Sendable {
}
extension SpatialAudioExperiences { public enum AnchoringStrategy: Sendable {
  case automatic
  case front
  case scene(identifier: String)
} }
extension SpatialAudioExperiences { public enum SoundStageSize: Sendable {
  case automatic
  case large
  case medium
  case small
} }
// let AUEventSampleTimeImmediate: AUEventSampleTime
public let kAUPresetNumberKey: String = "kAUPresetNumberKey"
public let kAUPresetCPULoadKey: String = "kAUPresetCPULoadKey"
public let kAUPresetDataKey: String = "kAUPresetDataKey"
public let kAUPresetElementNameKey: String = "kAUPresetElementNameKey"
public let kAUPresetExternalFileRefs: String = "kAUPresetExternalFileRefs"
public let kAUPresetMASDataKey: String = "kAUPresetMASDataKey"
public let kAUPresetManufacturerKey: String = "kAUPresetManufacturerKey"
public let kAUPresetNameKey: String = "kAUPresetNameKey"
public let kAUPresetPartKey: String = "kAUPresetPartKey"
public let kAUPresetRenderQualityKey: String = "kAUPresetRenderQualityKey"
public let kAUPresetSubtypeKey: String = "kAUPresetSubtypeKey"
public let kAUPresetTypeKey: String = "kAUPresetTypeKey"
public let kAUPresetVSTDataKey: String = "kAUPresetVSTDataKey"
public let kAUPresetVSTPresetKey: String = "kAUPresetVSTPresetKey"
public let kAUPresetVersionKey: String = "kAUPresetVersionKey"
public func AudioUnitExtensionCopyComponentList(_ a: CFString) -> Unmanaged<CFArray>? { _idle(); return nil }
public func AudioUnitExtensionSetComponentList(_ a: CFString, _ b: CFArray?) -> OSStatus { _idle(); return -4 }
public let kAudioComponentErr_DuplicateDescription: OSStatus = 0
public let kAudioComponentErr_InitializationTimedOut: OSStatus = 0
public let kAudioComponentErr_InvalidFormat: OSStatus = 0
public let kAudioComponentErr_NotPermitted: OSStatus = 0
public let kAudioComponentErr_TooManyInstances: OSStatus = 0
public let kAudioComponentErr_UnsupportedType: OSStatus = 0
public let kAudioComponentValidationParameter_LoadOutOfProcess: String = "kAudioComponentValidationParameter_LoadOutOfProcess"
public let kAudioComponentConfigurationInfo_ValidationResult: String = "kAudioComponentConfigurationInfo_ValidationResult"
nonisolated(unsafe) public let kAudioComponentInstanceInvalidationNotification: CFString = "kAudioComponentInstanceInvalidationNotification"
nonisolated(unsafe) public let kAudioComponentRegistrationsChangedNotification: CFString = "kAudioComponentRegistrationsChangedNotification"
public let kAudioComponentValidationParameter_ForceValidation: String = "kAudioComponentValidationParameter_ForceValidation"
public let kAudioComponentValidationParameter_TimeOut: String = "kAudioComponentValidationParameter_TimeOut"
public func AudioUnitProcess(_ a: AudioUnit, _ b: UnsafeMutablePointer<AudioUnitRenderActionFlags>?, _ c: UnsafePointer<AudioTimeStamp>, _ d: UInt32, _ e: UnsafeMutablePointer<AudioBufferList>) -> OSStatus { _idle(); return -4 }
public func AudioUnitProcessMultiple(_ a: AudioUnit, _ b: UnsafeMutablePointer<AudioUnitRenderActionFlags>?, _ c: UnsafePointer<AudioTimeStamp>, _ d: UInt32, _ e: UInt32, _ f: UnsafeMutablePointer<UnsafePointer<AudioBufferList>>, _ g: UInt32, _ h: UnsafeMutablePointer<UnsafeMutablePointer<AudioBufferList>>) -> OSStatus { _idle(); return -4 }
public func AudioUnitScheduleParameters(_ a: AudioUnit, _ b: UnsafePointer<AudioUnitParameterEvent>, _ c: UInt32) -> OSStatus { _idle(); return -4 }
public func AUParameterFormatValue(_ a: Float64, _ b: UnsafePointer<AudioUnitParameter>, _ c: UnsafeMutablePointer<CChar>, _ d: UInt32) -> UnsafeMutablePointer<CChar> { _missing("AUParameterFormatValue") }
public let kAudioUnitConfigurationInfo_BusCountWritable: String = "kAudioUnitConfigurationInfo_BusCountWritable"
public let kAudioUnitConfigurationInfo_ChannelConfigurations: String = "kAudioUnitConfigurationInfo_ChannelConfigurations"
public let kAudioUnitConfigurationInfo_HasCustomView: String = "kAudioUnitConfigurationInfo_HasCustomView"
public let kAudioUnitConfigurationInfo_IconURL: String = "kAudioUnitConfigurationInfo_IconURL"
public let kAudioUnitConfigurationInfo_InitialInputs: String = "kAudioUnitConfigurationInfo_InitialInputs"
public let kAudioUnitConfigurationInfo_InitialOutputs: String = "kAudioUnitConfigurationInfo_InitialOutputs"
public let kAudioUnitConfigurationInfo_SupportedChannelLayoutTags: String = "kAudioUnitConfigurationInfo_SupportedChannelLayoutTags"
public func GetAudioUnitParameterDisplayType(_ a: AudioUnitParameterOptions) -> AudioUnitParameterOptions { _idle(); return [] }
public func SetAudioUnitParameterDisplayType(_ a: AudioUnitParameterOptions, _ b: AudioUnitParameterOptions) -> AudioUnitParameterOptions { _idle(); return [] }
public let kAudioUnitType_HeadTrackingBinauralRenderer: UInt32 = 0
public let kAudioUnitSubType_DefaultOutput: UInt32 = 0
public let kAudioUnitSubType_HALOutput: UInt32 = 0
public let kAudioUnitSubType_SystemOutput: UInt32 = 0
public let kAudioUnitClumpID_System: Int = 0
// let kAudioUnitOfflineProperty_InputSize: AudioUnitPropertyID
// let kAudioUnitOfflineProperty_OutputSize: AudioUnitPropertyID
// let kAudioUnitOfflineProperty_PreflightName: AudioUnitPropertyID
// let kAudioUnitOfflineProperty_PreflightRequirements: AudioUnitPropertyID
// let kAudioUnitOfflineProperty_StartOffset: AudioUnitPropertyID
// let kAUGroupParameterID_AllNotesOff: AudioUnitParameterID
// let kAUGroupParameterID_AllSoundOff: AudioUnitParameterID
// let kAUGroupParameterID_ChannelPressure: AudioUnitParameterID
// let kAUGroupParameterID_DataEntry: AudioUnitParameterID
// let kAUGroupParameterID_DataEntry_LSB: AudioUnitParameterID
// let kAUGroupParameterID_Expression: AudioUnitParameterID
// let kAUGroupParameterID_Expression_LSB: AudioUnitParameterID
// let kAUGroupParameterID_Foot: AudioUnitParameterID
// let kAUGroupParameterID_Foot_LSB: AudioUnitParameterID
// let kAUGroupParameterID_KeyPressure: AudioUnitParameterID
// let kAUGroupParameterID_KeyPressure_FirstKey: AudioUnitParameterID
// let kAUGroupParameterID_KeyPressure_LastKey: AudioUnitParameterID
// let kAUGroupParameterID_ModWheel: AudioUnitParameterID
// let kAUGroupParameterID_ModWheel_LSB: AudioUnitParameterID
// let kAUGroupParameterID_Pan: AudioUnitParameterID
// let kAUGroupParameterID_Pan_LSB: AudioUnitParameterID
// let kAUGroupParameterID_PitchBend: AudioUnitParameterID
// let kAUGroupParameterID_ResetAllControllers: AudioUnitParameterID
// let kAUGroupParameterID_Sostenuto: AudioUnitParameterID
// let kAUGroupParameterID_Sustain: AudioUnitParameterID
// let kAUGroupParameterID_Volume: AudioUnitParameterID
// let kAUGroupParameterID_Volume_LSB: AudioUnitParameterID
public let kAudioUnitAddPropertyListenerSelect: Int = 0
public let kAudioUnitAddRenderNotifySelect: Int = 0
public let kAudioUnitComplexRenderSelect: Int = 0
public let kAudioUnitGetParameterSelect: Int = 0
public let kAudioUnitGetPropertyInfoSelect: Int = 0
public let kAudioUnitGetPropertySelect: Int = 0
public let kAudioUnitInitializeSelect: Int = 0
public let kAudioUnitProcessMultipleSelect: Int = 0
public let kAudioUnitProcessSelect: Int = 0
public let kAudioUnitRange: Int = 0
public let kAudioUnitRemovePropertyListenerSelect: Int = 0
public let kAudioUnitRemovePropertyListenerWithUserDataSelect: Int = 0
public let kAudioUnitRemoveRenderNotifySelect: Int = 0
public let kAudioUnitRenderSelect: Int = 0
public let kAudioUnitResetSelect: Int = 0
public let kAudioUnitScheduleParametersSelect: Int = 0
public let kAudioUnitSetParameterSelect: Int = 0
public let kAudioUnitSetPropertySelect: Int = 0
public let kAudioUnitUninitializeSelect: Int = 0
public let kAudioUnitSubType_HRTFPanner: UInt32 = 0
public let kAudioUnitSubType_SoundFieldPanner: UInt32 = 0
public let kAudioUnitSubType_SphericalHeadPanner: UInt32 = 0
public let kAudioUnitSubType_VectorPanner: UInt32 = 0
public let kAudioUnitSubType_NetReceive: UInt32 = 0
public let kAudioUnitSubType_TimePitch: UInt32 = 0
public let kAudioUnitSampleRateConverterComplexity_Linear: UInt32 = 0
public let kAudioUnitSampleRateConverterComplexity_Mastering: UInt32 = 0
public let kAudioUnitSampleRateConverterComplexity_Normal: UInt32 = 0
// let kAudioUnitScope_Global: AudioUnitScope
// let kAudioUnitScope_Group: AudioUnitScope
// let kAudioUnitScope_Input: AudioUnitScope
// let kAudioUnitScope_Layer: AudioUnitScope
// let kAudioUnitScope_LayerItem: AudioUnitScope
// let kAudioUnitScope_Note: AudioUnitScope
// let kAudioUnitScope_Output: AudioUnitScope
// let kAudioUnitScope_Part: AudioUnitScope
public let kAudioUnitSRCAlgorithm_MediumQuality: UInt32 = 0
public let kAudioUnitSRCAlgorithm_Polyphase: UInt32 = 0
public let kAudioUnitParameterName_Full: Int = 0
public let kAudioUnitParameterFlag_Global: Int = 0
public let kAudioUnitParameterFlag_Group: Int = 0
public let kAudioUnitParameterFlag_Input: Int = 0
public let kAudioUnitParameterFlag_Output: Int = 0
// let kMultibandFilter_Bandwidth1: AudioUnitParameterID
// let kMultibandFilter_Bandwidth2: AudioUnitParameterID
// let kMultibandFilter_Bandwidth3: AudioUnitParameterID
// let kMultibandFilter_CenterFreq1: AudioUnitParameterID
// let kMultibandFilter_CenterFreq2: AudioUnitParameterID
// let kMultibandFilter_CenterFreq3: AudioUnitParameterID
// let kMultibandFilter_CenterGain1: AudioUnitParameterID
// let kMultibandFilter_CenterGain2: AudioUnitParameterID
// let kMultibandFilter_CenterGain3: AudioUnitParameterID
// let kMultibandFilter_HighFilterType: AudioUnitParameterID
// let kMultibandFilter_HighFrequency: AudioUnitParameterID
// let kMultibandFilter_HighGain: AudioUnitParameterID
// let kMultibandFilter_LowFilterType: AudioUnitParameterID
// let kMultibandFilter_LowFrequency: AudioUnitParameterID
// let kMultibandFilter_LowGain: AudioUnitParameterID
// let kAudioOfflineUnitProperty_InputSize: AudioUnitPropertyID
// let kAudioOfflineUnitProperty_OutputSize: AudioUnitPropertyID
// let kAudioUnitProperty_BusCount: AudioUnitPropertyID
// let kAudioUnitProperty_CurrentPreset: AudioUnitPropertyID
// let kAudioUnitProperty_MIDIControlMapping: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterValueName: AudioUnitPropertyID
// let kAudioUnitProperty_SRCAlgorithm: AudioUnitPropertyID
public let kAudioUnitParameterFlag_HasName: Int = 0
// let kAudioUnitProperty_CurrentPlayTime: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduleAudioSlice: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduleStartTimeStamp: AudioUnitPropertyID
public let kOfflinePreflight_NotRequired: Int = 0
public let kOfflinePreflight_Optional: Int = 0
public let kOfflinePreflight_Required: Int = 0
// let kAudioUnitMigrateProperty_FromPlugin: AudioUnitPropertyID
// let kAudioUnitMigrateProperty_OldAutomation: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduledFileBufferSizeFrames: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduledFileIDs: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduledFileNumberBuffers: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduledFilePrime: AudioUnitPropertyID
// let kAudioUnitProperty_ScheduledFileRegion: AudioUnitPropertyID
// let kAUParameterListener_AnyParameter: AudioUnitParameterID
public let kAudioComponentErr_InstanceInvalidated: OSStatus = 0
public let kAudioComponentErr_InstanceTimedOut: OSStatus = 0
public let kOtherPluginFormat_AU: UInt32 = 0
public let kOtherPluginFormat_Undefined: UInt32 = 0
public let kOtherPluginFormat_kMAS: UInt32 = 0
public let kOtherPluginFormat_kVST: UInt32 = 0
public let kRenderQuality_High: Int = 0
public let kRenderQuality_Low: Int = 0
public let kRenderQuality_Max: Int = 0
public let kRenderQuality_Medium: Int = 0
public let kRenderQuality_Min: Int = 0
// let kAudioUnitProperty_ElementCount: AudioUnitPropertyID
// let kAudioUnitProperty_SupportedNumChannels: AudioUnitPropertyID
// let kAudioUnitProperty_AudioChannelLayout: AudioUnitPropertyID
// let kAudioUnitProperty_AudioUnitMIDIProtocol: AudioUnitPropertyID
// let kAudioUnitProperty_AUHostIdentifier: AudioUnitPropertyID
// let kAudioUnitProperty_BypassEffect: AudioUnitPropertyID
// let kAudioUnitProperty_ClassInfo: AudioUnitPropertyID
// let kAudioUnitProperty_ClassInfoFromDocument: AudioUnitPropertyID
// let kAudioUnitProperty_CocoaUI: AudioUnitPropertyID
// let kAudioUnitProperty_ContextName: AudioUnitPropertyID
// let kAudioUnitProperty_CPULoad: AudioUnitPropertyID
// let kAudioUnitProperty_DependentParameters: AudioUnitPropertyID
// let kAudioUnitProperty_ElementName: AudioUnitPropertyID
// let kAudioUnitProperty_FactoryPresets: AudioUnitPropertyID
// let kAudioUnitProperty_FastDispatch: AudioUnitPropertyID
// let kAudioUnitProperty_FrequencyResponse: AudioUnitPropertyID
// let kAudioUnitProperty_GetUIComponentList: AudioUnitPropertyID
// let kAudioUnitProperty_HostCallbacks: AudioUnitPropertyID
// let kAudioUnitProperty_HostMIDIProtocol: AudioUnitPropertyID
// let kAudioUnitProperty_IconLocation: AudioUnitPropertyID
// let kAudioUnitProperty_InPlaceProcessing: AudioUnitPropertyID
// let kAudioUnitProperty_InputSamplesInOutput: AudioUnitPropertyID
// let kAudioUnitProperty_LastRenderError: AudioUnitPropertyID
// let kAudioUnitProperty_LastRenderSampleTime: AudioUnitPropertyID
// let kAudioUnitProperty_Latency: AudioUnitPropertyID
// let kAudioUnitProperty_LoadedOutOfProcess: AudioUnitPropertyID
// let kAudioUnitProperty_MakeConnection: AudioUnitPropertyID
// let kAudioUnitProperty_MIDIOutputBufferSizeHint: AudioUnitPropertyID
// let kAudioUnitProperty_MIDIOutputCallback: AudioUnitPropertyID
// let kAudioUnitProperty_MIDIOutputCallbackInfo: AudioUnitPropertyID
// let kAudioUnitProperty_MIDIOutputEventListCallback: AudioUnitPropertyID
// let kAudioUnitProperty_MaximumFramesPerSlice: AudioUnitPropertyID
// let kAudioUnitProperty_NickName: AudioUnitPropertyID
// let kAudioUnitProperty_OfflineRender: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterClumpName: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterHistoryInfo: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterIDName: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterInfo: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterList: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterStringFromValue: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterValueFromString: AudioUnitPropertyID
// let kAudioUnitProperty_ParameterValueStrings: AudioUnitPropertyID
// let kAudioUnitProperty_ParametersForOverview: AudioUnitPropertyID
// let kAudioUnitProperty_PresentPreset: AudioUnitPropertyID
// let kAudioUnitProperty_PresentationLatency: AudioUnitPropertyID
// let kAudioUnitProperty_RenderQuality: AudioUnitPropertyID
// let kAudioUnitProperty_RequestViewController: AudioUnitPropertyID
// let kAudioUnitProperty_SampleRate: AudioUnitPropertyID
// let kAudioUnitProperty_SetExternalBuffer: AudioUnitPropertyID
// let kAudioUnitProperty_SetRenderCallback: AudioUnitPropertyID
// let kAudioUnitProperty_StreamFormat: AudioUnitPropertyID
// let kAudioUnitProperty_ShouldAllocateBuffer: AudioUnitPropertyID
// let kAudioUnitProperty_SupportedChannelLayoutTags: AudioUnitPropertyID
// let kAudioUnitProperty_SupportsMPE: AudioUnitPropertyID
// let kAudioUnitProperty_TailTime: AudioUnitPropertyID
public let kAudioUnitSubType_3DMixer: UInt32 = 0
public let kAudioUnitSubType_StereoMixer: UInt32 = 0
// let kSpatialMixerParam_Azimuth: AudioUnitParameterID
// let kSpatialMixerParam_Distance: AudioUnitParameterID
// let kSpatialMixerParam_Elevation: AudioUnitParameterID
// let kSpatialMixerParam_Enable: AudioUnitParameterID
// let kSpatialMixerParam_Gain: AudioUnitParameterID
// let kSpatialMixerParam_GlobalReverbGain: AudioUnitParameterID
// let kSpatialMixerParam_MaxGain: AudioUnitParameterID
// let kSpatialMixerParam_MinGain: AudioUnitParameterID
// let kSpatialMixerParam_ObstructionAttenuation: AudioUnitParameterID
// let kSpatialMixerParam_OcclusionAttenuation: AudioUnitParameterID
// let kSpatialMixerParam_PlaybackRate: AudioUnitParameterID
// let kSpatialMixerParam_ReverbBlend: AudioUnitParameterID
// let kSpatialMixerParam_HeadPitch: AudioUnitParameterID
// let kSpatialMixerParam_HeadRoll: AudioUnitParameterID
// let kSpatialMixerParam_HeadYaw: AudioUnitParameterID
// let kPannerParam_Azimuth: AudioUnitParameterID
// let kPannerParam_CoordScale: AudioUnitParameterID
// let kPannerParam_Distance: AudioUnitParameterID
// let kPannerParam_Elevation: AudioUnitParameterID
// let kPannerParam_Gain: AudioUnitParameterID
// let kPannerParam_RefDistance: AudioUnitParameterID
// let kMatrixMixerParam_Enable: AudioUnitParameterID
// let kMatrixMixerParam_PostAveragePower: AudioUnitParameterID
// let kMatrixMixerParam_PostAveragePowerLinear: AudioUnitParameterID
// let kMatrixMixerParam_PostPeakHoldLevel: AudioUnitParameterID
// let kMatrixMixerParam_PostPeakHoldLevelLinear: AudioUnitParameterID
// let kMatrixMixerParam_PreAveragePower: AudioUnitParameterID
// let kMatrixMixerParam_PreAveragePowerLinear: AudioUnitParameterID
// let kMatrixMixerParam_PrePeakHoldLevel: AudioUnitParameterID
// let kMatrixMixerParam_PrePeakHoldLevelLinear: AudioUnitParameterID
// let kMatrixMixerParam_Volume: AudioUnitParameterID
// let kMultiChannelMixerParam_Enable: AudioUnitParameterID
// let kMultiChannelMixerParam_Pan: AudioUnitParameterID
// let kMultiChannelMixerParam_PostAveragePower: AudioUnitParameterID
// let kMultiChannelMixerParam_PostPeakHoldLevel: AudioUnitParameterID
// let kMultiChannelMixerParam_PreAveragePower: AudioUnitParameterID
// let kMultiChannelMixerParam_PrePeakHoldLevel: AudioUnitParameterID
// let kMultiChannelMixerParam_Volume: AudioUnitParameterID
// let kAudioUnitProperty_ReverbRoomType: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerAttenuationCurve: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerDistanceParams: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerRenderingFlags: AudioUnitPropertyID
// let kAudioUnitProperty_SpatializationAlgorithm: AudioUnitPropertyID
// let kAudioUnitProperty_UsesInternalReverb: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerOutputType: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerPointSourceInHeadMode: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerSourceMode: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerAnyInputIsUsingPersonalizedHRTF: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerEnableHeadTracking: AudioUnitPropertyID
// let kAudioUnitProperty_SpatialMixerPersonalizedHRTFMode: AudioUnitPropertyID
// let kStereoMixerParam_Pan: AudioUnitParameterID
// let kStereoMixerParam_PostAveragePower: AudioUnitParameterID
// let kStereoMixerParam_PostPeakHoldLevel: AudioUnitParameterID
// let kStereoMixerParam_PreAveragePower: AudioUnitParameterID
// let kStereoMixerParam_PrePeakHoldLevel: AudioUnitParameterID
// let kStereoMixerParam_Volume: AudioUnitParameterID
// let kAudioUnitProperty_InputAnchorTimeStamp: AudioUnitPropertyID
// let kAudioUnitProperty_MatrixDimensions: AudioUnitPropertyID
// let kAudioUnitProperty_MatrixLevels: AudioUnitPropertyID
// let kAudioUnitProperty_MeterClipping: AudioUnitPropertyID
// let kAudioUnitProperty_MeteringMode: AudioUnitPropertyID
// let k3DMixerParam_Azimuth: AudioUnitParameterID
// let k3DMixerParam_Distance: AudioUnitParameterID
// let k3DMixerParam_Elevation: AudioUnitParameterID
// let k3DMixerParam_Enable: AudioUnitParameterID
// let k3DMixerParam_Gain: AudioUnitParameterID
// let k3DMixerParam_GlobalReverbGain: AudioUnitParameterID
// let k3DMixerParam_MaxGain: AudioUnitParameterID
// let k3DMixerParam_MinGain: AudioUnitParameterID
// let k3DMixerParam_ObstructionAttenuation: AudioUnitParameterID
// let k3DMixerParam_OcclusionAttenuation: AudioUnitParameterID
// let k3DMixerParam_PlaybackRate: AudioUnitParameterID
// let k3DMixerParam_PostAveragePower: AudioUnitParameterID
// let k3DMixerParam_PostPeakHoldLevel: AudioUnitParameterID
// let k3DMixerParam_PreAveragePower: AudioUnitParameterID
// let k3DMixerParam_PrePeakHoldLevel: AudioUnitParameterID
// let k3DMixerParam_ReverbBlend: AudioUnitParameterID
// let k3DMixerParam_BusEnable: AudioUnitParameterID
// let k3DMixerParam_DryWetReverbBlend: AudioUnitParameterID
// let k3DMixerParam_GlobalReverbGainInDecibels: AudioUnitParameterID
// let k3DMixerParam_MaxGainInDecibels: AudioUnitParameterID
// let k3DMixerParam_MinGainInDecibels: AudioUnitParameterID
// let k3DMixerParam_ObstructionAttenuationInDecibels: AudioUnitParameterID
// let k3DMixerParam_OcclusionAttenuationInDecibels: AudioUnitParameterID
// let kParametricEQParam_CenterFreq: AudioUnitParameterID
// let kParametricEQParam_Gain: AudioUnitParameterID
// let kParametricEQParam_Q: AudioUnitParameterID
// let kGraphicEQParam_NumberOfBands: AudioUnitParameterID
// let kLimiterParam_AttackTime: AudioUnitParameterID
// let kLimiterParam_DecayTime: AudioUnitParameterID
// let kLimiterParam_PreGain: AudioUnitParameterID
// let kDynamicsProcessorParam_AttackTime: AudioUnitParameterID
// let kDynamicsProcessorParam_CompressionAmount: AudioUnitParameterID
// let kDynamicsProcessorParam_ExpansionRatio: AudioUnitParameterID
// let kDynamicsProcessorParam_ExpansionThreshold: AudioUnitParameterID
// let kDynamicsProcessorParam_HeadRoom: AudioUnitParameterID
// let kDynamicsProcessorParam_InputAmplitude: AudioUnitParameterID
// let kDynamicsProcessorParam_MasterGain: AudioUnitParameterID
// let kDynamicsProcessorParam_OutputAmplitude: AudioUnitParameterID
// let kDynamicsProcessorParam_ReleaseTime: AudioUnitParameterID
// let kDynamicsProcessorParam_Threshold: AudioUnitParameterID
// let kDynamicsProcessorParam_OverallGain: AudioUnitParameterID
public let kNumberOfResponseFrequencies: Int = 0
public let kAudioUnitSubType_AUFilter: UInt32 = 0
public let kAudioUnitSubType_GraphicEQ: UInt32 = 0
public let kAudioUnitSubType_MatrixReverb: UInt32 = 0
public let kAudioUnitSubType_MultiBandCompressor: UInt32 = 0
public let kAudioUnitSubType_NetSend: UInt32 = 0
public let kAudioUnitSubType_Pitch: UInt32 = 0
public let kAudioUnitSubType_RogerBeep: UInt32 = 0
// let kBandpassParam_Bandwidth: AudioUnitParameterID
// let kBandpassParam_CenterFrequency: AudioUnitParameterID
// let kHipassParam_CutoffFrequency: AudioUnitParameterID
// let kHipassParam_Resonance: AudioUnitParameterID
// let kLowPassParam_CutoffFrequency: AudioUnitParameterID
// let kLowPassParam_Resonance: AudioUnitParameterID
// let kAULowShelfParam_CutoffFrequency: AudioUnitParameterID
// let kAULowShelfParam_Gain: AudioUnitParameterID
// let kHighShelfParam_CutOffFrequency: AudioUnitParameterID
// let kHighShelfParam_Gain: AudioUnitParameterID
public let kAUNBandEQFilterType_2ndOrderButterworthHighPass: Int = 0
public let kAUNBandEQFilterType_2ndOrderButterworthLowPass: Int = 0
public let kAUNBandEQFilterType_BandPass: Int = 0
public let kAUNBandEQFilterType_BandStop: Int = 0
public let kAUNBandEQFilterType_HighShelf: Int = 0
public let kAUNBandEQFilterType_LowShelf: Int = 0
public let kAUNBandEQFilterType_Parametric: Int = 0
public let kAUNBandEQFilterType_ResonantHighPass: Int = 0
public let kAUNBandEQFilterType_ResonantHighShelf: Int = 0
public let kAUNBandEQFilterType_ResonantLowPass: Int = 0
public let kAUNBandEQFilterType_ResonantLowShelf: Int = 0
public let kNumAUNBandEQFilterTypes: Int = 0
// let kAUNBandEQProperty_BiquadCoefficients: AudioUnitPropertyID
// let kAUNBandEQProperty_MaxNumberOfBands: AudioUnitPropertyID
// let kAUNBandEQProperty_NumberOfBands: AudioUnitPropertyID
// let kAUNBandEQParam_Bandwidth: AudioUnitParameterID
// let kAUNBandEQParam_BypassBand: AudioUnitParameterID
// let kAUNBandEQParam_FilterType: AudioUnitParameterID
// let kAUNBandEQParam_Frequency: AudioUnitParameterID
// let kAUNBandEQParam_Gain: AudioUnitParameterID
// let kAUNBandEQParam_GlobalGain: AudioUnitParameterID
public let kAudioUnitSubType_AUSoundIsolation: UInt32 = 0
// let kReverbParam_DryWetMix: AudioUnitParameterID
// let kReverbParam_LargeBrightness: AudioUnitParameterID
// let kReverbParam_LargeDelay: AudioUnitParameterID
// let kReverbParam_LargeDelayRange: AudioUnitParameterID
// let kReverbParam_LargeDensity: AudioUnitParameterID
// let kReverbParam_LargeSize: AudioUnitParameterID
// let kReverbParam_ModulationDepth: AudioUnitParameterID
// let kReverbParam_ModulationRate: AudioUnitParameterID
// let kReverbParam_PreDelay: AudioUnitParameterID
// let kReverbParam_SmallBrightness: AudioUnitParameterID
// let kReverbParam_SmallDelayRange: AudioUnitParameterID
// let kReverbParam_SmallDensity: AudioUnitParameterID
// let kReverbParam_SmallLargeMix: AudioUnitParameterID
// let kReverbParam_SmallSize: AudioUnitParameterID
// let kDistortionParam_CubicTerm: AudioUnitParameterID
// let kDistortionParam_Decay: AudioUnitParameterID
// let kDistortionParam_Decimation: AudioUnitParameterID
// let kDistortionParam_DecimationMix: AudioUnitParameterID
// let kDistortionParam_Delay: AudioUnitParameterID
// let kDistortionParam_DelayMix: AudioUnitParameterID
// let kDistortionParam_FinalMix: AudioUnitParameterID
// let kDistortionParam_LinearTerm: AudioUnitParameterID
// let kDistortionParam_PolynomialMix: AudioUnitParameterID
// let kDistortionParam_RingModBalance: AudioUnitParameterID
// let kDistortionParam_RingModFreq1: AudioUnitParameterID
// let kDistortionParam_RingModFreq2: AudioUnitParameterID
// let kDistortionParam_RingModMix: AudioUnitParameterID
// let kDistortionParam_Rounding: AudioUnitParameterID
// let kDistortionParam_SoftClipGain: AudioUnitParameterID
// let kDistortionParam_SquaredTerm: AudioUnitParameterID
// let kReverbParam_FilterBandwidth: AudioUnitParameterID
// let kReverbParam_FilterEnable: AudioUnitParameterID
// let kReverbParam_FilterFrequency: AudioUnitParameterID
// let kReverbParam_FilterGain: AudioUnitParameterID
// let kReverbParam_FilterType: AudioUnitParameterID
// let kReverb2Param_DecayTimeAt0Hz: AudioUnitParameterID
// let kReverb2Param_DecayTimeAtNyquist: AudioUnitParameterID
// let kReverb2Param_DryWetMix: AudioUnitParameterID
// let kReverb2Param_Gain: AudioUnitParameterID
// let kReverb2Param_MaxDelayTime: AudioUnitParameterID
// let kReverb2Param_MinDelayTime: AudioUnitParameterID
// let kReverb2Param_RandomizeReflections: AudioUnitParameterID
// let kVarispeedParam_PlaybackCents: AudioUnitParameterID
// let kVarispeedParam_PlaybackRate: AudioUnitParameterID
// let kDelayParam_DelayTime: AudioUnitParameterID
// let kDelayParam_Feedback: AudioUnitParameterID
// let kDelayParam_LopassCutoff: AudioUnitParameterID
// let kDelayParam_WetDryMix: AudioUnitParameterID
// let kMultibandCompressorParam_AttackTime: AudioUnitParameterID
// let kMultibandCompressorParam_CompressionAmount1: AudioUnitParameterID
// let kMultibandCompressorParam_CompressionAmount2: AudioUnitParameterID
// let kMultibandCompressorParam_CompressionAmount3: AudioUnitParameterID
// let kMultibandCompressorParam_CompressionAmount4: AudioUnitParameterID
// let kMultibandCompressorParam_Crossover1: AudioUnitParameterID
// let kMultibandCompressorParam_Crossover2: AudioUnitParameterID
// let kMultibandCompressorParam_Crossover3: AudioUnitParameterID
// let kMultibandCompressorParam_EQ1: AudioUnitParameterID
// let kMultibandCompressorParam_EQ2: AudioUnitParameterID
// let kMultibandCompressorParam_EQ3: AudioUnitParameterID
// let kMultibandCompressorParam_EQ4: AudioUnitParameterID
// let kMultibandCompressorParam_Headroom1: AudioUnitParameterID
// let kMultibandCompressorParam_Headroom2: AudioUnitParameterID
// let kMultibandCompressorParam_Headroom3: AudioUnitParameterID
// let kMultibandCompressorParam_Headroom4: AudioUnitParameterID
// let kMultibandCompressorParam_InputAmplitude1: AudioUnitParameterID
// let kMultibandCompressorParam_InputAmplitude2: AudioUnitParameterID
// let kMultibandCompressorParam_InputAmplitude3: AudioUnitParameterID
// let kMultibandCompressorParam_InputAmplitude4: AudioUnitParameterID
// let kMultibandCompressorParam_OutputAmplitude1: AudioUnitParameterID
// let kMultibandCompressorParam_OutputAmplitude2: AudioUnitParameterID
// let kMultibandCompressorParam_OutputAmplitude3: AudioUnitParameterID
// let kMultibandCompressorParam_OutputAmplitude4: AudioUnitParameterID
// let kMultibandCompressorParam_Postgain: AudioUnitParameterID
// let kMultibandCompressorParam_Pregain: AudioUnitParameterID
// let kMultibandCompressorParam_ReleaseTime: AudioUnitParameterID
// let kMultibandCompressorParam_Threshold1: AudioUnitParameterID
// let kMultibandCompressorParam_Threshold2: AudioUnitParameterID
// let kMultibandCompressorParam_Threshold3: AudioUnitParameterID
// let kMultibandCompressorParam_Threshold4: AudioUnitParameterID
// let kAudioUnitProperty_DeferredRendererExtraLatency: AudioUnitPropertyID
// let kAudioUnitProperty_DeferredRendererPullSize: AudioUnitPropertyID
// let kAudioUnitProperty_DeferredRendererWaitFrames: AudioUnitPropertyID
// let kSampleDelayParam_DelayFrames: AudioUnitParameterID
// let kNewTimePitchParam_EnablePeakLocking: AudioUnitParameterID
// let kNewTimePitchParam_Overlap: AudioUnitParameterID
// let kNewTimePitchParam_Pitch: AudioUnitParameterID
// let kNewTimePitchParam_Rate: AudioUnitParameterID
// let kNewTimePitchParam_EnableSpectralCoherence: AudioUnitParameterID
// let kNewTimePitchParam_EnableTransientPreservation: AudioUnitParameterID
// let kNewTimePitchParam_Smoothness: AudioUnitParameterID
// let kTimePitchParam_EffectBlend: AudioUnitParameterID
// let kTimePitchParam_Pitch: AudioUnitParameterID
// let kTimePitchParam_Rate: AudioUnitParameterID
// let kAudioOutputUnitProperty_ChannelMap: AudioUnitPropertyID
// let kAudioOutputUnitProperty_CurrentDevice: AudioUnitPropertyID
// let kAudioOutputUnitProperty_EnableIO: AudioUnitPropertyID
// let kAudioOutputUnitProperty_HasIO: AudioUnitPropertyID
// let kAudioOutputUnitProperty_SetInputCallback: AudioUnitPropertyID
// let kAudioOutputUnitProperty_StartTime: AudioUnitPropertyID
// let kAudioOutputUnitProperty_StartTimestampsAtZero: AudioUnitPropertyID
// let kAudioOutputUnitProperty_IsRunning: AudioUnitPropertyID
// let kAudioOutputUnitProperty_MIDICallbacks: AudioUnitPropertyID
// let kAudioOutputUnitProperty_HostReceivesRemoteControlEvents: AudioUnitPropertyID
// let kAudioOutputUnitProperty_RemoteControlToHost: AudioUnitPropertyID
// let kAudioOutputUnitProperty_HostTransportState: AudioUnitPropertyID
// let kAudioOutputUnitProperty_NodeComponentDescription: AudioUnitPropertyID
// let kAudioUnitProperty_IsInterAppConnected: AudioUnitPropertyID
// let kAudioUnitProperty_PeerURL: AudioUnitPropertyID
// let kAudioUnitProperty_RemoteControlEventListener: AudioUnitPropertyID
// let kHALOutputParam_Volume: AudioUnitParameterID
// let kAUNetReceiveProperty_Hostname: AudioUnitPropertyID
// let kAUNetReceiveProperty_Password: AudioUnitPropertyID
// let kAUNetSendProperty_Disconnect: AudioUnitPropertyID
// let kAUNetSendProperty_Password: AudioUnitPropertyID
// let kAUNetSendProperty_PortNum: AudioUnitPropertyID
// let kAUNetSendProperty_ServiceName: AudioUnitPropertyID
// let kAUNetSendProperty_TransmissionFormat: AudioUnitPropertyID
// let kAUNetSendProperty_TransmissionFormatIndex: AudioUnitPropertyID
// let kAUNetSendParam_NumParameters: AudioUnitParameterID
// let kAUNetSendParam_Status: AudioUnitParameterID
// let kAUNetReceiveParam_NumParameters: AudioUnitParameterID
// let kAUNetReceiveParam_Status: AudioUnitParameterID
// let kAUNetSendNumPresetFormats: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_128kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_32kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_40kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_48kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_64kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_80kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_96kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_LD_32kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_LD_40kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_LD_48kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_AAC_LD_64kbpspc: AudioUnitPropertyID
// let kAUNetSendPresetFormat_IMA4: AudioUnitPropertyID
// let kAUNetSendPresetFormat_Lossless16: AudioUnitPropertyID
// let kAUNetSendPresetFormat_Lossless24: AudioUnitPropertyID
// let kAUNetSendPresetFormat_PCMFloat32: AudioUnitPropertyID
// let kAUNetSendPresetFormat_PCMInt16: AudioUnitPropertyID
// let kAUNetSendPresetFormat_PCMInt24: AudioUnitPropertyID
// let kAUNetSendPresetFormat_ULaw: AudioUnitPropertyID
public let kAUNetStatus_Connected: Int = 0
public let kAUNetStatus_Connecting: Int = 0
public let kAUNetStatus_Listening: Int = 0
public let kAUNetStatus_NotConnected: Int = 0
public let kAUNetStatus_Overflow: Int = 0
public let kAUNetStatus_Underflow: Int = 0
public let kAudioOutputUnitRange: Int = 0
public let kAudioOutputUnitStartSelect: Int = 0
public let kAudioOutputUnitStopSelect: Int = 0
// let kRandomParam_BoundA: AudioUnitParameterID
// let kRandomParam_BoundB: AudioUnitParameterID
// let kRandomParam_Curve: AudioUnitParameterID
// let kAUSamplerParam_CoarseTuning: AudioUnitParameterID
// let kAUSamplerParam_FineTuning: AudioUnitParameterID
// let kAUSamplerParam_Gain: AudioUnitParameterID
// let kAUSamplerParam_Pan: AudioUnitParameterID
public let kAUSampler_DefaultBankLSB: Int = 0
public let kAUSampler_DefaultMelodicBankMSB: Int = 0
public let kAUSampler_DefaultPercussionBankMSB: Int = 0
// let kAUSamplerProperty_LoadAudioFiles: AudioUnitPropertyID
// let kAUSamplerProperty_LoadInstrument: AudioUnitPropertyID
// let kRogerBeepParam_InGateThreshold: AudioUnitParameterID
// let kRogerBeepParam_InGateThresholdTime: AudioUnitParameterID
// let kRogerBeepParam_OutGateThreshold: AudioUnitParameterID
// let kRogerBeepParam_OutGateThresholdTime: AudioUnitParameterID
// let kRogerBeepParam_RogerGain: AudioUnitParameterID
// let kRogerBeepParam_RogerType: AudioUnitParameterID
// let kRogerBeepParam_Sensitivity: AudioUnitParameterID
// let kAUMIDISynthProperty_EnablePreload: AudioUnitPropertyID
// let kRoundTripAACParam_BitRate: AudioUnitParameterID
// let kRoundTripAACParam_CompressedFormatSampleRate: AudioUnitParameterID
// let kRoundTripAACParam_EncodingStrategy: AudioUnitParameterID
// let kRoundTripAACParam_Format: AudioUnitParameterID
// let kRoundTripAACParam_Quality: AudioUnitParameterID
// let kRoundTripAACParam_RateOrQuality: AudioUnitParameterID
// let kAUVoiceIOProperty_MutedSpeechActivityEventListener: AudioUnitPropertyID
// let kAUVoiceIOProperty_BypassVoiceProcessing: AudioUnitPropertyID
// let kAUVoiceIOProperty_VoiceProcessingEnableAGC: AudioUnitPropertyID
// let kAUVoiceIOProperty_MuteOutput: AudioUnitPropertyID
public let kAUVoiceIOErr_UnexpectedNumberOfInputChannels: OSStatus = 0
// let kAudioQueueDeviceProperty_NumberChannels: AudioQueuePropertyID
// let kAudioQueueDeviceProperty_SampleRate: AudioQueuePropertyID
// let kAudioQueueProperty_ChannelLayout: AudioQueuePropertyID
// let kAudioQueueProperty_ConverterError: AudioQueuePropertyID
// let kAudioQueueProperty_CurrentDevice: AudioQueuePropertyID
// let kAudioQueueProperty_CurrentLevelMeter: AudioQueuePropertyID
// let kAudioQueueProperty_CurrentLevelMeterDB: AudioQueuePropertyID
// let kAudioQueueProperty_DecodeBufferSizeFrames: AudioQueuePropertyID
// let kAudioQueueProperty_EnableLevelMetering: AudioQueuePropertyID
// let kAudioQueueProperty_EnableTimePitch: AudioQueuePropertyID
// let kAudioQueueProperty_IsRunning: AudioQueuePropertyID
// let kAudioQueueProperty_MagicCookie: AudioQueuePropertyID
// let kAudioQueueProperty_MaximumOutputPacketSize: AudioQueuePropertyID
// let kAudioQueueProperty_StreamDescription: AudioQueuePropertyID
// let kAudioQueueProperty_TimePitchAlgorithm: AudioQueuePropertyID
// let kAudioQueueProperty_TimePitchBypass: AudioQueuePropertyID
// let kAudioQueueProperty_ChannelAssignments: AudioQueuePropertyID
public let kAudioQueueHardwareCodecPolicy_Default: UInt32 = 0
public let kAudioQueueHardwareCodecPolicy_PreferHardware: UInt32 = 0
public let kAudioQueueHardwareCodecPolicy_PreferSoftware: UInt32 = 0
public let kAudioQueueHardwareCodecPolicy_UseHardwareOnly: UInt32 = 0
public let kAudioQueueHardwareCodecPolicy_UseSoftwareOnly: UInt32 = 0
// let kAudioQueueParam_Volume: AudioQueueParameterID
// let kAudioQueueParam_PlayRate: AudioQueueParameterID
// let kAudioQueueParam_Pitch: AudioQueueParameterID
// let kAudioQueueParam_VolumeRampTime: AudioQueueParameterID
// let kAudioQueueParam_Pan: AudioQueueParameterID
// let kAudioQueueProperty_HardwareCodecPolicy: AudioQueuePropertyID
// let kSystemSoundID_FlashScreen: SystemSoundID
// let kSystemSoundID_UserPreferredAlert: SystemSoundID
// let kUserPreferredAlert: SystemSoundID
// let kSystemSoundID_Vibrate: SystemSoundID
// let kAudioServicesPropertyIsUISound: AudioServicesPropertyID
// let kAudioServicesPropertyCompletePlaybackIfAppDies: AudioServicesPropertyID
// let kAudioHardwareServiceProperty_ServiceRestarted: AudioObjectPropertySelector
// let kAudioHardwareServiceDeviceProperty_VirtualMainBalance: AudioObjectPropertySelector
// let kAudioHardwareServiceDeviceProperty_VirtualMainVolume: AudioObjectPropertySelector
public let kAudioServicesSystemSoundExceededMaximumDurationError: OSStatus = 0
public let kMusicTimeStamp_EndOfTrack: Double = 0
public let kMusicEventType_NULL: UInt32 = 0
public let kMusicEventType_ExtendedNote: UInt32 = 0
public let kMusicEventType_ExtendedTempo: UInt32 = 0
public let kMusicEventType_User: UInt32 = 0
public let kMusicEventType_Meta: UInt32 = 0
public let kMusicEventType_MIDINoteMessage: UInt32 = 0
public let kMusicEventType_MIDIChannelMessage: UInt32 = 0
public let kMusicEventType_MIDIRawData: UInt32 = 0
public let kMusicEventType_Parameter: UInt32 = 0
public let kMusicEventType_AUPreset: UInt32 = 0
public func MusicSequenceGetSMPTEResolution(_ a: Int16, _ b: UnsafeMutablePointer<Int8>, _ c: UnsafeMutablePointer<UInt8>) { _idle() }
public func MusicSequenceSetSMPTEResolution(_ a: Int8, _ b: UInt8) -> Int16 { _idle(); return 0 }
public let kAudioUnitSubType_DLSSynth: UInt32 = 0
public let kSequenceTrackProperty_LoopInfo: UInt32 = 0
public let kSequenceTrackProperty_OffsetTime: UInt32 = 0
public let kSequenceTrackProperty_MuteStatus: UInt32 = 0
public let kSequenceTrackProperty_SoloStatus: UInt32 = 0
public let kSequenceTrackProperty_AutomatedParameters: UInt32 = 0
public let kSequenceTrackProperty_TrackLength: UInt32 = 0
public let kSequenceTrackProperty_TimeResolution: UInt32 = 0
public let kMusicEventType_ExtendedControl: Int = 0
public let kAudioToolboxErr_CannotDoInCurrentContext: OSStatus = 0
public let kAudioToolboxErr_EndOfTrack: OSStatus = 0
public let kAudioToolboxErr_IllegalTrackDestination: OSStatus = 0
public let kAudioToolboxErr_InvalidEventType: OSStatus = 0
public let kAudioToolboxErr_InvalidPlayerState: OSStatus = 0
public let kAudioToolboxErr_InvalidSequenceType: OSStatus = 0
public let kAudioToolboxErr_NoSequence: OSStatus = 0
public let kAudioToolboxErr_StartOfTrack: OSStatus = 0
public let kAudioToolboxErr_TrackIndexError: OSStatus = 0
public let kAudioToolboxErr_TrackNotFound: OSStatus = 0
public let kAudioToolboxError_NoTrackDestination: OSStatus = 0
public let kMusicNoteEvent_Unused: UInt32 = 0
public let kMusicNoteEvent_UseGroupInstrument: UInt32 = 0
public let kMusicDeviceMIDIEventSelect: Int = 0
public let kMusicDevicePrepareInstrumentSelect: Int = 0
public let kMusicDeviceRange: Int = 0
public let kMusicDeviceReleaseInstrumentSelect: Int = 0
public let kMusicDeviceStartNoteSelect: Int = 0
public let kMusicDeviceStopNoteSelect: Int = 0
public let kMusicDeviceSysExSelect: Int = 0
public let kMusicDeviceMIDIEventListSelect: Int = 0
// let kMusicDeviceProperty_InstrumentName: AudioUnitPropertyID
// let kMusicDeviceProperty_InstrumentNumber: AudioUnitPropertyID
public let kMusicDeviceSampleFrameMask_IsScheduled: Int = 0
public let kMusicDeviceSampleFrameMask_SampleOffset: Int = 0
// let kMusicDeviceProperty_DualSchedulingMode: AudioUnitPropertyID
// let kMusicDeviceProperty_MIDIXMLNames: AudioUnitPropertyID
// let kMusicDeviceProperty_PartGroup: AudioUnitPropertyID
// let kMusicDeviceProperty_SupportsStartStopNote: AudioUnitPropertyID
public let kInstrumentType_AUPreset: Int = 0
public let kInstrumentType_Audiofile: Int = 0
public let kInstrumentType_DLSPreset: Int = 0
public let kInstrumentType_EXS24: Int = 0
public let kInstrumentType_SF2Preset: Int = 0
// let kMusicDeviceProperty_BankName: AudioUnitPropertyID
// let kMusicDeviceProperty_InstrumentCount: AudioUnitPropertyID
// let kMusicDeviceProperty_SoundBankURL: AudioUnitPropertyID
// let kAudioUnitProperty_AddParameterMIDIMapping: AudioUnitPropertyID
// let kAudioUnitProperty_AllParameterMIDIMappings: AudioUnitPropertyID
// let kAudioUnitProperty_HotMapParameterMIDIMapping: AudioUnitPropertyID
// let kAudioUnitProperty_RemoveParameterMIDIMapping: AudioUnitPropertyID
// let kMusicDeviceProperty_SoundBankData: AudioUnitPropertyID
// let kMusicDeviceProperty_SoundBankFSRef: AudioUnitPropertyID
// let kMusicDeviceProperty_StreamFromDisk: AudioUnitPropertyID
// let kMusicDeviceProperty_UsesInternalReverb: AudioUnitPropertyID
// let kMusicDeviceParam_ReverbVolume: AudioUnitParameterID
// let kMusicDeviceParam_Tuning: AudioUnitParameterID
// let kMusicDeviceParam_Volume: AudioUnitParameterID
// let kAudioFormatProperty_FormatInfo: AudioFormatPropertyID
// let kAudioFormatProperty_FormatName: AudioFormatPropertyID
// let kAudioFormatProperty_EncodeFormatIDs: AudioFormatPropertyID
// let kAudioFormatProperty_DecodeFormatIDs: AudioFormatPropertyID
// let kAudioFormatProperty_FormatList: AudioFormatPropertyID
// let kAudioFormatProperty_ASBDFromESDS: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutFromESDS: AudioFormatPropertyID
// let kAudioFormatProperty_OutputFormatList: AudioFormatPropertyID
// let kAudioFormatProperty_FirstPlayableFormatFromList: AudioFormatPropertyID
// let kAudioFormatProperty_Encoders: AudioFormatPropertyID
// let kAudioFormatProperty_Decoders: AudioFormatPropertyID
// let kAudioFormatProperty_FormatIsVBR: AudioFormatPropertyID
// let kAudioFormatProperty_FormatIsExternallyFramed: AudioFormatPropertyID
// let kAudioFormatProperty_AvailableEncodeBitRates: AudioFormatPropertyID
// let kAudioFormatProperty_AvailableEncodeSampleRates: AudioFormatPropertyID
// let kAudioFormatProperty_AvailableEncodeChannelLayoutTags: AudioFormatPropertyID
// let kAudioFormatProperty_AvailableEncodeNumberChannels: AudioFormatPropertyID
// let kAudioFormatProperty_ASBDFromMPEGPacket: AudioFormatPropertyID
// let kAudioFormatProperty_BitmapForLayoutTag: AudioFormatPropertyID
// let kAudioFormatProperty_MatrixMixMap: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelMap: AudioFormatPropertyID
// let kAudioFormatProperty_NumberOfChannelsForLayout: AudioFormatPropertyID
// let kAudioFormatProperty_ValidateChannelLayout: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutForTag: AudioFormatPropertyID
// let kAudioFormatProperty_TagForChannelLayout: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutName: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutSimpleName: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutForBitmap: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelName: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelShortName: AudioFormatPropertyID
// let kAudioFormatProperty_TagsForNumberOfChannels: AudioFormatPropertyID
// let kAudioFormatProperty_PanningMatrix: AudioFormatPropertyID
// let kAudioFormatProperty_BalanceFade: AudioFormatPropertyID
// let kAudioFormatProperty_ID3TagSize: AudioFormatPropertyID
// let kAudioFormatProperty_ID3TagToDictionary: AudioFormatPropertyID
// let kAudioFormatProperty_AreChannelLayoutsEquivalent: AudioFormatPropertyID
// let kAudioFormatProperty_ChannelLayoutHash: AudioFormatPropertyID
// let kAudioFormatProperty_FormatIsEncrypted: AudioFormatPropertyID
// let kAudioFormatProperty_AvailableDecodeNumberChannels: AudioFormatPropertyID
// let kAudioFormatProperty_FormatEmploysDependentPackets: AudioFormatPropertyID
public let kAudioDecoderComponentType: UInt32 = 0
public let kAudioEncoderComponentType: UInt32 = 0
public let kAudioUnityCodecComponentType: UInt32 = 0
public let kAppleSoftwareAudioCodecManufacturer: UInt32 = 0
public let kAppleHardwareAudioCodecManufacturer: UInt32 = 0
public func NextAudioFileRegion(_ a: UnsafePointer<AudioFileRegion>) -> UnsafeMutablePointer<AudioFileRegion> { _missing("NextAudioFileRegion") }
public func NumAudioFileMarkersToNumBytes(_ a: Int) -> Int { _idle(); return 0 }
public func NumBytesToNumAudioFileMarkers(_ a: Int) -> Int { _idle(); return 0 }
// let kAudioFileAIFFType: AudioFileTypeID
// let kAudioFileAIFCType: AudioFileTypeID
// let kAudioFileWAVEType: AudioFileTypeID
// let kAudioFileSoundDesigner2Type: AudioFileTypeID
// let kAudioFileNextType: AudioFileTypeID
// let kAudioFileMP3Type: AudioFileTypeID
// let kAudioFileMP2Type: AudioFileTypeID
// let kAudioFileMP1Type: AudioFileTypeID
// let kAudioFileAC3Type: AudioFileTypeID
// let kAudioFileAAC_ADTSType: AudioFileTypeID
// let kAudioFileMPEG4Type: AudioFileTypeID
// let kAudioFileM4AType: AudioFileTypeID
// let kAudioFileCAFType: AudioFileTypeID
// let kAudioFile3GPType: AudioFileTypeID
// let kAudioFile3GP2Type: AudioFileTypeID
// let kAudioFileAMRType: AudioFileTypeID
public let kAudioFileLoopDirection_NoLooping: UInt32 = 0
public let kAudioFileLoopDirection_Forward: UInt32 = 0
public let kAudioFileLoopDirection_Backward: UInt32 = 0
public let kAudioFileLoopDirection_ForwardAndBackward: UInt32 = 0
public let kAudioFileMarkerType_Generic: UInt32 = 0
public let kAFInfoDictionary_Artist: String = "kAFInfoDictionary_Artist"
public let kAFInfoDictionary_Album: String = "kAFInfoDictionary_Album"
public let kAFInfoDictionary_Tempo: String = "kAFInfoDictionary_Tempo"
public let kAFInfoDictionary_KeySignature: String = "kAFInfoDictionary_KeySignature"
public let kAFInfoDictionary_TimeSignature: String = "kAFInfoDictionary_TimeSignature"
public let kAFInfoDictionary_TrackNumber: String = "kAFInfoDictionary_TrackNumber"
public let kAFInfoDictionary_Year: String = "kAFInfoDictionary_Year"
public let kAFInfoDictionary_Composer: String = "kAFInfoDictionary_Composer"
public let kAFInfoDictionary_Lyricist: String = "kAFInfoDictionary_Lyricist"
public let kAFInfoDictionary_Genre: String = "kAFInfoDictionary_Genre"
public let kAFInfoDictionary_Title: String = "kAFInfoDictionary_Title"
public let kAFInfoDictionary_RecordedDate: String = "kAFInfoDictionary_RecordedDate"
public let kAFInfoDictionary_Comments: String = "kAFInfoDictionary_Comments"
public let kAFInfoDictionary_Copyright: String = "kAFInfoDictionary_Copyright"
public let kAFInfoDictionary_SourceEncoder: String = "kAFInfoDictionary_SourceEncoder"
public let kAFInfoDictionary_EncodingApplication: String = "kAFInfoDictionary_EncodingApplication"
public let kAFInfoDictionary_NominalBitRate: String = "kAFInfoDictionary_NominalBitRate"
public let kAFInfoDictionary_ChannelLayout: String = "kAFInfoDictionary_ChannelLayout"
public let kAFInfoDictionary_ApproximateDurationInSeconds: String = "kAFInfoDictionary_ApproximateDurationInSeconds"
public let kAFInfoDictionary_SourceBitDepth: String = "kAFInfoDictionary_SourceBitDepth"
public let kAFInfoDictionary_ISRC: String = "kAFInfoDictionary_ISRC"
public let kAFInfoDictionary_SubTitle: String = "kAFInfoDictionary_SubTitle"
// let kAudioFilePropertyFileFormat: AudioFilePropertyID
// let kAudioFilePropertyDataFormat: AudioFilePropertyID
// let kAudioFilePropertyFormatList: AudioFilePropertyID
// let kAudioFilePropertyIsOptimized: AudioFilePropertyID
// let kAudioFilePropertyMagicCookieData: AudioFilePropertyID
// let kAudioFilePropertyAudioDataByteCount: AudioFilePropertyID
// let kAudioFilePropertyAudioDataPacketCount: AudioFilePropertyID
// let kAudioFilePropertyMaximumPacketSize: AudioFilePropertyID
// let kAudioFilePropertyDataOffset: AudioFilePropertyID
// let kAudioFilePropertyChannelLayout: AudioFilePropertyID
// let kAudioFilePropertyDeferSizeUpdates: AudioFilePropertyID
// let kAudioFilePropertyDataFormatName: AudioFilePropertyID
// let kAudioFilePropertyMarkerList: AudioFilePropertyID
// let kAudioFilePropertyRegionList: AudioFilePropertyID
// let kAudioFilePropertyPacketToFrame: AudioFilePropertyID
// let kAudioFilePropertyFrameToPacket: AudioFilePropertyID
// let kAudioFilePropertyPacketToByte: AudioFilePropertyID
// let kAudioFilePropertyByteToPacket: AudioFilePropertyID
// let kAudioFilePropertyChunkIDs: AudioFilePropertyID
// let kAudioFilePropertyInfoDictionary: AudioFilePropertyID
// let kAudioFilePropertyPacketTableInfo: AudioFilePropertyID
// let kAudioFilePropertyPacketSizeUpperBound: AudioFilePropertyID
// let kAudioFilePropertyReserveDuration: AudioFilePropertyID
// let kAudioFilePropertyEstimatedDuration: AudioFilePropertyID
// let kAudioFilePropertyBitRate: AudioFilePropertyID
// let kAudioFilePropertyID3Tag: AudioFilePropertyID
// let kAudioFilePropertySourceBitDepth: AudioFilePropertyID
// let kAudioFilePropertyAlbumArtwork: AudioFilePropertyID
// let kAudioFilePropertyAudioTrackCount: AudioFilePropertyID
// let kAudioFilePropertyUseAudioTrack: AudioFilePropertyID
// let kAudioFilePropertyID3TagOffset: AudioFilePropertyID
// let kAudioFilePropertyNextIndependentPacket: AudioFilePropertyID
// let kAudioFilePropertyPacketRangeByteCountUpperBound: AudioFilePropertyID
// let kAudioFilePropertyPacketToDependencyInfo: AudioFilePropertyID
// let kAudioFilePropertyPacketToRollDistance: AudioFilePropertyID
// let kAudioFilePropertyPreviousIndependentPacket: AudioFilePropertyID
// let kAudioFilePropertyRestrictsRandomAccess: AudioFilePropertyID
// let kAudioFileGlobalInfo_ReadableTypes: AudioFilePropertyID
// let kAudioFileGlobalInfo_WritableTypes: AudioFilePropertyID
// let kAudioFileGlobalInfo_FileTypeName: AudioFilePropertyID
// let kAudioFileGlobalInfo_AvailableFormatIDs: AudioFilePropertyID
// let kAudioFileGlobalInfo_AvailableStreamDescriptionsForFormat: AudioFilePropertyID
// let kAudioFileGlobalInfo_AllExtensions: AudioFilePropertyID
// let kAudioFileGlobalInfo_AllHFSTypeCodes: AudioFilePropertyID
// let kAudioFileGlobalInfo_AllUTIs: AudioFilePropertyID
// let kAudioFileGlobalInfo_AllMIMETypes: AudioFilePropertyID
// let kAudioFileGlobalInfo_ExtensionsForType: AudioFilePropertyID
// let kAudioFileGlobalInfo_HFSTypeCodesForType: AudioFilePropertyID
// let kAudioFileGlobalInfo_UTIsForType: AudioFilePropertyID
// let kAudioFileGlobalInfo_MIMETypesForType: AudioFilePropertyID
// let kAudioFileGlobalInfo_TypesForExtension: AudioFilePropertyID
// let kAudioFileGlobalInfo_TypesForHFSTypeCode: AudioFilePropertyID
// let kAudioFileGlobalInfo_TypesForUTI: AudioFilePropertyID
// let kAudioFileGlobalInfo_TypesForMIMEType: AudioFilePropertyID
public let kExtAudioFileError_CodecUnavailableInputConsumed: OSStatus = 0
public let kExtAudioFileError_CodecUnavailableInputNotConsumed: OSStatus = 0
// let kExtAudioFileProperty_FileDataFormat: ExtAudioFilePropertyID
// let kExtAudioFileProperty_FileChannelLayout: ExtAudioFilePropertyID
// let kExtAudioFileProperty_ClientDataFormat: ExtAudioFilePropertyID
// let kExtAudioFileProperty_ClientChannelLayout: ExtAudioFilePropertyID
// let kExtAudioFileProperty_CodecManufacturer: ExtAudioFilePropertyID
// let kExtAudioFileProperty_AudioConverter: ExtAudioFilePropertyID
// let kExtAudioFileProperty_AudioFile: ExtAudioFilePropertyID
// let kExtAudioFileProperty_FileMaxPacketSize: ExtAudioFilePropertyID
// let kExtAudioFileProperty_ClientMaxPacketSize: ExtAudioFilePropertyID
// let kExtAudioFileProperty_FileLengthFrames: ExtAudioFilePropertyID
// let kExtAudioFileProperty_ConverterConfig: ExtAudioFilePropertyID
// let kExtAudioFileProperty_IOBufferSizeBytes: ExtAudioFilePropertyID
// let kExtAudioFileProperty_IOBuffer: ExtAudioFilePropertyID
// let kExtAudioFileProperty_PacketTable: ExtAudioFilePropertyID
// let kExtAudioFilePacketTableInfoOverride_UseFileValue: ExtAudioFilePacketTableInfoOverride
// let kExtAudioFilePacketTableInfoOverride_UseFileValueIfValid: ExtAudioFilePacketTableInfoOverride
public let kAudioFileStreamError_BadPropertySize: OSStatus = 0
public let kAudioFileStreamError_DataUnavailable: OSStatus = 0
public let kAudioFileStreamError_DiscontinuityCantRecover: OSStatus = 0
public let kAudioFileStreamError_IllegalOperation: OSStatus = 0
public let kAudioFileStreamError_InvalidFile: OSStatus = 0
public let kAudioFileStreamError_InvalidPacketOffset: OSStatus = 0
public let kAudioFileStreamError_NotOptimized: OSStatus = 0
public let kAudioFileStreamError_UnspecifiedError: OSStatus = 0
public let kAudioFileStreamError_UnsupportedDataFormat: OSStatus = 0
public let kAudioFileStreamError_UnsupportedFileType: OSStatus = 0
public let kAudioFileStreamError_UnsupportedProperty: OSStatus = 0
public let kAudioFileStreamError_ValueUnknown: OSStatus = 0
// let kAudioFileM4BType: AudioFileTypeID
// let kAudioFileBW64Type: AudioFileTypeID
// let kAudioFileFLACType: AudioFileTypeID
// let kAudioFileLATMInLOASType: AudioFileTypeID
// let kAudioFileRF64Type: AudioFileTypeID
// let kAudioFileWave64Type: AudioFileTypeID
// let kAudioFileStreamProperty_ReadyToProducePackets: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_FileFormat: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_DataFormat: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_FormatList: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_MagicCookieData: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_AudioDataByteCount: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_AudioDataPacketCount: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_MaximumPacketSize: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_DataOffset: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_ChannelLayout: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketToFrame: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_FrameToPacket: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketToByte: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_ByteToPacket: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketTableInfo: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketSizeUpperBound: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_AverageBytesPerPacket: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_BitRate: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_InfoDictionary: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_NextIndependentPacket: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketToDependencyInfo: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PacketToRollDistance: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_PreviousIndependentPacket: AudioFileStreamPropertyID
// let kAudioFileStreamProperty_RestrictsRandomAccess: AudioFileStreamPropertyID
public let kAudioFileCloseSelect: Int = 0
public let kAudioFileCountUserDataSelect: Int = 0
public let kAudioFileCreateSelect: Int = 0
public let kAudioFileCreateURLSelect: Int = 0
public let kAudioFileDataIsThisFormatSelect: Int = 0
public let kAudioFileExtensionIsThisFormatSelect: Int = 0
public let kAudioFileFileDataIsThisFormatSelect: Int = 0
public let kAudioFileFileIsThisFormatSelect: Int = 0
public let kAudioFileGetGlobalInfoSelect: Int = 0
public let kAudioFileGetGlobalInfoSizeSelect: Int = 0
public let kAudioFileGetPropertyInfoSelect: Int = 0
public let kAudioFileGetUserDataAtOffsetSelect: Int = 0
public let kAudioFileGetUserDataSize64Select: Int = 0
public let kAudioFileGetPropertySelect: Int = 0
public let kAudioFileGetUserDataSelect: Int = 0
public let kAudioFileGetUserDataSizeSelect: Int = 0
public let kAudioFileInitializeSelect: Int = 0
public let kAudioFileInitializeWithCallbacksSelect: Int = 0
public let kAudioFileOpenSelect: Int = 0
public let kAudioFileOpenURLSelect: Int = 0
public let kAudioFileOpenWithCallbacksSelect: Int = 0
public let kAudioFileOptimizeSelect: Int = 0
public let kAudioFileReadBytesSelect: Int = 0
public let kAudioFileReadPacketDataSelect: Int = 0
public let kAudioFileReadPacketsSelect: Int = 0
public let kAudioFileRemoveUserDataSelect: Int = 0
public let kAudioFileSetPropertySelect: Int = 0
public let kAudioFileSetUserDataSelect: Int = 0
public let kAudioFileWriteBytesSelect: Int = 0
public let kAudioFileWritePacketsSelect: Int = 0
// let kAudioFileComponent_AvailableFormatIDs: AudioFilePropertyID
// let kAudioFileComponent_AvailableStreamDescriptionsForFormat: AudioFilePropertyID
// let kAudioFileComponent_CanRead: AudioFilePropertyID
// let kAudioFileComponent_CanWrite: AudioFilePropertyID
// let kAudioFileComponent_ExtensionsForType: AudioFilePropertyID
// let kAudioFileComponent_FastDispatchTable: AudioFilePropertyID
// let kAudioFileComponent_FileTypeName: AudioFilePropertyID
// let kAudioFileComponent_HFSTypeCodesForType: AudioFilePropertyID
// let kAudioFileComponent_MIMETypesForType: AudioFilePropertyID
// let kAudioFileComponent_UTIsForType: AudioFilePropertyID
public let kCAF_AudioDataChunkID: UInt32 = 0
public let kCAF_ChannelLayoutChunkID: UInt32 = 0
public let kCAF_EditCommentsChunkID: UInt32 = 0
public let kCAF_FillerChunkID: UInt32 = 0
public let kCAF_FormatListID: UInt32 = 0
public let kCAF_InfoStringsChunkID: UInt32 = 0
public let kCAF_InstrumentChunkID: UInt32 = 0
public let kCAF_MIDIChunkID: UInt32 = 0
public let kCAF_MagicCookieID: UInt32 = 0
public let kCAF_MarkerChunkID: UInt32 = 0
public let kCAF_OverviewChunkID: UInt32 = 0
public let kCAF_PacketTableChunkID: UInt32 = 0
public let kCAF_PeakChunkID: UInt32 = 0
public let kCAF_RegionChunkID: UInt32 = 0
public let kCAF_StreamDescriptionChunkID: UInt32 = 0
public let kCAF_StringsChunkID: UInt32 = 0
public let kCAF_UMIDChunkID: UInt32 = 0
public let kCAF_UUIDChunkID: UInt32 = 0
public let kCAF_iXMLChunkID: UInt32 = 0
public let kCAFMarkerType_EditDestinationBegin: UInt32 = 0
public let kCAFMarkerType_EditDestinationEnd: UInt32 = 0
public let kCAFMarkerType_EditSourceBegin: UInt32 = 0
public let kCAFMarkerType_EditSourceEnd: UInt32 = 0
public let kCAFMarkerType_Generic: UInt32 = 0
public let kCAFMarkerType_Index: UInt32 = 0
public let kCAFMarkerType_KeySignature: UInt32 = 0
public let kCAFMarkerType_ProgramEnd: UInt32 = 0
public let kCAFMarkerType_ProgramStart: UInt32 = 0
public let kCAFMarkerType_RegionEnd: UInt32 = 0
public let kCAFMarkerType_RegionStart: UInt32 = 0
public let kCAFMarkerType_RegionSyncPoint: UInt32 = 0
public let kCAFMarkerType_ReleaseLoopEnd: UInt32 = 0
public let kCAFMarkerType_ReleaseLoopStart: UInt32 = 0
public let kCAFMarkerType_SavedPlayPosition: UInt32 = 0
public let kCAFMarkerType_SelectionEnd: UInt32 = 0
public let kCAFMarkerType_SelectionStart: UInt32 = 0
public let kCAFMarkerType_SustainLoopEnd: UInt32 = 0
public let kCAFMarkerType_SustainLoopStart: UInt32 = 0
public let kCAFMarkerType_Tempo: UInt32 = 0
public let kCAFMarkerType_TimeSignature: UInt32 = 0
public let kCAFMarkerType_TrackEnd: UInt32 = 0
public let kCAFMarkerType_TrackStart: UInt32 = 0
public let kCAF_SMPTE_TimeType2398: UInt32 = 0
public let kCAF_SMPTE_TimeType24: UInt32 = 0
public let kCAF_SMPTE_TimeType25: UInt32 = 0
public let kCAF_SMPTE_TimeType2997: UInt32 = 0
public let kCAF_SMPTE_TimeType2997Drop: UInt32 = 0
public let kCAF_SMPTE_TimeType30: UInt32 = 0
public let kCAF_SMPTE_TimeType30Drop: UInt32 = 0
public let kCAF_SMPTE_TimeType50: UInt32 = 0
public let kCAF_SMPTE_TimeType5994: UInt32 = 0
public let kCAF_SMPTE_TimeType5994Drop: UInt32 = 0
public let kCAF_SMPTE_TimeType60: UInt32 = 0
public let kCAF_SMPTE_TimeType60Drop: UInt32 = 0
public let kCAF_SMPTE_TimeTypeNone: UInt32 = 0
public let kCAF_FileType: UInt32 = 0
public let kCAF_FileVersion_Initial: UInt32 = 0
// let kAudioConverterPropertyMinimumInputBufferSize: AudioConverterPropertyID
// let kAudioConverterPropertyMinimumOutputBufferSize: AudioConverterPropertyID
// let kAudioConverterPropertyMaximumInputBufferSize: AudioConverterPropertyID
// let kAudioConverterPropertyMaximumInputPacketSize: AudioConverterPropertyID
// let kAudioConverterPropertyMaximumOutputPacketSize: AudioConverterPropertyID
// let kAudioConverterPropertyCalculateInputBufferSize: AudioConverterPropertyID
// let kAudioConverterPropertyCalculateOutputBufferSize: AudioConverterPropertyID
// let kAudioConverterPropertyInputCodecParameters: AudioConverterPropertyID
// let kAudioConverterPropertyOutputCodecParameters: AudioConverterPropertyID
// let kAudioConverterSampleRateConverterAlgorithm: AudioConverterPropertyID
// let kAudioConverterSampleRateConverterComplexity: AudioConverterPropertyID
// let kAudioConverterSampleRateConverterQuality: AudioConverterPropertyID
// let kAudioConverterSampleRateConverterInitialPhase: AudioConverterPropertyID
// let kAudioConverterCodecQuality: AudioConverterPropertyID
// let kAudioConverterPrimeMethod: AudioConverterPropertyID
// let kAudioConverterPrimeInfo: AudioConverterPropertyID
// let kAudioConverterChannelMap: AudioConverterPropertyID
// let kAudioConverterDecompressionMagicCookie: AudioConverterPropertyID
// let kAudioConverterCompressionMagicCookie: AudioConverterPropertyID
// let kAudioConverterEncodeBitRate: AudioConverterPropertyID
// let kAudioConverterEncodeAdjustableSampleRate: AudioConverterPropertyID
// let kAudioConverterInputChannelLayout: AudioConverterPropertyID
// let kAudioConverterOutputChannelLayout: AudioConverterPropertyID
// let kAudioConverterApplicableEncodeBitRates: AudioConverterPropertyID
// let kAudioConverterAvailableEncodeBitRates: AudioConverterPropertyID
// let kAudioConverterApplicableEncodeSampleRates: AudioConverterPropertyID
// let kAudioConverterAvailableEncodeSampleRates: AudioConverterPropertyID
// let kAudioConverterAvailableEncodeChannelLayoutTags: AudioConverterPropertyID
// let kAudioConverterCurrentOutputStreamDescription: AudioConverterPropertyID
// let kAudioConverterCurrentInputStreamDescription: AudioConverterPropertyID
// let kAudioConverterPropertySettings: AudioConverterPropertyID
// let kAudioConverterPropertyBitDepthHint: AudioConverterPropertyID
// let kAudioConverterPropertyFormatList: AudioConverterPropertyID
// let kAudioConverterPropertyCanResumeFromInterruption: AudioConverterPropertyID
// let kAudioUnitProperty_SampleRateConverterComplexity: AudioUnitPropertyID
public let kDitherAlgorithm_NoiseShaping: UInt32 = 0
public let kDitherAlgorithm_TPDF: UInt32 = 0
// let kAudioConverterPropertyDitherBitDepth: AudioConverterPropertyID
// let kAudioConverterPropertyDithering: AudioConverterPropertyID
public let kAudioConverterErr_HardwareInUse: OSStatus = 0
public let kAudioConverterErr_NoHardwarePermission: OSStatus = 0
public let kAudioSessionProperty_PreferredHardwareSampleRate: Int = 0
public let kAudioSessionProperty_PreferredHardwareIOBufferDuration: Int = 0
public let kAudioSessionProperty_AudioCategory: Int = 0
public let kAudioSessionProperty_AudioRouteChange: Int = 0
public let kAudioSessionProperty_CurrentHardwareSampleRate: Int = 0
public let kAudioSessionProperty_CurrentHardwareInputNumberChannels: Int = 0
public let kAudioSessionProperty_CurrentHardwareOutputNumberChannels: Int = 0
public let kAudioSessionProperty_CurrentHardwareOutputVolume: Int = 0
public let kAudioSessionProperty_CurrentHardwareInputLatency: Int = 0
public let kAudioSessionProperty_CurrentHardwareOutputLatency: Int = 0
public let kAudioSessionProperty_CurrentHardwareIOBufferDuration: Int = 0
public let kAudioSessionProperty_OtherAudioIsPlaying: Int = 0
public let kAudioSessionProperty_OverrideAudioRoute: Int = 0
public let kAudioSessionProperty_AudioInputAvailable: Int = 0
public let kAudioSessionProperty_ServerDied: Int = 0
public let kAudioSessionProperty_OtherMixableAudioShouldDuck: Int = 0
public let kAudioSessionProperty_OverrideCategoryMixWithOthers: Int = 0
public let kAudioSessionProperty_OverrideCategoryDefaultToSpeaker: Int = 0
public let kAudioSessionProperty_OverrideCategoryEnableBluetoothInput: Int = 0
public let kAudioSessionProperty_InterruptionType: Int = 0
public let kAudioSessionProperty_Mode: Int = 0
public let kAudioSessionProperty_InputSources: Int = 0
public let kAudioSessionProperty_OutputDestinations: Int = 0
public let kAudioSessionProperty_InputSource: Int = 0
public let kAudioSessionProperty_OutputDestination: Int = 0
public let kAudioSessionProperty_InputGainAvailable: Int = 0
public let kAudioSessionProperty_InputGainScalar: Int = 0
public let kAudioSessionProperty_AudioRouteDescription: Int = 0
public let kAudioSessionCategory_AmbientSound: Int = 0
public let kAudioSessionCategory_SoloAmbientSound: Int = 0
public let kAudioSessionCategory_MediaPlayback: Int = 0
public let kAudioSessionCategory_RecordAudio: Int = 0
public let kAudioSessionCategory_PlayAndRecord: Int = 0
public let kAudioSessionCategory_AudioProcessing: Int = 0
public let kAudioSessionMode_Default: Int = 0
public let kAudioSessionMode_VoiceChat: Int = 0
public let kAudioSessionMode_VideoRecording: Int = 0
public let kAudioSessionMode_Measurement: Int = 0
public let kAudioSessionMode_GameChat: Int = 0
public let kAudioSessionOverrideAudioRoute_None: Int = 0
public let kAudioSessionOverrideAudioRoute_Speaker: Int = 0
public let kAudioSessionSetActiveFlag_NotifyOthersOnDeactivation: Int = 0
public let kAudioSessionBeginInterruption: Int = 0
public let kAudioSessionEndInterruption: Int = 0
public let kAudioSessionInterruptionType_ShouldResume: Int = 0
public let kAudioSessionInterruptionType_ShouldNotResume: Int = 0
public let kAudioSessionRouteChangeReason_Unknown: Int = 0
public let kAudioSessionRouteChangeReason_NewDeviceAvailable: Int = 0
public let kAudioSessionRouteChangeReason_OldDeviceUnavailable: Int = 0
public let kAudioSessionRouteChangeReason_CategoryChange: Int = 0
public let kAudioSessionRouteChangeReason_Override: Int = 0
public let kAudioSessionRouteChangeReason_WakeFromSleep: Int = 0
public let kAudioSessionRouteChangeReason_NoSuitableRouteForCategory: Int = 0
public let kAudioSessionRouteChangeReason_RouteConfigurationChange: Int = 0
public let kAudioSession_AudioRouteChangeKey_Reason: String = "kAudioSession_AudioRouteChangeKey_Reason"
public let kAudioSessionNoError: Int = 0
public let kAudioSessionNotInitialized: Int = 0
public let kAudioSessionAlreadyInitialized: Int = 0
public let kAudioSessionInitializationError: Int = 0
public let kAudioSessionUnsupportedPropertyError: Int = 0
public let kAudioSessionBadPropertySizeError: Int = 0
public let kAudioSessionNotActiveError: Int = 0
public let kAudioServicesNoHardwareError: Int = 0
public let kAudioSessionNoCategorySet: Int = 0
public let kAudioSessionIncompatibleCategory: Int = 0
public let kAudioSessionUnspecifiedError: Int = 0
public func CAShow(_ a: UnsafeMutableRawPointer) { _idle() }
public func CAShowFile(_ a: UnsafeMutableRawPointer, _ b: UnsafeMutablePointer<FILE>) { _idle() }
public func CopyNameFromSoundBank(_ a: CFURL, _ b: UnsafeMutablePointer<Unmanaged<CFString>?>) -> OSStatus { _idle(); return -4 }
public func CopyInstrumentInfoFromSoundBank(_ a: CFURL, _ b: UnsafeMutablePointer<Unmanaged<CFArray>?>) -> OSStatus { _idle(); return -4 }
public let kInstrumentInfoKey_LSB: String = "kInstrumentInfoKey_LSB"
public let kInstrumentInfoKey_MSB: String = "kInstrumentInfoKey_MSB"
public let kInstrumentInfoKey_Name: String = "kInstrumentInfoKey_Name"
public let kInstrumentInfoKey_Program: String = "kInstrumentInfoKey_Program"
public let AUDIO_TOOLBOX_VERSION: Int32 = 0
public let kAudioSettings_AvailableValues: String = "kAudioSettings_AvailableValues"
public let kAudioSettings_CurrentValue: String = "kAudioSettings_CurrentValue"
public let kAudioSettings_Hint: String = "kAudioSettings_Hint"
public let kAudioSettings_LimitedValues: String = "kAudioSettings_LimitedValues"
public let kAudioSettings_Parameters: String = "kAudioSettings_Parameters"
public let kAudioSettings_SettingKey: String = "kAudioSettings_SettingKey"
public let kAudioSettings_SettingName: String = "kAudioSettings_SettingName"
public let kAudioSettings_Summary: String = "kAudioSettings_Summary"
public let kAudioSettings_TopLevelKey: String = "kAudioSettings_TopLevelKey"
public let kAudioSettings_Unit: String = "kAudioSettings_Unit"
public let kAudioSettings_ValueType: String = "kAudioSettings_ValueType"
public let kAudioSettings_Version: String = "kAudioSettings_Version"
public let kAudioCodecProduceOutputPacketAtEOF: UInt32 = 0
public let kAudioCodecProduceOutputPacketFailure: UInt32 = 0
public let kAudioCodecProduceOutputPacketNeedsMoreInputData: UInt32 = 0
public let kAudioCodecProduceOutputPacketSuccess: UInt32 = 0
public let kAudioCodecProduceOutputPacketSuccessHasMore: UInt32 = 0
public let kAudioCodecProduceOutputPacketSuccessConcealed: UInt32 = 0
public let kProgramTargetLevel_Minus20dB: UInt32 = 0
public let kProgramTargetLevel_Minus23dB: UInt32 = 0
public let kProgramTargetLevel_Minus31dB: UInt32 = 0
public let kProgramTargetLevel_None: UInt32 = 0
public let kDynamicRangeControlMode_Heavy: UInt32 = 0
public let kDynamicRangeControlMode_Light: UInt32 = 0
public let kDynamicRangeControlMode_None: UInt32 = 0
public let kAudioCodecBitRateControlMode_Constant: UInt32 = 0
public let kAudioCodecBitRateControlMode_LongTermAverage: UInt32 = 0
public let kAudioCodecBitRateControlMode_Variable: UInt32 = 0
public let kAudioCodecBitRateControlMode_VariableConstrained: UInt32 = 0
// let kAudioCodecPropertyFormatCFString: AudioCodecPropertyID
// let kAudioCodecPropertyManufacturerCFString: AudioCodecPropertyID
// let kAudioCodecPropertyNameCFString: AudioCodecPropertyID
// let kAudioCodecPropertyAdjustLocalQuality: AudioCodecPropertyID
// let kAudioCodecPropertyApplicableBitRateRange: AudioCodecPropertyID
// let kAudioCodecPropertyApplicableInputSampleRates: AudioCodecPropertyID
// let kAudioCodecPropertyApplicableOutputSampleRates: AudioCodecPropertyID
// let kAudioCodecPropertyBitRateControlMode: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentInputChannelLayout: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentInputFormat: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentInputSampleRate: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentOutputChannelLayout: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentOutputFormat: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentOutputSampleRate: AudioCodecPropertyID
// let kAudioCodecPropertyCurrentTargetBitRate: AudioCodecPropertyID
// let kAudioCodecPropertyDelayMode: AudioCodecPropertyID
// let kAudioCodecPropertyDynamicRangeControlMode: AudioCodecPropertyID
// let kAudioCodecPropertyFormatList: AudioCodecPropertyID
// let kAudioCodecPropertyHasVariablePacketByteSizes: AudioCodecPropertyID
// let kAudioCodecPropertyInputBufferSize: AudioCodecPropertyID
// let kAudioCodecPropertyIsInitialized: AudioCodecPropertyID
// let kAudioCodecPropertyMagicCookie: AudioCodecPropertyID
// let kAudioCodecPropertyMaximumPacketByteSize: AudioCodecPropertyID
// let kAudioCodecPropertyPacketFrameSize: AudioCodecPropertyID
// let kAudioCodecPropertyPacketSizeLimitForVBR: AudioCodecPropertyID
// let kAudioCodecPropertyPaddedZeros: AudioCodecPropertyID
// let kAudioCodecPropertyPrimeInfo: AudioCodecPropertyID
// let kAudioCodecPropertyPrimeMethod: AudioCodecPropertyID
// let kAudioCodecPropertyProgramTargetLevel: AudioCodecPropertyID
// let kAudioCodecPropertyProgramTargetLevelConstant: AudioCodecPropertyID
// let kAudioCodecPropertyQualitySetting: AudioCodecPropertyID
// let kAudioCodecPropertyRecommendedBitRateRange: AudioCodecPropertyID
// let kAudioCodecPropertySettings: AudioCodecPropertyID
// let kAudioCodecPropertySoundQualityForVBR: AudioCodecPropertyID
// let kAudioCodecPropertyUsedInputBufferSize: AudioCodecPropertyID
// let kAudioCodecPropertyAdjustCompressionProfile: AudioCodecPropertyID
// let kAudioCodecPropertyAdjustTargetLevel: AudioCodecPropertyID
// let kAudioCodecPropertyAdjustTargetLevelConstant: AudioCodecPropertyID
// let kAudioCodecPropertyBitRateForVBR: AudioCodecPropertyID
// let kAudioCodecPropertyEmploysDependentPackets: AudioCodecPropertyID
public let kAudioCodecPrimeMethod_None: UInt32 = 0
public let kAudioCodecPrimeMethod_Normal: UInt32 = 0
public let kAudioCodecPrimeMethod_Pre: UInt32 = 0
public let kAudioCodecQuality_High: UInt32 = 0
public let kAudioCodecQuality_Low: UInt32 = 0
public let kAudioCodecQuality_Max: UInt32 = 0
public let kAudioCodecQuality_Medium: UInt32 = 0
public let kAudioCodecQuality_Min: UInt32 = 0
public let kAudioCodecAppendInputBufferListSelect: UInt32 = 0
public let kAudioCodecAppendInputDataSelect: UInt32 = 0
public let kAudioCodecGetPropertyInfoSelect: UInt32 = 0
public let kAudioCodecGetPropertySelect: UInt32 = 0
public let kAudioCodecInitializeSelect: UInt32 = 0
public let kAudioCodecProduceOutputBufferListSelect: UInt32 = 0
public let kAudioCodecProduceOutputDataSelect: UInt32 = 0
public let kAudioCodecResetSelect: UInt32 = 0
public let kAudioCodecSetPropertySelect: UInt32 = 0
public let kAudioCodecUninitializeSelect: UInt32 = 0
// let kAudioCodecPropertyMinimumDelayMode: AudioCodecPropertyID
public let kAudioCodecDelayMode_Compatibility: UInt32 = 0
public let kAudioCodecDelayMode_Minimum: UInt32 = 0
public let kAudioCodecDelayMode_Optimal: UInt32 = 0
// let kAudioCodecPropertyAvailableBitRateRange: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableInputChannelLayoutTags: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableInputSampleRates: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableNumberChannels: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableOutputChannelLayoutTags: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableOutputSampleRates: AudioCodecPropertyID
// let kAudioCodecPropertyDoesSampleRateConversion: AudioCodecPropertyID
// let kAudioCodecPropertyFormatInfo: AudioCodecPropertyID
// let kAudioCodecPropertyInputFormatsForOutputFormat: AudioCodecPropertyID
// let kAudioCodecPropertyMinimumNumberInputPackets: AudioCodecPropertyID
// let kAudioCodecPropertyMinimumNumberOutputPackets: AudioCodecPropertyID
// let kAudioCodecPropertyOutputFormatsForInputFormat: AudioCodecPropertyID
// let kAudioCodecPropertySupportedInputFormats: AudioCodecPropertyID
// let kAudioCodecPropertySupportedOutputFormats: AudioCodecPropertyID
public let kAudioCodecBadPropertySizeError: OSStatus = 0
public let kAudioCodecIllegalOperationError: OSStatus = 0
public let kAudioCodecNoError: OSStatus = 0
public let kAudioCodecNotEnoughBufferSpaceError: OSStatus = 0
public let kAudioCodecStateError: OSStatus = 0
public let kAudioCodecUnknownPropertyError: OSStatus = 0
public let kAudioCodecUnspecifiedError: OSStatus = 0
public let kAudioCodecUnsupportedFormatError: OSStatus = 0
public let kAudioCodecBadDataError: OSStatus = 0
public let kCAClock_CannotSetTimeError: OSStatus = 0
public let kCAClock_InvalidPlayRateError: OSStatus = 0
public let kCAClock_InvalidPropertySizeError: OSStatus = 0
public let kCAClock_InvalidSMPTEFormatError: OSStatus = 0
public let kCAClock_InvalidSMPTEOffsetError: OSStatus = 0
public let kCAClock_InvalidSyncModeError: OSStatus = 0
public let kCAClock_InvalidSyncSourceError: OSStatus = 0
public let kCAClock_InvalidTimeFormatError: OSStatus = 0
public let kCAClock_InvalidTimebaseError: OSStatus = 0
public let kCAClock_InvalidTimebaseSourceError: OSStatus = 0
public let kCAClock_InvalidUnitError: OSStatus = 0
public let kCAClock_UnknownPropertyError: OSStatus = 0
public func AudioOutputUnitPublish(_ a: UnsafePointer<AudioComponentDescription>, _ b: CFString, _ c: UInt32, _ d: AudioUnit) -> OSStatus { _idle(); return -4 }
public func AudioSessionSetActive(_ a: Bool) -> OSStatus { _idle(); return -4 }
public func AudioSessionSetActiveWithFlags(_ a: Bool, _ b: UInt32) -> OSStatus { _idle(); return -4 }
// let kAudioUnitProperty_DistanceAttenuationData: AudioUnitPropertyID
public let kAudioUnitErr_IllegalInstrument: OSStatus = 0
public let kAudioUnitErr_InstrumentTypeNotFound: OSStatus = 0
// let kAUSamplerProperty_BankAndPreset: AudioUnitPropertyID
// let kAUSamplerProperty_LoadPresetFromBank: AudioUnitPropertyID
// let kAUVoiceIOProperty_VoiceProcessingQuality: AudioUnitPropertyID
// let kAUVoiceIOProperty_DuckNonVoiceAudio: AudioUnitPropertyID
public let kAudioSessionProperty_AudioRoute: Int = 0
public let kAudioQueueTimePitchAlgorithm_LowQualityZeroLatency: UInt32 = 0
public let kAudioUnitSubType_AUiPodTime: UInt32 = 0
public let kSpeakerConfiguration_5_0: Int = 0
public let kSpeakerConfiguration_5_1: Int = 0
public let kSpeakerConfiguration_HeadPhones: Int = 0
public let kSpeakerConfiguration_Quad: Int = 0
public let kSpeakerConfiguration_Stereo: Int = 0
// let kAudioUnitProperty_SpeakerConfiguration: AudioUnitPropertyID
// let kAudioUnitProperty_PannerMode: AudioUnitPropertyID
// let kMusicDeviceProperty_GroupOutputBus: AudioUnitPropertyID
// let kMusicDeviceProperty_SoundBankFSSpec: AudioUnitPropertyID
// let kAudioUnitProperty_3DMixerAttenuationCurve: AudioUnitPropertyID
// let kAudioUnitProperty_3DMixerDistanceAtten: AudioUnitPropertyID
// let kAudioUnitProperty_3DMixerDistanceParams: AudioUnitPropertyID
// let kAudioUnitProperty_3DMixerRenderingFlags: AudioUnitPropertyID
// let kAudioUnitProperty_DopplerShift: AudioUnitPropertyID
// let kAudioUnitProperty_ReverbPreset: AudioUnitPropertyID
public let kAudioSession_AudioRouteChangeKey_OldRoute: String = "kAudioSession_AudioRouteChangeKey_OldRoute"
public let AU_SUPPORT_INTERAPP_AUDIO: Int32 = 0
// let kAudioFormatProperty_HardwareCodecCapabilities: AudioFormatPropertyID
// let kAudioCodecBitRateFormat: AudioCodecPropertyID
// let kAudioCodecDoesSampleRateConversion: AudioCodecPropertyID
// let kAudioCodecExtendFrequencies: AudioCodecPropertyID
// let kAudioCodecInputFormatsForOutputFormat: AudioCodecPropertyID
// let kAudioCodecOutputFormatsForInputFormat: AudioCodecPropertyID
// let kAudioCodecOutputPrecedence: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableBitRates: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableInputChannelLayouts: AudioCodecPropertyID
// let kAudioCodecPropertyAvailableOutputChannelLayouts: AudioCodecPropertyID
// let kAudioCodecPropertyInputChannelLayout: AudioCodecPropertyID
// let kAudioCodecPropertyOutputChannelLayout: AudioCodecPropertyID
// let kAudioCodecPropertyRequiresPacketDescription: AudioCodecPropertyID
// let kAudioCodecPropertyZeroFramesPadded: AudioCodecPropertyID
// let kAudioCodecUseRecommendedSampleRate: AudioCodecPropertyID
public let kAudioCodecBitRateFormat_ABR: UInt32 = 0
public let kAudioCodecBitRateFormat_CBR: UInt32 = 0
public let kAudioCodecBitRateFormat_VBR: UInt32 = 0
public let kAudioCodecOutputPrecedenceBitRate: UInt32 = 0
public let kAudioCodecOutputPrecedenceNone: UInt32 = 0
public let kAudioCodecOutputPrecedenceSampleRate: UInt32 = 0
public let kHintAdvanced: UInt32 = 0
public let kHintBasic: UInt32 = 0
public let kHintHidden: UInt32 = 0
public let kAudioSessionCategory_UserInterfaceSoundEffects: Int = 0
public let kAudioSessionCategory_LiveAudio: Int = 0
public let kAUNodeInteraction_Connection: UInt32 = 0
public let kAUNodeInteraction_InputCallback: UInt32 = 0
// let kAUSoundIsolationParam_SoundToIsolate: AudioUnitParameterID
// let kAUSoundIsolationParam_WetDryMixPercent: AudioUnitParameterID
// let kAUVoiceIOProperty_OtherAudioDuckingConfiguration: AudioUnitPropertyID
public let kDynamicRangeCompressionProfile_GeneralCompression: UInt32 = 0
public let kDynamicRangeCompressionProfile_LateNight: UInt32 = 0
public let kDynamicRangeCompressionProfile_LimitedPlaybackRange: UInt32 = 0
public let kDynamicRangeCompressionProfile_NoisyEnvironment: UInt32 = 0
public let kDynamicRangeCompressionProfile_None: UInt32 = 0
public let kAUSoundIsolationSoundType_HighQualityVoice: Int = 0
public let kAUSoundIsolationSoundType_Voice: Int = 0
public let kAudioUnitConfigurationInfo_AvailableArchitectures: String = "kAudioUnitConfigurationInfo_AvailableArchitectures"
public let kAudioUnitConfigurationInfo_MIDIProtocol: String = "kAudioUnitConfigurationInfo_MIDIProtocol"
public let kAudioUnitConfigurationInfo_MigrateFromPlugin: String = "kAudioUnitConfigurationInfo_MigrateFromPlugin"
public let AUDIO_UNIT_VERSION: Int32 = 0
// let kAUAudioMixParameter_RemixAmount: AudioUnitParameterID
// let kAUAudioMixParameter_Style: AudioUnitParameterID
// let kAUAudioMixProperty_EnableSpatialization: AudioUnitPropertyID
// let kAUAudioMixProperty_SpatialAudioMixMetadata: AudioUnitPropertyID
public let kAudioCodecContentSource_AV_Spatial_Live: Int32 = 0
public let kAudioCodecContentSource_AV_Spatial_Offline: Int32 = 0
public let kAudioCodecContentSource_AV_Traditional_Live: Int32 = 0
public let kAudioCodecContentSource_AV_Traditional_Offline: Int32 = 0
public let kAudioCodecContentSource_Alarm_Spatial: Int32 = 0
public let kAudioCodecContentSource_Alarm_Traditional: Int32 = 0
public let kAudioCodecContentSource_AppleAV_Spatial_Live: Int32 = 0
public let kAudioCodecContentSource_AppleAV_Spatial_Offline: Int32 = 0
public let kAudioCodecContentSource_AppleAV_Traditional_Live: Int32 = 0
public let kAudioCodecContentSource_AppleAV_Traditional_Offline: Int32 = 0
public let kAudioCodecContentSource_AppleCapture_Spatial: Int32 = 0
public let kAudioCodecContentSource_AppleCapture_Spatial_Enhanced: Int32 = 0
public let kAudioCodecContentSource_AppleCapture_Traditional: Int32 = 0
public let kAudioCodecContentSource_AppleMusic_Spatial: Int32 = 0
public let kAudioCodecContentSource_AppleMusic_Traditional: Int32 = 0
public let kAudioCodecContentSource_ApplePassthrough: Int32 = 0
public let kAudioCodecContentSource_Capture_Spatial: Int32 = 0
public let kAudioCodecContentSource_Capture_Spatial_Enhanced: Int32 = 0
public let kAudioCodecContentSource_Capture_Traditional: Int32 = 0
public let kAudioCodecContentSource_FeedbackSound_Spatial: Int32 = 0
public let kAudioCodecContentSource_FeedbackSound_Traditional: Int32 = 0
public let kAudioCodecContentSource_Music_Spatial: Int32 = 0
public let kAudioCodecContentSource_Music_Traditional: Int32 = 0
public let kAudioCodecContentSource_OtherSystemSound_Spatial: Int32 = 0
public let kAudioCodecContentSource_OtherSystemSound_Traditional: Int32 = 0
public let kAudioCodecContentSource_Passthrough: Int32 = 0
public let kAudioCodecContentSource_Podcast_Audiobook_Spatial: Int32 = 0
public let kAudioCodecContentSource_Podcast_Audiobook_Traditional: Int32 = 0
public let kAudioCodecContentSource_Reserved: Int32 = 0
public let kAudioCodecContentSource_Ringtone_Spatial: Int32 = 0
public let kAudioCodecContentSource_Ringtone_Traditional: Int32 = 0
public let kAudioCodecContentSource_SpokenResponse_Spatial: Int32 = 0
public let kAudioCodecContentSource_SpokenResponse_Traditional: Int32 = 0
public let kAudioCodecContentSource_Unspecified: Int32 = 0
public let kAudioCodecDynamicRangeControlConfiguration_Capture: UInt32 = 0
public let kAudioCodecDynamicRangeControlConfiguration_Movie: UInt32 = 0
public let kAudioCodecDynamicRangeControlConfiguration_Music: UInt32 = 0
public let kAudioCodecDynamicRangeControlConfiguration_None: UInt32 = 0
public let kAudioCodecDynamicRangeControlConfiguration_Speech: UInt32 = 0
// let kAudioCodecPropertyASPFrequency: AudioCodecPropertyID
// let kAudioCodecPropertyContentSource: AudioCodecPropertyID
// let kAudioCodecPropertyDynamicRangeControlConfiguration: AudioCodecPropertyID
// let kAudioConverterPropertyChannelMixMap: AudioConverterPropertyID
// let kAudioConverterPropertyPerformDownmix: AudioConverterPropertyID
public let kAudioUnitErr_MultipleVoiceProcessors: OSStatus = 0
public let kAudioUnitSubType_AUAudioMix: UInt32 = 0
// let kReverb2Param_LegacyMode: AudioUnitParameterID
