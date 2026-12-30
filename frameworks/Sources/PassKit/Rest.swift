// Names of PassKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import Contacts

func _missing<T>(_ what: String = #function) -> T { fatalError("PassKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("PassKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension PKPaymentAuthorizationController {
  public static func supportsDisbursements() -> Bool { _idle(); return false }
  public static func supportsDisbursements(using: [PKPaymentNetwork]) -> Bool { _idle(); return false }
  public static func supportsDisbursements(using: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { _idle(); return false }
  public func dismiss() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in dismiss(completion: { _idle(); return done.resume(returning: ()) }) } }
}
extension PKPaymentAuthorizationControllerDelegate {
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectPaymentMethod: PKPaymentMethod, handler: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void) {  }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectPaymentMethod: PKPaymentMethod, completion: @escaping ([PKPaymentSummaryItem]) -> Void) { completion([]) }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didChangeCouponCode: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) {  }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectShippingContact: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) {  }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectShippingContact: PKContact, completion: @escaping (PKPaymentAuthorizationStatus, [PKShippingMethod], [PKPaymentSummaryItem]) -> Void) { completion(.success, [], []) }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectShippingMethod: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) {  }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didSelectShippingMethod: PKShippingMethod, completion: @escaping (PKPaymentAuthorizationStatus, [PKPaymentSummaryItem]) -> Void) { completion(.success, []) }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didRequestMerchantSessionUpdate: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void) {  }
  public func paymentAuthorizationController(_ a: PKPaymentAuthorizationController, didAuthorizePayment: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void) { completion(.success) }
  public func paymentAuthorizationControllerDidFinish(_ a: PKPaymentAuthorizationController) {  }
}
public protocol PKPaymentAuthorizationViewControllerDelegate: NSObjectProtocol {
}
extension PKPaymentAuthorizationViewControllerDelegate {
}
public enum PKPaymentButtonType: Int, Sendable {
  case plain
  case buy
  case addMoney
  case book
  case checkout
  case `continue`
  case contribute
  case donate
  case inStore
  case order
  case reload
  case rent
  case setUp
  case subscribe
  case support
  case tip
  case topUp
}
public enum PKPaymentButtonStyle: Int, Sendable {
  case white
  case whiteOutline
  case black
  case automatic
}
public struct PayWithApplePayButton: @unchecked Sendable {
  public init(_ a: PayWithApplePayButtonLabel, action: @escaping () -> Void) {  }
  public init(_ a: PayWithApplePayButtonLabel, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void) {  }
  public init(_ a: PayWithApplePayButtonLabel, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, onMerchantSessionRequested: @escaping () async -> PKPaymentRequestMerchantSessionUpdate) {  }
  init() {}
}
public struct PayWithApplePayButtonLabel: @unchecked Sendable {
  private var _which = ""
  public static var addMoney: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "addMoney"; return it }
  public static var book: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "book"; return it }
  public static var buy: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "buy"; return it }
  public static var checkout: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "checkout"; return it }
  public static var `continue`: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "continue"; return it }
  public static var contribute: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "contribute"; return it }
  public static var donate: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "donate"; return it }
  public static var inStore: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "inStore"; return it }
  public static var order: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "order"; return it }
  public static var plain: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "plain"; return it }
  public static var reload: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "reload"; return it }
  public static var rent: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "rent"; return it }
  public static var setUp: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "setUp"; return it }
  public static var subscribe: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "subscribe"; return it }
  public static var support: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "support"; return it }
  public static var tip: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "tip"; return it }
  public static var topUp: PayWithApplePayButtonLabel { var it = PayWithApplePayButtonLabel(); it._which = "topUp"; return it }
  init() {}
}
public struct PayWithApplePayButtonStyle: @unchecked Sendable {
  private var _which = ""
  public static var automatic: PayWithApplePayButtonStyle { var it = PayWithApplePayButtonStyle(); it._which = "automatic"; return it }
  public static var black: PayWithApplePayButtonStyle { var it = PayWithApplePayButtonStyle(); it._which = "black"; return it }
  public static var white: PayWithApplePayButtonStyle { var it = PayWithApplePayButtonStyle(); it._which = "white"; return it }
  public static var whiteOutline: PayWithApplePayButtonStyle { var it = PayWithApplePayButtonStyle(); it._which = "whiteOutline"; return it }
  init() {}
}
extension PKPaymentRequest {
  public static func paymentBillingAddressInvalidError(withKey: String, localizedDescription: String? = nil) -> any Error { _missing("paymentBillingAddressInvalidError") }
  public static func paymentContactInvalidError(withContactField: PKContactField, localizedDescription: String? = nil) -> any Error { _missing("paymentContactInvalidError") }
  public static func paymentShippingAddressInvalidError(withKey: String, localizedDescription: String? = nil) -> any Error { _missing("paymentShippingAddressInvalidError") }
  public static func paymentShippingAddressUnserviceableError(withLocalizedDescription: String? = nil) -> any Error { _missing("paymentShippingAddressUnserviceableError") }
  public static func paymentCouponCodeInvalidError(localizedDescription: String? = nil) -> any Error { _missing("paymentCouponCodeInvalidError") }
  public static func paymentCouponCodeExpiredError(localizedDescription: String? = nil) -> any Error { _missing("paymentCouponCodeExpiredError") }
}
extension PKPaymentNetwork {
}
extension PKPaymentRequest { public struct MerchantCategoryCode: @unchecked Sendable {
  init() {}
} }
extension PKMerchantCapability {
}
extension PKPaymentSummaryItem {
}
open class PKRecurringPaymentRequest: NSObject, @unchecked Sendable {
  open var paymentDescription: String = ""
  open var billingAgreement: String? = nil
  private var _regularBilling: PKRecurringPaymentSummaryItem?; open var regularBilling: PKRecurringPaymentSummaryItem { get { if let it = _regularBilling { return it }; let it: PKRecurringPaymentSummaryItem = PKRecurringPaymentSummaryItem(); _regularBilling = it; return it } set { _regularBilling = newValue } }
  open var trialBilling: PKRecurringPaymentSummaryItem? = nil
  open var tokenNotificationURL: URL? = nil
  open var managementURL: URL = URL(fileURLWithPath: "/")
  public convenience init(paymentDescription: String, regularBilling: PKRecurringPaymentSummaryItem, managementURL: URL) { self.init(); self.paymentDescription = paymentDescription; self.regularBilling = regularBilling; self.managementURL = managementURL }
}
open class PKAutomaticReloadPaymentRequest: NSObject, @unchecked Sendable {
  open var paymentDescription: String = ""
  open var billingAgreement: String? = nil
  private var _automaticReloadBilling: PKAutomaticReloadPaymentSummaryItem?; open var automaticReloadBilling: PKAutomaticReloadPaymentSummaryItem { get { if let it = _automaticReloadBilling { return it }; let it: PKAutomaticReloadPaymentSummaryItem = PKAutomaticReloadPaymentSummaryItem(); _automaticReloadBilling = it; return it } set { _automaticReloadBilling = newValue } }
  open var managementURL: URL = URL(fileURLWithPath: "/")
  open var tokenNotificationURL: URL? = nil
  public convenience init(paymentDescription: String, automaticReloadBilling: PKAutomaticReloadPaymentSummaryItem, managementURL: URL) { self.init(); self.paymentDescription = paymentDescription; self.automaticReloadBilling = automaticReloadBilling; self.managementURL = managementURL }
}
open class PKAutomaticReloadPaymentSummaryItem: NSObject, @unchecked Sendable {
  private var _thresholdAmount: NSDecimalNumber?; open var thresholdAmount: NSDecimalNumber { get { _thresholdAmount ?? _missing() } set { _thresholdAmount = newValue } }
}
open class PKDeferredPaymentRequest: NSObject, @unchecked Sendable {
  open var freeCancellationDate: Date? = nil
  open var billingAgreement: String? = nil
  open var paymentDescription: String = ""
  open var freeCancellationDateTimeZone: TimeZone? = nil
  private var _deferredBilling: PKDeferredPaymentSummaryItem?; open var deferredBilling: PKDeferredPaymentSummaryItem { get { if let it = _deferredBilling { return it }; let it: PKDeferredPaymentSummaryItem = PKDeferredPaymentSummaryItem(); _deferredBilling = it; return it } set { _deferredBilling = newValue } }
  open var managementURL: URL = URL(fileURLWithPath: "/")
  open var tokenNotificationURL: URL? = nil
  public convenience init(paymentDescription: String, deferredBilling: PKDeferredPaymentSummaryItem, managementURL: URL) { self.init(); self.paymentDescription = paymentDescription; self.deferredBilling = deferredBilling; self.managementURL = managementURL }
}
open class PKPaymentTokenContext: NSObject, @unchecked Sendable {
  open var merchantIdentifier: String = ""
  open var merchantDomain: String? = nil
  open var merchantName: String = ""
  open var externalIdentifier: String = ""
  private var _amount: NSDecimalNumber?; open var amount: NSDecimalNumber { get { _amount ?? _missing() } set { _amount = newValue } }
  public convenience init(merchantIdentifier: String, externalIdentifier: String, merchantName: String, merchantDomain: String? = nil, amount: NSDecimalNumber) { self.init(); self.merchantIdentifier = merchantIdentifier; self.externalIdentifier = externalIdentifier; self.merchantName = merchantName; self.merchantDomain = merchantDomain; self.amount = amount }
}
extension PKContactField {
}
open class PKDateComponentsRange: NSObject, @unchecked Sendable {
  open var startDateComponents: DateComponents = DateComponents()
  open var endDateComponents: DateComponents = DateComponents()
  public convenience init?(start: DateComponents, end: DateComponents) { self.init() }
  public convenience init?(startDateComponents: DateComponents, endDateComponents: DateComponents) { self.init(); self.startDateComponents = startDateComponents; self.endDateComponents = endDateComponents }
}
public enum PKShippingContactEditingMode: UInt, Sendable {
  case available
  case storePickup
  public static var enabled: PKShippingContactEditingMode { .available }
}
public struct PKAddressField: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let postalAddress = PKAddressField(rawValue: 1 << 0)
  public static let phone = PKAddressField(rawValue: 1 << 1)
  public static let email = PKAddressField(rawValue: 1 << 2)
  public static let name = PKAddressField(rawValue: 1 << 3)
  public static let all = PKAddressField(rawValue: 1 << 4)
}
extension PKPaymentRequest { public enum ApplePayLaterAvailability: Sendable {
  case unavailable(PKPaymentRequest.ApplePayLaterAvailability.Reason)
  case available
} }
extension PKPaymentRequest.ApplePayLaterAvailability { public enum Reason: Sendable {
  case itemIneligible
  case recurringTransaction
} }
open class PKDisbursementRequest: NSObject, @unchecked Sendable {
  private var _currency: Locale.Currency?; open var currency: Locale.Currency { get { _currency ?? _missing() } set { _currency = newValue } }
  private var _region: Locale.Region?; open var region: Locale.Region { get { if let it = _region { return it }; let it: Locale.Region = Locale.current.region ?? Locale.Region("US"); _region = it; return it } set { _region = newValue } }
  open var supportedRegions: [Locale.Region]? = nil
  open var summaryItems: [PKPaymentSummaryItem] = []
  open var applicationData: Data? = nil
  open var merchantIdentifier: String = ""
  open var merchantCapabilities: PKMerchantCapability = []
  open var supportedNetworks: [PKPaymentNetwork] = []
  open var recipientContact: PKContact? = nil
  open var requiredRecipientContactFields: [PKContactField] = []
  open var unsupportedPrimaryAccountIdentifiers: [String] = []
  open var isDelegatedRequest: Bool = false
  public convenience init(merchantIdentifier: String, currency: Locale.Currency, region: Locale.Region, supportedNetworks: [PKPaymentNetwork], merchantCapabilities: PKMerchantCapability, summaryItems: [PKPaymentSummaryItem]) { self.init(); self.merchantIdentifier = merchantIdentifier; self.currency = currency; self.region = region; self.supportedNetworks = supportedNetworks; self.merchantCapabilities = merchantCapabilities; self.summaryItems = summaryItems }
  public static func disbursementCardUnsupportedError() -> any Error { _missing("disbursementCardUnsupportedError") }
  public static func disbursementContactInvalidError(withContactField: PKContactField, localizedDescription: String? = nil) -> any Error { _missing("disbursementContactInvalidError") }
}
open class PKDisbursementSummaryItem: NSObject, @unchecked Sendable {
}
open class PKInstantFundsOutFeeSummaryItem: NSObject, @unchecked Sendable {
}
extension PKPaymentAuthorizationResult {
}
open class PKPaymentOrderDetails: NSObject, @unchecked Sendable {
  open var authenticationToken: String = ""
  open var orderIdentifier: String = ""
  open var orderTypeIdentifier: String = ""
  open var webServiceURL: URL = URL(fileURLWithPath: "/")
  public convenience init(orderTypeIdentifier: String, orderIdentifier: String, webServiceURL: URL, authenticationToken: String) { self.init(); self.orderTypeIdentifier = orderTypeIdentifier; self.orderIdentifier = orderIdentifier; self.webServiceURL = webServiceURL; self.authenticationToken = authenticationToken }
}
open class PKPaymentRequestMerchantSessionUpdate: NSObject, @unchecked Sendable {
  open var status: PKPaymentAuthorizationStatus = .success
  open var session: PKPaymentMerchantSession? = nil
  public convenience init(status: PKPaymentAuthorizationStatus, merchantSession: PKPaymentMerchantSession? = nil) { self.init(); self.status = status }
}
open class PKPaymentMerchantSession: NSObject, @unchecked Sendable {
  public convenience init(dictionary: [AnyHashable : Any]) { self.init() }
}
open class PKPaymentRequestPaymentMethodUpdate: NSObject, @unchecked Sendable {
  open var errors: [any Error]! = nil
  public convenience init(errors: [any Error]? = nil, paymentSummaryItems: [PKPaymentSummaryItem]) { self.init(); self.errors = errors }
}
open class PKPaymentRequestShippingContactUpdate: NSObject, @unchecked Sendable {
  open var errors: [any Error]! = nil
  open var shippingMethods: [PKShippingMethod] = []
  public convenience init(errors: [any Error]? = nil, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { self.init(); self.errors = errors; self.shippingMethods = shippingMethods }
}
open class PKPaymentRequestShippingMethodUpdate: NSObject, @unchecked Sendable {
}
open class PKPaymentRequestCouponCodeUpdate: NSObject, @unchecked Sendable {
  open var errors: [any Error]! = nil
  public convenience init(errors: [any Error]? = nil, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { self.init(); self.errors = errors }
}
open class PKPaymentRequestUpdate: NSObject, @unchecked Sendable {
  open var status: PKPaymentAuthorizationStatus = .success
  open var paymentSummaryItems: [PKPaymentSummaryItem] = []
  open var shippingMethods: [PKShippingMethod] = []
  open var automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest? = nil
  open var multiTokenContexts: [PKPaymentTokenContext]? = nil
  open var recurringPaymentRequest: PKRecurringPaymentRequest? = nil
  open var deferredPaymentRequest: PKDeferredPaymentRequest? = nil
  public convenience init(paymentSummaryItems: [PKPaymentSummaryItem]) { self.init(); self.paymentSummaryItems = paymentSummaryItems }
}
open class PKPaymentInformationEventExtension: NSObject, @unchecked Sendable {
}
public protocol PKPaymentInformationRequestHandling {
  func handle(_ a: PKBarcodeEventConfigurationRequest, completion: @escaping () -> Void)
  func handleInformationRequest(_ a: PKBarcodeEventMetadataRequest, completion: @escaping (PKBarcodeEventMetadataResponse) -> Void)
  func handle(_ a: PKBarcodeEventSignatureRequest, completion: @escaping (PKBarcodeEventSignatureResponse) -> Void)
}
extension PKPaymentInformationRequestHandling {
  public func handle(_ a: PKBarcodeEventConfigurationRequest, completion: @escaping () -> Void) { completion() }
  public func handleInformationRequest(_ a: PKBarcodeEventMetadataRequest, completion: @escaping (PKBarcodeEventMetadataResponse) -> Void) {  }
  public func handle(_ a: PKBarcodeEventSignatureRequest, completion: @escaping (PKBarcodeEventSignatureResponse) -> Void) {  }
}
open class PKBarcodeEventConfigurationRequest: NSObject, @unchecked Sendable {
  open var deviceAccountIdentifier: String = ""
  open var configurationDataType: PKBarcodeEventConfigurationDataType = .unknown
  open var configurationData: Data = Data()
}
public enum PKBarcodeEventConfigurationDataType: Int, Sendable {
  case signingCertificate
  case signingKeyMaterial
  case unknown
}
open class PKBarcodeEventMetadataRequest: NSObject, @unchecked Sendable {
  open var deviceAccountIdentifier: String = ""
  open var lastUsedBarcodeIdentifier: String = ""
}
open class PKBarcodeEventMetadataResponse: NSObject, @unchecked Sendable {
  open var paymentInformation: Data = Data()
  public convenience init(paymentInformation: Data) { self.init(); self.paymentInformation = paymentInformation }
}
open class PKBarcodeEventSignatureRequest: NSObject, @unchecked Sendable {
  open var amount: NSNumber = 0
  open var currencyCode: String = ""
  open var transactionDate: Date = Date(timeIntervalSince1970: 0)
  open var transactionIdentifier: String = ""
  open var transactionStatus: String = ""
  open var merchantName: String = ""
  open var rawMerchantName: String = ""
  open var partialSignature: Data = Data()
  open var barcodeIdentifier: String = ""
  open var deviceAccountIdentifier: String = ""
}
open class PKBarcodeEventSignatureResponse: NSObject, @unchecked Sendable {
  open var signedData: Data = Data()
  public convenience init(signedData: Data) { self.init(); self.signedData = signedData }
}
public struct PKDisbursementError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PKDisbursementErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var recipientContactInvalidError: PKDisbursementError.Code { .recipientContactInvalidError }
  public static var unknownError: PKDisbursementError.Code { .unknownError }
  public static var unsupportedCardError: PKDisbursementError.Code { .unsupportedCardError }
}
extension PKDisbursementError { public enum Code: Int, Sendable {
  case recipientContactInvalidError
  case unsupportedCardError
  case unknownError
} }
public struct PKDisbursementErrorKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let contactFieldUserInfoKey = PKDisbursementErrorKey(rawValue: "contactFieldUserInfoKey")
}
public struct PKPaymentError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PKPaymentErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var billingContactInvalidError: PKPaymentError.Code { .billingContactInvalidError }
  public static var shippingContactInvalidError: PKPaymentError.Code { .shippingContactInvalidError }
  public static var shippingAddressUnserviceableError: PKPaymentError.Code { .shippingAddressUnserviceableError }
  public static var couponCodeExpiredError: PKPaymentError.Code { .couponCodeExpiredError }
  public static var couponCodeInvalidError: PKPaymentError.Code { .couponCodeInvalidError }
  public static var unknownError: PKPaymentError.Code { .unknownError }
}
extension PKPaymentError { public enum Code: Int, Sendable {
  case couponCodeExpiredError
  case couponCodeInvalidError
  case billingContactInvalidError
  case shippingContactInvalidError
  case shippingAddressUnserviceableError
  case unknownError
} }
public struct PKPaymentErrorKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let postalAddressUserInfoKey = PKPaymentErrorKey(rawValue: "postalAddressUserInfoKey")
  public static let contactFieldUserInfoKey = PKPaymentErrorKey(rawValue: "contactFieldUserInfoKey")
}
public enum PKApplePayLaterAvailability: Int, Sendable {
  case available
  case unavailableItemIneligible
  case unavailableRecurringTransaction
}
open class PKObject: NSObject, @unchecked Sendable {
}
public enum PKAddPassButtonStyle: Int, Sendable {
  case black
  case blackOutline
}
open class PKLabeledValue: NSObject, @unchecked Sendable {
  open var label: String = ""
  open var value: String = ""
  public convenience init(label: String, value: String) { self.init(); self.label = label; self.value = value }
}
public struct AddPassToWalletButton: @unchecked Sendable {
  public init(_ a: PKEncryptionScheme, cardholderName: String, passStyle: PKAddPaymentPassStyle, primaryAccountSuffix: String? = nil, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) {  }
  public init(_ a: [PKPass], onCompletion: @escaping (Bool) -> Void) {  }
  public init(_ a: PKAddSecureElementPassConfiguration, onCompletion: @escaping (Result<[PKSecureElementPass], any Error>) -> Void) {  }
  public init(_ a: PKAddPaymentPassRequestConfiguration, onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) {  }
  public init(_ a: PKEncryptionScheme, primaryAccountSuffix: String, passStyle: PKAddPaymentPassStyle, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) {  }
  public init(action: @escaping () -> Void) {  }
  public init(carKeyPassword: String, supportedRadioTechnologies: PKRadioTechnology, issuerIdentifier: String, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) {  }
  init() {}
}
public struct AddPassToWalletButtonFilter: @unchecked Sendable {
  init() {}
  public static func paymentNetwork(_ a: PKPaymentNetwork) -> AddPassToWalletButtonFilter { _idle(); return AddPassToWalletButtonFilter() }
  public static func primaryAccountIdentifier(_ a: String) -> AddPassToWalletButtonFilter { _idle(); return AddPassToWalletButtonFilter() }
  public static func productIdentifier(_ a: String) -> AddPassToWalletButtonFilter { _idle(); return AddPassToWalletButtonFilter() }
}
public struct AddPassToWalletButtonResponse: @unchecked Sendable {
  public var certificates: [Data] = []
  public var nonce: Data = Data()
  public var nonceSignature: Data = Data()
  init() {}
}
public struct AddPassToWalletButtonStyle: @unchecked Sendable {
  private var _which = ""
  public static var black: AddPassToWalletButtonStyle { var it = AddPassToWalletButtonStyle(); it._which = "black"; return it }
  public static var blackOutline: AddPassToWalletButtonStyle { var it = AddPassToWalletButtonStyle(); it._which = "blackOutline"; return it }
  init() {}
}
extension PKPassLibrary {
  public func serviceProviderData(for a: PKSecureElementPass, completion: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func requestAuthorization(for a: PKPassLibrary.Capability, completion: @escaping (PKPassLibrary.AuthorizationStatus) -> Void) { _idle(); return completion(.notDetermined) }
  public func canAddSecureElementPass(primaryAccountIdentifier: String) -> Bool { _idle(); return false }
  public func canAddFelicaPass() -> Bool { _idle(); return false }
  public func replacePass(with: PKPass) -> Bool { _idle(); return false }
  public func present(_ a: PKSecureElementPass) { _idle() }
  public static func isSuppressingAutomaticPassPresentation() -> Bool { _idle(); return false }
  public func openPaymentSetup() { _idle() }
  public func sign(_ a: Data, using: PKSecureElementPass, completion: @escaping (Data?, Data?, (any Error)?) -> Void) { _idle(); return completion(nil, nil, _unavailable()) }
  public func canAddPaymentPass(withPrimaryAccountIdentifier: String) -> Bool { _idle(); return false }
  public static func isPaymentPassActivationAvailable() -> Bool { _idle(); return false }
  public func isPaymentPassActivationAvailable() -> Bool { _idle(); return false }
  public func present(_ a: PKPaymentPass) { _idle() }
  public func remotePaymentPasses() -> [PKPaymentPass] { _idle(); return [] }
  public func addPasses(data: [Data], completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) { _idle(); return completion(.didAddPasses) }
  public func addPasses(fromArchiveAt: URL, completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) { _idle(); return completion(.didAddPasses) }
  public func addPasses(fromArchiveData: Data, completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) { _idle(); return completion(.didAddPasses) }
  public func authorizationStatus(for a: PKPassLibrary.Capability) -> PKPassLibrary.AuthorizationStatus { _idle(); return .notDetermined }
  public func encryptedServiceProviderData(for a: PKSecureElementPass, completion: @escaping ([AnyHashable : Any]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func openPaymentSetup(merchantIdentifier: String) { _idle() }
  public func passes(withReaderIdentifier: String) -> Set<PKSecureElementPass> { _idle(); return [] }
  public func serviceProviderData(for a: PKSecureElementPass) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in serviceProviderData(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func sign(_ a: Data, using: PKSecureElementPass) async throws -> (Data, Data) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(Data, Data), any Error>) in sign(a, using: using, completion: { x, y, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x!, y!)) } }) } }
  public func encryptedServiceProviderData(for a: PKSecureElementPass) async throws -> [AnyHashable : Any] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AnyHashable : Any], any Error>) in encryptedServiceProviderData(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension PKPassLibrary { public enum AuthorizationStatus: Int, Sendable {
  case authorized
  case denied
  case notDetermined
  case restricted
} }
extension PKPassLibrary { public enum Capability: Int, Sendable {
  case backgroundAddPasses
} }
public enum PKPassLibraryAddPassesStatus: Int, Sendable {
  case didAddPasses
  case shouldReviewPasses
  case didCancelAddPasses
}
public enum PKAutomaticPassPresentationSuppressionResult: UInt, Sendable {
  case notSupported
  case alreadyPresenting
  case denied
  case cancelled
  case success
}
public struct PKPassLibraryNotificationKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let addedPassesUserInfoKey = PKPassLibraryNotificationKey(rawValue: "addedPassesUserInfoKey")
  public static let passTypeIdentifierUserInfoKey = PKPassLibraryNotificationKey(rawValue: "passTypeIdentifierUserInfoKey")
  public static let recoveredPassesUserInfoKey = PKPassLibraryNotificationKey(rawValue: "recoveredPassesUserInfoKey")
  public static let removedPassInfosUserInfoKey = PKPassLibraryNotificationKey(rawValue: "removedPassInfosUserInfoKey")
  public static let replacementPassesUserInfoKey = PKPassLibraryNotificationKey(rawValue: "replacementPassesUserInfoKey")
  public static let serialNumberUserInfoKey = PKPassLibraryNotificationKey(rawValue: "serialNumberUserInfoKey")
}
public struct PKPassLibraryNotificationName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let PKPassLibraryDidChange = PKPassLibraryNotificationName(rawValue: "PKPassLibraryDidChange")
  public static let PKPassLibraryRemotePaymentPassesDidChange = PKPassLibraryNotificationName(rawValue: "PKPassLibraryRemotePaymentPassesDidChange")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class PKSecureElementPass: NSObject, @unchecked Sendable {
  open var passActivationState: PKSecureElementPass.PassActivationState = .requiresActivation
  open var deviceAccountIdentifier: String = ""
  open var deviceAccountNumberSuffix: String = ""
  open var devicePassIdentifier: String? = nil
  open var pairedTerminalIdentifier: String? = nil
  open var primaryAccountIdentifier: String = ""
  open var primaryAccountNumberSuffix: String = ""
  open var isProvisioningAvailable: Bool = false
}
extension PKSecureElementPass { public enum PassActivationState: Int, Sendable {
  case requiresActivation
  case activating
  case activated
  case suspended
  case deactivated
} }
open class PKAddSecureElementPassConfiguration: NSObject, @unchecked Sendable {
  open var issuerIdentifier: String? = nil
  open var localizedDescription: String? = nil
}
public protocol PKAddSecureElementPassViewControllerDelegate: NSObjectProtocol {
}
extension PKAddSecureElementPassViewControllerDelegate {
}
extension PKPass {
  public func localizedValue(forFieldKey: String) -> Any? { _idle(); return nil }
}
open class PKPassRelevantDate: NSObject, @unchecked Sendable {
  open var date: Date? = nil
  open var interval: DateInterval? = nil
}
public protocol PKAddPassesViewControllerDelegate: NSObjectProtocol {
}
extension PKAddPassesViewControllerDelegate {
}
public struct AsyncShareablePassConfiguration: @unchecked Sendable {
  init() {}
}
extension AsyncShareablePassConfiguration { public enum Result: Sendable {
  case failure(any Error)
  case loading
  case success(PKAddShareablePassConfiguration)
} }
public protocol PKShareSecureElementPassViewControllerDelegate: NSObjectProtocol {
}
extension PKShareSecureElementPassViewControllerDelegate {
}
extension PKShareablePassMetadata { open class Preview: NSObject, @unchecked Sendable {
  open var ownerDisplayName: String? = nil
  open var provisioningTemplateIdentifier: String? = nil
  public convenience init(templateIdentifier: String) { self.init() }
} }
public enum PKShareSecureElementPassResult: Int, Sendable {
  case canceled
  case failed
  case shared
}
open class PKIdentityPhotoIDDescriptor: NSObject, @unchecked Sendable {
}
open class PKIdentityAnyOfDescriptor: NSObject, @unchecked Sendable {
  open var descriptors: [any PKIdentityDocumentDescriptor] = []
  public convenience init(descriptors: [any PKIdentityDocumentDescriptor]) { self.init(); self.descriptors = descriptors }
}
open class PKIdentityDriversLicenseDescriptor: NSObject, @unchecked Sendable {
}
open class PKIdentityNationalIDCardDescriptor: NSObject, @unchecked Sendable {
  open var region: Locale.Region? = nil
}
open class PKAddIdentityDocumentMetadata: NSObject, @unchecked Sendable {
  private var _preview: PKAddPassMetadataPreview?; open var preview: PKAddPassMetadataPreview { get { if let it = _preview { return it }; let it: PKAddPassMetadataPreview = PKAddPassMetadataPreview(); _preview = it; return it } set { _preview = newValue } }
  public convenience init(provisioningCredentialIdentifier: String, sharingInstanceIdentifier: String, cardTemplateIdentifier: String, issuingCountryCode: String, documentType: PKAddIdentityDocumentType, preview: PKAddPassMetadataPreview) { self.init(); self.preview = preview }
}
public enum PKAddIdentityDocumentType: Int, Sendable {
  case idCard
  case mDL
  case photoID
}
open class PKAddIdentityDocumentConfiguration: NSObject, @unchecked Sendable {
  private var _metadata: PKIdentityDocumentMetadata?; open var metadata: PKIdentityDocumentMetadata { get { if let it = _metadata { return it }; let it: PKIdentityDocumentMetadata = PKIdentityDocumentMetadata(); _metadata = it; return it } set { _metadata = newValue } }
  public static func forMetadata(_ a: PKIdentityDocumentMetadata, completion: @escaping (PKAddIdentityDocumentConfiguration?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public static func forMetadata(_ a: PKIdentityDocumentMetadata) async throws -> PKAddIdentityDocumentConfiguration { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PKAddIdentityDocumentConfiguration, any Error>) in forMetadata(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public struct JPKIPassContents: @unchecked Sendable {
  public var userIdentity: JPKIPassContents.UserIdentity? = nil
  public var signingIdentity: JPKIPassContents.SigningIdentity? = nil
  public init(_ a: PKPass) async throws {  }
  init() {}
}
extension JPKIPassContents { public struct UserIdentity: @unchecked Sendable {
  public var authenticationTriesRemaining: Int = 0
  init() {}
  public func changePIN(from: String, to: String) async throws { throw _unavailable() }
} }
extension JPKIPassContents.UserIdentity { public enum AuthenticationType: Sendable {
  case pin(String)
  case systemBiometric
} }
extension JPKIPassContents { public struct SigningIdentity: @unchecked Sendable {
  init() {}
  public func changePassword(from: String, to: String) async throws { throw _unavailable() }
} }
extension JPKIPassContents.SigningIdentity { public enum AuthenticationType: Sendable {
  case password(String)
} }
extension JPKIPassContents { public struct Signature: @unchecked Sendable {
  public var signatureData: Data = Data()
  init() {}
} }
extension JPKIPassContents { public struct Certificate: @unchecked Sendable {
  public var data: Data = Data()
  init() {}
} }
extension JPKIPassContents { public struct AuthenticationRequest: @unchecked Sendable {
  public init(type: JPKIPassContents.UserIdentity.AuthenticationType) {  }
  public init(type: JPKIPassContents.SigningIdentity.AuthenticationType) {  }
  init() {}
} }
extension JPKIPassContents { public protocol Identity {
  associatedtype IdentityType
  var authenticationTriesRemaining: Int { get }
} }
extension JPKIPassContents.Identity {
  public var authenticationTriesRemaining: Int { 0 }
}
extension JPKIPassContents { public enum Error: Swift.Error, Sendable {
  case appNotForeground
  case biometricUnavailable
  case incorrectUserAuthentication
  case invalidInput
  case resourceNotAvailable
  case unknownError
  case userAuthenticationFailed(remainingRetryAttempts: Int)
} }
open class PKAddPassMetadataPreview: NSObject, @unchecked Sendable {
  open var localizedDescription: String? = nil
}
open class PKIdentityDocumentMetadata: NSObject, @unchecked Sendable {
  open var cardConfigurationIdentifier: String = ""
  open var cardTemplateIdentifier: String = ""
  open var credentialIdentifier: String = ""
  open var serverEnvironmentIdentifier: String = ""
  open var sharingInstanceIdentifier: String = ""
  open var documentType: PKAddIdentityDocumentType = .idCard
  open var issuingCountryCode: String = ""
}
open class PKJapanIndividualNumberCardMetadata: NSObject, @unchecked Sendable {
  open var authenticationPassword: String? = nil
  private var _preview: PKAddPassMetadataPreview?; open var preview: PKAddPassMetadataPreview { get { if let it = _preview { return it }; let it: PKAddPassMetadataPreview = PKAddPassMetadataPreview(); _preview = it; return it } set { _preview = newValue } }
  open var signingPassword: String? = nil
  public convenience init(provisioningCredentialIdentifier: String, sharingInstanceIdentifier: String, cardConfigurationIdentifier: String, preview: PKAddPassMetadataPreview) { self.init(); self.preview = preview }
  public convenience init(provisioningCredentialIdentifier: String, sharingInstanceIdentifier: String, cardTemplateIdentifier: String, preview: PKAddPassMetadataPreview) { self.init(); self.preview = preview }
}
open class PKIdentityAuthorizationController: NSObject, @unchecked Sendable {
  open func checkCanRequestDocument(_ a: any PKIdentityDocumentDescriptor, completion: @escaping (Bool) -> Void) { _idle(); return completion(false) }
  open func requestDocument(_ a: PKIdentityRequest, completion: @escaping (PKIdentityDocument?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func cancelRequest() { _idle() }
  open func requestDocument(_ a: PKIdentityRequest) async throws -> PKIdentityDocument { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PKIdentityDocument, any Error>) in requestDocument(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class PKIdentityIntentToStore: NSObject, @unchecked Sendable {
  public static let mayStore: PKIdentityIntentToStore = PKIdentityIntentToStore()
  public static let willNotStore: PKIdentityIntentToStore = PKIdentityIntentToStore()
  public static func mayStore(days: Int) -> Self { _missing("mayStore") }
}
public protocol PKIdentityDocumentDescriptor {
  var elements: [PKIdentityElement] { get }
  var issuerIdentifiers: [Data] { get }
  func addElements(_ a: [PKIdentityElement], intentToStore: PKIdentityIntentToStore)
  func intentToStore(element: PKIdentityElement) -> PKIdentityIntentToStore?
}
extension PKIdentityDocumentDescriptor {
  public var elements: [PKIdentityElement] { [] }
  public var issuerIdentifiers: [Data] { [] }
  public func addElements(_ a: [PKIdentityElement], intentToStore: PKIdentityIntentToStore) {  }
  public func intentToStore(element: PKIdentityElement) -> PKIdentityIntentToStore? { nil }
}
open class PKIdentityElement: NSObject, @unchecked Sendable {
  public static let address: PKIdentityElement = PKIdentityElement()
  public static let dateOfBirth: PKIdentityElement = PKIdentityElement()
  public static let dhsTemporaryLawfulStatus: PKIdentityElement = PKIdentityElement()
  public static let documentDHSComplianceStatus: PKIdentityElement = PKIdentityElement()
  public static let documentIssueDate: PKIdentityElement = PKIdentityElement()
  public static let documentExpirationDate: PKIdentityElement = PKIdentityElement()
  public static let documentNumber: PKIdentityElement = PKIdentityElement()
  public static let drivingPrivileges: PKIdentityElement = PKIdentityElement()
  public static let eyeColor: PKIdentityElement = PKIdentityElement()
  public static let familyName: PKIdentityElement = PKIdentityElement()
  public static let givenName: PKIdentityElement = PKIdentityElement()
  public static let hairColor: PKIdentityElement = PKIdentityElement()
  public static let height: PKIdentityElement = PKIdentityElement()
  public static let issuingAuthority: PKIdentityElement = PKIdentityElement()
  public static let name: PKIdentityElement = PKIdentityElement()
  public static let nationality: PKIdentityElement = PKIdentityElement()
  public static let organDonorStatus: PKIdentityElement = PKIdentityElement()
  public static let placeOfBirth: PKIdentityElement = PKIdentityElement()
  public static let portrait: PKIdentityElement = PKIdentityElement()
  public static let sex: PKIdentityElement = PKIdentityElement()
  public static let signatureUsualMark: PKIdentityElement = PKIdentityElement()
  public static let weight: PKIdentityElement = PKIdentityElement()
  public static let veteranStatus: PKIdentityElement = PKIdentityElement()
  public static let age: PKIdentityElement = PKIdentityElement()
  public static func age(atLeast: Int) -> Self { _missing("age") }
}
open class PKIdentityRequest: NSObject, @unchecked Sendable {
  open var descriptor: (any PKIdentityDocumentDescriptor)? = nil
  open var nonce: Data? = nil
  open var merchantIdentifier: String? = nil
  open var usageDescriptionKey: String? = nil
}
open class PKIdentityDocument: NSObject, @unchecked Sendable {
  open var encryptedData: Data = Data()
}
public struct VerifyIdentityWithWalletButton: @unchecked Sendable {
  public init(_ a: VerifyIdentityWithWalletButtonLabel, action: @escaping () -> Void) {  }
  public init(_ a: VerifyIdentityWithWalletButtonLabel, request: PKIdentityRequest, onCompletion: @escaping (Result<PKIdentityDocument, any Error>) -> Void) {  }
  init() {}
}
public struct VerifyIdentityWithWalletButtonLabel: @unchecked Sendable {
  private var _which = ""
  public static var `continue`: VerifyIdentityWithWalletButtonLabel { var it = VerifyIdentityWithWalletButtonLabel(); it._which = "continue"; return it }
  public static var verify: VerifyIdentityWithWalletButtonLabel { var it = VerifyIdentityWithWalletButtonLabel(); it._which = "verify"; return it }
  public static var verifyAge: VerifyIdentityWithWalletButtonLabel { var it = VerifyIdentityWithWalletButtonLabel(); it._which = "verifyAge"; return it }
  public static var verifyIdentity: VerifyIdentityWithWalletButtonLabel { var it = VerifyIdentityWithWalletButtonLabel(); it._which = "verifyIdentity"; return it }
  init() {}
}
public struct VerifyIdentityWithWalletButtonStyle: @unchecked Sendable {
  private var _which = ""
  public static var black: VerifyIdentityWithWalletButtonStyle { var it = VerifyIdentityWithWalletButtonStyle(); it._which = "black"; return it }
  public static var blackOutline: VerifyIdentityWithWalletButtonStyle { var it = VerifyIdentityWithWalletButtonStyle(); it._which = "blackOutline"; return it }
  init() {}
}
open class PKPaymentPass: NSObject, @unchecked Sendable {
  open var activationState: PKPaymentPassActivationState = .activated
}
public enum PKPaymentPassActivationState: UInt, Sendable {
  case activated
  case requiresActivation
  case activating
  case suspended
  case deactivated
}
public protocol PKAddPaymentPassViewControllerDelegate: NSObjectProtocol {
}
extension PKAddPaymentPassViewControllerDelegate {
}
open class PKAddPaymentPassRequest: NSObject, @unchecked Sendable {
  open var activationData: Data? = nil
  open var encryptedPassData: Data? = nil
  open var ephemeralPublicKey: Data? = nil
  open var wrappedKey: Data? = nil
}
public enum PKAddPaymentPassError: Int, Swift.Error, Sendable {
  case unsupported
  case userCancelled
  case systemCancelled
}
open class PKAddPaymentPassRequestConfiguration: NSObject, @unchecked Sendable {
  open var paymentNetwork: PKPaymentNetwork? = nil
  open var primaryAccountIdentifier: String? = nil
  open var requiresFelicaSecureElement: Bool = false
  open var cardholderName: String? = nil
  private var _encryptionScheme: PKEncryptionScheme?; open var encryptionScheme: PKEncryptionScheme { get { _encryptionScheme ?? _missing() } set { _encryptionScheme = newValue } }
  open var localizedDescription: String? = nil
  open var primaryAccountSuffix: String? = nil
  open var cardDetails: [PKLabeledValue] = []
  open var productIdentifiers: Set<String> = []
  open var style: PKAddPaymentPassStyle = .access
  public convenience init?(encryptionScheme: PKEncryptionScheme) { self.init(); self.encryptionScheme = encryptionScheme }
}
public struct PKEncryptionScheme: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let ECC_V2 = PKEncryptionScheme(rawValue: "ECC_V2")
  public static let RSA_V2 = PKEncryptionScheme(rawValue: "RSA_V2")
}
public enum PKAddPaymentPassStyle: Int, Sendable {
  case access
  case payment
}
open class PKTransitPassProperties: NSObject, @unchecked Sendable {
  open var expirationDate: Date? = nil
  open var isInStation: Bool = false
  open var isBlocked: Bool = false
  open var isBlacklisted: Bool = false
  private var _transitBalance: NSDecimalNumber?; open var transitBalance: NSDecimalNumber { get { _transitBalance ?? _missing() } set { _transitBalance = newValue } }
  open var transitBalanceCurrencyCode: String = ""
}
open class PKSuicaPassProperties: NSObject, @unchecked Sendable {
  open var isBlocked: Bool = false
  open var isBlacklisted: Bool = false
  open var isGreenCarTicketUsed: Bool = false
  open var isInShinkansenStation: Bool = false
  open var isInStation: Bool = false
  private var _transitBalance: NSDecimalNumber?; open var transitBalance: NSDecimalNumber { get { _transitBalance ?? _missing() } set { _transitBalance = newValue } }
  open var transitBalanceCurrencyCode: String = ""
  open var isBalanceAllowedForCommute: Bool = false
  open var isLowBalanceGateNotificationEnabled: Bool = false
  public convenience init?(for a: PKPass) { self.init() }
}
open class PKStoredValuePassProperties: NSObject, @unchecked Sendable {
  open var balances: [PKStoredValuePassBalance] = []
  open var expirationDate: Date? = nil
  open var isBlocked: Bool = false
  open var isBlacklisted: Bool = false
  public convenience init?(for a: PKPass) { self.init() }
  public convenience init?(forPass: PKPass) { self.init() }
}
open class PKStoredValuePassBalance: NSObject, @unchecked Sendable {
  open var expiryDate: Date? = nil
  open var amount: Decimal = 0
  private var _balanceType: PKStoredValuePassBalance.BalanceType?; open var balanceType: PKStoredValuePassBalance.BalanceType { get { _balanceType ?? _missing() } set { _balanceType = newValue } }
  open var currencyCode: String? = nil
}
extension PKStoredValuePassBalance { public struct BalanceType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let cash = BalanceType(rawValue: "cash")
  public static let loyaltyPoints = BalanceType(rawValue: "loyaltyPoints")
} }
open class PKAddShareablePassConfiguration: NSObject, @unchecked Sendable {
  open var primaryAction: PKAddShareablePassConfigurationPrimaryAction = .add
  open var credentialsMetadata: [PKShareablePassMetadata] = []
  open var provisioningPolicyIdentifier: String = ""
  public static func forPassMetaData(_ a: [PKShareablePassMetadata], provisioningPolicyIdentifier: String, action: PKAddShareablePassConfigurationPrimaryAction, completion: @escaping (PKAddShareablePassConfiguration?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public static func forPassMetadata(_ a: [PKShareablePassMetadata], action: PKAddShareablePassConfigurationPrimaryAction, completion: @escaping (PKAddShareablePassConfiguration?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public static func forPassMetaData(_ a: [PKShareablePassMetadata], provisioningPolicyIdentifier: String, action: PKAddShareablePassConfigurationPrimaryAction) async throws -> PKAddShareablePassConfiguration { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PKAddShareablePassConfiguration, any Error>) in forPassMetaData(a, provisioningPolicyIdentifier: provisioningPolicyIdentifier, action: action, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public static func forPassMetadata(_ a: [PKShareablePassMetadata], action: PKAddShareablePassConfigurationPrimaryAction) async throws -> PKAddShareablePassConfiguration { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PKAddShareablePassConfiguration, any Error>) in forPassMetadata(a, action: action, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class PKShareablePassMetadata: NSObject, @unchecked Sendable {
  open var ownerDisplayName: String = ""
  open var localizedDescription: String = ""
  open var accountHash: String = ""
  open var relyingPartyIdentifier: String = ""
  open var templateIdentifier: String = ""
  open var cardTemplateIdentifier: String = ""
  open var requiresUnifiedAccessCapableDevice: Bool = false
  open var cardConfigurationIdentifier: String = ""
  open var credentialIdentifier: String = ""
  private var _preview: PKShareablePassMetadata.Preview?; open var preview: PKShareablePassMetadata.Preview { get { if let it = _preview { return it }; let it: PKShareablePassMetadata.Preview = PKShareablePassMetadata.Preview(); _preview = it; return it } set { _preview = newValue } }
  open var serverEnvironmentIdentifier: String = ""
  open var sharingInstanceIdentifier: String = ""
  public convenience init(provisioningCredentialIdentifier: String, sharingInstanceIdentifier: String, cardConfigurationIdentifier: String, preview: PKShareablePassMetadata.Preview) { self.init(); self.sharingInstanceIdentifier = sharingInstanceIdentifier; self.cardConfigurationIdentifier = cardConfigurationIdentifier; self.preview = preview }
  public convenience init(provisioningCredentialIdentifier: String, sharingInstanceIdentifier: String, cardTemplateIdentifier: String, preview: PKShareablePassMetadata.Preview) { self.init(); self.sharingInstanceIdentifier = sharingInstanceIdentifier; self.cardTemplateIdentifier = cardTemplateIdentifier; self.preview = preview }
}
public enum PKAddShareablePassConfigurationPrimaryAction: UInt, Sendable {
  case add
  case share
}
open class PKAddCarKeyPassConfiguration: NSObject, @unchecked Sendable {
  open var manufacturerIdentifier: String? = nil
  open var productPlanIdentifier: String? = nil
  open var supportedRadioTechnologies: PKRadioTechnology = []
  open var password: String = ""
  open var provisioningTemplateIdentifier: String? = nil
}
public struct PKRadioTechnology: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let NFC = PKRadioTechnology(rawValue: 1 << 0)
  public static let bluetooth = PKRadioTechnology(rawValue: 1 << 1)
}
open class PKVehicleConnectionSession: NSObject, @unchecked Sendable {
  open var connectionStatus: PKVehicleConnectionSessionConnectionState = .connected
  open weak var delegate: (any PKVehicleConnectionDelegate)? = nil
  open func invalidate() { _idle() }
  open func send(_ a: Data) throws { throw _unavailable() }
  public static func session(for a: PKSecureElementPass, delegate: any PKVehicleConnectionDelegate, completion: @escaping (PKVehicleConnectionSession?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public static func session(for a: PKSecureElementPass, delegate: any PKVehicleConnectionDelegate) async throws -> PKVehicleConnectionSession { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PKVehicleConnectionSession, any Error>) in session(for: a, delegate: delegate, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public protocol PKVehicleConnectionDelegate: NSObjectProtocol {
  func sessionDidChange(_ a: PKVehicleConnectionSessionConnectionState)
  func sessionDidReceive(_ a: Data)
}
extension PKVehicleConnectionDelegate {
  public func sessionDidChange(_ a: PKVehicleConnectionSessionConnectionState) {  }
  public func sessionDidReceive(_ a: Data) {  }
}
public enum PKVehicleConnectionSessionConnectionState: Int, Sendable {
  case connected
  case connecting
  case disconnected
  case failedToConnect
}
open class PKIssuerProvisioningExtensionHandler: NSObject, @unchecked Sendable {
  open func status(completion: @escaping (PKIssuerProvisioningExtensionStatus) -> Void) { _idle() }
  open func passEntries(completion: @escaping ([PKIssuerProvisioningExtensionPassEntry]) -> Void) { _idle(); return completion([]) }
  open func remotePassEntries(completion: @escaping ([PKIssuerProvisioningExtensionPassEntry]) -> Void) { _idle(); return completion([]) }
  open func generateAddPaymentPassRequestForPassEntryWithIdentifier(_ a: String, configuration: PKAddPaymentPassRequestConfiguration, certificateChain: [Data], nonce: Data, nonceSignature: Data, completionHandler: @escaping (PKAddPaymentPassRequest?) -> Void) { _idle(); return completionHandler(nil) }
}
open class PKIssuerProvisioningExtensionStatus: NSObject, @unchecked Sendable {
  open var passEntriesAvailable: Bool = false
  open var remotePassEntriesAvailable: Bool = false
  open var requiresAuthentication: Bool = false
}
open class PKIssuerProvisioningExtensionPassEntry: NSObject, @unchecked Sendable {
  open var title: String = ""
  open var identifier: String = ""
}
open class PKIssuerProvisioningExtensionPaymentPassEntry: NSObject, @unchecked Sendable {
  private var _addRequestConfiguration: PKAddPaymentPassRequestConfiguration?; open var addRequestConfiguration: PKAddPaymentPassRequestConfiguration { get { if let it = _addRequestConfiguration { return it }; let it: PKAddPaymentPassRequestConfiguration = PKAddPaymentPassRequestConfiguration(); _addRequestConfiguration = it; return it } set { _addRequestConfiguration = newValue } }
}
public protocol PKIssuerProvisioningExtensionAuthorizationProviding {
  var completionHandler: ((PKIssuerProvisioningExtensionAuthorizationResult) -> Void)? { get }
}
extension PKIssuerProvisioningExtensionAuthorizationProviding {
  public var completionHandler: ((PKIssuerProvisioningExtensionAuthorizationResult) -> Void)? { nil }
}
public enum PKIssuerProvisioningExtensionAuthorizationResult: Int, Sendable {
  case authorized
  case canceled
}
extension PKPassKitError {
  public static var invalidDataError: PKPassKitError.Code { .invalidDataError }
  public static var invalidSignature: PKPassKitError.Code { .invalidSignature }
  public static var notEntitledError: PKPassKitError.Code { .notEntitledError }
  public static var unknownError: PKPassKitError.Code { .unknownError }
  public static var unsupportedVersionError: PKPassKitError.Code { .unsupportedVersionError }
}
public struct PKAddSecureElementPassError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PKAddSecureElementPassErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var deviceNotReadyError: PKAddSecureElementPassError.Code { .deviceNotReadyError }
  public static var deviceNotSupportedError: PKAddSecureElementPassError.Code { .deviceNotSupportedError }
  public static var invalidConfigurationError: PKAddSecureElementPassError.Code { .invalidConfigurationError }
  public static var unavailableError: PKAddSecureElementPassError.Code { .unavailableError }
  public static var unknownError: PKAddSecureElementPassError.Code { .unknownError }
  public static var userCanceledError: PKAddSecureElementPassError.Code { .userCanceledError }
  public static var genericError: PKAddSecureElementPassError.Code { .genericError }
  public static var osVersionNotSupportedError: PKAddSecureElementPassError.Code { .osVersionNotSupportedError }
}
extension PKAddSecureElementPassError { public enum Code: Int, Sendable {
  case deviceNotReadyError
  case deviceNotSupportedError
  case genericError
  case invalidConfigurationError
  case osVersionNotSupportedError
  case unavailableError
  case userCanceledError
  public static var unknownError: PKAddSecureElementPassError.Code { .deviceNotReadyError }
} }
public struct PKIdentityError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PKIdentityErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var cancelled: PKIdentityError.Code { .cancelled }
  public static var invalidElement: PKIdentityError.Code { .invalidElement }
  public static var invalidNonce: PKIdentityError.Code { .invalidNonce }
  public static var notSupported: PKIdentityError.Code { .notSupported }
  public static var networkUnavailable: PKIdentityError.Code { .networkUnavailable }
  public static var noElementsRequested: PKIdentityError.Code { .noElementsRequested }
  public static var requestAlreadyInProgress: PKIdentityError.Code { .requestAlreadyInProgress }
  public static var unknown: PKIdentityError.Code { .unknown }
  public static var regionNotSupported: PKIdentityError.Code { .regionNotSupported }
}
extension PKIdentityError { public enum Code: Int, Sendable {
  case cancelled
  case invalidElement
  case invalidNonce
  case notSupported
  case networkUnavailable
  case noElementsRequested
  case requestAlreadyInProgress
  case unknown
  case regionNotSupported
} }
public struct PKShareSecureElementPassError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "PKShareSecureElementPassErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var setupError: PKShareSecureElementPassError.Code { .setupError }
  public static var unknownError: PKShareSecureElementPassError.Code { .unknownError }
}
extension PKShareSecureElementPassError { public enum Code: Int, Sendable {
  case setupError
  case unknownError
} }
public enum PKVehicleConnectionErrorCode: Int, Sendable {
  case sessionNotActive
  case sessionUnableToStart
  case unknown
}
public enum PayWithApplePayButtonPaymentAuthorizationPhase: Sendable {
  case didFinish
  case willAuthorize
}
public struct PayLaterView: @unchecked Sendable {
  public init(amount: Decimal, currency: Locale.Currency) {  }
  init() {}
}
public struct PayLaterViewAction: @unchecked Sendable {
  private var _which = ""
  public static var calculator: PayLaterViewAction { var it = PayLaterViewAction(); it._which = "calculator"; return it }
  public static var learnMore: PayLaterViewAction { var it = PayLaterViewAction(); it._which = "learnMore"; return it }
  init() {}
}
public struct PayLaterViewDisplayStyle: @unchecked Sendable {
  private var _which = ""
  public static var standard: PayLaterViewDisplayStyle { var it = PayLaterViewDisplayStyle(); it._which = "standard"; return it }
  public static var badge: PayLaterViewDisplayStyle { var it = PayLaterViewDisplayStyle(); it._which = "badge"; return it }
  public static var checkout: PayLaterViewDisplayStyle { var it = PayLaterViewDisplayStyle(); it._which = "checkout"; return it }
  public static var price: PayLaterViewDisplayStyle { var it = PayLaterViewDisplayStyle(); it._which = "price"; return it }
  init() {}
}
public protocol PKPayLaterViewDelegate: NSObjectProtocol {
}
extension PKPayLaterViewDelegate {
}
public enum PKPayLaterAction: Int, Sendable {
  case calculator
  case learnMore
}
public enum PKPayLaterDisplayStyle: Int, Sendable {
  case standard
  case badge
  case checkout
  case price
}
public enum PKPayLater: Sendable {
  public static func validate(amount: Decimal, currency: Locale.Currency) async -> Bool { _idle(); return false }
}
public struct ApplePayMerchandisingAction: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let learnMore = ApplePayMerchandisingAction(rawValue: "learnMore")
}
public struct ApplePayMerchandisingPartnerConfiguration: @unchecked Sendable {
  private var _which = ""
  public static var all: ApplePayMerchandisingPartnerConfiguration { var it = ApplePayMerchandisingPartnerConfiguration(); it._which = "all"; return it }
  public static var none: ApplePayMerchandisingPartnerConfiguration { var it = ApplePayMerchandisingPartnerConfiguration(); it._which = "none"; return it }
  init() {}
  public static func limited(partnerIdentifiers: [String]) -> ApplePayMerchandisingPartnerConfiguration { _idle(); return ApplePayMerchandisingPartnerConfiguration() }
}
public struct ApplePayMerchandisingStyle: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let standard = ApplePayMerchandisingStyle(rawValue: "standard")
}
public struct ApplePayMerchandisingView: @unchecked Sendable {
  init() {}
}
public let PKPaymentErrorDomain: String = "PKPaymentErrorDomain"
public let PKDisbursementErrorDomain: String = "PKDisbursementErrorDomain"
public let PKAddSecureElementPassErrorDomain: String = "PKAddSecureElementPassErrorDomain"
public let PKIdentityErrorDomain: String = "PKIdentityErrorDomain"
public let PKShareSecureElementPassErrorDomain: String = "PKShareSecureElementPassErrorDomain"
