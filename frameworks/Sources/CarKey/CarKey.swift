// The names of Apple's CarKey, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CarKey: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class CarKeyRemoteControl: NSObject, @unchecked Sendable {
  public static func start(delegate: any CarKeyRemoteControlSessionDelegate, subscriptionRange: ClosedRange<Int>? = nil, with: DispatchQueue? = nil) async throws -> CarKeyRemoteControlSession { throw _unavailable() }
  public static func registerForLaunchOnCarKeyEvent() throws { throw _unavailable() }
  public static func unregisterForLaunchOnCarKeyEvent() throws { throw _unavailable() }
}
open class CarKeyRemoteControlSession: NSObject, @unchecked Sendable {
  open var vehicleReports: [VehicleReport] = []
  open func perform(_ a: RemoteKeylessEntryAction) throws -> RemoteKeylessEntryAction.ExecutionRequest { throw _unavailable() }
  open func perform(_ a: RemoteKeylessEntryEnduringAction) throws -> RemoteKeylessEntryEnduringAction.EnduringExecutionRequest { throw _unavailable() }
  open func sendPassthroughData(_ a: Data, toVehicle: String) throws { throw _unavailable() }
  open func end() throws { throw _unavailable() }
  open func isPassiveEntryAvailable(forVehicle: String) throws -> Bool { throw _unavailable() }
  open func perform(_ a: RemoteKeylessEntryConfigurableEnduringAction, continuationStrategy: CarKeyRemoteControlSession.ContinuationStrategy) throws -> RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest { throw _unavailable() }
  open func sign(data: Data, forVehicle: String) throws -> CarKeyRemoteControlSession.Attestation { throw _unavailable() }
}
extension CarKeyRemoteControlSession { public struct Attestation: @unchecked Sendable {
  public var appBundleIdentifier: String = ""
  public var nonce: Data = Data()
  public var signature: Data = Data()
  public var signedData: Data = Data()
  init() {}
} }
extension CarKeyRemoteControlSession { public enum ContinuationStrategy: Sendable {
  case automatic
  case manual
} }
public protocol CarKeyRemoteControlSessionDelegate: NSObjectProtocol {
  func remoteControlSession(_ a: CarKeyRemoteControlSession, vehicleDidUpdateReport: VehicleReport)
  func remoteControlSession(_ a: CarKeyRemoteControlSession, didReceivePassthroughData: Data, fromVehicle: String)
  func remoteControlSession(_ a: CarKeyRemoteControlSession, didInvalidateWithError: CarKeyErrorCode)
  func remoteControlSession(_ a: CarKeyRemoteControlSession, didCreateKey: String, forVehicle: String)
}
extension CarKeyRemoteControlSessionDelegate {
  public func remoteControlSession(_ a: CarKeyRemoteControlSession, vehicleDidUpdateReport: VehicleReport) {  }
  public func remoteControlSession(_ a: CarKeyRemoteControlSession, didReceivePassthroughData: Data, fromVehicle: String) {  }
  public func remoteControlSession(_ a: CarKeyRemoteControlSession, didInvalidateWithError: CarKeyErrorCode) {  }
  public func remoteControlSession(_ a: CarKeyRemoteControlSession, didCreateKey: String, forVehicle: String) {  }
}
public struct VehicleReport: @unchecked Sendable {
  public var identifier: String = ""
  public var isConnected: Bool = false
  public var supportedFunctions: [FunctionIdentifier] = []
  init() {}
  public func status(for a: FunctionIdentifier) throws -> FunctionStatus? { throw _unavailable() }
  public func proprietaryData(for a: FunctionIdentifier) throws -> Data? { throw _unavailable() }
}
public struct FunctionStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public struct RemoteKeylessEntryAction: @unchecked Sendable {
  private var _functionID: FunctionIdentifier?; public var functionID: FunctionIdentifier { get { _functionID ?? _missing() } set { _functionID = newValue } }
  private var _actionID: ActionIdentifier?; public var actionID: ActionIdentifier { get { _actionID ?? _missing() } set { _actionID = newValue } }
  public var recipientVehicleID: String = ""
  public init(functionID: FunctionIdentifier, actionID: ActionIdentifier, vehicleID: String) { self.functionID = functionID; self.actionID = actionID }
  init() {}
}
extension RemoteKeylessEntryAction { open class ExecutionRequest: NSObject, @unchecked Sendable {
  open func results() async throws -> ExecutionStatus { throw _unavailable() }
} }
public struct ExecutionStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public struct RemoteKeylessEntryEnduringAction: @unchecked Sendable {
  private var _functionID: FunctionIdentifier?; public var functionID: FunctionIdentifier { get { _functionID ?? _missing() } set { _functionID = newValue } }
  private var _actionID: ActionIdentifier?; public var actionID: ActionIdentifier { get { _actionID ?? _missing() } set { _actionID = newValue } }
  public var recipientVehicleID: String = ""
  public init(functionID: FunctionIdentifier, actionID: ActionIdentifier, vehicleID: String) { self.functionID = functionID; self.actionID = actionID }
  init() {}
}
extension RemoteKeylessEntryEnduringAction { open class EnduringExecutionRequest: NSObject, @unchecked Sendable {
  open func results() async throws -> ExecutionStatus { throw _unavailable() }
  open func stop() throws { throw _unavailable() }
} }
public struct FunctionIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public struct ActionIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public enum CarKeyErrorCode: Sendable {
  case AnotherRequestInProgress
  case ClientInBackground
  case EnduringRequestUsingEventMethod
  case FeatureNotSupported
  case FunctionUnknown
  case Internal
  case MessageTooLong
  case RequestNotInProgress
  case RequestTimedOut
  case SecurityViolation
  case SessionNotActive
  case VehicleNotConnected
  case VehicleNotFound
}
public struct RemoteKeylessEntryConfigurableEnduringAction: @unchecked Sendable {
  private var _actionID: ActionIdentifier?; public var actionID: ActionIdentifier { get { _actionID ?? _missing() } set { _actionID = newValue } }
  private var _functionID: FunctionIdentifier?; public var functionID: FunctionIdentifier { get { _functionID ?? _missing() } set { _functionID = newValue } }
  public var recipientVehicleID: String = ""
  public init(functionID: FunctionIdentifier, actionID: ActionIdentifier, vehicleID: String) { self.functionID = functionID; self.actionID = actionID }
  init() {}
}
extension RemoteKeylessEntryConfigurableEnduringAction { open class EnduringExecutionRequest: NSObject, @unchecked Sendable {
  private var _eventStream: AsyncStream<RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest.Event>?; open var eventStream: AsyncStream<RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest.Event> { get { _eventStream ?? _missing() } set { _eventStream = newValue } }
  open func results() async throws -> ExecutionStatus { throw _unavailable() }
  open func stop() throws { throw _unavailable() }
} }
extension RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest { public struct ContinuationRequest: @unchecked Sendable {
  public var data: Data? = nil
  init() {}
  public func confirm(_ a: Data?) throws { throw _unavailable() }
} }
extension RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest { public enum Event: Sendable {
  case receivedContinuationRequest(RemoteKeylessEntryConfigurableEnduringAction.EnduringExecutionRequest.ContinuationRequest)
} }
