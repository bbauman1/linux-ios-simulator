// Names of CoreHaptics that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreHaptics: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreHaptics: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CHHapticEngine {
  public func playPattern(from: Data) throws { throw _unavailable() }
}
extension CHHapticDeviceCapability {
  public var supportsAudio: Bool { false }
  public var supportsHaptics: Bool { false }
  public func attributes(forDynamicParameter: CHHapticDynamicParameter.ID) throws -> any CHHapticParameterAttributes { throw _unavailable() }
  public func attributes(forEventParameter: CHHapticEvent.ParameterID, eventType: CHHapticEvent.EventType) throws -> any CHHapticParameterAttributes { throw _unavailable() }
}
public protocol CHHapticParameterAttributes {
  var defaultValue: Float { get }
  var minValue: Float { get }
  var maxValue: Float { get }
}
extension CHHapticParameterAttributes {
  public var defaultValue: Float { 0 }
  public var minValue: Float { 0 }
  public var maxValue: Float { 0 }
}
extension CHHapticPattern {
  public func exportDictionary() throws -> [CHHapticPattern.Key : Any] { throw _unavailable() }
}
extension CHHapticPattern { public struct Key: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let event = Key(rawValue: "event")
  public static let eventDuration = Key(rawValue: "eventDuration")
  public static let eventParameters = Key(rawValue: "eventParameters")
  public static let eventType = Key(rawValue: "eventType")
  public static let eventWaveformLoopEnabled = Key(rawValue: "eventWaveformLoopEnabled")
  public static let eventWaveformPath = Key(rawValue: "eventWaveformPath")
  public static let eventWaveformUseVolumeEnvelope = Key(rawValue: "eventWaveformUseVolumeEnvelope")
  public static let parameter = Key(rawValue: "parameter")
  public static let parameterCurve = Key(rawValue: "parameterCurve")
  public static let parameterCurveControlPoints = Key(rawValue: "parameterCurveControlPoints")
  public static let parameterID = Key(rawValue: "parameterID")
  public static let parameterValue = Key(rawValue: "parameterValue")
  public static let pattern = Key(rawValue: "pattern")
  public static let time = Key(rawValue: "time")
  public static let version = Key(rawValue: "version")
} }
extension CHHapticPatternPlayer {
  public func start(atTime: TimeInterval) throws { throw _unavailable() }
  public func stop(atTime: TimeInterval) throws { throw _unavailable() }
  public func cancel() throws { throw _unavailable() }
  public func sendParameters(_ a: [CHHapticDynamicParameter], atTime: TimeInterval) throws { throw _unavailable() }
  public func scheduleParameterCurve(_ a: CHHapticParameterCurve, atTime: TimeInterval) throws { throw _unavailable() }
  public var isMuted: Bool { false }
}
extension CHHapticAdvancedPatternPlayer {
  public var loopEnabled: Bool { false }
  public var loopEnd: TimeInterval { 0 }
  public var playbackRate: Float { 0 }
  public func pause(atTime: TimeInterval) throws { throw _unavailable() }
  public func resume(atTime: TimeInterval) throws { throw _unavailable() }
  public func seek(toOffset: TimeInterval) throws { throw _unavailable() }
  public var isMuted: Bool { false }
}
extension CHHapticEvent {
}
extension CHHapticEvent.EventType {
}
extension CHHapticEvent.ParameterID {
}
extension CHHapticEventParameter {
}
extension CHHapticDynamicParameter {
}
extension CHHapticDynamicParameter.ID {
}
extension CHHapticParameterCurve {
}
extension CHHapticParameterCurve.ControlPoint {
}
extension CHHapticError {
  public static var engineStartTimeout: CHHapticError.Code { .engineStartTimeout }
  public static var invalidEventTime: CHHapticError.Code { .invalidEventTime }
  public static var invalidEventType: CHHapticError.Code { .invalidEventType }
  public static var invalidPatternData: CHHapticError.Code { .invalidPatternData }
  public static var invalidPatternDictionary: CHHapticError.Code { .invalidPatternDictionary }
  public static var invalidPatternPlayer: CHHapticError.Code { .invalidPatternPlayer }
  public static var operationNotPermitted: CHHapticError.Code { .operationNotPermitted }
  public static var serverInterrupted: CHHapticError.Code { .serverInterrupted }
  public static var serverInitFailed: CHHapticError.Code { .serverInitFailed }
  public static var unknownError: CHHapticError.Code { .unknownError }
}
public let CHHapticAudioResourceKeyLoopEnabled: String = "CHHapticAudioResourceKeyLoopEnabled"
public let CHHapticAudioResourceKeyUseVolumeEnvelope: String = "CHHapticAudioResourceKeyUseVolumeEnvelope"
public let CoreHapticsErrorDomain: String = "CoreHapticsErrorDomain"
