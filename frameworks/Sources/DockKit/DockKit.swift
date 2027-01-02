// The names of Apple's DockKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreVideo
import AVFoundation
@_exported import simd
import Spatial

func _missing<T>(_ what: String = #function) -> T { fatalError("DockKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class DockAccessoryManager: NSObject, @unchecked Sendable {
  public static let shared: DockAccessoryManager = DockAccessoryManager()
  private var _accessoryStateChanges: DockAccessory.StateChanges?; open var accessoryStateChanges: DockAccessory.StateChanges { get { if let it = _accessoryStateChanges { return it }; let it: DockAccessory.StateChanges = DockAccessory.StateChanges(); _accessoryStateChanges = it; return it } set { _accessoryStateChanges = newValue } }
  open var isSystemTrackingEnabled: Bool = false
  open func setSystemTrackingEnabled(_ a: Bool) async throws { throw _unavailable() }
}
open class DockAccessory: NSObject, @unchecked Sendable {
  open var regionOfInterest: CGRect = .zero
  open var framingMode: DockAccessory.FramingMode = .automatic
  private var _motionStates: DockAccessory.MotionStates?; open var motionStates: DockAccessory.MotionStates { get { if let it = _motionStates { return it }; let it: DockAccessory.MotionStates = DockAccessory.MotionStates(); _motionStates = it; return it } set { _motionStates = newValue } }
  private var _limits: DockAccessory.Limits?; open var limits: DockAccessory.Limits { get { if let it = _limits { return it }; let it: DockAccessory.Limits = DockAccessory.Limits(); _limits = it; return it } set { _limits = newValue } }
  open var firmwareVersion: String? = nil
  open var hardwareModel: String? = nil
  private var _identifier: DockAccessory.Identifier?; open var identifier: DockAccessory.Identifier { get { if let it = _identifier { return it }; let it: DockAccessory.Identifier = DockAccessory.Identifier(); _identifier = it; return it } set { _identifier = newValue } }
  private var _accessoryEvents: DockAccessory.AccessoryEvents?; open var accessoryEvents: DockAccessory.AccessoryEvents { get { if let it = _accessoryEvents { return it }; let it: DockAccessory.AccessoryEvents = DockAccessory.AccessoryEvents(); _accessoryEvents = it; return it } set { _accessoryEvents = newValue } }
  private var _batteryStates: DockAccessory.BatteryStates?; open var batteryStates: DockAccessory.BatteryStates { get { if let it = _batteryStates { return it }; let it: DockAccessory.BatteryStates = DockAccessory.BatteryStates(); _batteryStates = it; return it } set { _batteryStates = newValue } }
  private var _trackingStates: DockAccessory.TrackingStates?; open var trackingStates: DockAccessory.TrackingStates { get { if let it = _trackingStates { return it }; let it: DockAccessory.TrackingStates = DockAccessory.TrackingStates(); _trackingStates = it; return it } set { _trackingStates = newValue } }
  open func selectSubject(at: CGPoint) async throws { throw _unavailable() }
  open func track(_ a: [AVMetadataObject], cameraInformation: DockAccessory.CameraInformation) async throws { throw _unavailable() }
  open func track(_ a: [DockAccessory.Observation], cameraInformation: DockAccessory.CameraInformation) async throws { throw _unavailable() }
  open func animate(motion: DockAccessory.Animation) async throws -> Progress { throw _unavailable() }
  open func setRegionOfInterest(_ a: CGRect) async throws { throw _unavailable() }
  open func setLimits(_ a: DockAccessory.Limits) throws { throw _unavailable() }
  open func setOrientation(_ a: Vector3D, duration: Duration, relative: Bool) throws -> Progress { throw _unavailable() }
  open func setOrientation(_ a: Rotation3D, duration: Duration, relative: Bool) throws -> Progress { throw _unavailable() }
  open func setAngularVelocity(_ a: Vector3D) async throws { throw _unavailable() }
  open func setFramingMode(_ a: DockAccessory.FramingMode) async throws { throw _unavailable() }
  open func selectSubjects(_ a: [UUID]) async throws { throw _unavailable() }
  open func setOrientation(_ a: Rotation3D, duration: Duration, relative: Bool) async throws -> Progress { throw _unavailable() }
  open func setOrientation(_ a: Vector3D, duration: Duration, relative: Bool) async throws -> Progress { throw _unavailable() }
  open func track(_ a: [DockAccessory.Observation], cameraInformation: DockAccessory.CameraInformation, image: CVPixelBuffer) async throws { throw _unavailable() }
  open func track(_ a: [AVMetadataObject], cameraInformation: DockAccessory.CameraInformation, image: CVPixelBuffer) async throws { throw _unavailable() }
}
extension DockAccessory { public struct Observation: @unchecked Sendable {
  public var faceYawAngle: Measurement<UnitAngle>? = nil
  public var rect: CGRect = .zero
  public var type: DockAccessory.Observation.ObservationType = .humanBody
  public var identifier: Int = 0
  public init(identifier: Int, type: DockAccessory.Observation.ObservationType, rect: CGRect, faceYawAngle: Measurement<UnitAngle>? = nil) { self.identifier = identifier; self.type = type; self.rect = rect; self.faceYawAngle = faceYawAngle }
  init() {}
} }
extension DockAccessory.Observation { public enum ObservationType: Sendable {
  case humanBody
  case humanFace
  case object
} }
extension DockAccessory { public struct CameraInformation: @unchecked Sendable {
  private var _cameraPosition: AVCaptureDevice.Position?; public var cameraPosition: AVCaptureDevice.Position { get { _cameraPosition ?? _missing() } set { _cameraPosition = newValue } }
  public var cameraIntrinsics: matrix_float3x3? = nil
  private var _captureDevice: AVCaptureDevice.DeviceType?; public var captureDevice: AVCaptureDevice.DeviceType { get { _captureDevice ?? _missing() } set { _captureDevice = newValue } }
  public var orientation: DockAccessory.CameraOrientation = .unknown
  public var referenceDimensions: CGSize? = nil
  public init(captureDevice: AVCaptureDevice.DeviceType, cameraPosition: AVCaptureDevice.Position, orientation: DockAccessory.CameraOrientation, cameraIntrinsics: matrix_float3x3? = nil, referenceDimensions: CGSize? = nil) { self.captureDevice = captureDevice; self.cameraPosition = cameraPosition; self.orientation = orientation; self.cameraIntrinsics = cameraIntrinsics; self.referenceDimensions = referenceDimensions }
  init() {}
} }
extension DockAccessory { public enum CameraOrientation: Sendable {
  case corrected
  case faceUp
  case faceDown
  case landscapeLeft
  case landscapeRight
  case portrait
  case portraitUpsideDown
  case unknown
} }
extension DockAccessory { public enum Animation: Sendable {
  case kapow
  case no
  case wakeup
  case yes
} }
extension DockAccessory { public enum FramingMode: Sendable, Codable {
  case automatic
  case center
  case left
  case right
} }
extension DockAccessory { public struct MotionState: @unchecked Sendable {
  private var _angularPositions: Vector3D?; public var angularPositions: Vector3D { get { _angularPositions ?? _missing() } set { _angularPositions = newValue } }
  private var _angularVelocities: Vector3D?; public var angularVelocities: Vector3D { get { _angularVelocities ?? _missing() } set { _angularVelocities = newValue } }
  public var timestamp: TimeInterval = 0
  public var error: (any Error)? = nil
  init() {}
} }
extension DockAccessory { public struct MotionStates: AsyncSequence, @unchecked Sendable {
  public typealias Element = DockAccessory.MotionState
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> DockAccessory.MotionState? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension DockAccessory { public struct Limits: @unchecked Sendable {
  public var pitch: DockAccessory.Limits.Limit? = nil
  public var roll: DockAccessory.Limits.Limit? = nil
  public var yaw: DockAccessory.Limits.Limit? = nil
  public init(yaw: DockAccessory.Limits.Limit? = nil, pitch: DockAccessory.Limits.Limit? = nil, roll: DockAccessory.Limits.Limit? = nil) { self.yaw = yaw; self.pitch = pitch; self.roll = roll }
  init() {}
} }
extension DockAccessory.Limits { public struct Limit: @unchecked Sendable {
  public var maximumSpeed: Double = 0
  private var _positionRange: Range<Double>?; public var positionRange: Range<Double> { get { _positionRange ?? _missing() } set { _positionRange = newValue } }
  public init(positionRange: Range<Double>, maximumSpeed: Double) throws { self.positionRange = positionRange; self.maximumSpeed = maximumSpeed }
  init() {}
} }
extension DockAccessory { public struct Identifier: @unchecked Sendable {
  public var name: String = ""
  public var category: DockAccessory.Category = .trackingStand
  public var uuid: UUID = UUID()
  init() {}
} }
extension DockAccessory { public enum Category: Sendable, Codable {
  case trackingStand
} }
extension DockAccessory { public enum State: Sendable {
  case docked
  case undocked
} }
extension DockAccessory { public struct StateChange: @unchecked Sendable {
  public var accessory: DockAccessory? = nil
  public var state: DockAccessory.State = .docked
  public var trackingButtonEnabled: Bool = false
  init() {}
} }
extension DockAccessory { public struct StateChanges: AsyncSequence, @unchecked Sendable {
  public typealias Element = DockAccessory.StateChange
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> DockAccessory.StateChange? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension DockAccessory { public struct AccessoryEvents: AsyncSequence, @unchecked Sendable {
  public typealias Element = DockAccessory.AccessoryEvent
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> DockAccessory.AccessoryEvent? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension DockAccessory { public struct BatteryState: @unchecked Sendable {
  public var batteryLevel: Double = 0
  public var chargeState: DockAccessory.BatteryChargeState = .charging
  public var lowBattery: Bool = false
  public var name: String = ""
  init() {}
} }
extension DockAccessory { public struct BatteryStates: AsyncSequence, @unchecked Sendable {
  public typealias Element = DockAccessory.BatteryState
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> DockAccessory.BatteryState? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension DockAccessory { public struct TrackedObject: @unchecked Sendable {
  public var identifier: UUID = UUID()
  public var rect: CGRect = .zero
  public var saliencyRank: Int? = nil
  init() {}
} }
extension DockAccessory { public struct TrackedPerson: @unchecked Sendable {
  public var identifier: UUID = UUID()
  public var lookingAtCameraConfidence: Double? = nil
  public var rect: CGRect = .zero
  public var saliencyRank: Int? = nil
  public var speakingConfidence: Double? = nil
  init() {}
} }
extension DockAccessory { public struct TrackingState: @unchecked Sendable {
  public var time: Date = Date(timeIntervalSince1970: 0)
  public var trackedSubjects: [DockAccessory.TrackedSubjectType] = []
  init() {}
} }
extension DockAccessory { public struct TrackingStates: AsyncSequence, @unchecked Sendable {
  public typealias Element = DockAccessory.TrackingState
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> DockAccessory.TrackingState? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension DockAccessory { public enum AccessoryEvent: Sendable {
  case button(id: Int, pressed: Bool)
  case cameraFlip
  case cameraShutter
  case cameraZoom(factor: Double)
} }
extension DockAccessory { public enum BatteryChargeState: Sendable {
  case charging
  case notChargeable
  case notCharging
} }
extension DockAccessory { public enum TrackedSubjectType: Sendable {
  case object(DockAccessory.TrackedObject)
  case person(DockAccessory.TrackedPerson)
} }
public enum DockKitError: Swift.Error, Sendable, LocalizedError {
  case invalidParameter
  case notConnected
  case notSupported
  case notSupportedByDevice
  case cameraTCCMissing
  case frameRateTooHigh
  case frameRateTooLow
  case noSubjectFound
}
