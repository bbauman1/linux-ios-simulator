// The names of Apple's Matter, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Security

func _missing<T>(_ what: String = #function) -> T { fatalError("Matter: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MTRDeviceControllerFactory: NSObject, @unchecked Sendable {
  open var isRunning: Bool = false
  open var knownFabrics: [MTRFabricInfo]? = nil
  open func preWarmCommissioningSession() {  }
  open func stop() {  }
  private static let _sharedInstance = MTRDeviceControllerFactory()
  public static func sharedInstance() -> MTRDeviceControllerFactory { _sharedInstance }
}
public protocol MTRStorage {
  func removeStorageData(forKey: String) -> Bool
  func setStorageData(_ a: Data, forKey: String) -> Bool
  func storageData(forKey: String) -> Data?
}
extension MTRStorage {
  public func removeStorageData(forKey: String) -> Bool { false }
  public func setStorageData(_ a: Data, forKey: String) -> Bool { false }
  public func storageData(forKey: String) -> Data? { nil }
}
public protocol MTROTAProviderDelegate: NSObjectProtocol {
  func handleBDXQuery(forNodeID: NSNumber, controller: MTRDeviceController, blockSize: NSNumber, blockIndex: NSNumber, bytesToSkip: NSNumber, completion: @escaping (Data?, Bool) -> Void)
  func handleBDXQuery(forNodeID: NSNumber, controller: MTRDeviceController, blockSize: NSNumber, blockIndex: NSNumber, bytesToSkip: NSNumber, completionHandler: @escaping (Data?, Bool) -> Void)
  func handleBDXTransferSessionBegin(forNodeID: NSNumber, controller: MTRDeviceController, fileDesignator: String, offset: NSNumber, completion: @escaping ((any Error)?) -> Void)
  func handleBDXTransferSessionBegin(forNodeID: NSNumber, controller: MTRDeviceController, fileDesignator: String, offset: NSNumber, completionHandler: @escaping ((any Error)?) -> Void)
  func handleBDXTransferSessionEnd(forNodeID: NSNumber, controller: MTRDeviceController, error: (any Error)?)
  func handleBDXTransferSessionEnd(forNodeID: NSNumber, controller: MTRDeviceController, metrics: MTRMetrics, error: (any Error)?)
}
extension MTROTAProviderDelegate {
  public func handleBDXQuery(forNodeID: NSNumber, controller: MTRDeviceController, blockSize: NSNumber, blockIndex: NSNumber, bytesToSkip: NSNumber, completion: @escaping (Data?, Bool) -> Void) { completion(nil, false) }
  public func handleBDXQuery(forNodeID: NSNumber, controller: MTRDeviceController, blockSize: NSNumber, blockIndex: NSNumber, bytesToSkip: NSNumber, completionHandler: @escaping (Data?, Bool) -> Void) { completionHandler(nil, false) }
  public func handleBDXTransferSessionBegin(forNodeID: NSNumber, controller: MTRDeviceController, fileDesignator: String, offset: NSNumber, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  public func handleBDXTransferSessionBegin(forNodeID: NSNumber, controller: MTRDeviceController, fileDesignator: String, offset: NSNumber, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func handleBDXTransferSessionEnd(forNodeID: NSNumber, controller: MTRDeviceController, error: (any Error)?) {  }
  public func handleBDXTransferSessionEnd(forNodeID: NSNumber, controller: MTRDeviceController, metrics: MTRMetrics, error: (any Error)?) {  }
}
open class MTRFabricInfo: NSObject, @unchecked Sendable {
  open var fabricID: NSNumber = 0
  open var fabricIndex: NSNumber = 0
  open var intermediateCertificate: Data? = nil
  open var intermediateCertificateTLV: Data? = nil
  open var label: String = ""
  open var nodeID: NSNumber = 0
  open var operationalCertificate: Data? = nil
  open var operationalCertificateTLV: Data? = nil
  open var rootCertificate: Data? = nil
  open var rootCertificateTLV: Data? = nil
  open var rootPublicKey: Data = Data()
  open var vendorID: NSNumber = 0
}
open class MTRDeviceController: NSObject, @unchecked Sendable {
  open var controllerNodeID: NSNumber? = nil
  open var controllerNodeId: NSNumber? = nil
  open var isRunning: Bool = false
  open var uniqueIdentifier: UUID = UUID()
  open var devices: [MTRDevice] = []
  open var isSuspended: Bool = false
  open var nodesWithStoredData: [NSNumber] = []
  public convenience init(parameters: MTRDeviceControllerAbstractParameters) throws { self.init() }
  open func add(_ a: MTRServerEndpoint) -> Bool { false }
  open func attestationChallenge(forDeviceID: NSNumber) -> Data? { nil }
  open func cancelCommissioning(forNodeID: NSNumber) throws { throw _unavailable() }
  open func commissionDevice(_ a: UInt64, commissioningParams: MTRCommissioningParameters) throws { throw _unavailable() }
  open func commissionNode(withID: NSNumber, commissioningParams: MTRCommissioningParameters) throws { throw _unavailable() }
  open func computePaseVerifier(_ a: UInt32, iterations: UInt32, salt: Data) -> Data? { nil }
  open func continueCommissioningDevice(_ a: UnsafeMutableRawPointer, ignoreAttestationFailure: Bool) throws { throw _unavailable() }
  open func deviceBeingCommissioned(withNodeID: NSNumber) throws -> MTRBaseDevice { throw _unavailable() }
  open func fetchAttestationChallenge(forDeviceId: UInt64) -> Data? { nil }
  open func getDeviceBeingCommissioned(_ a: UInt64) throws -> MTRBaseDevice { throw _unavailable() }
  open func openPairingWindow(_ a: UInt64, duration: Int) throws { throw _unavailable() }
  open func openPairingWindow(withPIN: UInt64, duration: Int, discriminator: Int, setupPIN: Int) throws -> String { throw _unavailable() }
  open func pairDevice(_ a: UInt64, address: String, port: UInt16, setupPINCode: UInt32) throws { throw _unavailable() }
  open func pairDevice(_ a: UInt64, discriminator: UInt16, setupPINCode: UInt32) throws { throw _unavailable() }
  open func pairDevice(_ a: UInt64, onboardingPayload: String) throws { throw _unavailable() }
  open func preWarmCommissioningSession() {  }
  open func remove(_ a: MTRServerEndpoint, queue: DispatchQueue, completion: @escaping () -> Void) { completion() }
  open func setDeviceControllerDelegate(_ a: any MTRDeviceControllerDelegate, queue: DispatchQueue) {  }
  open func setNocChainIssuer(_ a: any MTRNOCChainIssuer, queue: DispatchQueue) {  }
  open func setPairingDelegate(_ a: any MTRDevicePairingDelegate, queue: DispatchQueue) {  }
  open func setupCommissioningSession(with: MTRSetupPayload, newNodeID: NSNumber) throws { throw _unavailable() }
  open func setupCommissioningSession(withDiscoveredDevice: MTRCommissionableBrowserResult, payload: MTRSetupPayload, newNodeID: NSNumber) throws { throw _unavailable() }
  open func shutdown() {  }
  open func startBrowse(forCommissionables: any MTRCommissionableBrowserDelegate, queue: DispatchQueue) -> Bool { false }
  open func stopBrowseForCommissionables() -> Bool { false }
  open func stopDevicePairing(_ a: UInt64) throws { throw _unavailable() }
  open func add(_ a: any MTRDeviceControllerDelegate, queue: DispatchQueue) {  }
  open func forgetDevice(withNodeID: NSNumber) {  }
  open func remove(_ a: MTRServerEndpoint) {  }
  open func remove(_ a: any MTRDeviceControllerDelegate) {  }
  open func resume() {  }
  open func suspend() {  }
  public static func computePASEVerifier(forSetupPasscode: NSNumber, iterations: NSNumber, salt: Data) throws -> Data { throw _unavailable() }
  public static func decodeXPCResponseValues(_ a: [[String : Any]]?) -> [[String : Any]]? { nil }
  public static func encodeXPCResponseValues(_ a: [[String : Any]]?) -> [[String : Any]]? { nil }
  open func remove(_ a: MTRServerEndpoint, queue: DispatchQueue) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in remove(a, queue: queue, completion: { done.resume(returning: ()) }) } }
}
public protocol MTRKeypair {
  func publicKey() -> Unmanaged<SecKey>
  func signMessageECDSA_DER(_ a: Data) -> Data
  func signMessageECDSA_RAW(_ a: Data) -> Data
  func copyPublicKey() -> SecKey
}
extension MTRKeypair {
  public func signMessageECDSA_DER(_ a: Data) -> Data { Data() }
  public func signMessageECDSA_RAW(_ a: Data) -> Data { Data() }
}
public protocol MTROperationalCertificateIssuer {
  var shouldSkipAttestationCertificateValidation: Bool { get }
  func issueOperationalCertificate(forRequest: MTROperationalCSRInfo, attestationInfo: MTRDeviceAttestationInfo, controller: MTRDeviceController, completion: @escaping (MTROperationalCertificateChain?, (any Error)?) -> Void)
}
extension MTROperationalCertificateIssuer {
  public var shouldSkipAttestationCertificateValidation: Bool { false }
  public func issueOperationalCertificate(forRequest: MTROperationalCSRInfo, attestationInfo: MTRDeviceAttestationInfo, controller: MTRDeviceController, completion: @escaping (MTROperationalCertificateChain?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
}
open class MTRControllerFactory: NSObject, @unchecked Sendable {
  open var isRunning: Bool = false
  open func shutdown() {  }
  private static let _sharedInstance = MTRControllerFactory()
  public static func sharedInstance() -> MTRControllerFactory { _sharedInstance }
}
public protocol MTRPersistentStorageDelegate: NSObjectProtocol {
}
public protocol MTRNOCChainIssuer {
}
extension MTRNOCChainIssuer {
}
open class MTRCommissioningParameters: NSObject, @unchecked Sendable {
  open var attestationNonce: Data? = nil
  open var countryCode: String? = nil
  open var csrNonce: Data? = nil
  open var deviceAttestationDelegate: (any MTRDeviceAttestationDelegate)? = nil
  open var failSafeExpiryTimeoutSecs: NSNumber? = nil
  open var failSafeTimeout: NSNumber? = nil
  open var skipCommissioningComplete: Bool = false
  open var threadOperationalDataset: Data? = nil
  open var wifiCredentials: Data? = nil
  open var wifiSSID: Data? = nil
  open var forceThreadScan: Bool = false
  open var forceWiFiScan: Bool = false
  open var readEndpointInformation: Bool = false
}
open class MTRThreadOperationalDataset: NSObject, @unchecked Sendable {
  open var channel: UInt16 = 0
  open var channelNumber: NSNumber = 0
  open var extendedPANID: Data = Data()
  open var masterKey: Data = Data()
  open var networkName: String = ""
  open var panID: Data = Data()
  open var psKc: Data = Data()
  public convenience init?(data: Data) { self.init() }
  public convenience init?(networkName: String, extendedPANID: Data, masterKey: Data, PSKc: Data, channel: UInt16, panID: Data) { self.init(); self.networkName = networkName; self.extendedPANID = extendedPANID; self.masterKey = masterKey; self.channel = channel; self.panID = panID }
  public convenience init?(networkName: String, extendedPANID: Data, masterKey: Data, psKc: Data, channelNumber: NSNumber, panID: Data) { self.init(); self.networkName = networkName; self.extendedPANID = extendedPANID; self.masterKey = masterKey; self.psKc = psKc; self.channelNumber = channelNumber; self.panID = panID }
  public convenience init?(networkName: String, extendedPANID: Data, masterKey: Data, PSKc: Data, channelNumber: NSNumber, panID: Data) { self.init(); self.networkName = networkName; self.extendedPANID = extendedPANID; self.masterKey = masterKey; self.channelNumber = channelNumber; self.panID = panID }
  public convenience init?(networkName: String, extendedPANID: Data, masterKey: Data, psKc: Data, channel: UInt16, panID: Data) { self.init(); self.networkName = networkName; self.extendedPANID = extendedPANID; self.masterKey = masterKey; self.psKc = psKc; self.channel = channel; self.panID = panID }
  open func data() -> Data { Data() }
}
open class MTROptionalQRCodeInfo: NSObject, @unchecked Sendable {
  open var infoType: NSNumber = 0
  open var integerValue: NSNumber? = nil
  open var stringValue: String? = nil
  open var tag: NSNumber = 0
  open var type: MTROptionalQRCodeInfoType = .unknown
  public convenience init(tag: NSNumber, int32Value: Int32) { self.init(); self.tag = tag }
  public convenience init(tag: NSNumber, stringValue: String) { self.init(); self.tag = tag; self.stringValue = stringValue }
  open func setIntegerValue(_ a: NSNumber) { integerValue = a }
  open func setStringValue(_ a: String) { stringValue = a }
  open func setTag(_ a: NSNumber) { tag = a }
  open func setType(_ a: MTROptionalQRCodeInfoType) { type = a }
}
open class MTROperationalCertificateChain: NSObject, @unchecked Sendable {
  open var adminSubject: NSNumber? = nil
  open var intermediateCertificate: Data? = nil
  open var operationalCertificate: Data = Data()
  open var rootCertificate: Data = Data()
  public convenience init(operationalCertificate: Data, intermediateCertificate: Data? = nil, rootCertificate: Data, adminSubject: NSNumber? = nil) { self.init(); self.operationalCertificate = operationalCertificate; self.intermediateCertificate = intermediateCertificate; self.rootCertificate = rootCertificate; self.adminSubject = adminSubject }
}
open class MTRDeviceAttestationInfo: NSObject, @unchecked Sendable {
  open var certificationDeclaration: Data = Data()
  open var challenge: Data = Data()
  open var deviceAttestationCertificate: Data = Data()
  open var elementsSignature: Data = Data()
  open var elementsTLV: Data = Data()
  open var firmwareInfo: Data? = nil
  open var nonce: Data = Data()
  open var productAttestationIntermediateCertificate: Data = Data()
  public convenience init(deviceAttestationChallenge: Data, nonce: Data, elementsTLV: Data, elementsSignature: Data, deviceAttestationCertificate: Data, productAttestationIntermediateCertificate: Data, certificationDeclaration: Data, firmwareInfo: Data) { self.init(); self.nonce = nonce; self.elementsTLV = elementsTLV; self.elementsSignature = elementsSignature; self.deviceAttestationCertificate = deviceAttestationCertificate; self.productAttestationIntermediateCertificate = productAttestationIntermediateCertificate; self.certificationDeclaration = certificationDeclaration; self.firmwareInfo = firmwareInfo }
}
open class MTRDeviceAttestationDeviceInfo: NSObject, @unchecked Sendable {
  open var basicInformationProductID: NSNumber = 0
  open var basicInformationVendorID: NSNumber = 0
  open var certificateDeclaration: Data? = nil
  open var dacCertificate: Data = Data()
  open var dacPAICertificate: Data = Data()
  open var productID: NSNumber? = nil
  open var vendorID: NSNumber? = nil
  open var attestationChallenge: Data = Data()
  open var attestationNonce: Data = Data()
  open var certificationDeclaration: Data? = nil
  open var elementsSignature: Data = Data()
  open var elementsTLV: Data = Data()
}
open class MTRDistinguishedNameInfo: NSObject, @unchecked Sendable {
  open var caseAuthenticatedTags: Set<NSNumber> = []
  open var fabricID: NSNumber? = nil
  open var intermediateCACertificateID: NSNumber? = nil
  open var nodeID: NSNumber? = nil
  open var rootCACertificateID: NSNumber? = nil
}
open class MTRCertificateInfo: NSObject, @unchecked Sendable {
  private var _issuer: MTRDistinguishedNameInfo?; open var issuer: MTRDistinguishedNameInfo { get { if let it = _issuer { return it }; let it: MTRDistinguishedNameInfo = MTRDistinguishedNameInfo(); _issuer = it; return it } set { _issuer = newValue } }
  open var notAfter: Date = Date(timeIntervalSince1970: 0)
  open var notBefore: Date = Date(timeIntervalSince1970: 0)
  private var _subject: MTRDistinguishedNameInfo?; open var subject: MTRDistinguishedNameInfo { get { if let it = _subject { return it }; let it: MTRDistinguishedNameInfo = MTRDistinguishedNameInfo(); _subject = it; return it } set { _subject = newValue } }
  open var publicKeyData: Data? = nil
  public convenience init?(tlvBytes: Data) { self.init() }
  public convenience init?(TLVBytes: Data) { self.init() }
}
open class MTROperationalCSRInfo: NSObject, @unchecked Sendable {
  open var attestationSignature: Data = Data()
  open var csr: Data = Data()
  open var csrElementsTLV: Data = Data()
  open var csrNonce: Data = Data()
  public convenience init(csr: Data, csrNonce: Data, csrElementsTLV: Data, attestationSignature: Data) { self.init(); self.csr = csr; self.csrNonce = csrNonce; self.csrElementsTLV = csrElementsTLV; self.attestationSignature = attestationSignature }
  public convenience init?(csrElementsTLV: Data, attestationSignature: Data) { self.init(); self.csrElementsTLV = csrElementsTLV; self.attestationSignature = attestationSignature }
  public convenience init?(csrNonce: Data, csrElementsTLV: Data, attestationSignature: Data) { self.init(); self.csrNonce = csrNonce; self.csrElementsTLV = csrElementsTLV; self.attestationSignature = attestationSignature }
  public convenience init(CSR: Data, csrNonce: Data, csrElementsTLV: Data, attestationSignature: Data) { self.init(); self.csrNonce = csrNonce; self.csrElementsTLV = csrElementsTLV; self.attestationSignature = attestationSignature }
  public convenience init?(CSRElementsTLV: Data, attestationSignature: Data) { self.init(); self.attestationSignature = attestationSignature }
  public convenience init?(CSRNonce: Data, csrElementsTLV: Data, attestationSignature: Data) { self.init(); self.csrElementsTLV = csrElementsTLV; self.attestationSignature = attestationSignature }
}
public protocol MTRDeviceControllerDelegate: NSObjectProtocol {
  func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?)
  func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?)
  func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?, metrics: MTRMetrics)
  func controller(_ a: MTRDeviceController, commissioningSessionEstablishmentDone: (any Error)?)
  func controller(_ a: MTRDeviceController, readCommissioningInfo: MTRProductIdentity)
  func controller(_ a: MTRDeviceController, statusUpdate: MTRCommissioningStatus)
  func controller(_ a: MTRDeviceController, commissioneeHasReceivedNetworkCredentials: NSNumber)
  func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?, metrics: MTRMetrics, context: [String : Any])
  func controller(_ a: MTRDeviceController, read: MTRCommissioneeInfo)
  func controller(_ a: MTRDeviceController, suspendedChangedTo: Bool)
  func devicesChanged(for a: MTRDeviceController)
}
extension MTRDeviceControllerDelegate {
  public func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?) {  }
  public func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?) {  }
  public func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?, metrics: MTRMetrics) {  }
  public func controller(_ a: MTRDeviceController, commissioningSessionEstablishmentDone: (any Error)?) {  }
  public func controller(_ a: MTRDeviceController, readCommissioningInfo: MTRProductIdentity) {  }
  public func controller(_ a: MTRDeviceController, statusUpdate: MTRCommissioningStatus) {  }
  public func controller(_ a: MTRDeviceController, commissioneeHasReceivedNetworkCredentials: NSNumber) {  }
  public func controller(_ a: MTRDeviceController, commissioningComplete: (any Error)?, nodeID: NSNumber?, metrics: MTRMetrics, context: [String : Any]) {  }
  public func controller(_ a: MTRDeviceController, read: MTRCommissioneeInfo) {  }
  public func controller(_ a: MTRDeviceController, suspendedChangedTo: Bool) {  }
  public func devicesChanged(for a: MTRDeviceController) {  }
}
public protocol MTRDeviceAttestationDelegate: NSObjectProtocol {
  func deviceAttestation(_ a: MTRDeviceController, completedForDevice: UnsafeMutableRawPointer, attestationDeviceInfo: MTRDeviceAttestationDeviceInfo, error: (any Error)?)
  func deviceAttestation(_ a: MTRDeviceController, failedForDevice: UnsafeMutableRawPointer, error: any Error)
  func deviceAttestationCompleted(for a: MTRDeviceController, opaqueDeviceHandle: UnsafeMutableRawPointer, attestationDeviceInfo: MTRDeviceAttestationDeviceInfo, error: (any Error)?)
  func deviceAttestationFailed(for a: MTRDeviceController, opaqueDeviceHandle: UnsafeMutableRawPointer, error: any Error)
}
extension MTRDeviceAttestationDelegate {
  public func deviceAttestation(_ a: MTRDeviceController, completedForDevice: UnsafeMutableRawPointer, attestationDeviceInfo: MTRDeviceAttestationDeviceInfo, error: (any Error)?) {  }
  public func deviceAttestation(_ a: MTRDeviceController, failedForDevice: UnsafeMutableRawPointer, error: any Error) {  }
  public func deviceAttestationCompleted(for a: MTRDeviceController, opaqueDeviceHandle: UnsafeMutableRawPointer, attestationDeviceInfo: MTRDeviceAttestationDeviceInfo, error: (any Error)?) {  }
  public func deviceAttestationFailed(for a: MTRDeviceController, opaqueDeviceHandle: UnsafeMutableRawPointer, error: any Error) {  }
}
open class MTROnboardingPayloadParser: NSObject, @unchecked Sendable {
  public static func setupPayload(forOnboardingPayload: String) throws -> MTRSetupPayload { throw _unavailable() }
}
open class MTRQRCodeSetupPayloadParser: NSObject, @unchecked Sendable {
  public convenience init(base38Representation: String) { self.init() }
  open func populatePayload() throws -> MTRSetupPayload { throw _unavailable() }
}
open class AttestationInfo: NSObject, @unchecked Sendable {
  open var certificationDeclaration: Data = Data()
  open var challenge: Data = Data()
  open var dac: Data = Data()
  open var elements: Data = Data()
  open var elementsSignature: Data = Data()
  open var firmwareInfo: Data = Data()
  open var nonce: Data = Data()
  open var pai: Data = Data()
  public convenience init(challenge: Data, nonce: Data, elements: Data, elementsSignature: Data, dac: Data, pai: Data, certificationDeclaration: Data, firmwareInfo: Data) { self.init(); self.challenge = challenge; self.nonce = nonce; self.elements = elements; self.elementsSignature = elementsSignature; self.dac = dac; self.pai = pai; self.certificationDeclaration = certificationDeclaration; self.firmwareInfo = firmwareInfo }
}
open class CSRInfo: NSObject, @unchecked Sendable {
  open var csr: Data = Data()
  open var elements: Data = Data()
  open var elementsSignature: Data = Data()
  open var nonce: Data = Data()
  public convenience init(nonce: Data, elements: Data, elementsSignature: Data, csr: Data) { self.init(); self.nonce = nonce; self.elements = elements; self.elementsSignature = elementsSignature; self.csr = csr }
}
public protocol MTRDevicePairingDelegate: NSObjectProtocol {
  func onCommissioningComplete(_ a: (any Error)?)
  func onPairingComplete(_ a: (any Error)?)
  func onPairingDeleted(_ a: (any Error)?)
}
extension MTRDevicePairingDelegate {
  public func onCommissioningComplete(_ a: (any Error)?) {  }
  public func onPairingComplete(_ a: (any Error)?) {  }
  public func onPairingDeleted(_ a: (any Error)?) {  }
}
open class MTREventRequestPath: NSObject, @unchecked Sendable {
  open var cluster: NSNumber? = nil
  open var endpoint: NSNumber? = nil
  open var event: NSNumber? = nil
  public convenience init(endpointID: NSNumber? = nil, clusterID: NSNumber? = nil, eventID: NSNumber? = nil) { self.init() }
}
open class MTRProductIdentity: NSObject, @unchecked Sendable {
  open var productID: NSNumber = 0
  open var vendorID: NSNumber = 0
  public convenience init(vendorID: NSNumber, productID: NSNumber) { self.init(); self.vendorID = vendorID; self.productID = productID }
}
open class MTRDevice: NSObject, @unchecked Sendable {
  open var deviceCachePrimed: Bool = false
  open var deviceController: MTRDeviceController? = nil
  open var estimatedStartTime: Date? = nil
  open var estimatedSubscriptionLatency: NSNumber? = nil
  open var state: MTRDeviceState = .unknown
  open var productID: NSNumber? = nil
  open var vendorID: NSNumber? = nil
  public convenience init(nodeID: NSNumber, controller: MTRDeviceController) { self.init() }
  public convenience init(nodeID: UInt64, deviceController: MTRDeviceController) { self.init(); self.deviceController = deviceController }
  open func downloadLog(of: MTRDiagnosticLogType, timeout: TimeInterval, queue: DispatchQueue, completion: @escaping (URL?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: [String : Any]? = nil, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, queue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, timedInvokeTimeout: NSNumber? = nil, clientQueue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, timedInvokeTimeout: NSNumber? = nil, queue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func openCommissioningWindow(withDiscriminator: NSNumber, duration: NSNumber, queue: DispatchQueue, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func openCommissioningWindow(withSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, queue: DispatchQueue, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func setDelegate(_ a: any MTRDeviceDelegate, queue: DispatchQueue) {  }
  open func writeAttribute(withEndpointID: NSNumber, clusterID: NSNumber, attributeID: NSNumber, value: Any, expectedValueInterval: NSNumber, timedWriteTimeout: NSNumber? = nil) {  }
  open func add(_ a: any MTRDeviceDelegate, queue: DispatchQueue) {  }
  open func add(_ a: any MTRDeviceDelegate, queue: DispatchQueue, interestedPathsForAttributes: [Any]? = nil, interestedPathsForEvents: [Any]? = nil) {  }
  open func invokeCommands(_ a: [[MTRCommandWithRequiredResponse]], queue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func remove(_ a: any MTRDeviceDelegate) {  }
  open func downloadLog(of: MTRDiagnosticLogType, timeout: TimeInterval, queue: DispatchQueue) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in downloadLog(of: of, timeout: timeout, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: [String : Any]? = nil, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, queue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommand(withEndpointID: withEndpointID, clusterID: clusterID, commandID: commandID, commandFields: commandFields, expectedValues: expectedValues, expectedValueInterval: expectedValueInterval, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, timedInvokeTimeout: NSNumber? = nil, clientQueue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommand(withEndpointID: withEndpointID, clusterID: clusterID, commandID: commandID, commandFields: commandFields, expectedValues: expectedValues, expectedValueInterval: expectedValueInterval, timedInvokeTimeout: timedInvokeTimeout, clientQueue: clientQueue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]? = nil, expectedValueInterval: NSNumber? = nil, timedInvokeTimeout: NSNumber? = nil, queue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommand(withEndpointID: withEndpointID, clusterID: clusterID, commandID: commandID, commandFields: commandFields, expectedValues: expectedValues, expectedValueInterval: expectedValueInterval, timedInvokeTimeout: timedInvokeTimeout, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func openCommissioningWindow(withDiscriminator: NSNumber, duration: NSNumber, queue: DispatchQueue) async throws -> MTRSetupPayload { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MTRSetupPayload, any Error>) in openCommissioningWindow(withDiscriminator: withDiscriminator, duration: duration, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func openCommissioningWindow(withSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, queue: DispatchQueue) async throws -> MTRSetupPayload { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MTRSetupPayload, any Error>) in openCommissioningWindow(withSetupPasscode: withSetupPasscode, discriminator: discriminator, duration: duration, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommands(_ a: [[MTRCommandWithRequiredResponse]], queue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommands(a, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class MTRBaseDevice: NSObject, @unchecked Sendable {
  open var sessionTransportType: MTRTransportType = .BLE
  public convenience init(nodeID: NSNumber, controller: MTRDeviceController) { self.init() }
  open func deregisterReportHandlers(with: DispatchQueue, completion: @escaping () -> Void) { completion() }
  open func deregisterReportHandlers(withClientQueue: DispatchQueue, completion: @escaping () -> Void) { completion() }
  open func downloadLog(of: MTRDiagnosticLogType, timeout: TimeInterval, queue: DispatchQueue, completion: @escaping (URL?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, timedInvokeTimeout: NSNumber? = nil, queue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func invokeCommand(withEndpointId: NSNumber, clusterId: NSNumber, commandId: NSNumber, commandFields: Any, timedInvokeTimeout: NSNumber? = nil, clientQueue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func openCommissioningWindow(withDiscriminator: NSNumber, duration: NSNumber, queue: DispatchQueue, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func openCommissioningWindow(withSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, queue: DispatchQueue, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func writeAttribute(withEndpointID: NSNumber, clusterID: NSNumber, attributeID: NSNumber, value: Any, timedWriteTimeout: NSNumber? = nil, queue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func writeAttribute(withEndpointId: NSNumber, clusterId: NSNumber, attributeId: NSNumber, value: Any, timedWriteTimeout: NSNumber? = nil, clientQueue: DispatchQueue, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func deregisterReportHandlers(with: DispatchQueue) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in deregisterReportHandlers(with: with, completion: { done.resume(returning: ()) }) } }
  open func deregisterReportHandlers(withClientQueue: DispatchQueue) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in deregisterReportHandlers(withClientQueue: withClientQueue, completion: { done.resume(returning: ()) }) } }
  open func downloadLog(of: MTRDiagnosticLogType, timeout: TimeInterval, queue: DispatchQueue) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in downloadLog(of: of, timeout: timeout, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommand(withEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, timedInvokeTimeout: NSNumber? = nil, queue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommand(withEndpointID: withEndpointID, clusterID: clusterID, commandID: commandID, commandFields: commandFields, timedInvokeTimeout: timedInvokeTimeout, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func invokeCommand(withEndpointId: NSNumber, clusterId: NSNumber, commandId: NSNumber, commandFields: Any, timedInvokeTimeout: NSNumber? = nil, clientQueue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in invokeCommand(withEndpointId: withEndpointId, clusterId: clusterId, commandId: commandId, commandFields: commandFields, timedInvokeTimeout: timedInvokeTimeout, clientQueue: clientQueue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func openCommissioningWindow(withDiscriminator: NSNumber, duration: NSNumber, queue: DispatchQueue) async throws -> MTRSetupPayload { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MTRSetupPayload, any Error>) in openCommissioningWindow(withDiscriminator: withDiscriminator, duration: duration, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func openCommissioningWindow(withSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, queue: DispatchQueue) async throws -> MTRSetupPayload { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MTRSetupPayload, any Error>) in openCommissioningWindow(withSetupPasscode: withSetupPasscode, discriminator: discriminator, duration: duration, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func writeAttribute(withEndpointID: NSNumber, clusterID: NSNumber, attributeID: NSNumber, value: Any, timedWriteTimeout: NSNumber? = nil, queue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in writeAttribute(withEndpointID: withEndpointID, clusterID: clusterID, attributeID: attributeID, value: value, timedWriteTimeout: timedWriteTimeout, queue: queue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func writeAttribute(withEndpointId: NSNumber, clusterId: NSNumber, attributeId: NSNumber, value: Any, timedWriteTimeout: NSNumber? = nil, clientQueue: DispatchQueue) async throws -> [[String : Any]] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[[String : Any]], any Error>) in writeAttribute(withEndpointId: withEndpointId, clusterId: clusterId, attributeId: attributeId, value: value, timedWriteTimeout: timedWriteTimeout, clientQueue: clientQueue, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class MTREventPath: NSObject, @unchecked Sendable {
  open var event: NSNumber = 0
  public convenience init(endpointID: NSNumber, clusterID: NSNumber, eventID: NSNumber) { self.init() }
  public convenience init(endpointId: NSNumber, clusterId: NSNumber, eventId: NSNumber) { self.init() }
}
open class MTRCommandPath: NSObject, @unchecked Sendable {
  open var command: NSNumber = 0
  public convenience init(endpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber) { self.init() }
  public convenience init(endpointId: NSNumber, clusterId: NSNumber, commandId: NSNumber) { self.init() }
}
open class MTREventReport: NSObject, @unchecked Sendable {
  open var error: (any Error)? = nil
  open var eventNumber: NSNumber = 0
  open var eventTimeType: MTREventTimeType = .systemUpTime
  private var _path: MTREventPath?; open var path: MTREventPath { get { if let it = _path { return it }; let it: MTREventPath = MTREventPath(); _path = it; return it } set { _path = newValue } }
  open var priority: NSNumber = 0
  open var systemUpTime: TimeInterval = 0
  open var timestamp: NSNumber = 0
  open var timestampDate: Date? = nil
  open var value: Any? = nil
  public convenience init(responseValue: [String : Any]) throws { self.init() }
}
public protocol MTRDeviceDelegate: NSObjectProtocol {
  func device(_ a: MTRDevice, receivedAttributeReport: [[String : Any]])
  func device(_ a: MTRDevice, receivedEventReport: [[String : Any]])
  func device(_ a: MTRDevice, stateChanged: MTRDeviceState)
  func deviceBecameActive(_ a: MTRDevice)
  func deviceCachePrimed(_ a: MTRDevice)
  func deviceConfigurationChanged(_ a: MTRDevice)
}
extension MTRDeviceDelegate {
  public func device(_ a: MTRDevice, receivedAttributeReport: [[String : Any]]) {  }
  public func device(_ a: MTRDevice, receivedEventReport: [[String : Any]]) {  }
  public func device(_ a: MTRDevice, stateChanged: MTRDeviceState) {  }
  public func deviceBecameActive(_ a: MTRDevice) {  }
  public func deviceCachePrimed(_ a: MTRDevice) {  }
  public func deviceConfigurationChanged(_ a: MTRDevice) {  }
}
public protocol MTRDeviceControllerClientProtocol {
  func handleReport(withController: Any?, nodeId: UInt64, values: Any?, error: (any Error)?)
}
extension MTRDeviceControllerClientProtocol {
  public func handleReport(withController: Any?, nodeId: UInt64, values: Any?, error: (any Error)?) {  }
}
public protocol MTRDeviceControllerServerProtocol {
  func downloadLog(withController: Any?, nodeId: NSNumber, type: MTRDiagnosticLogType, timeout: TimeInterval, completion: @escaping (String?, (any Error)?) -> Void)
  func getAnyDeviceController(completion: @escaping (Any?, (any Error)?) -> Void)
  func getDeviceController(withFabricId: UInt64, completion: @escaping (Any?, (any Error)?) -> Void)
  func invokeCommand(withController: Any?, nodeId: UInt64, endpointId: NSNumber, clusterId: NSNumber, commandId: NSNumber, fields: Any, timedInvokeTimeout: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void)
  func readAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, params: [String : Any]?, completion: @escaping (Any?, (any Error)?) -> Void)
  func readAttributeCache(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void)
  func stopReports(withController: Any?, nodeId: UInt64, completion: @escaping () -> Void)
  func subscribe(withController: Any?, nodeId: UInt64, minInterval: NSNumber, maxInterval: NSNumber, params: [String : Any]?, shouldCache: Bool, completion: @escaping ((any Error)?) -> Void)
  func subscribeAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, minInterval: NSNumber, maxInterval: NSNumber, params: [String : Any]?, establishedHandler: @escaping () -> Void)
  func writeAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber, clusterId: NSNumber, attributeId: NSNumber, value: Any, timedWriteTimeout: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void)
}
extension MTRDeviceControllerServerProtocol {
  public func downloadLog(withController: Any?, nodeId: NSNumber, type: MTRDiagnosticLogType, timeout: TimeInterval, completion: @escaping (String?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func getAnyDeviceController(completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func getDeviceController(withFabricId: UInt64, completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func invokeCommand(withController: Any?, nodeId: UInt64, endpointId: NSNumber, clusterId: NSNumber, commandId: NSNumber, fields: Any, timedInvokeTimeout: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func readAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, params: [String : Any]?, completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func readAttributeCache(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func stopReports(withController: Any?, nodeId: UInt64, completion: @escaping () -> Void) { completion() }
  public func subscribe(withController: Any?, nodeId: UInt64, minInterval: NSNumber, maxInterval: NSNumber, params: [String : Any]?, shouldCache: Bool, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  public func subscribeAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber?, clusterId: NSNumber?, attributeId: NSNumber?, minInterval: NSNumber, maxInterval: NSNumber, params: [String : Any]?, establishedHandler: @escaping () -> Void) { establishedHandler() }
  public func writeAttribute(withController: Any?, nodeId: UInt64, endpointId: NSNumber, clusterId: NSNumber, attributeId: NSNumber, value: Any, timedWriteTimeout: NSNumber?, completion: @escaping (Any?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
}
open class MTRAsyncCallbackQueueWorkItem: NSObject, @unchecked Sendable {
  private var _cancelHandler: (() -> Void)?; open var cancelHandler: () -> Void { get { _cancelHandler ?? _missing() } set { _cancelHandler = newValue } }
  public convenience init(queue: DispatchQueue) { self.init() }
  open func endWork() {  }
  open func retryWork() {  }
}
open class MTRAsyncCallbackWorkQueue: NSObject, @unchecked Sendable {
  public convenience init(context: Any? = nil, queue: DispatchQueue) { self.init() }
  open func enqueue(_ a: MTRAsyncCallbackQueueWorkItem) {  }
  open func invalidate() {  }
}
open class MTROTAHeaderParser: NSObject, @unchecked Sendable {
  public static func header(from: Data) throws -> MTROTAHeader { throw _unavailable() }
}
// typealias MTRLogCallback
// typealias MTRDeviceErrorHandler
public struct MTRError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "MTRErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var bufferTooSmall: MTRError.Code { .bufferTooSmall }
  public static var cancelled: MTRError.Code { .cancelled }
  public static var dnssdUnauthorized: MTRError.Code { .dnssdUnauthorized }
  public static var fabricExists: MTRError.Code { .fabricExists }
  public static var generalError: MTRError.Code { .generalError }
  public static var integrityCheckFailed: MTRError.Code { .integrityCheckFailed }
  public static var invalidArgument: MTRError.Code { .invalidArgument }
  public static var invalidIntegerValue: MTRError.Code { .invalidIntegerValue }
  public static var invalidMessageLength: MTRError.Code { .invalidMessageLength }
  public static var invalidState: MTRError.Code { .invalidState }
  public static var invalidStringLength: MTRError.Code { .invalidStringLength }
  public static var schemaMismatch: MTRError.Code { .schemaMismatch }
  public static var timeout: MTRError.Code { .timeout }
  public static var tlvDecodeFailed: MTRError.Code { .tlvDecodeFailed }
  public static var unknownSchema: MTRError.Code { .unknownSchema }
  public static var wrongAddressType: MTRError.Code { .wrongAddressType }
  public static var accessDenied: MTRError.Code { .accessDenied }
  public static var busy: MTRError.Code { .busy }
  public static var notFound: MTRError.Code { .notFound }
}
extension MTRError { public enum Code: Int, Sendable {
  case bufferTooSmall
  case cancelled
  case dnssdUnauthorized
  case fabricExists
  case generalError
  case integrityCheckFailed
  case invalidArgument
  case invalidIntegerValue
  case invalidMessageLength
  case invalidState
  case invalidStringLength
  case schemaMismatch
  case timeout
  case tlvDecodeFailed
  case unknownSchema
  case wrongAddressType
  case accessDenied
  case busy
  case notFound
} }
public enum MTRContentLauncherMetricType: UInt8, Sendable {
  case percentage
  case pixels
  public static var PERCENTAGE: MTRContentLauncherMetricType { .percentage }
  public static var PIXELS: MTRContentLauncherMetricType { .percentage }
}
public enum MTRContentLauncherParameter: UInt8, Sendable {
  case actor
  case channel
  case character
  case director
  case event
  case franchise
  case genre
  case league
  case popularity
  case provider
  case sport
  case sportsTeam
  case type
  case video
  case `any`
  case episode
  case season
}
public struct MTRContentLauncherSupportedStreamingProtocol: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let DASH = MTRContentLauncherSupportedStreamingProtocol(rawValue: 1 << 0)
  public static let HLS = MTRContentLauncherSupportedStreamingProtocol(rawValue: 1 << 1)
}
public struct MTROnOffControl: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let acceptOnlyWhenOn = MTROnOffControl(rawValue: 1 << 0)
}
public enum MTRDoorLockAlarmCode: UInt8, Sendable {
  case doorAjar
  case doorForcedOpen
  case forcedUser
  case frontEsceutcheonRemoved
  case lockFactoryReset
  case lockJammed
  case lockRadioPowerCycled
  case wrongCodeEntryLimit
}
public enum MTRDoorLockCredentialRule: UInt8, Sendable {
  case dual
  case single
  case tri
}
public enum MTRDoorLockCredentialType: UInt8, Sendable {
  case PIN
  case RFID
  case face
  case fingerVein
  case fingerprint
  case programmingPIN
  case aliroCredentialIssuerKey
  case aliroEvictableEndpointKey
  case aliroNonEvictableEndpointKey
}
public enum MTRDoorLockDataOperationType: UInt8, Sendable {
  case add
  case clear
  case modify
}
public enum MTRDoorLockDlLockType: UInt8, Sendable {
  case cylindricalLock
  case deadBolt
  case deadLatch
  case doorFurniture
  case interconnectedLock
  case latchBolt
  case magnetic
  case mortise
  case other
  case rim
  case tubularLock
  case eurocylinder
}
public enum MTRDoorLockLockOperationType: UInt8, Sendable {
  case forcedUserEvent
  case lock
  case nonAccessUserEvent
  case unlock
  case unlatch
}
public enum MTRDoorLockOperationError: UInt8, Swift.Error, Sendable {
  case disabledUserDenied
  case insufficientBattery
  case invalidCredential
  case restricted
  case unspecified
}
public enum MTRDoorLockOperationSource: UInt8, Sendable {
  case RFID
  case auto
  case biometric
  case button
  case keypad
  case manual
  case proprietaryRemote
  case remote
  case schedule
  case unspecified
  case aliro
}
public enum MTRDoorLockUserType: UInt8, Sendable {
  case disposableUser
  case expiringUser
  case forcedUser
  case nonAccessUser
  case notSupported
  case programmingUser
  case remoteOnlyUser
  case scheduleRestrictedUser
  case unrestrictedUser
  case weekDayScheduleUser
  case yearDayScheduleUser
  public static var masterUser: MTRDoorLockUserType { .notSupported }
  public static var unrestricted: MTRDoorLockUserType { .notSupported }
}
public struct MTRDoorLockDayOfWeek: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDayOfWeek(rawValue: 1 << 0)
  public static let monday = MTRDoorLockDayOfWeek(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDayOfWeek(rawValue: 1 << 2)
  public static let sunday = MTRDoorLockDayOfWeek(rawValue: 1 << 3)
  public static let thursday = MTRDoorLockDayOfWeek(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDayOfWeek(rawValue: 1 << 5)
  public static let wednesday = MTRDoorLockDayOfWeek(rawValue: 1 << 6)
}
public struct MTRDoorLockDaysMaskMap: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDaysMaskMap(rawValue: 1 << 0)
  public static let monday = MTRDoorLockDaysMaskMap(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDaysMaskMap(rawValue: 1 << 2)
  public static let sunday = MTRDoorLockDaysMaskMap(rawValue: 1 << 3)
  public static let thursday = MTRDoorLockDaysMaskMap(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDaysMaskMap(rawValue: 1 << 5)
  public static let wednesday = MTRDoorLockDaysMaskMap(rawValue: 1 << 6)
}
public struct MTRDoorLockDlCredentialRuleMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let dual = MTRDoorLockDlCredentialRuleMask(rawValue: 1 << 0)
  public static let single = MTRDoorLockDlCredentialRuleMask(rawValue: 1 << 1)
  public static let tri = MTRDoorLockDlCredentialRuleMask(rawValue: 1 << 2)
}
public struct MTRDoorLockDlCredentialRulesSupport: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let dual = MTRDoorLockDlCredentialRulesSupport(rawValue: 1 << 0)
  public static let single = MTRDoorLockDlCredentialRulesSupport(rawValue: 1 << 1)
  public static let tri = MTRDoorLockDlCredentialRulesSupport(rawValue: 1 << 2)
}
public struct MTRDoorLockDlDefaultConfigurationRegister: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let autoRelockTimeSet = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 0)
  public static let enableLocalProgrammingEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 1)
  public static let keypadInterfaceDefaultAccessEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 2)
  public static let ledSettingsSet = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 3)
  public static let remoteInterfaceDefaultAccessIsEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 4)
  public static let soundEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 5)
}
public struct MTRDoorLockDlKeypadOperationEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlKeypadOperationEventMask(rawValue: 0)
  public static let lockInvalidPIN = MTRDoorLockDlKeypadOperationEventMask(rawValue: 1)
  public static let lockInvalidSchedule = MTRDoorLockDlKeypadOperationEventMask(rawValue: 2)
  public static let nonAccessUserOpEvent = MTRDoorLockDlKeypadOperationEventMask(rawValue: 3)
  public static let unknown = MTRDoorLockDlKeypadOperationEventMask(rawValue: 4)
  public static let unlock = MTRDoorLockDlKeypadOperationEventMask(rawValue: 5)
  public static let unlockInvalidCode = MTRDoorLockDlKeypadOperationEventMask(rawValue: 6)
  public static let unlockInvalidSchedule = MTRDoorLockDlKeypadOperationEventMask(rawValue: 7)
}
public struct MTRDoorLockDlKeypadProgrammingEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let pinAdded = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1 << 0)
  public static let pinChanged = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1 << 1)
  public static let pinCleared = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1 << 2)
  public static let programmingPINChanged = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1 << 3)
  public static let unknown = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1 << 4)
}
public struct MTRDoorLockDlManualOperationEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let autoLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 0)
  public static let keyLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 1)
  public static let keyUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 2)
  public static let manualLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 3)
  public static let manualUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 4)
  public static let oneTouchLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 5)
  public static let scheduleLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 6)
  public static let scheduleUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 7)
  public static let thumbturnLock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 8)
  public static let thumbturnUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 9)
  public static let unknown = MTRDoorLockDlManualOperationEventMask(rawValue: 1 << 10)
}
public struct MTRDoorLockDlRFIDOperationEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 0)
  public static let lockInvalidRFID = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 1)
  public static let lockInvalidSchedule = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 2)
  public static let unknown = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 3)
  public static let unlock = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 4)
  public static let unlockInvalidRFID = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 5)
  public static let unlockInvalidSchedule = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 6)
}
public struct MTRDoorLockDlRFIDProgrammingEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let rfidCodeAdded = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 0)
  public static let rfidCodeCleared = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 1)
  public static let unknown = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 2)
}
public struct MTRDoorLockDlRemoteOperationEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlRemoteOperationEventMask(rawValue: 0)
  public static let lockInvalidCode = MTRDoorLockDlRemoteOperationEventMask(rawValue: 1)
  public static let lockInvalidSchedule = MTRDoorLockDlRemoteOperationEventMask(rawValue: 2)
  public static let unknown = MTRDoorLockDlRemoteOperationEventMask(rawValue: 3)
  public static let unlock = MTRDoorLockDlRemoteOperationEventMask(rawValue: 4)
  public static let unlockInvalidCode = MTRDoorLockDlRemoteOperationEventMask(rawValue: 5)
  public static let unlockInvalidSchedule = MTRDoorLockDlRemoteOperationEventMask(rawValue: 6)
}
public struct MTRDoorLockDlRemoteProgrammingEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let pinAdded = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 0)
  public static let pinChanged = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 1)
  public static let pinCleared = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 2)
  public static let programmingPINChanged = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 3)
  public static let rfidCodeAdded = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 4)
  public static let rfidCodeCleared = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 5)
  public static let unknown = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 6)
}
public struct MTRDoorLockDlSupportedOperatingModes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let noRemoteLockUnlock = MTRDoorLockDlSupportedOperatingModes(rawValue: 1 << 0)
  public static let normal = MTRDoorLockDlSupportedOperatingModes(rawValue: 1 << 1)
  public static let passage = MTRDoorLockDlSupportedOperatingModes(rawValue: 1 << 2)
  public static let privacy = MTRDoorLockDlSupportedOperatingModes(rawValue: 1 << 3)
  public static let vacation = MTRDoorLockDlSupportedOperatingModes(rawValue: 1 << 4)
}
public struct MTRDoorLockDlDaysMaskMap: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 0)
  public static let monday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 2)
  public static let sunday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 3)
  public static let thursday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 5)
  public static let wednesday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 6)
}
public struct MTRThermostatModeForSequence: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let coolSetpointFieldPresent = MTRThermostatModeForSequence(rawValue: 1 << 0)
  public static let coolSetpointPresent = MTRThermostatModeForSequence(rawValue: 1 << 1)
  public static let heatSetpointFieldPresent = MTRThermostatModeForSequence(rawValue: 1 << 2)
  public static let heatSetpointPresent = MTRThermostatModeForSequence(rawValue: 1 << 3)
}
public struct MTRThermostatDayOfWeek: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let away = MTRThermostatDayOfWeek(rawValue: 1 << 0)
  public static let awayOrVacation = MTRThermostatDayOfWeek(rawValue: 1 << 1)
  public static let friday = MTRThermostatDayOfWeek(rawValue: 1 << 2)
  public static let monday = MTRThermostatDayOfWeek(rawValue: 1 << 3)
  public static let saturday = MTRThermostatDayOfWeek(rawValue: 1 << 4)
  public static let sunday = MTRThermostatDayOfWeek(rawValue: 1 << 5)
  public static let thursday = MTRThermostatDayOfWeek(rawValue: 1 << 6)
  public static let tuesday = MTRThermostatDayOfWeek(rawValue: 1 << 7)
  public static let wednesday = MTRThermostatDayOfWeek(rawValue: 1 << 8)
}
public enum MTRWiFiNetworkDiagnosticsAssociationFailureCause: UInt8, Sendable {
  case associationFailed
  case authenticationFailed
  case ssidNotFound
  case unknown
}
public enum MTRWiFiNetworkDiagnosticsSecurityType: UInt8, Sendable {
  case WEP
  case WPA
  case WPA2
  case WPA3
  case none
  case unspecified
}
public enum MTRWiFiNetworkDiagnosticsWiFiVersion: UInt8, Sendable {
  case a
  case ac
  case ah
  case ax
  case b
  case g
  case n
}
public enum MTRWiFiNetworkDiagnosticsWiFiVersionType: UInt8, Sendable {
  case A
  case B
  case G
  case N
  case ac
  case ax
  public static var type80211a: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
  public static var type80211ac: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
  public static var type80211ax: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
  public static var type80211b: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
  public static var type80211g: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
  public static var type80211n: MTRWiFiNetworkDiagnosticsWiFiVersionType { .A }
}
public enum MTRWindowCoveringEndProductType: UInt8, Sendable {
  case awningTerracePatio
  case awningVerticalScreen
  case balloonShade
  case cellularShade
  case centralCurtain
  case exteriorVenetianBlind
  case exteriorVerticalScreen
  case interiorBlind
  case interiorVenetianBlind
  case lateralLeftCurtain
  case lateralRightCurtain
  case layeredShade
  case layeredShade2D
  case pleatedShade
  case rollerShade
  case rollerShutter
  case romanShade
  case sheerShade
  case slidingShutter
  case swingingShutter
  case tiltOnlyInteriorBlind
  case tiltOnlyPergola
  case unknown
  case verticalBlindStripCurtain
  case wovenWood
}
public struct MTRActionsCommandBits: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let disableAction = MTRActionsCommandBits(rawValue: 1 << 0)
  public static let disableActionWithDuration = MTRActionsCommandBits(rawValue: 1 << 1)
  public static let enableAction = MTRActionsCommandBits(rawValue: 1 << 2)
  public static let enableActionWithDuration = MTRActionsCommandBits(rawValue: 1 << 3)
  public static let instantAction = MTRActionsCommandBits(rawValue: 1 << 4)
  public static let instantActionWithTransition = MTRActionsCommandBits(rawValue: 1 << 5)
  public static let pauseAction = MTRActionsCommandBits(rawValue: 1 << 6)
  public static let pauseActionWithDuration = MTRActionsCommandBits(rawValue: 1 << 7)
  public static let resumeAction = MTRActionsCommandBits(rawValue: 1 << 8)
  public static let startAction = MTRActionsCommandBits(rawValue: 1 << 9)
  public static let startActionWithDuration = MTRActionsCommandBits(rawValue: 1 << 10)
  public static let stopAction = MTRActionsCommandBits(rawValue: 1 << 11)
}
public enum MTRWindowCoveringType: UInt8, Sendable {
  case awning
  case drapery
  case projectorScreen
  case rollerShade
  case rollerShade2Motor
  case rollerShadeExterior
  case rollerShadeExterior2Motor
  case shutter
  case tiltBlindLiftAndTilt
  case tiltBlindTiltOnly
  case unknown
}
public enum MTRThreadNetworkDiagnosticsNetworkFault: UInt8, Sendable {
  case hardwareFailure
  case linkDown
  case networkJammed
  case unspecified
}
public enum MTRThreadNetworkDiagnosticsRoutingRole: UInt8, Sendable {
  case REED
  case endDevice
  case leader
  case router
  case sleepyEndDevice
  case unassigned
  case unspecified
}
public struct MTRColorControlColorCapabilities: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let colorLoopSupported = MTRColorControlColorCapabilities(rawValue: 1 << 0)
  public static let colorTemperatureSupported = MTRColorControlColorCapabilities(rawValue: 1 << 1)
  public static let enhancedHueSupported = MTRColorControlColorCapabilities(rawValue: 1 << 2)
  public static let hueSaturationSupported = MTRColorControlColorCapabilities(rawValue: 1 << 3)
  public static let xyAttributesSupported = MTRColorControlColorCapabilities(rawValue: 1 << 4)
}
public enum MTRColorControlColorLoopAction: UInt8, Sendable {
  case activateFromColorLoopStartEnhancedHue
  case activateFromEnhancedCurrentHue
  case deactivate
}
public enum MTRColorControlColorLoopDirection: UInt8, Sendable {
  case decrement
  case increment
  public static var decrementHue: MTRColorControlColorLoopDirection { .decrement }
  public static var incrementHue: MTRColorControlColorLoopDirection { .decrement }
}
public struct MTRColorControlColorLoopUpdateFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let updateAction = MTRColorControlColorLoopUpdateFlags(rawValue: 1 << 0)
  public static let updateDirection = MTRColorControlColorLoopUpdateFlags(rawValue: 1 << 1)
  public static let updateStartHue = MTRColorControlColorLoopUpdateFlags(rawValue: 1 << 2)
  public static let updateTime = MTRColorControlColorLoopUpdateFlags(rawValue: 1 << 3)
}
public enum MTRColorControlHueDirection: UInt8, Sendable {
  case down
  case longestDistance
  case shortestDistance
  case up
}
public enum MTRActionsActionError: UInt8, Swift.Error, Sendable {
  case interrupted
  case unknown
}
public enum MTRActionsActionType: UInt8, Sendable {
  case alarm
  case automation
  case exception
  case notification
  case other
  case scene
  case sequence
}
public enum MTRActionsEndpointListType: UInt8, Sendable {
  case other
  case room
  case zone
}
public enum MTRTimeFormatLocalizationCalendarType: UInt8, Sendable {
  case buddhist
  case chinese
  case coptic
  case ethiopian
  case gregorian
  case hebrew
  case indian
  case islamic
  case japanese
  case korean
  case persian
  case taiwanese
  case useActiveLocale
}
public enum MTRTimeFormatLocalizationHourFormat: UInt8, Sendable {
  case format12hr
  case format24hr
  case formatUseActiveLocale
}
public enum MTRTimeSynchronizationGranularity: UInt8, Sendable {
  case microsecondsGranularity
  case millisecondsGranularity
  case minutesGranularity
  case noTimeGranularity
  case secondsGranularity
}
public enum MTRTimeSynchronizationTimeSource: UInt8, Sendable {
  case admin
  case cloudSource
  case nodeTimeCluster
  case none
  case unknown
  case GNSS
  case PTP
  case matterNTP
  case matterNTPNTS
  case matterSNTP
  case matterSNTPNTS
  case mixedNTP
  case mixedNTPNTS
  case nonMatterNTP
  case nonMatterNTPNTS
  case nonMatterSNTP
  case nonMatterSNTPNTS
  public static var fabricNtp: MTRTimeSynchronizationTimeSource { .none }
  public static var fabricNtpNts: MTRTimeSynchronizationTimeSource { .none }
  public static var fabricSntp: MTRTimeSynchronizationTimeSource { .none }
  public static var fabricSntpNts: MTRTimeSynchronizationTimeSource { .none }
  public static var gnss: MTRTimeSynchronizationTimeSource { .none }
  public static var mixedNtp: MTRTimeSynchronizationTimeSource { .none }
  public static var mixedNtpNts: MTRTimeSynchronizationTimeSource { .none }
  public static var nonFabricNtp: MTRTimeSynchronizationTimeSource { .none }
  public static var nonFabricNtpNts: MTRTimeSynchronizationTimeSource { .none }
  public static var nonFabricSntp: MTRTimeSynchronizationTimeSource { .none }
  public static var nonFabricSntpNts: MTRTimeSynchronizationTimeSource { .none }
  public static var ptp: MTRTimeSynchronizationTimeSource { .none }
}
open class MTROTAHeader: NSObject, @unchecked Sendable {
  open var imageDigest: Data = Data()
  open var imageDigestType: MTROTAImageDigestType = .sha256
  open var maxApplicableVersion: NSNumber? = nil
  open var minApplicableVersion: NSNumber? = nil
  open var payloadSize: NSNumber = 0
  open var productID: NSNumber = 0
  open var releaseNotesURL: String? = nil
  open var softwareVersion: NSNumber = 0
  open var softwareVersionString: String = ""
  open var vendorID: NSNumber = 0
  public convenience init(data: Data) { self.init() }
}
public enum MTROTAImageDigestType: UInt, Sendable {
  case sha256
  case sha256_120
  case sha256_128
  case sha256_32
  case sha256_64
  case sha256_96
  case sha384
  case sha3_224
  case sha3_256
  case sha3_384
  case sha3_512
  case sha512
}
public enum MTROTASoftwareUpdateProviderOTAApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction
  case discontinue
  case proceed
}
public enum MTROTASoftwareUpdateProviderOTADownloadProtocol: UInt8, Sendable {
  case HTTPS
  case bdxAsynchronous
  case bdxSynchronous
  case vendorSpecific
}
public enum MTROTASoftwareUpdateRequestorOTAAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROTASoftwareUpdateRequestorOTAChangeReason: UInt8, Sendable {
  case delayByProvider
  case failure
  case success
  case timeOut
  case unknown
}
public enum MTROtaSoftwareUpdateRequestorOTAAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROtaSoftwareUpdateRequestorOTAChangeReason: UInt8, Sendable {
  case delayByProvider
  case failure
  case success
  case timeOut
  case unknown
}
public enum MTROtaSoftwareUpdateProviderOTAApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction
  case discontinue
  case proceed
}
public enum MTROtaSoftwareUpdateProviderOTADownloadProtocol: UInt8, Sendable {
  case HTTPS
  case bdxAsynchronous
  case bdxSynchronous
  case vendorSpecific
}
public enum MTRUnitTestingSimple: UInt8, Sendable {
  case unspecified
  case valueA
  case valueB
  case valueC
}
open class MTRCluster: NSObject, @unchecked Sendable {
}
open class MTRSetupPayload: NSObject, @unchecked Sendable {
  open var commissioningFlow: MTRCommissioningFlow = .custom
  open var discoveryCapabilities: MTRDiscoveryCapabilities = []
  open var discriminator: NSNumber = 0
  open var hasShortDiscriminator: Bool = false
  open var productID: NSNumber = 0
  open var rendezvousInformation: NSNumber? = nil
  open var serialNumber: String? = nil
  open var setUpPINCode: NSNumber = 0
  open var setupPasscode: NSNumber = 0
  open var vendorElements: [MTROptionalQRCodeInfo] = []
  open var vendorID: NSNumber = 0
  open var version: NSNumber = 0
  open var isConcatenated: Bool = false
  open var subPayloads: [MTRSetupPayload] = []
  public convenience init(onboardingPayload: String) throws { self.init() }
  public convenience init?(payload: String) { self.init() }
  public convenience init(setupPasscode: NSNumber, discriminator: NSNumber) { self.init(); self.setupPasscode = setupPasscode; self.discriminator = discriminator }
  open func addOrReplaceVendorElement(_ a: MTROptionalQRCodeInfo) {  }
  open func getAllOptionalVendorData() throws -> [MTROptionalQRCodeInfo] { throw _unavailable() }
  open func manualEntryCode() -> String? { nil }
  open func qrCodeString() -> String? { nil }
  open func qrCodeString(_ a: UnsafeMutablePointer<NSError?>?) -> String? { nil }
  open func removeVendorElement(withTag: NSNumber) {  }
  open func vendorElement(withTag: NSNumber) -> MTROptionalQRCodeInfo? { nil }
  public static func generateRandomPIN() -> Int { 0 }
  public static func generateRandomSetupPasscode() -> NSNumber { 0 }
  public static func new() -> Self { _missing("new") }
  public static func isValidSetupPasscode(_ a: NSNumber) -> Bool { false }
}
open class MTRCertificates: NSObject, @unchecked Sendable {
  public static func convertMatterCertificate(_ a: Data) -> Data? { nil }
  public static func convertX509Certificate(_ a: Data) -> Data? { nil }
  public static func createCertificateSigningRequest(_ a: any MTRKeypair) throws -> Data { throw _unavailable() }
  public static func createIntermediateCertificate(_ a: any MTRKeypair, rootCertificate: Data, intermediatePublicKey: SecKey, issuerID: NSNumber? = nil, fabricID: NSNumber? = nil) throws -> Data { throw _unavailable() }
  public static func createIntermediateCertificate(_ a: any MTRKeypair, rootCertificate: Data, intermediatePublicKey: SecKey, issuerID: NSNumber? = nil, fabricID: NSNumber? = nil, validityPeriod: DateInterval) throws -> Data { throw _unavailable() }
  public static func createOperationalCertificate(_ a: any MTRKeypair, signingCertificate: Data, operationalPublicKey: SecKey, fabricID: NSNumber, nodeID: NSNumber, caseAuthenticatedTags: Set<NSNumber>? = nil) throws -> Data { throw _unavailable() }
  public static func createOperationalCertificate(_ a: any MTRKeypair, signingCertificate: Data, operationalPublicKey: SecKey, fabricID: NSNumber, nodeID: NSNumber, caseAuthenticatedTags: Set<NSNumber>? = nil, validityPeriod: DateInterval) throws -> Data { throw _unavailable() }
  public static func createRootCertificate(_ a: any MTRKeypair, issuerID: NSNumber? = nil, fabricID: NSNumber? = nil) throws -> Data { throw _unavailable() }
  public static func createRootCertificate(_ a: any MTRKeypair, issuerID: NSNumber? = nil, fabricID: NSNumber? = nil, validityPeriod: DateInterval) throws -> Data { throw _unavailable() }
  public static func generateCertificateSigningRequest(_ a: any MTRKeypair) throws -> Data { throw _unavailable() }
  public static func generateIntermediateCertificate(_ a: any MTRKeypair, rootCertificate: Data, intermediatePublicKey: SecKey, issuerId: NSNumber? = nil, fabricId: NSNumber? = nil) throws -> Data { throw _unavailable() }
  public static func generateOperationalCertificate(_ a: any MTRKeypair, signingCertificate: Data, operationalPublicKey: SecKey, fabricId: NSNumber, nodeId: NSNumber, caseAuthenticatedTags: [NSNumber]? = nil) throws -> Data { throw _unavailable() }
  public static func generateRootCertificate(_ a: any MTRKeypair, issuerId: NSNumber? = nil, fabricId: NSNumber? = nil) throws -> Data { throw _unavailable() }
  public static func isCertificate(_ a: Data, equalTo: Data) -> Bool { false }
  public static func keypair(_ a: any MTRKeypair, matchesCertificate: Data) -> Bool { false }
  public static func publicKey(fromCSR: Data) throws -> Data { throw _unavailable() }
}
open class MTRManualSetupPayloadParser: NSObject, @unchecked Sendable {
  public convenience init(decimalStringRepresentation: String) { self.init() }
  open func populatePayload() throws -> MTRSetupPayload { throw _unavailable() }
}
// typealias MTRAsyncCallbackReadyHandler
// typealias MTRCSRDERBytes
// typealias MTRCertificateDERBytes
// typealias MTRCertificateTLVBytes
// typealias MTRDeviceControllerGetterHandler
// typealias MTRDeviceOpenCommissioningWindowHandler
// typealias MTRDeviceReportHandler
// typealias MTRDeviceResponseHandler
// typealias MTRDeviceResubscriptionScheduledHandler
// typealias MTRStatusCompletion
// typealias MTRSubscriptionEstablishedHandler
// typealias MTRTLVBytes
// typealias MTRValuesHandler
// typealias MTRXPCConnectBlock
// typealias ResponseHandler
// typealias StatusCompletion
// typealias SubscriptionEstablishedHandler
// typealias MTRDeviceConnectionCallback
// typealias MTRNOCChainGenerationCompleteHandler
public struct MTRDiscoveryCapabilities: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let BLE = MTRDiscoveryCapabilities(rawValue: 1 << 0)
  public static let allMask = MTRDiscoveryCapabilities(rawValue: 1 << 1)
  public static let onNetwork = MTRDiscoveryCapabilities(rawValue: 1 << 2)
  public static let softAP = MTRDiscoveryCapabilities(rawValue: 1 << 3)
}
public struct MTRFanControlRockSupportMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let rockLeftRight = MTRFanControlRockSupportMask(rawValue: 1 << 0)
  public static let rockRound = MTRFanControlRockSupportMask(rawValue: 1 << 1)
  public static let rockUpDown = MTRFanControlRockSupportMask(rawValue: 1 << 2)
}
public struct MTRFanControlWindSettingMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let naturalWind = MTRFanControlWindSettingMask(rawValue: 1 << 0)
  public static let sleepWind = MTRFanControlWindSettingMask(rawValue: 1 << 1)
}
public struct MTRFanControlWindSupportMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let naturalWind = MTRFanControlWindSupportMask(rawValue: 1 << 0)
  public static let sleepWind = MTRFanControlWindSupportMask(rawValue: 1 << 1)
}
public struct MTRInteractionError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "MTRInteractionErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var busy: MTRInteractionError.Code { .busy }
  public static var constraintError: MTRInteractionError.Code { .constraintError }
  public static var dataVersionMismatch: MTRInteractionError.Code { .dataVersionMismatch }
  public static var failsafeRequired: MTRInteractionError.Code { .failsafeRequired }
  public static var failure: MTRInteractionError.Code { .failure }
  public static var invalidAction: MTRInteractionError.Code { .invalidAction }
  public static var invalidCommand: MTRInteractionError.Code { .invalidCommand }
  public static var invalidDataType: MTRInteractionError.Code { .invalidDataType }
  public static var invalidInState: MTRInteractionError.Code { .invalidInState }
  public static var invalidSubscription: MTRInteractionError.Code { .invalidSubscription }
  public static var needsTimedInteraction: MTRInteractionError.Code { .needsTimedInteraction }
  public static var noCommandResponse: MTRInteractionError.Code { .noCommandResponse }
  public static var noUpstreamSubscription: MTRInteractionError.Code { .noUpstreamSubscription }
  public static var notFound: MTRInteractionError.Code { .notFound }
  public static var pathsExhausted: MTRInteractionError.Code { .pathsExhausted }
  public static var resourceExhausted: MTRInteractionError.Code { .resourceExhausted }
  public static var timedRequestMismatch: MTRInteractionError.Code { .timedRequestMismatch }
  public static var timeout: MTRInteractionError.Code { .timeout }
  public static var unreportableAttribute: MTRInteractionError.Code { .unreportableAttribute }
  public static var unsupportedAccess: MTRInteractionError.Code { .unsupportedAccess }
  public static var unsupportedAttribute: MTRInteractionError.Code { .unsupportedAttribute }
  public static var unsupportedCluster: MTRInteractionError.Code { .unsupportedCluster }
  public static var unsupportedCommand: MTRInteractionError.Code { .unsupportedCommand }
  public static var unsupportedEndpoint: MTRInteractionError.Code { .unsupportedEndpoint }
  public static var unsupportedEvent: MTRInteractionError.Code { .unsupportedEvent }
  public static var unsupportedRead: MTRInteractionError.Code { .unsupportedRead }
  public static var unsupportedWrite: MTRInteractionError.Code { .unsupportedWrite }
  public static var accessRestricted: MTRInteractionError.Code { .accessRestricted }
}
extension MTRInteractionError { public enum Code: Int, Sendable {
  case busy
  case constraintError
  case dataVersionMismatch
  case failsafeRequired
  case failure
  case invalidAction
  case invalidCommand
  case invalidDataType
  case invalidInState
  case invalidSubscription
  case needsTimedInteraction
  case noCommandResponse
  case noUpstreamSubscription
  case notFound
  case pathsExhausted
  case resourceExhausted
  case timedRequestMismatch
  case timeout
  case unreportableAttribute
  case unsupportedAccess
  case unsupportedAttribute
  case unsupportedCluster
  case unsupportedCommand
  case unsupportedEndpoint
  case unsupportedEvent
  case unsupportedRead
  case unsupportedWrite
  case accessRestricted
} }
public struct MTRNetworkCommissioningWiFiSecurity: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let WEP = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 0)
  public static let unencrypted = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 1)
  public static let wepPersonal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 2)
  public static let wpa2Personal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 3)
  public static let wpa3Personal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 4)
  public static let wpaPersonal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 5)
}
public enum MTRAccessControlChangeType: UInt8, Sendable {
  case added
  case changed
  case removed
}
public enum MTRAccessControlEntryPrivilege: UInt8, Sendable {
  case administer
  case manage
  case operate
  case proxyView
  case view
}
public enum MTRAccessControlPrivilege: UInt8, Sendable {
  case administer
  case manage
  case operate
  case proxyView
  case view
}
public enum MTRAdministratorCommissioningStatusCode: UInt8, Sendable {
  case busy
  case pakeParameterError
  case windowNotOpen
}
public enum MTRAudioOutputOutputType: UInt8, Sendable {
  case BT
  case HDMI
  case headphone
  case `internal`
  case optical
  case other
  public static var bt: MTRAudioOutputOutputType { .BT }
  public static var hdmi: MTRAudioOutputOutputType { .BT }
}
public enum MTRBasicInformationColor: UInt8, Sendable {
  case aqua
  case black
  case blue
  case brass
  case chrome
  case copper
  case fuchsia
  case gold
  case gray
  case green
  case lime
  case maroon
  case navy
  case nickel
  case olive
  case purple
  case red
  case silver
  case teal
  case white
  case yellow
}
public enum MTRBasicInformationProductFinish: UInt8, Sendable {
  case fabric
  case matte
  case other
  case polished
  case rugged
  case satin
}
public enum MTRBridgedDeviceBasicInformationColor: UInt8, Sendable {
  case aqua
  case black
  case blue
  case brass
  case chrome
  case copper
  case fuchsia
  case gold
  case gray
  case green
  case lime
  case maroon
  case navy
  case nickel
  case olive
  case purple
  case red
  case silver
  case teal
  case white
  case yellow
}
public enum MTRBridgedDeviceBasicInformationProductFinish: UInt8, Sendable {
  case fabric
  case matte
  case other
  case polished
  case rugged
  case satin
}
public enum MTRChannelLineupInfoType: UInt8, Sendable {
  case MSO
  public static var mso: MTRChannelLineupInfoType { .MSO }
}
public enum MTRCommandIDType: UInt32, Sendable {
  case MTRClusterActionsCommandDisableActionID
  case MTRClusterActionsCommandDisableActionWithDurationID
  case MTRClusterActionsCommandEnableActionWithDurationID
  case MTRClusterBasicCommandMfgSpecificPingID
  case MTRClusterColorControlCommandColorLoopSetID
  case MTRClusterColorControlCommandEnhancedMoveToHueAndSaturationID
  case MTRClusterColorControlCommandMoveColorTemperatureID
  case MTRClusterColorControlCommandStepColorTemperatureID
  case MTRClusterColorControlCommandStopMoveStepID
  case MTRClusterDoorLockCommandClearCredentialID
  case MTRClusterDoorLockCommandClearHolidayScheduleID
  case MTRClusterDoorLockCommandClearUserID
  case MTRClusterDoorLockCommandClearWeekDayScheduleID
  case MTRClusterDoorLockCommandClearYearDayScheduleID
  case MTRClusterDoorLockCommandGetCredentialStatusID
  case MTRClusterDoorLockCommandGetCredentialStatusResponseID
  case MTRClusterDoorLockCommandGetHolidayScheduleID
  case MTRClusterDoorLockCommandGetUserID
  case MTRClusterDoorLockCommandGetUserResponseID
  case MTRClusterDoorLockCommandGetWeekDayScheduleID
  case MTRClusterDoorLockCommandGetYearDayScheduleID
  case MTRClusterDoorLockCommandSetCredentialID
  case MTRClusterDoorLockCommandSetCredentialResponseID
  case MTRClusterDoorLockCommandSetHolidayScheduleID
  case MTRClusterDoorLockCommandSetUserID
  case MTRClusterDoorLockCommandSetYearDayScheduleID
  case MTRClusterGroupsCommandAddGroupIfIdentifyingID
  case MTRClusterGroupsCommandGetGroupMembershipID
  case MTRClusterGroupsCommandRemoveAllGroupsID
  case MTRClusterGroupsCommandRemoveGroupID
  case MTRClusterGroupsCommandViewGroupID
  case MTRClusterIdentifyCommandIdentifyID
  case MTRClusterIdentifyCommandTriggerEffectID
  case MTRClusterLevelControlCommandMoveToClosestFrequencyID
  case MTRClusterLevelControlCommandStepWithOnOffID
  case MTRClusterLevelControlCommandStopWithOnOffID
  case MTRClusterOnOffCommandOnWithRecallGlobalSceneID
  case MTRClusterOnOffCommandOnWithTimedOffID
  case MTRClusterTestClusterCommandTestEmitTestEventRequestID
  case MTRClusterTestClusterCommandTestEmitTestFabricScopedEventRequestID
  case clusterBridgedDeviceBasicInformationCommandKeepActiveID
  case clusterDoorLockCommandClearAliroReaderConfigID
  case clusterDoorLockCommandSetAliroReaderConfigID
  case clusterDoorLockCommandUnboltDoorID
  case clusterThermostatCommandAtomicRequestID
  case clusterThermostatCommandAtomicResponseID
  public static var MTRClusterAccountLoginCommandGetSetupPINID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAccountLoginCommandGetSetupPINResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAccountLoginCommandLoginID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAccountLoginCommandLogoutID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandEnableActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandInstantActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandInstantActionWithTransitionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandPauseActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandPauseActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandResumeActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandStartActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandStartActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterActionsCommandStopActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAdministratorCommissioningCommandOpenBasicCommissioningWindowID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAdministratorCommissioningCommandOpenCommissioningWindowID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAdministratorCommissioningCommandRevokeCommissioningID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterApplicationLauncherCommandHideAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterApplicationLauncherCommandLaunchAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterApplicationLauncherCommandLauncherResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterApplicationLauncherCommandStopAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAudioOutputCommandRenameOutputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterAudioOutputCommandSelectOutputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterBarrierControlCommandBarrierControlGoToPercentID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterBarrierControlCommandBarrierControlStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterChannelCommandChangeChannelByNumberID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterChannelCommandChangeChannelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterChannelCommandChangeChannelResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterChannelCommandSkipChannelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandEnhancedMoveHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandEnhancedMoveToHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandEnhancedStepHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveToColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveToColorTemperatureID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveToHueAndSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveToHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandMoveToSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandStepColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandStepHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterColorControlCommandStepSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterContentLauncherCommandLaunchContentID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterContentLauncherCommandLaunchResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterContentLauncherCommandLaunchURLID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDiagnosticLogsCommandRetrieveLogsRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDiagnosticLogsCommandRetrieveLogsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandGetHolidayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandGetWeekDayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandGetYearDayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandLockDoorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandSetWeekDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandUnlockDoorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterDoorLockCommandUnlockWithTimeoutID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterElectricalMeasurementCommandGetMeasurementProfileCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterElectricalMeasurementCommandGetMeasurementProfileResponseCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterElectricalMeasurementCommandGetProfileInfoCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterElectricalMeasurementCommandGetProfileInfoResponseCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterEthernetNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandArmFailSafeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandArmFailSafeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandCommissioningCompleteID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandCommissioningCompleteResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandSetRegulatoryConfigID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralCommissioningCommandSetRegulatoryConfigResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGeneralDiagnosticsCommandTestEventTriggerID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetReadAllIndicesID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetReadAllIndicesResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetReadID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetReadResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetRemoveID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupKeyManagementCommandKeySetWriteID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupsCommandAddGroupID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupsCommandAddGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupsCommandGetGroupMembershipResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupsCommandRemoveGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterGroupsCommandViewGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterKeypadInputCommandSendKeyID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterKeypadInputCommandSendKeyResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandMoveID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandMoveToLevelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandMoveToLevelWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandMoveWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandStepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLevelControlCommandStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterLowPowerCommandSleepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaInputCommandHideInputStatusID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaInputCommandRenameInputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaInputCommandSelectInputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaInputCommandShowInputStatusID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandFastForwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandNextID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandPauseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandPlayID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandPlaybackResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandPreviousID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandRewindID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandSeekID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandSkipBackwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandSkipForwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandStartOverID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterMediaPlaybackCommandStopPlaybackID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterModeSelectCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandAddOrUpdateThreadNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandAddOrUpdateWiFiNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandConnectNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandConnectNetworkResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandNetworkConfigResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandRemoveNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandReorderNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandScanNetworksID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterNetworkCommissioningCommandScanNetworksResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOnOffCommandOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOnOffCommandOffWithEffectID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOnOffCommandOnID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOnOffCommandToggleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandAddNOCID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandAddTrustedRootCertificateID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandAttestationRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandAttestationResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandCSRRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandCSRResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandCertificateChainRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandCertificateChainResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandNOCResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandRemoveFabricID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandUpdateFabricLabelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOperationalCredentialsCommandUpdateNOCID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateProviderCommandApplyUpdateRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateProviderCommandApplyUpdateResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateProviderCommandNotifyUpdateAppliedID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateProviderCommandQueryImageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateProviderCommandQueryImageResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterOtaSoftwareUpdateRequestorCommandAnnounceOtaProviderID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterSoftwareDiagnosticsCommandResetWatermarksID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTargetNavigatorCommandNavigateTargetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTargetNavigatorCommandNavigateTargetResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandBooleanResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandSimpleStructEchoRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandSimpleStructResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestAddArgumentsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestAddArgumentsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestComplexNullableOptionalRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestComplexNullableOptionalResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestEmitTestEventResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestEmitTestFabricScopedEventResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestEnumsRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestEnumsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestListInt8UArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestListInt8UReverseRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestListInt8UReverseResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestListNestedStructListArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestListStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestNestedStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestNestedStructListArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestNotHandledID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestNullableOptionalRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestNullableOptionalResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestSimpleArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestSimpleArgumentResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestSimpleOptionalArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestSpecificID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestSpecificResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestStructArrayArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestStructArrayArgumentResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTestUnknownCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTestClusterCommandTimedInvokeRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThermostatCommandClearWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThermostatCommandGetWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThermostatCommandGetWeeklyScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThermostatCommandSetWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThermostatCommandSetpointRaiseLowerID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterThreadNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterTimeSynchronizationCommandSetUtcTimeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWiFiNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandDownOrCloseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandGoToLiftPercentageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandGoToLiftValueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandGoToTiltPercentageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandGoToTiltValueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandStopMotionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var MTRClusterWindowCoveringCommandUpOrOpenID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccountLoginCommandGetSetupPINID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccountLoginCommandGetSetupPINResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccountLoginCommandLoginID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccountLoginCommandLogoutID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandDisableActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandDisableActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandEnableActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandEnableActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandInstantActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandInstantActionWithTransitionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandPauseActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandPauseActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandResumeActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandStartActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandStartActionWithDurationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActionsCommandStopActionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterActivatedCarbonFilterMonitoringCommandResetConditionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAdministratorCommissioningCommandOpenBasicCommissioningWindowID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAdministratorCommissioningCommandOpenCommissioningWindowID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAdministratorCommissioningCommandRevokeCommissioningID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterApplicationLauncherCommandHideAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterApplicationLauncherCommandLaunchAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterApplicationLauncherCommandLauncherResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterApplicationLauncherCommandStopAppID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAudioOutputCommandRenameOutputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAudioOutputCommandSelectOutputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterBarrierControlCommandBarrierControlGoToPercentID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterBarrierControlCommandBarrierControlStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterBooleanStateConfigurationCommandEnableDisableAlarmID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterBooleanStateConfigurationCommandSuppressAlarmID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandChangeChannelByNumberID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandChangeChannelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandChangeChannelResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandSkipChannelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandColorLoopSetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandEnhancedMoveHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandEnhancedMoveToHueAndSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandEnhancedMoveToHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandEnhancedStepHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveColorTemperatureID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveToColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveToColorTemperatureID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveToHueAndSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveToHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandMoveToSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandStepColorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandStepColorTemperatureID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandStepHueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandStepSaturationID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterColorControlCommandStopMoveStepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterContentLauncherCommandLaunchContentID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterContentLauncherCommandLaunchURLID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterContentLauncherCommandLauncherResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDiagnosticLogsCommandRetrieveLogsRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDiagnosticLogsCommandRetrieveLogsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandClearCredentialID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandClearHolidayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandClearUserID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandClearWeekDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandClearYearDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetCredentialStatusID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetCredentialStatusResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetHolidayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetHolidayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetUserID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetUserResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetWeekDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetWeekDayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetYearDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandGetYearDayScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandLockDoorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetCredentialID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetCredentialResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetHolidayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetUserID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetWeekDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandSetYearDayScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandUnlockDoorID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDoorLockCommandUnlockWithTimeoutID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterElectricalMeasurementCommandGetMeasurementProfileCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterElectricalMeasurementCommandGetMeasurementProfileResponseCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterElectricalMeasurementCommandGetProfileInfoCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterElectricalMeasurementCommandGetProfileInfoResponseCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEthernetNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterFanControlCommandStepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandArmFailSafeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandArmFailSafeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandCommissioningCompleteID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandCommissioningCompleteResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandSetRegulatoryConfigID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralCommissioningCommandSetRegulatoryConfigResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralDiagnosticsCommandTestEventTriggerID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetReadAllIndicesID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetReadAllIndicesResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetReadID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetReadResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetRemoveID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupKeyManagementCommandKeySetWriteID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandAddGroupID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandAddGroupIfIdentifyingID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandAddGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandGetGroupMembershipID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandGetGroupMembershipResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandRemoveAllGroupsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandRemoveGroupID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandRemoveGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandViewGroupID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGroupsCommandViewGroupResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterHEPAFilterMonitoringCommandResetConditionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterIdentifyCommandIdentifyID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterIdentifyCommandTriggerEffectID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterKeypadInputCommandSendKeyID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterKeypadInputCommandSendKeyResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandMoveID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandMoveToClosestFrequencyID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandMoveToLevelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandMoveToLevelWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandMoveWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandStepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandStepWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLevelControlCommandStopWithOnOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLowPowerCommandSleepID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaInputCommandHideInputStatusID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaInputCommandRenameInputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaInputCommandSelectInputID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaInputCommandShowInputStatusID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandFastForwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandNextID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandPauseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandPlayID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandPlaybackResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandPreviousID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandRewindID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandSeekID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandSkipBackwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandSkipForwardID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandStartOverID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterModeSelectCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandAddOrUpdateThreadNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandAddOrUpdateWiFiNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandConnectNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandConnectNetworkResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandNetworkConfigResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandRemoveNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandReorderNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandScanNetworksID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterNetworkCommissioningCommandScanNetworksResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateProviderCommandApplyUpdateRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateProviderCommandApplyUpdateResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateProviderCommandNotifyUpdateAppliedID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateProviderCommandQueryImageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateProviderCommandQueryImageResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOTASoftwareUpdateRequestorCommandAnnounceOTAProviderID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandOffWithEffectID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandOnID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandOnWithRecallGlobalSceneID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandOnWithTimedOffID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOnOffCommandToggleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandAddNOCID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandAddTrustedRootCertificateID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandAttestationRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandAttestationResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandCSRRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandCSRResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandCertificateChainRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandCertificateChainResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandNOCResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandRemoveFabricID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandUpdateFabricLabelID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalCredentialsCommandUpdateNOCID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalStateCommandOperationalCommandResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalStateCommandPauseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalStateCommandResumeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalStateCommandStartID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOperationalStateCommandStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCCleanModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCCleanModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCOperationalStateCommandOperationalCommandResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCOperationalStateCommandPauseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCOperationalStateCommandResumeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCRunModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCRunModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterSmokeCOAlarmCommandSelfTestRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterSoftwareDiagnosticsCommandResetWatermarksID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTargetNavigatorCommandNavigateTargetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTargetNavigatorCommandNavigateTargetResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandClearWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandGetWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandGetWeeklyScheduleResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandSetWeeklyScheduleID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandSetpointRaiseLowerID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetUtcTimeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandBooleanResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandSimpleStructEchoRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandSimpleStructResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestAddArgumentsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestAddArgumentsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestComplexNullableOptionalRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestComplexNullableOptionalResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEmitTestEventRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEmitTestEventResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEmitTestFabricScopedEventRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEmitTestFabricScopedEventResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEnumsRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestEnumsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestListInt8UArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestListInt8UReverseRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestListInt8UReverseResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestListNestedStructListArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestListStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestNestedStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestNestedStructListArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestNotHandledID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestNullableOptionalRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestNullableOptionalResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestSimpleArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestSimpleArgumentResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestSimpleOptionalArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestSpecificID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestSpecificResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestStructArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestStructArrayArgumentRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestStructArrayArgumentResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTestUnknownCommandID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterUnitTestingCommandTimedInvokeRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterValveConfigurationAndControlCommandCloseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterValveConfigurationAndControlCommandOpenID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWiFiNetworkDiagnosticsCommandResetCountsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandDownOrCloseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandGoToLiftPercentageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandGoToLiftValueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandGoToTiltPercentageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandGoToTiltValueID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandStopMotionID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWindowCoveringCommandUpOrOpenID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccessControlCommandReviewFabricRestrictionsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterAccessControlCommandReviewFabricRestrictionsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandCancelRecordProgramID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandGetProgramGuideID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandProgramGuideResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterChannelCommandRecordProgramID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterCommissionerControlCommandCommissionNodeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterCommissionerControlCommandRequestCommissioningApprovalID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterCommissionerControlCommandReverseOpenCommissioningWindowID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterContentAppObserverCommandContentAppMessageID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterContentAppObserverCommandContentAppMessageResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandCancelPowerAdjustRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandCancelRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandModifyForecastRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandPauseRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandPowerAdjustRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandRequestConstraintBasedForecastID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandResumeRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementCommandStartTimeAdjustRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDeviceEnergyManagementModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDishwasherAlarmCommandModifyEnabledAlarmsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDishwasherAlarmCommandResetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDishwasherModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterDishwasherModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandClearTargetsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandDisableID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandEnableChargingID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandGetTargetsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandGetTargetsResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandSetTargetsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSECommandStartDiagnosticsID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSEModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterEnergyEVSEModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralDiagnosticsCommandPayloadTestRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralDiagnosticsCommandPayloadTestResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralDiagnosticsCommandTimeSnapshotID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterGeneralDiagnosticsCommandTimeSnapshotResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterICDManagementCommandRegisterClientID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterICDManagementCommandRegisterClientResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterICDManagementCommandStayActiveRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterICDManagementCommandStayActiveResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterICDManagementCommandUnregisterClientID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLaundryWasherModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterLaundryWasherModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandActivateAudioTrackID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandActivateTextTrackID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMediaPlaybackCommandDeactivateTextTrackID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMessagesCommandCancelMessagesRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMessagesCommandPresentMessagesRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMicrowaveOvenControlCommandAddMoreTimeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterMicrowaveOvenControlCommandSetCookingParametersID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOvenCavityOperationalStateCommandOperationalCommandResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOvenCavityOperationalStateCommandStartID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOvenCavityOperationalStateCommandStopID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOvenModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterOvenModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRVCOperationalStateCommandGoHomeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRefrigeratorAndTemperatureControlledCabinetModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterRefrigeratorAndTemperatureControlledCabinetModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterServiceAreaCommandSelectAreasID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterServiceAreaCommandSelectAreasResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterServiceAreaCommandSkipAreaID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterServiceAreaCommandSkipAreaResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTemperatureControlCommandSetTemperatureID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandSetActivePresetRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThermostatCommandSetActiveScheduleRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadBorderRouterManagementCommandDatasetResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadBorderRouterManagementCommandGetActiveDatasetRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadBorderRouterManagementCommandGetPendingDatasetRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadBorderRouterManagementCommandSetActiveDatasetRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadBorderRouterManagementCommandSetPendingDatasetRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadNetworkDirectoryCommandAddNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadNetworkDirectoryCommandGetOperationalDatasetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadNetworkDirectoryCommandOperationalDatasetResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterThreadNetworkDirectoryCommandRemoveNetworkID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetDSTOffsetID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetDefaultNTPID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetTimeZoneID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetTimeZoneResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetTrustedTimeSourceID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterTimeSynchronizationCommandSetUTCTimeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWaterHeaterManagementCommandBoostID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWaterHeaterManagementCommandCancelBoostID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWaterHeaterModeCommandChangeToModeID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWaterHeaterModeCommandChangeToModeResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWiFiNetworkManagementCommandNetworkPassphraseRequestID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
  public static var clusterWiFiNetworkManagementCommandNetworkPassphraseResponseID: MTRCommandIDType { .MTRClusterActionsCommandDisableActionID }
}
public enum MTRCommissioningFlow: UInt, Sendable {
  case custom
  case invalid
  case standard
  case userActionRequired
}
public enum MTRCommissioningStatus: Int, Sendable {
  case discoveringMoreDevices
  case failed
  case success
  case unknown
}
public enum MTRDeviceState: UInt, Sendable {
  case reachable
  case unknown
  case unreachable
}
public enum MTRDiagnosticLogsIntent: UInt8, Sendable {
  case crashLogs
  case endUserSupport
  case networkDiag
}
public enum MTRDiagnosticLogsLogsIntent: UInt8, Sendable {
  case crashLogs
  case endUserSupport
  case networkDiag
}
public enum MTRDiagnosticLogsLogsTransferProtocol: UInt8, Sendable {
  case BDX
  case responsePayload
}
public enum MTRDiagnosticLogsTransferProtocol: UInt8, Sendable {
  case BDX
  case responsePayload
}
public enum MTRDoorLockDlAlarmCode: UInt8, Sendable {
  case doorAjar
  case doorForcedOpen
  case forcedUser
  case frontEsceutcheonRemoved
  case lockFactoryReset
  case lockJammed
  case lockRadioPowerCycled
  case wrongCodeEntryLimit
}
public enum MTRDoorLockDlCredentialRule: UInt8, Sendable {
  case single
  case tri
}
public enum MTRDoorLockDlCredentialType: UInt8, Sendable {
  case PIN
  case RFID
  case face
  case fingerVein
  case fingerprint
  case programmingPIN
}
public enum MTRDoorLockDlDataOperationType: UInt8, Sendable {
  case add
  case clear
  case modify
}
public enum MTRDoorLockDlLockOperationType: UInt8, Sendable {
  case forcedUserEvent
  case lock
  case nonAccessUserEvent
  case unlock
}
public enum MTRDoorLockDlOperationError: UInt8, Swift.Error, Sendable {
  case disabledUserDenied
  case insufficientBattery
  case invalidCredential
  case restricted
  case unspecified
}
public enum MTRDoorLockDlOperationSource: UInt8, Sendable {
  case RFID
  case auto
  case biometric
  case button
  case keypad
  case manual
  case proprietaryRemote
  case remote
  case schedule
  case unspecified
}
public enum MTRDoorLockDlUserType: UInt8, Sendable {
  case disposableUser
  case expiringUser
  case forcedUser
  case nonAccessUser
  case programmingUser
  case remoteOnlyUser
  case scheduleRestrictedUser
  case unrestrictedUser
  case weekDayScheduleUser
  case yearDayScheduleUser
}
public enum MTRDoorLockOperationEventCode: UInt8, Sendable {
  case autoLock
  case keyLock
  case keyUnlock
  case lock
  case lockInvalidPinOrId
  case lockInvalidSchedule
  case manualLock
  case manualUnlock
  case oneTouchLock
  case scheduleLock
  case scheduleUnlock
  case unknownOrMfgSpecific
  case unlock
  case unlockInvalidPinOrId
  case unlockInvalidSchedule
}
public enum MTRDoorLockProgrammingEventCode: UInt8, Sendable {
  case idAdded
  case idDeleted
  case masterCodeChanged
  case pinAdded
  case pinChanged
  case pinDeleted
  case unknownOrMfgSpecific
}
public enum MTREthernetNetworkDiagnosticsPHYRate: UInt8, Sendable {
  case rate100G
  case rate100M
  case rate10G
  case rate10M
  case rate1G
  case rate200G
  case rate25G
  case rate400G
  case rate40G
  case rate5G
}
public enum MTREthernetNetworkDiagnosticsPHYRateType: UInt8, Sendable {
  case type1000M
  case type100G
  case type100M
  case type10G
  case type10M
  case type200G
  case type25G
  case type400G
  case type40G
  case type5G
}
public enum MTREventIDType: UInt32, Sendable {
  case MTRClusterAccessControlEventAccessControlEntryChangedID
  case MTRClusterAccessControlEventAccessControlExtensionChangedID
  case MTRClusterBasicEventReachableChangedID
  case MTRClusterPumpConfigurationAndControlEventAirDetectionID
  case MTRClusterPumpConfigurationAndControlEventElectronicFatalFailureID
  case MTRClusterPumpConfigurationAndControlEventElectronicNonFatalFailureID
  case MTRClusterPumpConfigurationAndControlEventGeneralFaultID
  case MTRClusterPumpConfigurationAndControlEventLeakageID
  case MTRClusterPumpConfigurationAndControlEventTurbineOperationID
  case MTRClusterSwitchEventMultiPressCompleteID
  case MTRClusterSwitchEventMultiPressOngoingID
  case clusterSmokeCOAlarmEventAllClearID
  case clusterSmokeCOAlarmEventInterconnectCOAlarmID
  case clusterSmokeCOAlarmEventInterconnectSmokeAlarmID
  case clusterSmokeCOAlarmEventMuteEndedID
  case clusterAccessControlEventFabricRestrictionReviewUpdateID
  case clusterBridgedDeviceBasicInformationEventActiveChangedID
  case clusterTimeSynchronizationEventMissingTrustedTimeSourceID
  public static var MTRClusterPumpConfigurationAndControlEventElectronicTemperatureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventPumpBlockedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventPumpMotorFatalFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventSensorFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSwitchEventLongReleaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBasicEventLeaveID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterActionsEventActionFailedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterActionsEventStateChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBasicEventShutDownID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBasicEventStartUpID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBooleanStateEventStateChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBridgedDeviceBasicEventLeaveID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBridgedDeviceBasicEventReachableChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBridgedDeviceBasicEventShutDownID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterBridgedDeviceBasicEventStartUpID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterDoorLockEventDoorLockAlarmID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterDoorLockEventDoorStateChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterDoorLockEventLockOperationErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterDoorLockEventLockOperationID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterDoorLockEventLockUserChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterGeneralDiagnosticsEventBootReasonID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterGeneralDiagnosticsEventHardwareFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterGeneralDiagnosticsEventNetworkFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterGeneralDiagnosticsEventRadioFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterOtaSoftwareUpdateRequestorEventDownloadErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterOtaSoftwareUpdateRequestorEventStateTransitionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterOtaSoftwareUpdateRequestorEventVersionAppliedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventDryRunningID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventMotorTemperatureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventPowerMissingPhaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventSupplyVoltageHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventSupplyVoltageLowID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventSystemPressureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterPumpConfigurationAndControlEventSystemPressureLowID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSoftwareDiagnosticsEventSoftwareFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSwitchEventInitialPressID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSwitchEventLongPressID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSwitchEventShortReleaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterSwitchEventSwitchLatchedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterTestClusterEventTestEventID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterTestClusterEventTestFabricScopedEventID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterThreadNetworkDiagnosticsEventConnectionStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterThreadNetworkDiagnosticsEventNetworkFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterWiFiNetworkDiagnosticsEventAssociationFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterWiFiNetworkDiagnosticsEventConnectionStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var MTRClusterWiFiNetworkDiagnosticsEventDisconnectionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterAccessControlEventAccessControlEntryChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterAccessControlEventAccessControlExtensionChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterActionsEventActionFailedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterActionsEventStateChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBasicInformationEventLeaveID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBasicInformationEventReachableChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBasicInformationEventShutDownID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBasicInformationEventStartUpID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBooleanStateConfigurationEventAlarmsStateChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBooleanStateConfigurationEventSensorFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBooleanStateEventStateChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBridgedDeviceBasicInformationEventLeaveID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBridgedDeviceBasicInformationEventReachableChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBridgedDeviceBasicInformationEventShutDownID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterBridgedDeviceBasicInformationEventStartUpID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDoorLockEventDoorLockAlarmID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDoorLockEventDoorStateChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDoorLockEventLockOperationErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDoorLockEventLockOperationID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDoorLockEventLockUserChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterElectricalEnergyMeasurementEventCumulativeEnergyMeasuredID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterElectricalEnergyMeasurementEventPeriodicEnergyMeasuredID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterElectricalPowerMeasurementEventMeasurementPeriodRangesID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterGeneralDiagnosticsEventBootReasonID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterGeneralDiagnosticsEventHardwareFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterGeneralDiagnosticsEventNetworkFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterGeneralDiagnosticsEventRadioFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOTASoftwareUpdateRequestorEventDownloadErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOTASoftwareUpdateRequestorEventStateTransitionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOTASoftwareUpdateRequestorEventVersionAppliedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOperationalStateEventOperationCompletionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOperationalStateEventOperationalErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPowerSourceEventBatChargeFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPowerSourceEventBatFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPowerSourceEventWiredFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventAirDetectionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventDryRunningID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventElectronicFatalFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventElectronicNonFatalFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventElectronicTemperatureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventGeneralFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventLeakageID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventMotorTemperatureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventPowerMissingPhaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventPumpBlockedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventPumpMotorFatalFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventSensorFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventSupplyVoltageHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventSupplyVoltageLowID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventSystemPressureHighID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventSystemPressureLowID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterPumpConfigurationAndControlEventTurbineOperationID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterRVCOperationalStateEventOperationCompletionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterRVCOperationalStateEventOperationalErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventAlarmMutedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventCOAlarmID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventEndOfServiceID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventHardwareFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventLowBatteryID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventSelfTestCompleteID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSmokeCOAlarmEventSmokeAlarmID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSoftwareDiagnosticsEventSoftwareFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventInitialPressID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventLongPressID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventLongReleaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventMultiPressCompleteID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventMultiPressOngoingID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventShortReleaseID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterSwitchEventSwitchLatchedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterThreadNetworkDiagnosticsEventConnectionStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterThreadNetworkDiagnosticsEventNetworkFaultChangeID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterUnitTestingEventTestEventID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterUnitTestingEventTestFabricScopedEventID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterValveConfigurationAndControlEventValveFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterValveConfigurationAndControlEventValveStateChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterWiFiNetworkDiagnosticsEventAssociationFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterWiFiNetworkDiagnosticsEventConnectionStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterWiFiNetworkDiagnosticsEventDisconnectionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterAccountLoginEventLoggedOutID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterCommissionerControlEventCommissioningRequestResultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDeviceEnergyManagementEventPausedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDeviceEnergyManagementEventPowerAdjustEndID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDeviceEnergyManagementEventPowerAdjustStartID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDeviceEnergyManagementEventResumedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterDishwasherAlarmEventNotifyID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventEVConnectedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventEVNotDetectedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventEnergyTransferStartedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventEnergyTransferStoppedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventFaultID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterEnergyEVSEEventRFIDID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterMediaPlaybackEventStateChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterMessagesEventMessageCompleteID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterMessagesEventMessagePresentedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterMessagesEventMessageQueuedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOccupancySensingEventOccupancyChangedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOvenCavityOperationalStateEventOperationCompletionID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterOvenCavityOperationalStateEventOperationalErrorID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterRefrigeratorAlarmEventNotifyID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterTargetNavigatorEventTargetUpdatedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterTimeSynchronizationEventDSTStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterTimeSynchronizationEventDSTTableEmptyID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterTimeSynchronizationEventTimeFailureID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterTimeSynchronizationEventTimeZoneStatusID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterWaterHeaterManagementEventBoostEndedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
  public static var clusterWaterHeaterManagementEventBoostStartedID: MTREventIDType { .MTRClusterAccessControlEventAccessControlEntryChangedID }
}
public enum MTREventPriority: UInt, Sendable {
  case critical
  case debug
  case info
}
public enum MTREventTimeType: UInt, Sendable {
  case systemUpTime
  case timestampDate
}
public enum MTRFanControlFanModeSequenceType: UInt8, Sendable {
  case offLowHigh
  case offLowHighAuto
  case offLowMedHigh
  case offLowMedHighAuto
  case offOn
  case offOnAuto
}
public enum MTRFanControlFanModeType: UInt8, Sendable {
  case auto
  case high
  case low
  case medium
  case off
  case on
  case smart
}
public enum MTRGeneralCommissioningCommissioningError: UInt8, Swift.Error, Sendable {
  case OK
  case busyWithOtherAdmin
  case invalidAuthentication
  case noFailSafe
  case valueOutsideRange
  public static var ok: MTRGeneralCommissioningCommissioningError { .OK }
}
public enum MTRGeneralCommissioningRegulatoryLocationType: UInt8, Sendable {
  case indoor
  case indoorOutdoor
  case outdoor
}
public enum MTRGeneralDiagnosticsBootReason: UInt8, Sendable {
  case brownOutReset
  case hardwareWatchdogReset
  case powerOnReboot
  case softwareReset
  case softwareUpdateCompleted
  case softwareWatchdogReset
  case unspecified
}
public enum MTRGeneralDiagnosticsBootReasonType: UInt8, Sendable {
  case brownOutReset
  case hardwareWatchdogReset
  case powerOnReboot
  case softwareReset
  case softwareUpdateCompleted
  case softwareWatchdogReset
  case unspecified
}
public enum MTRGeneralDiagnosticsHardwareFault: UInt8, Sendable {
  case audioOutputFault
  case nonResettableOverTemp
  case nonVolatileMemoryError
  case powerSource
  case radio
  case resettableOverTemp
  case sensor
  case tamperDetected
  case unspecified
  case userInterfaceFault
  case visualDisplayFault
}
public enum MTRGeneralDiagnosticsHardwareFaultType: UInt8, Sendable {
  case audioOutputFault
  case nonResettableOverTemp
  case nonVolatileMemoryError
  case powerSource
  case radio
  case resettableOverTemp
  case sensor
  case tamperDetected
  case unspecified
  case userInterfaceFault
  case visualDisplayFault
}
public enum MTRGeneralDiagnosticsInterfaceType: UInt8, Sendable {
  case cellular
  case ethernet
  case thread
  case unspecified
  case wiFi
}
public enum MTRGeneralDiagnosticsNetworkFault: UInt8, Sendable {
  case connectionFailed
  case hardwareFailure
  case networkJammed
  case unspecified
}
public enum MTRGeneralDiagnosticsNetworkFaultType: UInt8, Sendable {
  case connectionFailed
  case hardwareFailure
  case networkJammed
  case unspecified
}
public enum MTRGeneralDiagnosticsRadioFault: UInt8, Sendable {
  case bleFault
  case cellularFault
  case ethernetFault
  case nfcFault
  case threadFault
  case unspecified
  case wiFiFault
}
public enum MTRGeneralDiagnosticsRadioFaultType: UInt8, Sendable {
  case bleFault
  case cellularFault
  case ethernetFault
  case nfcFault
  case threadFault
  case unspecified
  case wiFiFault
}
public enum MTRGroupKeyManagementGroupKeySecurityPolicy: UInt8, Sendable {
  case cacheAndSync
  case trustFirst
}
public enum MTRIdentifyEffectIdentifier: UInt8, Sendable {
  case blink
  case breathe
  case channelChange
  case finishEffect
  case okay
  case stopEffect
}
public enum MTRIdentifyEffectVariant: UInt8, Sendable {
  case `default`
}
public enum MTRIdentifyType: UInt8, Sendable {
  case actuator
  case audibleBeep
  case display
  case lightOutput
  case none
  case visibleIndicator
  public static var visibleLED: MTRIdentifyType { .none }
  public static var visibleLight: MTRIdentifyType { .none }
}
public enum MTRIlluminanceMeasurementLightSensorType: UInt8, Sendable {
  case CMOS
  case photodiode
}
public enum MTRKeypadInputCecKeyCode: UInt8, Sendable {
  case F5
  case angle
  case backward
  case channelDown
  case channelUp
  case clear
  case contentsMenu
  case data
  case displayInformation
  case dot
  case down
  case eject
  case electronicProgramGuide
  case enter
  case exit
  case f1Blue
  case f2Red
  case f3Green
  case f4Yellow
  case fastForward
  case favoriteMenu
  case forward
  case help
  case initialConfiguration
  case inputSelect
  case left
  case leftDown
  case leftUp
  case mediaContextSensitiveMenu
  case mediaTopMenu
  case mute
  case muteFunction
  case nextFavorite
  case number0OrNumber10
  case number11
  case number12
  case numberEntryMode
  case numbers1
  case numbers2
  case numbers3
  case numbers4
  case numbers5
  case numbers6
  case numbers7
  case numbers8
  case numbers9
  case pageDown
  case pageUp
  case pause
  case pausePlayFunction
  case pauseRecord
  case pauseRecordFunction
  case play
  case playFunction
  case power
  case powerOffFunction
  case powerOnFunction
  case powerToggleFunction
  case previousChannel
  case record
  case recordFunction
  case reserved
  case restoreVolumeFunction
  case rewind
  case right
  case rightDown
  case rightUp
  case rootMenu
  case select
  case selectAudioInputFunction
  case selectAvInputFunction
  case selectBroadcastType
  case selectMediaFunction
  case selectSoundPresentation
  case setupMenu
  case soundSelect
  case stop
  case stopFunction
  case stopRecord
  case subPicture
  case timerProgramming
  case tuneFunction
  case up
  case videoOnDemand
  case volumeDown
  case volumeUp
}
public enum MTRLogType: Int, Sendable {
  case detail
  case error
  case progress
}
public enum MTRMediaInputInputType: UInt8, Sendable {
  case HDMI
  case SCART
  case USB
  case aux
  case coax
  case composite
  case input
  case `internal`
  case line
  case optical
  case other
  case video
  public static var hdmi: MTRMediaInputInputType { .HDMI }
  public static var scart: MTRMediaInputInputType { .HDMI }
  public static var usb: MTRMediaInputInputType { .HDMI }
}
public enum MTRNetworkCommissioningWiFiBand: UInt8, Sendable {
  case band1G
  case band2G4
  case band3G65
  case band5G
  case band60G
  case band6G
}
public enum MTROccupancySensingOccupancySensorType: UInt8, Sendable {
  case PIR
  case physicalContact
  case pirAndUltrasonic
  case ultrasonic
}
public enum MTROnOffDelayedAllOffEffectVariant: UInt8, Sendable {
  case delayedOffFastFade
  case delayedOffSlowFade
  case noFade
  public static var fadeToOffIn0p8Seconds: MTROnOffDelayedAllOffEffectVariant { .delayedOffFastFade }
}
public enum MTROnOffDyingLightEffectVariant: UInt8, Sendable {
  case dyingLightFadeOff
}
public enum MTROnOffEffectIdentifier: UInt8, Sendable {
  case delayedAllOff
  case dyingLight
}
public enum MTROnOffStartUpOnOff: UInt8, Sendable {
  case off
  case on
  case toggle
  public static var togglePreviousOnOff: MTROnOffStartUpOnOff { .off }
}
public enum MTROnboardingPayloadType: UInt, Sendable {
  case NFC
  case manualCode
  case qrCode
}
public enum MTROperationalCredentialsCertificateChainType: UInt8, Sendable {
  case dacCertificate
  case paiCertificate
}
public enum MTROptionalQRCodeInfoType: UInt, Sendable {
  case int32
  case string
  case unknown
}
public enum MTRPowerSourceBatApprovedChemistry: UInt16, Sendable {
  case alkaline
  case leadAcid
  case lithiumCarbonFluoride
  case lithiumChromiumOxide
  case lithiumCobaltOxide
  case lithiumCopperOxide
  case lithiumIon
  case lithiumIonPolymer
  case lithiumIronDisulfide
  case lithiumIronPhosphate
  case lithiumManganeseDioxide
  case lithiumSulfur
  case lithiumThionylChloride
  case lithiumTitanate
  case magnesium
  case mercuryOxide
  case nickelCadmium
  case nickelHydrogen
  case nickelIron
  case nickelMetalHydride
  case nickelOxyhydride
  case nickelZinc
  case silverOxide
  case silverZinc
  case sodiumIon
  case sodiumSulfur
  case unspecified
  case zincAir
  case zincBromide
  case zincCarbon
  case zincCerium
  case zincChloride
  case zincManganeseDioxide
}
public enum MTRPowerSourceBatChargeFault: UInt8, Sendable {
  case ambientTooCold
  case ambientTooHot
  case batteryAbsent
  case batteryOverVoltage
  case batteryTooCold
  case batteryTooHot
  case batteryUnderVoltage
  case chargerOverVoltage
  case chargerUnderVoltage
  case safetyTimeout
  case unspecified
  public static var unspecfied: MTRPowerSourceBatChargeFault { .ambientTooCold }
}
public enum MTRPowerSourceBatChargeLevel: UInt8, Sendable {
  case OK
  case critical
  case warning
  public static var ok: MTRPowerSourceBatChargeLevel { .OK }
}
public enum MTRPowerSourceBatCommonDesignation: UInt16, Sendable {
  case designation10180
  case designation10280
  case designation10440
  case designation12AA
  case designation14250
  case designation14430
  case designation14500
  case designation14650
  case designation15270
  case designation15v0
  case designation16340
  case designation17500
  case designation17670
  case designation18350
  case designation18500
  case designation18650
  case designation19670
  case designation22v5
  case designation25500
  case designation26650
  case designation2CR5
  case designation30v0
  case designation32600
  case designation45v0
  case designation4SR44
  case designation4v5
  case designation523
  case designation531
  case designation67v5
  case designation6v0
  case designation9v0
  case designationA
  case designationA10
  case designationA13
  case designationA23
  case designationA27
  case designationA312
  case designationA5
  case designationA675
  case designationAA
  case designationAAA
  case designationAAAA
  case designationAC41E
  case designationB
  case designationBA5800
  case designationC
  case designationCR123A
  case designationCR2
  case designationCRP2
  case designationCRV3
  case designationD
  case designationDuplex
  case designationF
  case designationJ
  case designationLR932
  case designationN
  case designationNo6
  case designationRCR123A
  case designationSR41
  case designationSR43
  case designationSR44
  case designationSR45
  case designationSR48
  case designationSR516
  case designationSR54
  case designationSR55
  case designationSR57
  case designationSR58
  case designationSR59
  case designationSR60
  case designationSR63
  case designationSR64
  case designationSR65
  case designationSR66
  case designationSR67
  case designationSR68
  case designationSR69
  case designationSR712
  case designationSR731
  case designationSubC
  case designationUnspecified
}
public enum MTRPowerSourceBatFault: UInt8, Sendable {
  case overTemp
  case underTemp
  case unspecified
  public static var unspecfied: MTRPowerSourceBatFault { .overTemp }
}
public enum MTRPowerSourceBatReplaceability: UInt8, Sendable {
  case factoryReplaceable
  case notReplaceable
  case unspecified
  case userReplaceable
}
public enum MTRPowerSourceWiredCurrentType: UInt8, Sendable {
  case AC
  case DC
}
public enum MTRPowerSourceWiredFault: UInt8, Sendable {
  case overVoltage
  case underVoltage
  case unspecified
  public static var unspecfied: MTRPowerSourceWiredFault { .overVoltage }
}
public enum MTRThermostatControlSequence: UInt8, Sendable {
  case coolingAndHeating
  case coolingAndHeatingWithReheat
  case coolingOnly
  case coolingWithReheat
  case heatingOnly
  case heatingWithReheat
}
public enum MTRTransportType: UInt8, Sendable {
  case BLE
  case TCP
  case UDP
  case undefined
  case NFC
  case proxy
  case threadMeshcop
  case wiFiPAF
}
public enum MTRUnitLocalizationTempUnit: UInt8, Sendable {
  case celsius
  case fahrenheit
  case kelvin
}
open class MTRAccessGrant: NSObject, @unchecked Sendable {
  open var grantedPrivilege: MTRAccessControlEntryPrivilege = .administer
  open var subjectID: NSNumber? = nil
  public convenience init(forAllNodesWith: MTRAccessControlEntryPrivilege) { self.init() }
  public convenience init?(forCASEAuthenticatedTag: NSNumber, privilege: MTRAccessControlEntryPrivilege) { self.init() }
  public convenience init?(forGroupID: NSNumber, privilege: MTRAccessControlEntryPrivilege) { self.init() }
  public convenience init?(forNodeID: NSNumber, privilege: MTRAccessControlEntryPrivilege) { self.init() }
  public convenience init(forAllNodesWithPrivilege: MTRAccessControlEntryPrivilege) { self.init() }
}
open class MTRCommissionableBrowserResult: NSObject, @unchecked Sendable {
  open var commissioningMode: Bool = false
  open var discriminator: NSNumber = 0
  open var instanceName: String = ""
  open var productID: NSNumber = 0
  open var vendorID: NSNumber = 0
}
open class MTRDeviceControllerAbstractParameters: NSObject, @unchecked Sendable {
  open var startSuspended: Bool = false
}
open class MTRDeviceControllerExternalCertificateParameters: NSObject, @unchecked Sendable {
  open var rootCertificate: Data = Data()
  public convenience init(storageDelegate: any MTRDeviceControllerStorageDelegate, storageDelegateQueue: DispatchQueue, uniqueIdentifier: UUID, ipk: Data, vendorID: NSNumber, operationalKeypair: any MTRKeypair, operationalCertificate: Data, intermediateCertificate: Data? = nil, rootCertificate: Data) { self.init(); self.rootCertificate = rootCertificate }
}
open class MTRDeviceStorageBehaviorConfiguration: NSObject, @unchecked Sendable {
  open var deviceReportingExcessivelyIntervalThreshold: TimeInterval = 0
  open var disableStorageBehaviorOptimization: Bool = false
  open var recentReportTimesMaxCount: Int = 0
  open var reportToPersistenceDelayMaxMultiplier: Double = 0
  open var reportToPersistenceDelayTime: TimeInterval = 0
  open var reportToPersistenceDelayTimeMax: TimeInterval = 0
  open var timeBetweenReportsTooShortMinThreshold: TimeInterval = 0
  open var timeBetweenReportsTooShortThreshold: TimeInterval = 0
  public convenience init(reportToPersistenceDelayTime: TimeInterval, reportToPersistenceDelayTimeMax: TimeInterval, recentReportTimesMaxCount: Int, timeBetweenReportsTooShortThreshold: TimeInterval, timeBetweenReportsTooShortMinThreshold: TimeInterval, reportToPersistenceDelayMaxMultiplier: Double, deviceReportingExcessivelyIntervalThreshold: TimeInterval) { self.init(); self.reportToPersistenceDelayTime = reportToPersistenceDelayTime; self.reportToPersistenceDelayTimeMax = reportToPersistenceDelayTimeMax; self.recentReportTimesMaxCount = recentReportTimesMaxCount; self.timeBetweenReportsTooShortThreshold = timeBetweenReportsTooShortThreshold; self.timeBetweenReportsTooShortMinThreshold = timeBetweenReportsTooShortMinThreshold; self.reportToPersistenceDelayMaxMultiplier = reportToPersistenceDelayMaxMultiplier; self.deviceReportingExcessivelyIntervalThreshold = deviceReportingExcessivelyIntervalThreshold }
  public static func withDefaultStorageBehavior() -> Self { _missing("withDefaultStorageBehavior") }
  public static func withStorageBehaviorOptimizationDisabled() -> Self { _missing("withStorageBehaviorOptimizationDisabled") }
}
open class MTRDeviceControllerParameters: NSObject, @unchecked Sendable {
  open var certificationDeclarationCertificates: [Data]? = nil
  open var concurrentSubscriptionEstablishmentsAllowedOnThread: Int = 0
  open var productAttestationAuthorityCertificates: [Data]? = nil
  open var shouldAdvertiseOperational: Bool = false
  open var storageBehaviorConfiguration: MTRDeviceStorageBehaviorConfiguration? = nil
  open func setOTAProviderDelegate(_ a: any MTROTAProviderDelegate, queue: DispatchQueue) {  }
  open func setOperationalCertificateIssuer(_ a: any MTROperationalCertificateIssuer, queue: DispatchQueue) {  }
}
open class MTRDeviceTypeRevision: NSObject, @unchecked Sendable {
  open var deviceTypeID: NSNumber = 0
  open var deviceTypeRevision: NSNumber = 0
  open var typeInformation: MTRDeviceType? = nil
  public convenience init?(deviceTypeID: NSNumber, revision: NSNumber) { self.init(); self.deviceTypeID = deviceTypeID }
}
open class MTRMetricData: NSObject, @unchecked Sendable {
  open var duration: NSNumber? = nil
  open var errorCode: NSNumber? = nil
  open var value: NSNumber? = nil
}
open class MTRMetrics: NSObject, @unchecked Sendable {
  open var allKeys: [String] = []
  open var uniqueIdentifier: UUID = UUID()
  open func metricData(forKey: String) -> MTRMetricData? { nil }
}
open class MTRServerEndpoint: NSObject, @unchecked Sendable {
  open var accessGrants: [MTRAccessGrant] = []
  open var deviceTypes: [MTRDeviceTypeRevision] = []
  open var endpointID: NSNumber = 0
  public convenience init?(endpointID: NSNumber, deviceTypes: [MTRDeviceTypeRevision]) { self.init(); self.endpointID = endpointID; self.deviceTypes = deviceTypes }
  open func addAccessGrant(_ a: MTRAccessGrant) {  }
  open func removeAccessGrant(_ a: MTRAccessGrant) {  }
}
public protocol MTRCommissionableBrowserDelegate: NSObjectProtocol {
  func controller(_ a: MTRDeviceController, didFindCommissionableDevice: MTRCommissionableBrowserResult)
  func controller(_ a: MTRDeviceController, didRemoveCommissionableDevice: MTRCommissionableBrowserResult)
}
extension MTRCommissionableBrowserDelegate {
  public func controller(_ a: MTRDeviceController, didFindCommissionableDevice: MTRCommissionableBrowserResult) {  }
  public func controller(_ a: MTRDeviceController, didRemoveCommissionableDevice: MTRCommissionableBrowserResult) {  }
}
public protocol MTRDeviceControllerStorageDelegate: NSObjectProtocol {
  func controller(_ a: MTRDeviceController, removeValueForKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool
  func controller(_ a: MTRDeviceController, storeValue: any NSSecureCoding, forKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool
  func controller(_ a: MTRDeviceController, storeValues: [String : any NSSecureCoding], securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool
  func controller(_ a: MTRDeviceController, valueForKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> (any NSSecureCoding)?
  func values(for a: MTRDeviceController, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> [String : any NSSecureCoding]?
}
extension MTRDeviceControllerStorageDelegate {
  public func controller(_ a: MTRDeviceController, removeValueForKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool { false }
  public func controller(_ a: MTRDeviceController, storeValue: any NSSecureCoding, forKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool { false }
  public func controller(_ a: MTRDeviceController, storeValues: [String : any NSSecureCoding], securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> Bool { false }
  public func controller(_ a: MTRDeviceController, valueForKey: String, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> (any NSSecureCoding)? { nil }
  public func values(for a: MTRDeviceController, securityLevel: MTRStorageSecurityLevel, sharingType: MTRStorageSharingType) -> [String : any NSSecureCoding]? { nil }
}
public enum MTRActivatedCarbonFilterMonitoringChangeIndication: UInt8, Sendable {
  case OK
  case critical
  case warning
}
public enum MTRActivatedCarbonFilterMonitoringDegradationDirection: UInt8, Sendable {
  case down
  case up
}
public enum MTRActivatedCarbonFilterMonitoringProductIdentifierType: UInt8, Sendable {
  case EAN
  case GTIN14
  case GTIN8
  case OEM
  case UPC
}
public enum MTRAirQuality: UInt8, Sendable {
  case extremelyPoor
  case fair
  case good
  case moderate
  case poor
  case unknown
  case veryPoor
}
public enum MTRCarbonDioxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRCarbonDioxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRCarbonDioxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRCarbonMonoxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRCarbonMonoxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRCarbonMonoxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRDiagnosticLogType: Int, Sendable {
  case crash
  case endUserSupport
  case networkDiagnostics
}
public enum MTRElectricalPowerMeasurementMeasurementType: UInt16, Sendable {
  case activeCurrent
  case activePower
  case apparentCurrent
  case apparentPower
  case electricalEnergy
  case frequency
  case neutralCurrent
  case powerFactor
  case reactiveCurrent
  case reactivePower
  case rmsCurrent
  case rmsPower
  case rmsVoltage
  case unspecified
  case voltage
}
public enum MTRFanControlAirflowDirection: UInt8, Sendable {
  case forward
  case reverse
}
public enum MTRFanControlFanModeSequence: UInt8, Sendable {
  case offHigh
  case offHighAuto
  case offLowHigh
  case offLowHighAuto
  case offLowMedHigh
  case offLowMedHighAuto
  public static var offOn: MTRFanControlFanModeSequence { .offHigh }
  public static var offOnAuto: MTRFanControlFanModeSequence { .offHigh }
}
public enum MTRFanControlStepDirection: UInt8, Sendable {
  case decrease
  case increase
}
public enum MTRFormaldehydeConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRFormaldehydeConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRFormaldehydeConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRHEPAFilterMonitoringChangeIndication: UInt8, Sendable {
  case OK
  case critical
  case warning
}
public enum MTRHEPAFilterMonitoringDegradationDirection: UInt8, Sendable {
  case down
  case up
}
public enum MTRHEPAFilterMonitoringProductIdentifierType: UInt8, Sendable {
  case EAN
  case GTIN14
  case GTIN8
  case OEM
  case UPC
}
public enum MTRKeypadInputCECKeyCode: UInt8, Sendable {
  case F5
  case angle
  case backward
  case channelDown
  case channelUp
  case clear
  case contentsMenu
  case data
  case displayInformation
  case dot
  case down
  case eject
  case electronicProgramGuide
  case enter
  case exit
  case f1Blue
  case f2Red
  case f3Green
  case f4Yellow
  case fastForward
  case favoriteMenu
  case forward
  case help
  case initialConfiguration
  case inputSelect
  case left
  case leftDown
  case leftUp
  case mediaContextSensitiveMenu
  case mediaTopMenu
  case mute
  case muteFunction
  case nextFavorite
  case number0OrNumber10
  case number11
  case number12
  case numberEntryMode
  case numbers1
  case numbers2
  case numbers3
  case numbers4
  case numbers5
  case numbers6
  case numbers7
  case numbers8
  case numbers9
  case pageDown
  case pageUp
  case pause
  case pausePlayFunction
  case pauseRecord
  case pauseRecordFunction
  case play
  case playFunction
  case power
  case powerOffFunction
  case powerOnFunction
  case powerToggleFunction
  case previousChannel
  case record
  case recordFunction
  case reserved
  case restoreVolumeFunction
  case rewind
  case right
  case rightDown
  case rightUp
  case rootMenu
  case select
  case selectAudioInputFunction
  case selectAvInputFunction
  case selectBroadcastType
  case selectMediaFunction
  case selectSoundPresentation
  case setupMenu
  case soundSelect
  case stop
  case stopFunction
  case stopRecord
  case subPicture
  case timerProgramming
  case tuneFunction
  case up
  case videoOnDemand
  case volumeDown
  case volumeUp
}
public enum MTRNitrogenDioxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRNitrogenDioxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRNitrogenDioxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTROTASoftwareUpdateProviderApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction
  case discontinue
  case proceed
}
public enum MTROTASoftwareUpdateProviderDownloadProtocol: UInt8, Sendable {
  case HTTPS
  case bdxAsynchronous
  case bdxSynchronous
  case vendorSpecific
}
public enum MTROTASoftwareUpdateRequestorAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROTASoftwareUpdateRequestorChangeReason: UInt8, Sendable {
  case delayByProvider
  case failure
  case success
  case timeOut
  case unknown
}
public enum MTROzoneConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTROzoneConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTROzoneConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRPM10ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRPM10ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRPM10ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRPM1ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRPM1ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRPM1ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRPM25ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRPM25ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRPM25ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRRVCCleanModeModeTag: UInt16, Sendable {
  case deepClean
  case mop
  case vacuum
  case auto
  case day
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case quick
  case quiet
  case vacation
}
public enum MTRRVCCleanModeStatusCode: UInt8, Sendable {
  case cleaningInProgress
}
public enum MTRRVCRunModeModeTag: UInt16, Sendable {
  case cleaning
  case idle
  case auto
  case day
  case lowEnergy
  case lowNoise
  case mapping
  case max
  case min
  case night
  case quick
  case quiet
  case vacation
}
public enum MTRRVCRunModeStatusCode: UInt8, Sendable {
  case batteryLow
  case dustBinFull
  case dustBinMissing
  case mopCleaningPadMissing
  case stuck
  case waterTankEmpty
  case waterTankLidOpen
  case waterTankMissing
}
public enum MTRRadonConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRRadonConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRRadonConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRSmokeCOAlarmEndOfService: UInt8, Sendable {
  case expired
  case normal
}
public enum MTRSmokeCOAlarmSensitivity: UInt8, Sendable {
  case high
  case low
  case standard
}
public enum MTRStorageSecurityLevel: UInt, Sendable {
  case notSecure
  case secure
}
public enum MTRStorageSharingType: UInt, Sendable {
  case notShared
  case sameACLs
  case sameFabric
  case sameIdentity
}
public enum MTRThermostatControlSequenceOfOperation: UInt8, Sendable {
  case coolingAndHeating
  case coolingAndHeatingWithReheat
  case coolingOnly
  case coolingWithReheat
  case heatingOnly
  case heatingWithReheat
}
public enum MTRThermostatUserInterfaceConfigurationKeypadLockout: UInt8, Sendable {
  case lockout1
  case lockout2
  case lockout3
  case lockout4
  case lockout5
  case noLockout
}
public enum MTRThermostatUserInterfaceConfigurationScheduleProgrammingVisibility: UInt8, Sendable {
  case scheduleProgrammingDenied
  case scheduleProgrammingPermitted
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
  case unknown
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air
  case soil
  case water
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3
  case MGM3
  case NGM3
  case PM3
  case PPB
  case PPM
  case PPT
  case UGM3
}
public enum MTRValveConfigurationAndControlStatusCode: UInt8, Sendable {
  case failureDueToFault
}
open class MTRCommandWithRequiredResponse: NSObject, @unchecked Sendable {
  open var commandFields: [String : Any]? = nil
  private var _path: MTRCommandPath?; open var path: MTRCommandPath { get { if let it = _path { return it }; let it: MTRCommandPath = MTRCommandPath(); _path = it; return it } set { _path = newValue } }
  open var requiredResponse: [NSNumber : [String : Any]]? = nil
  public convenience init(path: MTRCommandPath, commandFields: [String : Any]? = nil, requiredResponse: [NSNumber : [String : Any]]? = nil) { self.init(); self.path = path; self.commandFields = commandFields; self.requiredResponse = requiredResponse }
}
open class MTRCommissioneeInfo: NSObject, @unchecked Sendable {
  open var endpointsById: [NSNumber : MTREndpointInfo]? = nil
  private var _productIdentity: MTRProductIdentity?; open var productIdentity: MTRProductIdentity { get { if let it = _productIdentity { return it }; let it: MTRProductIdentity = MTRProductIdentity(); _productIdentity = it; return it } set { _productIdentity = newValue } }
  open var rootEndpoint: MTREndpointInfo? = nil
}
open class MTRCommissioningOperation: NSObject, @unchecked Sendable {
  open var matchedPayload: MTRSetupPayload? = nil
  public convenience init?(parameters: MTRCommissioningParameters, setupPayload: String, delegate: any MTRCommissioningDelegate, queue: DispatchQueue) { self.init() }
  open func start(with: MTRDeviceController) {  }
  open func stop() -> Bool { false }
}
open class MTRDeviceType: NSObject, @unchecked Sendable {
  open var id: NSNumber = 0
  open var isUtility: Bool = false
  open var name: String = ""
  public convenience init?(forID: NSNumber) { self.init() }
}
open class MTREndpointInfo: NSObject, @unchecked Sendable {
  open var children: [MTREndpointInfo] = []
  open var deviceTypes: [MTRDeviceTypeRevision] = []
  open var endpointID: NSNumber = 0
  open var partsList: [NSNumber] = []
}
open class MTRXPCDeviceControllerParameters: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: UUID = UUID()
}
public protocol MTRCommissioningDelegate: NSObjectProtocol {
  func commissioning(_ a: MTRCommissioningOperation, completedDeviceAttestation: MTRDeviceAttestationDeviceInfo, error: (any Error)?, completion: @escaping () -> Void)
  func commissioning(_ a: MTRCommissioningOperation, failedWithError: any Error, metrics: MTRMetrics)
  func commissioning(_ a: MTRCommissioningOperation, read: MTRCommissioneeInfo)
  func commissioning(_ a: MTRCommissioningOperation, succeededForNodeID: NSNumber, metrics: MTRMetrics)
  func commissioning(_ a: MTRCommissioningOperation, succeededForNodeID: NSNumber, metrics: MTRMetrics, context: [String : Any])
  func commissioningProvisionedNetworkCredentials(_ a: MTRCommissioningOperation)
  func commissioningStartingNetworkScan(_ a: MTRCommissioningOperation)
}
extension MTRCommissioningDelegate {
  public func commissioning(_ a: MTRCommissioningOperation, completedDeviceAttestation: MTRDeviceAttestationDeviceInfo, error: (any Error)?, completion: @escaping () -> Void) { completion() }
  public func commissioning(_ a: MTRCommissioningOperation, failedWithError: any Error, metrics: MTRMetrics) {  }
  public func commissioning(_ a: MTRCommissioningOperation, read: MTRCommissioneeInfo) {  }
  public func commissioning(_ a: MTRCommissioningOperation, succeededForNodeID: NSNumber, metrics: MTRMetrics) {  }
  public func commissioning(_ a: MTRCommissioningOperation, succeededForNodeID: NSNumber, metrics: MTRMetrics, context: [String : Any]) {  }
  public func commissioningProvisionedNetworkCredentials(_ a: MTRCommissioningOperation) {  }
  public func commissioningStartingNetworkScan(_ a: MTRCommissioningOperation) {  }
}
public protocol MTRXPCClientProtocol {
}
public protocol MTRXPCClientProtocol_MTRDevice {
  func device(_ a: NSNumber, internalStateUpdated: [AnyHashable : Any])
  func device(_ a: NSNumber, receivedAttributeReport: [[String : Any]])
  func device(_ a: NSNumber, receivedEventReport: [[String : Any]])
  func device(_ a: NSNumber, stateChanged: MTRDeviceState)
  func deviceBecameActive(_ a: NSNumber)
  func deviceCachePrimed(_ a: NSNumber)
  func deviceConfigurationChanged(_ a: NSNumber)
}
extension MTRXPCClientProtocol_MTRDevice {
  public func device(_ a: NSNumber, internalStateUpdated: [AnyHashable : Any]) {  }
  public func device(_ a: NSNumber, receivedAttributeReport: [[String : Any]]) {  }
  public func device(_ a: NSNumber, receivedEventReport: [[String : Any]]) {  }
  public func device(_ a: NSNumber, stateChanged: MTRDeviceState) {  }
  public func deviceBecameActive(_ a: NSNumber) {  }
  public func deviceCachePrimed(_ a: NSNumber) {  }
  public func deviceConfigurationChanged(_ a: NSNumber) {  }
}
public protocol MTRXPCClientProtocol_MTRDeviceController {
  func controller(_ a: UUID, controllerConfigurationUpdated: [AnyHashable : Any])
}
extension MTRXPCClientProtocol_MTRDeviceController {
  public func controller(_ a: UUID, controllerConfigurationUpdated: [AnyHashable : Any]) {  }
}
public protocol MTRXPCServerProtocol {
  func deviceController(_ a: UUID, checkInWithContext: [AnyHashable : Any])
}
extension MTRXPCServerProtocol {
  public func deviceController(_ a: UUID, checkInWithContext: [AnyHashable : Any]) {  }
}
public protocol MTRXPCServerProtocol_MTRDevice {
  func deviceController(_ a: UUID, nodeID: NSNumber, downloadLogOf: MTRDiagnosticLogType, timeout: TimeInterval, completion: @escaping (URL?, (any Error)?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, getDeviceCachePrimedWithReply: @escaping (Bool) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, getEstimatedStartTimeWithReply: @escaping (Date?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, getEstimatedSubscriptionLatencyWithReply: @escaping (NSNumber?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, getStateWithReply: @escaping (MTRDeviceState) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, invokeCommandWithEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]?, expectedValueInterval: NSNumber?, timedInvokeTimeout: NSNumber?, serverSideProcessingTimeout: NSNumber?, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, invokeCommands: [[MTRCommandWithRequiredResponse]], completion: @escaping ([[String : Any]]?, (any Error)?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, openCommissioningWindowWithSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void)
  func deviceController(_ a: UUID, nodeID: NSNumber, writeAttributeWithEndpointID: NSNumber, clusterID: NSNumber, attributeID: NSNumber, value: Any, expectedValueInterval: NSNumber?, timedWriteTimeout: NSNumber?)
  func downloadLog(of: MTRDiagnosticLogType, nodeID: NSNumber, timeout: TimeInterval, completion: @escaping (URL?, (any Error)?) -> Void)
}
extension MTRXPCServerProtocol_MTRDevice {
  public func deviceController(_ a: UUID, nodeID: NSNumber, downloadLogOf: MTRDiagnosticLogType, timeout: TimeInterval, completion: @escaping (URL?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, getDeviceCachePrimedWithReply: @escaping (Bool) -> Void) { getDeviceCachePrimedWithReply(false) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, getEstimatedStartTimeWithReply: @escaping (Date?) -> Void) { getEstimatedStartTimeWithReply(nil) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, getEstimatedSubscriptionLatencyWithReply: @escaping (NSNumber?) -> Void) { getEstimatedSubscriptionLatencyWithReply(nil) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, getStateWithReply: @escaping (MTRDeviceState) -> Void) { getStateWithReply(.unknown) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, invokeCommandWithEndpointID: NSNumber, clusterID: NSNumber, commandID: NSNumber, commandFields: Any, expectedValues: [[String : Any]]?, expectedValueInterval: NSNumber?, timedInvokeTimeout: NSNumber?, serverSideProcessingTimeout: NSNumber?, completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, invokeCommands: [[MTRCommandWithRequiredResponse]], completion: @escaping ([[String : Any]]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, openCommissioningWindowWithSetupPasscode: NSNumber, discriminator: NSNumber, duration: NSNumber, completion: @escaping (MTRSetupPayload?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public func deviceController(_ a: UUID, nodeID: NSNumber, writeAttributeWithEndpointID: NSNumber, clusterID: NSNumber, attributeID: NSNumber, value: Any, expectedValueInterval: NSNumber?, timedWriteTimeout: NSNumber?) {  }
  public func downloadLog(of: MTRDiagnosticLogType, nodeID: NSNumber, timeout: TimeInterval, completion: @escaping (URL?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
}
public protocol MTRXPCServerProtocol_MTRDeviceController {
  func deviceController(_ a: UUID, deleteNodeID: NSNumber)
  func deviceController(_ a: UUID, getNodesWithStoredDataWithReply: @escaping ([NSNumber]) -> Void)
  func deviceController(_ a: UUID, registerNodeID: NSNumber)
  func deviceController(_ a: UUID, unregisterNodeID: NSNumber)
  func deviceController(_ a: UUID, updateControllerConfiguration: [AnyHashable : Any])
}
extension MTRXPCServerProtocol_MTRDeviceController {
  public func deviceController(_ a: UUID, deleteNodeID: NSNumber) {  }
  public func deviceController(_ a: UUID, getNodesWithStoredDataWithReply: @escaping ([NSNumber]) -> Void) { getNodesWithStoredDataWithReply([]) }
  public func deviceController(_ a: UUID, registerNodeID: NSNumber) {  }
  public func deviceController(_ a: UUID, unregisterNodeID: NSNumber) {  }
  public func deviceController(_ a: UUID, updateControllerConfiguration: [AnyHashable : Any]) {  }
}
public enum MTRAccessControlAccessRestrictionType: UInt8, Sendable {
  case attributeAccessForbidden
  case attributeWriteForbidden
  case commandForbidden
  case eventForbidden
}
public enum MTRChannelType: UInt8, Sendable {
  case OTT
  case cable
  case satellite
  case terrestrial
}
public enum MTRColorControlDirection: UInt8, Sendable {
  case down
  case longest
  case shortest
  case up
}
public enum MTRColorControlDriftCompensation: UInt8, Sendable {
  case none
  case opticalColorMonitoringAndFeedback
  case opticalLuminanceMonitoringAndFeedback
  case otherOrUnknown
  case temperatureMonitoring
}
public enum MTRDeviceEnergyManagementAdjustmentCause: UInt8, Sendable {
  case gridOptimization
  case localOptimization
}
public enum MTRDeviceEnergyManagementCause: UInt8, Sendable {
  case cancelled
  case fault
  case normalCompletion
  case offline
  case userOptOut
}
public enum MTRDeviceEnergyManagementCostType: UInt8, Sendable {
  case comfort
  case financial
  case ghgEmissions
  case temperature
}
public enum MTRDeviceEnergyManagementESAType: UInt8, Sendable {
  case EVSE
  case batteryStorage
  case cooking
  case dishwasher
  case fridgeFreezer
  case homeWaterPump
  case irrigationWaterPump
  case other
  case poolPump
  case solarPV
  case spaceCooling
  case spaceHeating
  case spaceHeatingCooling
  case washingMachine
  case waterHeating
}
public enum MTRDeviceEnergyManagementForecastUpdateReason: UInt8, Sendable {
  case gridOptimization
  case internalOptimization
  case localOptimization
}
public enum MTRDeviceEnergyManagementModeModeTag: UInt16, Sendable {
  case auto
  case day
  case deviceOptimization
  case gridOptimization
  case localOptimization
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case noOptimization
  case quick
  case quiet
  case vacation
}
public enum MTRDeviceEnergyManagementPowerAdjustReason: UInt8, Sendable {
  case gridOptimizationAdjustment
  case localOptimizationAdjustment
  case noAdjustment
}
public enum MTRDeviceTypeIDType: UInt32, Sendable {
  case EVSEID
  case aggregatorID
  case airPurifierID
  case airQualitySensorID
  case basicVideoPlayerID
  case batteryStorageID
  case bridgedNodeID
  case castingVideoClientID
  case castingVideoPlayerID
  case colorDimmerSwitchID
  case colorTemperatureLightID
  case contactSensorID
  case contentAppID
  case controlBridgeID
  case cookSurfaceID
  case cooktopID
  case deviceEnergyManagementID
  case dimmableLightID
  case dimmablePlugInUnitID
  case dimmerSwitchID
  case dishwasherID
  case doorLockControllerID
  case doorLockID
  case electricalSensorID
  case extendedColorLightID
  case extractorHoodID
  case fanID
  case flowSensorID
  case genericSwitchID
  case heatPumpID
  case humiditySensorID
  case laundryDryerID
  case laundryWasherID
  case lightSensorID
  case microwaveOvenID
  case modeSelectID
  case networkInfrastructureManagerID
  case occupancySensorID
  case onOffLightID
  case onOffLightSwitchID
  case onOffPlugInUnitID
  case onOffSensorID
  case otaProviderID
  case otaRequestorID
  case ovenID
  case powerSourceID
  case pressureSensorID
  case pumpControllerID
  case pumpID
  case rainSensorID
  case refrigeratorID
  case roboticVacuumCleanerID
  case roomAirConditionerID
  case rootNodeID
  case secondaryNetworkInterfaceID
  case smokeCOAlarmID
  case solarPowerID
  case speakerID
  case temperatureControlledCabinetID
  case temperatureSensorID
  case thermostatID
  case threadBorderRouterID
  case videoRemoteControlID
  case waterFreezeDetectorID
  case waterHeaterID
  case waterLeakDetectorID
  case waterValveID
  case windowCoveringControllerID
  case windowCoveringID
}
public enum MTRDishwasherModeModeTag: UInt16, Sendable {
  case auto
  case day
  case heavy
  case light
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case normal
  case quick
  case quiet
  case vacation
}
public enum MTRElectricalEnergyMeasurementMeasurementType: UInt16, Sendable {
  case activeCurrent
  case activePower
  case apparentCurrent
  case apparentPower
  case electricalEnergy
  case frequency
  case neutralCurrent
  case powerFactor
  case reactiveCurrent
  case reactivePower
  case rmsCurrent
  case rmsPower
  case rmsVoltage
  case unspecified
  case voltage
}
public enum MTREnergyEVSEEnergyTransferStoppedReason: UInt8, Sendable {
  case evStopped
  case evseStopped
  case other
}
public enum MTREnergyEVSEModeModeTag: UInt16, Sendable {
  case V2X
  case auto
  case day
  case lowEnergy
  case lowNoise
  case manual
  case max
  case min
  case night
  case quick
  case quiet
  case solarCharging
  case timeOfUse
  case vacation
}
public enum MTRICDManagementClientType: UInt8, Sendable {
  case ephemeral
  case permanent
}
public enum MTRLaundryDryerControlsDrynessLevel: UInt8, Sendable {
  case extra
  case low
  case max
  case normal
}
public enum MTRLaundryWasherControlsNumberOfRinses: UInt8, Sendable {
  case extra
  case max
  case none
  case normal
}
public enum MTRLaundryWasherModeModeTag: UInt16, Sendable {
  case auto
  case day
  case delicate
  case heavy
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case normal
  case quick
  case quiet
  case vacation
  case whites
}
public enum MTRMediaPlaybackCharacteristic: UInt8, Sendable {
  case alternate
  case caption
  case commentary
  case describesVideo
  case description
  case dubbedTranslation
  case easyToRead
  case emergency
  case enhancedAudioIntelligibility
  case forcedSubtitles
  case frameBased
  case karaoke
  case mainProgram
  case metadata
  case originalContent
  case subtitle
  case supplementary
  case voiceOverTranslation
}
public enum MTRMessagesFutureMessagePreference: UInt8, Sendable {
  case allowed
  case banned
  case disallowed
  case increased
  case reduced
}
public enum MTRMessagesMessagePriority: UInt8, Sendable {
  case critical
  case high
  case low
  case medium
}
public enum MTRMicrowaveOvenModeModeTag: UInt16, Sendable {
  case auto
  case day
  case defrost
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case normal
  case quick
  case quiet
  case vacation
}
public enum MTROvenModeModeTag: UInt16, Sendable {
  case auto
  case bake
  case clean
  case convection
  case convectionBake
  case convectionRoast
  case day
  case grill
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case proofing
  case quick
  case quiet
  case roast
  case steam
  case vacation
  case warming
}
public enum MTRRefrigeratorAndTemperatureControlledCabinetModeModeTag: UInt16, Sendable {
  case auto
  case day
  case lowEnergy
  case lowNoise
  case max
  case min
  case night
  case quick
  case quiet
  case rapidCool
  case rapidFreeze
  case vacation
}
public enum MTRThermostatACCapacityFormat: UInt8, Sendable {
  case btUh
}
public enum MTRThermostatACCompressorType: UInt8, Sendable {
  case T1
  case T2
  case T3
  case unknown
}
public enum MTRThermostatACLouverPosition: UInt8, Sendable {
  case closed
  case half
  case open
  case quarter
  case threeQuarters
}
public enum MTRThermostatACRefrigerantType: UInt8, Sendable {
  case R22
  case r407c
  case r410a
  case unknown
}
public enum MTRThermostatACType: UInt8, Sendable {
  case coolingFixed
  case coolingInverter
  case heatPumpFixed
  case heatPumpInverter
  case unknown
}
public enum MTRThermostatPresetScenario: UInt8, Sendable {
  case goingToSleep
  case occupied
  case sleep
  case unoccupied
  case userDefined
  case vacation
  case wake
}
public enum MTRThermostatSetpointChangeSource: UInt8, Sendable {
  case external
  case manual
  case schedule
}
public enum MTRThermostatStartOfWeek: UInt8, Sendable {
  case friday
  case monday
  case saturday
  case sunday
  case thursday
  case tuesday
  case wednesday
}
public enum MTRThermostatTemperatureSetpointHold: UInt8, Sendable {
  case setpointHoldOff
  case setpointHoldOn
}
public enum MTRTimeSynchronizationStatusCode: UInt8, Sendable {
  case timeNotAccepted
}
public enum MTRTimeSynchronizationTimeZoneDatabase: UInt8, Sendable {
  case full
  case none
  case partial
}
public enum MTRWaterHeaterModeModeTag: UInt16, Sendable {
  case auto
  case day
  case lowEnergy
  case lowNoise
  case manual
  case max
  case min
  case night
  case off
  case quick
  case quiet
  case timed
  case vacation
}
public let MTRArrayValueType: String = "MTRArrayValueType"
public let MTRBooleanValueType: String = "MTRBooleanValueType"
public let MTRCommandPathKey: String = "MTRCommandPathKey"
public let MTRContextTagKey: String = "MTRContextTagKey"
public let MTRDataKey: String = "MTRDataKey"
public let MTRDoubleValueType: String = "MTRDoubleValueType"
public let MTRErrorDomain: String = "MTRErrorDomain"
public let MTRErrorKey: String = "MTRErrorKey"
public let MTREventNumberKey: String = "MTREventNumberKey"
public let MTREventPathKey: String = "MTREventPathKey"
public let MTREventPriorityKey: String = "MTREventPriorityKey"
public let MTREventSystemUpTimeKey: String = "MTREventSystemUpTimeKey"
public let MTREventTimeTypeKey: String = "MTREventTimeTypeKey"
public let MTREventTimestampDateKey: String = "MTREventTimestampDateKey"
public let MTRFloatValueType: String = "MTRFloatValueType"
public let MTRInteractionErrorDomain: String = "MTRInteractionErrorDomain"
public let MTRNullValueType: String = "MTRNullValueType"
public let MTROctetStringValueType: String = "MTROctetStringValueType"
public let MTRSignedIntegerValueType: String = "MTRSignedIntegerValueType"
public let MTRSizeThreadMasterKey: Int = 0
public let MTRSizeThreadNetworkName: Int = 0
public let MTRSizeThreadPANID: Int = 0
public let MTRSizeThreadPSKc: Int = 0
public let MTRStructureValueType: String = "MTRStructureValueType"
public let MTRTypeKey: String = "MTRTypeKey"
public let MTRUTF8StringValueType: String = "MTRUTF8StringValueType"
public let MTRUnsignedIntegerValueType: String = "MTRUnsignedIntegerValueType"
public let MTRValueKey: String = "MTRValueKey"
public let MTRSizeThreadExtendedPANID: Int = 0
public let MTRSizeThreadExtendedPanId: Int = 0
public let MTRDataVersionKey: String = "MTRDataVersionKey"
public let MTREventIsHistoricalKey: String = "MTREventIsHistoricalKey"
public let MTRPreviousDataKey: String = "MTRPreviousDataKey"
public let MTR_ENABLE_PROVISIONAL: Int32 = 0
public let MTR_ENABLE_UNSTABLE_API: Int32 = 0
public let MTR_NO_AVAILABILITY: Int32 = 0
public func MTRDeviceControllerStorageClasses() -> Set<AnyHashable> { [] }
public func MTRSetMessageReliabilityParameters(_ a: NSNumber?, _ b: NSNumber?, _ c: NSNumber?, _ d: NSNumber?) {  }
public let MTRCommissioningSessionTransportType: String = "MTRCommissioningSessionTransportType"
public let MTRDeviceControllerRegistrationControllerCompressedFabricIDKey: String = "MTRDeviceControllerRegistrationControllerCompressedFabricIDKey"
public let MTRDeviceControllerRegistrationControllerContextKey: String = "MTRDeviceControllerRegistrationControllerContextKey"
public let MTRDeviceControllerRegistrationControllerIsRunningKey: String = "MTRDeviceControllerRegistrationControllerIsRunningKey"
public let MTRDeviceControllerRegistrationControllerNodeIDKey: String = "MTRDeviceControllerRegistrationControllerNodeIDKey"
public let MTRDeviceControllerRegistrationDeviceInternalStateKey: String = "MTRDeviceControllerRegistrationDeviceInternalStateKey"
public let MTRDeviceControllerRegistrationInterestedPathEndpointIDKey: String = "MTRDeviceControllerRegistrationInterestedPathEndpointIDKey"
public let MTRDeviceControllerRegistrationInterestedPathEventIDKey: String = "MTRDeviceControllerRegistrationInterestedPathEventIDKey"
public let MTRDeviceControllerRegistrationInterestedPathsForEventsKey: String = "MTRDeviceControllerRegistrationInterestedPathsForEventsKey"
public let MTRDeviceControllerRegistrationNodeIDKey: String = "MTRDeviceControllerRegistrationNodeIDKey"
public let MTRDeviceControllerRegistrationNodeIDsKey: String = "MTRDeviceControllerRegistrationNodeIDsKey"
public let MTRUnpoweredInitialPhase: String = "MTRUnpoweredInitialPhase"
