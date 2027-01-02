// The names of Apple's IdentityLookup, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("IdentityLookup: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ILMessageFilterExtensionContext: NSExtensionContext, @unchecked Sendable {
  open func deferQueryRequestToNetwork(completion: @escaping (ILNetworkResponse?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func deferQueryRequestToNetwork() async throws -> ILNetworkResponse { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ILNetworkResponse, any Error>) in deferQueryRequestToNetwork(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class ILMessageFilterExtension: NSObject, @unchecked Sendable {
}
open class ILMessageFilterQueryRequest: NSObject, @unchecked Sendable {
  open var sender: String? = nil
  open var messageBody: String? = nil
  open var receiverISOCountryCode: String? = nil
}
public protocol ILMessageFilterQueryHandling {
  func handle(_ a: ILMessageFilterQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterQueryResponse) -> Void)
}
extension ILMessageFilterQueryHandling {
  public func handle(_ a: ILMessageFilterQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterQueryResponse) -> Void) {  }
}
open class ILMessageFilterQueryResponse: NSObject, @unchecked Sendable {
  open var action: ILMessageFilterAction = .none
  open var subAction: ILMessageFilterSubAction = .none
}
open class ILNetworkResponse: NSObject, @unchecked Sendable {
  private var _urlResponse: HTTPURLResponse?; open var urlResponse: HTTPURLResponse { get { _urlResponse ?? _missing() } set { _urlResponse = newValue } }
  open var data: Data = Data()
}
public enum ILMessageFilterAction: Int, Sendable {
  case none
  case allow
  case junk
  case promotion
  case transaction
  public static var filter: ILMessageFilterAction { .none }
}
public struct ILMessageFilterError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.IdentityLookup.error.messagefilter" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var invalidNetworkURL: ILMessageFilterError.Code { .invalidNetworkURL }
  public static var networkRequestFailed: ILMessageFilterError.Code { .networkRequestFailed }
  public static var networkURLUnauthorized: ILMessageFilterError.Code { .networkURLUnauthorized }
  public static var redundantNetworkDeferral: ILMessageFilterError.Code { .redundantNetworkDeferral }
  public static var system: ILMessageFilterError.Code { .system }
}
extension ILMessageFilterError { public enum Code: Int, Sendable {
  /// `catch ILMessageFilterError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ILMessageFilterError)?.code == code }
  case system
  case invalidNetworkURL
  case networkURLUnauthorized
  case networkRequestFailed
  case redundantNetworkDeferral
} }
open class ILCommunication: NSObject, @unchecked Sendable {
  open var sender: String? = nil
  open var dateReceived: Date = Date(timeIntervalSince1970: 0)
}
open class ILMessageCommunication: ILCommunication, @unchecked Sendable {
  open var messageBody: String? = nil
}
open class ILCallCommunication: ILCommunication, @unchecked Sendable {
}
open class ILClassificationRequest: NSObject, @unchecked Sendable {
}
open class ILMessageClassificationRequest: ILClassificationRequest, @unchecked Sendable {
  open var messageCommunications: [ILMessageCommunication] = []
}
open class ILCallClassificationRequest: ILClassificationRequest, @unchecked Sendable {
  open var callCommunications: [ILCallCommunication] = []
}
open class ILClassificationResponse: NSObject, @unchecked Sendable {
  open var action: ILClassificationAction = .none
  open var userInfo: [String : Any]? = nil
  open var userString: String? = nil
  public convenience init(action: ILClassificationAction) { self.init(); self.action = action }
  public convenience init(classificationAction: ILClassificationAction) { self.init() }
}
public enum ILClassificationAction: Int, Sendable {
  case none = 0
  case reportJunk = 2
  case reportJunkAndBlockSender = 3
  case reportNotJunk = 1
}
open class ILMessageFilterCapabilitiesQueryRequest: NSObject, @unchecked Sendable {
}
public protocol ILMessageFilterCapabilitiesQueryHandling {
  func handle(_ a: ILMessageFilterCapabilitiesQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void)
}
extension ILMessageFilterCapabilitiesQueryHandling {
  public func handle(_ a: ILMessageFilterCapabilitiesQueryRequest, context: ILMessageFilterExtensionContext, completion: @escaping (ILMessageFilterCapabilitiesQueryResponse) -> Void) {  }
}
open class ILMessageFilterCapabilitiesQueryResponse: NSObject, @unchecked Sendable {
  open var promotionalSubActions: [ILMessageFilterSubAction] = []
  open var transactionalSubActions: [ILMessageFilterSubAction] = []
}
public enum ILMessageFilterSubAction: Int, Sendable {
  case none = 0
  case transactionalOthers = 10000
  case transactionalFinance = 10001
  case transactionalOrders = 10002
  case transactionalReminders = 10003
  case transactionalHealth = 10004
  case transactionalWeather = 10005
  case transactionalCarrier = 10006
  case transactionalRewards = 10007
  case transactionalPublicServices = 10008
  case promotionalOthers = 20000
  case promotionalOffers = 20001
  case promotionalCoupons = 20002
}
public protocol LiveCallerIDLookupProtocol {
  var context: LiveCallerIDLookupExtensionContext { get }
}
public protocol LiveCallerIDLookupExtensionConfiguration {
}
public struct LiveCallerIDLookupExtensionContext: @unchecked Sendable, Codable {
  public var serviceURL: URL = URL(fileURLWithPath: "/")
  public var tokenIssuerURL: URL = URL(fileURLWithPath: "/")
  public var userTierToken: Data = Data()
  public init(serviceURL: URL, tokenIssuerURL: URL, userTierToken: Data) { self.serviceURL = serviceURL; self.tokenIssuerURL = tokenIssuerURL; self.userTierToken = userTierToken }
  init() {}
}
public enum CallLookupExtensionStatus: Sendable {
  case disabled
  case enabled
}
open class LiveCallerIDLookupManager: NSObject, @unchecked Sendable {
  public static let shared: LiveCallerIDLookupManager = LiveCallerIDLookupManager()
  open func openSettings() async throws { throw _unavailable() }
  open func refreshPIRParameters(forExtensionWithIdentifier: String) async throws { throw _unavailable() }
  open func reset(forExtensionWithIdentifier: String) async throws { throw _unavailable() }
  open func status(forExtensionWithIdentifier: String) -> CallLookupExtensionStatus { .disabled }
  open func refreshExtensionContext(forExtensionWithIdentifier: String) async throws { throw _unavailable() }
}
// typealias BlockingInfoCoreDataPropertiesSet
// typealias IdentityInfoCoreDataPropertiesSet
// typealias LiveLookupDBExtensionCoreDataPropertiesSet
// typealias LiveLookupStoreCoreDataFrameworkManagedObject
// typealias LiveLookupStoreFoundationFrameworkSet
public let ILMessageFilterErrorDomain: String = "com.apple.IdentityLookup.error.messagefilter"
public let extensionPointName: String = "com.apple.live-lookup"
