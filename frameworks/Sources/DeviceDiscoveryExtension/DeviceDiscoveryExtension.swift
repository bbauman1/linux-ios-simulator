// The names of Apple's DeviceDiscoveryExtension, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import UniformTypeIdentifiers
import Network

func _missing<T>(_ what: String = #function) -> T { fatalError("DeviceDiscoveryExtension: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol DDDiscoveryExtension {
  func startDiscovery(session: DDDiscoverySession)
  func stopDiscovery(session: DDDiscoverySession)
  func didReceiveEvent(_ a: DDDeviceEvent)
}
extension DDDiscoveryExtension {
  public func startDiscovery(session: DDDiscoverySession) {  }
  public func stopDiscovery(session: DDDiscoverySession) {  }
  public func didReceiveEvent(_ a: DDDeviceEvent) {  }
}
open class DDDiscoverySession: NSObject, @unchecked Sendable {
  open func report(_ a: DDDeviceEvent) {  }
}
public protocol DDDiscoveryExtensionConfigurationProtocol {
}
open class DDDeviceEvent: NSObject, @unchecked Sendable {
  open var eventType: DDDeviceEvent.EventType = .unknown
  private var _device: DDDevice?; open var device: DDDevice { get { if let it = _device { return it }; let it: DDDevice = DDDevice(); _device = it; return it } set { _device = newValue } }
  public convenience init(eventType: DDDeviceEvent.EventType, device: DDDevice) { self.init(); self.eventType = eventType; self.device = device }
}
extension DDDeviceEvent { public enum EventType: Int, Sendable {
  case unknown
  case deviceFound
  case deviceLost
  case deviceChanged
} }
public typealias DDEventHandler = (DDDeviceEvent) -> Void
open class DDDevice: NSObject, @unchecked Sendable {
  open var displayName: String = ""
  open var identifier: String = ""
  open var category: DDDevice.Category = .desktopComputer
  private var _protocolType: UTType?; open var protocolType: UTType { get { if let it = _protocolType { return it }; let it: UTType = .data; _protocolType = it; return it } set { _protocolType = newValue } }
  open var bluetoothIdentifier: UUID? = nil
  open var networkEndpoint: NWEndpoint? = nil
  open var state: DDDeviceState = .invalid
  open var url: URL = URL(fileURLWithPath: "/")
  open var supportsGrouping: Bool = false
  open var mediaContentTitle: String? = nil
  open var mediaContentSubtitle: String? = nil
  open var mediaPlaybackState: DDDevice.MediaPlaybackState = .noContent
  open var deviceSupports: DDDeviceSupports = []
  open var displayImageName: String? = nil
  open var ssid: String? = nil
  open var wifiAwareModelName: String? = nil
  open var wifiAwareServiceName: String? = nil
  open var wifiAwareServiceRole: DDDevice.WiFiAwareServiceRole = .publisher
  open var wifiAwareVendorName: String? = nil
  public convenience init(displayName: String, category: DDDevice.Category, protocolType: UTType, identifier: String) { self.init(); self.displayName = displayName; self.category = category; self.protocolType = protocolType; self.identifier = identifier }
}
extension DDDevice { public enum Category: Int, Sendable {
  case desktopComputer
  case hifiSpeaker
  case hifiSpeakerMultiple
  case laptopComputer
  case tv
  case tvWithMediaBox
  case accessorySetup
} }
extension DDDevice { public enum MediaPlaybackState: Int, Sendable {
  case noContent
  case paused
  case playing
} }
extension DDDevice { public enum WiFiAwareServiceRole: Int, Sendable {
  case publisher
  case subscriber
} }
public enum DDDeviceState: Int, Sendable {
  case invalid = 0
  case activating = 10
  case activated = 20
  case authorized = 25
  case invalidating = 30
}
public struct DDDeviceProtocolString: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let dial = DDDeviceProtocolString(rawValue: "DIAL")
  public static let invalid = DDDeviceProtocolString(rawValue: "Invalid")
}
public struct DDError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "DDErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var success: DDError.Code { .success }
  public static var unknown: DDError.Code { .unknown }
  public static var badParameter: DDError.Code { .badParameter }
  public static var unsupported: DDError.Code { .unsupported }
  public static var timeout: DDError.Code { .timeout }
  public static var `internal`: DDError.Code { .`internal` }
  public static var missingEntitlement: DDError.Code { .missingEntitlement }
  public static var permission: DDError.Code { .permission }
  public static var next: DDError.Code { .next }
}
extension DDError { public enum Code: Int, Sendable {
  /// `catch DDError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? DDError)?.code == code }
  case success
  case unknown
  case badParameter
  case unsupported
  case timeout
  case `internal`
  case missingEntitlement
  case permission
  case next
} }
public typealias DDErrorHandler = ((any Error)?) -> Void
public typealias DDErrorOutType = UnsafeMutablePointer<NSError?>
public struct DDDeviceSupports: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let bluetoothHID = DDDeviceSupports(rawValue: 8)
  public static let bluetoothPairingLE = DDDeviceSupports(rawValue: 1 << 1)
  public static let bluetoothTransportBridging = DDDeviceSupports(rawValue: 1 << 2)
}
public func DDEventTypeToString(_ a: DDDeviceEvent.EventType) -> String { "" }
public func DDDeviceCategoryToString(_ a: DDDevice.Category) -> String { "" }
public func DDDeviceStateToString(_ a: DDDeviceState) -> String { "" }
public func DDDeviceMediaPlaybackStateToString(_ a: DDDevice.MediaPlaybackState) -> String { "" }
public let DDErrorDomain: String = "DDErrorDomain"
