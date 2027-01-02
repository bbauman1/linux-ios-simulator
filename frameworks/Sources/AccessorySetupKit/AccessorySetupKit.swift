// The names of Apple's AccessorySetupKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreBluetooth
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("AccessorySetupKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ASAccessorySession: NSObject, @unchecked Sendable {
  open var pickerDisplaySettings: ASPickerDisplaySettings? = nil
  open var accessories: [ASAccessory] = []
  open func activate(on: DispatchQueue, eventHandler: @escaping (ASAccessoryEvent) -> Void) { let event = ASAccessoryEvent(); event.eventType = .activated; on.async { eventHandler(event) } }
  open func invalidate() {  }
  open func showPicker(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func showPicker(for a: [ASPickerDisplayItem], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updatePicker(showing: [ASDiscoveredDisplayItem], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func finishPickerDiscovery(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func renameAccessory(_ a: ASAccessory, options: ASAccessory.RenameOptions = [], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeAccessory(_ a: ASAccessory, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func finishAuthorization(for a: ASAccessory, settings: ASAccessorySettings, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func failAuthorization(for a: ASAccessory, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateAuthorization(for a: ASAccessory, descriptor: ASDiscoveryDescriptor, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func showPicker() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in showPicker(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func showPicker(for a: [ASPickerDisplayItem]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in showPicker(for: a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updatePicker(showing: [ASDiscoveredDisplayItem]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updatePicker(showing: showing, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func finishPickerDiscovery() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in finishPickerDiscovery(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func renameAccessory(_ a: ASAccessory, options: ASAccessory.RenameOptions = []) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in renameAccessory(a, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeAccessory(_ a: ASAccessory) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeAccessory(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func finishAuthorization(for a: ASAccessory, settings: ASAccessorySettings) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in finishAuthorization(for: a, settings: settings, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func failAuthorization(for a: ASAccessory) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in failAuthorization(for: a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateAuthorization(for a: ASAccessory, descriptor: ASDiscoveryDescriptor) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateAuthorization(for: a, descriptor: descriptor, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class ASPickerDisplaySettings: NSObject, @unchecked Sendable {
  public static let `default`: ASPickerDisplaySettings = ASPickerDisplaySettings()
  private var _discoveryTimeout: ASPickerDisplaySettings.DiscoveryTimeout?; open var discoveryTimeout: ASPickerDisplaySettings.DiscoveryTimeout { get { _discoveryTimeout ?? _missing() } set { _discoveryTimeout = newValue } }
  open var options: ASPickerDisplaySettings.Options = []
}
extension ASPickerDisplaySettings { public struct DiscoveryTimeout: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: TimeInterval
  public init(rawValue: TimeInterval) { self.rawValue = rawValue }
  public static let short = DiscoveryTimeout(rawValue: 0)
  public static let medium = DiscoveryTimeout(rawValue: 1)
  public static let long = DiscoveryTimeout(rawValue: 2)
  public static let unbounded = DiscoveryTimeout(rawValue: 3)
} }
extension ASPickerDisplaySettings { public struct Options: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let filterDiscoveryResults = Options(rawValue: 1 << 0)
} }
extension ASAccessory { public struct RenameOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let ssid = RenameOptions(rawValue: 1 << 0)
} }
open class ASAccessorySettings: NSObject, @unchecked Sendable {
  public static let `default`: ASAccessorySettings = ASAccessorySettings()
  open var ssid: String? = nil
  open var bluetoothTransportBridgingIdentifier: Data? = nil
}
open class ASAccessoryEvent: NSObject, @unchecked Sendable {
  open var accessory: ASAccessory? = nil
  open var eventType: ASAccessoryEventType = .unknown
  open var error: (any Error)? = nil
}
open class ASAccessory: NSObject, @unchecked Sendable {
  open var bluetoothIdentifier: UUID? = nil
  open var bluetoothTransportBridgingIdentifier: Data? = nil
  open var ssid: String? = nil
  open var displayName: String = ""
  private var _descriptor: ASDiscoveryDescriptor?; open var descriptor: ASDiscoveryDescriptor { get { if let it = _descriptor { return it }; let it: ASDiscoveryDescriptor = ASDiscoveryDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var state: ASAccessory.AccessoryState = .unauthorized
}
extension ASAccessory { public enum AccessoryState: Int, Sendable {
  case unauthorized
  case awaitingAuthorization
  case authorized
} }
public enum ASAccessoryEventType: Int, Sendable {
  case accessoryAdded = 30
  case accessoryChanged = 32
  case accessoryRemoved = 31
  case activated = 10
  case invalidated = 11
  case accessoryDiscovered = 33
  case pickerDidPresent = 40
  case pickerDidDismiss = 50
  case pickerSetupBridging = 60
  case pickerSetupPairing = 80
  case pickerSetupFailed = 70
  case pickerSetupRename = 90
  case migrationComplete = 20
  case unknown = 0
}
open class ASDiscoveryDescriptor: NSObject, @unchecked Sendable {
  private var _bluetoothCompanyIdentifier: ASBluetoothCompanyIdentifier?; open var bluetoothCompanyIdentifier: ASBluetoothCompanyIdentifier { get { _bluetoothCompanyIdentifier ?? _missing() } set { _bluetoothCompanyIdentifier = newValue } }
  open var bluetoothServiceUUID: CBUUID? = nil
  open var bluetoothManufacturerDataBlob: Data? = nil
  open var bluetoothManufacturerDataMask: Data? = nil
  open var bluetoothServiceDataBlob: Data? = nil
  open var bluetoothServiceDataMask: Data? = nil
  open var bluetoothNameSubstring: String? = nil
  private var _bluetoothNameSubstringCompareOptions: NSString.CompareOptions?; open var bluetoothNameSubstringCompareOptions: NSString.CompareOptions { get { _bluetoothNameSubstringCompareOptions ?? [] } set { _bluetoothNameSubstringCompareOptions = newValue } }
  open var bluetoothRange: ASDiscoveryDescriptor.Range = .`default`
  open var ssid: String? = nil
  open var ssidPrefix: String? = nil
  open var supportedOptions: ASAccessory.SupportOptions = []
  open var wifiAwareServiceName: String? = nil
  open var wifiAwareServiceRole: ASDiscoveryDescriptor.WiFiAwareServiceRole = .subscriber
  open var wifiAwareModelNameMatch: ASPropertyCompareString? = nil
  open var wifiAwareVendorNameMatch: ASPropertyCompareString? = nil
}
public struct ASBluetoothCompanyIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt16
  public init(rawValue: UInt16) { self.rawValue = rawValue }
  public init(_ rawValue: UInt16) { self.rawValue = rawValue }
}
extension ASDiscoveryDescriptor { public enum Range: Int, Sendable {
  case `default`
  case immediate
} }
extension ASAccessory { public struct SupportOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let bluetoothPairingLE = SupportOptions(rawValue: 1 << 0)
  public static let bluetoothTransportBridging = SupportOptions(rawValue: 1 << 1)
  public static let bluetoothHID = SupportOptions(rawValue: 1 << 2)
} }
extension ASDiscoveryDescriptor { public enum WiFiAwareServiceRole: Int, Sendable {
  case subscriber
  case publisher
} }
open class ASPropertyCompareString: NSObject, @unchecked Sendable {
  open var string: String = ""
  private var _compareOptions: NSString.CompareOptions?; open var compareOptions: NSString.CompareOptions { get { _compareOptions ?? [] } set { _compareOptions = newValue } }
  public convenience init(string: String, compareOptions: NSString.CompareOptions) { self.init(); self.string = string; self.compareOptions = compareOptions }
}
open class ASDiscoveredAccessory: ASAccessory, @unchecked Sendable {
  open var bluetoothAdvertisementData: [AnyHashable : Any]? = nil
  open var bluetoothRSSI: Int? = nil
}
open class ASPickerDisplayItem: NSObject, @unchecked Sendable {
  private var _descriptor: ASDiscoveryDescriptor?; open var descriptor: ASDiscoveryDescriptor { get { if let it = _descriptor { return it }; let it: ASDiscoveryDescriptor = ASDiscoveryDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var name: String = ""
  open var productImage: UIImage = UIImage()
  open var setupOptions: ASPickerDisplayItem.SetupOptions = []
  open var renameOptions: ASAccessory.RenameOptions = []
  public convenience init(name: String, productImage: UIImage, descriptor: ASDiscoveryDescriptor) { self.init(); self.name = name; self.productImage = productImage; self.descriptor = descriptor }
}
extension ASPickerDisplayItem { public struct SetupOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let rename = SetupOptions(rawValue: 1 << 0)
  public static let confirmAuthorization = SetupOptions(rawValue: 1 << 1)
  public static let finishInApp = SetupOptions(rawValue: 1 << 2)
} }
open class ASDiscoveredDisplayItem: ASPickerDisplayItem, @unchecked Sendable {
  public convenience init(name: String, productImage: UIImage, accessory: ASDiscoveredAccessory) { self.init() }
}
open class ASMigrationDisplayItem: ASPickerDisplayItem, @unchecked Sendable {
  open var peripheralIdentifier: UUID? = nil
  open var hotspotSSID: String? = nil
}
public struct ASError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ASErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var activationFailed: ASError.Code { .activationFailed }
  public static var invalidated: ASError.Code { .invalidated }
  public static var extensionNotFound: ASError.Code { .extensionNotFound }
  public static var invalidRequest: ASError.Code { .invalidRequest }
  public static var pickerRestricted: ASError.Code { .pickerRestricted }
  public static var pickerAlreadyActive: ASError.Code { .pickerAlreadyActive }
  public static var userCancelled: ASError.Code { .userCancelled }
  public static var userRestricted: ASError.Code { .userRestricted }
  public static var connectionFailed: ASError.Code { .connectionFailed }
  public static var discoveryTimeout: ASError.Code { .discoveryTimeout }
  public static var success: ASError.Code { .success }
  public static var unknown: ASError.Code { .unknown }
}
extension ASError { public enum Code: Int, Sendable {
  /// `catch ASError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ASError)?.code == code }
  case activationFailed
  case discoveryTimeout
  case invalidated
  case extensionNotFound
  case userRestricted
  case invalidRequest
  case pickerRestricted
  case pickerAlreadyActive
  case userCancelled
  case connectionFailed
  case success
  case unknown
} }
public let ASErrorDomain: String = "ASErrorDomain"
