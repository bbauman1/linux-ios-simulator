// The names of Apple's CryptoTokenKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Security

func _missing<T>(_ what: String = #function) -> T { fatalError("CryptoTokenKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class TKSmartCardSlotManager: NSObject, @unchecked Sendable {
  public static var `default`: TKSmartCardSlotManager? { nil }
  open var slotNames: [String] = []
  open func getSlot(withName: String, reply: @escaping (TKSmartCardSlot?) -> Void) { reply(nil) }
  open func slotNamed(_ a: String) -> TKSmartCardSlot? { nil }
  open func createNFCSlot(message: String? = nil, completion: @escaping (TKSmartCardSlotNFCSession?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func isNFCSupported() -> Bool { false }
  open func getSlot(withName: String) async -> TKSmartCardSlot? { await withCheckedContinuation { (done: CheckedContinuation<TKSmartCardSlot?, Never>) in getSlot(withName: withName, reply: { x in done.resume(returning: x) }) } }
  open func createNFCSlot(message: String? = nil) async throws -> TKSmartCardSlotNFCSession { try await withCheckedThrowingContinuation { (done: CheckedContinuation<TKSmartCardSlotNFCSession, any Error>) in createNFCSlot(message: message, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class TKSmartCardSlot: NSObject, @unchecked Sendable {
  open var state: TKSmartCardSlot.State = .missing
  open var name: String = ""
  open var maxInputLength: Int = 0
  open var maxOutputLength: Int = 0
  open var atr: TKSmartCardATR? = nil
  open func makeSmartCard() -> TKSmartCard? { nil }
}
extension TKSmartCardSlot { public enum State: Int, Sendable {
  case missing
  case empty
  case probing
  case muteCard
  case validCard
} }
open class TKSmartCardATR: NSObject, @unchecked Sendable {
  open var protocols: [NSNumber] = []
  open var bytes: Data = Data()
  open var historicalBytes: Data = Data()
  open var historicalRecords: [TKCompactTLVRecord]? = nil
  public convenience init?(bytes: Data) { self.init(); self.bytes = bytes }
  public convenience init?(source: @escaping () -> Int32) { self.init() }
  open func interfaceGroup(at: Int) -> TKSmartCardATR.InterfaceGroup? { nil }
  open func interfaceGroup(for a: TKSmartCardProtocol) -> TKSmartCardATR.InterfaceGroup? { nil }
}
extension TKSmartCardATR { open class InterfaceGroup: NSObject, @unchecked Sendable {
  open var `protocol`: NSNumber? = nil
  open var ta: NSNumber? = nil
  open var tb: NSNumber? = nil
  open var tc: NSNumber? = nil
} }
open class TKSmartCard: NSObject, @unchecked Sendable {
  private var _slot: TKSmartCardSlot?; open var slot: TKSmartCardSlot { get { if let it = _slot { return it }; let it: TKSmartCardSlot = TKSmartCardSlot(); _slot = it; return it } set { _slot = newValue } }
  open var isValid: Bool = false
  open var isSensitive: Bool = false
  open var context: Any? = nil
  open var allowedProtocols: TKSmartCardProtocol = []
  open var currentProtocol: TKSmartCardProtocol = []
  open var cla: UInt8 = 0
  open var useExtendedLength: Bool = false
  open var useCommandChaining: Bool = false
  open func beginSession(reply: @escaping (Bool, (any Error)?) -> Void) { reply(false, _unavailable()) }
  open func transmit(_ a: Data, reply: @escaping (Data?, (any Error)?) -> Void) { reply(nil, _unavailable()) }
  open func endSession() {  }
  open func userInteractionForSecurePINVerification(_ a: TKSmartCardPINFormat, apdu: Data, pinByteOffset: Int) -> TKSmartCardUserInteractionForSecurePINVerification? { nil }
  open func userInteractionForSecurePINChange(_ a: TKSmartCardPINFormat, apdu: Data, currentPINByteOffset: Int, newPINByteOffset: Int) -> TKSmartCardUserInteractionForSecurePINChange? { nil }
  open func send(ins: UInt8, p1: UInt8, p2: UInt8, data: Data? = nil, le: Int? = nil, reply: @escaping (Data?, UInt16, (any Error)?) -> Void) { reply(nil, 0, _unavailable()) }
  @discardableResult open func withSession<T>(_ a: @escaping () throws -> T) throws -> T { throw _unavailable() }
  open func send(ins: UInt8, p1: UInt8, p2: UInt8, data: Data? = nil, le: Int? = nil) throws -> (sw: UInt16, response: Data) { throw _unavailable() }
  open func send(ins: UInt8, p1: UInt8, p2: UInt8, data: Data? = nil, le: Int? = nil) async throws -> (sw: UInt16, response: Data) { throw _unavailable() }
  @discardableResult open func beginSession() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in beginSession(reply: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func transmit(_ a: Data) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in transmit(a, reply: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public struct TKSmartCardProtocol: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let t0 = TKSmartCardProtocol(rawValue: 1 << 0)
  public static let t1 = TKSmartCardProtocol(rawValue: 1 << 1)
  public static let t15 = TKSmartCardProtocol(rawValue: 32768)
  public static let `any` = TKSmartCardProtocol(rawValue: 65535)
}
open class TKSmartCardPINFormat: NSObject, @unchecked Sendable {
  open var charset: TKSmartCardPINFormat.Charset = .numeric
  open var encoding: TKSmartCardPINFormat.Encoding = .binary
  open var minPINLength: Int = 0
  open var maxPINLength: Int = 0
  open var pinBlockByteLength: Int = 0
  open var pinJustification: TKSmartCardPINFormat.Justification = .left
  open var pinBitOffset: Int = 0
  open var pinLengthBitOffset: Int = 0
  open var pinLengthBitSize: Int = 0
}
extension TKSmartCardPINFormat { public enum Charset: Int, Sendable {
  case numeric
  case alphanumeric
  case upperAlphanumeric
} }
extension TKSmartCardPINFormat { public enum Encoding: Int, Sendable {
  case binary
  case ascii
  case bcd
} }
extension TKSmartCardPINFormat { public enum Justification: Int, Sendable {
  case left
  case right
} }
open class TKSmartCardUserInteraction: NSObject, @unchecked Sendable {
  open weak var delegate: (any TKSmartCardUserInteractionDelegate)? = nil
  open var initialTimeout: TimeInterval = 0
  open var interactionTimeout: TimeInterval = 0
  open func run(reply: @escaping (Bool, (any Error)?) -> Void) { reply(false, _unavailable()) }
  open func cancel() -> Bool { false }
  @discardableResult open func run() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in run(reply: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public protocol TKSmartCardUserInteractionDelegate: NSObjectProtocol {
  func characterEntered(in a: TKSmartCardUserInteraction)
  func correctionKeyPressed(in a: TKSmartCardUserInteraction)
  func validationKeyPressed(in a: TKSmartCardUserInteraction)
  func invalidCharacterEntered(in a: TKSmartCardUserInteraction)
  func oldPINRequested(in a: TKSmartCardUserInteraction)
  func newPINRequested(in a: TKSmartCardUserInteraction)
  func newPINConfirmationRequested(in a: TKSmartCardUserInteraction)
}
extension TKSmartCardUserInteractionDelegate {
  public func characterEntered(in a: TKSmartCardUserInteraction) {  }
  public func correctionKeyPressed(in a: TKSmartCardUserInteraction) {  }
  public func validationKeyPressed(in a: TKSmartCardUserInteraction) {  }
  public func invalidCharacterEntered(in a: TKSmartCardUserInteraction) {  }
  public func oldPINRequested(in a: TKSmartCardUserInteraction) {  }
  public func newPINRequested(in a: TKSmartCardUserInteraction) {  }
  public func newPINConfirmationRequested(in a: TKSmartCardUserInteraction) {  }
}
open class TKSmartCardUserInteractionForPINOperation: TKSmartCardUserInteraction, @unchecked Sendable {
  open var pinCompletion: TKSmartCardUserInteractionForPINOperation.Completion = []
  open var pinMessageIndices: [NSNumber]? = nil
  open var locale: Locale! = nil
  open var resultSW: UInt16 = 0
  open var resultData: Data? = nil
}
extension TKSmartCardUserInteractionForPINOperation { public struct Completion: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let key = Completion(rawValue: 1 << 0)
  public static let maxLength = Completion(rawValue: 1 << 1)
  public static let timeout = Completion(rawValue: 1 << 2)
} }
open class TKSmartCardUserInteractionForSecurePINChange: TKSmartCardUserInteractionForPINOperation, @unchecked Sendable {
  open var pinConfirmation: TKSmartCardUserInteractionForSecurePINChange.Confirmation = []
}
extension TKSmartCardUserInteractionForSecurePINChange { public struct Confirmation: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let current = Confirmation(rawValue: 1 << 0)
  public static let new = Confirmation(rawValue: 1 << 1)
} }
open class TKSmartCardUserInteractionForSecurePINVerification: TKSmartCardUserInteractionForPINOperation, @unchecked Sendable {
}
open class TKSmartCardTokenDriver: TKTokenDriver, @unchecked Sendable {
}
public protocol TKSmartCardTokenDriverDelegate: NSObjectProtocol {
  func tokenDriver(_ a: TKSmartCardTokenDriver, createTokenFor: TKSmartCard, aid: Data?) throws -> TKSmartCardToken
}
extension TKSmartCardTokenDriverDelegate {
  public func tokenDriver(_ a: TKSmartCardTokenDriver, createTokenFor: TKSmartCard, aid: Data?) throws -> TKSmartCardToken { throw _unavailable() }
}
open class TKSmartCardToken: TKToken, @unchecked Sendable {
  open var aid: Data? = nil
  public convenience init(smartCard: TKSmartCard, aid: Data? = nil, instanceID: String, tokenDriver: TKSmartCardTokenDriver) { self.init(); self.aid = aid }
  public convenience init(smartCard: TKSmartCard, AID: Data? = nil, instanceID: String, tokenDriver: TKSmartCardTokenDriver) { self.init() }
}
open class TKTLVRecord: NSObject, @unchecked Sendable {
  open var tag: TKTLVTag = 0
  open var value: Data = Data()
  open var data: Data = Data()
  public convenience init?(from: Data) { self.init() }
  public convenience init?(fromData: Data) { self.init() }
  public static func sequenceOfRecords(from: Data) -> [TKTLVRecord]? { nil }
}
public typealias TKTLVTag = UInt64
open class TKBERTLVRecord: TKTLVRecord, @unchecked Sendable {
  public convenience init(tag: TKTLVTag, value: Data) { self.init() }
  public convenience init(tag: TKTLVTag, records: [TKTLVRecord]) { self.init() }
  public static func data(forTag: TKTLVTag) -> Data { Data() }
}
open class TKCompactTLVRecord: TKTLVRecord, @unchecked Sendable {
  public convenience init(tag: UInt8, value: Data) { self.init() }
}
open class TKSimpleTLVRecord: TKTLVRecord, @unchecked Sendable {
  public convenience init(tag: UInt8, value: Data) { self.init() }
}
open class TKSmartCardTokenSession: TKTokenSession, @unchecked Sendable {
  private var _smartCard: TKSmartCard?; open var smartCard: TKSmartCard { get { if let it = _smartCard { return it }; let it: TKSmartCard = TKSmartCard(); _smartCard = it; return it } set { _smartCard = newValue } }
  open func getSmartCard() throws -> TKSmartCard { throw _unavailable() }
}
open class TKTokenWatcher: NSObject, @unchecked Sendable {
  open var tokenIDs: [String] = []
  public convenience init(insertionHandler: @escaping (String) -> Void) { self.init() }
  open func addRemovalHandler(_ a: @escaping (String) -> Void, forTokenID: String) { a("") }
  open func setInsertionHandler(_ a: @escaping (String) -> Void) { a("") }
  open func tokenInfo(forTokenID: String) -> TKTokenWatcher.TokenInfo? { nil }
}
extension TKTokenWatcher { open class TokenInfo: NSObject, @unchecked Sendable {
  open var driverName: String? = nil
  open var slotName: String? = nil
  open var tokenID: String = ""
} }
open class TKTokenDriver: NSObject, @unchecked Sendable {
  public typealias ClassID = String
  open weak var delegate: (any TKTokenDriverDelegate)? = nil
}
public protocol TKTokenDriverDelegate: NSObjectProtocol {
  func tokenDriver(_ a: TKTokenDriver, terminateToken: TKToken)
  func tokenDriver(_ a: TKTokenDriver, tokenFor: TKToken.Configuration) throws -> TKToken
}
extension TKTokenDriverDelegate {
  public func tokenDriver(_ a: TKTokenDriver, terminateToken: TKToken) {  }
  public func tokenDriver(_ a: TKTokenDriver, tokenFor: TKToken.Configuration) throws -> TKToken { throw _unavailable() }
}
extension TKTokenDriver { open class Configuration: NSObject, @unchecked Sendable {
  private var _classID: TKTokenDriver.ClassID?; open var classID: TKTokenDriver.ClassID { get { _classID ?? _missing() } set { _classID = newValue } }
  open var tokenConfigurations: [TKToken.InstanceID : TKToken.Configuration] = [:]
  public static var driverConfigurations: [TKTokenDriver.ClassID : TKTokenDriver.Configuration] { [:] }
  open func addTokenConfiguration(for a: TKToken.InstanceID) -> TKToken.Configuration { TKToken.Configuration() }
  open func removeTokenConfiguration(for a: TKToken.InstanceID) {  }
} }
open class TKToken: NSObject, @unchecked Sendable {
  public typealias ObjectID = Any
  public typealias InstanceID = String
  open weak var delegate: (any TKTokenDelegate)? = nil
  private var _tokenDriver: TKTokenDriver?; open var tokenDriver: TKTokenDriver { get { if let it = _tokenDriver { return it }; let it: TKTokenDriver = TKTokenDriver(); _tokenDriver = it; return it } set { _tokenDriver = newValue } }
  open var keychainContents: TKTokenKeychainContents? = nil
  private var _configuration: TKToken.Configuration?; open var configuration: TKToken.Configuration { get { if let it = _configuration { return it }; let it: TKToken.Configuration = TKToken.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  public convenience init(tokenDriver: TKTokenDriver, instanceID: TKToken.InstanceID) { self.init(); self.tokenDriver = tokenDriver }
}
public protocol TKTokenDelegate: NSObjectProtocol {
  func createSession(_ a: TKToken) throws -> TKTokenSession
  func token(_ a: TKToken, terminateSession: TKTokenSession)
}
extension TKTokenDelegate {
  public func createSession(_ a: TKToken) throws -> TKTokenSession { throw _unavailable() }
  public func token(_ a: TKToken, terminateSession: TKTokenSession) {  }
}
open class TKTokenKeychainContents: NSObject, @unchecked Sendable {
  open var items: [TKTokenKeychainItem] = []
  open func fill(with: [TKTokenKeychainItem]) {  }
  open func key(forObjectID: TKToken.ObjectID) throws -> TKTokenKeychainKey { throw _unavailable() }
  open func certificate(forObjectID: TKToken.ObjectID) throws -> TKTokenKeychainCertificate { throw _unavailable() }
}
open class TKTokenKeychainItem: NSObject, @unchecked Sendable {
  private var _objectID: TKToken.ObjectID?; open var objectID: TKToken.ObjectID { get { _objectID ?? _missing() } set { _objectID = newValue } }
  open var label: String? = nil
  open var constraints: [NSNumber : Any]? = nil
  public convenience init(objectID: TKToken.ObjectID) { self.init(); self.objectID = objectID }
}
open class TKTokenKeychainCertificate: TKTokenKeychainItem, @unchecked Sendable {
  open var data: Data = Data()
  public convenience init?(certificate: SecCertificate, objectID: TKToken.ObjectID) { self.init() }
}
open class TKTokenKeychainKey: TKTokenKeychainItem, @unchecked Sendable {
  open var keyType: String = ""
  open var keySizeInBits: Int = 0
  open var applicationTag: Data? = nil
  open var publicKeyData: Data? = nil
  open var publicKeyHash: Data? = nil
  open var canDecrypt: Bool = false
  open var canSign: Bool = false
  open var canPerformKeyExchange: Bool = false
  open var isSuitableForLogin: Bool = false
  public convenience init?(certificate: SecCertificate? = nil, objectID: TKToken.ObjectID) { self.init() }
}
extension TKToken { open class Configuration: NSObject, @unchecked Sendable {
  private var _instanceID: TKToken.InstanceID?; open var instanceID: TKToken.InstanceID { get { _instanceID ?? _missing() } set { _instanceID = newValue } }
  open var configurationData: Data? = nil
  open var keychainItems: [TKTokenKeychainItem] = []
  open func certificate(for a: TKToken.ObjectID) throws -> TKTokenKeychainCertificate { throw _unavailable() }
  open func key(for a: TKToken.ObjectID) throws -> TKTokenKeychainKey { throw _unavailable() }
} }
open class TKTokenSession: NSObject, @unchecked Sendable {
  open weak var delegate: (any TKTokenSessionDelegate)? = nil
  private var _token: TKToken?; open var token: TKToken { get { if let it = _token { return it }; let it: TKToken = TKToken(); _token = it; return it } set { _token = newValue } }
  public convenience init(token: TKToken) { self.init(); self.token = token }
}
public protocol TKTokenSessionDelegate: NSObjectProtocol {
  func tokenSession(_ a: TKTokenSession, supports: TKTokenOperation, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) -> Bool
  func tokenSession(_ a: TKTokenSession, beginAuthFor: TKTokenOperation, constraint: Any) throws -> TKTokenAuthOperation
  func tokenSession(_ a: TKTokenSession, sign: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) throws -> Data
  func tokenSession(_ a: TKTokenSession, decrypt: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) throws -> Data
  func tokenSession(_ a: TKTokenSession, performKeyExchange: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm, parameters: TKTokenKeyExchangeParameters) throws -> Data
}
extension TKTokenSessionDelegate {
  public func tokenSession(_ a: TKTokenSession, supports: TKTokenOperation, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) -> Bool { false }
  public func tokenSession(_ a: TKTokenSession, beginAuthFor: TKTokenOperation, constraint: Any) throws -> TKTokenAuthOperation { throw _unavailable() }
  public func tokenSession(_ a: TKTokenSession, sign: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) throws -> Data { throw _unavailable() }
  public func tokenSession(_ a: TKTokenSession, decrypt: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm) throws -> Data { throw _unavailable() }
  public func tokenSession(_ a: TKTokenSession, performKeyExchange: Data, keyObjectID: TKToken.ObjectID, algorithm: TKTokenKeyAlgorithm, parameters: TKTokenKeyExchangeParameters) throws -> Data { throw _unavailable() }
}
public enum TKTokenOperation: Int, Sendable {
  case none
  case readData
  case signData
  case decryptData
  case performKeyExchange
}
open class TKTokenKeyAlgorithm: NSObject, @unchecked Sendable {
  open func isAlgorithm(_ a: SecKeyAlgorithm) -> Bool { false }
  open func supportsAlgorithm(_ a: SecKeyAlgorithm) -> Bool { false }
}
public typealias TKTokenOperationConstraint = Any
open class TKTokenAuthOperation: NSObject, @unchecked Sendable {
  open func finish() throws { throw _unavailable() }
}
open class TKTokenPasswordAuthOperation: TKTokenAuthOperation, @unchecked Sendable {
  open var password: String? = nil
}
open class TKTokenSmartCardPINAuthOperation: TKTokenAuthOperation, @unchecked Sendable {
  private var _pinFormat: TKSmartCardPINFormat?; open var pinFormat: TKSmartCardPINFormat { get { if let it = _pinFormat { return it }; let it: TKSmartCardPINFormat = TKSmartCardPINFormat(); _pinFormat = it; return it } set { _pinFormat = newValue } }
  open var apduTemplate: Data? = nil
  open var pinByteOffset: Int = 0
  open var smartCard: TKSmartCard? = nil
  open var pin: String? = nil
}
open class TKTokenKeyExchangeParameters: NSObject, @unchecked Sendable {
  open var requestedSize: Int = 0
  open var sharedInfo: Data? = nil
}
public struct TKError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CryptoTokenKit" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var notImplemented: TKError.Code { .notImplemented }
  public static var communicationError: TKError.Code { .communicationError }
  public static var corruptedData: TKError.Code { .corruptedData }
  public static var canceledByUser: TKError.Code { .canceledByUser }
  public static var authenticationFailed: TKError.Code { .authenticationFailed }
  public static var objectNotFound: TKError.Code { .objectNotFound }
  public static var tokenNotFound: TKError.Code { .tokenNotFound }
  public static var badParameter: TKError.Code { .badParameter }
  public static var authenticationNeeded: TKError.Code { .authenticationNeeded }
  public static var TKErrorAuthenticationFailed: TKError.Code { .TKErrorAuthenticationFailed }
  public static var TKErrorObjectNotFound: TKError.Code { .TKErrorObjectNotFound }
  public static var TKErrorTokenNotFound: TKError.Code { .TKErrorTokenNotFound }
  public static var invalidatedDeviceKey: TKError.Code { .invalidatedDeviceKey }
}
extension TKError { public enum Code: Int, Sendable {
  /// `catch TKError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? TKError)?.code == code }
  case notImplemented
  case communicationError
  case corruptedData
  case canceledByUser
  case authenticationFailed
  case objectNotFound
  case tokenNotFound
  case badParameter
  case authenticationNeeded
  case invalidatedDeviceKey
  public static var TKErrorAuthenticationFailed: TKError.Code { .notImplemented }
  public static var TKErrorObjectNotFound: TKError.Code { .notImplemented }
  public static var TKErrorTokenNotFound: TKError.Code { .notImplemented }
} }
open class TKSmartCardSlotNFCSession: NSObject, @unchecked Sendable {
  open var slotName: String? = nil
  open func end() {  }
  open func update(message: String) throws { throw _unavailable() }
}
open class TKSmartCardTokenRegistrationManager: NSObject, @unchecked Sendable {
  open var registeredSmartCardTokens: [String] = []
  public static let `default`: TKSmartCardTokenRegistrationManager = TKSmartCardTokenRegistrationManager()
  open func registerSmartCard(tokenID: String, promptMessage: String) throws { throw _unavailable() }
  open func unregisterSmartCard(tokenID: String) throws { throw _unavailable() }
}
public typealias TKTokenObjectID = Any
public let TKErrorDomain: String = "CryptoTokenKit"
