// Apple Pay's requests and answers. As in Apple's simulator there is a made-up card to pay with (Payment.swift), and no money moves.
@_exported import Contacts
import Foundation

public struct PKPaymentNetwork: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let amex = Self("AmEx"), bancomat = Self("Bancomat"), bancontact = Self("Bancontact"), barcode = Self("Barcode")
    public static let cartesBancaires = Self("CartesBancaires"), chinaUnionPay = Self("ChinaUnionPay"), dankort = Self("Dankort"), discover = Self("Discover")
    public static let eftpos = Self("Eftpos"), electron = Self("Electron"), elo = Self("Elo"), girocard = Self("Girocard"), idCredit = Self("iD"), interac = Self("Interac")
    public static let JCB = Self("JCB"), mada = Self("Mada"), maestro = Self("Maestro"), masterCard = Self("MasterCard"), mir = Self("Mir"), nanaco = Self("Nanaco")
    public static let pagoBancomat = Self("PagoBancomat"), postFinance = Self("PostFinanceAG"), privateLabel = Self("PrivateLabel"), quicPay = Self("QUICPay"), suica = Self("Suica")
    public static let tmoney = Self("T-Money"), visa = Self("Visa"), vPay = Self("VPay"), waon = Self("Waon")
    static let all: [Self] = [amex, bancomat, bancontact, cartesBancaires, chinaUnionPay, dankort, discover, eftpos, electron, elo, girocard, idCredit, interac, JCB, mada,
                              maestro, masterCard, mir, nanaco, pagoBancomat, postFinance, privateLabel, quicPay, suica, tmoney, visa, vPay, waon]
}

public struct PKMerchantCapability: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let threeDSecure = Self(rawValue: 1), emv = Self(rawValue: 2), credit = Self(rawValue: 4), debit = Self(rawValue: 8), instantFundsOut = Self(rawValue: 128)
    public static let capability3DS = threeDSecure, capabilityEMV = emv, capabilityCredit = credit, capabilityDebit = debit
}

public struct PKContactField: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let emailAddress = Self(rawValue: "email"), name = Self(rawValue: "name"), phoneNumber = Self(rawValue: "phone")
    public static let phoneticName = Self(rawValue: "phoneticName"), postalAddress = Self(rawValue: "post")
}

public enum PKPaymentSummaryItemType: UInt, Sendable { case final, pending }
public enum PKShippingType: UInt, Sendable { case shipping, delivery, storePickup, servicePickup }

/*@objc(PKPaymentSummaryItem)*/ open class PKPaymentSummaryItem: NSObject, NSCopying {
    /*@objc*/ open var label = ""
    /*@objc*/ open var amount = NSDecimalNumber.zero
    open var type = PKPaymentSummaryItemType.final
    public override init() {}
    public convenience init(label: String, amount: NSDecimalNumber) { self.init(label: label, amount: amount, type: .final) }
    public convenience init(label: String, amount: NSDecimalNumber, type: PKPaymentSummaryItemType) { self.init(); self.label = label; self.amount = amount; self.type = type }
    open func copy(with zone: NSZone? = nil) -> Any { PKPaymentSummaryItem(label: label, amount: amount, type: type) }
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? PKPaymentSummaryItem, Swift.type(of: other) == Swift.type(of: self) else { return false }
        return label == other.label && amount == other.amount && type == other.type
    }
    open override var hash: Int { label.hashValue }
}
/*@objc(PKShippingMethod)*/ open class PKShippingMethod: PKPaymentSummaryItem { /*@objc*/ open var identifier: String?; /*@objc*/ open var detail: String?; open var dateComponentsRange: PKDateComponentsRange? }
open class PKDisbursementSummaryItem: PKPaymentSummaryItem {}
open class PKInstantFundsOutFeeSummaryItem: PKPaymentSummaryItem {}
/// Money that is added whenever the balance falls below the threshold.
open class PKAutomaticReloadPaymentSummaryItem: PKPaymentSummaryItem { open var thresholdAmount = NSDecimalNumber.zero }
open class PKRecurringPaymentSummaryItem: PKPaymentSummaryItem {
    open var startDate: Date?
    open var endDate: Date?
    open var intervalUnit = NSCalendar.Unit.month
    open var intervalCount = 1
}
open class PKDeferredPaymentSummaryItem: PKPaymentSummaryItem { open var deferredDate = Date() }

/*@objc(PKContact)*/ open class PKContact: NSObject {
    /*@objc*/ open var name: PersonNameComponents?
    /*@objc*/ open var postalAddress: CNPostalAddress?
    /*@objc*/ open var phoneNumber: CNPhoneNumber?
    /*@objc*/ open var emailAddress: String?
    open var supplementarySubLocality: String?
}

/*@objc(PKPaymentRequest)*/ open class PKPaymentRequest: NSObject {
    open class func availableNetworks() -> [PKPaymentNetwork] { PKPaymentNetwork.all }
    /*@objc*/ open var merchantIdentifier = ""
    /*@objc*/ open var countryCode = ""
    /*@objc*/ open var currencyCode = ""
    open var supportedNetworks: [PKPaymentNetwork] = []
    /*@objc*/ open var supportedCountries: Set<String>?
    open var merchantCapabilities: PKMerchantCapability = []
    /*@objc*/ open var paymentSummaryItems: [PKPaymentSummaryItem] = []
    open var requiredBillingContactFields: Set<PKContactField> = []
    open var requiredShippingContactFields: Set<PKContactField> = []
    open var billingContact: PKContact?
    open var shippingContact: PKContact?
    /*@objc*/ open var shippingMethods: [PKShippingMethod]?
    open var shippingType = PKShippingType.shipping
    /*@objc*/ open var applicationData: Data?
    open var recurringPaymentRequest: PKRecurringPaymentRequest?
    open var automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest?
    open var deferredPaymentRequest: PKDeferredPaymentRequest?
    open var unsupportedPrimaryAccountIdentifiers: [String] = []
    open var multiTokenContexts: [PKPaymentTokenContext] = []
    open var shippingContactEditingMode = PKShippingContactEditingMode.available
    open var couponCode: String?
    open var supportsCouponCode = false
    open var applePayLaterAvailability = ApplePayLaterAvailability.available
    open var attributionIdentifier: String?
    open var isDelegatedRequest = false
    open var merchantCategoryCode: MerchantCategoryCode?
    public struct MerchantCategoryCode: RawRepresentable, Hashable, Sendable { public let rawValue: Int16; public init(rawValue: Int16) { self.rawValue = rawValue }; public init(_ rawValue: Int16) { self.rawValue = rawValue } }

    private class func error(_ code: PKPaymentError.Code, _ text: String?, _ key: PKPaymentErrorKey? = nil, _ value: String = "") -> any Error {
        var info: [String: Any] = [:]; info[NSLocalizedDescriptionKey] = text; if let key { info[key.rawValue] = value }
        return NSError(domain: PKPaymentErrorDomain, code: code.rawValue, userInfo: info)
    }
    open class func paymentBillingAddressInvalidError(withKey key: String, localizedDescription: String?) -> any Error { error(.billingContactInvalidError, localizedDescription, .postalAddressUserInfoKey, key) }
    open class func paymentContactInvalidError(withContactField field: PKContactField, localizedDescription: String?) -> any Error { error(.shippingContactInvalidError, localizedDescription, .contactFieldUserInfoKey, field.rawValue) }
    open class func paymentShippingAddressInvalidError(withKey key: String, localizedDescription: String?) -> any Error { error(.shippingContactInvalidError, localizedDescription, .postalAddressUserInfoKey, key) }
    open class func paymentShippingAddressUnserviceableError(withLocalizedDescription text: String?) -> any Error { error(.shippingAddressUnserviceableError, text) }
    open class func paymentCouponCodeInvalidError(localizedDescription: String?) -> any Error { error(.couponCodeInvalidError, localizedDescription) }
    open class func paymentCouponCodeExpiredError(localizedDescription: String?) -> any Error { error(.couponCodeExpiredError, localizedDescription) }
}

public enum PKPaymentMethodType: UInt, Sendable { case unknown, debit, credit, prepaid, store, eMoney }
/*@objc(PKPaymentMethod)*/ open class PKPaymentMethod: NSObject {
    var _name: String?, _network: PKPaymentNetwork?, _type = PKPaymentMethodType.unknown
    /*@objc*/ open var displayName: String? { _name }
    open var network: PKPaymentNetwork? { _network }
    open var type: PKPaymentMethodType { _type }
    open var secureElementPass: PKSecureElementPass? { nil }
    open var paymentPass: PKPaymentPass? { nil }
    open var billingAddress: CNContact? { nil }
}
/*@objc(PKPaymentToken)*/ open class PKPaymentToken: NSObject {
    var _method = PKPaymentMethod(), _identifier = ""
    /*@objc*/ open var paymentMethod: PKPaymentMethod { _method }
    /*@objc*/ open var transactionIdentifier: String { _identifier }
    /// Empty, as in Apple's simulator. On a device it is encrypted for the shop's bank.
    /*@objc*/ open var paymentData: Data { Data() }
    /*@objc*/ open var paymentNetwork: String { _method.network?.rawValue ?? "" }
    /*@objc*/ open var paymentInstrumentName: String { _method.displayName ?? "" }
}
/*@objc(PKPayment)*/ open class PKPayment: NSObject {
    var _token = PKPaymentToken(), _billing: PKContact?, _shipping: PKContact?, _way: PKShippingMethod?
    /*@objc*/ open var token: PKPaymentToken { _token }
    /*@objc*/ open var billingContact: PKContact? { _billing }
    /*@objc*/ open var shippingContact: PKContact? { _shipping }
    /*@objc*/ open var shippingMethod: PKShippingMethod? { _way }
}

public enum PKPaymentAuthorizationStatus: Int, Sendable {
    case success, failure, invalidBillingPostalAddress, invalidShippingPostalAddress, invalidShippingContact, pinRequired, pinIncorrect, pinLockout
}
open class PKPaymentAuthorizationResult: NSObject {
    open var status: PKPaymentAuthorizationStatus
    open var errors: [any Error]!
    open var orderDetails: PKPaymentOrderDetails?
    public init(status: PKPaymentAuthorizationStatus, errors: [any Error]?) { self.status = status; self.errors = errors }
}

public let PKPassKitErrorDomain = "PKPassKitErrorDomain"
public struct PKPassKitError: Error, CustomNSError, Sendable {
    public enum Code: Int, Sendable { case unknownError = -1, invalidDataError = 1, unsupportedVersionError, invalidSignature, notEntitledError }
    public let code: Code
    public static var errorDomain: String { PKPassKitErrorDomain }
    public var errorCode: Int { code.rawValue }
}
public enum PKPassType: UInt, Sendable { case barcode, secureElement; case any = 0xFFFF_FFFF_FFFF_FFFF }

// MARK: What an app answers when something was chosen in the sheet
open class PKPaymentRequestUpdate: NSObject {
    open var status = PKPaymentAuthorizationStatus.success
    open var paymentSummaryItems: [PKPaymentSummaryItem] = []
    open var shippingMethods: [PKShippingMethod] = []
    open var automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest?
    open var multiTokenContexts: [PKPaymentTokenContext]?
    open var recurringPaymentRequest: PKRecurringPaymentRequest?
    open var deferredPaymentRequest: PKDeferredPaymentRequest?
    var _errors: [any Error] = []
    public init(paymentSummaryItems: [PKPaymentSummaryItem]) { self.paymentSummaryItems = paymentSummaryItems }
}
open class PKPaymentRequestPaymentMethodUpdate: PKPaymentRequestUpdate {
    open var errors: [any Error]! { get { _errors } set { _errors = newValue ?? [] } }
    public override init(paymentSummaryItems: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: paymentSummaryItems) }
    public init(errors: [any Error]?, paymentSummaryItems: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: paymentSummaryItems); _errors = errors ?? [] }
}
open class PKPaymentRequestShippingMethodUpdate: PKPaymentRequestUpdate {}
open class PKPaymentRequestShippingContactUpdate: PKPaymentRequestUpdate {
    open var errors: [any Error]! { get { _errors } set { _errors = newValue ?? [] } }
    public override init(paymentSummaryItems: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: paymentSummaryItems) }
    public init(errors: [any Error]?, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { super.init(paymentSummaryItems: paymentSummaryItems); _errors = errors ?? []; self.shippingMethods = shippingMethods }
}
open class PKPaymentRequestCouponCodeUpdate: PKPaymentRequestUpdate {
    open var errors: [any Error]! { get { _errors } set { _errors = newValue ?? [] } }
    public override init(paymentSummaryItems: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: paymentSummaryItems) }
    public init(errors: [any Error]?, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) { super.init(paymentSummaryItems: paymentSummaryItems); _errors = errors ?? []; self.shippingMethods = shippingMethods }
}
open class PKPaymentMerchantSession: NSObject { let _values: [AnyHashable: Any]; public init(dictionary: [AnyHashable: Any]) { _values = dictionary } }
open class PKPaymentRequestMerchantSessionUpdate: NSObject {
    open var status: PKPaymentAuthorizationStatus, session: PKPaymentMerchantSession?
    public init(status: PKPaymentAuthorizationStatus, merchantSession: PKPaymentMerchantSession?) { self.status = status; session = merchantSession }
}
