// The names of Apple's WiFiInfrastructure, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("WiFiInfrastructure: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class WINetworkSharingController: NSObject, @unchecked Sendable {
  open func requestAuthorization() async throws -> WINetworkSharingController.AuthorizationState { throw _unavailable() }
  open func askToShare() async throws -> WINetworkSharingAskToShareState { throw _unavailable() }
}
extension WINetworkSharingController { public enum AuthorizationState: Sendable, CaseIterable {
  case undetermined
  case denied
  case askToShare
  case automatic
} }
open class WINetworkSharingProvider: NSObject, @unchecked Sendable {
  open func networkEvents(matching: Predicate<WINetworkSharingProvider.Network>? = nil) -> some Sendable & AsyncSequence<WINetworkSharingProvider.NetworkEvent, any Error> { AsyncThrowingStream<WINetworkSharingProvider.NetworkEvent, any Error> { $0.finish() } }
  open func accessPointConnectionEvents(matching: Predicate<WINetworkSharingProvider.AccessPointConnection>? = nil) -> some Sendable & AsyncSequence<WINetworkSharingProvider.AccessPointConnectionEvent, any Error> { AsyncThrowingStream<WINetworkSharingProvider.AccessPointConnectionEvent, any Error> { $0.finish() } }
}
extension WINetworkSharingProvider { public struct NetworkEvent: Identifiable, @unchecked Sendable, Codable {
  public var id: UUID = UUID()
  public var networks: [WINetworkSharingProvider.Network] = []
  public var networksUpdateCounter: UInt64 = 0
  public var newShareableNetworkAvailable: Bool = false
  public var appRequestedSharing: Bool = false
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  init() {}
} }
extension WINetworkSharingProvider { public struct Network: @unchecked Sendable, Codable {
  public var id: UUID = UUID()
  private var _ssid: WISSID?; public var ssid: WISSID { get { _ssid ?? WISSID() } set { _ssid = newValue } }
  public var isSSIDBroadcast: Bool = false
  public var securityPolicy: Set<WINetworkSharingProvider.Network.SecurityPolicy> = []
  public var credentials: WINetworkSharingProvider.Network.Credentials = .none
  public var captivePortalLogin: WINetworkSharingProvider.Network.CaptivePortalLogin? = nil
  public var lastModified: Date = Date(timeIntervalSince1970: 0)
  public var firstShared: Date = Date(timeIntervalSince1970: 0)
  init() {}
} }
extension WINetworkSharingProvider.Network { public struct ID: @unchecked Sendable {
  init() {}
} }
extension WINetworkSharingProvider.Network { public enum SecurityPolicy: Sendable, CaseIterable, Codable {
  case open
  case owe
  case wep
  case wpa
  case wpa2
  case wpa3
} }
extension WINetworkSharingProvider.Network { public enum Credentials: Sendable, Codable {
  case enterprise(WINetworkSharingProvider.Network.Credentials.EAPCredentials)
  case none
  case password(String)
} }
extension WINetworkSharingProvider.Network.Credentials { public struct EAPCredentials: @unchecked Sendable, Codable {
  public var acceptedEAPTypes: Set<WINetworkSharingProvider.Network.Credentials.EAPCredentials.EAPType> = []
  public var clientIdentity: WINetworkSharingProvider.Network.Credentials.EAPCredentials.ClientIdentity? = nil
  public var fastConfiguration: WINetworkSharingProvider.Network.Credentials.EAPCredentials.FASTConfiguration? = nil
  public var outerIdentity: String? = nil
  public var tlsConfiguration: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TLSConfiguration? = nil
  private var _trustedServers: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TrustedServers?; public var trustedServers: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TrustedServers { get { _trustedServers ?? WINetworkSharingProvider.Network.Credentials.EAPCredentials.TrustedServers() } set { _trustedServers = newValue } }
  public var ttlsConfiguration: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TTLSConfiguration? = nil
  public var userLogin: WINetworkSharingProvider.Network.Credentials.EAPCredentials.UserLogin? = nil
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct ClientIdentity: @unchecked Sendable, Codable {
  public var certificate: Data = Data()
  public var certificateChain: [Data] = []
  public var privateKey: Data = Data()
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct FASTConfiguration: @unchecked Sendable, Codable {
  public var provisionPACAnonymously: Bool = false
  public var usePAC: Bool = false
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct TLSConfiguration: @unchecked Sendable, Codable {
  public var isCertificateRequired: Bool = false
  public var maximumTLSVersion: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TLSConfiguration.TLSVersion? = nil
  public var minimumTLSVersion: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TLSConfiguration.TLSVersion? = nil
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials.TLSConfiguration { public enum TLSVersion: Sendable, Codable {
  case tls10
  case tls11
  case tls12
  case tls13
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct TTLSConfiguration: @unchecked Sendable, Codable {
  public var innerAuthentication: WINetworkSharingProvider.Network.Credentials.EAPCredentials.TTLSConfiguration.InnerAuthentication? = nil
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials.TTLSConfiguration { public enum InnerAuthentication: Sendable, Codable {
  case chap
  case eap
  case mschap
  case mschapV2
  case pap
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct TrustedServers: @unchecked Sendable, Codable {
  public var certificates: [Data] = []
  public var names: [String] = []
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public struct UserLogin: @unchecked Sendable, Codable {
  public var password: String? = nil
  public var username: String = ""
  init() {}
} }
extension WINetworkSharingProvider.Network.Credentials.EAPCredentials { public enum EAPType: Sendable, Codable {
  case eapFAST
  case eapTLS
  case eapTTLS
  case peap
} }
extension WINetworkSharingProvider.Network { public struct CaptivePortalLogin: @unchecked Sendable, Codable {
  public var userEnteredFormValues: [String : String] = [:]
  init() {}
} }
extension WINetworkSharingProvider { public struct AccessPointConnection: @unchecked Sendable, Codable {
  public var id: UUID = UUID()
  public var links: [WINetworkSharingProvider.AccessPointConnection.Link] = []
  private var _ssid: WISSID?; public var ssid: WISSID { get { _ssid ?? WISSID() } set { _ssid = newValue } }
  init() {}
} }
extension WINetworkSharingProvider.AccessPointConnection { public struct ID: @unchecked Sendable {
  init() {}
} }
extension WINetworkSharingProvider.AccessPointConnection { public struct Link: @unchecked Sendable, Codable {
  private var _bssidHash: WIMACAddress.Hash?; public var bssidHash: WIMACAddress.Hash { get { _bssidHash ?? WIMACAddress.Hash() } set { _bssidHash = newValue } }
  private var _channel: WIChannel?; public var channel: WIChannel { get { _channel ?? WIChannel() } set { _channel = newValue } }
  public var id: UUID = UUID()
  init() {}
} }
extension WINetworkSharingProvider.AccessPointConnection.Link { public struct ID: @unchecked Sendable, Codable {
  init() {}
} }
extension WINetworkSharingProvider { public struct AccessPointConnectionEvent: Identifiable, @unchecked Sendable, Codable {
  public var accessPointConnections: [WINetworkSharingProvider.AccessPointConnection] = []
  public var accessPointConnectionsUpdateCounter: UInt64 = 0
  public var id: UUID = UUID()
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  init() {}
} }
extension WINetworkSharingProvider { public struct AccessoryScanRequest: Identifiable, @unchecked Sendable, Codable {
  public var id: UUID = UUID()
  init() {}
} }
extension WINetworkSharingProvider { public struct AccessoryScanResponse: Identifiable, @unchecked Sendable, Codable {
  public var id: UUID = UUID()
  private var _scanRequest: WINetworkSharingProvider.AccessoryScanRequest?; public var scanRequest: WINetworkSharingProvider.AccessoryScanRequest { get { _scanRequest ?? WINetworkSharingProvider.AccessoryScanRequest() } set { _scanRequest = newValue } }
  public var results: [WINetworkSharingProvider.AccessoryScanResult] = []
  public init(scanRequest: WINetworkSharingProvider.AccessoryScanRequest, results: [WINetworkSharingProvider.AccessoryScanResult]) { self.scanRequest = scanRequest; self.results = results }
  init() {}
} }
extension WINetworkSharingProvider { public struct AccessoryScanResult: @unchecked Sendable, Codable {
  public var ssid: WISSID? = nil
  public var signalStrength: Double = 0
  public var isConnected: Bool = false
  public init(ssid: WISSID? = nil, signalStrength: Double, isConnected: Bool) { self.ssid = ssid; self.signalStrength = signalStrength; self.isConnected = isConnected }
  init() {}
} }
public enum WINetworkSharingAskToShareState: Sendable, CaseIterable {
  case undetermined
  case denied
  case approved
}
public struct WISSID: @unchecked Sendable, Codable {
  public var data: Data = Data()
  public init?(_ a: String, encoding: String.Encoding) {  }
  public init?(_ a: Data) {  }
  init() {}
  public func stringRepresentation(encoding: String.Encoding) -> String? { nil }
}
public struct WIChannel: @unchecked Sendable, Codable {
  public var band: WIChannel.Band = .band24GHz
  public var number: Int = 0
  init() {}
}
extension WIChannel { public enum Band: Sendable, CaseIterable, Codable {
  case band24GHz
  case band5GHz
  case band6GHz
} }
public struct WIMACAddress: @unchecked Sendable, Codable {
  private var _which = ""
  public var data: Data = Data()
  public var stringRepresentation: String = ""
  public var components: [UInt8] = []
  public var isZero: Bool = false
  public var isBroadcast: Bool = false
  public var isMulticast: Bool = false
  public var isLocallyAdministered: Bool = false
  public static var zero: WIMACAddress { var it = WIMACAddress(); it._which = "zero"; return it }
  public static var broadcast: WIMACAddress { var it = WIMACAddress(); it._which = "broadcast"; return it }
  public init?(_ a: Data) {  }
  public init?(_ a: String) {  }
  public init?(_ a: [UInt8]) {  }
  init() {}
}
extension WIMACAddress { public struct Hash: @unchecked Sendable, Codable {
  public var hash: Data = Data()
  public var method: WIMACAddress.Hash.Method = .sha256
  public var salt: Data = Data()
  public init?(address: WIMACAddress, method: WIMACAddress.Hash.Method) { self.method = method }
  init() {}
  public func matches(address: WIMACAddress) -> Bool { false }
} }
extension WIMACAddress.Hash { public enum Method: Sendable, CaseIterable, Codable {
  case sha256
} }
public enum WINetworkSharingError: Swift.Error, Sendable, Codable, LocalizedError {
  case error
  case timeout
  case appNotPermitted
  case appNotInForeground
  case wifiNetworkSharingUnsupported
  case communicationFailure
  case noAvailableNetworks
  case tooManyRequests
  case accessoryNotConfigured
  case accessoryNotAuthorized
  case accessoryNotConnected
  case noAccessoryScanResponse
  case accessoryTransportNotSecured
  case noMatchingAccessoryScanRequest
}
