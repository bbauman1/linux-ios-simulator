// The names of Apple's MatterSupport, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Matter

func _missing<T>(_ what: String = #function) -> T { fatalError("MatterSupport: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MatterAddDeviceExtensionRequestHandler: NSObject, @unchecked Sendable {
  open func validateDeviceCredential(_ a: MatterAddDeviceExtensionRequestHandler.DeviceCredential) async throws { throw _unavailable() }
  open func selectThreadNetwork(from: [MatterAddDeviceExtensionRequestHandler.ThreadScanResult]) async throws -> MatterAddDeviceExtensionRequestHandler.ThreadNetworkAssociation { throw _unavailable() }
  open func selectWiFiNetwork(from: [MatterAddDeviceExtensionRequestHandler.WiFiScanResult]) async throws -> MatterAddDeviceExtensionRequestHandler.WiFiNetworkAssociation { throw _unavailable() }
}
extension MatterAddDeviceExtensionRequestHandler { public struct DeviceCredential: @unchecked Sendable, Codable {
  public var certificationDeclaration: Data = Data()
  public var deviceAttestationCertificate: Data = Data()
  public var productAttestationIntermediateCertificate: Data = Data()
  public init(certificationDeclaration: Data, deviceAttestationCertificate: Data, productAttestationIntermediateCertificate: Data) { self.certificationDeclaration = certificationDeclaration; self.deviceAttestationCertificate = deviceAttestationCertificate; self.productAttestationIntermediateCertificate = productAttestationIntermediateCertificate }
  init() {}
} }
extension MatterAddDeviceExtensionRequestHandler { public struct ThreadScanResult: @unchecked Sendable, Codable {
  public var channel: UInt16 = 0
  public var extendedAddress: Data = Data()
  public var extendedPANID: UInt64 = 0
  public var linkQualityIndicator: UInt8 = 0
  public var networkName: String = ""
  public var panID: UInt16 = 0
  public var rssi: Int8 = 0
  public var version: UInt8 = 0
  public init(networkName: String, panID: UInt16, extendedPANID: UInt64, channel: UInt16, extendedAddress: Data, rssi: Int8, version: UInt8, linkQualityIndicator: UInt8) { self.networkName = networkName; self.panID = panID; self.extendedPANID = extendedPANID; self.channel = channel; self.extendedAddress = extendedAddress; self.rssi = rssi; self.version = version; self.linkQualityIndicator = linkQualityIndicator }
  init() {}
} }
extension MatterAddDeviceExtensionRequestHandler { public struct ThreadNetworkAssociation: @unchecked Sendable, Codable {
  private var _which = ""
  public static var defaultSystemNetwork: MatterAddDeviceExtensionRequestHandler.ThreadNetworkAssociation { var it = ThreadNetworkAssociation(); it._which = "defaultSystemNetwork"; return it }
  init() {}
  public static func network(extendedPANID: UInt64) -> MatterAddDeviceExtensionRequestHandler.ThreadNetworkAssociation { MatterAddDeviceExtensionRequestHandler.ThreadNetworkAssociation() }
} }
extension MatterAddDeviceExtensionRequestHandler { public struct WiFiScanResult: @unchecked Sendable {
  private var _band: MTRNetworkCommissioningWiFiBand?; public var band: MTRNetworkCommissioningWiFiBand { get { _band ?? _missing() } set { _band = newValue } }
  public var rssi: Int8 = 0
  private var _security: MTRNetworkCommissioningWiFiSecurity?; public var security: MTRNetworkCommissioningWiFiSecurity { get { _security ?? _missing() } set { _security = newValue } }
  public var ssid: Data = Data()
  public init(ssid: Data, rssi: Int8, security: MTRNetworkCommissioningWiFiSecurity, band: MTRNetworkCommissioningWiFiBand) { self.ssid = ssid; self.rssi = rssi; self.security = security; self.band = band }
  init() {}
} }
extension MatterAddDeviceExtensionRequestHandler { public struct WiFiNetworkAssociation: @unchecked Sendable, Codable {
  private var _which = ""
  public static var defaultSystemNetwork: MatterAddDeviceExtensionRequestHandler.WiFiNetworkAssociation { var it = WiFiNetworkAssociation(); it._which = "defaultSystemNetwork"; return it }
  init() {}
  public static func network(ssid: Data, credentials: Data) -> MatterAddDeviceExtensionRequestHandler.WiFiNetworkAssociation { MatterAddDeviceExtensionRequestHandler.WiFiNetworkAssociation() }
} }
