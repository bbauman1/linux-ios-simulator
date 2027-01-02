// The names of Apple's ProximityReader, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import Contacts
import PassKit

func _missing<T>(_ what: String = #function) -> T { fatalError("ProximityReader: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class PaymentCardReader: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  private var _events: AsyncStream<PaymentCardReader.Event>?; open var events: AsyncStream<PaymentCardReader.Event> { get { _events ?? _missing() } set { _events = newValue } }
  open var readerIdentifier: String = ""
  private var _options: PaymentCardReader.Options?; open var options: PaymentCardReader.Options { get { if let it = _options { return it }; let it: PaymentCardReader.Options = PaymentCardReader.Options(); _options = it; return it } set { _options = newValue } }
  open var id: String = ""
  public convenience init(options: PaymentCardReader.Options) { self.init(); self.options = options }
  open func prepareStoreAndForward() async throws -> StoreAndForwardPaymentCardReaderSession { throw _unavailable() }
  open func fetchPaymentCardReaderStore() throws -> PaymentCardReaderStore { throw _unavailable() }
  open func prepare(using: PaymentCardReader.Token) async throws -> PaymentCardReaderSession { throw _unavailable() }
  open func isAccountLinked(using: PaymentCardReader.Token) async throws -> Bool { throw _unavailable() }
  open func linkAccount(using: PaymentCardReader.Token) async throws { throw _unavailable() }
  open func relinkAccount(using: PaymentCardReader.Token) async throws { throw _unavailable() }
  open func prepare(using: PaymentCardReader.Token, updateHandler: ((PaymentCardReader.UpdateEvent) -> Void)? = nil) async throws -> PaymentCardReaderSession { throw _unavailable() }
}
extension PaymentCardReader { public struct Options: @unchecked Sendable {
  public var vasMerchants: [VASRequest.Merchant] = []
  public var includeErrorInReadResult: Bool = false
  public var returnReadResultImmediately: Bool = false
  public init(vasMerchants: [VASRequest.Merchant]) { self.vasMerchants = vasMerchants }
  public init() {  }
} }
extension PaymentCardReader { public struct Token: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
} }
extension PaymentCardReader { public enum Event: Sendable {
  case cardDetected
  case pinEntryCompleted
  case pinEntryRequested
  case readCancelled
  case readCompleted
  case readNotCompleted
  case readRetry
  case readyForTap
  case removeCard
  case updateProgress(Int)
  case userInterfaceDismissed
  case notReady
  public var name: String { "" }
} }
extension PaymentCardReader { public enum UpdateEvent: Sendable {
  case notReady
  case progress(Int)
  public var name: String { "" }
} }
open class PaymentCardReaderSession: NSObject, @unchecked Sendable {
  open var currentOSVersionDeprecationDate: Date? = nil
  open var id: String = ""
  open func readPaymentCard(_ a: PaymentCardTransactionRequest) async throws -> PaymentCardReadResult { throw _unavailable() }
  open func readPaymentCard(_ a: PaymentCardVerificationRequest) async throws -> PaymentCardReadResult { throw _unavailable() }
  open func readPaymentCard(_ a: PaymentCardTransactionRequest, vasRequest: VASRequest, stopOnVASResult: Bool) async throws -> (PaymentCardReadResult?, VASReadResult?) { throw _unavailable() }
  open func readVAS(_ a: VASRequest) async throws -> VASReadResult { throw _unavailable() }
  open func capturePIN(using: PaymentCardReaderSession.PINToken, cardReaderTransactionID: String) async throws -> PaymentCardReadResult { throw _unavailable() }
  open func cancelRead() async throws -> Bool { throw _unavailable() }
  open func readPaymentCard(_ a: PaymentCardTransactionRequest, eventHandler: ((PaymentCardReaderSession.Event) -> Void)? = nil) async throws -> PaymentCardReadResult { throw _unavailable() }
  open func readPaymentCard(_ a: PaymentCardVerificationRequest, eventHandler: ((PaymentCardReaderSession.Event) -> Void)? = nil) async throws -> PaymentCardReadResult { throw _unavailable() }
  open func readPaymentCard(_ a: PaymentCardTransactionRequest, vasRequest: VASRequest, stopOnVASResult: Bool, eventHandler: ((PaymentCardReaderSession.Event) -> Void)? = nil) async throws -> (PaymentCardReadResult?, VASReadResult?) { throw _unavailable() }
  open func readVAS(_ a: VASRequest, eventHandler: ((PaymentCardReaderSession.Event) -> Void)? = nil) async throws -> VASReadResult { throw _unavailable() }
}
extension PaymentCardReaderSession { public struct PINToken: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
} }
extension PaymentCardReaderSession { public enum ReadError: Swift.Error, Sendable {
  case cardReadFailed
  case invalidAmount
  case invalidCurrencyCode
  case invalidPreferredAID
  case invalidVASMerchants(String?)
  case invalidVASRequestParameters(String?)
  case nfcDisabled
  case noReaderSession
  case passcodeDisabled
  case paymentCardDeclined
  case paymentReadFailed
  case pinCancelled
  case pinNotAllowed
  case pinEntryFailed
  case pinEntryTimeout
  case pinTokenInvalid
  case readCancelled
  case readFromBackgroundError
  case readNotAllowed
  case readNotAllowedDuringCall
  case readerServiceConnectionError
  case readerServiceError
  case readerSessionAuthenticationError
  case readerSessionBusy
  case readerSessionExpired
  case readerSessionNetworkError
  case readerTokenExpired
  case vasReadFail
  case cardNotSupported
  case readerInitializationFailed
  case readerNotAvailable
  case storeAndForwardDeclineFailed
  case storeAndForwardResultNotFound
  case unknown(code: Int)
  public var errorDescription: String { "" }
  public var errorName: String { "" }
} }
extension PaymentCardReaderSession { public enum Event: Sendable {
  case cardDetected
  case completed
  case readCancelled
  case readNotCompleted
  case readyForTap
  case removeCard
  case retry
  public var name: String { "" }
} }
public struct PaymentCardTransactionRequest: @unchecked Sendable {
  public var amount: Decimal = 0
  public var currencyCode: String = ""
  public var type: PaymentCardTransactionRequest.TransactionType = .purchase
  public var transactionDescription: PaymentCardTransactionRequest.TransactionAmountDescription? = nil
  public var preferredAIDList: [Data] = []
  public var userInterfaceLanguage: Locale.Language? = nil
  public var useISOCurrencySymbol: Bool = false
  public init(amount: Decimal, currencyCode: String, for c: PaymentCardTransactionRequest.TransactionType) { self.amount = amount; self.currencyCode = currencyCode }
  init() {}
}
extension PaymentCardTransactionRequest { public enum TransactionType: Sendable {
  case purchase
  case refund
} }
extension PaymentCardTransactionRequest { public enum TransactionAmountDescription: Sendable {
  case installment(PaymentCardTransactionRequest.PaymentCycle, amount: Decimal, payments: Int)
  case membership(PaymentCardTransactionRequest.PaymentCycle)
  case preauthorization
  case preauthorizationAmount(Decimal)
  case preauthorizationRelease
  case surchargeAmount(Decimal)
  case surchargePercent(Double)
} }
extension PaymentCardTransactionRequest { public enum PaymentCycle: Sendable {
  case monthly
  case weekly
  case yearly
} }
public struct PaymentCardVerificationRequest: @unchecked Sendable {
  public var currencyCode: String = ""
  public var verificationReason: PaymentCardVerificationRequest.Reason = .lookUp
  public var userInterfaceLanguage: Locale.Language? = nil
  public init(currencyCode: String, for b: PaymentCardVerificationRequest.Reason) { self.currencyCode = currencyCode }
  init() {}
}
extension PaymentCardVerificationRequest { public enum Reason: Sendable {
  case lookUp
  case openTab
  case saveCard
  case other
} }
public struct PaymentCardReadResult: @unchecked Sendable, Identifiable {
  public var generalCardData: String? = nil
  public var paymentCardData: String? = nil
  public var outcome: PaymentCardReadResult.ReadOutcome = .success
  public var id: String = ""
  public var isPINFallback: Bool = false
  public var pinBypassed: Bool = false
  public var applicationTypeIdentifier: String? = nil
  public var cardEffectiveState: PaymentCardReadResult.CardEffectiveState? = nil
  public var cardExpirationState: PaymentCardReadResult.CardExpirationState? = nil
  init() {}
}
extension PaymentCardReadResult { public enum ReadOutcome: Sendable {
  case success
  case failure
  case cardDeclined
} }
extension PaymentCardReadResult { public enum CardEffectiveState: Sendable {
  case active
  case inactive
  case invalid
  case unknown
} }
extension PaymentCardReadResult { public enum CardExpirationState: Sendable {
  case expired
  case invalid
  case notExpired
  case unknown
} }
open class VASRequest: NSObject, @unchecked Sendable {
  open var localizedVASType: String = ""
  open var vasMerchants: [VASRequest.Merchant] = []
  open var userInterfaceLanguage: Locale.Language? = nil
  public convenience init(vasMerchants: [VASRequest.Merchant], localizedVASType: String) { self.init(); self.vasMerchants = vasMerchants; self.localizedVASType = localizedVASType }
}
extension VASRequest { public struct Merchant: @unchecked Sendable, Identifiable {
  public var localizedName: String = ""
  public var url: URL? = nil
  public var shouldSendURLOnly: Bool = false
  public var id: String = ""
  public init(id: String, url: URL? = nil, shouldSendURLOnly: Bool, localizedName: String? = nil) { self.id = id; self.url = url; self.shouldSendURLOnly = shouldSendURLOnly }
  public init(id: String, url: URL? = nil, localizedName: String? = nil) { self.id = id; self.url = url }
  init() {}
} }
public struct VASReadResult: @unchecked Sendable, Identifiable {
  public var entries: [VASReadResult.ReadEntry] = []
  public var id: String = ""
  public init(id: String, entries: [VASReadResult.ReadEntry]) { self.id = id; self.entries = entries }
  init() {}
}
extension VASReadResult { public struct ReadEntry: @unchecked Sendable, Identifiable {
  public var customerVASData: Data? = nil
  public var status: VASReadResult.ReadEntry.Status = .success
  public var id: String = ""
  init() {}
} }
extension VASReadResult.ReadEntry { public enum Status: String, Sendable {
  case success
  case incorrectData
  case unsupportedApplicationVersion
  case userInterventionRequired
  case vasDataNotActivated
  case vasDataNotFound
  case wrongCommandLength
  case wrongP1P2
} }
open class StoreAndForwardPaymentCardReaderSession: PaymentCardReaderSession, @unchecked Sendable {
  open func decline() async throws { throw _unavailable() }
  open func status() async throws -> StoreAndForwardStatus { throw _unavailable() }
}
public struct PaymentCardReaderStore: @unchecked Sendable {
  init() {}
  public func fetchStoredPaymentCardReadResultBatch(size: Int) async throws -> StoreAndForwardBatch { throw _unavailable() }
  public func fetchStoredPaymentCardReadResultCount() async throws -> Int { throw _unavailable() }
  public func resetBatchState() async throws { throw _unavailable() }
  public func resolveBatch(batchDeletionToken: StoreAndForwardBatchDeletionToken) async throws -> Int { throw _unavailable() }
}
extension PaymentCardReaderStore { public enum StoreError: Swift.Error, Sendable {
  case busy
  case networkError
  case notAllowed
  case passcodeDisabled
  case storeAndForwardBatchAlreadyExists
  case storeAndForwardBatchNotFound
  case storeAndForwardBatchSizeInvalid
  case storeAndForwardDeletionTokenExpired
  case storeAndForwardDeletionTokenInvalid
  case storeAndForwardResultsNotFound
  case unknown(code: Int)
} }
public struct StoreAndForwardBatch: @unchecked Sendable, Encodable, Identifiable {
  public var id: String = ""
  public var count: Int = 0
  public var intermediateCertificate: [String] = []
  public var leafCertificate: String = ""
  public var payments: [StoreAndForwardBatch.StoredPaymentCardReadResult] = []
  public var signature: String = ""
  init() {}
}
extension StoreAndForwardBatch { public struct StoredPaymentCardReadResult: @unchecked Sendable, Encodable, Identifiable {
  public var generalCardData: String = ""
  public var id: String = ""
  public var paymentCardData: String = ""
  public var signature: String = ""
  init() {}
} }
public struct StoreAndForwardBatchDeletionToken: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
}
public struct StoreAndForwardStatus: @unchecked Sendable {
  public var expiration: Date = Date(timeIntervalSince1970: 0)
  public var readCount: Int = 0
  init() {}
}
public enum PaymentCardReaderError: Swift.Error, Sendable {
  case accountAlreadyLinked
  case accountDeactivated
  case accountLinkingCancelled
  case accountLinkingCheckFailed
  case accountLinkingFailed
  case accountLinkingRequiresiCloudSignIn
  case accountNotLinked
  case backgroundRequestNotAllowed
  case deviceBanned(Date?)
  case emptyReaderToken
  case invalidMerchant
  case invalidReaderToken(String?)
  case merchantBlocked
  case modelNotSupported
  case networkAuthenticationError
  case networkError
  case notAllowed
  case notReady
  case osVersionNotSupported
  case passcodeDisabled
  case prepareExpired
  case prepareFailed(String?)
  case readerBusy
  case readerMemoryFull
  case serviceConnectionError
  case tokenExpired
  case unsupported
  case unknown(code: Int)
  case requestInterrupted
  case storeAndForwardNotAllowed
  case storeAndForwardSessionExpired
  case storeAndForwardSessionInvalidated
  case storeAndForwardTokenIssuerChanged
  public var errorDescription: String { "" }
  public var errorName: String { "" }
}
open class MobileDocumentReader: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  private var _configuration: MobileDocumentReader.Configuration?; open var configuration: MobileDocumentReader.Configuration { get { if let it = _configuration { return it }; let it: MobileDocumentReader.Configuration = MobileDocumentReader.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open func prepare(using: MobileDocumentReader.Token? = nil) async throws -> MobileDocumentReaderSession { throw _unavailable() }
}
extension MobileDocumentReader { public struct Token: @unchecked Sendable {
  public var tokenString: String = ""
  public init(_ a: String) {  }
  init() {}
} }
extension MobileDocumentReader { public struct Configuration: @unchecked Sendable {
  public var readerInstanceIdentifier: String = ""
  init() {}
} }
open class MobileDocumentReaderSession: NSObject, @unchecked Sendable {
}
public struct MobileDriversLicenseDisplayRequest: @unchecked Sendable {
  public var elements: [MobileDriversLicenseDisplayRequest.Element] = []
  private var _options: MobileDriversLicenseDisplayRequest.Options?; public var options: MobileDriversLicenseDisplayRequest.Options { get { _options ?? MobileDriversLicenseDisplayRequest.Options() } set { _options = newValue } }
  public init(elements: [MobileDriversLicenseDisplayRequest.Element], options: MobileDriversLicenseDisplayRequest.Options) { self.elements = elements; self.options = options }
  init() {}
}
extension MobileDriversLicenseDisplayRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var age: MobileDriversLicenseDisplayRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var familyName: MobileDriversLicenseDisplayRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileDriversLicenseDisplayRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var name: MobileDriversLicenseDisplayRequest.Element { var it = Element(); it._which = "name"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileDriversLicenseDisplayRequest.Element { MobileDriversLicenseDisplayRequest.Element() }
} }
extension MobileDriversLicenseDisplayRequest { public struct Options: @unchecked Sendable {
  private var _validationMode: MobileDriversLicenseDisplayRequest.Options.ValidationMode?; public var validationMode: MobileDriversLicenseDisplayRequest.Options.ValidationMode { get { _validationMode ?? MobileDriversLicenseDisplayRequest.Options.ValidationMode() } set { _validationMode = newValue } }
  public init(validationMode: MobileDriversLicenseDisplayRequest.Options.ValidationMode) { self.validationMode = validationMode }
  init() {}
} }
extension MobileDriversLicenseDisplayRequest.Options { public struct ValidationMode: @unchecked Sendable {
  private var _which = ""
  public static var check: MobileDriversLicenseDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "check"; return it }
  public static var checkMultiple: MobileDriversLicenseDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "checkMultiple"; return it }
  public static var confirm: MobileDriversLicenseDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "confirm"; return it }
  init() {}
} }
extension MobileDriversLicenseDisplayRequest { public struct Response: @unchecked Sendable {
  public var validationOutcome: MobileDriversLicenseDisplayRequest.Response.ValidationOutcome = .approved
  init() {}
} }
extension MobileDriversLicenseDisplayRequest.Response { public enum ValidationOutcome: Sendable {
  case approved
  case dismissed
  case rejected
} }
public struct MobileDriversLicenseDataRequest: @unchecked Sendable {
  public var retainedElements: [MobileDriversLicenseDataRequest.Element] = []
  public var nonRetainedElements: [MobileDriversLicenseDataRequest.Element] = []
  public init(retainedElements: [MobileDriversLicenseDataRequest.Element], nonRetainedElements: [MobileDriversLicenseDataRequest.Element]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  init() {}
}
extension MobileDriversLicenseDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var address: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "address"; return it }
  public static var age: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var documentDHSComplianceStatus: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "documentDHSComplianceStatus"; return it }
  public static var documentExpirationDate: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "documentExpirationDate"; return it }
  public static var documentIssueDate: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "documentIssueDate"; return it }
  public static var documentNumber: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var drivingPrivileges: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "drivingPrivileges"; return it }
  public static var eyeColor: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "eyeColor"; return it }
  public static var familyName: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var hairColor: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "hairColor"; return it }
  public static var height: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "height"; return it }
  public static var issuingAuthority: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "issuingAuthority"; return it }
  public static var name: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var nationality: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "nationality"; return it }
  public static var organDonorStatus: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "organDonorStatus"; return it }
  public static var placeOfBirth: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "placeOfBirth"; return it }
  public static var portrait: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  public static var signatureUsualMark: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "signatureUsualMark"; return it }
  public static var veteranStatus: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "veteranStatus"; return it }
  public static var weight: MobileDriversLicenseDataRequest.Element { var it = Element(); it._which = "weight"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileDriversLicenseDataRequest.Element { MobileDriversLicenseDataRequest.Element() }
} }
extension MobileDriversLicenseDataRequest { public struct Response: @unchecked Sendable {
  private var _documentElements: MobileDriversLicenseDataRequest.Response.DocumentElements?; public var documentElements: MobileDriversLicenseDataRequest.Response.DocumentElements { get { _documentElements ?? MobileDriversLicenseDataRequest.Response.DocumentElements() } set { _documentElements = newValue } }
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response { public struct DocumentElements: @unchecked Sendable {
  public var aamvaDrivingPrivileges: [MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege] = []
  public var address: CNPostalAddress? = nil
  public var age: Int? = nil
  public var ageAtLeastElements: [Int : Bool] = [:]
  public var dateOfBirth: DateComponents? = nil
  public var documentDHSComplianceStatus: MobileDriversLicenseDataRequest.Response.DocumentElements.DHSComplianceStatus? = nil
  public var documentExpirationDate: DateComponents? = nil
  public var documentIssueDate: DateComponents? = nil
  public var documentNumber: String? = nil
  public var drivingPrivileges: [MobileDriversLicenseDataRequest.Response.DocumentElements.DrivingPrivilege] = []
  public var eyeColor: MobileDriversLicenseDataRequest.Response.DocumentElements.EyeColor? = nil
  public var hairColor: MobileDriversLicenseDataRequest.Response.DocumentElements.HairColor? = nil
  public var height: Measurement<UnitLength>? = nil
  public var isOrganDonor: Bool? = nil
  public var isVeteran: Bool? = nil
  public var issuingAuthority: MobileDriversLicenseDataRequest.Response.DocumentElements.IssuingAuthority? = nil
  public var name: MobileDocumentHolderName? = nil
  public var nameComponents: PersonNameComponents? = nil
  public var nationality: String? = nil
  public var placeOfBirth: String? = nil
  public var portraitData: Data? = nil
  public var sex: MobileDriversLicenseDataRequest.Response.DocumentElements.Sex? = nil
  public var signatureUsualMarkData: Data? = nil
  public var weight: Measurement<UnitMass>? = nil
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public struct AAMVADrivingPrivilege: @unchecked Sendable {
  public var vehicleClass: MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege.VehicleClass? = nil
  public var vehicleEndorsements: [MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege.VehicleEndorsement] = []
  public var vehicleRestrictions: [MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege.VehicleRestriction] = []
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege { public struct VehicleClass: @unchecked Sendable {
  public var code: String = ""
  public var description: String = ""
  public var expirationDate: DateComponents? = nil
  public var issueDate: DateComponents? = nil
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege { public struct VehicleEndorsement: @unchecked Sendable {
  public var code: String? = nil
  public var description: String = ""
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements.AAMVADrivingPrivilege { public struct VehicleRestriction: @unchecked Sendable {
  public var code: String? = nil
  public var description: String = ""
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public struct DrivingPrivilege: @unchecked Sendable {
  public var codes: [MobileDriversLicenseDataRequest.Response.DocumentElements.DrivingPrivilege.Code] = []
  public var expirationDate: DateComponents? = nil
  public var issueDate: DateComponents? = nil
  public var vehicleCategoryCode: String = ""
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements.DrivingPrivilege { public struct Code: @unchecked Sendable {
  public var code: String = ""
  public var sign: String? = nil
  public var value: String? = nil
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public struct IssuingAuthority: @unchecked Sendable {
  public var isoCountryCode: String? = nil
  public var jurisdiction: String? = nil
  public var name: String? = nil
  init() {}
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public enum DHSComplianceStatus: Sendable {
  case compliant
  case noncompliant
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public enum EyeColor: Sendable {
  case black
  case blue
  case brown
  case dichromatic
  case green
  case grey
  case hazel
  case maroon
  case pink
  case unknown
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public enum HairColor: Sendable {
  case auburn
  case bald
  case black
  case blond
  case brown
  case grey
  case red
  case sandy
  case unknown
  case white
} }
extension MobileDriversLicenseDataRequest.Response.DocumentElements { public enum Sex: Sendable {
  case female
  case male
  case notApplicable
  case notSpecified
  case unknown
  public var localizedName: String { "" }
} }
public struct MobileDriversLicenseRawDataRequest: @unchecked Sendable {
  public var retainedElements: [MobileDriversLicenseRawDataRequest.Element] = []
  public var nonRetainedElements: [MobileDriversLicenseRawDataRequest.Element] = []
  public var issuerIdentifiers: [Data] = []
  public init(retainedElements: [MobileDriversLicenseRawDataRequest.Element], nonRetainedElements: [MobileDriversLicenseRawDataRequest.Element]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  public init(retainedElements: [MobileDriversLicenseRawDataRequest.Element], nonRetainedElements: [MobileDriversLicenseRawDataRequest.Element], issuerIdentifiers: [Data]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements; self.issuerIdentifiers = issuerIdentifiers }
  init() {}
}
extension MobileDriversLicenseRawDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var address: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "address"; return it }
  public static var age: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var dhsTemporaryLawfulStatus: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "dhsTemporaryLawfulStatus"; return it }
  public static var documentDHSComplianceStatus: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "documentDHSComplianceStatus"; return it }
  public static var documentExpirationDate: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "documentExpirationDate"; return it }
  public static var documentIssueDate: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "documentIssueDate"; return it }
  public static var documentNumber: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var drivingPrivileges: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "drivingPrivileges"; return it }
  public static var eyeColor: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "eyeColor"; return it }
  public static var familyName: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var hairColor: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "hairColor"; return it }
  public static var height: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "height"; return it }
  public static var issuingAuthority: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "issuingAuthority"; return it }
  public static var name: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var nationality: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "nationality"; return it }
  public static var organDonorStatus: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "organDonorStatus"; return it }
  public static var placeOfBirth: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "placeOfBirth"; return it }
  public static var portrait: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  public static var signatureUsualMark: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "signatureUsualMark"; return it }
  public static var veteranStatus: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "veteranStatus"; return it }
  public static var weight: MobileDriversLicenseRawDataRequest.Element { var it = Element(); it._which = "weight"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileDriversLicenseRawDataRequest.Element { MobileDriversLicenseRawDataRequest.Element() }
} }
extension MobileDriversLicenseRawDataRequest { public struct Response: @unchecked Sendable {
  public var ephemeralReaderKey: Data = Data()
  public var responseData: Data = Data()
  public var sessionTranscript: Data = Data()
  init() {}
} }
public struct MobileNationalIDCardDisplayRequest: @unchecked Sendable {
  private var _region: Locale.Region?; public var region: Locale.Region { get { _region ?? Locale.current.region ?? Locale.Region("US") } set { _region = newValue } }
  public var elements: [MobileNationalIDCardDisplayRequest.Element] = []
  private var _options: MobileNationalIDCardDisplayRequest.Options?; public var options: MobileNationalIDCardDisplayRequest.Options { get { _options ?? MobileNationalIDCardDisplayRequest.Options() } set { _options = newValue } }
  public init(region: Locale.Region, elements: [MobileNationalIDCardDisplayRequest.Element], options: MobileNationalIDCardDisplayRequest.Options) { self.region = region; self.elements = elements; self.options = options }
  init() {}
  public static func isSupportedRegion(_ a: Locale.Region) -> Bool { false }
}
extension MobileNationalIDCardDisplayRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var age: MobileNationalIDCardDisplayRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var familyName: MobileNationalIDCardDisplayRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileNationalIDCardDisplayRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var name: MobileNationalIDCardDisplayRequest.Element { var it = Element(); it._which = "name"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileNationalIDCardDisplayRequest.Element { MobileNationalIDCardDisplayRequest.Element() }
} }
extension MobileNationalIDCardDisplayRequest { public struct Options: @unchecked Sendable {
  private var _validationMode: MobileNationalIDCardDisplayRequest.Options.ValidationMode?; public var validationMode: MobileNationalIDCardDisplayRequest.Options.ValidationMode { get { _validationMode ?? MobileNationalIDCardDisplayRequest.Options.ValidationMode() } set { _validationMode = newValue } }
  public init(validationMode: MobileNationalIDCardDisplayRequest.Options.ValidationMode) { self.validationMode = validationMode }
  init() {}
} }
extension MobileNationalIDCardDisplayRequest.Options { public struct ValidationMode: @unchecked Sendable {
  private var _which = ""
  public static var check: MobileNationalIDCardDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "check"; return it }
  public static var checkMultiple: MobileNationalIDCardDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "checkMultiple"; return it }
  public static var confirm: MobileNationalIDCardDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "confirm"; return it }
  init() {}
} }
extension MobileNationalIDCardDisplayRequest { public struct Response: @unchecked Sendable {
  public var validationOutcome: MobileNationalIDCardDisplayRequest.Response.ValidationOutcome = .approved
  init() {}
} }
extension MobileNationalIDCardDisplayRequest.Response { public enum ValidationOutcome: Sendable {
  case approved
  case dismissed
  case rejected
} }
public struct MobileNationalIDCardDataRequest: @unchecked Sendable {
  private var _region: Locale.Region?; public var region: Locale.Region { get { _region ?? Locale.current.region ?? Locale.Region("US") } set { _region = newValue } }
  public var retainedElements: [MobileNationalIDCardDataRequest.Element] = []
  public var nonRetainedElements: [MobileNationalIDCardDataRequest.Element] = []
  public init(region: Locale.Region, retainedElements: [MobileNationalIDCardDataRequest.Element], nonRetainedElements: [MobileNationalIDCardDataRequest.Element]) { self.region = region; self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  init() {}
  public static func isSupportedRegion(_ a: Locale.Region) -> Bool { false }
}
extension MobileNationalIDCardDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var age: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var documentNumber: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var familyName: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var name: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var portrait: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobileNationalIDCardDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileNationalIDCardDataRequest.Element { MobileNationalIDCardDataRequest.Element() }
} }
extension MobileNationalIDCardDataRequest { public struct Response: @unchecked Sendable {
  private var _documentElements: MobileNationalIDCardDataRequest.Response.DocumentElements?; public var documentElements: MobileNationalIDCardDataRequest.Response.DocumentElements { get { _documentElements ?? MobileNationalIDCardDataRequest.Response.DocumentElements() } set { _documentElements = newValue } }
  private var _region: Locale.Region?; public var region: Locale.Region { get { _region ?? Locale.current.region ?? Locale.Region("US") } set { _region = newValue } }
  init() {}
} }
extension MobileNationalIDCardDataRequest.Response { public struct DocumentElements: @unchecked Sendable {
  public var age: Int? = nil
  public var ageAtLeastElements: [Int : Bool] = [:]
  public var dateOfBirth: DateComponents? = nil
  public var documentNumber: String? = nil
  public var name: MobileDocumentHolderName? = nil
  public var nameComponents: PersonNameComponents? = nil
  public var portraitData: Data? = nil
  public var sex: MobileNationalIDCardDataRequest.Response.DocumentElements.Sex? = nil
  init() {}
} }
extension MobileNationalIDCardDataRequest.Response.DocumentElements { public enum Sex: Sendable {
  case female
  case male
  case notApplicable
  case unknown
  public var localizedName: String { "" }
} }
public struct MobileNationalIDCardRawDataRequest: @unchecked Sendable {
  private var _region: Locale.Region?; public var region: Locale.Region { get { _region ?? Locale.current.region ?? Locale.Region("US") } set { _region = newValue } }
  public var retainedElements: [MobileNationalIDCardRawDataRequest.Element] = []
  public var nonRetainedElements: [MobileNationalIDCardRawDataRequest.Element] = []
  public var issuerIdentifiers: [Data] = []
  public init(region: Locale.Region, retainedElements: [MobileNationalIDCardRawDataRequest.Element], nonRetainedElements: [MobileNationalIDCardRawDataRequest.Element]) { self.region = region; self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  public init(region: Locale.Region, retainedElements: [MobileNationalIDCardRawDataRequest.Element], nonRetainedElements: [MobileNationalIDCardRawDataRequest.Element], issuerIdentifiers: [Data]) { self.region = region; self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements; self.issuerIdentifiers = issuerIdentifiers }
  init() {}
  public static func isSupportedRegion(_ a: Locale.Region) -> Bool { false }
}
extension MobileNationalIDCardRawDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var address: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "address"; return it }
  public static var age: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var documentNumber: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var familyName: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var name: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var portrait: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobileNationalIDCardRawDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileNationalIDCardRawDataRequest.Element { MobileNationalIDCardRawDataRequest.Element() }
} }
extension MobileNationalIDCardRawDataRequest { public struct Response: @unchecked Sendable {
  public var ephemeralReaderKey: Data = Data()
  public var responseData: Data = Data()
  public var sessionTranscript: Data = Data()
  init() {}
} }
public struct MobilePhotoIDDataRequest: @unchecked Sendable {
  public var nonRetainedElements: [MobilePhotoIDDataRequest.Element] = []
  public var retainedElements: [MobilePhotoIDDataRequest.Element] = []
  public init(retainedElements: [MobilePhotoIDDataRequest.Element], nonRetainedElements: [MobilePhotoIDDataRequest.Element]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  init() {}
}
extension MobilePhotoIDDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var address: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "address"; return it }
  public static var age: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var documentExpirationDate: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "documentExpirationDate"; return it }
  public static var documentIssueDate: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "documentIssueDate"; return it }
  public static var documentNumber: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var familyName: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var issuingAuthority: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "issuingAuthority"; return it }
  public static var name: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var portrait: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobilePhotoIDDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobilePhotoIDDataRequest.Element { MobilePhotoIDDataRequest.Element() }
} }
extension MobilePhotoIDDataRequest { public struct Response: @unchecked Sendable {
  private var _documentElements: MobilePhotoIDDataRequest.Response.DocumentElements?; public var documentElements: MobilePhotoIDDataRequest.Response.DocumentElements { get { _documentElements ?? MobilePhotoIDDataRequest.Response.DocumentElements() } set { _documentElements = newValue } }
  init() {}
} }
extension MobilePhotoIDDataRequest.Response { public struct DocumentElements: @unchecked Sendable {
  public var address: CNPostalAddress? = nil
  public var age: Int? = nil
  public var ageAtLeastElements: [Int : Bool] = [:]
  public var dateOfBirth: DateComponents? = nil
  public var documentExpirationDate: DateComponents? = nil
  public var documentIssueDate: DateComponents? = nil
  public var documentNumber: String? = nil
  public var issuingAuthority: MobilePhotoIDDataRequest.Response.DocumentElements.IssuingAuthority? = nil
  public var name: MobileDocumentHolderName? = nil
  public var nameComponents: PersonNameComponents? = nil
  public var portraitData: Data? = nil
  public var sex: MobilePhotoIDDataRequest.Response.DocumentElements.Sex? = nil
  init() {}
} }
extension MobilePhotoIDDataRequest.Response.DocumentElements { public struct IssuingAuthority: @unchecked Sendable {
  public var isoCountryCode: String? = nil
  public var jurisdiction: String? = nil
  public var name: String? = nil
  init() {}
} }
extension MobilePhotoIDDataRequest.Response.DocumentElements { public enum Sex: Sendable {
  case female
  case male
  case notApplicable
  case unknown
  public var localizedName: String { "" }
} }
public struct MobilePhotoIDRawDataRequest: @unchecked Sendable {
  public var nonRetainedElements: [MobilePhotoIDRawDataRequest.Element] = []
  public var retainedElements: [MobilePhotoIDRawDataRequest.Element] = []
  public var issuerIdentifiers: [Data] = []
  public init(retainedElements: [MobilePhotoIDRawDataRequest.Element], nonRetainedElements: [MobilePhotoIDRawDataRequest.Element]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements }
  public init(retainedElements: [MobilePhotoIDRawDataRequest.Element], nonRetainedElements: [MobilePhotoIDRawDataRequest.Element], issuerIdentifiers: [Data]) { self.retainedElements = retainedElements; self.nonRetainedElements = nonRetainedElements; self.issuerIdentifiers = issuerIdentifiers }
  init() {}
}
extension MobilePhotoIDRawDataRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var address: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "address"; return it }
  public static var age: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var dateOfBirth: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "dateOfBirth"; return it }
  public static var documentExpirationDate: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "documentExpirationDate"; return it }
  public static var documentIssueDate: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "documentIssueDate"; return it }
  public static var documentNumber: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "documentNumber"; return it }
  public static var familyName: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var issuingAuthority: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "issuingAuthority"; return it }
  public static var name: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "name"; return it }
  public static var portrait: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "portrait"; return it }
  public static var sex: MobilePhotoIDRawDataRequest.Element { var it = Element(); it._which = "sex"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobilePhotoIDRawDataRequest.Element { MobilePhotoIDRawDataRequest.Element() }
} }
extension MobilePhotoIDRawDataRequest { public struct Response: @unchecked Sendable {
  public var ephemeralReaderKey: Data = Data()
  public var responseData: Data = Data()
  public var sessionTranscript: Data = Data()
  init() {}
} }
public protocol MobileDocumentRequest {
  static func displayDriversLicense(_ a: [MobileDriversLicenseDisplayRequest.Element], options: MobileDriversLicenseDisplayRequest.Options) -> Self
  static func driversLicenseData(retaining: [MobileDriversLicenseDataRequest.Element], notRetaining: [MobileDriversLicenseDataRequest.Element]) -> Self
  static func driversLicenseRawData(retaining: [MobileDriversLicenseRawDataRequest.Element], notRetaining: [MobileDriversLicenseRawDataRequest.Element]) -> Self
  static func nationalIDCard(region: Locale.Region, _ b: [MobileNationalIDCardDisplayRequest.Element], options: MobileNationalIDCardDisplayRequest.Options) -> Self
  static func nationalIDCardData(region: Locale.Region, retaining: [MobileNationalIDCardDataRequest.Element], notRetaining: [MobileNationalIDCardDataRequest.Element]) -> Self
  static func nationalIDCardRawData(region: Locale.Region, retaining: [MobileNationalIDCardRawDataRequest.Element], notRetaining: [MobileNationalIDCardRawDataRequest.Element]) -> Self
  associatedtype Response
  static func displayDocument(_ a: [MobileDocumentDisplayRequest.Element], options: MobileDocumentDisplayRequest.Options) -> Self
  static func driversLicenseRawData(retaining: [MobileDriversLicenseRawDataRequest.Element], notRetaining: [MobileDriversLicenseRawDataRequest.Element], issuerIdentifiers: [Data]) -> Self
  static func nationalIDCardRawData(region: Locale.Region, retaining: [MobileNationalIDCardRawDataRequest.Element], notRetaining: [MobileNationalIDCardRawDataRequest.Element], issuerIdentifiers: [Data]) -> Self
  static func photoIDData(retaining: [MobilePhotoIDDataRequest.Element], notRetaining: [MobilePhotoIDDataRequest.Element]) -> Self
  static func photoIDRawData(retaining: [MobilePhotoIDRawDataRequest.Element], notRetaining: [MobilePhotoIDRawDataRequest.Element]) -> Self
  static func photoIDRawData(retaining: [MobilePhotoIDRawDataRequest.Element], notRetaining: [MobilePhotoIDRawDataRequest.Element], issuerIdentifiers: [Data]) -> Self
}
public struct MobileDocumentDisplayRequest: @unchecked Sendable {
  private var _options: MobileDocumentDisplayRequest.Options?; public var options: MobileDocumentDisplayRequest.Options { get { _options ?? MobileDocumentDisplayRequest.Options() } set { _options = newValue } }
  public var elements: [MobileDocumentDisplayRequest.Element] = []
  public init(elements: [MobileDocumentDisplayRequest.Element], options: MobileDocumentDisplayRequest.Options) { self.elements = elements; self.options = options }
  init() {}
}
extension MobileDocumentDisplayRequest { public struct Element: @unchecked Sendable {
  private var _which = ""
  public static var age: MobileDocumentDisplayRequest.Element { var it = Element(); it._which = "age"; return it }
  public static var familyName: MobileDocumentDisplayRequest.Element { var it = Element(); it._which = "familyName"; return it }
  public static var givenName: MobileDocumentDisplayRequest.Element { var it = Element(); it._which = "givenName"; return it }
  public static var name: MobileDocumentDisplayRequest.Element { var it = Element(); it._which = "name"; return it }
  init() {}
  public static func ageAtLeast(_ a: Int) -> MobileDocumentDisplayRequest.Element { MobileDocumentDisplayRequest.Element() }
} }
extension MobileDocumentDisplayRequest { public struct Options: @unchecked Sendable {
  public var allowedDocumentTypes: [MobileDocumentDisplayRequest.Options.DocumentType] = []
  private var _validationMode: MobileDocumentDisplayRequest.Options.ValidationMode?; public var validationMode: MobileDocumentDisplayRequest.Options.ValidationMode { get { _validationMode ?? MobileDocumentDisplayRequest.Options.ValidationMode() } set { _validationMode = newValue } }
  public init(allowedDocumentTypes: [MobileDocumentDisplayRequest.Options.DocumentType], validationMode: MobileDocumentDisplayRequest.Options.ValidationMode) { self.allowedDocumentTypes = allowedDocumentTypes; self.validationMode = validationMode }
  init() {}
} }
extension MobileDocumentDisplayRequest.Options { public struct DocumentType: @unchecked Sendable {
  private var _which = ""
  public static var driversLicense: MobileDocumentDisplayRequest.Options.DocumentType { var it = DocumentType(); it._which = "driversLicense"; return it }
  public static var photoID: MobileDocumentDisplayRequest.Options.DocumentType { var it = DocumentType(); it._which = "photoID"; return it }
  init() {}
  public static func nationalIDCard(region: Locale.Region) -> MobileDocumentDisplayRequest.Options.DocumentType { MobileDocumentDisplayRequest.Options.DocumentType() }
} }
extension MobileDocumentDisplayRequest.Options { public struct ValidationMode: @unchecked Sendable {
  private var _which = ""
  public static var check: MobileDocumentDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "check"; return it }
  public static var checkMultiple: MobileDocumentDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "checkMultiple"; return it }
  public static var confirm: MobileDocumentDisplayRequest.Options.ValidationMode { var it = ValidationMode(); it._which = "confirm"; return it }
  init() {}
} }
extension MobileDocumentDisplayRequest { public struct Response: @unchecked Sendable {
  public var validationOutcome: MobileDocumentDisplayRequest.Response.ValidationOutcome = .approved
  init() {}
} }
extension MobileDocumentDisplayRequest.Response { public enum ValidationOutcome: Sendable {
  case approved
  case dismissed
  case rejected
} }
public protocol MobileDocumentDataRequest: MobileDocumentRequest {
}
public protocol MobileDocumentDataResponse {
}
public protocol MobileDocumentRawDataRequest: MobileDocumentRequest {
}
public struct MobileDocumentAnyOfDataRequest: @unchecked Sendable {
  public init() {  }
  public func addRequest(_ a: any MobileDocumentDataRequest) {  }
}
extension MobileDocumentAnyOfDataRequest { public struct Response: @unchecked Sendable {
  private var _documentResponse: (any MobileDocumentDataResponse)?; public var documentResponse: any MobileDocumentDataResponse { get { _documentResponse ?? _missing() } set { _documentResponse = newValue } }
  init() {}
} }
public struct MobileDocumentAnyOfRawDataRequest: @unchecked Sendable {
  public init() {  }
  public func addRequest(_ a: any MobileDocumentRawDataRequest) {  }
}
extension MobileDocumentAnyOfRawDataRequest { public struct Response: @unchecked Sendable {
  public var ephemeralReaderKey: Data = Data()
  public var responseData: Data = Data()
  public var sessionTranscript: Data = Data()
  init() {}
} }
public struct MobileDocumentHolderName: @unchecked Sendable {
  private var _components: PersonNameComponents?; public var components: PersonNameComponents { get { _components ?? PersonNameComponents() } set { _components = newValue } }
  public var name: String = ""
  init() {}
}
public enum MobileDocumentReaderError: Swift.Error, Sendable, LocalizedError {
  case cancelled
  case invalidRequest
  case invalidResponse
  case invalidToken
  case networkUnavailable
  case notAllowed
  case notSupported
  case serviceUnavailable
  case sessionExpired
  case systemBusy
  case unknown
}
open class CustomerEngagementSession: NSObject, @unchecked Sendable {
  private var _configuration: CustomerEngagementSession.Configuration?; open var configuration: CustomerEngagementSession.Configuration { get { if let it = _configuration { return it }; let it: CustomerEngagementSession.Configuration = CustomerEngagementSession.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open var customerConfiguration: CustomerEngagementSession.CustomerConfiguration? = nil
  private var _token: CustomerEngagementSession.Token?; open var token: CustomerEngagementSession.Token { get { if let it = _token { return it }; let it: CustomerEngagementSession.Token = CustomerEngagementSession.Token(); _token = it; return it } set { _token = newValue } }
  private var _events: (any AsyncSequence<CustomerEngagementSession.Event, Never>)?; open var events: any AsyncSequence<CustomerEngagementSession.Event, Never> { get { _events ?? _missing() } set { _events = newValue } }
  public convenience init(configuration: CustomerEngagementSession.Configuration) { self.init(); self.configuration = configuration }
  open func open(using: CustomerEngagement.Token? = nil) async throws { throw _unavailable() }
  open func close() async throws { throw _unavailable() }
  open func requestCustomerInfo(for a: CustomerEngagementSession.Purpose? = nil, fields: [CustomerEngagementSession.Field], message: String? = nil) async throws -> CustomerEngagement.CustomerInfo { throw _unavailable() }
  open func requestAddress(for a: CustomerEngagementSession.Purpose? = nil, fields: [CustomerEngagementSession.Field], message: String? = nil) async throws -> CustomerEngagement.Address { throw _unavailable() }
  open func requestPayment(for a: CustomerEngagement.ShoppingCartToken, using: PKPaymentRequest, delegate: any PKPaymentAuthorizationControllerDelegate) async throws -> Bool { throw _unavailable() }
  open func requestSignup(for a: CustomerEngagementSession.Purpose, fields: [CustomerEngagementSession.Field], message: String? = nil, emailConsent: CustomerEngagementSession.ConsentOption, smsConsent: CustomerEngagementSession.ConsentOption, termsAndConditions: String? = nil) async throws -> CustomerEngagement.SignUp { throw _unavailable() }
  open func updateStatus(_ a: CustomerEngagement.Status) async throws { throw _unavailable() }
  open func updateShoppingCart(_ a: CustomerEngagement.ShoppingCart) async throws -> CustomerEngagement.ShoppingCartToken { throw _unavailable() }
  open func addPass(_ a: Data) async throws -> Bool { throw _unavailable() }
}
extension CustomerEngagementSession { public struct Configuration: @unchecked Sendable {
  private var _currency: Locale.Currency?; public var currency: Locale.Currency { get { _currency ?? _missing() } set { _currency = newValue } }
  public var deviceName: String? = nil
  public var passTypeIdentifiers: [String] = []
  public var privacyPolicyURL: URL = URL(fileURLWithPath: "/")
  private var _region: Locale.Region?; public var region: Locale.Region { get { _region ?? Locale.current.region ?? Locale.Region("US") } set { _region = newValue } }
  public var storeName: String? = nil
  public var websiteURL: URL? = nil
  public init(currency: Locale.Currency, region: Locale.Region, privacyPolicyURL: URL, websiteURL: URL? = nil, storeName: String? = nil, deviceName: String? = nil, passTypeIdentifiers: [String]) { self.currency = currency; self.region = region; self.privacyPolicyURL = privacyPolicyURL; self.websiteURL = websiteURL; self.storeName = storeName; self.deviceName = deviceName; self.passTypeIdentifiers = passTypeIdentifiers }
  init() {}
} }
extension CustomerEngagement { public struct Token: @unchecked Sendable {
  public init(using: PaymentCardReader.Token) {  }
  init() {}
} }
extension CustomerEngagementSession { public struct CustomerConfiguration: @unchecked Sendable {
  public var clientType: CustomerEngagementSession.PeerClientType = .none
  public var locale: Locale = .current
  public var sessionToken: CustomerEngagementSession.Token? = nil
  public var version: String = ""
  init() {}
} }
extension CustomerEngagementSession { public enum PeerClientType: Sendable {
  case localWireless
  case none
  case web
} }
extension CustomerEngagementSession { public struct Token: @unchecked Sendable {
  init() {}
} }
extension CustomerEngagementSession { public enum Event: Sendable {
  case closed
  case connected
  case disconnected
  case ready
} }
extension CustomerEngagementSession { public enum Purpose: Sendable {
  case accountCreation
  case accountUpdate
  case billing
  case checkIn
  case membership
  case receipt
  case shipping
} }
extension CustomerEngagementSession { public enum Field: Sendable {
  case emailAddress
  case pass
  case phoneNumber
} }
extension CustomerEngagementSession { public enum ConsentOption: Sendable {
  case hidden
  case preSelected
  case visible
} }
extension CustomerEngagement { public struct CustomerInfo: @unchecked Sendable {
  public var barcodeMessage: String? = nil
  public var customerVASData: Data? = nil
  public var emailAddress: String? = nil
  public var phoneNumber: CNPhoneNumber? = nil
  init() {}
} }
extension CustomerEngagement { public struct SignUp: @unchecked Sendable {
  public var emailAddress: String? = nil
  public var emailOptInSelection: Bool = false
  public var name: PersonNameComponents? = nil
  public var phoneNumber: CNPhoneNumber? = nil
  public var smsOptInSelection: Bool = false
  init() {}
} }
extension CustomerEngagement { public struct Address: @unchecked Sendable {
  public var emailAddress: String? = nil
  private var _name: PersonNameComponents?; public var name: PersonNameComponents { get { _name ?? PersonNameComponents() } set { _name = newValue } }
  public var phoneNumber: CNPhoneNumber? = nil
  private var _postalAddress: CNPostalAddress?; public var postalAddress: CNPostalAddress { get { _postalAddress ?? _missing() } set { _postalAddress = newValue } }
  init() {}
} }
extension CustomerEngagement { public enum Status: Sendable {
  case paymentCompleted
  case paymentFailed
  case ready
  case checkoutCompleted
} }
extension CustomerEngagement { public struct ShoppingCart: @unchecked Sendable {
  public var items: [CustomerEngagement.ShoppingCart.Item] = []
  private var _summary: CustomerEngagement.ShoppingCart.Summary?; public var summary: CustomerEngagement.ShoppingCart.Summary { get { _summary ?? CustomerEngagement.ShoppingCart.Summary() } set { _summary = newValue } }
  public init(items: [CustomerEngagement.ShoppingCart.Item], summary: CustomerEngagement.ShoppingCart.Summary) { self.items = items; self.summary = summary }
  init() {}
} }
extension CustomerEngagement.ShoppingCart { public struct Item: @unchecked Sendable {
  public var descriptions: [String] = []
  public var details: [String] = []
  public var id: String = ""
  public var name: String = ""
  public var quantity: Int = 0
  public var totalAdjustedPrice: Decimal? = nil
  public var totalPrice: Decimal = 0
  public init(id: String, name: String, quantity: Int, totalPrice: Decimal, totalAdjustedPrice: Decimal? = nil, descriptions: [String], details: [String]) { self.id = id; self.name = name; self.quantity = quantity; self.totalPrice = totalPrice; self.totalAdjustedPrice = totalAdjustedPrice; self.descriptions = descriptions; self.details = details }
  init() {}
} }
extension CustomerEngagement.ShoppingCart { public struct Summary: @unchecked Sendable {
  public var footer: String? = nil
  public var summaryLines: [CustomerEngagement.ShoppingCart.Summary.LineItem] = []
  public var total: Decimal = 0
  public init(summaryLines: [CustomerEngagement.ShoppingCart.Summary.LineItem], footer: String? = nil, total: Decimal) { self.summaryLines = summaryLines; self.footer = footer; self.total = total }
  init() {}
} }
extension CustomerEngagement.ShoppingCart.Summary { public struct LineItem: @unchecked Sendable {
  public var label: String = ""
  private var _value: CustomerEngagement.ShoppingCart.Summary.LineItem.Value?; public var value: CustomerEngagement.ShoppingCart.Summary.LineItem.Value { get { _value ?? _missing() } set { _value = newValue } }
  public init(label: String, value: Decimal) { self.label = label }
  public init(label: String, value: String) { self.label = label }
  init() {}
} }
extension CustomerEngagement.ShoppingCart.Summary.LineItem { public enum Value: Sendable {
  case decimal(Decimal)
  case string(String)
} }
extension CustomerEngagement { public struct ShoppingCartToken: @unchecked Sendable {
  init() {}
} }
extension CustomerEngagementSession { public enum Error: Swift.Error, Sendable {
  case connectionFailed
  case expiredCredential
  case incompatibleRequest
  case internalError
  case invalidCredential
  case invalidPassTypeIdentifier
  case invalidRequest
  case invalidSession
  case notReady
  case notSupported
  case pairingFailed
  case paymentRequestCancelled
  case paymentRequestFailed
  case requestCancelled
  case requestFailed
  case sessionBusy
  case sessionFailed
  case userDeclined
  case wifiDisabled
} }
public enum CustomerEngagement: Sendable {
}
open class ProximityReaderDiscovery: NSObject, @unchecked Sendable {
  open var contentList: [ProximityReaderDiscovery.Content] = []
  open func content(for a: ProximityReaderDiscovery.Topic) async throws -> ProximityReaderDiscovery.Content { throw _unavailable() }
  open func presentContent(_ a: ProximityReaderDiscovery.Content, from: UIViewController) async throws { throw _unavailable() }
}
extension ProximityReaderDiscovery { public enum Topic: Sendable {
  case payment(ProximityReaderDiscovery.Topic.Payment)
} }
extension ProximityReaderDiscovery.Topic { public enum Payment: Sendable {
  case howToTap
} }
extension ProximityReaderDiscovery { public struct Content: @unchecked Sendable, Identifiable {
  public var id: String = ""
  public var description: String = ""
  init() {}
} }
extension ProximityReaderDiscovery { public enum ContentError: Swift.Error, Sendable, LocalizedError {
  case contentNotFound
  case contentDisplayFailed
  case notSupported
  case networkUnavailable
  case systemBusy
  case unknown
} }
