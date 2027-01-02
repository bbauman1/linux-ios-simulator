// The names of Apple's NearbyInteraction, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import simd
import ARKit

func _missing<T>(_ what: String = #function) -> T { fatalError("NearbyInteraction: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum NIAlgorithmConvergenceStatus: Sendable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  case converged
  case notConverged([NIAlgorithmConvergenceStatus.Reason])
  case unknown
}
extension NIAlgorithmConvergenceStatus { public struct Reason: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public var localizedDescription: String? = nil
  public static var insufficientMovement: NIAlgorithmConvergenceStatus.Reason { var it = Reason(); it._which = "insufficientMovement"; return it }
  public static var insufficientHorizontalSweep: NIAlgorithmConvergenceStatus.Reason { var it = Reason(); it._which = "insufficientHorizontalSweep"; return it }
  public static var insufficientVerticalSweep: NIAlgorithmConvergenceStatus.Reason { var it = Reason(); it._which = "insufficientVerticalSweep"; return it }
  public static var insufficientLighting: NIAlgorithmConvergenceStatus.Reason { var it = Reason(); it._which = "insufficientLighting"; return it }
  public static var insufficientSignalStrength: NIAlgorithmConvergenceStatus.Reason { var it = Reason(); it._which = "insufficientSignalStrength"; return it }
  init() {}
} }
open class NIDLTDOAConfiguration: NIConfiguration, @unchecked Sendable {
  open var networkIdentifier: Int = 0
  open var discoveryMethod: NIDLTDOAConfiguration.DiscoveryMethod = .wifi
  public convenience init(networkIdentifier: Int) { self.init(); self.networkIdentifier = networkIdentifier }
  public convenience init(networkIdentifier: Int, discoveryMethod: NIDLTDOAConfiguration.DiscoveryMethod) { self.init(); self.networkIdentifier = networkIdentifier; self.discoveryMethod = discoveryMethod }
}
extension NIDLTDOAConfiguration { public enum DiscoveryMethod: Int, Sendable {
  case wifi
  case bluetoothLowEnergy
} }
open class NIDLTDOAMeasurement: NSObject, @unchecked Sendable {
  open var address: Int = 0
  open var clusterInitiatorAddress: Int = 0
  private var _coordinates: simd_double3?; open var coordinates: simd_double3 { get { if let it = _coordinates { return it }; let it: simd_double3 = .init(); _coordinates = it; return it } set { _coordinates = newValue } }
  open var coordinatesType: NIDLTDOACoordinatesType = .geodetic
  open var signalStrength: Double = 0
  open var floorElevation: NIDLTDOAMeasurement.FloorElevation? = nil
  open var receiveTime: Double = 0
  open var transmitTime: Double = 0
  open var measurementType: NIDLTDOAMeasurementType = .poll
  open var carrierFrequencyOffset: Double = 0
  open var responderClockFrequencyOffset: Double? = nil
  open var rawReceiveTime: UInt64 = 0
  open var rawTransmitTime: UInt64 = 0
}
extension NIDLTDOAMeasurement { open class FloorElevation: NSObject, @unchecked Sendable {
  open var floorNumber: Int = 0
  open var height: Double = 0
} }
public enum NIDLTDOACoordinatesType: Int, Sendable {
  case geodetic
  case relative
}
public enum NIDLTDOAMeasurementType: Int, Sendable {
  case poll
  case response
  case final
}
open class NIAlgorithmConvergence: NSObject, @unchecked Sendable {
  open var status: NIAlgorithmConvergenceStatus = .unknown
}
open class NINearbyAccessoryConfiguration: NIConfiguration, @unchecked Sendable {
  private var _accessoryDiscoveryToken: NIDiscoveryToken?; open var accessoryDiscoveryToken: NIDiscoveryToken { get { if let it = _accessoryDiscoveryToken { return it }; let it: NIDiscoveryToken = NIDiscoveryToken(); _accessoryDiscoveryToken = it; return it } set { _accessoryDiscoveryToken = newValue } }
  open var isCameraAssistanceEnabled: Bool = false
  public convenience init(data: Data) throws { self.init() }
  public convenience init(accessoryData: Data, bluetoothPeerIdentifier: UUID) throws { self.init() }
  public convenience init(bluetoothChannelSoundingIdentifier: UUID, previousBluetoothIdentifier: UUID? = nil) { self.init() }
}
open class NINearbyObject: NSObject, @unchecked Sendable {
  private var _discoveryToken: NIDiscoveryToken?; open var discoveryToken: NIDiscoveryToken { get { if let it = _discoveryToken { return it }; let it: NIDiscoveryToken = NIDiscoveryToken(); _discoveryToken = it; return it } set { _discoveryToken = newValue } }
  open var distance: Float? = nil
  open var direction: simd_float3? = nil
  open var horizontalAngle: Float? = nil
  open var verticalDirectionEstimate: NINearbyObject.VerticalDirectionEstimate = .unknown
}
extension NINearbyObject { public enum VerticalDirectionEstimate: Int, Sendable {
  case unknown
  case same
  case above
  case below
  case aboveOrBelow
} }
extension NINearbyObject { public enum RemovalReason: Int, Sendable {
  case peerEnded
  case timeout
} }
open class NINearbyPeerConfiguration: NIConfiguration, @unchecked Sendable {
  private var _peerDiscoveryToken: NIDiscoveryToken?; open var peerDiscoveryToken: NIDiscoveryToken { get { if let it = _peerDiscoveryToken { return it }; let it: NIDiscoveryToken = NIDiscoveryToken(); _peerDiscoveryToken = it; return it } set { _peerDiscoveryToken = newValue } }
  open var isCameraAssistanceEnabled: Bool = false
  open var isExtendedDistanceMeasurementEnabled: Bool = false
  public convenience init(peerToken: NIDiscoveryToken) { self.init(); peerDiscoveryToken = peerToken }
}
open class NIConfiguration: NSObject, @unchecked Sendable {
}
open class NISession: NSObject, @unchecked Sendable {
  /// As on an iPhone without the chip, and as in Apple's simulator without a second one beside it.
  public static var deviceCapabilities: any NIDeviceCapability { NoChip() }
  open var discoveryToken: NIDiscoveryToken? = nil
  open var configuration: NIConfiguration? = nil
  open var delegateQueue: DispatchQueue? = nil
  open weak var delegate: (any NISessionDelegate)? = nil
  public static var isSupported: Bool { false }
  open func run(_ a: NIConfiguration) {
    configuration = a; (delegateQueue ?? .main).async { [weak self] in if let self { delegate?.session(self, didInvalidateWith: NIError(.unsupportedPlatform)) } }
  }
  open func pause() {  }
  open func invalidate() {  }
  open func setARSession(_ a: ARSession) {  }
  open func worldTransform(for a: NINearbyObject) -> simd_float4x4? { nil }
  open func updateMotionState(_ a: NIMotionActivityState, forObjectWithToken: NIDiscoveryToken) {  }
}
public protocol NIDeviceCapability {
  var supportsPreciseDistanceMeasurement: Bool { get }
  var supportsDirectionMeasurement: Bool { get }
  var supportsCameraAssistance: Bool { get }
  var supportsExtendedDistanceMeasurement: Bool { get }
  var supportsDLTDOAMeasurement: Bool { get }
  var supportsBluetoothChannelSounding: Bool { get }
}
extension NIDeviceCapability {
  public var supportsPreciseDistanceMeasurement: Bool { false }
  public var supportsDirectionMeasurement: Bool { false }
  public var supportsCameraAssistance: Bool { false }
  public var supportsExtendedDistanceMeasurement: Bool { false }
  public var supportsDLTDOAMeasurement: Bool { false }
  public var supportsBluetoothChannelSounding: Bool { false }
}
struct NoChip: NIDeviceCapability {}
open class NIDiscoveryToken: NSObject, NSSecureCoding, @unchecked Sendable {
  public override init() {}
  open class var supportsSecureCoding: Bool { true }
  // Without a radio a token says nothing.
  public required init?(coder: NSCoder) {}
  open func encode(with coder: NSCoder) {}
  open var deviceCapabilities: any NIDeviceCapability = NoChip()
}
public enum NIMotionActivityState: Int, Sendable {
  case stationary = 1
  case moving = 2
  case unknown = 0
}
public protocol NISessionDelegate: NSObjectProtocol {
  func sessionDidStartRunning(_ a: NISession)
  func session(_ a: NISession, didUpdate: [NINearbyObject])
  func session(_ a: NISession, didGenerateShareableConfigurationData: Data, for c: NINearbyObject)
  func session(_ a: NISession, didRemove: [NINearbyObject], reason: NINearbyObject.RemovalReason)
  func sessionWasSuspended(_ a: NISession)
  func sessionSuspensionEnded(_ a: NISession)
  func session(_ a: NISession, didInvalidateWith: any Error)
  func session(_ a: NISession, didUpdateAlgorithmConvergence: NIAlgorithmConvergence, for c: NINearbyObject?)
  func session(_ a: NISession, didUpdateDLTDOA: [NIDLTDOAMeasurement])
}
extension NISessionDelegate {
  public func sessionDidStartRunning(_ a: NISession) {  }
  public func session(_ a: NISession, didUpdate: [NINearbyObject]) {  }
  public func session(_ a: NISession, didGenerateShareableConfigurationData: Data, for c: NINearbyObject) {  }
  public func session(_ a: NISession, didRemove: [NINearbyObject], reason: NINearbyObject.RemovalReason) {  }
  public func sessionWasSuspended(_ a: NISession) {  }
  public func sessionSuspensionEnded(_ a: NISession) {  }
  public func session(_ a: NISession, didInvalidateWith: any Error) {  }
  public func session(_ a: NISession, didUpdateAlgorithmConvergence: NIAlgorithmConvergence, for c: NINearbyObject?) {  }
  public func session(_ a: NISession, didUpdateDLTDOA: [NIDLTDOAMeasurement]) {  }
}
public struct NIError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.NearbyInteraction" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var activeSessionsLimitExceeded: NIError.Code { .activeSessionsLimitExceeded }
  public static var invalidConfiguration: NIError.Code { .invalidConfiguration }
  public static var resourceUsageTimeout: NIError.Code { .resourceUsageTimeout }
  public static var sessionFailed: NIError.Code { .sessionFailed }
  public static var unsupportedPlatform: NIError.Code { .unsupportedPlatform }
  public static var userDidNotAllow: NIError.Code { .userDidNotAllow }
  public static var invalidARConfiguration: NIError.Code { .invalidARConfiguration }
  public static var activeExtendedDistanceSessionsLimitExceeded: NIError.Code { .activeExtendedDistanceSessionsLimitExceeded }
  public static var incompatiblePeerDevice: NIError.Code { .incompatiblePeerDevice }
  public static var accessoryPeerDeviceUnavailable: NIError.Code { .accessoryPeerDeviceUnavailable }
}
extension NIError { public enum Code: Int, Sendable {
  /// `catch NIError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? NIError)?.code == code }
  case activeSessionsLimitExceeded
  case invalidConfiguration
  case resourceUsageTimeout
  case sessionFailed
  case unsupportedPlatform
  case userDidNotAllow
  case invalidARConfiguration
  case accessoryPeerDeviceUnavailable
  case incompatiblePeerDevice
  case activeExtendedDistanceSessionsLimitExceeded
} }
public let NIErrorDomain: String = "com.apple.NearbyInteraction"
