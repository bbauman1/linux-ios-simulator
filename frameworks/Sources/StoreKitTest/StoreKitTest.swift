// The rest of StoreKitTest. Only the names of the ad network's test session exist here.
@_exported import Foundation
import FoundationNetworking
import StoreKit

func _missing<T>(_ what: String = #function) -> T { fatalError("StoreKitTest: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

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
  /// `catch SKTestError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SKTestError)?.code == code }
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
  /// `catch SKAdTestError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SKAdTestError)?.code == code }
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
public let SKTestErrorDomain: String = "SKTestErrorDomain"
public let SKAdTestErrorDomain: String = "SKAdTestErrorDomain"
