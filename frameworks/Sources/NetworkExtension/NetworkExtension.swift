// The names of Apple's NetworkExtension, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
import Security
import Network
import AppIntents

func _missing<T>(_ what: String = #function) -> T { fatalError("NetworkExtension: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class NEHotspotConfigurationManager: NSObject, @unchecked Sendable {
  public static let shared: NEHotspotConfigurationManager = NEHotspotConfigurationManager()
  open func apply(_ a: NEHotspotConfiguration, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func getConfiguredSSIDs(completionHandler: @escaping ([String]) -> Void) { completionHandler([]) }
  open func removeConfiguration(forHS20DomainName: String) {  }
  open func removeConfiguration(forSSID: String) {  }
  open func apply(_ a: NEHotspotConfiguration) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in apply(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func getConfiguredSSIDs() async -> [String] { await withCheckedContinuation { (done: CheckedContinuation<[String], Never>) in getConfiguredSSIDs(completionHandler: { x in done.resume(returning: x) }) } }
}
public enum NEHotspotConfigurationError: Int, Swift.Error, Sendable {
  case invalid
  case invalidSSID
  case invalidWPAPassphrase
  case invalidWEPPassphrase
  case invalidEAPSettings
  case invalidHS20Settings
  case invalidHS20DomainName
  case invalidSSIDPrefix
  case userDenied
  case `internal`
  case pending
  case systemConfiguration
  case unknown
  case joinOnceNotSupported
  case alreadyAssociated
  case applicationIsNotInForeground
  case systemDenied
  case userUnauthorized
}
open class NEHotspotConfiguration: NSObject, @unchecked Sendable {
  open var ssid: String = ""
  open var ssidPrefix: String = ""
  open var lifeTimeInDays: NSNumber = 0
  open var joinOnce: Bool = false
  open var hidden: Bool = false
  public convenience init(ssid: String) { self.init(); self.ssid = ssid }
  public convenience init(ssid: String, passphrase: String, isWEP: Bool) { self.init(); self.ssid = ssid }
  public convenience init(ssid: String, eapSettings: NEHotspotEAPSettings) { self.init(); self.ssid = ssid }
  public convenience init(hs20Settings: NEHotspotHS20Settings, eapSettings: NEHotspotEAPSettings) { self.init() }
  public convenience init(ssidPrefix: String) { self.init(); self.ssidPrefix = ssidPrefix }
  public convenience init(ssidPrefix: String, passphrase: String, isWEP: Bool) { self.init(); self.ssidPrefix = ssidPrefix }
  public convenience init(HS20Settings: NEHotspotHS20Settings, eapSettings: NEHotspotEAPSettings) { self.init() }
  public convenience init(SSID: String) { self.init() }
  public convenience init(SSID: String, eapSettings: NEHotspotEAPSettings) { self.init() }
  public convenience init(SSID: String, passphrase: String, isWEP: Bool) { self.init() }
  public convenience init(SSIDPrefix: String) { self.init() }
  public convenience init(SSIDPrefix: String, passphrase: String, isWEP: Bool) { self.init() }
}
open class NEHotspotEAPSettings: NSObject, @unchecked Sendable {
  open var isTLSClientCertificateRequired: Bool = false
  open var trustedServerNames: [String] = []
  open var supportedEAPTypes: [NSNumber] = []
  open var username: String = ""
  open var password: String = ""
  open var outerIdentity: String = ""
  open var ttlsInnerAuthenticationType: NEHotspotEAPSettings.TTLSInnerAuthenticationType = .eapttlsInnerAuthenticationPAP
  open func setIdentity(_ a: SecIdentity) -> Bool { false }
  open func setTrustedServerCertificates(_ a: [Any]) -> Bool { false }
}
extension NEHotspotEAPSettings { public enum EAPType: Int, Sendable {
  case EAPTLS
  case EAPTTLS
  case EAPPEAP
  case EAPFAST
} }
extension NEHotspotEAPSettings { public enum TTLSInnerAuthenticationType: Int, Sendable {
  case eapttlsInnerAuthenticationPAP
  case eapttlsInnerAuthenticationCHAP
  case eapttlsInnerAuthenticationMSCHAP
  case eapttlsInnerAuthenticationMSCHAPv2
  case eapttlsInnerAuthenticationEAP
} }
open class NEHotspotHS20Settings: NSObject, @unchecked Sendable {
  open var domainName: String = ""
  open var isRoamingEnabled: Bool = false
  open var mccAndMNCs: [String] = []
  open var naiRealmNames: [String] = []
  open var roamingConsortiumOIs: [String] = []
  public convenience init(domainName: String, roamingEnabled: Bool) { self.init(); self.domainName = domainName }
}
open class NEHotspotHelper: NSObject, @unchecked Sendable {
  public static func register(options: [String : NSObject]? = nil, queue: DispatchQueue, handler: @escaping NEHotspotHelperHandler) -> Bool { false }
  public static func supportedNetworkInterfaces() -> [Any]? { nil }
  public static func logoff(_ a: NEHotspotNetwork) -> Bool { false }
}
public typealias NEHotspotHelperHandler = (NEHotspotHelperCommand) -> Void
open class NEHotspotHelperCommand: NSObject, @unchecked Sendable {
  open var commandType: NEHotspotHelperCommandType = .none
  open var network: NEHotspotNetwork? = nil
  open var networkList: [NEHotspotNetwork]? = nil
  private var _interface: NWInterface?; open var interface: NWInterface { get { _interface ?? _missing() } set { _interface = newValue } }
  open func createTCPConnection(_ a: NWEndpoint) -> NWTCPConnection { NWTCPConnection() }
  open func createUDPSession(_ a: NWEndpoint) -> NWUDPSession { NWUDPSession() }
  open func createResponse(_ a: NEHotspotHelperResult) -> NEHotspotHelperResponse { NEHotspotHelperResponse() }
}
public enum NEHotspotHelperCommandType: Int, Sendable {
  case none
  case filterScanList
  case evaluate
  case authenticate
  case presentUI
  case maintain
  case logoff
}
public enum NEHotspotHelperResult: Int, Sendable {
  case success
  case failure
  case uiRequired
  case commandNotRecognized
  case authenticationRequired
  case unsupportedNetwork
  case temporaryFailure
}
open class NEHotspotHelperResponse: NSObject, @unchecked Sendable {
  open func setNetwork(_ a: NEHotspotNetwork) {  }
  open func setNetworkList(_ a: [NEHotspotNetwork]) {  }
  open func deliver() {  }
}
open class NEHotspotNetwork: NSObject, @unchecked Sendable {
  open var ssid: String = ""
  open var bssid: String = ""
  open var signalStrength: Double = 0
  open var isSecure: Bool = false
  open var didAutoJoin: Bool = false
  open var didJustJoin: Bool = false
  open var isChosenHelper: Bool = false
  open var securityType: NEHotspotNetworkSecurityType = .unknown
  open func setConfidence(_ a: NEHotspotHelperConfidence) {  }
  open func setPassword(_ a: String) {  }
  public static func fetchCurrent(completionHandler: @escaping (NEHotspotNetwork?) -> Void) { completionHandler(nil) }
  public static func fetchCurrent() async -> NEHotspotNetwork? { await withCheckedContinuation { (done: CheckedContinuation<NEHotspotNetwork?, Never>) in fetchCurrent(completionHandler: { x in done.resume(returning: x) }) } }
}
public enum NEHotspotNetworkSecurityType: Int, Sendable {
  case open
  case WEP
  case personal
  case enterprise
  case unknown
}
public enum NEHotspotHelperConfidence: Int, Sendable {
  case high
  case low
  case none
}
open class NWTCPConnection: NSObject, @unchecked Sendable {
  open var state: NWTCPConnectionState = .invalid
  open var isViable: Bool = false
  open var error: (any Error)? = nil
  open var hasBetterPath: Bool = false
  private var _endpoint: NWEndpoint?; open var endpoint: NWEndpoint { get { if let it = _endpoint { return it }; let it: NWEndpoint = NWEndpoint(); _endpoint = it; return it } set { _endpoint = newValue } }
  open var localAddress: NWEndpoint? = nil
  open var remoteAddress: NWEndpoint? = nil
  open var connectedPath: NWPath? = nil
  open var txtRecord: Data? = nil
  public convenience init(upgradeFor: NWTCPConnection) { self.init() }
  public convenience init(upgradeForConnection: NWTCPConnection) { self.init() }
  open func readMinimumLength(_ a: Int, maximumLength: Int, completionHandler: @escaping (Data?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func readLength(_ a: Int, completionHandler: @escaping (Data?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func write(_ a: Data, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func writeClose() {  }
  open func cancel() {  }
  open func readMinimumLength(_ a: Int, maximumLength: Int) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in readMinimumLength(a, maximumLength: maximumLength, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func readLength(_ a: Int) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in readLength(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func write(_ a: Data) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in write(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NWTCPConnectionState: Int, Sendable {
  case invalid
  case connecting
  case waiting
  case connected
  case disconnected
  case cancelled
}
open class NWTLSParameters: NSObject, @unchecked Sendable {
  open var tlsSessionID: Data? = nil
  open var sslCipherSuites: Set<NSNumber>? = nil
  open var minimumSSLProtocolVersion: Int = 0
  open var maximumSSLProtocolVersion: Int = 0
}
public protocol NWTCPConnectionAuthenticationDelegate: NSObjectProtocol {
  func shouldEvaluateTrust(for a: NWTCPConnection) -> Bool
  func evaluateTrust(for a: NWTCPConnection, peerCertificateChain: [Any], completionHandler: @escaping (SecTrust) -> Void)
  func shouldProvideIdentity(for a: NWTCPConnection) -> Bool
  func provideIdentity(for a: NWTCPConnection, completionHandler: @escaping (SecIdentity, [Any]) -> Void)
}
extension NWTCPConnectionAuthenticationDelegate {
  public func shouldEvaluateTrust(for a: NWTCPConnection) -> Bool { false }
  public func evaluateTrust(for a: NWTCPConnection, peerCertificateChain: [Any], completionHandler: @escaping (SecTrust) -> Void) {  }
  public func shouldProvideIdentity(for a: NWTCPConnection) -> Bool { false }
  public func provideIdentity(for a: NWTCPConnection, completionHandler: @escaping (SecIdentity, [Any]) -> Void) {  }
}
open class NWUDPSession: NSObject, @unchecked Sendable {
  open var state: NWUDPSessionState = .invalid
  open var isViable: Bool = false
  open var resolvedEndpoint: NWEndpoint? = nil
  open var maximumDatagramLength: Int = 0
  open var hasBetterPath: Bool = false
  private var _endpoint: NWEndpoint?; open var endpoint: NWEndpoint { get { if let it = _endpoint { return it }; let it: NWEndpoint = NWEndpoint(); _endpoint = it; return it } set { _endpoint = newValue } }
  open var currentPath: NWPath? = nil
  public convenience init(upgradeFor: NWUDPSession) { self.init() }
  public convenience init(upgradeForSession: NWUDPSession) { self.init() }
  open func tryNextResolvedEndpoint() {  }
  open func setReadHandler(_ a: @escaping ([Data]?, (any Error)?) -> Void, maxDatagrams: Int) { a(nil, _unavailable()) }
  open func writeDatagram(_ a: Data, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func writeMultipleDatagrams(_ a: [Data], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func cancel() {  }
  open func writeDatagram(_ a: Data) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeDatagram(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func writeMultipleDatagrams(_ a: [Data]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeMultipleDatagrams(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NWUDPSessionState: Int, Sendable {
  case invalid
  case waiting
  case preparing
  case ready
  case failed
  case cancelled
}
open class NWHostEndpoint: NWEndpoint, @unchecked Sendable {
  open var hostname: String = ""
  open var port: String = ""
  public convenience init(hostname: String, port: String) { self.init(); self.hostname = hostname; self.port = port }
}
open class NWBonjourServiceEndpoint: NWEndpoint, @unchecked Sendable {
  open var name: String = ""
  open var type: String = ""
  open var domain: String = ""
  public convenience init(name: String, type: String, domain: String) { self.init(); self.name = name; self.type = type; self.domain = domain }
}
open class NWEndpoint: NSObject, @unchecked Sendable {
}
open class NWPath: NSObject, @unchecked Sendable {
  open var status: NWPathStatus = .invalid
  open var isExpensive: Bool = false
  open var isConstrained: Bool = false
}
public enum NWPathStatus: Int, Sendable {
  case invalid
  case satisfied
  case unsatisfied
  case satisfiable
}
open class NEHotspotManager: NSObject, @unchecked Sendable {
  public static let shared: NEHotspotManager = NEHotspotManager()
  open var isEnabled: Bool = false
  open var evaluationProviderBundleIdentifier: String? = nil
  open var authenticationProviderBundleIdentifier: String? = nil
  open var safariDomains: [String] = []
  open var evaluatedSSIDs: [String] = []
  open func loadFromPreferences() async throws { throw _unavailable() }
  open func saveToPreferences() async throws { throw _unavailable() }
  open func removeFromPreferences() async throws { throw _unavailable() }
}
extension NEHotspotManager { public enum Error: Swift.Error, Sendable {
  case configurationNotLoaded
  case configurationInvalid
  case internalError
} }
public protocol NEHotspotEvaluationProvider {
  func start() async -> Bool
  func stop(reason: NEProviderStopReason) async
  func handleCommand(_ a: NEHotspotHelperCommand) async -> NEHotspotHelperResponse
  var localizedDisplayName: String { get }
}
extension NEHotspotEvaluationProvider {
  public func start() async -> Bool { false }
  public func stop(reason: NEProviderStopReason) async {  }
  public func handleCommand(_ a: NEHotspotHelperCommand) async -> NEHotspotHelperResponse { NEHotspotHelperResponse() }
  public var localizedDisplayName: String { "" }
}
public enum NEProviderStopReason: Int, Sendable {
  case none
  case userInitiated
  case providerFailed
  case noNetworkAvailable
  case unrecoverableNetworkChange
  case providerDisabled
  case authenticationCanceled
  case configurationFailed
  case idleTimeout
  case configurationDisabled
  case configurationRemoved
  case superceded
  case userLogout
  case userSwitch
  case appUpdate
  case connectionFailed
  case sleep
  case internalError
}
public protocol NEHotspotAuthenticationProvider {
  func start() async -> Bool
  func stop(reason: NEProviderStopReason) async
  func handleCommand(_ a: NEHotspotHelperCommand) async -> NEHotspotHelperResponse
}
extension NEHotspotAuthenticationProvider {
  public func start() async -> Bool { false }
  public func stop(reason: NEProviderStopReason) async {  }
  public func handleCommand(_ a: NEHotspotHelperCommand) async -> NEHotspotHelperResponse { NEHotspotHelperResponse() }
}
open class NEHotspotEvaluationProviderConfiguration: NSObject, @unchecked Sendable {
}
open class NEHotspotAuthenticationProviderConfiguration: NSObject, @unchecked Sendable {
}
open class NEVPNManager: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var protocolConfiguration: NEVPNProtocol? = nil
  open var `protocol`: NEVPNProtocol? = nil
  open var localizedDescription: String? = nil
  open var isOnDemandEnabled: Bool = false
  open var onDemandRules: [NEOnDemandRule]? = nil
  private var _connection: NEVPNConnection?; open var connection: NEVPNConnection { get { if let it = _connection { return it }; let it: NEVPNConnection = NEVPNConnection(); _connection = it; return it } set { _connection = newValue } }
  private static let _shared = NEVPNManager()
  public static func shared() -> NEVPNManager { _shared }
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(nil) }  // settings are kept while the app runs; a tunnel can not be started
  open func saveToPreferences(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(nil) }
  open func removeFromPreferences(completionHandler: (((any Error)?) -> Void)? = nil) { protocolConfiguration = nil; isEnabled = false; completionHandler?(nil) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension NEVPNError { public enum Code: Int, Sendable {
  case configurationDisabled
  case configurationInvalid
  case connectionFailed
  case configurationStale
  case configurationReadWriteFailed
  case configurationUnknown
} }
open class NEVPNProtocolIKEv2: NEVPNProtocolIPSec, @unchecked Sendable {
  private var _ikeSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters?; open var ikeSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters { get { if let it = _ikeSecurityAssociationParameters { return it }; let it: NEVPNIKEv2SecurityAssociationParameters = NEVPNIKEv2SecurityAssociationParameters(); _ikeSecurityAssociationParameters = it; return it } set { _ikeSecurityAssociationParameters = newValue } }
  private var _childSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters?; open var childSecurityAssociationParameters: NEVPNIKEv2SecurityAssociationParameters { get { if let it = _childSecurityAssociationParameters { return it }; let it: NEVPNIKEv2SecurityAssociationParameters = NEVPNIKEv2SecurityAssociationParameters(); _childSecurityAssociationParameters = it; return it } set { _childSecurityAssociationParameters = newValue } }
  open var serverCertificateIssuerCommonName: String? = nil
  open var serverCertificateCommonName: String? = nil
  open var certificateType: NEVPNIKEv2CertificateType = .RSA
  open var minimumTLSVersion: NEVPNIKEv2TLSVersion = .versionDefault
  open var maximumTLSVersion: NEVPNIKEv2TLSVersion = .versionDefault
  open var deadPeerDetectionRate: NEVPNIKEv2DeadPeerDetectionRate = .none
  open var useConfigurationAttributeInternalIPSubnet: Bool = false
  open var disableMOBIKE: Bool = false
  open var disableRedirect: Bool = false
  open var enablePFS: Bool = false
  open var enableRevocationCheck: Bool = false
  open var strictRevocationCheck: Bool = false
  open var mtu: Int = 0
  open var enableFallback: Bool = false
  open var allowPostQuantumKeyExchangeFallback: Bool = false
  open var ppkConfiguration: NEVPNIKEv2PPKConfiguration? = nil
}
open class NEVPNIKEv2SecurityAssociationParameters: NSObject, @unchecked Sendable {
  open var encryptionAlgorithm: NEVPNIKEv2EncryptionAlgorithm = .algorithmAES128
  open var integrityAlgorithm: NEVPNIKEv2IntegrityAlgorithm = .SHA256
  open var diffieHellmanGroup: NEVPNIKEv2DiffieHellmanGroup = .groupInvalid
  open var lifetimeMinutes: Int32 = 0
  open var postQuantumKeyExchangeMethods: [NEVPNIKEv2PostQuantumKeyExchangeMethod] = []
}
public enum NEVPNIKEv2EncryptionAlgorithm: Int, Sendable {
  case algorithmAES128
  case algorithmAES256
  case algorithmAES128GCM
  case algorithmAES256GCM
  case algorithmChaCha20Poly1305
}
public enum NEVPNIKEv2IntegrityAlgorithm: Int, Sendable {
  case SHA256
  case SHA384
  case SHA512
}
public enum NEVPNIKEv2DiffieHellmanGroup: Int, Sendable {
  case groupInvalid
  case group14
  case group15
  case group16
  case group17
  case group18
  case group19
  case group20
  case group21
  case group31
  case group32
}
public enum NEVPNIKEv2PostQuantumKeyExchangeMethod: Int, Sendable {
  case method36
  case method37
  case methodNone
}
public enum NEVPNIKEv2CertificateType: Int, Sendable {
  case RSA
  case ECDSA256
  case ECDSA384
  case ECDSA521
  case ed25519
  case RSAPSS
}
public enum NEVPNIKEv2TLSVersion: Int, Sendable {
  case versionDefault
  case version1_0
  case version1_1
  case version1_2
  case version1_3
}
public enum NEVPNIKEv2DeadPeerDetectionRate: Int, Sendable {
  case none
  case low
  case medium
  case high
}
open class NEVPNIKEv2PPKConfiguration: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var keychainReference: Data = Data()
  open var isMandatory: Bool = false
  public convenience init(identifier: String, keychainReference: Data) { self.init(); self.identifier = identifier; self.keychainReference = keychainReference }
}
open class NEVPNProtocolIPSec: NEVPNProtocol, @unchecked Sendable {
  open var authenticationMethod: NEVPNIKEAuthenticationMethod = .none
  open var useExtendedAuthentication: Bool = false
  open var sharedSecretReference: Data? = nil
  open var localIdentifier: String? = nil
  open var remoteIdentifier: String? = nil
}
public enum NEVPNIKEAuthenticationMethod: Int, Sendable {
  case none
  case certificate
  case sharedSecret
}
open class NEVPNProtocol: NSObject, @unchecked Sendable {
  open var serverAddress: String? = nil
  open var disconnectOnSleep: Bool = false
  open var proxySettings: NEProxySettings? = nil
  open var username: String? = nil
  open var passwordReference: Data? = nil
  open var identityReference: Data? = nil
  open var identityData: Data? = nil
  open var identityDataPassword: String? = nil
  open var includeAllNetworks: Bool = false
  open var excludeAPNs: Bool = false
  open var excludeCellularServices: Bool = false
  open var excludeLocalNetworks: Bool = false
  open var enforceRoutes: Bool = false
  open var excludeDeviceCommunication: Bool = false
  open var sliceUUID: String? = nil
}
open class NEOnDemandRuleConnect: NEOnDemandRule, @unchecked Sendable {
}
open class NEOnDemandRuleDisconnect: NEOnDemandRule, @unchecked Sendable {
}
open class NEOnDemandRuleIgnore: NEOnDemandRule, @unchecked Sendable {
}
open class NEOnDemandRuleEvaluateConnection: NEOnDemandRule, @unchecked Sendable {
  open var connectionRules: [NEEvaluateConnectionRule]? = nil
}
open class NEEvaluateConnectionRule: NSObject, @unchecked Sendable {
  open var matchDomains: [String] = []
  open var useDNSServers: [String]? = nil
  open var probeURL: URL? = nil
  open var action: NEEvaluateConnectionRuleAction = .connectIfNeeded
  public convenience init(matchDomains: [String], andAction: NEEvaluateConnectionRuleAction) { self.init(); self.matchDomains = matchDomains }
}
public enum NEEvaluateConnectionRuleAction: Int, Sendable {
  case connectIfNeeded
  case neverConnect
}
open class NEOnDemandRule: NSObject, @unchecked Sendable {
  open var dnsSearchDomainMatch: [String]? = nil
  open var dnsServerAddressMatch: [String]? = nil
  open var interfaceTypeMatch: NEOnDemandRuleInterfaceType = .`any`
  open var ssidMatch: [String]? = nil
  open var probeURL: URL? = nil
  open var action: NEOnDemandRuleAction = .connect
}
public enum NEOnDemandRuleInterfaceType: Int, Sendable {
  case `any`
  case ethernet
  case wiFi
  case cellular
}
public enum NEOnDemandRuleAction: Int, Sendable {
  case connect
  case disconnect
  case evaluateConnection
  case ignore
}
open class NEVPNConnection: NSObject, @unchecked Sendable {
  private var _manager: NEVPNManager?; open var manager: NEVPNManager { get { if let it = _manager { return it }; let it: NEVPNManager = NEVPNManager(); _manager = it; return it } set { _manager = newValue } }
  open var status: NEVPNStatus = .disconnecting
  open var connectedDate: Date? = nil
  open func startVPNTunnel() throws { throw _unavailable() }
  open func startVPNTunnel(options: [String : NSObject]? = nil) throws { throw _unavailable() }
  open func stopVPNTunnel() {  }
  open func fetchLastDisconnectError(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func fetchLastDisconnectError() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in fetchLastDisconnectError(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NEVPNStatus: Int, Sendable {
  case disconnecting
  case reasserting
  case connected
  case connecting
  case disconnected
  case invalid
}
public enum NEVPNConnectionError: Int, Swift.Error, Sendable {
  case overslept
  case noNetworkAvailable
  case unrecoverableNetworkChange
  case configurationFailed
  case authenticationFailed
  case configurationNotFound
  case negotiationFailed
  case serverAddressResolutionFailed
  case serverNotResponding
  case serverDead
  case serverDisconnected
  case pluginFailed
  case pluginDisabled
  case clientCertificateInvalid
  case clientCertificateNotYetValid
  case clientCertificateExpired
  case serverCertificateInvalid
  case serverCertificateNotYetValid
  case serverCertificateExpired
}
open class NEPacketTunnelProvider: NETunnelProvider, @unchecked Sendable {
  private var _packetFlow: NEPacketTunnelFlow?; open var packetFlow: NEPacketTunnelFlow { get { if let it = _packetFlow { return it }; let it: NEPacketTunnelFlow = NEPacketTunnelFlow(); _packetFlow = it; return it } set { _packetFlow = newValue } }
  open var virtualInterface: NWInterface? = nil
  open func startTunnel(options: [String : NSObject]? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stopTunnel(with: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
  open func cancelTunnelWithError(_ a: (any Error)?) {  }
  open func createTCPConnectionThroughTunnel(to: NWEndpoint, enableTLS: Bool, tlsParameters: NWTLSParameters? = nil, delegate: Any? = nil) -> NWTCPConnection { NWTCPConnection() }
  open func createUDPSessionThroughTunnel(to: NWEndpoint, from: NWHostEndpoint? = nil) -> NWUDPSession { NWUDPSession() }
  open func startTunnel(options: [String : NSObject]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startTunnel(options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopTunnel(with: NEProviderStopReason) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in stopTunnel(with: with, completionHandler: { done.resume(returning: ()) }) } }
}
open class NETunnelProvider: NEProvider, @unchecked Sendable {
  private var _protocolConfiguration: NEVPNProtocol?; open var protocolConfiguration: NEVPNProtocol { get { if let it = _protocolConfiguration { return it }; let it: NEVPNProtocol = NEVPNProtocol(); _protocolConfiguration = it; return it } set { _protocolConfiguration = newValue } }
  open var routingMethod: NETunnelProviderRoutingMethod = .destinationIP
  open var appRules: [NEAppRule]? = nil
  open var reasserting: Bool = false
  open func setTunnelNetworkSettings(_ a: NETunnelNetworkSettings?, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func handleAppMessage(_ a: Data, completionHandler: ((Data?) -> Void)? = nil) { completionHandler?(nil) }
  open func setTunnelNetworkSettings(_ a: NETunnelNetworkSettings?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setTunnelNetworkSettings(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func handleAppMessage(_ a: Data) async -> Data? { await withCheckedContinuation { (done: CheckedContinuation<Data?, Never>) in handleAppMessage(a, completionHandler: { x in done.resume(returning: x) }) } }
}
extension NETunnelProviderError { public enum Code: Int, Sendable {
  case networkSettingsInvalid
  case networkSettingsCanceled
  case networkSettingsFailed
} }
open class NEProvider: NSObject, @unchecked Sendable {
  open var defaultPath: NWPath? = nil
  open func sleep(completionHandler: @escaping () -> Void) { completionHandler() }
  open func wake() {  }
  open func createTCPConnection(to: NWEndpoint, enableTLS: Bool, tlsParameters: NWTLSParameters? = nil, delegate: Any? = nil) -> NWTCPConnection { NWTCPConnection() }
  open func createUDPSession(to: NWEndpoint, from: NWHostEndpoint? = nil) -> NWUDPSession { NWUDPSession() }
  public static func startSystemExtensionMode() {  }
  open func displayMessage(_ a: String, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  open func sleep() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in sleep(completionHandler: { done.resume(returning: ()) }) } }
  @discardableResult open func displayMessage(_ a: String) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in displayMessage(a, completionHandler: { x in done.resume(returning: x) }) } }
}
open class NEPacketTunnelNetworkSettings: NETunnelNetworkSettings, @unchecked Sendable {
  open var ipv4Settings: NEIPv4Settings? = nil
  open var ipv6Settings: NEIPv6Settings? = nil
  open var tunnelOverheadBytes: NSNumber? = nil
  open var mtu: NSNumber? = nil
}
open class NEIPv4Settings: NSObject, @unchecked Sendable {
  open var addresses: [String] = []
  open var subnetMasks: [String] = []
  open var router: String? = nil
  open var includedRoutes: [NEIPv4Route]? = nil
  open var excludedRoutes: [NEIPv4Route]? = nil
  public convenience init(addresses: [String], subnetMasks: [String]) { self.init(); self.addresses = addresses; self.subnetMasks = subnetMasks }
}
open class NEIPv4Route: NSObject, @unchecked Sendable {
  open var destinationAddress: String = ""
  open var destinationSubnetMask: String = ""
  open var gatewayAddress: String? = nil
  public convenience init(destinationAddress: String, subnetMask: String) { self.init(); self.destinationAddress = destinationAddress }
  public static func `default`() -> NEIPv4Route { NEIPv4Route() }
}
open class NEIPv6Settings: NSObject, @unchecked Sendable {
  open var addresses: [String] = []
  open var networkPrefixLengths: [NSNumber] = []
  open var includedRoutes: [NEIPv6Route]? = nil
  open var excludedRoutes: [NEIPv6Route]? = nil
  public convenience init(addresses: [String], networkPrefixLengths: [NSNumber]) { self.init(); self.addresses = addresses; self.networkPrefixLengths = networkPrefixLengths }
}
open class NEIPv6Route: NSObject, @unchecked Sendable {
  open var destinationAddress: String = ""
  open var destinationNetworkPrefixLength: NSNumber = 0
  open var gatewayAddress: String? = nil
  public convenience init(destinationAddress: String, networkPrefixLength: NSNumber) { self.init(); self.destinationAddress = destinationAddress }
  public static func `default`() -> NEIPv6Route { NEIPv6Route() }
}
open class NETunnelNetworkSettings: NSObject, @unchecked Sendable {
  open var tunnelRemoteAddress: String = ""
  open var dnsSettings: NEDNSSettings? = nil
  open var proxySettings: NEProxySettings? = nil
  public convenience init(tunnelRemoteAddress: String) { self.init(); self.tunnelRemoteAddress = tunnelRemoteAddress }
}
open class NEDNSSettings: NSObject, @unchecked Sendable {
  open var servers: [String] = []
  open var searchDomains: [String]? = nil
  open var domainName: String? = nil
  open var matchDomains: [String]? = nil
  open var matchDomainsNoSearch: Bool = false
  open var dnsProtocol: NEDNSProtocol = .cleartext
  open var allowFailover: Bool = false
  public convenience init(servers: [String]) { self.init(); self.servers = servers }
}
public enum NEDNSProtocol: Int, Sendable {
  case cleartext
  case TLS
  case HTTPS
}
open class NEProxySettings: NSObject, @unchecked Sendable {
  open var autoProxyConfigurationEnabled: Bool = false
  open var proxyAutoConfigurationURL: URL? = nil
  open var proxyAutoConfigurationJavaScript: String? = nil
  open var httpEnabled: Bool = false
  open var httpServer: NEProxyServer? = nil
  open var httpsEnabled: Bool = false
  open var httpsServer: NEProxyServer? = nil
  open var excludeSimpleHostnames: Bool = false
  open var exceptionList: [String]? = nil
  open var matchDomains: [String]? = nil
}
open class NEProxyServer: NSObject, @unchecked Sendable {
  open var address: String = ""
  open var port: Int = 0
  open var authenticationRequired: Bool = false
  open var username: String? = nil
  open var password: String? = nil
  public convenience init(address: String, port: Int) { self.init(); self.address = address; self.port = port }
}
open class NEEthernetTunnelProvider: NEPacketTunnelProvider, @unchecked Sendable {
}
open class NEEthernetTunnelNetworkSettings: NEPacketTunnelNetworkSettings, @unchecked Sendable {
  open var ethernetAddress: String = ""
  public convenience init(tunnelRemoteAddress: String, ethernetAddress: String, mtu: Int) { self.init(); self.ethernetAddress = ethernetAddress }
}
open class NEPacketTunnelFlow: NSObject, @unchecked Sendable {
  open func readPacketObjects(completionHandler: @escaping ([NEPacket]) -> Void) { completionHandler([]) }
  open func writePacketObjects(_ a: [NEPacket]) -> Bool { false }
  open func readPackets(completionHandler: @escaping ([Data], [NSNumber]) -> Void) { completionHandler([], []) }
  open func writePackets(_ a: [Data], withProtocols: [NSNumber]) -> Bool { false }
  open func readPacketObjects() async -> [NEPacket] { await withCheckedContinuation { (done: CheckedContinuation<[NEPacket], Never>) in readPacketObjects(completionHandler: { x in done.resume(returning: x) }) } }
  open func readPackets() async -> ([Data], [NSNumber]) { await withCheckedContinuation { (done: CheckedContinuation<([Data], [NSNumber]), Never>) in readPackets(completionHandler: { x, y in done.resume(returning: (x, y)) }) } }
}
open class NEPacket: NSObject, @unchecked Sendable {
  open var data: Data = Data()
  open var metadata: NEFlowMetaData? = nil
  private var _protocolFamily: sa_family_t?; open var protocolFamily: sa_family_t { get { _protocolFamily ?? _missing() } set { _protocolFamily = newValue } }
  open var direction: NETrafficDirection = .inbound
  public convenience init(data: Data, protocolFamily: sa_family_t) { self.init(); self.data = data; self.protocolFamily = protocolFamily }
}
public enum NETrafficDirection: Int, Sendable {
  case inbound
  case outbound
  case `any`
}
open class NETunnelProviderManager: NEVPNManager, @unchecked Sendable {
  open var routingMethod: NETunnelProviderRoutingMethod = .destinationIP
  open var appRules: [NEAppRule] = []
  open var excludedDomains: [String] = []
  open var associatedDomains: [String] = []
  open var calendarDomains: [String] = []
  open var contactsDomains: [String] = []
  open var mailDomains: [String] = []
  open var safariDomains: [String] = []
  public static func loadAllFromPreferences(completionHandler: @escaping ([NETunnelProviderManager]?, (any Error)?) -> Void) { completionHandler([], nil) }
  open func copyAppRules() -> [NEAppRule]? { nil }
  public static func forPerAppVPN() -> Self { _missing("forPerAppVPN") }
  public static func loadAllFromPreferences() async throws -> [NETunnelProviderManager] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NETunnelProviderManager], any Error>) in loadAllFromPreferences(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public enum NETunnelProviderRoutingMethod: Int, Sendable {
  case destinationIP
  case sourceApplication
  case networkRule
}
open class NETunnelProviderProtocol: NEVPNProtocol, @unchecked Sendable {
  open var providerConfiguration: [String : Any]? = nil
  open var providerBundleIdentifier: String? = nil
}
open class NEAppRule: NSObject, @unchecked Sendable {
  open var matchSigningIdentifier: String = ""
  open var matchDesignatedRequirement: String = ""
  open var matchPath: String? = nil
  open var matchDomains: [Any]? = nil
  open var matchTools: [NEAppRule]? = nil
  public convenience init(signingIdentifier: String) { self.init() }
  public convenience init(signingIdentifier: String, designatedRequirement: String) { self.init() }
}
open class NETunnelProviderSession: NEVPNConnection, @unchecked Sendable {
  open func startTunnel(options: [String : Any]? = nil) throws { throw _unavailable() }
  open func stopTunnel() {  }
  open func sendProviderMessage(_ a: Data, responseHandler: ((Data?) -> Void)? = nil) throws { throw _unavailable() }
}
open class NEAppProxyProvider: NETunnelProvider, @unchecked Sendable {
  open func startProxy(options: [String : Any]? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stopProxy(with: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
  open func cancelProxyWithError(_ a: (any Error)?) {  }
  open func handleNewFlow(_ a: NEAppProxyFlow) -> Bool { false }
  open func handleNewUDPFlow(_ a: NEAppProxyUDPFlow, initialRemoteEndpoint: NWEndpoint) -> Bool { false }
  open func startProxy(options: [String : Any]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startProxy(options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopProxy(with: NEProviderStopReason) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in stopProxy(with: with, completionHandler: { done.resume(returning: ()) }) } }
}
open class NEAppProxyTCPFlow: NEAppProxyFlow, @unchecked Sendable {
  private var _remoteEndpoint: NWEndpoint?; open var remoteEndpoint: NWEndpoint { get { if let it = _remoteEndpoint { return it }; let it: NWEndpoint = NWEndpoint(); _remoteEndpoint = it; return it } set { _remoteEndpoint = newValue } }
  private var _remoteFlowEndpoint: NWEndpoint?; open var remoteFlowEndpoint: NWEndpoint { get { if let it = _remoteFlowEndpoint { return it }; let it: NWEndpoint = NWEndpoint(); _remoteFlowEndpoint = it; return it } set { _remoteFlowEndpoint = newValue } }
  open func write(_ a: Data, withCompletionHandler: @escaping ((any Error)?) -> Void) { withCompletionHandler(_unavailable()) }
  open func readData(completionHandler: @escaping (Data?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func write(_ a: Data) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in write(a, withCompletionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func readData() async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in readData(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class NEAppProxyUDPFlow: NEAppProxyFlow, @unchecked Sendable {
  open var localEndpoint: NWEndpoint? = nil
  open var localFlowEndpoint: NWEndpoint? = nil
  open func readDatagrams(completionHandler: @escaping ([Data]?, [NWEndpoint]?, (any Error)?) -> Void) { completionHandler(nil, nil, _unavailable()) }
  open func writeDatagrams(_ a: [Data], sentBy: [NWEndpoint], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func readDatagrams() async -> ([(Data, NWEndpoint)]?, (any Error)?) { _missing("readDatagrams") }
  open func readDatagrams(completionHandler: @escaping ([(Data, NWEndpoint)]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func writeDatagrams(_ a: [(Data, NWEndpoint)]) async throws { throw _unavailable() }
  open func writeDatagrams(_ a: [(Data, NWEndpoint)], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func writeDatagrams(_ a: [Data], sentBy: [NWEndpoint]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeDatagrams(a, sentBy: sentBy, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class NEAppProxyFlow: NSObject, @unchecked Sendable {
  private var _metaData: NEFlowMetaData?; open var metaData: NEFlowMetaData { get { if let it = _metaData { return it }; let it: NEFlowMetaData = NEFlowMetaData(); _metaData = it; return it } set { _metaData = newValue } }
  open var isBound: Bool = false
  open var remoteHostname: String? = nil
  open var interface: NWInterface? = nil
  open func open(withLocalEndpoint: NWHostEndpoint? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func closeReadWithError(_ a: (any Error)?) {  }
  open func closeWriteWithError(_ a: (any Error)?) {  }
  open func open(withLocalFlowEndpoint: NWEndpoint? = nil) async throws { throw _unavailable() }
  open func open(withLocalFlowEndpoint: NWEndpoint? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func setMetadata(on: NWParameters) {  }
  open func open(withLocalEndpoint: NWHostEndpoint? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in open(withLocalEndpoint: withLocalEndpoint, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public struct NEAppProxyFlowError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NEAppProxyFlowErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var notConnected: NEAppProxyFlowError.Code { .notConnected }
  public static var peerReset: NEAppProxyFlowError.Code { .peerReset }
  public static var hostUnreachable: NEAppProxyFlowError.Code { .hostUnreachable }
  public static var invalidArgument: NEAppProxyFlowError.Code { .invalidArgument }
  public static var aborted: NEAppProxyFlowError.Code { .aborted }
  public static var refused: NEAppProxyFlowError.Code { .refused }
  public static var timedOut: NEAppProxyFlowError.Code { .timedOut }
  public static var `internal`: NEAppProxyFlowError.Code { .`internal` }
  public static var datagramTooLarge: NEAppProxyFlowError.Code { .datagramTooLarge }
  public static var readAlreadyPending: NEAppProxyFlowError.Code { .readAlreadyPending }
}
extension NEAppProxyFlowError { public enum Code: Int, Sendable {
  case notConnected
  case peerReset
  case hostUnreachable
  case invalidArgument
  case aborted
  case refused
  case timedOut
  case `internal`
  case datagramTooLarge
  case readAlreadyPending
} }
open class NEFlowMetaData: NSObject, @unchecked Sendable {
  open var sourceAppUniqueIdentifier: Data = Data()
  open var sourceAppSigningIdentifier: String = ""
  open var sourceAppAuditToken: Data? = nil
  open var filterFlowIdentifier: UUID? = nil
}
open class NEAppProxyProviderManager: NETunnelProviderManager, @unchecked Sendable {
  public static func loadAllFromPreferences(completionHandler: @escaping ([NEAppProxyProviderManager]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadAllFromPreferences() async throws -> [NEAppProxyProviderManager] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NEAppProxyProviderManager], any Error>) in loadAllFromPreferences(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class NETransparentProxyManager: NEVPNManager, @unchecked Sendable {
  public static func loadAllFromPreferences(completionHandler: @escaping ([NETransparentProxyManager]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadAllFromPreferences() async throws -> [NETransparentProxyManager] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NETransparentProxyManager], any Error>) in loadAllFromPreferences(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class NETransparentProxyProvider: NEAppProxyProvider, @unchecked Sendable {
}
open class NETransparentProxyNetworkSettings: NETunnelNetworkSettings, @unchecked Sendable {
  open var includedNetworkRules: [NENetworkRule]? = nil
  open var excludedNetworkRules: [NENetworkRule]? = nil
}
open class NENetworkRule: NSObject, @unchecked Sendable {
  open var matchRemoteEndpoint: NWHostEndpoint? = nil
  open var matchRemotePrefix: Int = 0
  open var matchLocalNetwork: NWHostEndpoint? = nil
  open var matchLocalPrefix: Int = 0
  open var matchDirection: NETrafficDirection = .inbound
  open var matchLocalNetworkEndpoint: NWEndpoint? = nil
  open var matchRemoteHostOrNetworkEndpoint: NWEndpoint? = nil
}
open class NERelayManager: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var relays: [NERelay]? = nil
  open var matchDomains: [String]? = nil
  open var excludedDomains: [String]? = nil
  open var localizedDescription: String? = nil
  open var onDemandRules: [NEOnDemandRule]? = nil
  open var excludedFQDNs: [String]? = nil
  open var isDNSFailoverAllowed: Bool = false
  open var isUIToggleEnabled: Bool = false
  open var matchFQDNs: [String]? = nil
  private static let _shared = NERelayManager()
  public static func shared() -> NERelayManager { _shared }
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func saveToPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func loadAllManagersFromPreferences(completionHandler: @escaping ([NERelayManager], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  open func getLastClientErrors(_ a: TimeInterval, completionHandler: @escaping ([any Error]?) -> Void) { completionHandler(nil) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func loadAllManagersFromPreferences() async throws -> [NERelayManager] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NERelayManager], any Error>) in loadAllManagersFromPreferences(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func getLastClientErrors(_ a: TimeInterval) async -> [any Error]? { await withCheckedContinuation { (done: CheckedContinuation<[any Error]?, Never>) in getLastClientErrors(a, completionHandler: { x in done.resume(returning: x) }) } }
}
public enum NERelayManagerError: Int, Swift.Error, Sendable {
  case configurationInvalid
  case configurationDisabled
  case configurationStale
  case configurationCannotBeRemoved
}
open class NERelay: NSObject, @unchecked Sendable {
  open var http3RelayURL: URL? = nil
  open var http2RelayURL: URL? = nil
  open var dnsOverHTTPSURL: URL? = nil
  open var rawPublicKeys: [Data]? = nil
  open var additionalHTTPHeaderFields: [String : String] = [:]
  open var identityData: Data? = nil
  open var identityDataPassword: String? = nil
  open var syntheticDNSAnswerIPv4Prefix: String? = nil
  open var syntheticDNSAnswerIPv6Prefix: String? = nil
}
open class NEFilterDataProvider: NEFilterProvider, @unchecked Sendable {
  open func handleNewFlow(_ a: NEFilterFlow) -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  open func handleInboundData(from: NEFilterFlow, readBytesStartOffset: Int, readBytes: Data) -> NEFilterDataVerdict { NEFilterDataVerdict() }
  open func handleOutboundData(from: NEFilterFlow, readBytesStartOffset: Int, readBytes: Data) -> NEFilterDataVerdict { NEFilterDataVerdict() }
  open func handleInboundDataComplete(for a: NEFilterFlow) -> NEFilterDataVerdict { NEFilterDataVerdict() }
  open func handleOutboundDataComplete(for a: NEFilterFlow) -> NEFilterDataVerdict { NEFilterDataVerdict() }
  open func handleRemediation(for a: NEFilterFlow) -> NEFilterRemediationVerdict { NEFilterRemediationVerdict() }
  open func handleRulesChanged() {  }
  open func apply(_ a: NEFilterSettings?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func resumeFlow(_ a: NEFilterFlow, with: NEFilterVerdict) {  }
  open func update(_ a: NEFilterSocketFlow, using: NEFilterDataVerdict, for c: NETrafficDirection) {  }
  open func apply(_ a: NEFilterSettings?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in apply(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NEFilterDataAttribute: Int, Sendable {
  case hasIPHeader
}
open class NEFilterSettings: NSObject, @unchecked Sendable {
  open var rules: [NEFilterRule] = []
  open var defaultAction: NEFilterAction = .invalid
  public convenience init(rules: [NEFilterRule], defaultAction: NEFilterAction) { self.init(); self.rules = rules; self.defaultAction = defaultAction }
}
open class NEFilterRule: NSObject, @unchecked Sendable {
  private var _networkRule: NENetworkRule?; open var networkRule: NENetworkRule { get { if let it = _networkRule { return it }; let it: NENetworkRule = NENetworkRule(); _networkRule = it; return it } set { _networkRule = newValue } }
  open var action: NEFilterAction = .invalid
  public convenience init(networkRule: NENetworkRule, action: NEFilterAction) { self.init(); self.networkRule = networkRule; self.action = action }
}
open class NEFilterControlProvider: NEFilterProvider, @unchecked Sendable {
  open var remediationMap: [String : [String : NSObject]]? = nil
  open var urlAppendStringMap: [String : String]? = nil
  open func handleNewFlow(_ a: NEFilterFlow, completionHandler: @escaping (NEFilterControlVerdict) -> Void) {  }
  open func notifyRulesChanged() {  }
  open func handleRemediation(for a: NEFilterFlow, completionHandler: @escaping (NEFilterControlVerdict) -> Void) {  }
  open func handleNewFlow(_ a: NEFilterFlow) async -> NEFilterControlVerdict { await withCheckedContinuation { (done: CheckedContinuation<NEFilterControlVerdict, Never>) in handleNewFlow(a, completionHandler: { x in done.resume(returning: x) }) } }
  open func handleRemediation(for a: NEFilterFlow) async -> NEFilterControlVerdict { await withCheckedContinuation { (done: CheckedContinuation<NEFilterControlVerdict, Never>) in handleRemediation(for: a, completionHandler: { x in done.resume(returning: x) }) } }
}
open class NEFilterPacketProvider: NEFilterProvider, @unchecked Sendable {
  open var handler: ((NEFilterPacketContext, NWInterface, NETrafficDirection, UnsafeRawBufferPointer) -> NEFilterPacketProvider.Verdict)? = nil
  open func delayCurrentPacket(_ a: NEFilterPacketContext) -> NEPacket { NEPacket() }
  open func allow(_ a: NEPacket) {  }
}
open class NEFilterPacketContext: NSObject, @unchecked Sendable {
}
extension NEFilterPacketProvider { public enum Verdict: Int, Sendable {
  case allow
  case drop
  case delay
} }
open class NEFilterProvider: NEProvider, @unchecked Sendable {
  private var _filterConfiguration: NEFilterProviderConfiguration?; open var filterConfiguration: NEFilterProviderConfiguration { get { if let it = _filterConfiguration { return it }; let it: NEFilterProviderConfiguration = NEFilterProviderConfiguration(); _filterConfiguration = it; return it } set { _filterConfiguration = newValue } }
  open func startFilter(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stopFilter(with: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
  open func handle(_ a: NEFilterReport) {  }
  open func startFilter() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startFilter(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopFilter(with: NEProviderStopReason) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in stopFilter(with: with, completionHandler: { done.resume(returning: ()) }) } }
}
public enum NEFilterManagerError: Int, Swift.Error, Sendable {
  case configurationInvalid
  case configurationDisabled
  case configurationStale
  case configurationCannotBeRemoved
  case configurationPermissionDenied
  case configurationInternalError
}
open class NEFilterFlow: NSObject, @unchecked Sendable {
  open var url: URL? = nil
  open var identifier: UUID = UUID()
  open var direction: NETrafficDirection = .inbound
  open var sourceAppUniqueIdentifier: Data? = nil
  open var sourceAppIdentifier: String? = nil
  open var sourceAppVersion: String? = nil
  open var sourceAppAuditToken: Data? = nil
  open var sourceProcessAuditToken: Data? = nil
}
open class NEFilterBrowserFlow: NEFilterFlow, @unchecked Sendable {
  open var parentURL: URL? = nil
  open var request: URLRequest? = nil
  open var response: URLResponse? = nil
}
open class NEFilterSocketFlow: NEFilterFlow, @unchecked Sendable {
  open var remoteEndpoint: NWEndpoint? = nil
  open var remoteHostname: String? = nil
  open var localEndpoint: NWEndpoint? = nil
  open var socketFamily: Int32 = 0
  open var socketType: Int32 = 0
  open var socketProtocol: Int32 = 0
  open var localFlowEndpoint: NWEndpoint? = nil
  open var remoteFlowEndpoint: NWEndpoint? = nil
}
open class NEFilterNewFlowVerdict: NEFilterVerdict, @unchecked Sendable {
  open var statisticsReportFrequency: NEFilterReport.Frequency = .none
  public static func allow() -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func drop() -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func pause() -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func filterDataVerdict(withFilterInbound: Bool, peekInboundBytes: Int, filterOutbound: Bool, peekOutboundBytes: Int) -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func remediateVerdict(withRemediationURLMapKey: String, remediationButtonTextMapKey: String) -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func needRules() -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
  public static func urlAppendStringVerdict(withMapKey: String) -> NEFilterNewFlowVerdict { NEFilterNewFlowVerdict() }
}
extension NEFilterReport { public enum Frequency: Int, Sendable {
  case none
  case low
  case medium
  case high
} }
open class NEFilterDataVerdict: NEFilterVerdict, @unchecked Sendable {
  open var statisticsReportFrequency: NEFilterReport.Frequency = .none
  public convenience init(passBytes: Int, peekBytes: Int) { self.init() }
  public static func allow() -> NEFilterDataVerdict { NEFilterDataVerdict() }
  public static func drop() -> NEFilterDataVerdict { NEFilterDataVerdict() }
  public static func pause() -> NEFilterDataVerdict { NEFilterDataVerdict() }
  public static func remediateVerdict(withRemediationURLMapKey: String? = nil, remediationButtonTextMapKey: String? = nil) -> NEFilterDataVerdict { NEFilterDataVerdict() }
  public static func needRules() -> NEFilterDataVerdict { NEFilterDataVerdict() }
}
open class NEFilterControlVerdict: NEFilterNewFlowVerdict, @unchecked Sendable {
  public static func allow(withUpdateRules: Bool) -> NEFilterControlVerdict { NEFilterControlVerdict() }
  public static func drop(withUpdateRules: Bool) -> NEFilterControlVerdict { NEFilterControlVerdict() }
  public static func updateRules() -> NEFilterControlVerdict { NEFilterControlVerdict() }
}
open class NEFilterRemediationVerdict: NEFilterVerdict, @unchecked Sendable {
  public static func allow() -> NEFilterRemediationVerdict { NEFilterRemediationVerdict() }
  public static func drop() -> NEFilterRemediationVerdict { NEFilterRemediationVerdict() }
  public static func needRules() -> NEFilterRemediationVerdict { NEFilterRemediationVerdict() }
}
open class NEFilterVerdict: NSObject, @unchecked Sendable {
  open var shouldReport: Bool = false
}
open class NEFilterReport: NSObject, @unchecked Sendable {
  open var flow: NEFilterFlow? = nil
  open var action: NEFilterAction = .invalid
  open var event: NEFilterReport.Event = .newFlow
  open var bytesInboundCount: Int = 0
  open var bytesOutboundCount: Int = 0
}
public enum NEFilterAction: Int, Sendable {
  case invalid
  case allow
  case drop
  case remediate
  case filterData
}
extension NEFilterReport { public enum Event: Int, Sendable {
  case newFlow
  case dataDecision
  case flowClosed
  case statistics
} }
open class NEFilterManager: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var providerConfiguration: NEFilterProviderConfiguration? = nil
  open var localizedDescription: String? = nil
  open var grade: NEFilterManager.Grade = .firewall
  open var disableEncryptedDNSSettings: Bool = false
  private static let _shared = NEFilterManager()
  public static func shared() -> NEFilterManager { _shared }
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func saveToPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension NEFilterManager { public enum Grade: Int, Sendable {
  case firewall
  case inspector
} }
open class NEFilterProviderConfiguration: NSObject, @unchecked Sendable {
  open var filterBrowsers: Bool = false
  open var filterSockets: Bool = false
  open var filterPackets: Bool = false
  open var vendorConfiguration: [String : Any]? = nil
  open var serverAddress: String? = nil
  open var username: String? = nil
  open var organization: String? = nil
  open var passwordReference: Data? = nil
  open var identityReference: Data? = nil
  open var filterDataProviderBundleIdentifier: String? = nil
  open var filterPacketProviderBundleIdentifier: String? = nil
}
open class NEURLFilterManager: NSObject, @unchecked Sendable {
  public static let shared: NEURLFilterManager = NEURLFilterManager()
  open var pirAuthenticationToken: String? = nil
  open var pirServerURL: URL? = nil
  open var pirPrivacyPassIssuerURL: URL? = nil
  private var _urlParsingConfiguration: NEURLFilterManager.ParsingConfiguration?; open var urlParsingConfiguration: NEURLFilterManager.ParsingConfiguration { get { if let it = _urlParsingConfiguration { return it }; let it: NEURLFilterManager.ParsingConfiguration = NEURLFilterManager.ParsingConfiguration(); _urlParsingConfiguration = it; return it } set { _urlParsingConfiguration = newValue } }
  open var urlParsingRegularExpression: String? = nil
  open var status: NEURLFilterManager.Status = .invalid
  open var isEnabled: Bool = false
  open var shouldFailClosed: Bool = false
  open var prefilterFetchInterval: TimeInterval = 0
  open var reportEndpoint: String? = nil
  open var reportFormat: NEURLFilterManager.ReportFormat = .json
  open var reportInterval: TimeInterval = 0
  open var appBundleIdentifier: String? = nil
  open var controlProviderBundleIdentifier: String? = nil
  open var lastDisconnectError: NEURLFilterManager.Error? = nil
  open var localizedDescription: LocalizedStringResource? = nil
  open func refreshPIRParameters() async throws { throw _unavailable() }
  open func resetPIRCache() async throws { throw _unavailable() }
  open func setConfiguration(pirServerURL: URL, pirPrivacyPassIssuerURL: URL? = nil, pirAuthenticationToken: String, controlProviderBundleIdentifier: String) throws { throw _unavailable() }
  open func loadFromPreferences() async throws { throw _unavailable() }
  open func saveToPreferences() async throws { throw _unavailable() }
  open func removeFromPreferences() async throws { throw _unavailable() }
  open func handleConfigChange() -> any AsyncSequence<Bool, Never> { _missing("handleConfigChange") }
  open func setURLParsingRegularExpression(_ a: String?) throws { throw _unavailable() }
  open func handleStatusChange() -> any AsyncSequence<NEURLFilterManager.Status, Never> { _missing("handleStatusChange") }
}
extension NEURLFilterManager { public struct ParsingConfiguration: @unchecked Sendable {
  public var excludeScheme: Bool = false
  private var _domain: NEURLFilterManager.ParsingConfiguration.DomainOptions?; public var domain: NEURLFilterManager.ParsingConfiguration.DomainOptions { get { _domain ?? NEURLFilterManager.ParsingConfiguration.DomainOptions() } set { _domain = newValue } }
  private var _path: NEURLFilterManager.ParsingConfiguration.PathOptions?; public var path: NEURLFilterManager.ParsingConfiguration.PathOptions { get { _path ?? NEURLFilterManager.ParsingConfiguration.PathOptions() } set { _path = newValue } }
  private var _query: NEURLFilterManager.ParsingConfiguration.QueryOptions?; public var query: NEURLFilterManager.ParsingConfiguration.QueryOptions { get { _query ?? NEURLFilterManager.ParsingConfiguration.QueryOptions() } set { _query = newValue } }
  public var excludeFragment: Bool = false
  public var excludeIntermediates: Bool = false
  public var caseSensitive: Bool = false
  public init(excludeScheme: Bool, domain: NEURLFilterManager.ParsingConfiguration.DomainOptions, path: NEURLFilterManager.ParsingConfiguration.PathOptions, query: NEURLFilterManager.ParsingConfiguration.QueryOptions, excludeFragment: Bool, excludeIntermediates: Bool, caseSensitive: Bool) { self.excludeScheme = excludeScheme; self.domain = domain; self.path = path; self.query = query; self.excludeFragment = excludeFragment; self.excludeIntermediates = excludeIntermediates; self.caseSensitive = caseSensitive }
  init() {}
} }
extension NEURLFilterManager.ParsingConfiguration { public struct DomainOptions: @unchecked Sendable {
  public var excluded: Bool = false
  public var stripWWW: Bool = false
  public var levels: UInt = 0
  public var enumerateHierarchy: Bool = false
  public init(excluded: Bool, stripWWW: Bool, levels: UInt, enumerateHierarchy: Bool) { self.excluded = excluded; self.stripWWW = stripWWW; self.levels = levels; self.enumerateHierarchy = enumerateHierarchy }
  init() {}
} }
extension NEURLFilterManager.ParsingConfiguration { public struct PathOptions: @unchecked Sendable {
  public var excluded: Bool = false
  public var segments: UInt = 0
  public var enumerateHierarchy: Bool = false
  public init(excluded: Bool, segments: UInt, enumerateHierarchy: Bool) { self.excluded = excluded; self.segments = segments; self.enumerateHierarchy = enumerateHierarchy }
  init() {}
} }
extension NEURLFilterManager.ParsingConfiguration { public struct QueryOptions: @unchecked Sendable {
  public var excluded: Bool = false
  public var parameters: [String]? = nil
  public init(excluded: Bool, parameters: [String]? = nil) { self.excluded = excluded; self.parameters = parameters }
  init() {}
} }
extension NEURLFilterManager { public enum Status: Sendable {
  case invalid
  case stopped
  case starting
  case running
  case stopping
} }
extension NEURLFilterManager { public enum ReportFormat: Sendable {
  case json
  case protobuf
} }
extension NEURLFilterManager { public enum Error: Swift.Error, Sendable {
  case configurationUnchanged
  case configurationInvalid
  case configurationDisabled
  case configurationStale
  case configurationCannotBeRemoved
  case configurationPermissionDenied
  case configurationInternalError
  case configurationNotLoaded
  case serverSetupIncomplete
  case extensionCancelled
  case extensionNotFound
  case extensionFailedToLoad
  case internalError
  case unknown
} }
public protocol NEURLFilterControlProvider {
  func start() async throws
  func stop(reason: NEProviderStopReason) async throws
  func fetchPrefilter(existingPrefilterTag: String?) async throws -> NEURLFilterPrefilter?
}
extension NEURLFilterControlProvider {
  public func start() async throws { throw _unavailable() }
  public func stop(reason: NEProviderStopReason) async throws { throw _unavailable() }
  public func fetchPrefilter(existingPrefilterTag: String?) async throws -> NEURLFilterPrefilter? { throw _unavailable() }
}
public struct NEURLFilterPrefilter: @unchecked Sendable {
  private var _data: NEURLFilterPrefilter.PrefilterData?; public var data: NEURLFilterPrefilter.PrefilterData { get { _data ?? _missing() } set { _data = newValue } }
  public var tag: String = ""
  public var bitCount: Int = 0
  public var hashCount: Int = 0
  public var murmurSeed: UInt32 = 0
  public init(data: NEURLFilterPrefilter.PrefilterData, tag: String, bitCount: Int, hashCount: Int, murmurSeed: UInt32) { self.data = data; self.tag = tag; self.bitCount = bitCount; self.hashCount = hashCount; self.murmurSeed = murmurSeed }
  init() {}
}
extension NEURLFilterPrefilter { public enum PrefilterData: Sendable {
  case smallFilter(Data)
  case temporaryFilepath(URL)
} }
open class NEURLFilterControlProviderConfiguration: NSObject, @unchecked Sendable {
}
open class NEURLFilter: NSObject, @unchecked Sendable {
  public static func verdict(for a: URL) async -> NEURLFilter.Verdict { .unknown }
}
extension NEURLFilter { public enum Verdict: Int, Sendable {
  case allow
  case deny
  case unknown
} }
open class NEDNSSettingsManager: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var dnsSettings: NEDNSSettings? = nil
  open var localizedDescription: String? = nil
  open var onDemandRules: [NEOnDemandRule]? = nil
  private static let _shared = NEDNSSettingsManager()
  public static func shared() -> NEDNSSettingsManager { _shared }
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func saveToPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NEDNSSettingsManagerError: Int, Swift.Error, Sendable {
  case configurationInvalid
  case configurationDisabled
  case configurationStale
  case configurationCannotBeRemoved
}
open class NEDNSOverHTTPSSettings: NEDNSSettings, @unchecked Sendable {
  open var serverURL: URL? = nil
  open var identityReference: Data? = nil
}
open class NEDNSOverTLSSettings: NEDNSSettings, @unchecked Sendable {
  open var serverName: String? = nil
  open var identityReference: Data? = nil
}
open class NEDNSProxyProvider: NEProvider, @unchecked Sendable {
  open var systemDNSSettings: [NEDNSSettings]? = nil
  open func startProxy(options: [String : Any]? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stopProxy(with: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
  open func cancelProxyWithError(_ a: (any Error)?) {  }
  open func handleNewFlow(_ a: NEAppProxyFlow) -> Bool { false }
  open func handleNewUDPFlow(_ a: NEAppProxyUDPFlow, initialRemoteEndpoint: NWEndpoint) -> Bool { false }
  open func startProxy(options: [String : Any]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startProxy(options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopProxy(with: NEProviderStopReason) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in stopProxy(with: with, completionHandler: { done.resume(returning: ()) }) } }
}
open class NEDNSProxyManager: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var providerProtocol: NEDNSProxyProviderProtocol? = nil
  open var localizedDescription: String? = nil
  private static let _shared = NEDNSProxyManager()
  public static func shared() -> NEDNSProxyManager { _shared }
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func saveToPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum NEDNSProxyManagerError: Int, Swift.Error, Sendable {
  case configurationInvalid
  case configurationDisabled
  case configurationStale
  case configurationCannotBeRemoved
}
open class NEDNSProxyProviderProtocol: NEVPNProtocol, @unchecked Sendable {
  open var providerConfiguration: [String : Any]? = nil
  open var providerBundleIdentifier: String? = nil
}
open class NEAppPushManager: NSObject, @unchecked Sendable {
  open var matchSSIDs: [String] = []
  open var matchPrivateLTENetworks: [NEPrivateLTENetwork] = []
  open weak var delegate: (any NEAppPushDelegate)? = nil
  open var isActive: Bool = false
  open var isEnabled: Bool = false
  open var localizedDescription: String? = nil
  open var providerConfiguration: [String : Any] = [:]
  open var providerBundleIdentifier: String? = nil
  open var matchEthernet: Bool = false
  open var matchMissionCriticalService: Bool = false
  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func loadAllFromPreferences(completionHandler: @escaping ([NEAppPushManager]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func saveToPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func loadFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in loadFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func loadAllFromPreferences() async throws -> [NEAppPushManager] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NEAppPushManager], any Error>) in loadAllFromPreferences(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func saveToPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveToPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeFromPreferences() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeFromPreferences(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class NEPrivateLTENetwork: NSObject, @unchecked Sendable {
  open var mobileCountryCode: String = ""
  open var mobileNetworkCode: String = ""
  open var trackingAreaCode: String? = nil
}
public protocol NEAppPushDelegate: NSObjectProtocol {
  func appPushManager(_ a: NEAppPushManager, didReceiveIncomingCallWithUserInfo: [AnyHashable : Any])
}
extension NEAppPushDelegate {
  public func appPushManager(_ a: NEAppPushManager, didReceiveIncomingCallWithUserInfo: [AnyHashable : Any]) {  }
}
public struct NEAppPushManagerError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NEAppPushManagerErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var configurationInvalid: NEAppPushManagerError.Code { .configurationInvalid }
  public static var configurationNotLoaded: NEAppPushManagerError.Code { .configurationNotLoaded }
  public static var inactiveSession: NEAppPushManagerError.Code { .inactiveSession }
  public static var internalError: NEAppPushManagerError.Code { .internalError }
}
extension NEAppPushManagerError { public enum Code: Int, Sendable {
  case configurationInvalid
  case configurationNotLoaded
  case inactiveSession
  case internalError
} }
open class NEAppPushProvider: NEProvider, @unchecked Sendable {
  open var providerConfiguration: [String : Any]? = nil
  open func start() {  }
  open func start(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stop(with: NEProviderStopReason, completionHandler: @escaping () -> Void) { completionHandler() }
  open func handleTimerEvent() {  }
  open func reportIncomingCall(userInfo: [AnyHashable : Any]) {  }
  open func reportPushToTalkMessage(userInfo: [AnyHashable : Any]) {  }
  open func unmatchEthernet() {  }
  open func start() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in start(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stop(with: NEProviderStopReason) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in stop(with: with, completionHandler: { done.resume(returning: ()) }) } }
}
open class NEAppExtensionConfiguration: NSObject, @unchecked Sendable {
}
public protocol NEAppProxyUDPFlowHandling {
  func handleNewUDPFlow(_ a: NEAppProxyUDPFlow, initialRemoteFlowEndpoint: NWEndpoint) -> Bool
}
extension NEAppProxyUDPFlowHandling {
  public func handleNewUDPFlow(_ a: NEAppProxyUDPFlow, initialRemoteFlowEndpoint: NWEndpoint) -> Bool { false }
}
public struct NETunnelProviderError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NETunnelProviderErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var networkSettingsInvalid: NETunnelProviderError.Code { .networkSettingsInvalid }
  public static var networkSettingsCanceled: NETunnelProviderError.Code { .networkSettingsCanceled }
  public static var networkSettingsFailed: NETunnelProviderError.Code { .networkSettingsFailed }
}
public struct NEVPNError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NEVPNErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var configurationDisabled: NEVPNError.Code { .configurationDisabled }
  public static var configurationInvalid: NEVPNError.Code { .configurationInvalid }
  public static var connectionFailed: NEVPNError.Code { .connectionFailed }
  public static var configurationStale: NEVPNError.Code { .configurationStale }
  public static var configurationReadWriteFailed: NEVPNError.Code { .configurationReadWriteFailed }
  public static var configurationUnknown: NEVPNError.Code { .configurationUnknown }
}
public enum NERelayManagerClientError: Int, Swift.Error, Sendable {
  case certificateExpired
  case certificateInvalid
  case certificateMissing
  case dnsFailed
  case none
  case other
  case pvDConfigurationTruncated
  case serverCertificateExpired
  case serverCertificateInvalid
  case serverDisconnected
  case serverUnreachable
}
public let NEHotspotConfigurationErrorDomain: String = "NEHotspotConfigurationErrorDomain"
public let kNEHotspotHelperOptionDisplayName: String = "kNEHotspotHelperOptionDisplayName"
public let NEVPNErrorDomain: String = "NEVPNErrorDomain"
public let NEVPNConnectionStartOptionUsername: String = "NEVPNConnectionStartOptionUsername"
public let NEVPNConnectionStartOptionPassword: String = "NEVPNConnectionStartOptionPassword"
public let NEVPNConnectionErrorDomain: String = "NEVPNConnectionErrorDomain"
public let NETunnelProviderErrorDomain: String = "NETunnelProviderErrorDomain"
public let NEAppProxyErrorDomain: String = "NEAppProxyErrorDomain"
public let NERelayErrorDomain: String = "NERelayErrorDomain"
public let NEFilterProviderRemediationMapRemediationButtonTexts: String = "NEFilterProviderRemediationMapRemediationButtonTexts"
public let NEFilterProviderRemediationMapRemediationURLs: String = "NEFilterProviderRemediationMapRemediationURLs"
public let NEFilterProviderRemediationURLFlowURL: String = "NEFilterProviderRemediationURLFlowURL"
public let NEFilterProviderRemediationURLFlowURLHostname: String = "NEFilterProviderRemediationURLFlowURLHostname"
public let NEFilterProviderRemediationURLOrganization: String = "NEFilterProviderRemediationURLOrganization"
public let NEFilterProviderRemediationURLUsername: String = "NEFilterProviderRemediationURLUsername"
public let NEFilterErrorDomain: String = "NEFilterErrorDomain"
public let NEFilterFlowBytesMax: UInt64 = 0
public let NEDNSSettingsErrorDomain: String = "NEDNSSettingsErrorDomain"
public let NEDNSProxyErrorDomain: String = "NEDNSProxyErrorDomain"
public let NEAppPushErrorDomain: String = "NEAppPushErrorDomain"
public let NERelayClientErrorDomain: String = "NERelayClientErrorDomain"
