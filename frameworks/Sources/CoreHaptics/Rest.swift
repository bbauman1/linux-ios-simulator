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

extension CHHapticDeviceCapability {
  public func attributes(forDynamicParameter: CHHapticDynamicParameter.ID) throws -> any CHHapticParameterAttributes { throw _unavailable() }
  public func attributes(forEventParameter: CHHapticEvent.ParameterID, eventType: CHHapticEvent.EventType) throws -> any CHHapticParameterAttributes { throw _unavailable() }
}
public protocol CHHapticParameterAttributes: NSObjectProtocol {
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
  public static let event = Key(rawValue: "Event")
  public static let eventDuration = Key(rawValue: "EventDuration")
  public static let eventParameters = Key(rawValue: "EventParameters")
  public static let eventType = Key(rawValue: "EventType")
  public static let eventWaveformLoopEnabled = Key(rawValue: "EventWaveformLoopEnabled")
  public static let eventWaveformPath = Key(rawValue: "EventWaveformPath")
  public static let eventWaveformUseVolumeEnvelope = Key(rawValue: "EventWaveformUseVolumeEnvelope")
  public static let parameter = Key(rawValue: "Parameter")
  public static let parameterCurve = Key(rawValue: "ParameterCurve")
  public static let parameterCurveControlPoints = Key(rawValue: "ParameterCurveControlPoints")
  public static let parameterID = Key(rawValue: "ParameterID")
  public static let parameterValue = Key(rawValue: "ParameterValue")
  public static let pattern = Key(rawValue: "Pattern")
  public static let time = Key(rawValue: "Time")
  public static let version = Key(rawValue: "Version")
} }
extension CHHapticPatternPlayer {
  public func sendParameters(_ a: [CHHapticDynamicParameter], atTime: TimeInterval) throws { throw _unavailable() }
  public func scheduleParameterCurve(_ a: CHHapticParameterCurve, atTime: TimeInterval) throws { throw _unavailable() }
}
extension CHHapticAdvancedPatternPlayer {
  public var loopEnd: TimeInterval { 0 }
  public func pause(atTime: TimeInterval) throws { throw _unavailable() }
  public func resume(atTime: TimeInterval) throws { throw _unavailable() }
  public func seek(toOffset: TimeInterval) throws { throw _unavailable() }
  public var isMuted: Bool { false }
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
public let CHHapticAudioResourceKeyLoopEnabled: String = "LoopEnabled"
public let CHHapticAudioResourceKeyUseVolumeEnvelope: String = "UseVolumeEnvelope"
public let CoreHapticsErrorDomain: String = "com.apple.CoreHaptics"
