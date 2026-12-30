// The names of Apple's StoreKitTest, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
import StoreKit

func _missing<T>(_ what: String = #function) -> T { fatalError("StoreKitTest: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SKTestSession: NSObject, @unchecked Sendable {
  open var storefront: String = ""
  open var locale: Locale = .current
  open var disableDialogs: Bool = false
  open var failTransactionsEnabled: Bool = false
  private var _failureError: SKError.Code?; open var failureError: SKError.Code { get { _failureError ?? _missing() } set { _failureError = newValue } }
  open var interruptedPurchasesEnabled: Bool = false
  open var askToBuyEnabled: Bool = false
  open var timeRate: SKTestSession.TimeRate = .oneRenewalEveryFifteenMinutes
  open var billingGracePeriodIsEnabled: Bool = false
  open var shouldEnterBillingRetryOnRenewal: Bool = false
  public convenience init(configurationFileNamed: String) throws { self.init() }
  public convenience init(contentsOf: URL) throws { self.init() }
  public convenience init(contentsOfURL: URL) throws { self.init() }
  open func resetToDefaultState() {  }
  open func allTransactions() -> [SKTestTransaction] { [] }
  open func deleteTransaction(identifier: Int) throws { throw _unavailable() }
  open func clearTransactions() {  }
  open func resolveIssueForTransaction(identifier: Int) throws { throw _unavailable() }
  open func approveAskToBuyTransaction(identifier: Int) throws { throw _unavailable() }
  open func declineAskToBuyTransaction(identifier: Int) throws { throw _unavailable() }
  open func enableAutoRenewForTransaction(identifier: Int) throws { throw _unavailable() }
  open func disableAutoRenewForTransaction(identifier: Int) throws { throw _unavailable() }
  open func forceRenewalOfSubscription(productIdentifier: String) throws { throw _unavailable() }
  open func expireSubscription(productIdentifier: String) throws { throw _unavailable() }
  open func requestPriceIncreaseConsentForTransaction(identifier: Int) throws { throw _unavailable() }
  open func consentToPriceIncreaseForTransaction(identifier: Int) throws { throw _unavailable() }
  open func declinePriceIncreaseForTransaction(identifier: Int) throws { throw _unavailable() }
  open func buyProduct(productIdentifier: String) throws { throw _unavailable() }
  open func refundTransaction(identifier: Int) throws { throw _unavailable() }
  open func buyProduct(identifier: Product.ID, options: Set<Product.PurchaseOption> = []) async throws -> Transaction { throw _unavailable() }
}
extension SKTestSession { public enum TimeRate: Int, Sendable {
  case oneRenewalEveryFifteenMinutes
  case oneRenewalEveryFiveMinutes
  case oneRenewalEveryMinute
  case oneRenewalEveryThirtySeconds
  case oneRenewalEveryTenSeconds
  case oneRenewalEveryTwoSeconds
  case realTime
  case monthlyRenewalEveryHour
  case monthlyRenewalEveryThirtyMinutes
  case monthlyRenewalEveryFifteenMinutes
  case monthlyRenewalEveryFiveMinutes
  case monthlyRenewalEveryThirtySeconds
  case oneHourIsOneDay
  case thirtyMinutesIsOneDay
  case fiveMinutesIsOneDay
  case oneMinuteIsOneDay
  case thirtySecondsIsOneDay
  case oneSecondIsOneDay
} }
open class SKTestTransaction: NSObject, @unchecked Sendable {
  open var identifier: Int = 0
  open var originalTransactionIdentifier: Int = 0
  open var productIdentifier: String = ""
  private var _state: SKPaymentTransactionState?; open var state: SKPaymentTransactionState { get { _state ?? _missing() } set { _state = newValue } }
  open var purchaseDate: Date = Date(timeIntervalSince1970: 0)
  open var cancelDate: Date? = nil
  open var expirationDate: Date? = nil
  open var autoRenewingEnabled: Bool = false
  open var hasPurchaseIssue: Bool = false
  open var isPendingPriceIncreaseConsent: Bool = false
  open var pendingAskToBuyConfirmation: Bool = false
}
public struct SKTestError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SKTestErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var fileNotFound: SKTestError.Code { .fileNotFound }
  public static var invalidAction: SKTestError.Code { .invalidAction }
  public static var invalidProductIdentifier: SKTestError.Code { .invalidProductIdentifier }
  public static var invalidProductType: SKTestError.Code { .invalidProductType }
  public static var invalidURL: SKTestError.Code { .invalidURL }
  public static var noSubscriptionFound: SKTestError.Code { .noSubscriptionFound }
  public static var noTransactionFound: SKTestError.Code { .noTransactionFound }
  public static var serviceUnavailable: SKTestError.Code { .serviceUnavailable }
}
extension SKTestError { public enum Code: Int, Sendable {
  case fileNotFound
  case invalidAction
  case invalidProductIdentifier
  case invalidProductType
  case invalidURL
  case noSubscriptionFound
  case noTransactionFound
  case serviceUnavailable
} }
open class SKAdTestSession: NSObject, @unchecked Sendable {
  open var postbacks: [SKAdTestPostback] = []
  open var developerPostbackURL: URL? = nil
  open func validateImpression(parameters: [String : Any], publicKey: String) throws { throw _unavailable() }
  open func validateWebAdImpressionPayload(_ a: Data, publicKey: String) throws { throw _unavailable() }
  open func setPostbacks(_ a: [SKAdTestPostback]) throws { throw _unavailable() }
  open func flushPostbacks(responses: @escaping ([String : SKAdTestPostbackResponse]?, (any Error)?) -> Void) {  }
}
open class SKAdTestPostback: NSObject, @unchecked Sendable {
  open var postbackURL: String = ""
  private var _version: SKAdTestPostbackVersion?; open var version: SKAdTestPostbackVersion { get { _version ?? _missing() } set { _version = newValue } }
  open var transactionIdentifier: String = ""
  open var postbackSequenceIndex: Int = 0
  open var isRegistered: Bool = false
  open var isRedownload: Bool = false
  open var adNetworkIdentifier: String = ""
  open var appStoreItemIdentifier: Int = 0
  open var sourceAppStoreItemIdentifier: Int = 0
  open var sourceDomain: String? = nil
  open var sourceIdentifier: String? = nil
  open var fidelityType: Int = 0
  open var fineConversionValue: Int = 0
  open var coarseConversionValue: SKAdNetwork.CoarseConversionValue? = nil
  open var didWin: Bool = false
  open var adCampaignIdentifier: Int = 0
  open var conversionValue: Int = 0
  public convenience init?(version: SKAdTestPostbackVersion, adNetworkIdentifier: String, sourceIdentifier: String, appStoreItemIdentifier: Int, sourceAppStoreItemIdentifier: Int, sourceDomain: String? = nil, fidelityType: Int, isRedownload: Bool, didWin: Bool, postbackURL: String) { self.init(); self.version = version; self.adNetworkIdentifier = adNetworkIdentifier; self.sourceIdentifier = sourceIdentifier; self.appStoreItemIdentifier = appStoreItemIdentifier; self.sourceAppStoreItemIdentifier = sourceAppStoreItemIdentifier; self.sourceDomain = sourceDomain; self.fidelityType = fidelityType; self.isRedownload = isRedownload; self.didWin = didWin; self.postbackURL = postbackURL }
  public convenience init?(version: SKAdTestPostbackVersion, adNetworkIdentifier: String, adCampaignIdentifier: Int, appStoreItemIdentifier: Int, sourceAppStoreItemIdentifier: Int, conversionValue: Int, fidelityType: Int, isRedownload: Bool, didWin: Bool, postbackURL: String) { self.init(); self.version = version; self.adNetworkIdentifier = adNetworkIdentifier; self.adCampaignIdentifier = adCampaignIdentifier; self.appStoreItemIdentifier = appStoreItemIdentifier; self.sourceAppStoreItemIdentifier = sourceAppStoreItemIdentifier; self.conversionValue = conversionValue; self.fidelityType = fidelityType; self.isRedownload = isRedownload; self.didWin = didWin; self.postbackURL = postbackURL }
  public static func winningPostbacks(withVersion: SKAdTestPostbackVersion, adNetworkIdentifier: String, sourceIdentifier: String, appStoreItemIdentifier: Int, sourceAppStoreItemIdentifier: Int, sourceDomain: String? = nil, fidelityType: Int, isRedownload: Bool, postbackURL: String) -> [SKAdTestPostback]? { nil }
}
open class SKAdTestPostbackResponse: NSObject, @unchecked Sendable {
  open var didSucceed: Bool = false
  open var httpResponse: HTTPURLResponse? = nil
  open var error: (any Error)? = nil
}
public struct SKAdTestPostbackVersion: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let version4_0 = SKAdTestPostbackVersion(rawValue: "version4_0")
  public static let version3_0 = SKAdTestPostbackVersion(rawValue: "version3_0")
  public static let version2_2 = SKAdTestPostbackVersion(rawValue: "version2_2")
  public static let version2_1 = SKAdTestPostbackVersion(rawValue: "version2_1")
}
public struct SKAdTestError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SKAdTestErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var missingSignature: SKAdTestError.Code { .missingSignature }
  public static var signatureInvalidKey: SKAdTestError.Code { .signatureInvalidKey }
  public static var signatureInvalidOrder: SKAdTestError.Code { .signatureInvalidOrder }
  public static var signatureMissingAdNetworkId: SKAdTestError.Code { .signatureMissingAdNetworkId }
  public static var signatureMissingAppAdamId: SKAdTestError.Code { .signatureMissingAppAdamId }
  public static var signatureMissingFidelityType: SKAdTestError.Code { .signatureMissingFidelityType }
  public static var signatureMissingNonce: SKAdTestError.Code { .signatureMissingNonce }
  public static var signatureMissingSourceAppAdamId: SKAdTestError.Code { .signatureMissingSourceAppAdamId }
  public static var signatureMissingSourceDomain: SKAdTestError.Code { .signatureMissingSourceDomain }
  public static var signatureMissingSourceIdentifier: SKAdTestError.Code { .signatureMissingSourceIdentifier }
  public static var signatureMissingTimestamp: SKAdTestError.Code { .signatureMissingTimestamp }
  public static var signatureUnknownError: SKAdTestError.Code { .signatureUnknownError }
  public static var signatureVerificationFailed: SKAdTestError.Code { .signatureVerificationFailed }
  public static var excessivePostbacks: SKAdTestError.Code { .excessivePostbacks }
  public static var invalidConversionValue: SKAdTestError.Code { .invalidConversionValue }
  public static var invalidPostbackURL: SKAdTestError.Code { .invalidPostbackURL }
  public static var invalidRunnerUpPostback: SKAdTestError.Code { .invalidRunnerUpPostback }
  public static var invalidWinningPostbackCount: SKAdTestError.Code { .invalidWinningPostbackCount }
  public static var malformedPostbacks: SKAdTestError.Code { .malformedPostbacks }
  public static var missingPostbacks: SKAdTestError.Code { .missingPostbacks }
  public static var misplacedWinnerPostback: SKAdTestError.Code { .misplacedWinnerPostback }
  public static var missingWinningPostback: SKAdTestError.Code { .missingWinningPostback }
  public static var noPendingPostbacks: SKAdTestError.Code { .noPendingPostbacks }
  public static var unlinkedWinningPostbacks: SKAdTestError.Code { .unlinkedWinningPostbacks }
  public static var invalidVersion: SKAdTestError.Code { .invalidVersion }
  public static var invalidImpressionId: SKAdTestError.Code { .invalidImpressionId }
  public static var invalidSourceAppAdamId: SKAdTestError.Code { .invalidSourceAppAdamId }
  public static var invalidSourceDomain: SKAdTestError.Code { .invalidSourceDomain }
  public static var invalidSourceIdentifier: SKAdTestError.Code { .invalidSourceIdentifier }
  public static var unknownError: SKAdTestError.Code { .unknownError }
  public static var invalidCampaignId: SKAdTestError.Code { .invalidCampaignId }
  public static var signatureMissingCampaignId: SKAdTestError.Code { .signatureMissingCampaignId }
  public static var conflictingSource: SKAdTestError.Code { .conflictingSource }
}
extension SKAdTestError { public enum Code: Int, Sendable {
  case missingSignature
  case signatureInvalidKey
  case signatureInvalidOrder
  case signatureMissingAdNetworkId
  case signatureMissingAppAdamId
  case signatureMissingFidelityType
  case signatureMissingNonce
  case signatureMissingSourceAppAdamId
  case signatureMissingSourceDomain
  case signatureMissingSourceIdentifier
  case signatureMissingTimestamp
  case signatureUnknownError
  case signatureVerificationFailed
  case excessivePostbacks
  case invalidConversionValue
  case invalidPostbackURL
  case invalidRunnerUpPostback
  case invalidWinningPostbackCount
  case malformedPostbacks
  case missingPostbacks
  case misplacedWinnerPostback
  case missingWinningPostback
  case noPendingPostbacks
  case unlinkedWinningPostbacks
  case invalidVersion
  case invalidImpressionId
  case invalidSourceAppAdamId
  case invalidSourceDomain
  case invalidSourceIdentifier
  case unknownError
  case invalidCampaignId
  case signatureMissingCampaignId
  case conflictingSource
} }
public struct StoreKitAppStoreSyncAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitAppTransactionAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitLoadProductsAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitManageSubscriptionsAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitOfferCodeRedeemAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitPurchaseAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitRefundRequestAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitSubscriptionStatusAPI: @unchecked Sendable {
  public init() {  }
}
public struct StoreKitVerificationAPI: @unchecked Sendable {
  public init() {  }
}
public enum SKTestFailures: Sendable {
}
extension SKTestFailures { public enum AppStoreSync: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum AppTransaction: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum LoadProducts: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum ManageSubscriptions: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum OfferCodeRedeem: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum Purchase: Sendable {
  case generic(StoreKitError)
  case purchase(Product.PurchaseError)
} }
extension SKTestFailures { public enum RefundRequest: Sendable {
  case generic(StoreKitError)
  case refundRequest(Transaction.RefundRequestError)
} }
extension SKTestFailures { public enum SubscriptionStatus: Sendable {
  case generic(StoreKitError)
} }
extension SKTestFailures { public enum Verification: Sendable {
  case verification(VerificationResult<Any>.VerificationError)
} }
public protocol FailableStoreKitAPI {
  associatedtype Failure
  static var appStoreSync: StoreKitAppStoreSyncAPI { get }
  static var appTransaction: StoreKitAppTransactionAPI { get }
  static var loadProducts: StoreKitLoadProductsAPI { get }
  static var manageSubscriptions: StoreKitManageSubscriptionsAPI { get }
  static var offerCodeRedeem: StoreKitOfferCodeRedeemAPI { get }
  static var purchase: StoreKitPurchaseAPI { get }
  static var refundRequest: StoreKitRefundRequestAPI { get }
  static var subscriptionStatus: StoreKitSubscriptionStatusAPI { get }
  static var verification: StoreKitVerificationAPI { get }
}
public protocol SKTestFailure {
}
public let SKTestErrorDomain: String = "SKTestErrorDomain"
public let SKAdTestErrorDomain: String = "SKAdTestErrorDomain"
