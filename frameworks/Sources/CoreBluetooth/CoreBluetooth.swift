@_exported import Foundation

// No Bluetooth, as in Apple's simulator: a manager says once that it is unsupported, and finds nothing.
// With SIM_BLUETOOTH there are the devices that a file describes (Radio.swift).

public let CBErrorDomain = "CBErrorDomain", CBATTErrorDomain = "CBATTErrorDomain"
public struct CBError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknown, invalidParameters, invalidHandle, notConnected, outOfSpace, operationCancelled, connectionTimeout, peripheralDisconnected, uuidNotAllowed, alreadyAdvertising, connectionFailed, connectionLimitReached, unknownDevice, operationNotSupported, peerRemovedPairingInformation, encryptionTimedOut, tooManyLEPairedDevices, leGattExceededBackgroundNotificationLimit, leGattNearBackgroundNotificationLimit, channelSoundingConfigurationFailed, channelSoundingProcedureFailed; public static var unkownDevice: Code { .unknownDevice } }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { CBErrorDomain }
  public var errorCode: Int { code.rawValue }
}
open class CBUUID: NSObject, NSCopying, @unchecked Sendable {
  public let data: Data
  public override init() { data = Data() }
  public init(string theString: String) {
    let digits = theString.filter { $0 != "-" }.compactMap(\.hexDigitValue)
    precondition([4, 8, 32].contains(digits.count) && theString.allSatisfy { $0.isHexDigit || $0 == "-" }, "\"\(theString)\" is not a Bluetooth identifier")
    data = Data(stride(from: 0, to: digits.count, by: 2).map { UInt8(digits[$0] << 4 | digits[$0 + 1]) })
  }
  public init(data theData: Data) { data = theData }
  public init(nsuuid theUUID: UUID) { data = withUnsafeBytes(of: theUUID.uuid) { Data($0) } }
  open var uuidString: String {
    let text = data.map { String(format: "%02X", $0) }.joined()
    return data.count == 16 ? [0..<8, 8..<12, 12..<16, 16..<20, 20..<32].map { String(Array(text)[$0]) }.joined(separator: "-") : text
  }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? CBUUID)?.long == long }
  open override var hash: Int { long.hashValue }
  open override var description: String { uuidString }
  /// Short identifiers stand for long ones with a common end.
  private var long: [UInt8] { data.count == 16 ? [UInt8](data) : [UInt8](repeating: 0, count: 4 - data.count) + [UInt8](data) + [0, 0, 0x10, 0, 0x80, 0, 0, 0x80, 0x5F, 0x9B, 0x34, 0xFB] }
}
/*@objc*/ public enum CBManagerState: Int, Sendable { case unknown, resetting, unsupported, unauthorized, poweredOff, poweredOn }
/*@objc*/ public enum CBManagerAuthorization: Int, Sendable { case notDetermined, restricted, denied, allowedAlways }
public let CBCentralManagerScanOptionAllowDuplicatesKey = "kCBScanOptionAllowDuplicates", CBCentralManagerScanOptionSolicitedServiceUUIDsKey = "kCBScanOptionSolicitedServiceUUIDs"
public let CBCentralManagerOptionShowPowerAlertKey = "kCBInitOptionShowPowerAlert", CBCentralManagerOptionRestoreIdentifierKey = "kCBInitOptionRestoreIdentifier", CBCentralManagerRestoredStatePeripheralsKey = "kCBRestoredPeripherals"
public let CBAdvertisementDataLocalNameKey = "kCBAdvDataLocalName", CBAdvertisementDataManufacturerDataKey = "kCBAdvDataManufacturerData", CBAdvertisementDataServiceUUIDsKey = "kCBAdvDataServiceUUIDs"
public let CBAdvertisementDataServiceDataKey = "kCBAdvDataServiceData", CBAdvertisementDataIsConnectable = "kCBAdvDataIsConnectable", CBAdvertisementDataTxPowerLevelKey = "kCBAdvDataTxPowerLevel"

open class CBCentral: CBPeer, @unchecked Sendable { open var maximumUpdateValueLength: Int { 20 } }
/*@objc*/ public enum CBPeripheralState: Int, Sendable { case disconnected, connecting, connected, disconnecting }
/*@objc*/ public enum CBCharacteristicWriteType: Int, Sendable { case withResponse, withoutResponse }
public struct CBCharacteristicProperties: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let broadcast = Self(rawValue: 1), read = Self(rawValue: 2), writeWithoutResponse = Self(rawValue: 4), write = Self(rawValue: 8), notify = Self(rawValue: 16), indicate = Self(rawValue: 32)
  public static let authenticatedSignedWrites = Self(rawValue: 64), extendedProperties = Self(rawValue: 128), notifyEncryptionRequired = Self(rawValue: 256), indicateEncryptionRequired = Self(rawValue: 512)
}
public struct CBAttributePermissions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let readable = Self(rawValue: 1), writeable = Self(rawValue: 2), readEncryptionRequired = Self(rawValue: 4), writeEncryptionRequired = Self(rawValue: 8)
}
open class CBAttribute: NSObject, @unchecked Sendable { public let uuid: CBUUID; init(_ uuid: CBUUID) { self.uuid = uuid } }
open class CBMutableCharacteristic: CBCharacteristic, @unchecked Sendable {
  open var permissions: CBAttributePermissions
  private var all: CBCharacteristicProperties, data: Data?, list: [CBDescriptor]?
  open override var properties: CBCharacteristicProperties { get { all } set { all = newValue } }
  open override var value: Data? { get { data } set { data = newValue } }
  open override var descriptors: [CBDescriptor]? { get { list } set { list = newValue } }
  open var subscribedCentrals: [CBCentral]? { nil }
  public init(type UUID: CBUUID, properties: CBCharacteristicProperties, value: Data?, permissions: CBAttributePermissions) { all = properties; data = value; self.permissions = permissions; super.init(UUID) }
}
open class CBMutableService: CBService, @unchecked Sendable {
  private let primary: Bool
  private var parts: [CBCharacteristic]?, within: [CBService]?
  open override var isPrimary: Bool { primary }
  open override var includedServices: [CBService]? { get { within } set { within = newValue } }
  open override var characteristics: [CBCharacteristic]? { get { parts } set { parts = newValue } }
  public init(type UUID: CBUUID, primary isPrimary: Bool) { primary = isPrimary; super.init(UUID) }
}
open class CBATTRequest: NSObject, @unchecked Sendable {
  public let central: CBCentral, characteristic: CBCharacteristic, offset: Int
  open var value: Data?
  init(_ central: CBCentral, _ characteristic: CBCharacteristic) { self.central = central; self.characteristic = characteristic; offset = 0 }
}
public struct CBATTError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case success, invalidHandle, readNotPermitted, writeNotPermitted, invalidPdu, insufficientAuthentication, requestNotSupported, invalidOffset, insufficientAuthorization, prepareQueueFull, attributeNotFound, attributeNotLong, insufficientEncryptionKeySize, invalidAttributeValueLength, unlikelyError, insufficientEncryption, unsupportedGroupType, insufficientResources }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { CBATTErrorDomain }
  public var errorCode: Int { code.rawValue }
}
public protocol CBPeripheralManagerDelegate: NSObjectProtocol {
  func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager)
  func peripheralManager(_ peripheral: CBPeripheralManager, willRestoreState dict: [String: Any])
  func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: (any Error)?)
  func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: (any Error)?)
  func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic)
  func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom characteristic: CBCharacteristic)
  func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest)
  func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest])
  func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager)
}
extension CBPeripheralManagerDelegate {
  public func peripheralManager(_ peripheral: CBPeripheralManager, willRestoreState dict: [String: Any]) {}
  public func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: (any Error)?) {}
  public func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: (any Error)?) {}
  public func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic) {}
  public func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didUnsubscribeFrom characteristic: CBCharacteristic) {}
  public func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {}
  public func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {}
  public func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {}
}
