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
  /// `catch MTRError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? MTRError)?.code == code }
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
  case percentage = 1
  case pixels = 0
  public static var PERCENTAGE: MTRContentLauncherMetricType { .percentage }
  public static var PIXELS: MTRContentLauncherMetricType { .percentage }
}
public enum MTRContentLauncherParameter: UInt8, Sendable {
  case actor = 0
  case channel = 1
  case character = 2
  case director = 3
  case event = 4
  case franchise = 5
  case genre = 6
  case league = 7
  case popularity = 8
  case provider = 9
  case sport = 10
  case sportsTeam = 11
  case type = 12
  case video = 13
  case `any` = 16
  case episode = 15
  case season = 14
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
  case doorAjar = 7
  case doorForcedOpen = 6
  case forcedUser = 8
  case frontEsceutcheonRemoved = 5
  case lockFactoryReset = 1
  case lockJammed = 0
  case lockRadioPowerCycled = 3
  case wrongCodeEntryLimit = 4
}
public enum MTRDoorLockCredentialRule: UInt8, Sendable {
  case dual = 1
  case single = 0
  case tri = 2
}
public enum MTRDoorLockCredentialType: UInt8, Sendable {
  case PIN = 1
  case RFID = 2
  case face = 5
  case fingerVein = 4
  case fingerprint = 3
  case programmingPIN = 0
  case aliroCredentialIssuerKey = 6
  case aliroEvictableEndpointKey = 7
  case aliroNonEvictableEndpointKey = 8
}
public enum MTRDoorLockDataOperationType: UInt8, Sendable {
  case add
  case clear
  case modify
}
public enum MTRDoorLockDlLockType: UInt8, Sendable {
  case cylindricalLock = 6
  case deadBolt = 0
  case deadLatch = 9
  case doorFurniture = 10
  case interconnectedLock = 8
  case latchBolt = 5
  case magnetic = 1
  case mortise = 3
  case other = 2
  case rim = 4
  case tubularLock = 7
  case eurocylinder = 11
}
public enum MTRDoorLockLockOperationType: UInt8, Sendable {
  case forcedUserEvent = 3
  case lock = 0
  case nonAccessUserEvent = 2
  case unlock = 1
  case unlatch = 4
}
public enum MTRDoorLockOperationError: UInt8, Swift.Error, Sendable {
  case disabledUserDenied = 2
  case insufficientBattery = 4
  case invalidCredential = 1
  case restricted = 3
  case unspecified = 0
}
public enum MTRDoorLockOperationSource: UInt8, Sendable {
  case RFID = 8
  case auto = 4
  case biometric = 9
  case button = 5
  case keypad = 3
  case manual = 1
  case proprietaryRemote = 2
  case remote = 7
  case schedule = 6
  case unspecified = 0
  case aliro = 10
}
public enum MTRDoorLockUserType: UInt8, Sendable {
  case disposableUser = 6
  case expiringUser = 7
  case forcedUser = 5
  case nonAccessUser = 4
  case notSupported = 255
  case programmingUser = 3
  case remoteOnlyUser = 9
  case scheduleRestrictedUser = 8
  case unrestrictedUser = 0
  case weekDayScheduleUser = 2
  case yearDayScheduleUser = 1
  public static var masterUser: MTRDoorLockUserType { .notSupported }
  public static var unrestricted: MTRDoorLockUserType { .notSupported }
}
public struct MTRDoorLockDayOfWeek: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDayOfWeek(rawValue: 32)
  public static let monday = MTRDoorLockDayOfWeek(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDayOfWeek(rawValue: 64)
  public static let sunday = MTRDoorLockDayOfWeek(rawValue: 1)
  public static let thursday = MTRDoorLockDayOfWeek(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDayOfWeek(rawValue: 4)
  public static let wednesday = MTRDoorLockDayOfWeek(rawValue: 8)
}
public struct MTRDoorLockDaysMaskMap: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDaysMaskMap(rawValue: 32)
  public static let monday = MTRDoorLockDaysMaskMap(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDaysMaskMap(rawValue: 64)
  public static let sunday = MTRDoorLockDaysMaskMap(rawValue: 1)
  public static let thursday = MTRDoorLockDaysMaskMap(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDaysMaskMap(rawValue: 4)
  public static let wednesday = MTRDoorLockDaysMaskMap(rawValue: 8)
}
public struct MTRDoorLockDlCredentialRuleMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let dual = MTRDoorLockDlCredentialRuleMask(rawValue: 2)
  public static let single = MTRDoorLockDlCredentialRuleMask(rawValue: 1)
  public static let tri = MTRDoorLockDlCredentialRuleMask(rawValue: 1 << 2)
}
public struct MTRDoorLockDlCredentialRulesSupport: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let dual = MTRDoorLockDlCredentialRulesSupport(rawValue: 2)
  public static let single = MTRDoorLockDlCredentialRulesSupport(rawValue: 1)
  public static let tri = MTRDoorLockDlCredentialRulesSupport(rawValue: 1 << 2)
}
public struct MTRDoorLockDlDefaultConfigurationRegister: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let autoRelockTimeSet = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 64)
  public static let enableLocalProgrammingEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1)
  public static let keypadInterfaceDefaultAccessEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 2)
  public static let ledSettingsSet = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 128)
  public static let remoteInterfaceDefaultAccessIsEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 4)
  public static let soundEnabled = MTRDoorLockDlDefaultConfigurationRegister(rawValue: 1 << 5)
}
public struct MTRDoorLockDlKeypadOperationEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlKeypadOperationEventMask(rawValue: 2)
  public static let lockInvalidPIN = MTRDoorLockDlKeypadOperationEventMask(rawValue: 8)
  public static let lockInvalidSchedule = MTRDoorLockDlKeypadOperationEventMask(rawValue: 16)
  public static let nonAccessUserOpEvent = MTRDoorLockDlKeypadOperationEventMask(rawValue: 128)
  public static let unknown = MTRDoorLockDlKeypadOperationEventMask(rawValue: 1)
  public static let unlock = MTRDoorLockDlKeypadOperationEventMask(rawValue: 4)
  public static let unlockInvalidCode = MTRDoorLockDlKeypadOperationEventMask(rawValue: 32)
  public static let unlockInvalidSchedule = MTRDoorLockDlKeypadOperationEventMask(rawValue: 64)
}
public struct MTRDoorLockDlKeypadProgrammingEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let pinAdded = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 4)
  public static let pinChanged = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 16)
  public static let pinCleared = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 8)
  public static let programmingPINChanged = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 2)
  public static let unknown = MTRDoorLockDlKeypadProgrammingEventMask(rawValue: 1)
}
public struct MTRDoorLockDlManualOperationEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let autoLock = MTRDoorLockDlManualOperationEventMask(rawValue: 64)
  public static let keyLock = MTRDoorLockDlManualOperationEventMask(rawValue: 16)
  public static let keyUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 32)
  public static let manualLock = MTRDoorLockDlManualOperationEventMask(rawValue: 512)
  public static let manualUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 1024)
  public static let oneTouchLock = MTRDoorLockDlManualOperationEventMask(rawValue: 8)
  public static let scheduleLock = MTRDoorLockDlManualOperationEventMask(rawValue: 128)
  public static let scheduleUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 256)
  public static let thumbturnLock = MTRDoorLockDlManualOperationEventMask(rawValue: 2)
  public static let thumbturnUnlock = MTRDoorLockDlManualOperationEventMask(rawValue: 4)
  public static let unknown = MTRDoorLockDlManualOperationEventMask(rawValue: 1)
}
public struct MTRDoorLockDlRFIDOperationEventMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlRFIDOperationEventMask(rawValue: 2)
  public static let lockInvalidRFID = MTRDoorLockDlRFIDOperationEventMask(rawValue: 8)
  public static let lockInvalidSchedule = MTRDoorLockDlRFIDOperationEventMask(rawValue: 16)
  public static let unknown = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1)
  public static let unlock = MTRDoorLockDlRFIDOperationEventMask(rawValue: 4)
  public static let unlockInvalidRFID = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 5)
  public static let unlockInvalidSchedule = MTRDoorLockDlRFIDOperationEventMask(rawValue: 1 << 6)
}
public struct MTRDoorLockDlRFIDProgrammingEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let rfidCodeAdded = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 32)
  public static let rfidCodeCleared = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 64)
  public static let unknown = MTRDoorLockDlRFIDProgrammingEventMask(rawValue: 1)
}
public struct MTRDoorLockDlRemoteOperationEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let lock = MTRDoorLockDlRemoteOperationEventMask(rawValue: 2)
  public static let lockInvalidCode = MTRDoorLockDlRemoteOperationEventMask(rawValue: 8)
  public static let lockInvalidSchedule = MTRDoorLockDlRemoteOperationEventMask(rawValue: 16)
  public static let unknown = MTRDoorLockDlRemoteOperationEventMask(rawValue: 1)
  public static let unlock = MTRDoorLockDlRemoteOperationEventMask(rawValue: 4)
  public static let unlockInvalidCode = MTRDoorLockDlRemoteOperationEventMask(rawValue: 32)
  public static let unlockInvalidSchedule = MTRDoorLockDlRemoteOperationEventMask(rawValue: 64)
}
public struct MTRDoorLockDlRemoteProgrammingEventMask: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let pinAdded = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 4)
  public static let pinChanged = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 16)
  public static let pinCleared = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 8)
  public static let programmingPINChanged = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 2)
  public static let rfidCodeAdded = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 32)
  public static let rfidCodeCleared = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 64)
  public static let unknown = MTRDoorLockDlRemoteProgrammingEventMask(rawValue: 1)
}
public struct MTRDoorLockDlSupportedOperatingModes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let noRemoteLockUnlock = MTRDoorLockDlSupportedOperatingModes(rawValue: 8)
  public static let normal = MTRDoorLockDlSupportedOperatingModes(rawValue: 1)
  public static let passage = MTRDoorLockDlSupportedOperatingModes(rawValue: 16)
  public static let privacy = MTRDoorLockDlSupportedOperatingModes(rawValue: 4)
  public static let vacation = MTRDoorLockDlSupportedOperatingModes(rawValue: 2)
}
public struct MTRDoorLockDlDaysMaskMap: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let friday = MTRDoorLockDlDaysMaskMap(rawValue: 32)
  public static let monday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 1)
  public static let saturday = MTRDoorLockDlDaysMaskMap(rawValue: 64)
  public static let sunday = MTRDoorLockDlDaysMaskMap(rawValue: 1)
  public static let thursday = MTRDoorLockDlDaysMaskMap(rawValue: 1 << 4)
  public static let tuesday = MTRDoorLockDlDaysMaskMap(rawValue: 4)
  public static let wednesday = MTRDoorLockDlDaysMaskMap(rawValue: 8)
}
public struct MTRThermostatModeForSequence: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let coolSetpointFieldPresent = MTRThermostatModeForSequence(rawValue: 2)
  public static let coolSetpointPresent = MTRThermostatModeForSequence(rawValue: 1 << 1)
  public static let heatSetpointFieldPresent = MTRThermostatModeForSequence(rawValue: 1)
  public static let heatSetpointPresent = MTRThermostatModeForSequence(rawValue: 1)
}
public struct MTRThermostatDayOfWeek: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let away = MTRThermostatDayOfWeek(rawValue: 128)
  public static let awayOrVacation = MTRThermostatDayOfWeek(rawValue: 128)
  public static let friday = MTRThermostatDayOfWeek(rawValue: 32)
  public static let monday = MTRThermostatDayOfWeek(rawValue: 2)
  public static let saturday = MTRThermostatDayOfWeek(rawValue: 64)
  public static let sunday = MTRThermostatDayOfWeek(rawValue: 1)
  public static let thursday = MTRThermostatDayOfWeek(rawValue: 16)
  public static let tuesday = MTRThermostatDayOfWeek(rawValue: 4)
  public static let wednesday = MTRThermostatDayOfWeek(rawValue: 8)
}
public enum MTRWiFiNetworkDiagnosticsAssociationFailureCause: UInt8, Sendable {
  case associationFailed = 1
  case authenticationFailed = 2
  case ssidNotFound = 3
  case unknown = 0
}
public enum MTRWiFiNetworkDiagnosticsSecurityType: UInt8, Sendable {
  case WEP = 2
  case WPA = 3
  case WPA2 = 4
  case WPA3 = 5
  case none = 1
  case unspecified = 0
}
public enum MTRWiFiNetworkDiagnosticsWiFiVersion: UInt8, Sendable {
  case a = 0
  case ac = 4
  case ah = 6
  case ax = 5
  case b = 1
  case g = 2
  case n = 3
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
  case awningTerracePatio = 19
  case awningVerticalScreen = 20
  case balloonShade = 2
  case cellularShade = 5
  case centralCurtain = 16
  case exteriorVenetianBlind = 13
  case exteriorVerticalScreen = 18
  case interiorBlind = 10
  case interiorVenetianBlind = 12
  case lateralLeftCurtain = 14
  case lateralRightCurtain = 15
  case layeredShade = 6
  case layeredShade2D = 7
  case pleatedShade = 4
  case rollerShade = 0
  case rollerShutter = 17
  case romanShade = 1
  case sheerShade = 8
  case slidingShutter = 23
  case swingingShutter = 22
  case tiltOnlyInteriorBlind = 9
  case tiltOnlyPergola = 21
  case unknown = 255
  case verticalBlindStripCurtain = 11
  case wovenWood = 3
}
public struct MTRActionsCommandBits: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let disableAction = MTRActionsCommandBits(rawValue: 1024)
  public static let disableActionWithDuration = MTRActionsCommandBits(rawValue: 2048)
  public static let enableAction = MTRActionsCommandBits(rawValue: 256)
  public static let enableActionWithDuration = MTRActionsCommandBits(rawValue: 512)
  public static let instantAction = MTRActionsCommandBits(rawValue: 1)
  public static let instantActionWithTransition = MTRActionsCommandBits(rawValue: 2)
  public static let pauseAction = MTRActionsCommandBits(rawValue: 32)
  public static let pauseActionWithDuration = MTRActionsCommandBits(rawValue: 64)
  public static let resumeAction = MTRActionsCommandBits(rawValue: 128)
  public static let startAction = MTRActionsCommandBits(rawValue: 4)
  public static let startActionWithDuration = MTRActionsCommandBits(rawValue: 8)
  public static let stopAction = MTRActionsCommandBits(rawValue: 16)
}
public enum MTRWindowCoveringType: UInt8, Sendable {
  case awning = 5
  case drapery = 4
  case projectorScreen = 9
  case rollerShade = 0
  case rollerShade2Motor = 1
  case rollerShadeExterior = 2
  case rollerShadeExterior2Motor = 3
  case shutter = 6
  case tiltBlindLiftAndTilt = 8
  case tiltBlindTiltOnly = 7
  case unknown = 255
}
public enum MTRThreadNetworkDiagnosticsNetworkFault: UInt8, Sendable {
  case hardwareFailure = 2
  case linkDown = 1
  case networkJammed = 3
  case unspecified = 0
}
public enum MTRThreadNetworkDiagnosticsRoutingRole: UInt8, Sendable {
  case REED = 4
  case endDevice = 3
  case leader = 6
  case router = 5
  case sleepyEndDevice = 2
  case unassigned = 1
  case unspecified = 0
}
public struct MTRColorControlColorCapabilities: OptionSet, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public static let colorLoopSupported = MTRColorControlColorCapabilities(rawValue: 4)
  public static let colorTemperatureSupported = MTRColorControlColorCapabilities(rawValue: 16)
  public static let enhancedHueSupported = MTRColorControlColorCapabilities(rawValue: 2)
  public static let hueSaturationSupported = MTRColorControlColorCapabilities(rawValue: 1)
  public static let xyAttributesSupported = MTRColorControlColorCapabilities(rawValue: 8)
}
public enum MTRColorControlColorLoopAction: UInt8, Sendable {
  case activateFromColorLoopStartEnhancedHue = 1
  case activateFromEnhancedCurrentHue = 2
  case deactivate = 0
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
  public static let updateStartHue = MTRColorControlColorLoopUpdateFlags(rawValue: 8)
  public static let updateTime = MTRColorControlColorLoopUpdateFlags(rawValue: 4)
}
public enum MTRColorControlHueDirection: UInt8, Sendable {
  case down = 3
  case longestDistance = 1
  case shortestDistance = 0
  case up = 2
}
public enum MTRActionsActionError: UInt8, Swift.Error, Sendable {
  case interrupted = 1
  case unknown = 0
}
public enum MTRActionsActionType: UInt8, Sendable {
  case alarm = 6
  case automation = 3
  case exception = 4
  case notification = 5
  case other = 0
  case scene = 1
  case sequence = 2
}
public enum MTRActionsEndpointListType: UInt8, Sendable {
  case other
  case room
  case zone
}
public enum MTRTimeFormatLocalizationCalendarType: UInt8, Sendable {
  case buddhist = 0
  case chinese = 1
  case coptic = 2
  case ethiopian = 3
  case gregorian = 4
  case hebrew = 5
  case indian = 6
  case islamic = 7
  case japanese = 8
  case korean = 9
  case persian = 10
  case taiwanese = 11
  case useActiveLocale = 255
}
public enum MTRTimeFormatLocalizationHourFormat: UInt8, Sendable {
  case format12hr = 0
  case format24hr = 1
  case formatUseActiveLocale = 255
}
public enum MTRTimeSynchronizationGranularity: UInt8, Sendable {
  case microsecondsGranularity = 4
  case millisecondsGranularity = 3
  case minutesGranularity = 1
  case noTimeGranularity = 0
  case secondsGranularity = 2
}
public enum MTRTimeSynchronizationTimeSource: UInt8, Sendable {
  case admin = 2
  case cloudSource = 14
  case nodeTimeCluster = 3
  case none = 0
  case unknown = 1
  case GNSS = 16
  case PTP = 15
  case matterNTP = 7
  case matterNTPNTS = 12
  case matterSNTP = 6
  case matterSNTPNTS = 11
  case mixedNTP = 8
  case mixedNTPNTS = 13
  case nonMatterNTP = 5
  case nonMatterNTPNTS = 10
  case nonMatterSNTP = 4
  case nonMatterSNTPNTS = 9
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
  case sha256 = 1
  case sha256_120 = 3
  case sha256_128 = 2
  case sha256_32 = 6
  case sha256_64 = 5
  case sha256_96 = 4
  case sha384 = 7
  case sha3_224 = 9
  case sha3_256 = 10
  case sha3_384 = 11
  case sha3_512 = 12
  case sha512 = 8
}
public enum MTROTASoftwareUpdateProviderOTAApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction = 1
  case discontinue = 2
  case proceed = 0
}
public enum MTROTASoftwareUpdateProviderOTADownloadProtocol: UInt8, Sendable {
  case HTTPS = 2
  case bdxAsynchronous = 1
  case bdxSynchronous = 0
  case vendorSpecific = 3
}
public enum MTROTASoftwareUpdateRequestorOTAAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROTASoftwareUpdateRequestorOTAChangeReason: UInt8, Sendable {
  case delayByProvider = 4
  case failure = 2
  case success = 1
  case timeOut = 3
  case unknown = 0
}
public enum MTROtaSoftwareUpdateRequestorOTAAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROtaSoftwareUpdateRequestorOTAChangeReason: UInt8, Sendable {
  case delayByProvider = 4
  case failure = 2
  case success = 1
  case timeOut = 3
  case unknown = 0
}
public enum MTROtaSoftwareUpdateProviderOTAApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction = 1
  case discontinue = 2
  case proceed = 0
}
public enum MTROtaSoftwareUpdateProviderOTADownloadProtocol: UInt8, Sendable {
  case HTTPS = 2
  case bdxAsynchronous = 1
  case bdxSynchronous = 0
  case vendorSpecific = 3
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
  public static let BLE = MTRDiscoveryCapabilities(rawValue: 2)
  public static let allMask = MTRDiscoveryCapabilities(rawValue: 7)
  public static let onNetwork = MTRDiscoveryCapabilities(rawValue: 1 << 2)
  public static let softAP = MTRDiscoveryCapabilities(rawValue: 1)
}
public struct MTRFanControlRockSupportMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let rockLeftRight = MTRFanControlRockSupportMask(rawValue: 1 << 0)
  public static let rockRound = MTRFanControlRockSupportMask(rawValue: 4)
  public static let rockUpDown = MTRFanControlRockSupportMask(rawValue: 2)
}
public struct MTRFanControlWindSettingMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let naturalWind = MTRFanControlWindSettingMask(rawValue: 2)
  public static let sleepWind = MTRFanControlWindSettingMask(rawValue: 1)
}
public struct MTRFanControlWindSupportMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let naturalWind = MTRFanControlWindSupportMask(rawValue: 2)
  public static let sleepWind = MTRFanControlWindSupportMask(rawValue: 1)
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
  /// `catch MTRInteractionError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? MTRInteractionError)?.code == code }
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
  public static let WEP = MTRNetworkCommissioningWiFiSecurity(rawValue: 2)
  public static let unencrypted = MTRNetworkCommissioningWiFiSecurity(rawValue: 1)
  public static let wepPersonal = MTRNetworkCommissioningWiFiSecurity(rawValue: 2)
  public static let wpa2Personal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 3)
  public static let wpa3Personal = MTRNetworkCommissioningWiFiSecurity(rawValue: 1 << 4)
  public static let wpaPersonal = MTRNetworkCommissioningWiFiSecurity(rawValue: 4)
}
public enum MTRAccessControlChangeType: UInt8, Sendable {
  case added = 1
  case changed = 0
  case removed = 2
}
public enum MTRAccessControlEntryPrivilege: UInt8, Sendable {
  case administer = 5
  case manage = 4
  case operate = 3
  case proxyView = 2
  case view = 1
}
public enum MTRAccessControlPrivilege: UInt8, Sendable {
  case administer = 5
  case manage = 4
  case operate = 3
  case proxyView = 2
  case view = 1
}
public enum MTRAdministratorCommissioningStatusCode: UInt8, Sendable {
  case busy = 2
  case pakeParameterError = 3
  case windowNotOpen = 4
}
public enum MTRAudioOutputOutputType: UInt8, Sendable {
  case BT = 1
  case HDMI = 0
  case headphone = 3
  case `internal` = 4
  case optical = 2
  case other = 5
  public static var bt: MTRAudioOutputOutputType { .BT }
  public static var hdmi: MTRAudioOutputOutputType { .BT }
}
public enum MTRBasicInformationColor: UInt8, Sendable {
  case aqua = 10
  case black = 0
  case blue = 8
  case brass = 17
  case chrome = 16
  case copper = 18
  case fuchsia = 12
  case gold = 20
  case gray = 7
  case green = 2
  case lime = 9
  case maroon = 4
  case navy = 1
  case nickel = 15
  case olive = 6
  case purple = 5
  case red = 11
  case silver = 19
  case teal = 3
  case white = 14
  case yellow = 13
}
public enum MTRBasicInformationProductFinish: UInt8, Sendable {
  case fabric = 5
  case matte = 1
  case other = 0
  case polished = 3
  case rugged = 4
  case satin = 2
}
public enum MTRBridgedDeviceBasicInformationColor: UInt8, Sendable {
  case aqua = 10
  case black = 0
  case blue = 8
  case brass = 17
  case chrome = 16
  case copper = 18
  case fuchsia = 12
  case gold = 20
  case gray = 7
  case green = 2
  case lime = 9
  case maroon = 4
  case navy = 1
  case nickel = 15
  case olive = 6
  case purple = 5
  case red = 11
  case silver = 19
  case teal = 3
  case white = 14
  case yellow = 13
}
public enum MTRBridgedDeviceBasicInformationProductFinish: UInt8, Sendable {
  case fabric = 5
  case matte = 1
  case other = 0
  case polished = 3
  case rugged = 4
  case satin = 2
}
public enum MTRChannelLineupInfoType: UInt8, Sendable {
  case MSO
  public static var mso: MTRChannelLineupInfoType { .MSO }
}
public enum MTRCommandIDType: UInt32, Sendable {
  case MTRClusterActionsCommandDisableActionID = 10
  case MTRClusterActionsCommandDisableActionWithDurationID = 11
  case MTRClusterActionsCommandEnableActionWithDurationID = 9
  case MTRClusterBasicCommandMfgSpecificPingID = 268566528
  case MTRClusterColorControlCommandColorLoopSetID = 68
  case MTRClusterColorControlCommandEnhancedMoveToHueAndSaturationID = 67
  case MTRClusterColorControlCommandMoveColorTemperatureID = 75
  case MTRClusterColorControlCommandStepColorTemperatureID = 76
  case MTRClusterColorControlCommandStopMoveStepID = 71
  case MTRClusterDoorLockCommandClearCredentialID = 38
  case MTRClusterDoorLockCommandClearHolidayScheduleID = 19
  case MTRClusterDoorLockCommandClearUserID = 29
  case MTRClusterDoorLockCommandClearWeekDayScheduleID = 13
  case MTRClusterDoorLockCommandClearYearDayScheduleID = 16
  case MTRClusterDoorLockCommandGetCredentialStatusID = 36
  case MTRClusterDoorLockCommandGetCredentialStatusResponseID = 37
  case MTRClusterDoorLockCommandGetHolidayScheduleID = 18
  case MTRClusterDoorLockCommandGetUserID = 27
  case MTRClusterDoorLockCommandGetUserResponseID = 28
  case MTRClusterDoorLockCommandGetWeekDayScheduleID = 12
  case MTRClusterDoorLockCommandGetYearDayScheduleID = 15
  case MTRClusterDoorLockCommandSetCredentialID = 34
  case MTRClusterDoorLockCommandSetCredentialResponseID = 35
  case MTRClusterDoorLockCommandSetHolidayScheduleID = 17
  case MTRClusterDoorLockCommandSetUserID = 26
  case MTRClusterDoorLockCommandSetYearDayScheduleID = 14
  case MTRClusterGroupsCommandAddGroupIfIdentifyingID = 5
  case MTRClusterGroupsCommandGetGroupMembershipID = 2
  case MTRClusterGroupsCommandRemoveAllGroupsID = 4
  case MTRClusterGroupsCommandRemoveGroupID = 3
  case MTRClusterGroupsCommandViewGroupID = 1
  case MTRClusterIdentifyCommandIdentifyID = 0
  case MTRClusterIdentifyCommandTriggerEffectID = 64
  case MTRClusterLevelControlCommandMoveToClosestFrequencyID = 8
  case MTRClusterLevelControlCommandStepWithOnOffID = 6
  case MTRClusterLevelControlCommandStopWithOnOffID = 7
  case MTRClusterOnOffCommandOnWithRecallGlobalSceneID = 65
  case MTRClusterOnOffCommandOnWithTimedOffID = 66
  case MTRClusterTestClusterCommandTestEmitTestEventRequestID = 20
  case MTRClusterTestClusterCommandTestEmitTestFabricScopedEventRequestID = 21
  case clusterBridgedDeviceBasicInformationCommandKeepActiveID = 128
  case clusterDoorLockCommandClearAliroReaderConfigID = 41
  case clusterDoorLockCommandSetAliroReaderConfigID = 40
  case clusterDoorLockCommandUnboltDoorID = 39
  case clusterThermostatCommandAtomicRequestID = 254
  case clusterThermostatCommandAtomicResponseID = 253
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
  case custom = 2
  case invalid = 3
  case standard = 0
  case userActionRequired = 1
}
public enum MTRCommissioningStatus: Int, Sendable {
  case discoveringMoreDevices = 3
  case failed = 2
  case success = 1
  case unknown = 0
}
public enum MTRDeviceState: UInt, Sendable {
  case reachable = 1
  case unknown = 0
  case unreachable = 2
}
public enum MTRDiagnosticLogsIntent: UInt8, Sendable {
  case crashLogs = 2
  case endUserSupport = 0
  case networkDiag = 1
}
public enum MTRDiagnosticLogsLogsIntent: UInt8, Sendable {
  case crashLogs = 2
  case endUserSupport = 0
  case networkDiag = 1
}
public enum MTRDiagnosticLogsLogsTransferProtocol: UInt8, Sendable {
  case BDX = 1
  case responsePayload = 0
}
public enum MTRDiagnosticLogsTransferProtocol: UInt8, Sendable {
  case BDX = 1
  case responsePayload = 0
}
public enum MTRDoorLockDlAlarmCode: UInt8, Sendable {
  case doorAjar = 7
  case doorForcedOpen = 6
  case forcedUser = 8
  case frontEsceutcheonRemoved = 5
  case lockFactoryReset = 1
  case lockJammed = 0
  case lockRadioPowerCycled = 3
  case wrongCodeEntryLimit = 4
}
public enum MTRDoorLockDlCredentialRule: UInt8, Sendable {
  case single = 0
  case tri = 2
}
public enum MTRDoorLockDlCredentialType: UInt8, Sendable {
  case PIN = 1
  case RFID = 2
  case face = 5
  case fingerVein = 4
  case fingerprint = 3
  case programmingPIN = 0
}
public enum MTRDoorLockDlDataOperationType: UInt8, Sendable {
  case add
  case clear
  case modify
}
public enum MTRDoorLockDlLockOperationType: UInt8, Sendable {
  case forcedUserEvent = 3
  case lock = 0
  case nonAccessUserEvent = 2
  case unlock = 1
}
public enum MTRDoorLockDlOperationError: UInt8, Swift.Error, Sendable {
  case disabledUserDenied = 2
  case insufficientBattery = 4
  case invalidCredential = 1
  case restricted = 3
  case unspecified = 0
}
public enum MTRDoorLockDlOperationSource: UInt8, Sendable {
  case RFID = 8
  case auto = 4
  case biometric = 9
  case button = 5
  case keypad = 3
  case manual = 1
  case proprietaryRemote = 2
  case remote = 7
  case schedule = 6
  case unspecified = 0
}
public enum MTRDoorLockDlUserType: UInt8, Sendable {
  case disposableUser = 6
  case expiringUser = 7
  case forcedUser = 5
  case nonAccessUser = 4
  case programmingUser = 3
  case remoteOnlyUser = 9
  case scheduleRestrictedUser = 8
  case unrestrictedUser = 0
  case weekDayScheduleUser = 2
  case yearDayScheduleUser = 1
}
public enum MTRDoorLockOperationEventCode: UInt8, Sendable {
  case autoLock = 10
  case keyLock = 8
  case keyUnlock = 9
  case lock = 1
  case lockInvalidPinOrId = 3
  case lockInvalidSchedule = 4
  case manualLock = 13
  case manualUnlock = 14
  case oneTouchLock = 7
  case scheduleLock = 11
  case scheduleUnlock = 12
  case unknownOrMfgSpecific = 0
  case unlock = 2
  case unlockInvalidPinOrId = 5
  case unlockInvalidSchedule = 6
}
public enum MTRDoorLockProgrammingEventCode: UInt8, Sendable {
  case idAdded = 5
  case idDeleted = 6
  case masterCodeChanged = 1
  case pinAdded = 2
  case pinChanged = 4
  case pinDeleted = 3
  case unknownOrMfgSpecific = 0
}
public enum MTREthernetNetworkDiagnosticsPHYRate: UInt8, Sendable {
  case rate100G = 7
  case rate100M = 1
  case rate10G = 5
  case rate10M = 0
  case rate1G = 2
  case rate200G = 8
  case rate25G = 3
  case rate400G = 9
  case rate40G = 6
  case rate5G = 4
}
public enum MTREthernetNetworkDiagnosticsPHYRateType: UInt8, Sendable {
  case type1000M = 2
  case type100G = 7
  case type100M = 1
  case type10G = 5
  case type10M = 0
  case type200G = 8
  case type25G = 3
  case type400G = 9
  case type40G = 6
  case type5G = 4
}
public enum MTREventIDType: UInt32, Sendable {
  case MTRClusterAccessControlEventAccessControlEntryChangedID = 0
  case MTRClusterAccessControlEventAccessControlExtensionChangedID = 1
  case MTRClusterBasicEventReachableChangedID = 3
  case MTRClusterPumpConfigurationAndControlEventAirDetectionID = 15
  case MTRClusterPumpConfigurationAndControlEventElectronicFatalFailureID = 12
  case MTRClusterPumpConfigurationAndControlEventElectronicNonFatalFailureID = 11
  case MTRClusterPumpConfigurationAndControlEventGeneralFaultID = 13
  case MTRClusterPumpConfigurationAndControlEventLeakageID = 14
  case MTRClusterPumpConfigurationAndControlEventTurbineOperationID = 16
  case MTRClusterSwitchEventMultiPressCompleteID = 6
  case MTRClusterSwitchEventMultiPressOngoingID = 5
  case clusterSmokeCOAlarmEventAllClearID = 10
  case clusterSmokeCOAlarmEventInterconnectCOAlarmID = 9
  case clusterSmokeCOAlarmEventInterconnectSmokeAlarmID = 8
  case clusterSmokeCOAlarmEventMuteEndedID = 7
  case clusterAccessControlEventFabricRestrictionReviewUpdateID = 2
  case clusterBridgedDeviceBasicInformationEventActiveChangedID = 128
  case clusterTimeSynchronizationEventMissingTrustedTimeSourceID = 4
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
  case critical = 2
  case debug = 0
  case info = 1
}
public enum MTREventTimeType: UInt, Sendable {
  case systemUpTime
  case timestampDate
}
public enum MTRFanControlFanModeSequenceType: UInt8, Sendable {
  case offLowHigh = 1
  case offLowHighAuto = 3
  case offLowMedHigh = 0
  case offLowMedHighAuto = 2
  case offOn = 5
  case offOnAuto = 4
}
public enum MTRFanControlFanModeType: UInt8, Sendable {
  case auto = 5
  case high = 3
  case low = 1
  case medium = 2
  case off = 0
  case on = 4
  case smart = 6
}
public enum MTRGeneralCommissioningCommissioningError: UInt8, Swift.Error, Sendable {
  case OK = 0
  case busyWithOtherAdmin = 4
  case invalidAuthentication = 2
  case noFailSafe = 3
  case valueOutsideRange = 1
  public static var ok: MTRGeneralCommissioningCommissioningError { .OK }
}
public enum MTRGeneralCommissioningRegulatoryLocationType: UInt8, Sendable {
  case indoor = 0
  case indoorOutdoor = 2
  case outdoor = 1
}
public enum MTRGeneralDiagnosticsBootReason: UInt8, Sendable {
  case brownOutReset = 2
  case hardwareWatchdogReset = 4
  case powerOnReboot = 1
  case softwareReset = 6
  case softwareUpdateCompleted = 5
  case softwareWatchdogReset = 3
  case unspecified = 0
}
public enum MTRGeneralDiagnosticsBootReasonType: UInt8, Sendable {
  case brownOutReset = 2
  case hardwareWatchdogReset = 4
  case powerOnReboot = 1
  case softwareReset = 6
  case softwareUpdateCompleted = 5
  case softwareWatchdogReset = 3
  case unspecified = 0
}
public enum MTRGeneralDiagnosticsHardwareFault: UInt8, Sendable {
  case audioOutputFault = 7
  case nonResettableOverTemp = 4
  case nonVolatileMemoryError = 9
  case powerSource = 5
  case radio = 1
  case resettableOverTemp = 3
  case sensor = 2
  case tamperDetected = 10
  case unspecified = 0
  case userInterfaceFault = 8
  case visualDisplayFault = 6
}
public enum MTRGeneralDiagnosticsHardwareFaultType: UInt8, Sendable {
  case audioOutputFault = 7
  case nonResettableOverTemp = 4
  case nonVolatileMemoryError = 9
  case powerSource = 5
  case radio = 1
  case resettableOverTemp = 3
  case sensor = 2
  case tamperDetected = 10
  case unspecified = 0
  case userInterfaceFault = 8
  case visualDisplayFault = 6
}
public enum MTRGeneralDiagnosticsInterfaceType: UInt8, Sendable {
  case cellular = 3
  case ethernet = 2
  case thread = 4
  case unspecified = 0
  case wiFi = 1
}
public enum MTRGeneralDiagnosticsNetworkFault: UInt8, Sendable {
  case connectionFailed = 3
  case hardwareFailure = 1
  case networkJammed = 2
  case unspecified = 0
}
public enum MTRGeneralDiagnosticsNetworkFaultType: UInt8, Sendable {
  case connectionFailed = 3
  case hardwareFailure = 1
  case networkJammed = 2
  case unspecified = 0
}
public enum MTRGeneralDiagnosticsRadioFault: UInt8, Sendable {
  case bleFault = 5
  case cellularFault = 2
  case ethernetFault = 6
  case nfcFault = 4
  case threadFault = 3
  case unspecified = 0
  case wiFiFault = 1
}
public enum MTRGeneralDiagnosticsRadioFaultType: UInt8, Sendable {
  case bleFault = 5
  case cellularFault = 2
  case ethernetFault = 6
  case nfcFault = 4
  case threadFault = 3
  case unspecified = 0
  case wiFiFault = 1
}
public enum MTRGroupKeyManagementGroupKeySecurityPolicy: UInt8, Sendable {
  case cacheAndSync = 1
  case trustFirst = 0
}
public enum MTRIdentifyEffectIdentifier: UInt8, Sendable {
  case blink = 0
  case breathe = 1
  case channelChange = 11
  case finishEffect = 254
  case okay = 2
  case stopEffect = 255
}
public enum MTRIdentifyEffectVariant: UInt8, Sendable {
  case `default`
}
public enum MTRIdentifyType: UInt8, Sendable {
  case actuator = 5
  case audibleBeep = 3
  case display = 4
  case lightOutput = 1
  case none = 0
  case visibleIndicator = 2
  public static var visibleLED: MTRIdentifyType { .none }
  public static var visibleLight: MTRIdentifyType { .none }
}
public enum MTRIlluminanceMeasurementLightSensorType: UInt8, Sendable {
  case CMOS = 1
  case photodiode = 0
}
public enum MTRKeypadInputCecKeyCode: UInt8, Sendable {
  case F5 = 117
  case angle = 80
  case backward = 76
  case channelDown = 49
  case channelUp = 48
  case clear = 44
  case contentsMenu = 11
  case data = 118
  case displayInformation = 53
  case dot = 42
  case down = 2
  case eject = 74
  case electronicProgramGuide = 83
  case enter = 43
  case exit = 13
  case f1Blue = 113
  case f2Red = 114
  case f3Green = 115
  case f4Yellow = 116
  case fastForward = 73
  case favoriteMenu = 12
  case forward = 75
  case help = 54
  case initialConfiguration = 85
  case inputSelect = 52
  case left = 3
  case leftDown = 8
  case leftUp = 7
  case mediaContextSensitiveMenu = 17
  case mediaTopMenu = 16
  case mute = 67
  case muteFunction = 101
  case nextFavorite = 47
  case number0OrNumber10 = 32
  case number11 = 30
  case number12 = 31
  case numberEntryMode = 29
  case numbers1 = 33
  case numbers2 = 34
  case numbers3 = 35
  case numbers4 = 36
  case numbers5 = 37
  case numbers6 = 38
  case numbers7 = 39
  case numbers8 = 40
  case numbers9 = 41
  case pageDown = 56
  case pageUp = 55
  case pause = 70
  case pausePlayFunction = 97
  case pauseRecord = 78
  case pauseRecordFunction = 99
  case play = 68
  case playFunction = 96
  case power = 64
  case powerOffFunction = 108
  case powerOnFunction = 109
  case powerToggleFunction = 107
  case previousChannel = 50
  case record = 71
  case recordFunction = 98
  case reserved = 79
  case restoreVolumeFunction = 102
  case rewind = 72
  case right = 4
  case rightDown = 6
  case rightUp = 5
  case rootMenu = 9
  case select = 0
  case selectAudioInputFunction = 106
  case selectAvInputFunction = 105
  case selectBroadcastType = 86
  case selectMediaFunction = 104
  case selectSoundPresentation = 87
  case setupMenu = 10
  case soundSelect = 51
  case stop = 69
  case stopFunction = 100
  case stopRecord = 77
  case subPicture = 81
  case timerProgramming = 84
  case tuneFunction = 103
  case up = 1
  case videoOnDemand = 82
  case volumeDown = 66
  case volumeUp = 65
}
public enum MTRLogType: Int, Sendable {
  case detail = 3
  case error = 1
  case progress = 2
}
public enum MTRMediaInputInputType: UInt8, Sendable {
  case HDMI = 4
  case SCART = 9
  case USB = 10
  case aux = 1
  case coax = 2
  case composite = 3
  case input = 5
  case `internal` = 0
  case line = 6
  case optical = 7
  case other = 11
  case video = 8
  public static var hdmi: MTRMediaInputInputType { .HDMI }
  public static var scart: MTRMediaInputInputType { .HDMI }
  public static var usb: MTRMediaInputInputType { .HDMI }
}
public enum MTRNetworkCommissioningWiFiBand: UInt8, Sendable {
  case band1G = 5
  case band2G4 = 0
  case band3G65 = 1
  case band5G = 2
  case band60G = 4
  case band6G = 3
}
public enum MTROccupancySensingOccupancySensorType: UInt8, Sendable {
  case PIR = 0
  case physicalContact = 3
  case pirAndUltrasonic = 2
  case ultrasonic = 1
}
public enum MTROnOffDelayedAllOffEffectVariant: UInt8, Sendable {
  case delayedOffFastFade = 0
  case delayedOffSlowFade = 2
  case noFade = 1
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
  case NFC = 2
  case manualCode = 1
  case qrCode = 0
}
public enum MTROperationalCredentialsCertificateChainType: UInt8, Sendable {
  case dacCertificate = 1
  case paiCertificate = 2
}
public enum MTROptionalQRCodeInfoType: UInt, Sendable {
  case int32 = 2
  case string = 1
  case unknown = 0
}
public enum MTRPowerSourceBatApprovedChemistry: UInt16, Sendable {
  case alkaline = 1
  case leadAcid = 16
  case lithiumCarbonFluoride = 2
  case lithiumChromiumOxide = 3
  case lithiumCobaltOxide = 17
  case lithiumCopperOxide = 4
  case lithiumIon = 18
  case lithiumIonPolymer = 19
  case lithiumIronDisulfide = 5
  case lithiumIronPhosphate = 20
  case lithiumManganeseDioxide = 6
  case lithiumSulfur = 21
  case lithiumThionylChloride = 7
  case lithiumTitanate = 22
  case magnesium = 8
  case mercuryOxide = 9
  case nickelCadmium = 23
  case nickelHydrogen = 24
  case nickelIron = 25
  case nickelMetalHydride = 26
  case nickelOxyhydride = 10
  case nickelZinc = 27
  case silverOxide = 11
  case silverZinc = 28
  case sodiumIon = 29
  case sodiumSulfur = 30
  case unspecified = 0
  case zincAir = 12
  case zincBromide = 31
  case zincCarbon = 13
  case zincCerium = 32
  case zincChloride = 14
  case zincManganeseDioxide = 15
}
public enum MTRPowerSourceBatChargeFault: UInt8, Sendable {
  case ambientTooCold = 2
  case ambientTooHot = 1
  case batteryAbsent = 5
  case batteryOverVoltage = 6
  case batteryTooCold = 4
  case batteryTooHot = 3
  case batteryUnderVoltage = 7
  case chargerOverVoltage = 8
  case chargerUnderVoltage = 9
  case safetyTimeout = 10
  case unspecified = 0
  public static var unspecfied: MTRPowerSourceBatChargeFault { .ambientTooCold }
}
public enum MTRPowerSourceBatChargeLevel: UInt8, Sendable {
  case OK = 0
  case critical = 2
  case warning = 1
  public static var ok: MTRPowerSourceBatChargeLevel { .OK }
}
public enum MTRPowerSourceBatCommonDesignation: UInt16, Sendable {
  case designation10180 = 62
  case designation10280 = 63
  case designation10440 = 64
  case designation12AA = 8
  case designation14250 = 65
  case designation14430 = 66
  case designation14500 = 67
  case designation14650 = 68
  case designation15270 = 69
  case designation15v0 = 23
  case designation16340 = 70
  case designation17500 = 72
  case designation17670 = 73
  case designation18350 = 74
  case designation18500 = 75
  case designation18650 = 76
  case designation19670 = 77
  case designation22v5 = 24
  case designation25500 = 78
  case designation26650 = 79
  case designation2CR5 = 31
  case designation30v0 = 25
  case designation32600 = 80
  case designation45v0 = 26
  case designation4SR44 = 20
  case designation4v5 = 5
  case designation523 = 21
  case designation531 = 22
  case designation67v5 = 27
  case designation6v0 = 6
  case designation9v0 = 7
  case designationA = 10
  case designationA10 = 57
  case designationA13 = 58
  case designationA23 = 16
  case designationA27 = 17
  case designationA312 = 59
  case designationA5 = 56
  case designationA675 = 60
  case designationAA = 2
  case designationAAA = 1
  case designationAAAA = 9
  case designationAC41E = 61
  case designationB = 11
  case designationBA5800 = 18
  case designationC = 3
  case designationCR123A = 29
  case designationCR2 = 30
  case designationCRP2 = 32
  case designationCRV3 = 33
  case designationD = 4
  case designationDuplex = 19
  case designationF = 12
  case designationJ = 28
  case designationLR932 = 55
  case designationN = 13
  case designationNo6 = 14
  case designationRCR123A = 71
  case designationSR41 = 34
  case designationSR43 = 35
  case designationSR44 = 36
  case designationSR45 = 37
  case designationSR48 = 38
  case designationSR516 = 52
  case designationSR54 = 39
  case designationSR55 = 40
  case designationSR57 = 41
  case designationSR58 = 42
  case designationSR59 = 43
  case designationSR60 = 44
  case designationSR63 = 45
  case designationSR64 = 46
  case designationSR65 = 47
  case designationSR66 = 48
  case designationSR67 = 49
  case designationSR68 = 50
  case designationSR69 = 51
  case designationSR712 = 54
  case designationSR731 = 53
  case designationSubC = 15
  case designationUnspecified = 0
}
public enum MTRPowerSourceBatFault: UInt8, Sendable {
  case overTemp = 1
  case underTemp = 2
  case unspecified = 0
  public static var unspecfied: MTRPowerSourceBatFault { .overTemp }
}
public enum MTRPowerSourceBatReplaceability: UInt8, Sendable {
  case factoryReplaceable = 3
  case notReplaceable = 1
  case unspecified = 0
  case userReplaceable = 2
}
public enum MTRPowerSourceWiredCurrentType: UInt8, Sendable {
  case AC
  case DC
}
public enum MTRPowerSourceWiredFault: UInt8, Sendable {
  case overVoltage = 1
  case underVoltage = 2
  case unspecified = 0
  public static var unspecfied: MTRPowerSourceWiredFault { .overVoltage }
}
public enum MTRThermostatControlSequence: UInt8, Sendable {
  case coolingAndHeating = 4
  case coolingAndHeatingWithReheat = 5
  case coolingOnly = 0
  case coolingWithReheat = 1
  case heatingOnly = 2
  case heatingWithReheat = 3
}
public enum MTRTransportType: UInt8, Sendable {
  case BLE = 2
  case TCP = 3
  case UDP = 1
  case undefined = 0
  case NFC = 5
  case proxy = 7
  case threadMeshcop = 6
  case wiFiPAF = 4
}
public enum MTRUnitLocalizationTempUnit: UInt8, Sendable {
  case celsius = 1
  case fahrenheit = 0
  case kelvin = 2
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
  case OK = 0
  case critical = 2
  case warning = 1
}
public enum MTRActivatedCarbonFilterMonitoringDegradationDirection: UInt8, Sendable {
  case down = 1
  case up = 0
}
public enum MTRActivatedCarbonFilterMonitoringProductIdentifierType: UInt8, Sendable {
  case EAN = 2
  case GTIN14 = 3
  case GTIN8 = 1
  case OEM = 4
  case UPC = 0
}
public enum MTRAirQuality: UInt8, Sendable {
  case extremelyPoor = 6
  case fair = 2
  case good = 1
  case moderate = 3
  case poor = 4
  case unknown = 0
  case veryPoor = 5
}
public enum MTRCarbonDioxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRCarbonDioxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRCarbonDioxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRCarbonMonoxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRCarbonMonoxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRCarbonMonoxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRDiagnosticLogType: Int, Sendable {
  case crash = 2
  case endUserSupport = 0
  case networkDiagnostics = 1
}
public enum MTRElectricalPowerMeasurementMeasurementType: UInt16, Sendable {
  case activeCurrent = 2
  case activePower = 5
  case apparentCurrent = 4
  case apparentPower = 7
  case electricalEnergy = 14
  case frequency = 11
  case neutralCurrent = 13
  case powerFactor = 12
  case reactiveCurrent = 3
  case reactivePower = 6
  case rmsCurrent = 9
  case rmsPower = 10
  case rmsVoltage = 8
  case unspecified = 0
  case voltage = 1
}
public enum MTRFanControlAirflowDirection: UInt8, Sendable {
  case forward
  case reverse
}
public enum MTRFanControlFanModeSequence: UInt8, Sendable {
  case offHigh = 5
  case offHighAuto = 4
  case offLowHigh = 1
  case offLowHighAuto = 3
  case offLowMedHigh = 0
  case offLowMedHighAuto = 2
  public static var offOn: MTRFanControlFanModeSequence { .offHigh }
  public static var offOnAuto: MTRFanControlFanModeSequence { .offHigh }
}
public enum MTRFanControlStepDirection: UInt8, Sendable {
  case decrease = 1
  case increase = 0
}
public enum MTRFormaldehydeConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRFormaldehydeConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRFormaldehydeConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRHEPAFilterMonitoringChangeIndication: UInt8, Sendable {
  case OK = 0
  case critical = 2
  case warning = 1
}
public enum MTRHEPAFilterMonitoringDegradationDirection: UInt8, Sendable {
  case down = 1
  case up = 0
}
public enum MTRHEPAFilterMonitoringProductIdentifierType: UInt8, Sendable {
  case EAN = 2
  case GTIN14 = 3
  case GTIN8 = 1
  case OEM = 4
  case UPC = 0
}
public enum MTRKeypadInputCECKeyCode: UInt8, Sendable {
  case F5 = 117
  case angle = 80
  case backward = 76
  case channelDown = 49
  case channelUp = 48
  case clear = 44
  case contentsMenu = 11
  case data = 118
  case displayInformation = 53
  case dot = 42
  case down = 2
  case eject = 74
  case electronicProgramGuide = 83
  case enter = 43
  case exit = 13
  case f1Blue = 113
  case f2Red = 114
  case f3Green = 115
  case f4Yellow = 116
  case fastForward = 73
  case favoriteMenu = 12
  case forward = 75
  case help = 54
  case initialConfiguration = 85
  case inputSelect = 52
  case left = 3
  case leftDown = 8
  case leftUp = 7
  case mediaContextSensitiveMenu = 17
  case mediaTopMenu = 16
  case mute = 67
  case muteFunction = 101
  case nextFavorite = 47
  case number0OrNumber10 = 32
  case number11 = 30
  case number12 = 31
  case numberEntryMode = 29
  case numbers1 = 33
  case numbers2 = 34
  case numbers3 = 35
  case numbers4 = 36
  case numbers5 = 37
  case numbers6 = 38
  case numbers7 = 39
  case numbers8 = 40
  case numbers9 = 41
  case pageDown = 56
  case pageUp = 55
  case pause = 70
  case pausePlayFunction = 97
  case pauseRecord = 78
  case pauseRecordFunction = 99
  case play = 68
  case playFunction = 96
  case power = 64
  case powerOffFunction = 108
  case powerOnFunction = 109
  case powerToggleFunction = 107
  case previousChannel = 50
  case record = 71
  case recordFunction = 98
  case reserved = 79
  case restoreVolumeFunction = 102
  case rewind = 72
  case right = 4
  case rightDown = 6
  case rightUp = 5
  case rootMenu = 9
  case select = 0
  case selectAudioInputFunction = 106
  case selectAvInputFunction = 105
  case selectBroadcastType = 86
  case selectMediaFunction = 104
  case selectSoundPresentation = 87
  case setupMenu = 10
  case soundSelect = 51
  case stop = 69
  case stopFunction = 100
  case stopRecord = 77
  case subPicture = 81
  case timerProgramming = 84
  case tuneFunction = 103
  case up = 1
  case videoOnDemand = 82
  case volumeDown = 66
  case volumeUp = 65
}
public enum MTRNitrogenDioxideConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRNitrogenDioxideConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRNitrogenDioxideConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTROTASoftwareUpdateProviderApplyUpdateAction: UInt8, Sendable {
  case awaitNextAction = 1
  case discontinue = 2
  case proceed = 0
}
public enum MTROTASoftwareUpdateProviderDownloadProtocol: UInt8, Sendable {
  case HTTPS = 2
  case bdxAsynchronous = 1
  case bdxSynchronous = 0
  case vendorSpecific = 3
}
public enum MTROTASoftwareUpdateRequestorAnnouncementReason: UInt8, Sendable {
  case simpleAnnouncement
  case updateAvailable
  case urgentUpdateAvailable
}
public enum MTROTASoftwareUpdateRequestorChangeReason: UInt8, Sendable {
  case delayByProvider = 4
  case failure = 2
  case success = 1
  case timeOut = 3
  case unknown = 0
}
public enum MTROzoneConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTROzoneConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTROzoneConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRPM10ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRPM10ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRPM10ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRPM1ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRPM1ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRPM1ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRPM25ConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRPM25ConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRPM25ConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRRVCCleanModeModeTag: UInt16, Sendable {
  case deepClean = 16384
  case mop = 16386
  case vacuum = 16385
  case auto = 0
  case day = 9
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case quick = 1
  case quiet = 2
  case vacation = 5
}
public enum MTRRVCCleanModeStatusCode: UInt8, Sendable {
  case cleaningInProgress = 64
}
public enum MTRRVCRunModeModeTag: UInt16, Sendable {
  case cleaning = 16385
  case idle = 16384
  case auto = 0
  case day = 9
  case lowEnergy = 4
  case lowNoise = 3
  case mapping = 16386
  case max = 7
  case min = 6
  case night = 8
  case quick = 1
  case quiet = 2
  case vacation = 5
}
public enum MTRRVCRunModeStatusCode: UInt8, Sendable {
  case batteryLow = 72
  case dustBinFull = 67
  case dustBinMissing = 66
  case mopCleaningPadMissing = 71
  case stuck = 65
  case waterTankEmpty = 68
  case waterTankLidOpen = 70
  case waterTankMissing = 69
}
public enum MTRRadonConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRRadonConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRRadonConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRSmokeCOAlarmEndOfService: UInt8, Sendable {
  case expired = 1
  case normal = 0
}
public enum MTRSmokeCOAlarmSensitivity: UInt8, Sendable {
  case high = 0
  case low = 2
  case standard = 1
}
public enum MTRStorageSecurityLevel: UInt, Sendable {
  case notSecure = 1
  case secure = 0
}
public enum MTRStorageSharingType: UInt, Sendable {
  case notShared = 0
  case sameACLs = 2
  case sameFabric = 3
  case sameIdentity = 1
}
public enum MTRThermostatControlSequenceOfOperation: UInt8, Sendable {
  case coolingAndHeating = 4
  case coolingAndHeatingWithReheat = 5
  case coolingOnly = 0
  case coolingWithReheat = 1
  case heatingOnly = 2
  case heatingWithReheat = 3
}
public enum MTRThermostatUserInterfaceConfigurationKeypadLockout: UInt8, Sendable {
  case lockout1 = 1
  case lockout2 = 2
  case lockout3 = 3
  case lockout4 = 4
  case lockout5 = 5
  case noLockout = 0
}
public enum MTRThermostatUserInterfaceConfigurationScheduleProgrammingVisibility: UInt8, Sendable {
  case scheduleProgrammingDenied = 1
  case scheduleProgrammingPermitted = 0
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementLevelValue: UInt8, Sendable {
  case critical = 4
  case high = 3
  case low = 1
  case medium = 2
  case unknown = 0
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementMeasurementMedium: UInt8, Sendable {
  case air = 0
  case soil = 2
  case water = 1
}
public enum MTRTotalVolatileOrganicCompoundsConcentrationMeasurementMeasurementUnit: UInt8, Sendable {
  case BQM3 = 7
  case MGM3 = 3
  case NGM3 = 5
  case PM3 = 6
  case PPB = 1
  case PPM = 0
  case PPT = 2
  case UGM3 = 4
}
public enum MTRValveConfigurationAndControlStatusCode: UInt8, Sendable {
  case failureDueToFault = 2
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
  case OTT = 3
  case cable = 1
  case satellite = 0
  case terrestrial = 2
}
public enum MTRColorControlDirection: UInt8, Sendable {
  case down = 3
  case longest = 1
  case shortest = 0
  case up = 2
}
public enum MTRColorControlDriftCompensation: UInt8, Sendable {
  case none = 0
  case opticalColorMonitoringAndFeedback = 4
  case opticalLuminanceMonitoringAndFeedback = 3
  case otherOrUnknown = 1
  case temperatureMonitoring = 2
}
public enum MTRDeviceEnergyManagementAdjustmentCause: UInt8, Sendable {
  case gridOptimization = 1
  case localOptimization = 0
}
public enum MTRDeviceEnergyManagementCause: UInt8, Sendable {
  case cancelled = 4
  case fault = 2
  case normalCompletion = 0
  case offline = 1
  case userOptOut = 3
}
public enum MTRDeviceEnergyManagementCostType: UInt8, Sendable {
  case comfort = 2
  case financial = 0
  case ghgEmissions = 1
  case temperature = 3
}
public enum MTRDeviceEnergyManagementESAType: UInt8, Sendable {
  case EVSE = 0
  case batteryStorage = 5
  case cooking = 10
  case dishwasher = 9
  case fridgeFreezer = 7
  case homeWaterPump = 11
  case irrigationWaterPump = 12
  case other = 255
  case poolPump = 13
  case solarPV = 6
  case spaceCooling = 3
  case spaceHeating = 1
  case spaceHeatingCooling = 4
  case washingMachine = 8
  case waterHeating = 2
}
public enum MTRDeviceEnergyManagementForecastUpdateReason: UInt8, Sendable {
  case gridOptimization = 2
  case internalOptimization = 0
  case localOptimization = 1
}
public enum MTRDeviceEnergyManagementModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case deviceOptimization = 16385
  case gridOptimization = 16387
  case localOptimization = 16386
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case noOptimization = 16384
  case quick = 1
  case quiet = 2
  case vacation = 5
}
public enum MTRDeviceEnergyManagementPowerAdjustReason: UInt8, Sendable {
  case gridOptimizationAdjustment = 2
  case localOptimizationAdjustment = 1
  case noAdjustment = 0
}
public enum MTRDeviceTypeIDType: UInt32, Sendable {
  case EVSEID = 1292
  case aggregatorID = 14
  case airPurifierID = 45
  case airQualitySensorID = 44
  case basicVideoPlayerID = 40
  case batteryStorageID = 24
  case bridgedNodeID = 19
  case castingVideoClientID = 41
  case castingVideoPlayerID = 35
  case colorDimmerSwitchID = 261
  case colorTemperatureLightID = 268
  case contactSensorID = 21
  case contentAppID = 36
  case controlBridgeID = 2112
  case cookSurfaceID = 119
  case cooktopID = 120
  case deviceEnergyManagementID = 1293
  case dimmableLightID = 257
  case dimmablePlugInUnitID = 267
  case dimmerSwitchID = 260
  case dishwasherID = 117
  case doorLockControllerID = 11
  case doorLockID = 10
  case electricalSensorID = 1296
  case extendedColorLightID = 269
  case extractorHoodID = 122
  case fanID = 43
  case flowSensorID = 774
  case genericSwitchID = 15
  case heatPumpID = 777
  case humiditySensorID = 775
  case laundryDryerID = 124
  case laundryWasherID = 115
  case lightSensorID = 262
  case microwaveOvenID = 121
  case modeSelectID = 39
  case networkInfrastructureManagerID = 144
  case occupancySensorID = 263
  case onOffLightID = 256
  case onOffLightSwitchID = 259
  case onOffPlugInUnitID = 266
  case onOffSensorID = 2128
  case otaProviderID = 20
  case otaRequestorID = 18
  case ovenID = 123
  case powerSourceID = 17
  case pressureSensorID = 773
  case pumpControllerID = 772
  case pumpID = 771
  case rainSensorID = 68
  case refrigeratorID = 112
  case roboticVacuumCleanerID = 116
  case roomAirConditionerID = 114
  case rootNodeID = 22
  case secondaryNetworkInterfaceID = 25
  case smokeCOAlarmID = 118
  case solarPowerID = 23
  case speakerID = 34
  case temperatureControlledCabinetID = 113
  case temperatureSensorID = 770
  case thermostatID = 769
  case threadBorderRouterID = 145
  case videoRemoteControlID = 42
  case waterFreezeDetectorID = 65
  case waterHeaterID = 1295
  case waterLeakDetectorID = 67
  case waterValveID = 66
  case windowCoveringControllerID = 515
  case windowCoveringID = 514
}
public enum MTRDishwasherModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case heavy = 16385
  case light = 16386
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case normal = 16384
  case quick = 1
  case quiet = 2
  case vacation = 5
}
public enum MTRElectricalEnergyMeasurementMeasurementType: UInt16, Sendable {
  case activeCurrent = 2
  case activePower = 5
  case apparentCurrent = 4
  case apparentPower = 7
  case electricalEnergy = 14
  case frequency = 11
  case neutralCurrent = 13
  case powerFactor = 12
  case reactiveCurrent = 3
  case reactivePower = 6
  case rmsCurrent = 9
  case rmsPower = 10
  case rmsVoltage = 8
  case unspecified = 0
  case voltage = 1
}
public enum MTREnergyEVSEEnergyTransferStoppedReason: UInt8, Sendable {
  case evStopped
  case evseStopped
  case other
}
public enum MTREnergyEVSEModeModeTag: UInt16, Sendable {
  case V2X = 16387
  case auto = 0
  case day = 9
  case lowEnergy = 4
  case lowNoise = 3
  case manual = 16384
  case max = 7
  case min = 6
  case night = 8
  case quick = 1
  case quiet = 2
  case solarCharging = 16386
  case timeOfUse = 16385
  case vacation = 5
}
public enum MTRICDManagementClientType: UInt8, Sendable {
  case ephemeral = 1
  case permanent = 0
}
public enum MTRLaundryDryerControlsDrynessLevel: UInt8, Sendable {
  case extra = 2
  case low = 0
  case max = 3
  case normal = 1
}
public enum MTRLaundryWasherControlsNumberOfRinses: UInt8, Sendable {
  case extra = 2
  case max = 3
  case none = 0
  case normal = 1
}
public enum MTRLaundryWasherModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case delicate = 16385
  case heavy = 16386
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case normal = 16384
  case quick = 1
  case quiet = 2
  case vacation = 5
  case whites = 16387
}
public enum MTRMediaPlaybackCharacteristic: UInt8, Sendable {
  case alternate = 9
  case caption = 7
  case commentary = 11
  case describesVideo = 1
  case description = 13
  case dubbedTranslation = 12
  case easyToRead = 2
  case emergency = 16
  case enhancedAudioIntelligibility = 15
  case forcedSubtitles = 0
  case frameBased = 3
  case karaoke = 17
  case mainProgram = 4
  case metadata = 14
  case originalContent = 5
  case subtitle = 8
  case supplementary = 10
  case voiceOverTranslation = 6
}
public enum MTRMessagesFutureMessagePreference: UInt8, Sendable {
  case allowed = 0
  case banned = 4
  case disallowed = 3
  case increased = 1
  case reduced = 2
}
public enum MTRMessagesMessagePriority: UInt8, Sendable {
  case critical = 3
  case high = 2
  case low = 0
  case medium = 1
}
public enum MTRMicrowaveOvenModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case defrost = 16385
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case normal = 16384
  case quick = 1
  case quiet = 2
  case vacation = 5
}
public enum MTROvenModeModeTag: UInt16, Sendable {
  case auto = 0
  case bake = 16384
  case clean = 16388
  case convection = 16385
  case convectionBake = 16389
  case convectionRoast = 16390
  case day = 9
  case grill = 16386
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case proofing = 16392
  case quick = 1
  case quiet = 2
  case roast = 16387
  case steam = 16393
  case vacation = 5
  case warming = 16391
}
public enum MTRRefrigeratorAndTemperatureControlledCabinetModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case lowEnergy = 4
  case lowNoise = 3
  case max = 7
  case min = 6
  case night = 8
  case quick = 1
  case quiet = 2
  case rapidCool = 16384
  case rapidFreeze = 16385
  case vacation = 5
}
public enum MTRThermostatACCapacityFormat: UInt8, Sendable {
  case btUh
}
public enum MTRThermostatACCompressorType: UInt8, Sendable {
  case T1 = 1
  case T2 = 2
  case T3 = 3
  case unknown = 0
}
public enum MTRThermostatACLouverPosition: UInt8, Sendable {
  case closed = 1
  case half = 4
  case open = 2
  case quarter = 3
  case threeQuarters = 5
}
public enum MTRThermostatACRefrigerantType: UInt8, Sendable {
  case R22 = 1
  case r407c = 3
  case r410a = 2
  case unknown = 0
}
public enum MTRThermostatACType: UInt8, Sendable {
  case coolingFixed = 1
  case coolingInverter = 3
  case heatPumpFixed = 2
  case heatPumpInverter = 4
  case unknown = 0
}
public enum MTRThermostatPresetScenario: UInt8, Sendable {
  case goingToSleep = 6
  case occupied = 1
  case sleep = 3
  case unoccupied = 2
  case userDefined = 254
  case vacation = 5
  case wake = 4
}
public enum MTRThermostatSetpointChangeSource: UInt8, Sendable {
  case external = 2
  case manual = 0
  case schedule = 1
}
public enum MTRThermostatStartOfWeek: UInt8, Sendable {
  case friday = 5
  case monday = 1
  case saturday = 6
  case sunday = 0
  case thursday = 4
  case tuesday = 2
  case wednesday = 3
}
public enum MTRThermostatTemperatureSetpointHold: UInt8, Sendable {
  case setpointHoldOff
  case setpointHoldOn
}
public enum MTRTimeSynchronizationStatusCode: UInt8, Sendable {
  case timeNotAccepted = 2
}
public enum MTRTimeSynchronizationTimeZoneDatabase: UInt8, Sendable {
  case full = 0
  case none = 2
  case partial = 1
}
public enum MTRWaterHeaterModeModeTag: UInt16, Sendable {
  case auto = 0
  case day = 9
  case lowEnergy = 4
  case lowNoise = 3
  case manual = 16385
  case max = 7
  case min = 6
  case night = 8
  case off = 16384
  case quick = 1
  case quiet = 2
  case timed = 16386
  case vacation = 5
}
public let MTRArrayValueType: String = "Array"
public let MTRBooleanValueType: String = "Boolean"
public let MTRCommandPathKey: String = "commandPath"
public let MTRContextTagKey: String = "contextTag"
public let MTRDataKey: String = "data"
public let MTRDoubleValueType: String = "Double"
public let MTRErrorDomain: String = "MTRErrorDomain"
public let MTRErrorKey: String = "error"
public let MTREventNumberKey: String = "eventNumber"
public let MTREventPathKey: String = "eventPath"
public let MTREventPriorityKey: String = "eventPriority"
public let MTREventSystemUpTimeKey: String = "eventSystemUpTime"
public let MTREventTimeTypeKey: String = "eventTimeType"
public let MTREventTimestampDateKey: String = "eventTimestampDate"
public let MTRFloatValueType: String = "Float"
public let MTRInteractionErrorDomain: String = "MTRInteractionErrorDomain"
public let MTRNullValueType: String = "Null"
public let MTROctetStringValueType: String = "OctetString"
public let MTRSignedIntegerValueType: String = "SignedInteger"
public let MTRSizeThreadMasterKey: Int = 16
public let MTRSizeThreadNetworkName: Int = 16
public let MTRSizeThreadPANID: Int = 2
public let MTRSizeThreadPSKc: Int = 16
public let MTRStructureValueType: String = "Structure"
public let MTRTypeKey: String = "type"
public let MTRUTF8StringValueType: String = "UTF8String"
public let MTRUnsignedIntegerValueType: String = "UnsignedInteger"
public let MTRValueKey: String = "value"
public let MTRSizeThreadExtendedPANID: Int = 8
public let MTRSizeThreadExtendedPanId: Int = 8
public let MTRDataVersionKey: String = "dataVersion"
public let MTREventIsHistoricalKey: String = "eventIsHistorical"
public let MTRPreviousDataKey: String = "previousData"
public let MTR_ENABLE_PROVISIONAL: Int32 = 0
public let MTR_ENABLE_UNSTABLE_API: Int32 = 0
public let MTR_NO_AVAILABILITY: Int32 = 0
public func MTRDeviceControllerStorageClasses() -> Set<AnyHashable> { [] }
public func MTRSetMessageReliabilityParameters(_ a: NSNumber?, _ b: NSNumber?, _ c: NSNumber?, _ d: NSNumber?) {  }
public let MTRCommissioningSessionTransportType: String = "CommissioningSessionTransportType"
public let MTRDeviceControllerRegistrationControllerCompressedFabricIDKey: String = "MTRDeviceControllerRegistrationControllerCompressedFabricID"
public let MTRDeviceControllerRegistrationControllerContextKey: String = "MTRDeviceControllerRegistrationControllerContext"
public let MTRDeviceControllerRegistrationControllerIsRunningKey: String = "MTRDeviceControllerRegistrationControllerIsRunning"
public let MTRDeviceControllerRegistrationControllerNodeIDKey: String = "MTRDeviceControllerRegistrationControllerNodeID"
public let MTRDeviceControllerRegistrationDeviceInternalStateKey: String = "MTRDeviceControllerRegistrationDeviceInternalState"
public let MTRDeviceControllerRegistrationInterestedPathEndpointIDKey: String = "MTRDeviceControllerRegistrationInterestedPathEndpointIDKey"
public let MTRDeviceControllerRegistrationInterestedPathEventIDKey: String = "MTRDeviceControllerRegistrationInterestedPathEventIDKey"
public let MTRDeviceControllerRegistrationInterestedPathsForEventsKey: String = "MTRDeviceControllerRegistrationInterestedPathsForEventsKey"
public let MTRDeviceControllerRegistrationNodeIDKey: String = "MTRDeviceControllerRegistrationNodeID"
public let MTRDeviceControllerRegistrationNodeIDsKey: String = "MTRDeviceControllerRegistrationNodeIDs"
public let MTRUnpoweredInitialPhase: String = "UnpoweredInitialPhase"
