// The names of Apple's VideoSubscriberAccount, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("VideoSubscriberAccount: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class VSAccountManager: NSObject, @unchecked Sendable {
  open weak var delegate: (any VSAccountManagerDelegate)? = nil
  open func checkAccessStatus(options: [VSCheckAccessOption : Any] = [:], completionHandler: @escaping (VSAccountAccessStatus, (any Error)?) -> Void) { completionHandler(.notDetermined, _unavailable()) }
  @discardableResult open func enqueue(_ a: VSAccountMetadataRequest, completionHandler: @escaping (VSAccountMetadata?, (any Error)?) -> Void) -> VSAccountManagerResult { completionHandler(nil, _unavailable()); return VSAccountManagerResult() }
  open func checkAccessStatus(options: [VSCheckAccessOption : Any] = [:]) async throws -> VSAccountAccessStatus { try await withCheckedThrowingContinuation { (done: CheckedContinuation<VSAccountAccessStatus, any Error>) in checkAccessStatus(options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public protocol VSAccountManagerDelegate: NSObjectProtocol {
  func accountManager(_ a: VSAccountManager, present: UIViewController)
  func accountManager(_ a: VSAccountManager, dismiss: UIViewController)
  func accountManager(_ a: VSAccountManager, shouldAuthenticateAccountProviderWithIdentifier: String) -> Bool
}
extension VSAccountManagerDelegate {
  public func accountManager(_ a: VSAccountManager, present: UIViewController) {  }
  public func accountManager(_ a: VSAccountManager, dismiss: UIViewController) {  }
  public func accountManager(_ a: VSAccountManager, shouldAuthenticateAccountProviderWithIdentifier: String) -> Bool { false }
}
public struct VSCheckAccessOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let prompt = VSCheckAccessOption(rawValue: "VSCheckAccessOptionPrompt")
}
public enum VSAccountAccessStatus: Int, Sendable {
  case denied = 2
  case granted = 3
  case notDetermined = 0
  case restricted = 1
}
open class VSAccountMetadataRequest: NSObject, @unchecked Sendable {
  open var includeAccountProviderIdentifier: Bool = false
  open var includeAuthenticationExpirationDate: Bool = false
  open var attributeNames: [String] = []
  open var channelIdentifier: String? = nil
  open var supportedAccountProviderIdentifiers: [String] = []
  open var supportedAuthenticationSchemes: [VSAccountProviderAuthenticationScheme] = []
  open var verificationToken: String? = nil
  open var isInterruptionAllowed: Bool = false
  open var featuredAccountProviderIdentifiers: [String] = []
  open var forceAuthentication: Bool = false
  open var localizedVideoTitle: String? = nil
  open var applicationAccountProviders: [VSAccountApplicationProvider]? = nil
  open var accountProviderAuthenticationToken: String? = nil
}
open class VSAccountMetadata: NSObject, @unchecked Sendable {
  open var accountProviderIdentifier: String? = nil
  open var authenticationExpirationDate: Date? = nil
  open var accountProviderResponse: VSAccountProviderResponse? = nil
  open var samlAttributeQueryResponse: String? = nil
  open var verificationData: Data? = nil
}
open class VSAccountManagerResult: NSObject, @unchecked Sendable {
  open func cancel() {  }
}
open class VSAccountProviderResponse: NSObject, @unchecked Sendable {
  private var _authenticationScheme: VSAccountProviderAuthenticationScheme?; open var authenticationScheme: VSAccountProviderAuthenticationScheme { get { _authenticationScheme ?? _missing() } set { _authenticationScheme = newValue } }
  open var body: String? = nil
  open var status: String? = nil
}
public struct VSAccountProviderAuthenticationScheme: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let saml = VSAccountProviderAuthenticationScheme(rawValue: "SAML")
  public static let api = VSAccountProviderAuthenticationScheme(rawValue: "API")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct VSAppleSubscription: @unchecked Sendable {
  public var customerID: String = ""
  public var productCodes: [String] = []
  public init(customerID: String, productCodes: [String]) { self.customerID = customerID; self.productCodes = productCodes }
  init() {}
}
open class VSSubscriptionRegistrationCenter: NSObject, @unchecked Sendable {
  open func setCurrentSubscription(_ a: VSSubscription?) {  }
  public static func `default`() -> VSSubscriptionRegistrationCenter { VSSubscriptionRegistrationCenter() }
}
open class VSAccountApplicationProvider: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var localizedDisplayName: String = ""
  public convenience init(localizedDisplayName: String, identifier: String) { self.init(); self.localizedDisplayName = localizedDisplayName; self.identifier = identifier }
}
open class VSUserAccountManager: NSObject, @unchecked Sendable {
  public static let shared: VSUserAccountManager = VSUserAccountManager()
  private var _autoSignInToken: VSUserAccountManager.AutoSignInToken?; open var autoSignInToken: VSUserAccountManager.AutoSignInToken { get { if let it = _autoSignInToken { return it }; let it: VSUserAccountManager.AutoSignInToken = VSUserAccountManager.AutoSignInToken(); _autoSignInToken = it; return it } set { _autoSignInToken = newValue } }
  open func userAccounts(options: VSUserAccountManager.QueryOptions = []) async throws -> [VSUserAccount] { throw _unavailable() }
  open func update(_ a: VSUserAccount) async throws { throw _unavailable() }
  open func deleteAutoSignInToken() async throws { throw _unavailable() }
  open func requestAutoSignInAuthorization() async throws -> VSUserAccountManager.AutoSignInTokenUpdateContext { throw _unavailable() }
  open func updateAutoSignInToken(_ a: String, updateContext: VSUserAccountManager.AutoSignInTokenUpdateContext) async throws { throw _unavailable() }
}
extension VSUserAccountManager { public struct QueryOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let allDevices = QueryOptions(rawValue: 1 << 0)
} }
extension VSUserAccountManager { public struct AutoSignInToken: @unchecked Sendable {
  public var value: String? = nil
  public var authorization: VSUserAccountManager.AutoSignInAuthorization = .notDetermined
  init() {}
} }
extension VSUserAccountManager { public struct AutoSignInTokenUpdateContext: @unchecked Sendable {
  public var authorization: VSUserAccountManager.AutoSignInAuthorization = .notDetermined
  init() {}
} }
extension VSUserAccountManager { public enum AutoSignInAuthorization: Sendable {
  case notDetermined
  case granted
  case denied
} }
public struct VSUserAccount: @unchecked Sendable {
  public var accountProviderIdentifier: String? = nil
  public var accountType: VSUserAccount.AccountType = .free
  public var authenticationData: String? = nil
  public var billingIdentifier: String? = nil
  public var deviceCategory: VSUserAccount.OriginatingDeviceCategory = .mobile
  public var identifier: String? = nil
  public var isFromCurrentDevice: Bool = false
  public var isSignedOut: Bool = false
  public var requiresSystemTrust: Bool = false
  public var subscriptionBillingCycleEndDate: Date? = nil
  public var tierIdentifiers: [String]? = nil
  public var updateURL: URL? = nil
  public var appleSubscription: VSAppleSubscription? = nil
  public init(accountType: VSUserAccount.AccountType, updateURL: URL? = nil) { self.accountType = accountType; self.updateURL = updateURL }
  init() {}
}
extension VSUserAccount { public enum AccountType: Int, Sendable {
  case free
  case paid
} }
extension VSUserAccount { public enum OriginatingDeviceCategory: Int, Sendable {
  case mobile
  case other
} }
public struct VSError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "VSErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var accessNotGranted: VSError.Code { .accessNotGranted }
  public static var invalidVerificationToken: VSError.Code { .invalidVerificationToken }
  public static var providerRejected: VSError.Code { .providerRejected }
  public static var rejected: VSError.Code { .rejected }
  public static var serviceTemporarilyUnavailable: VSError.Code { .serviceTemporarilyUnavailable }
  public static var unsupported: VSError.Code { .unsupported }
  public static var unsupportedProvider: VSError.Code { .unsupportedProvider }
  public static var userCancelled: VSError.Code { .userCancelled }
}
extension VSError { public enum Code: Int, Sendable {
  /// `catch VSError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? VSError)?.code == code }
  case accessNotGranted
  case invalidVerificationToken
  case providerRejected
  case rejected
  case serviceTemporarilyUnavailable
  case unsupported
  case unsupportedProvider
  case userCancelled
} }
open class VSSubscription: NSObject, @unchecked Sendable {
  open var accessLevel: VSSubscriptionAccessLevel = .unknown
  open var billingIdentifier: String? = nil
  open var expirationDate: Date! = nil
  open var tierIdentifiers: [String]! = nil
}
public enum VSSubscriptionAccessLevel: Int, Sendable {
  case freeWithAccount = 1
  case paid = 2
  case unknown = 0
}
public let VSOpenTVProviderSettingsURLString: String = "prefs-tvprovider:"
public let VSErrorDomain: String = "VSErrorDomain"
public let VSErrorInfoKeySAMLResponse: String = "VSErrorInfoKeySAMLResponse"
public let VSErrorInfoKeySAMLResponseStatus: String = "VSErrorInfoKeySAMLResponseStatus"
public let VSErrorInfoKeyAccountProviderResponse: String = "VSErrorInfoKeyAccountProviderResponse"
public let VSErrorInfoKeyUnsupportedProviderIdentifier: String = "VSErrorInfoKeyUnsupportedProviderIdentifier"
