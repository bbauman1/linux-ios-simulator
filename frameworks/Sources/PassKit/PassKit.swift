// Apple Pay's requests and answers. Nobody can pay here: canMakePayments() is false, and presenting a payment fails.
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

open class PKPaymentSummaryItem: NSObject, NSCopying {
    open var label = ""
    open var amount = NSDecimalNumber.zero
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
open class PKShippingMethod: PKPaymentSummaryItem { open var identifier: String?; open var detail: String? }
open class PKRecurringPaymentSummaryItem: PKPaymentSummaryItem {
    open var startDate: Date?
    open var endDate: Date?
    open var intervalUnit = NSCalendar.Unit.month
    open var intervalCount = 1
}
open class PKDeferredPaymentSummaryItem: PKPaymentSummaryItem { open var deferredDate = Date() }

open class PKContact: NSObject {
    open var name: PersonNameComponents?
    open var postalAddress: CNPostalAddress?
    open var phoneNumber: CNPhoneNumber?
    open var emailAddress: String?
}

open class PKPaymentRequest: NSObject {
    open class func availableNetworks() -> [PKPaymentNetwork] { PKPaymentNetwork.all }
    open var merchantIdentifier = ""
    open var countryCode = ""
    open var currencyCode = ""
    open var supportedNetworks: [PKPaymentNetwork] = []
    open var supportedCountries: Set<String>?
    open var merchantCapabilities: PKMerchantCapability = []
    open var paymentSummaryItems: [PKPaymentSummaryItem] = []
    open var requiredBillingContactFields: Set<PKContactField> = []
    open var requiredShippingContactFields: Set<PKContactField> = []
    open var billingContact: PKContact?
    open var shippingContact: PKContact?
    open var shippingMethods: [PKShippingMethod]?
    open var shippingType = PKShippingType.shipping
    open var applicationData: Data?
}

public enum PKPaymentMethodType: UInt, Sendable { case unknown, debit, credit, prepaid, store, eMoney }
open class PKPaymentMethod: NSObject {
    open var displayName: String? { nil }
    open var network: PKPaymentNetwork? { nil }
    open var type: PKPaymentMethodType { .unknown }
}
open class PKPaymentToken: NSObject {
    open var paymentMethod: PKPaymentMethod { PKPaymentMethod() }
    open var transactionIdentifier: String { "" }
    open var paymentData: Data { Data() }
}
open class PKPayment: NSObject {
    open var token: PKPaymentToken { PKPaymentToken() }
    open var billingContact: PKContact? { nil }
    open var shippingContact: PKContact? { nil }
    open var shippingMethod: PKShippingMethod? { nil }
}

public enum PKPaymentAuthorizationStatus: Int, Sendable {
    case success, failure, invalidBillingPostalAddress, invalidShippingPostalAddress, invalidShippingContact, pinRequired, pinIncorrect, pinLockout
}
open class PKPaymentAuthorizationResult: NSObject {
    open var status: PKPaymentAuthorizationStatus
    open var errors: [any Error]?
    public init(status: PKPaymentAuthorizationStatus, errors: [any Error]?) { self.status = status; self.errors = errors }
}

/// What an app changes in the sheet when something was picked there
open class PKPaymentRequestUpdate: NSObject, @unchecked Sendable {
    open var status = PKPaymentAuthorizationStatus.success
    open var paymentSummaryItems: [PKPaymentSummaryItem]
    open var shippingMethods: [PKShippingMethod] = []
    open var automaticReloadPaymentRequest: PKAutomaticReloadPaymentRequest?
    open var multiTokenContexts: [PKPaymentTokenContext]?
    open var recurringPaymentRequest: PKRecurringPaymentRequest?
    open var deferredPaymentRequest: PKDeferredPaymentRequest?
    public init(paymentSummaryItems: [PKPaymentSummaryItem]) { self.paymentSummaryItems = paymentSummaryItems }
}
open class PKPaymentRequestPaymentMethodUpdate: PKPaymentRequestUpdate, @unchecked Sendable {
    open var errors: [any Error]?
    public override init(paymentSummaryItems: [PKPaymentSummaryItem]) { super.init(paymentSummaryItems: paymentSummaryItems) }
    public init(errors: [any Error]?, paymentSummaryItems: [PKPaymentSummaryItem]) { self.errors = errors; super.init(paymentSummaryItems: paymentSummaryItems) }
}
open class PKPaymentRequestShippingMethodUpdate: PKPaymentRequestUpdate, @unchecked Sendable {}
open class PKPaymentRequestShippingContactUpdate: PKPaymentRequestUpdate, @unchecked Sendable {
    open var errors: [any Error]?
    public init(errors: [any Error]? = nil, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) {
        self.errors = errors; super.init(paymentSummaryItems: paymentSummaryItems); self.shippingMethods = shippingMethods
    }
}
open class PKPaymentRequestCouponCodeUpdate: PKPaymentRequestUpdate, @unchecked Sendable {
    open var errors: [any Error]?
    public init(errors: [any Error]? = nil, paymentSummaryItems: [PKPaymentSummaryItem], shippingMethods: [PKShippingMethod]) {
        self.errors = errors; super.init(paymentSummaryItems: paymentSummaryItems); self.shippingMethods = shippingMethods
    }
}

public protocol PKPaymentAuthorizationControllerDelegate: AnyObject {
    func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController)
    func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void)
    func paymentAuthorizationControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationController)
}
extension PKPaymentAuthorizationControllerDelegate {
    public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
        completion(PKPaymentAuthorizationResult(status: .failure, errors: nil))
    }
    public func paymentAuthorizationControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationController) {}
}

open class PKPaymentAuthorizationController: NSObject {
    open class func canMakePayments() -> Bool { false }
    open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork]) -> Bool { false }
    open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { false }
    open weak var delegate: (any PKPaymentAuthorizationControllerDelegate)?
    public init(paymentRequest request: PKPaymentRequest) {}
    open func present(completion: ((Bool) -> Void)? = nil) { DispatchQueue.main.async { completion?(false) } }
    open func dismiss(completion: (() -> Void)? = nil) { DispatchQueue.main.async { completion?() } }
}

public let PKPassKitErrorDomain = "PKPassKitErrorDomain"
public struct PKPassKitError: Error, CustomNSError, Sendable {
    public enum Code: Int, Sendable { case unknownError = -1, invalidDataError = 1, unsupportedVersionError, invalidSignature, notEntitledError }
    public let code: Code
    public static var errorDomain: String { PKPassKitErrorDomain }
    public var errorCode: Int { code.rawValue }
}
public enum PKPassType: UInt, Sendable { case barcode, secureElement; case any = 0xFFFF_FFFF_FFFF_FFFF }

/// A pass can't be read yet, so making one from data fails.
open class PKPass: NSObject {
    public override init() {}
    public init(data: Data) throws { throw PKPassKitError(code: .invalidDataError) }
    open var passType: PKPassType { .barcode }
    open var serialNumber: String { "" }
    open var passTypeIdentifier: String { "" }
    open var organizationName: String { "" }
    open var localizedName: String { "" }
    open var localizedDescription: String { "" }
    open var passURL: URL? { nil }
}
open class PKPassLibrary: NSObject {
    open class func isPassLibraryAvailable() -> Bool { false }
    open func passes() -> [PKPass] { [] }
    open func passes(of type: PKPassType) -> [PKPass] { [] }
    open func containsPass(_ pass: PKPass) -> Bool { false }
    open func pass(withPassTypeIdentifier identifier: String, serialNumber: String) -> PKPass? { nil }
    open func removePass(_ pass: PKPass) {}
}
