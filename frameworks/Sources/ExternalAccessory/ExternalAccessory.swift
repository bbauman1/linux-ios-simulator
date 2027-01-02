// The names of Apple's ExternalAccessory, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("ExternalAccessory: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class EAAccessoryManager: NSObject, @unchecked Sendable {
  open var connectedAccessories: [EAAccessory] = []
  private static let _shared = EAAccessoryManager()
  public static func shared() -> EAAccessoryManager { _shared }
  open func registerForLocalNotifications() {  }
  open func unregisterForLocalNotifications() {  }
  open func showBluetoothAccessoryPicker(withNameFilter: NSPredicate? = nil, completion: (((any Error)?) -> Void)? = nil) { completion?(_unavailable()) }
  open func showBluetoothAccessoryPicker(withNameFilter: NSPredicate? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in showBluetoothAccessoryPicker(withNameFilter: withNameFilter, completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public typealias EABluetoothAccessoryPickerCompletion = ((any Error)?) -> Void
public struct EABluetoothAccessoryPickerError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "EABluetoothAccessoryPickerErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var alreadyConnected: EABluetoothAccessoryPickerError.Code { .alreadyConnected }
  public static var resultCancelled: EABluetoothAccessoryPickerError.Code { .resultCancelled }
  public static var resultFailed: EABluetoothAccessoryPickerError.Code { .resultFailed }
  public static var resultNotFound: EABluetoothAccessoryPickerError.Code { .resultNotFound }
}
extension EABluetoothAccessoryPickerError { public enum Code: Int, Sendable {
  /// `catch EABluetoothAccessoryPickerError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? EABluetoothAccessoryPickerError)?.code == code }
  case alreadyConnected
  case resultNotFound
  case resultCancelled
  case resultFailed
} }
extension EAAccessoryManager { public struct AccessoryDidConnectMessage: @unchecked Sendable {
  private var _accessory: EAAccessory?; public var accessory: EAAccessory { get { _accessory ?? EAAccessory() } set { _accessory = newValue } }
  public var userSelected: Bool = false
  public init(accessory: EAAccessory, userSelected: Bool) { self.accessory = accessory; self.userSelected = userSelected }
  init() {}
} }
extension EAAccessoryManager { public struct AccessoryDidDisconnectMessage: @unchecked Sendable {
  private var _accessory: EAAccessory?; public var accessory: EAAccessory { get { _accessory ?? EAAccessory() } set { _accessory = newValue } }
  public init(accessory: EAAccessory) { self.accessory = accessory }
  init() {}
} }
open class EAAccessory: NSObject, @unchecked Sendable {
  open weak var delegate: (any EAAccessoryDelegate)? = nil
  open var isConnected: Bool = false
  open var connectionID: Int = 0
  open var name: String = ""
  open var manufacturer: String = ""
  open var modelNumber: String = ""
  open var serialNumber: String = ""
  open var firmwareRevision: String = ""
  open var hardwareRevision: String = ""
  open var protocolStrings: [String] = []
  open var dockType: String = ""
}
public protocol EAAccessoryDelegate: NSObjectProtocol {
  func accessoryDidDisconnect(_ a: EAAccessory)
}
extension EAAccessoryDelegate {
  public func accessoryDidDisconnect(_ a: EAAccessory) {  }
}
open class EASession: NSObject, @unchecked Sendable {
  open var accessory: EAAccessory? = nil
  open var protocolString: String? = nil
  open var inputStream: InputStream? = nil
  open var outputStream: OutputStream? = nil
  public convenience init?(accessory: EAAccessory, forProtocol: String) { self.init(); self.accessory = accessory }
}
open class EAWiFiUnconfiguredAccessoryBrowser: NSObject, @unchecked Sendable {
  open weak var delegate: (any EAWiFiUnconfiguredAccessoryBrowserDelegate)? = nil
  open var unconfiguredAccessories: Set<EAWiFiUnconfiguredAccessory> = []
  public convenience init(delegate: (any EAWiFiUnconfiguredAccessoryBrowserDelegate)? = nil, queue: DispatchQueue? = nil) { self.init(); self.delegate = delegate }
  open func configureAccessory(_ a: EAWiFiUnconfiguredAccessory, withConfigurationUIOn: UIViewController) {  }
  open func startSearchingForUnconfiguredAccessories(matching: NSPredicate? = nil) {  }
  open func stopSearchingForUnconfiguredAccessories() {  }
}
public protocol EAWiFiUnconfiguredAccessoryBrowserDelegate: NSObjectProtocol {
  func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didUpdate: EAWiFiUnconfiguredAccessoryBrowserState)
  func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didFinishConfiguringAccessory: EAWiFiUnconfiguredAccessory, with: EAWiFiUnconfiguredAccessoryConfigurationStatus)
  func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didFindUnconfiguredAccessories: Set<EAWiFiUnconfiguredAccessory>)
  func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didRemoveUnconfiguredAccessories: Set<EAWiFiUnconfiguredAccessory>)
}
extension EAWiFiUnconfiguredAccessoryBrowserDelegate {
  public func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didUpdate: EAWiFiUnconfiguredAccessoryBrowserState) {  }
  public func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didFinishConfiguringAccessory: EAWiFiUnconfiguredAccessory, with: EAWiFiUnconfiguredAccessoryConfigurationStatus) {  }
  public func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didFindUnconfiguredAccessories: Set<EAWiFiUnconfiguredAccessory>) {  }
  public func accessoryBrowser(_ a: EAWiFiUnconfiguredAccessoryBrowser, didRemoveUnconfiguredAccessories: Set<EAWiFiUnconfiguredAccessory>) {  }
}
public enum EAWiFiUnconfiguredAccessoryBrowserState: Int, Sendable {
  case wiFiUnavailable
  case stopped
  case searching
  case configuring
}
public enum EAWiFiUnconfiguredAccessoryConfigurationStatus: Int, Sendable {
  case success
  case userCancelledConfiguration
  case failed
}
open class EAWiFiUnconfiguredAccessory: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var manufacturer: String = ""
  open var model: String = ""
  open var ssid: String = ""
  open var macAddress: String = ""
  open var properties: EAWiFiUnconfiguredAccessoryProperties = []
}
public struct EAWiFiUnconfiguredAccessoryProperties: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let propertySupportsAirPlay = EAWiFiUnconfiguredAccessoryProperties(rawValue: 1 << 0)
  public static let propertySupportsAirPrint = EAWiFiUnconfiguredAccessoryProperties(rawValue: 1 << 1)
  public static let propertySupportsHomeKit = EAWiFiUnconfiguredAccessoryProperties(rawValue: 1 << 2)
}
public let EAAccessoryKey: String = "EAAccessoryKey"
public let EAAccessorySelectedKey: String = "EAAccessorySelectedKey"
public let EABluetoothAccessoryPickerErrorDomain: String = "EABluetoothAccessoryPickerErrorDomain"
public let EAConnectionIDNone: Int = 0
