// The names of Apple's CoreNFC, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreNFC: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol NFCNDEFReaderSessionDelegate: NSObjectProtocol {
  func readerSessionDidBecomeActive(_ a: NFCNDEFReaderSession)
  func readerSession(_ a: NFCNDEFReaderSession, didDetectNDEFs: [NFCNDEFMessage])
  func readerSession(_ a: NFCNDEFReaderSession, didDetect: [any NFCNDEFTag])
  func readerSession(_ a: NFCNDEFReaderSession, didInvalidateWithError: any Error)
}
extension NFCNDEFReaderSessionDelegate {
  public func readerSessionDidBecomeActive(_ a: NFCNDEFReaderSession) {  }
  public func readerSession(_ a: NFCNDEFReaderSession, didDetectNDEFs: [NFCNDEFMessage]) {  }
  /// A delegate that wants messages gets them read.
  public func readerSession(_ a: NFCNDEFReaderSession, didDetect: [any NFCNDEFTag]) { a.read(didDetect) }
  public func readerSession(_ a: NFCNDEFReaderSession, didInvalidateWithError: any Error) {  }
}
extension NFCTagReaderSession { public struct PollingOption: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let iso14443 = PollingOption(rawValue: 1 << 0)
  public static let iso15693 = PollingOption(rawValue: 1 << 1)
  public static let iso18092 = PollingOption(rawValue: 1 << 2)
  public static let pace = PollingOption(rawValue: 1 << 3)
} }
public protocol NFCTagReaderSessionDelegate: NSObjectProtocol {
  func tagReaderSessionDidBecomeActive(_ a: NFCTagReaderSession)
  func tagReaderSession(_ a: NFCTagReaderSession, didDetect: [NFCTag])
  func tagReaderSession(_ a: NFCTagReaderSession, didInvalidateWithError: any Error)
}
extension NFCTagReaderSessionDelegate {
  public func tagReaderSessionDidBecomeActive(_ a: NFCTagReaderSession) {  }
  public func tagReaderSession(_ a: NFCTagReaderSession, didDetect: [NFCTag]) {  }
  public func tagReaderSession(_ a: NFCTagReaderSession, didInvalidateWithError: any Error) {  }
}
extension NFCTagReaderSession { public struct Configuration: @unchecked Sendable {
  public var feliCaSystemCodes: [String] = []
  public var iso7816SelectIdentifiers: [String] = []
  public var pollingOption: NFCTagReaderSession.PollingOption = []
  public init(pollingOption: NFCTagReaderSession.PollingOption, iso7816SelectIdentifiers: [String], feliCaSystemCodes: [String]) { self.pollingOption = pollingOption; self.iso7816SelectIdentifiers = iso7816SelectIdentifiers; self.feliCaSystemCodes = feliCaSystemCodes }
  init() {}
} }
open class NFCPaymentTagReaderSession: NFCTagReaderSession, @unchecked Sendable {
  public convenience init(delegate: any NFCTagReaderSessionDelegate, queue: DispatchQueue? = nil) { self.init() }
}
open class NFCVASReaderSession: NFCReaderSession, @unchecked Sendable {
  public convenience init(vasCommandConfigurations: [NFCVASCommandConfiguration], delegate: any NFCVASReaderSessionDelegate, queue: DispatchQueue? = nil) { self.init() }
  public convenience init(VASCommandConfigurations: [NFCVASCommandConfiguration], delegate: any NFCVASReaderSessionDelegate, queue: DispatchQueue? = nil) { self.init() }
}
open class NFCVASCommandConfiguration: NSObject, @unchecked Sendable {
  open var mode: NFCVASCommandConfiguration.Mode = .normal
  open var passTypeIdentifier: String = ""
  open var url: URL? = nil
  public convenience init(vasMode: NFCVASCommandConfiguration.Mode, passTypeIdentifier: String, url: URL? = nil) { self.init(); self.passTypeIdentifier = passTypeIdentifier; self.url = url }
  public convenience init(VASMode: NFCVASCommandConfiguration.Mode, passTypeIdentifier: String, url: URL? = nil) { self.init(); self.passTypeIdentifier = passTypeIdentifier; self.url = url }
}
// typealias VASMode
public protocol NFCVASReaderSessionDelegate: NSObjectProtocol {
  func readerSessionDidBecomeActive(_ a: NFCVASReaderSession)
  func readerSession(_ a: NFCVASReaderSession, didReceive: [NFCVASResponse])
  func readerSession(_ a: NFCVASReaderSession, didInvalidateWithError: any Error)
}
extension NFCVASReaderSessionDelegate {
  public func readerSessionDidBecomeActive(_ a: NFCVASReaderSession) {  }
  public func readerSession(_ a: NFCVASReaderSession, didReceive: [NFCVASResponse]) {  }
  public func readerSession(_ a: NFCVASReaderSession, didInvalidateWithError: any Error) {  }
}
open class NFCVASResponse: NSObject, @unchecked Sendable {
  open var status: NFCVASResponse.ErrorCode = .dataNotActivated
  open var vasData: Data = Data()
  open var mobileToken: Data = Data()
}
// typealias VASErrorCode
public protocol NFCReaderSessionProtocol: NSObjectProtocol {
  var isReady: Bool { get }
  func begin()
  func invalidate()
  func invalidate(errorMessage: String)
  var alertMessage: String { get }
}
extension NFCReaderSessionProtocol {
  public var isReady: Bool { false }
  public func begin() {  }
  public func invalidate() {  }
  public func invalidate(errorMessage: String) {  }
  public var alertMessage: String { "" }
}
public protocol NFCISO7816Tag: NFCNDEFTag {
  var initialSelectedAID: String { get }
  var identifier: Data { get }
  var historicalBytes: Data? { get }
  var applicationData: Data? { get }
  var proprietaryApplicationDataCoding: Bool { get }
  func sendCommand(apdu: NFCISO7816APDU, resultHandler: @escaping (Result<NFCISO7816ResponseAPDU, any Error>) -> Void)
  func sendCommand(apdu: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void)
  func sendCommand(apdu: NFCISO7816APDU) async throws -> NFCISO7816ResponseAPDU
  var supportsPACE: Bool { get }
}
extension NFCISO7816Tag {
  public var initialSelectedAID: String { "" }
  public var identifier: Data { Data() }
  public var historicalBytes: Data? { nil }
  public var applicationData: Data? { nil }
  public var proprietaryApplicationDataCoding: Bool { false }
  public func sendCommand(apdu: NFCISO7816APDU, resultHandler: @escaping (Result<NFCISO7816ResponseAPDU, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func sendCommand(apdu: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void) { completionHandler(Data(), 0, 0, _unavailable()) }
  public func sendCommand(apdu: NFCISO7816APDU) async throws -> NFCISO7816ResponseAPDU { throw _unavailable() }
  public var supportsPACE: Bool { false }
}
open class NFCISO7816APDU: NSObject, @unchecked Sendable {
  open var instructionClass: UInt8 = 0
  open var instructionCode: UInt8 = 0
  open var p1Parameter: UInt8 = 0
  open var p2Parameter: UInt8 = 0
  open var data: Data? = nil
  open var expectedResponseLength: Int = 0
  public convenience init(instructionClass: UInt8, instructionCode: UInt8, p1Parameter: UInt8, p2Parameter: UInt8, data: Data, expectedResponseLength: Int) { self.init(); self.instructionClass = instructionClass; self.instructionCode = instructionCode; self.p1Parameter = p1Parameter; self.p2Parameter = p2Parameter; self.data = data; self.expectedResponseLength = expectedResponseLength }
  public convenience init?(data: Data) { self.init(); self.data = data }
}
public struct NFCISO7816ResponseAPDU: @unchecked Sendable {
  public var payload: Data? = nil
  public var statusWord1: UInt8 = 0
  public var statusWord2: UInt8 = 0
  init() {}
}
public protocol NFCISO15693Tag: NFCNDEFTag {
  var icManufacturerCode: Int { get }
  var icSerialNumber: Data { get }
  var identifier: Data { get }
  func getSystemInfo(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping (Int, Int, Int, Int, Int, (any Error)?) -> Void)
  func readSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func writeSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, dataBlock: Data, completionHandler: @escaping ((any Error)?) -> Void)
  func lockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, completionHandler: @escaping ((any Error)?) -> Void)
  func readMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([Data], (any Error)?) -> Void)
  func writeMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data], completionHandler: @escaping ((any Error)?) -> Void)
  func getMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([NSNumber], (any Error)?) -> Void)
  func writeAFI(requestFlags: NFCISO15693RequestFlag, afi: UInt8, completionHandler: @escaping ((any Error)?) -> Void)
  func lockAFI(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void)
  func writeDSFID(requestFlags: NFCISO15693RequestFlag, dsfid: UInt8, completionHandler: @escaping ((any Error)?) -> Void)
  func lockDFSID(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void)
  func resetToReady(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void)
  func select(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void)
  func stayQuiet(completionHandler: @escaping ((any Error)?) -> Void)
  func customCommand(requestFlags: NFCISO15693RequestFlag, customCommandCode: Int, customRequestParameters: Data, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func extendedReadSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func extendedWriteSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, dataBlock: Data, completionHandler: @escaping ((any Error)?) -> Void)
  func extendedLockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, completionHandler: @escaping ((any Error)?) -> Void)
  func extendedReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([Data], (any Error)?) -> Void)
  func authenticate(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data) async throws -> (NFCISO15693ResponseFlag, Data)
  func authenticate(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void)
  func challenge(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data) async throws
  func challenge(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data, completionHandler: @escaping ((any Error)?) -> Void)
  func customCommand(requestFlags: NFCISO15693RequestFlag, customCommandCode: Int, customRequestParameters: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void)
  func extendedFastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data]
  func extendedFastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void)
  func extendedGetMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> NFCISO15693MultipleBlockSecurityStatus
  func extendedGetMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<NFCISO15693MultipleBlockSecurityStatus, any Error>) -> Void)
  func extendedReadSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, resultHandler: @escaping (Result<Data, any Error>) -> Void)
  func extendedWriteMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data]) async throws
  func extendedWriteMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data], completionHandler: @escaping ((any Error)?) -> Void)
  func fastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data]
  func fastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void)
  func getSystemInfo(requestFlags: NFCISO15693RequestFlag, resultHandler: @escaping (Result<NFCISO15693SystemInfo, any Error>) -> Void)
  func keyUpdate(requestFlags: NFCISO15693RequestFlag, keyIdentifier: Int, message: Data) async throws -> (NFCISO15693ResponseFlag, Data)
  func keyUpdate(requestFlags: NFCISO15693RequestFlag, keyIdentifier: Int, message: Data, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void)
  func lockDSFID(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void)
  func readBuffer(requestFlags: NFCISO15693RequestFlag) async throws -> (NFCISO15693ResponseFlag, Data)
  func readBuffer(requestFlags: NFCISO15693RequestFlag, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void)
  func readMultipleBlock(readConfiguration: NFCISO15693ReadMultipleBlocksConfiguration, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func readMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void)
  func readSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, resultHandler: @escaping (Result<Data, any Error>) -> Void)
  func sendCustomCommand(commandConfiguration: NFCISO15693CustomCommandConfiguration, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func sendRequest(requestFlags: Int, commandCode: Int, data: Data?) async throws -> (NFCISO15693ResponseFlag, Data?)
  func sendRequest(requestFlags: Int, commandCode: Int, data: Data?, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data?), any Error>) -> Void)
  func systemInfo(requestFlags: NFCISO15693RequestFlag) async throws -> NFCISO15693SystemInfo
}
extension NFCISO15693Tag {
  public var icManufacturerCode: Int { 0 }
  public var icSerialNumber: Data { Data() }
  public var identifier: Data { Data() }
  public func getSystemInfo(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping (Int, Int, Int, Int, Int, (any Error)?) -> Void) { completionHandler(0, 0, 0, 0, 0, _unavailable()) }
  public func readSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func writeSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, dataBlock: Data, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func lockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func readMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([Data], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  public func writeMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func getMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([NSNumber], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  public func writeAFI(requestFlags: NFCISO15693RequestFlag, afi: UInt8, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func lockAFI(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func writeDSFID(requestFlags: NFCISO15693RequestFlag, dsfid: UInt8, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func lockDFSID(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func resetToReady(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func select(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func stayQuiet(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func customCommand(requestFlags: NFCISO15693RequestFlag, customCommandCode: Int, customRequestParameters: Data, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func extendedReadSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func extendedWriteSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, dataBlock: Data, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func extendedLockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func extendedReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, completionHandler: @escaping ([Data], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  public func authenticate(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data) async throws -> (NFCISO15693ResponseFlag, Data) { throw _unavailable() }
  public func authenticate(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func challenge(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data) async throws { throw _unavailable() }
  public func challenge(requestFlags: NFCISO15693RequestFlag, cryptoSuiteIdentifier: Int, message: Data, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func customCommand(requestFlags: NFCISO15693RequestFlag, customCommandCode: Int, customRequestParameters: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func extendedFastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data] { throw _unavailable() }
  public func extendedFastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func extendedGetMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> NFCISO15693MultipleBlockSecurityStatus { throw _unavailable() }
  public func extendedGetMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<NFCISO15693MultipleBlockSecurityStatus, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func extendedReadSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, resultHandler: @escaping (Result<Data, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func extendedWriteMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data]) async throws { throw _unavailable() }
  public func extendedWriteMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func fastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data] { throw _unavailable() }
  public func fastReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func getSystemInfo(requestFlags: NFCISO15693RequestFlag, resultHandler: @escaping (Result<NFCISO15693SystemInfo, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func keyUpdate(requestFlags: NFCISO15693RequestFlag, keyIdentifier: Int, message: Data) async throws -> (NFCISO15693ResponseFlag, Data) { throw _unavailable() }
  public func keyUpdate(requestFlags: NFCISO15693RequestFlag, keyIdentifier: Int, message: Data, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func lockDSFID(requestFlags: NFCISO15693RequestFlag, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func readBuffer(requestFlags: NFCISO15693RequestFlag) async throws -> (NFCISO15693ResponseFlag, Data) { throw _unavailable() }
  public func readBuffer(requestFlags: NFCISO15693RequestFlag, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data), any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func readMultipleBlock(readConfiguration: NFCISO15693ReadMultipleBlocksConfiguration, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func readMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, resultHandler: @escaping (Result<[Data], any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func readSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, resultHandler: @escaping (Result<Data, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func sendCustomCommand(commandConfiguration: NFCISO15693CustomCommandConfiguration, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func sendRequest(requestFlags: Int, commandCode: Int, data: Data?) async throws -> (NFCISO15693ResponseFlag, Data?) { throw _unavailable() }
  public func sendRequest(requestFlags: Int, commandCode: Int, data: Data?, resultHandler: @escaping (Result<(NFCISO15693ResponseFlag, Data?), any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func systemInfo(requestFlags: NFCISO15693RequestFlag) async throws -> NFCISO15693SystemInfo { throw _unavailable() }
}
public typealias RequestFlag = NFCISO15693RequestFlag
public protocol NFCFeliCaTag: NFCNDEFTag {
  var currentSystemCode: Data { get }
  var currentIDm: Data { get }
  func polling(systemCode: Data, requestCode: NFCFeliCaPollingRequestCode, timeSlot: NFCFeliCaPollingTimeSlot, completionHandler: @escaping (Data, Data, (any Error)?) -> Void)
  func requestService(nodeCodeList: [Data], completionHandler: @escaping ([Data], (any Error)?) -> Void)
  func requestServiceV2(nodeCodeList: [Data], completionHandler: @escaping (Int, Int, NFCFeliCaEncryptionId, [Data], [Data], (any Error)?) -> Void)
  func requestResponse(completionHandler: @escaping (Int, (any Error)?) -> Void)
  func requestSpecificationVersion(completionHandler: @escaping (Int, Int, Data, Data, (any Error)?) -> Void)
  func requestSystemCode(completionHandler: @escaping ([Data], (any Error)?) -> Void)
  func resetMode(completionHandler: @escaping (Int, Int, (any Error)?) -> Void)
  func readWithoutEncryption(serviceCodeList: [Data], blockList: [Data], completionHandler: @escaping (Int, Int, [Data], (any Error)?) -> Void)
  func writeWithoutEncryption(serviceCodeList: [Data], blockList: [Data], blockData: [Data], completionHandler: @escaping (Int, Int, (any Error)?) -> Void)
  func sendFeliCaCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func polling(systemCode: Data, requestCode: NFCFeliCaPollingRequestCode, timeSlot: NFCFeliCaPollingTimeSlot, resultHandler: @escaping (Result<NFCFeliCaPollingResponse, any Error>) -> Void)
  func readWithoutEncryption(serviceCodeList: [Data], blockList: [Data], resultHandler: @escaping (Result<(NFCFeliCaStatusFlag, [Data]), any Error>) -> Void)
  func requestResponse(resultHandler: @escaping (Result<Int, any Error>) -> Void)
  func requestService(nodeCodeList: [Data], resultHandler: @escaping (Result<[Data], any Error>) -> Void)
  func requestServiceV2(nodeCodeList: [Data], resultHandler: @escaping (Result<NFCFeliCaRequsetServiceV2Response, any Error>) -> Void)
  func requestSpecificationVersion(resultHandler: @escaping (Result<NFCFeliCaRequestSpecificationVersionResponse, any Error>) -> Void)
  func requestSystemCode(resultHandler: @escaping (Result<[Data], any Error>) -> Void)
  func resetMode(resultHandler: @escaping (Result<NFCFeliCaStatusFlag, any Error>) -> Void)
  func sendFeliCaCommand(commandPacket: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void)
  func writeWithoutEncryption(serviceCodeList: [Data], blockList: [Data], blockData: [Data], resultHandler: @escaping (Result<NFCFeliCaStatusFlag, any Error>) -> Void)
}
extension NFCFeliCaTag {
  public var currentSystemCode: Data { Data() }
  public var currentIDm: Data { Data() }
  public func polling(systemCode: Data, requestCode: NFCFeliCaPollingRequestCode, timeSlot: NFCFeliCaPollingTimeSlot, completionHandler: @escaping (Data, Data, (any Error)?) -> Void) { completionHandler(Data(), Data(), _unavailable()) }
  public func requestService(nodeCodeList: [Data], completionHandler: @escaping ([Data], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  public func requestServiceV2(nodeCodeList: [Data], completionHandler: @escaping (Int, Int, NFCFeliCaEncryptionId, [Data], [Data], (any Error)?) -> Void) { completionHandler(0, 0, .AES, [], [], _unavailable()) }
  public func requestResponse(completionHandler: @escaping (Int, (any Error)?) -> Void) { completionHandler(0, _unavailable()) }
  public func requestSpecificationVersion(completionHandler: @escaping (Int, Int, Data, Data, (any Error)?) -> Void) { completionHandler(0, 0, Data(), Data(), _unavailable()) }
  public func requestSystemCode(completionHandler: @escaping ([Data], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  public func resetMode(completionHandler: @escaping (Int, Int, (any Error)?) -> Void) { completionHandler(0, 0, _unavailable()) }
  public func readWithoutEncryption(serviceCodeList: [Data], blockList: [Data], completionHandler: @escaping (Int, Int, [Data], (any Error)?) -> Void) { completionHandler(0, 0, [], _unavailable()) }
  public func writeWithoutEncryption(serviceCodeList: [Data], blockList: [Data], blockData: [Data], completionHandler: @escaping (Int, Int, (any Error)?) -> Void) { completionHandler(0, 0, _unavailable()) }
  public func sendFeliCaCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func polling(systemCode: Data, requestCode: NFCFeliCaPollingRequestCode, timeSlot: NFCFeliCaPollingTimeSlot, resultHandler: @escaping (Result<NFCFeliCaPollingResponse, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func readWithoutEncryption(serviceCodeList: [Data], blockList: [Data], resultHandler: @escaping (Result<(NFCFeliCaStatusFlag, [Data]), any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func requestResponse(resultHandler: @escaping (Result<Int, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func requestService(nodeCodeList: [Data], resultHandler: @escaping (Result<[Data], any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func requestServiceV2(nodeCodeList: [Data], resultHandler: @escaping (Result<NFCFeliCaRequsetServiceV2Response, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func requestSpecificationVersion(resultHandler: @escaping (Result<NFCFeliCaRequestSpecificationVersionResponse, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func requestSystemCode(resultHandler: @escaping (Result<[Data], any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func resetMode(resultHandler: @escaping (Result<NFCFeliCaStatusFlag, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func sendFeliCaCommand(commandPacket: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func writeWithoutEncryption(serviceCodeList: [Data], blockList: [Data], blockData: [Data], resultHandler: @escaping (Result<NFCFeliCaStatusFlag, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
}
public typealias PollingRequestCode = NFCFeliCaPollingRequestCode
public typealias PollingTimeSlot = NFCFeliCaPollingTimeSlot
public typealias EncryptionId = NFCFeliCaEncryptionId
public protocol NFCMiFareTag: NFCNDEFTag {
  var mifareFamily: NFCMiFareFamily { get }
  var identifier: Data { get }
  var historicalBytes: Data? { get }
  func sendMiFareCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void)
  func sendMiFareISO7816Command(_ a: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void)
  func sendMiFareISO7816Command(_ a: NFCISO7816APDU) async throws -> NFCISO7816ResponseAPDU
  func sendMiFareCommand(commandPacket: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void)
  func sendMiFareISO7816Command(_ a: NFCISO7816APDU, resultHandler: @escaping (Result<NFCISO7816ResponseAPDU, any Error>) -> Void)
}
extension NFCMiFareTag {
  public var mifareFamily: NFCMiFareFamily { .unknown }
  public var identifier: Data { Data() }
  public var historicalBytes: Data? { nil }
  public func sendMiFareCommand(commandPacket: Data, completionHandler: @escaping (Data, (any Error)?) -> Void) { completionHandler(Data(), _unavailable()) }
  public func sendMiFareISO7816Command(_ a: NFCISO7816APDU, completionHandler: @escaping (Data, UInt8, UInt8, (any Error)?) -> Void) { completionHandler(Data(), 0, 0, _unavailable()) }
  public func sendMiFareISO7816Command(_ a: NFCISO7816APDU) async throws -> NFCISO7816ResponseAPDU { throw _unavailable() }
  public func sendMiFareCommand(commandPacket: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
  public func sendMiFareISO7816Command(_ a: NFCISO7816APDU, resultHandler: @escaping (Result<NFCISO7816ResponseAPDU, any Error>) -> Void) { resultHandler(.failure(_unavailable())) }
}
public enum NFCMiFareFamily: UInt, Sendable {
  case unknown = 1, ultralight, plus, desfire
}
public protocol NFCNDEFTag: NSObjectProtocol {
  var isAvailable: Bool { get }
  func queryNDEFStatus(completionHandler: @escaping (NFCNDEFStatus, Int, (any Error)?) -> Void)
  func readNDEF(completionHandler: @escaping (NFCNDEFMessage?, (any Error)?) -> Void)
  func writeNDEF(_ a: NFCNDEFMessage, completionHandler: @escaping ((any Error)?) -> Void)
  func writeLock(completionHandler: @escaping ((any Error)?) -> Void)
}
extension NFCNDEFTag {
  public var isAvailable: Bool { false }
  public func queryNDEFStatus(completionHandler: @escaping (NFCNDEFStatus, Int, (any Error)?) -> Void) { completionHandler(.notSupported, 0, _unavailable()) }
  public func readNDEF(completionHandler: @escaping (NFCNDEFMessage?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public func writeNDEF(_ a: NFCNDEFMessage, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func writeLock(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
}
public enum NFCNDEFStatus: UInt, Sendable {
  case notSupported = 1, readWrite, readOnly
}
open class NFCTagCommandConfiguration: NSObject, @unchecked Sendable {
  open var maximumRetries: Int = 0
  open var retryInterval: TimeInterval = 0
}
public enum NFCTypeNameFormat: UInt8, Sendable {
  case empty, nfcWellKnown, media, absoluteURI, nfcExternal, unknown, unchanged
}
open class CardSession: @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var isEligible: Bool { get async { false } }
  public init() async throws { throw Error.systemNotAvailable }
  open var isEmulationInProgress: Bool = false
  private var _eventStream: CardSession.EventStream?; open var eventStream: CardSession.EventStream { get { if let it = _eventStream { return it }; let it: CardSession.EventStream = CardSession.EventStream(); _eventStream = it; return it } set { _eventStream = newValue } }
  open var alertMessage: String = ""
  open func startEmulation() async throws { throw _unavailable() }
  open func stopEmulation(status: CardSession.EmulationUIStatus) async {  }
  open func invalidate() {  }
}
extension CardSession { public enum Error: Swift.Error, Sendable {
  case invalidated
  case userInvalidated
  case maxSessionDurationReached
  case transmissionError
  case systemNotAvailable
  case accessNotAccepted
  case systemEligibilityFailed
  case emulationStopped
  case radioDisabled
} }
extension CardSession { public enum EmulationUIStatus: Sendable {
  case success
  case failure
} }
/// Ends at once, because no reader can come near.
extension CardSession { public final class EventStream: AsyncSequence, @unchecked Sendable {
  public typealias Element = CardSession.Event
  public func makeAsyncIterator() -> Iterator { Iterator() }
} }
extension CardSession.EventStream { public final class Iterator: AsyncIteratorProtocol {
  public func next() async -> CardSession.Event? { nil }
} }
extension CardSession { public enum Event: Sendable {
  case sessionStarted
  case readerDetected
  case received(CardSession.APDU)
  case readerDeselected
  case sessionInvalidated(reason: CardSession.Error)
} }
extension CardSession { open class APDU: NSObject, @unchecked Sendable {
  open var payload: Data = Data()
  open func respond(response: Data) async throws { throw _unavailable() }
} }
open class NFCPresentmentIntentAssertion: NSObject, @unchecked Sendable {
  open var isValid: Bool = false
  public static func acquire() async throws -> NFCPresentmentIntentAssertion { throw _unavailable() }
}
extension NFCPresentmentIntentAssertion { public enum Error: Swift.Error, Sendable {
  case systemEligibilityFailed
  case systemNotAvailable
} }
public protocol NFCWindowSceneDelegate: NSObjectProtocol {
  func windowScene(_ a: UIWindowScene, didReceiveNFCWindowSceneEvent: NFCWindowSceneEvent)
}
extension NFCWindowSceneDelegate {
  public func windowScene(_ a: UIWindowScene, didReceiveNFCWindowSceneEvent: NFCWindowSceneEvent) {  }
}
public enum NFCWindowSceneEvent: Sendable, Codable {
  case readerDetected
  case presentation
}
extension NFCReaderError { public enum Code: Int, Sendable {
  /// `catch NFCReaderError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? NFCReaderError)?.code == code }
  case readerSessionInvalidationErrorFirstNDEFTagRead = 204
  case readerSessionInvalidationErrorSessionTerminatedUnexpectedly = 202
  case readerSessionInvalidationErrorSessionTimeout = 201
  case readerSessionInvalidationErrorSystemIsBusy = 203
  case readerSessionInvalidationErrorUserCanceled = 200
  case ndefReaderSessionErrorTagNotWritable = 400
  case ndefReaderSessionErrorTagSizeTooSmall = 402
  case ndefReaderSessionErrorTagUpdateFailure = 401
  case ndefReaderSessionErrorZeroLengthMessage = 403
  case readerTransceiveErrorRetryExceeded = 101
  case readerTransceiveErrorTagConnectionLost = 100
  case readerTransceiveErrorTagNotConnected = 104
  case readerTransceiveErrorTagResponseError = 102
  case readerTransceiveErrorSessionInvalidated = 103
  case readerTransceiveErrorPacketTooLong = 105
  case tagCommandConfigurationErrorInvalidParameters = 300
  case readerErrorUnsupportedFeature = 1
  case readerErrorInvalidParameter = 3
  case readerErrorInvalidParameterLength = 4
  case readerErrorParameterOutOfBound = 5
  case readerErrorRadioDisabled = 6
  case readerErrorSecurityViolation = 2
  case paymentTagReaderSessionErrorLocationAuthorizationDenied = 500
  case paymentTagReaderSessionErrorLocationServiceRestricted = 501
  case paymentTagReaderSessionErrorOnDeviceLocationUnavailable = 502
  case readerErrorAccessNotAccepted = 7
  case readerErrorIneligible = 8
} }
public struct NFCReaderError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NFCReaderErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var readerSessionInvalidationErrorFirstNDEFTagRead: NFCReaderError.Code { .readerSessionInvalidationErrorFirstNDEFTagRead }
  public static var readerSessionInvalidationErrorSessionTerminatedUnexpectedly: NFCReaderError.Code { .readerSessionInvalidationErrorSessionTerminatedUnexpectedly }
  public static var readerSessionInvalidationErrorSessionTimeout: NFCReaderError.Code { .readerSessionInvalidationErrorSessionTimeout }
  public static var readerSessionInvalidationErrorSystemIsBusy: NFCReaderError.Code { .readerSessionInvalidationErrorSystemIsBusy }
  public static var readerSessionInvalidationErrorUserCanceled: NFCReaderError.Code { .readerSessionInvalidationErrorUserCanceled }
  public static var ndefReaderSessionErrorTagNotWritable: NFCReaderError.Code { .ndefReaderSessionErrorTagNotWritable }
  public static var ndefReaderSessionErrorTagSizeTooSmall: NFCReaderError.Code { .ndefReaderSessionErrorTagSizeTooSmall }
  public static var ndefReaderSessionErrorTagUpdateFailure: NFCReaderError.Code { .ndefReaderSessionErrorTagUpdateFailure }
  public static var ndefReaderSessionErrorZeroLengthMessage: NFCReaderError.Code { .ndefReaderSessionErrorZeroLengthMessage }
  public static var readerTransceiveErrorRetryExceeded: NFCReaderError.Code { .readerTransceiveErrorRetryExceeded }
  public static var readerTransceiveErrorTagConnectionLost: NFCReaderError.Code { .readerTransceiveErrorTagConnectionLost }
  public static var readerTransceiveErrorTagNotConnected: NFCReaderError.Code { .readerTransceiveErrorTagNotConnected }
  public static var readerTransceiveErrorTagResponseError: NFCReaderError.Code { .readerTransceiveErrorTagResponseError }
  public static var readerTransceiveErrorSessionInvalidated: NFCReaderError.Code { .readerTransceiveErrorSessionInvalidated }
  public static var readerTransceiveErrorPacketTooLong: NFCReaderError.Code { .readerTransceiveErrorPacketTooLong }
  public static var tagCommandConfigurationErrorInvalidParameters: NFCReaderError.Code { .tagCommandConfigurationErrorInvalidParameters }
  public static var readerErrorUnsupportedFeature: NFCReaderError.Code { .readerErrorUnsupportedFeature }
  public static var readerErrorInvalidParameter: NFCReaderError.Code { .readerErrorInvalidParameter }
  public static var readerErrorInvalidParameterLength: NFCReaderError.Code { .readerErrorInvalidParameterLength }
  public static var readerErrorParameterOutOfBound: NFCReaderError.Code { .readerErrorParameterOutOfBound }
  public static var readerErrorRadioDisabled: NFCReaderError.Code { .readerErrorRadioDisabled }
  public static var readerErrorSecurityViolation: NFCReaderError.Code { .readerErrorSecurityViolation }
  public static var paymentTagReaderSessionErrorLocationAuthorizationDenied: NFCReaderError.Code { .paymentTagReaderSessionErrorLocationAuthorizationDenied }
  public static var paymentTagReaderSessionErrorLocationServiceRestricted: NFCReaderError.Code { .paymentTagReaderSessionErrorLocationServiceRestricted }
  public static var paymentTagReaderSessionErrorOnDeviceLocationUnavailable: NFCReaderError.Code { .paymentTagReaderSessionErrorOnDeviceLocationUnavailable }
  public static var readerErrorAccessNotAccepted: NFCReaderError.Code { .readerErrorAccessNotAccepted }
  public static var readerErrorIneligible: NFCReaderError.Code { .readerErrorIneligible }
}
public enum NFCFeliCaEncryptionId: Int, Sendable {
  case AES = 79
  case AES_DES = 65
  public static var aes: NFCFeliCaEncryptionId { .AES }
  public static var aes_des: NFCFeliCaEncryptionId { .AES }
}
public enum NFCFeliCaPollingRequestCode: Int, Sendable {
  case communicationPerformance = 2
  case noRequest = 0
  case systemCode = 1
  public static var PollingRequestCodeNoRequest: NFCFeliCaPollingRequestCode { .communicationPerformance }
  public static var PollingRequestCodeSystemCode: NFCFeliCaPollingRequestCode { .communicationPerformance }
  public static var PollingRequestCodeCommunicationPerformance: NFCFeliCaPollingRequestCode { .communicationPerformance }
}
public enum NFCFeliCaPollingTimeSlot: Int, Sendable {
  case max1 = 0
  case max16 = 15
  case max2 = 1
  case max4 = 3
  case max8 = 7
  public static var PollingTimeSlotMax1: NFCFeliCaPollingTimeSlot { .max1 }
  public static var PollingTimeSlotMax2: NFCFeliCaPollingTimeSlot { .max1 }
  public static var PollingTimeSlotMax4: NFCFeliCaPollingTimeSlot { .max1 }
  public static var PollingTimeSlotMax8: NFCFeliCaPollingTimeSlot { .max1 }
  public static var PollingTimeSlotMax16: NFCFeliCaPollingTimeSlot { .max1 }
}
public struct NFCISO15693RequestFlag: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let RequestFlagDualSubCarriers = NFCISO15693RequestFlag(rawValue: 1 << 0)
  public static let RequestFlagHighDataRate = NFCISO15693RequestFlag(rawValue: 1 << 1)
  public static let RequestFlagProtocolExtension = NFCISO15693RequestFlag(rawValue: 8)
  public static let RequestFlagSelect = NFCISO15693RequestFlag(rawValue: 16)
  public static let RequestFlagAddress = NFCISO15693RequestFlag(rawValue: 32)
  public static let RequestFlagOption = NFCISO15693RequestFlag(rawValue: 64)
  public static let address = NFCISO15693RequestFlag(rawValue: 32)
  public static let commandSpecificBit8 = NFCISO15693RequestFlag(rawValue: 1 << 7)
  public static let dualSubCarriers = NFCISO15693RequestFlag(rawValue: 1)
  public static let highDataRate = NFCISO15693RequestFlag(rawValue: 2)
  public static let option = NFCISO15693RequestFlag(rawValue: 64)
  public static let protocolExtension = NFCISO15693RequestFlag(rawValue: 8)
  public static let select = NFCISO15693RequestFlag(rawValue: 16)
}
public struct NFCISO15693ResponseFlag: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let blockSecurityStatusBit5 = NFCISO15693ResponseFlag(rawValue: 16)
  public static let blockSecurityStatusBit6 = NFCISO15693ResponseFlag(rawValue: 32)
  public static let error = NFCISO15693ResponseFlag(rawValue: 1)
  public static let finalResponse = NFCISO15693ResponseFlag(rawValue: 4)
  public static let protocolExtension = NFCISO15693ResponseFlag(rawValue: 8)
  public static let responseBufferValid = NFCISO15693ResponseFlag(rawValue: 2)
  public static let waitTimeExtension = NFCISO15693ResponseFlag(rawValue: 1 << 6)
}
extension NFCVASResponse { public enum ErrorCode: Int, Sendable {
  case dataNotActivated
  case dataNotFound
  case incorrectData
  case success
  case unsupportedApplicationVersion
  case userIntervention
  case wrongLCField
  case wrongParameters
  public static var VASErrorCodeSuccess: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeUserIntervention: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeDataNotActivated: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeDataNotFound: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeIncorrectData: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeUnsupportedApplicationVersion: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeWrongLCField: NFCVASResponse.ErrorCode { .dataNotActivated }
  public static var VASErrorCodeWrongParameters: NFCVASResponse.ErrorCode { .dataNotActivated }
} }
extension NFCVASCommandConfiguration { public enum Mode: Int, Sendable {
  case normal
  case urlOnly
  public static var VASModeNormal: NFCVASCommandConfiguration.Mode { .normal }
  public static var VASModeURLOnly: NFCVASCommandConfiguration.Mode { .normal }
} }
open class NFCISO15693CustomCommandConfiguration: NFCTagCommandConfiguration, @unchecked Sendable {
  open var customCommandCode: Int = 0
  open var manufacturerCode: Int = 0
  open var requestParameters: Data = Data()
  public convenience init(manufacturerCode: Int, customCommandCode: Int, requestParameters: Data? = nil) { self.init(); self.manufacturerCode = manufacturerCode; self.customCommandCode = customCommandCode; if let requestParameters { self.requestParameters = requestParameters } }
  public convenience init(manufacturerCode: Int, customCommandCode: Int, requestParameters: Data? = nil, maximumRetries: Int, retryInterval: TimeInterval) { self.init(); self.manufacturerCode = manufacturerCode; self.customCommandCode = customCommandCode; if let requestParameters { self.requestParameters = requestParameters } }
}
open class NFCISO15693ReadMultipleBlocksConfiguration: NFCTagCommandConfiguration, @unchecked Sendable {
  open var chunkSize: Int = 0
  open var range: NSRange = NSRange()
  public convenience init(range: NSRange, chunkSize: Int) { self.init(); self.range = range; self.chunkSize = chunkSize }
  public convenience init(range: NSRange, chunkSize: Int, maximumRetries: Int, retryInterval: TimeInterval) { self.init(); self.range = range; self.chunkSize = chunkSize }
}
public struct NFCFeliCaPollingResponse: @unchecked Sendable {
  public var manufactureParameter: Data = Data()
  public var requestData: Data? = nil
  init() {}
}
public struct NFCFeliCaRequestSpecificationVersionResponse: @unchecked Sendable {
  public var basicVersion: Data? = nil
  public var optionVersion: Data? = nil
  public var statusFlag1: Int = 0
  public var statusFlag2: Int = 0
  init() {}
}
public struct NFCFeliCaRequsetServiceV2Response: @unchecked Sendable {
  public var encryptionIdentifier: NFCFeliCaEncryptionId = .AES
  public var nodeKeyVersionListAES: [Data]? = nil
  public var nodeKeyVersionListDES: [Data]? = nil
  public var statusFlag1: Int = 0
  public var statusFlag2: Int = 0
  init() {}
}
public struct NFCFeliCaStatusFlag: @unchecked Sendable {
  public var statusFlag1: Int = 0
  public var statusFlag2: Int = 0
  init() {}
}
public struct NFCISO15693MultipleBlockSecurityStatus: @unchecked Sendable {
  public var blockSecurityStatus: [Int] = []
  init() {}
}
public struct NFCISO15693SystemInfo: @unchecked Sendable {
  public var applicationFamilyIdentifier: Int = 0
  public var blockSize: Int = 0
  public var dataStorageFormatIdentifier: Int = 0
  public var icReference: Int = 0
  public var totalBlocks: Int = 0
  public var uniqueIdentifier: Data = Data()
  init() {}
}
public let NFCISO15693TagResponseErrorKey: String = "ISO15693TagResponseErrorCode"
public let NFCErrorDomain: String = "NFCError"
public let NFCTagResponseUnexpectedLengthErrorKey: String = "TagResponseInvalidLength"

// The same with async, which Swift makes of each completion handler at Apple
extension NFCISO15693Tag {
  public func getSystemInfo(requestFlags: NFCISO15693RequestFlag) async throws -> (Int, Int, Int, Int, Int) {
    try await withCheckedThrowingContinuation { done in getSystemInfo(requestFlags: requestFlags, completionHandler: { v0, v1, v2, v3, v4, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1, v2, v3, v4)) } }) }
  }
  public func readSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8) async throws -> Data {
    try await withCheckedThrowingContinuation { done in readSingleBlock(requestFlags: requestFlags, blockNumber: blockNumber, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func writeSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8, dataBlock: Data) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeSingleBlock(requestFlags: requestFlags, blockNumber: blockNumber, dataBlock: dataBlock, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func lockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: UInt8) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in lockBlock(requestFlags: requestFlags, blockNumber: blockNumber, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func readMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data] {
    try await withCheckedThrowingContinuation { done in readMultipleBlocks(requestFlags: requestFlags, blockRange: blockRange, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func writeMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange, dataBlocks: [Data]) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeMultipleBlocks(requestFlags: requestFlags, blockRange: blockRange, dataBlocks: dataBlocks, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func getMultipleBlockSecurityStatus(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [NSNumber] {
    try await withCheckedThrowingContinuation { done in getMultipleBlockSecurityStatus(requestFlags: requestFlags, blockRange: blockRange, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func writeAFI(requestFlags: NFCISO15693RequestFlag, afi: UInt8) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeAFI(requestFlags: requestFlags, afi: afi, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func lockAFI(requestFlags: NFCISO15693RequestFlag) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in lockAFI(requestFlags: requestFlags, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func writeDSFID(requestFlags: NFCISO15693RequestFlag, dsfid: UInt8) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeDSFID(requestFlags: requestFlags, dsfid: dsfid, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func lockDFSID(requestFlags: NFCISO15693RequestFlag) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in lockDFSID(requestFlags: requestFlags, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func resetToReady(requestFlags: NFCISO15693RequestFlag) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in resetToReady(requestFlags: requestFlags, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func select(requestFlags: NFCISO15693RequestFlag) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in select(requestFlags: requestFlags, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func stayQuiet() async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in stayQuiet(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func customCommand(requestFlags: NFCISO15693RequestFlag, customCommandCode: Int, customRequestParameters: Data) async throws -> Data {
    try await withCheckedThrowingContinuation { done in customCommand(requestFlags: requestFlags, customCommandCode: customCommandCode, customRequestParameters: customRequestParameters, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func extendedReadSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int) async throws -> Data {
    try await withCheckedThrowingContinuation { done in extendedReadSingleBlock(requestFlags: requestFlags, blockNumber: blockNumber, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func extendedWriteSingleBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int, dataBlock: Data) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in extendedWriteSingleBlock(requestFlags: requestFlags, blockNumber: blockNumber, dataBlock: dataBlock, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func extendedLockBlock(requestFlags: NFCISO15693RequestFlag, blockNumber: Int) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in extendedLockBlock(requestFlags: requestFlags, blockNumber: blockNumber, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func extendedReadMultipleBlocks(requestFlags: NFCISO15693RequestFlag, blockRange: NSRange) async throws -> [Data] {
    try await withCheckedThrowingContinuation { done in extendedReadMultipleBlocks(requestFlags: requestFlags, blockRange: blockRange, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func lockDSFID(requestFlags: NFCISO15693RequestFlag) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in lockDSFID(requestFlags: requestFlags, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) }
  }
  public func readMultipleBlock(readConfiguration: NFCISO15693ReadMultipleBlocksConfiguration) async throws -> Data {
    try await withCheckedThrowingContinuation { done in readMultipleBlock(readConfiguration: readConfiguration, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func sendCustomCommand(commandConfiguration: NFCISO15693CustomCommandConfiguration) async throws -> Data {
    try await withCheckedThrowingContinuation { done in sendCustomCommand(commandConfiguration: commandConfiguration, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
}
extension NFCFeliCaTag {
  public func polling(systemCode: Data, requestCode: NFCFeliCaPollingRequestCode, timeSlot: NFCFeliCaPollingTimeSlot) async throws -> (Data, Data) {
    try await withCheckedThrowingContinuation { done in polling(systemCode: systemCode, requestCode: requestCode, timeSlot: timeSlot, completionHandler: { v0, v1, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1)) } }) }
  }
  public func requestService(nodeCodeList: [Data]) async throws -> [Data] {
    try await withCheckedThrowingContinuation { done in requestService(nodeCodeList: nodeCodeList, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func requestServiceV2(nodeCodeList: [Data]) async throws -> (Int, Int, NFCFeliCaEncryptionId, [Data], [Data]) {
    try await withCheckedThrowingContinuation { done in requestServiceV2(nodeCodeList: nodeCodeList, completionHandler: { v0, v1, v2, v3, v4, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1, v2, v3, v4)) } }) }
  }
  public func requestResponse() async throws -> Int {
    try await withCheckedThrowingContinuation { done in requestResponse(completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func requestSpecificationVersion() async throws -> (Int, Int, Data, Data) {
    try await withCheckedThrowingContinuation { done in requestSpecificationVersion(completionHandler: { v0, v1, v2, v3, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1, v2, v3)) } }) }
  }
  public func requestSystemCode() async throws -> [Data] {
    try await withCheckedThrowingContinuation { done in requestSystemCode(completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
  public func resetMode() async throws -> (Int, Int) {
    try await withCheckedThrowingContinuation { done in resetMode(completionHandler: { v0, v1, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1)) } }) }
  }
  public func readWithoutEncryption(serviceCodeList: [Data], blockList: [Data]) async throws -> (Int, Int, [Data]) {
    try await withCheckedThrowingContinuation { done in readWithoutEncryption(serviceCodeList: serviceCodeList, blockList: blockList, completionHandler: { v0, v1, v2, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1, v2)) } }) }
  }
  public func writeWithoutEncryption(serviceCodeList: [Data], blockList: [Data], blockData: [Data]) async throws -> (Int, Int) {
    try await withCheckedThrowingContinuation { done in writeWithoutEncryption(serviceCodeList: serviceCodeList, blockList: blockList, blockData: blockData, completionHandler: { v0, v1, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (v0, v1)) } }) }
  }
  public func sendFeliCaCommand(commandPacket: Data) async throws -> Data {
    try await withCheckedThrowingContinuation { done in sendFeliCaCommand(commandPacket: commandPacket, completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
}
extension NFCMiFareTag {
}
extension NFCNDEFTag {
  public func readNDEF() async throws -> NFCNDEFMessage? {
    try await withCheckedThrowingContinuation { done in readNDEF(completionHandler: { v0, error in if let error { done.resume(throwing: error) } else { done.resume(returning: v0) } }) }
  }
}
