@_exported import Foundation

// Core Haptics on a device without a Taptic Engine, as the iOS simulator is one: apps ask capabilitiesForHardware() and hear no.

public struct CHHapticError: Error, CustomNSError, Hashable, Sendable {
    public struct Code: RawRepresentable, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let engineNotRunning = Self(rawValue: -4805), operationNotPermitted = Self(rawValue: -4806), engineStartTimeout = Self(rawValue: -4808), notSupported = Self(rawValue: -4809)
        public static let serverInitFailed = Self(rawValue: -4810), serverInterrupted = Self(rawValue: -4811), invalidPatternPlayer = Self(rawValue: -4812), invalidPatternData = Self(rawValue: -4813)
        public static let invalidPatternDictionary = Self(rawValue: -4814), invalidEventType = Self(rawValue: -4821), invalidEventTime = Self(rawValue: -4822), unknownError = Self(rawValue: -4898)
    }
    public let code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { "com.apple.CoreHaptics" }
    public var errorCode: Int { code.rawValue }
    public static let notSupported = Code.notSupported, engineNotRunning = Code.engineNotRunning
}
public protocol CHHapticDeviceCapability {
    var supportsHaptics: Bool { get }
    var supportsAudio: Bool { get }
}
private struct None: CHHapticDeviceCapability { let supportsHaptics = false, supportsAudio = false }

public final class CHHapticEventParameter: NSObject {
    public let parameterID: CHHapticEvent.ParameterID
    public var value: Float
    public init(parameterID: CHHapticEvent.ParameterID, value: Float) { self.parameterID = parameterID; self.value = value }
}
public final class CHHapticDynamicParameter: NSObject {
    public struct ID: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let hapticIntensityControl = Self(rawValue: "HapticIntensityControl"), hapticSharpnessControl = Self(rawValue: "HapticSharpnessControl"), audioVolumeControl = Self(rawValue: "AudioVolumeControl")
    }
    public let parameterID: ID
    public var value: Float
    public var relativeTime: TimeInterval
    public init(parameterID: ID, value: Float, relativeTime: TimeInterval) { self.parameterID = parameterID; self.value = value; self.relativeTime = relativeTime }
}
public final class CHHapticParameterCurve: NSObject {
    public final class ControlPoint: NSObject {
        public var relativeTime: TimeInterval, value: Float
        public init(relativeTime: TimeInterval, value: Float) { self.relativeTime = relativeTime; self.value = value }
    }
    public let parameterID: CHHapticDynamicParameter.ID, controlPoints: [ControlPoint]
    public var relativeTime: TimeInterval
    public init(parameterID: CHHapticDynamicParameter.ID, controlPoints: [ControlPoint], relativeTime: TimeInterval) { self.parameterID = parameterID; self.controlPoints = controlPoints; self.relativeTime = relativeTime }
}
public final class CHHapticEvent: NSObject {
    public struct EventType: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let hapticTransient = Self(rawValue: "HapticTransient"), hapticContinuous = Self(rawValue: "HapticContinuous"), audioContinuous = Self(rawValue: "AudioContinuous"), audioCustom = Self(rawValue: "AudioCustom")
    }
    public struct ParameterID: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let hapticIntensity = Self(rawValue: "HapticIntensity")
        public static let hapticSharpness = Self(rawValue: "HapticSharpness")
        public static let attackTime = Self(rawValue: "AttackTime")
        public static let decayTime = Self(rawValue: "DecayTime")
        public static let releaseTime = Self(rawValue: "ReleaseTime")
        public static let sustained = Self(rawValue: "Sustained")
        public static let audioVolume = Self(rawValue: "AudioVolume")
        public static let audioPitch = Self(rawValue: "AudioPitch")
        public static let audioPan = Self(rawValue: "AudioPan")
        public static let audioBrightness = Self(rawValue: "AudioBrightness")
    }
    public let type: EventType, eventParameters: [CHHapticEventParameter]
    public var relativeTime: TimeInterval, duration: TimeInterval
    public init(eventType: EventType, parameters: [CHHapticEventParameter], relativeTime: TimeInterval, duration: TimeInterval = 0) {
        type = eventType; eventParameters = parameters; self.relativeTime = relativeTime; self.duration = duration
    }
    var sound: CHHapticAudioResourceID?
    public convenience init(audioResourceID: CHHapticAudioResourceID, parameters: [CHHapticEventParameter], relativeTime: TimeInterval, duration: TimeInterval = 0) {
        self.init(eventType: .audioCustom, parameters: parameters, relativeTime: relativeTime, duration: duration); sound = audioResourceID
    }
}
public typealias CHHapticAudioResourceID = Int
public final class CHHapticPattern: NSObject {
    public let duration: TimeInterval
    public init(events: [CHHapticEvent], parameters: [CHHapticDynamicParameter]) throws { duration = events.map { $0.relativeTime + $0.duration }.max() ?? 0 }
    public init(events: [CHHapticEvent], parameterCurves: [CHHapticParameterCurve]) throws { duration = events.map { $0.relativeTime + $0.duration }.max() ?? 0 }
    public init(dictionary: [Key: Any]) throws {
        guard let pattern = dictionary[.pattern] as? [[Key: Any]] else { throw CHHapticError(.invalidPatternDictionary) }
        let number = { (value: Any?) in (value as? NSNumber)?.doubleValue ?? value as? Double ?? 0 }
        duration = pattern.compactMap { $0[.event] as? [Key: Any] }.map { number($0[.time]) + number($0[.eventDuration]) }.max() ?? 0
    }
    /// From an AHAP file.
    public convenience init(contentsOf url: URL) throws {
        func keyed(_ value: Any) -> Any {
            if let all = value as? [String: Any] { return Dictionary(uniqueKeysWithValues: all.map { (Key(rawValue: $0.key), keyed($0.value)) }) }
            return (value as? [Any])?.map(keyed) ?? value
        }
        guard let file = keyed(try JSONSerialization.jsonObject(with: Data(contentsOf: url))) as? [Key: Any] else { throw CHHapticError(.invalidPatternData) }
        let pattern = (file[.pattern] as? [Any])?.compactMap { $0 as? [Key: Any] }
        try self.init(dictionary: file.merging(pattern.map { [.pattern: $0] } ?? [:]) { $1 })
    }
}
public let CHHapticTimeImmediate: TimeInterval = 0
public protocol CHHapticPatternPlayer: AnyObject {
    func start(atTime time: TimeInterval) throws
    func stop(atTime time: TimeInterval) throws
    func cancel() throws
    var isMuted: Bool { get set }
}
public protocol CHHapticAdvancedPatternPlayer: CHHapticPatternPlayer {
    var loopEnabled: Bool { get set }
    var playbackRate: Float { get set }
    var loopEnd: TimeInterval { get set }
    var isMuted: Bool { get set }
    var completionHandler: ((any Error)?) -> Void { get set }
}
/// Making one fails, because there is nothing to play on. Not an NSObject, whose init() could not throw.
public final class CHHapticEngine: @unchecked Sendable {
    public enum StoppedReason: Int, Sendable { case audioSessionInterrupt = 1, applicationSuspended, idleTimeout, notifyWhenFinished, engineDestroyed, gameControllerDisconnect, systemError = -1 }
    public enum FinishedAction: Int, Sendable { case stopEngine = 1, leaveEngineRunning }
    public class func capabilitiesForHardware() -> any CHHapticDeviceCapability { None() }
    public var stoppedHandler: (StoppedReason) -> Void = { _ in }, resetHandler: () -> Void = {}
    public var playsHapticsOnly = false, playsAudioOnly = false, isMutedForHaptics = false, isMutedForAudio = false, isAutoShutdownEnabled = false
    public let currentTime: TimeInterval = 0
    public init() throws { throw CHHapticError(.notSupported) }
    public init(audioSession: AnyObject?) throws { throw CHHapticError(.notSupported) }
    public func start() throws { throw CHHapticError(.notSupported) }
    @preconcurrency public func start(completionHandler: (@Sendable (Error?) -> Void)? = nil) { completionHandler?(CHHapticError(.notSupported)) }
    @preconcurrency public func stop(completionHandler: (@Sendable (Error?) -> Void)? = nil) { completionHandler?(nil) }
    public func notifyWhenPlayersFinished(finishedHandler: @escaping (Error?) -> FinishedAction) { _ = finishedHandler(CHHapticError(.notSupported)) }
    public func makePlayer(with pattern: CHHapticPattern) throws -> any CHHapticPatternPlayer { throw CHHapticError(.notSupported) }
    public func makeAdvancedPlayer(with pattern: CHHapticPattern) throws -> any CHHapticAdvancedPatternPlayer { throw CHHapticError(.notSupported) }
    public func registerAudioResource(_ url: URL, options: [AnyHashable: Any] = [:]) throws -> CHHapticAudioResourceID { throw CHHapticError(.notSupported) }
    public func unregisterAudioResource(_ resourceID: CHHapticAudioResourceID) throws { throw CHHapticError(.notSupported) }
    public func playPattern(from url: URL) throws { throw CHHapticError(.notSupported) }
}
