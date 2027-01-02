// Names of CoreTelephony that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreTelephony: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreTelephony: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CTTelephonyNetworkInfo { public struct RadioAccessTechnologyDidChangeMessage: @unchecked Sendable {
  public var serviceIdentifier: String = ""
  init() {}
} }
open class CTQuickSwitchManager: NSObject, @unchecked Sendable {
  open weak var delegate: (any CTQuickSwitchManager.Delegate)? = nil
  open func getDeviceState(_ a: @escaping (CTQuickSwitchState, (any Error)?) -> Void) { _idle(); return a(.active, _unavailable()) }
  open func getPhoneNumberState(forSuffix: String, completion: @escaping (CTQuickSwitchState, (any Error)?) -> Void) { _idle(); return completion(.active, _unavailable()) }
  public static func registerForLaunch(onQuickSwitchStateEvents: @escaping ((any Error)?) -> Void) { _idle() }
  public static func unregisterForLaunch(onQuickSwitchStateEvents: @escaping ((any Error)?) -> Void) { _idle() }
  open func getDeviceState() async throws -> CTQuickSwitchState { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CTQuickSwitchState, any Error>) in getDeviceState({ x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  open func getPhoneNumberState(forSuffix: String) async throws -> CTQuickSwitchState { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CTQuickSwitchState, any Error>) in getPhoneNumberState(forSuffix: forSuffix, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
public enum CTQuickSwitchState: Int, Sendable {
  case active = 2
  case failed = 0
  case notEnrolled = 1
  case passive = 3
}
extension CTQuickSwitchManager { public protocol Delegate: NSObjectProtocol {
  func quickSwitchManager(_ a: CTQuickSwitchManager, didChangeTo: CTQuickSwitchState)
} }
extension CTQuickSwitchManager.Delegate {
  public func quickSwitchManager(_ a: CTQuickSwitchManager, didChangeTo: CTQuickSwitchState) {  }
}
open class CTCellularPlanProvisioning: NSObject, @unchecked Sendable {
  open var supportsEmbeddedSIM: Bool = false
  open func supportsCellularPlan() -> Bool { _idle(); return false }
  open func addPlan(request: CTCellularPlanProvisioningRequest, properties: CTCellularPlanProperties? = nil, completionHandler: @escaping (CTCellularPlanProvisioningAddPlanResult) -> Void) { _idle(); return completionHandler(.unknown) }
  open func addPlan(with: CTCellularPlanProvisioningRequest, completionHandler: @escaping (CTCellularPlanProvisioningAddPlanResult) -> Void) { _idle(); return completionHandler(.unknown) }
  open func update(_ a: CTCellularPlanProperties, completionHandler: @escaping ((any Error)?) -> Void) { _idle(); return completionHandler(_unavailable()) }
  open func update(_ a: CTCellularPlanProperties) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in update(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
public enum CTCellularPlanProvisioningAddPlanResult: UInt, Sendable {
  case fail = 1
  case success = 2
  case unknown = 0
  case cancel = 3
}
open class CTCellularPlanProvisioningRequest: NSObject, @unchecked Sendable {
  open var address: String = ""
  open var confirmationCode: String? = nil
  open var eid: String? = nil
  open var iccid: String? = nil
  open var matchingID: String? = nil
  open var oid: String? = nil
}
open class CTCellularPlanProperties: NSObject, @unchecked Sendable {
  open var associatedIccid: String? = nil
  open var simCapability: CTCellularPlanCapability = .dataAndVoice
  open var supportedRegionCodes: [Locale.Region] = []
  open var lifecycleProperties: CTCellularPlanProperties.lifecycle? = nil
}
extension CTCellularPlanProperties { open class lifecycle: NSObject, @unchecked Sendable {
  open var expirationDate: DateComponents = DateComponents()
} }
public enum CTCellularPlanCapability: Int, Sendable {
  case dataAndVoice = 1
  case dataOnly = 0
}
open class CTCellularPlanStatus: NSObject, @unchecked Sendable {
  public static func getTokenWithCompletion(_ a: @escaping (String?, (any Error)?) -> Void) { _idle(); return a(nil, _unavailable()) }
  public static func checkValidity(ofToken: String, completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  public static func requestAuthorization(forPhoneNumber: String, completion: @escaping (CTCellularPlanStatusAuthorization, (any Error)?) -> Void) { _idle(); return completion(.notSupported, _unavailable()) }
  public static func getAuthorizationStatus(forPhoneNumber: String, completion: @escaping (CTCellularPlanStatusAuthorization, (any Error)?) -> Void) { _idle(); return completion(.notSupported, _unavailable()) }
  public static func getHintForPhoneNumber(_ a: String, completion: @escaping (CTCellularPlanStatusAvailability, CTCellularPlanStatusAvailabilityConfidence, (any Error)?) -> Void) { _idle(); return completion(.unavailable, .high, _unavailable()) }
  public static func getTokenWithCompletion() async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in getTokenWithCompletion({ x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult public static func checkValidity(ofToken: String) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in checkValidity(ofToken: ofToken, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public static func requestAuthorization(forPhoneNumber: String) async throws -> CTCellularPlanStatusAuthorization { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CTCellularPlanStatusAuthorization, any Error>) in requestAuthorization(forPhoneNumber: forPhoneNumber, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public static func getAuthorizationStatus(forPhoneNumber: String) async throws -> CTCellularPlanStatusAuthorization { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CTCellularPlanStatusAuthorization, any Error>) in getAuthorizationStatus(forPhoneNumber: forPhoneNumber, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public static func getHintForPhoneNumber(_ a: String) async throws -> (CTCellularPlanStatusAvailability, CTCellularPlanStatusAvailabilityConfidence) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(CTCellularPlanStatusAvailability, CTCellularPlanStatusAvailabilityConfidence), any Error>) in getHintForPhoneNumber(a, completion: { x, y, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x, y)) } }) } }
}
public enum CTCellularPlanStatusAuthorization: Int, Sendable {
  case authorized = 1
  case notAuthorized = 0
  case restricted = 2
  case notSupported = 3
}
public enum CTCellularPlanStatusAvailability: Int, Sendable {
  case available = 1
  case unavailable = 0
}
public enum CTCellularPlanStatusAvailabilityConfidence: Int, Sendable {
  case high = 1
  case low = 0
}
open class CTSubscriber: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open weak var delegate: (any CTSubscriberDelegate)? = nil
  open var carrierToken: Data? = nil
  open var isSIMInserted: Bool = false
  open func refreshCarrierToken() -> Bool { _idle(); return false }
}
public protocol CTSubscriberDelegate: NSObjectProtocol {
  func subscriberTokenRefreshed(_ a: CTSubscriber)
}
extension CTSubscriberDelegate {
  public func subscriberTokenRefreshed(_ a: CTSubscriber) {  }
}
open class CTSubscriberInfo: NSObject, @unchecked Sendable {
  public static func subscribers() -> [CTSubscriber] { _idle(); return [] }
  public static func subscriber() -> CTSubscriber { _idle(); return CTSubscriber() }
}
open class CTSlicingManager: NSObject, @unchecked Sendable {
  public static let shared: CTSlicingManager = CTSlicingManager()
  open var availableSliceAppCategories: [CTSlicingManager.AppCategory] = []
  open var activeSlices: [CTSlicingManager.Slice] = []
  open func activatePreferredSliceForCategory(_ a: CTSlicingManager.AppCategory) async throws { throw _unavailable() }
  open func disableSlicing() async throws { throw _unavailable() }
}
extension CTSlicingManager { public struct Slice: @unchecked Sendable {
  public var appCategory: CTSlicingManager.AppCategory = .gaming
  public var trafficClass: CTSlicingManager.TrafficClass? = nil
  public var networkInterfaceName: String = ""
  init() {}
} }
extension CTSlicingManager { public enum AppCategory: Int, Sendable, CaseIterable {
  case gaming
  case communication
  case streaming
  case missionCritical
} }
extension CTSlicingManager { public enum TrafficClass: Sendable, CaseIterable {
  case `any`
  case background
  case responsiveData
  case avStreaming
  case responsiveAV
  case video
  case voice
  case signaling
} }
public struct CTError: Swift.Error, @unchecked Sendable {
  public var domain: Int32 = 0
  public var error: Int32 = 0
  public init() {  }
  public init(domain: Int32, error: Int32) { self.domain = domain; self.error = error }
}
open class CTCall: NSObject, @unchecked Sendable {
  open var callID: String = ""
  open var callState: String = ""
}
open class CTCallCenter: NSObject, @unchecked Sendable {
  open var callEventHandler: ((CTCall) -> Void)? = nil
  open var currentCalls: Set<CTCall>? = nil
}
public let CTSubscriberTokenRefreshed: String = "CTSubscriberTokenRefreshed"
public let kCTErrorDomainMach: Int = 2
public let kCTErrorDomainNoError: Int = 0
public let kCTErrorDomainPOSIX: Int = 1
public let CTCallStateDialing: String = "CTCallStateDialing"
public let CTCallStateIncoming: String = "CTCallStateIncoming"
public let CTCallStateConnected: String = "CTCallStateConnected"
public let CTCallStateDisconnected: String = "CTCallStateDisconnected"
