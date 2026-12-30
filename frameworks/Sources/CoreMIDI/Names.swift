// The names of Core MIDI that only stand here: MIDI capability inquiry and the constants
import CoreFoundation
import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreMIDI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct MIDIMessage_128: @unchecked Sendable {
  public var word0: UInt32 = 0
  public var word1: UInt32 = 0
  public var word2: UInt32 = 0
  public var word3: UInt32 = 0
  public init() {  }
  public init(word0: UInt32, word1: UInt32, word2: UInt32, word3: UInt32) { self.word0 = word0; self.word1 = word1; self.word2 = word2; self.word3 = word3 }
}
public struct MIDIMessage_96: @unchecked Sendable {
  public var word0: UInt32 = 0
  public var word1: UInt32 = 0
  public var word2: UInt32 = 0
  public init() {  }
  public init(word0: UInt32, word1: UInt32, word2: UInt32) { self.word0 = word0; self.word1 = word1; self.word2 = word2 }
}
public struct MIDIMessage_64: @unchecked Sendable {
  public var word0: UInt32 = 0
  public var word1: UInt32 = 0
  public init() {  }
  public init(word0: UInt32, word1: UInt32) { self.word0 = word0; self.word1 = word1 }
}
public struct MIDIValueMap: @unchecked Sendable {
  private var _value: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)?; public var value: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) { get { _value ?? _missing() } set { _value = newValue } }
  public init() {  }
  public init(value: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { self.value = value }
}
public struct MIDIDriverInterface: @unchecked Sendable {
  init() {}
}
open class MIDICIDiscoveryManager: NSObject, @unchecked Sendable {
  public static func sharedInstance() -> MIDICIDiscoveryManager { _missing("sharedInstance") }
}
open class MIDICIDiscoveredNode: NSObject, @unchecked Sendable {
  private var _deviceInfo: MIDICIDeviceInfo?; open var deviceInfo: MIDICIDeviceInfo { get { _deviceInfo ?? _missing() } set { _deviceInfo = newValue } }
  open var supportsProfiles: Bool = false
  open var supportsProperties: Bool = false
  open var maximumSysExSize: NSNumber = 0
}
open class MIDICISession: NSObject, @unchecked Sendable {
  private var _deviceInfo: MIDICIDeviceInfo?; open var deviceInfo: MIDICIDeviceInfo { get { _deviceInfo ?? _missing() } set { _deviceInfo = newValue } }
  open var maxSysExSize: NSNumber = 0
  open var maxPropertyRequests: NSNumber = 0
  open var supportsProfileCapability: Bool = false
  open var supportsPropertyCapability: Bool = false
}
open class MIDICIProfile: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var profileID: Data = Data()
  public convenience init(data: Data) { self.init() }
  public convenience init(data: Data, name: String) { self.init(); self.name = name }
}
open class MIDICIProfileState: NSObject, @unchecked Sendable {
  open var enabledProfiles: [MIDICIProfile] = []
  open var disabledProfiles: [MIDICIProfile] = []
  public convenience init(enabledProfiles: [MIDICIProfile], disabledProfiles: [MIDICIProfile]) { self.init(); self.enabledProfiles = enabledProfiles; self.disabledProfiles = disabledProfiles }
}
open class MIDICIResponder: NSObject, @unchecked Sendable {
  private var _profileDelegate: (any MIDICIProfileResponderDelegate)?; open var profileDelegate: any MIDICIProfileResponderDelegate { get { _profileDelegate ?? _missing() } set { _profileDelegate = newValue } }
  private var _deviceInfo: MIDICIDeviceInfo?; open var deviceInfo: MIDICIDeviceInfo { get { _deviceInfo ?? _missing() } set { _deviceInfo = newValue } }
  public convenience init(deviceInfo: MIDICIDeviceInfo, profileDelegate: any MIDICIProfileResponderDelegate, profileStates: [MIDICIProfileState], supportProperties: Bool) { self.init(); self.deviceInfo = deviceInfo; self.profileDelegate = profileDelegate }
  open func start() -> Bool { false }
  open func stop() {  }
}
public protocol MIDICIProfileResponderDelegate: NSObjectProtocol {
}
extension MIDICIProfileResponderDelegate {
}
public struct MIDICIDeviceIdentification: @unchecked Sendable {
  private var _manufacturer: (UInt8, UInt8, UInt8)?; public var manufacturer: (UInt8, UInt8, UInt8) { get { _manufacturer ?? _missing() } set { _manufacturer = newValue } }
  private var _modelNumber: (UInt8, UInt8)?; public var modelNumber: (UInt8, UInt8) { get { _modelNumber ?? _missing() } set { _modelNumber = newValue } }
  private var _family: (UInt8, UInt8)?; public var family: (UInt8, UInt8) { get { _family ?? _missing() } set { _family = newValue } }
  private var _revisionLevel: (UInt8, UInt8, UInt8, UInt8)?; public var revisionLevel: (UInt8, UInt8, UInt8, UInt8) { get { _revisionLevel ?? _missing() } set { _revisionLevel = newValue } }
  private var _reserved: (UInt8, UInt8, UInt8, UInt8, UInt8)?; public var reserved: (UInt8, UInt8, UInt8, UInt8, UInt8) { get { _reserved ?? _missing() } set { _reserved = newValue } }
  public init() {  }
  public init(manufacturer: (UInt8, UInt8, UInt8), family: (UInt8, UInt8), modelNumber: (UInt8, UInt8), revisionLevel: (UInt8, UInt8, UInt8, UInt8), reserved: (UInt8, UInt8, UInt8, UInt8, UInt8)) { self.manufacturer = manufacturer; self.family = family; self.modelNumber = modelNumber; self.revisionLevel = revisionLevel; self.reserved = reserved }
}
open class MIDICIDeviceInfo: NSObject, @unchecked Sendable {
  open var manufacturerID: Data = Data()
  open var family: Data = Data()
  open var modelNumber: Data = Data()
  open var revisionLevel: Data = Data()
}
public struct MIDI2DeviceManufacturer: @unchecked Sendable {
  private var _sysExIDByte: (UInt8, UInt8, UInt8)?; public var sysExIDByte: (UInt8, UInt8, UInt8) { get { _sysExIDByte ?? _missing() } set { _sysExIDByte = newValue } }
  public init() {  }
  public init(sysExIDByte: (UInt8, UInt8, UInt8)) { self.sysExIDByte = sysExIDByte }
}
public struct MIDI2DeviceRevisionLevel: @unchecked Sendable {
  private var _revisionLevel: (UInt8, UInt8, UInt8, UInt8)?; public var revisionLevel: (UInt8, UInt8, UInt8, UInt8) { get { _revisionLevel ?? _missing() } set { _revisionLevel = newValue } }
  public init() {  }
  public init(revisionLevel: (UInt8, UInt8, UInt8, UInt8)) { self.revisionLevel = revisionLevel }
}
public struct MIDICIProfileID: @unchecked Sendable {
  private var _manufacturerSpecific: MIDICIProfileIDManufacturerSpecific?; public var manufacturerSpecific: MIDICIProfileIDManufacturerSpecific { get { _manufacturerSpecific ?? _missing() } set { _manufacturerSpecific = newValue } }
  private var _standard: MIDICIProfileIDStandard?; public var standard: MIDICIProfileIDStandard { get { _standard ?? _missing() } set { _standard = newValue } }
  public init() {  }
  public init(manufacturerSpecific: MIDICIProfileIDManufacturerSpecific) { self.manufacturerSpecific = manufacturerSpecific }
  public init(standard: MIDICIProfileIDStandard) { self.standard = standard }
}
public struct MIDICIProfileIDManufacturerSpecific: @unchecked Sendable {
  public init() {  }
}
public struct MIDICIProfileIDStandard: @unchecked Sendable {
  public init() {  }
}
public struct MIDICICategoryOptions: Hashable, @unchecked Sendable {
}
public enum MIDICIDeviceType: UInt8, Sendable {
  case legacyMIDI1
  case unknown
  case usbMIDI
  case virtual
}
public enum MIDICIProfileType: UInt8, Sendable {
  case functionBlock
  case group
  case multichannel
  case singleChannel
}
public struct MIDIPerNoteManagementOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let detach = MIDIPerNoteManagementOptions(rawValue: 1 << 0)
  public static let reset = MIDIPerNoteManagementOptions(rawValue: 1 << 1)
}
public struct MIDIProgramChangeOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let bankValid = MIDIProgramChangeOptions(rawValue: 1 << 0)
}
public enum MIDIUMPCIObjectBackingType: UInt8, Sendable {
  case driverDevice
  case unknown
  case usbMIDI
  case virtual
}
public struct MIDIUMPProtocolOptions: Hashable, @unchecked Sendable {
}
extension MIDICIDeviceManager { public struct DictionaryKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let deviceObject = DictionaryKey(rawValue: "deviceObject")
  public static let profileObject = DictionaryKey(rawValue: "profileObject")
} }
public struct MIDICIPropertyExchangeRequestID: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let badRequestID = MIDICIPropertyExchangeRequestID(rawValue: 1 << 0)
}
extension MIDIUMPEndpointManager { public struct DictionaryKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let endpointObject = DictionaryKey(rawValue: "endpointObject")
  public static let functionBlockObject = DictionaryKey(rawValue: "functionBlockObject")
} }
open class MIDI2DeviceInfo: NSObject, @unchecked Sendable {
  private var _manufacturerID: MIDI2DeviceManufacturer?; open var manufacturerID: MIDI2DeviceManufacturer { get { _manufacturerID ?? _missing() } set { _manufacturerID = newValue } }
  private var _revisionLevel: MIDI2DeviceRevisionLevel?; open var revisionLevel: MIDI2DeviceRevisionLevel { get { _revisionLevel ?? _missing() } set { _revisionLevel = newValue } }
}
open class MIDICIDevice: NSObject, @unchecked Sendable {
  private var _deviceInfo: MIDI2DeviceInfo?; open var deviceInfo: MIDI2DeviceInfo { get { _deviceInfo ?? _missing() } set { _deviceInfo = newValue } }
  open var deviceType: MIDICIDeviceType = .unknown
  open var maxPropertyExchangeRequests: Int = 0
  open var maxSysExSize: Int = 0
  open var profiles: [MIDIUMPCIProfile] = []
  open var supportsProcessInquiry: Bool = false
  open var supportsProfileConfiguration: Bool = false
  open var supportsPropertyExchange: Bool = false
  open var supportsProtocolNegotiation: Bool = false
}
open class MIDICIDeviceManager: NSObject, @unchecked Sendable {
  open var discoveredCIDevices: [MIDICIDevice] = []
  public static var deviceWasAddedNotification: NSNotification.Name { _missing() }
  public static var deviceWasRemovedNotification: NSNotification.Name { _missing() }
  public static var profileWasRemovedNotification: NSNotification.Name { _missing() }
  public static var profileWasUpdatedNotification: NSNotification.Name { _missing() }
  public static let shared: MIDICIDeviceManager = MIDICIDeviceManager()
}
open class MIDIUMPCIProfile: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var name: String = ""
  private var _profileID: MIDICIProfileID?; open var profileID: MIDICIProfileID { get { _profileID ?? _missing() } set { _profileID = newValue } }
  open var profileType: MIDICIProfileType = .functionBlock
}
open class MIDIUMPEndpoint: NSObject, @unchecked Sendable {
  private var _deviceInfo: MIDI2DeviceInfo?; open var deviceInfo: MIDI2DeviceInfo { get { _deviceInfo ?? _missing() } set { _deviceInfo = newValue } }
  open var endpointType: MIDIUMPCIObjectBackingType = .unknown
  open var functionBlocks: [MIDIUMPFunctionBlock] = []
  open var hasJRTSReceiveCapability: Bool = false
  open var hasJRTSTransmitCapability: Bool = false
  open var hasStaticFunctionBlocks: Bool = false
  open var name: String = ""
  open var productInstanceID: String = ""
  private var _supportedMIDIProtocols: MIDIUMPProtocolOptions?; open var supportedMIDIProtocols: MIDIUMPProtocolOptions { get { _supportedMIDIProtocols ?? _missing() } set { _supportedMIDIProtocols = newValue } }
}
open class MIDIUMPEndpointManager: NSObject, @unchecked Sendable {
  open var umpEndpoints: [MIDIUMPEndpoint] = []
  public static let shared: MIDIUMPEndpointManager = MIDIUMPEndpointManager()
  public static var endpointWasAddedNotification: NSNotification.Name { _missing() }
  public static var endpointWasRemovedNotification: NSNotification.Name { _missing() }
  public static var endpointWasUpdatedNotification: NSNotification.Name { _missing() }
  public static var functionBlockWasUpdatedNotification: NSNotification.Name { _missing() }
}
open class MIDIUMPFunctionBlock: NSObject, @unchecked Sendable {
  open var direction: MIDIUMPFunctionBlockDirection = .unknown
  open var isEnabled: Bool = false
  open var maxSysEx8Streams: UInt8 = 0
  open var midi1Info: MIDIUMPFunctionBlockMIDI1Info = .notMIDI1
  open var midiCIDevice: MIDICIDevice? = nil
  open var name: String = ""
  open var uiHint: MIDIUMPFunctionBlockUIHint = .unknown
  open var umpEndpoint: MIDIUMPEndpoint? = nil
}
open class MIDIUMPMutableEndpoint: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var mutableFunctionBlocks: [MIDIUMPMutableFunctionBlock] = []
  open func registerFunctionBlocks(_ a: [MIDIUMPMutableFunctionBlock], markAsStatic: Bool) throws { throw _unavailable() }
  open func setEnabled(_ a: Bool) throws { throw _unavailable() }
  open func setName(_ a: String) throws { throw _unavailable() }
}
open class MIDIUMPMutableFunctionBlock: NSObject, @unchecked Sendable {
  open var umpEndpoint: MIDIUMPMutableEndpoint? = nil
  open func setEnabled(_ a: Bool) throws { throw _unavailable() }
  open func setName(_ a: String) throws { throw _unavailable() }
}
public let kMIDIObjectType_ExternalMask: MIDIObjectType = .other
nonisolated(unsafe) public let kMIDIPropertyName: CFString = "name"
nonisolated(unsafe) public let kMIDIPropertyModel: CFString = "model"
nonisolated(unsafe) public let kMIDIPropertyManufacturer: CFString = "manufacturer"
nonisolated(unsafe) public let kMIDIPropertyUniqueID: CFString = "uniqueID"
nonisolated(unsafe) public let kMIDIPropertyDeviceID: CFString = "deviceID"
nonisolated(unsafe) public let kMIDIPropertySupportsMMC: CFString = "supportsMMC"
nonisolated(unsafe) public let kMIDIPropertySupportsGeneralMIDI: CFString = "supportsGeneralMIDI"
nonisolated(unsafe) public let kMIDIPropertySupportsShowControl: CFString = "supportsShowControl"
nonisolated(unsafe) public let kMIDIPropertyNameConfigurationDictionary: CFString = "nameConfigurationDictionary"
nonisolated(unsafe) public let kMIDIPropertyMaxSysExSpeed: CFString = "maxSysExSpeed"
nonisolated(unsafe) public let kMIDIPropertyDriverDeviceEditorApp: CFString = "driverDeviceEditorApp"
nonisolated(unsafe) public let kMIDIPropertyNameConfiguration: CFString = "nameConfiguration"
nonisolated(unsafe) public let kMIDIPropertyImage: CFString = "image"
nonisolated(unsafe) public let kMIDIPropertyDisplayName: CFString = "displayName"
nonisolated(unsafe) public let kMIDIPropertyPanDisruptsStereo: CFString = "panDisruptsStereo"
nonisolated(unsafe) public let kMIDIPropertyProtocolID: CFString = "protocol"
nonisolated(unsafe) public let kMIDIPropertyTransmitsMTC: CFString = "transmitsMTC"
nonisolated(unsafe) public let kMIDIPropertyReceivesMTC: CFString = "receivesMTC"
nonisolated(unsafe) public let kMIDIPropertyTransmitsClock: CFString = "transmitsClock"
nonisolated(unsafe) public let kMIDIPropertyReceivesClock: CFString = "receivesClock"
nonisolated(unsafe) public let kMIDIPropertyAdvanceScheduleTimeMuSec: CFString = "scheduleAheadMuSec"
nonisolated(unsafe) public let kMIDIPropertyIsMixer: CFString = "isMixer"
nonisolated(unsafe) public let kMIDIPropertyIsSampler: CFString = "isSampler"
nonisolated(unsafe) public let kMIDIPropertyIsEffectUnit: CFString = "isEffectUnit"
nonisolated(unsafe) public let kMIDIPropertyIsDrumMachine: CFString = "isDrumMachine"
nonisolated(unsafe) public let kMIDIPropertyOffline: CFString = "offline"
nonisolated(unsafe) public let kMIDIPropertyPrivate: CFString = "private"
nonisolated(unsafe) public let kMIDIPropertyDriverOwner: CFString = "driver"
nonisolated(unsafe) public let kMIDIPropertyDriverVersion: CFString = "driverVersion"
nonisolated(unsafe) public let kMIDIPropertyCanRoute: CFString = "canRoute"
nonisolated(unsafe) public let kMIDIPropertyIsBroadcast: CFString = "isBroadcast"
nonisolated(unsafe) public let kMIDIPropertyConnectionUniqueID: CFString = "connectionUniqueID"
nonisolated(unsafe) public let kMIDIPropertyIsEmbeddedEntity: CFString = "isEmbeddedEntity"
nonisolated(unsafe) public let kMIDIPropertySingleRealtimeEntity: CFString = "singleRealtimeEntity"
nonisolated(unsafe) public let kMIDIPropertyReceiveChannels: CFString = "receiveChannels"
nonisolated(unsafe) public let kMIDIPropertyTransmitChannels: CFString = "transmitChannels"
nonisolated(unsafe) public let kMIDIPropertyMaxReceiveChannels: CFString = "maxReceiveChannels"
nonisolated(unsafe) public let kMIDIPropertyMaxTransmitChannels: CFString = "maxTransmitChannels"
nonisolated(unsafe) public let kMIDIPropertyReceivesBankSelectLSB: CFString = "receivesBankSelectLSB"
nonisolated(unsafe) public let kMIDIPropertyReceivesBankSelectMSB: CFString = "receivesBankSelectMSB"
nonisolated(unsafe) public let kMIDIPropertyTransmitsBankSelectLSB: CFString = "transmitsBankSelectLSB"
nonisolated(unsafe) public let kMIDIPropertyTransmitsBankSelectMSB: CFString = "transmitsBankSelectMSB"
nonisolated(unsafe) public let kMIDIPropertyReceivesNotes: CFString = "receivesNotes"
nonisolated(unsafe) public let kMIDIPropertyTransmitsNotes: CFString = "transmitsNotes"
nonisolated(unsafe) public let kMIDIPropertyReceivesProgramChanges: CFString = "receivesProgramChanges"
nonisolated(unsafe) public let kMIDIPropertyTransmitsProgramChanges: CFString = "transmitsProgramChanges"
public let MIDINetworkBonjourServiceType: String = "_apple-midi._udp"
public let MIDINetworkNotificationContactsDidChange: String = "MIDINetworkNotificationContactsDidChange"
public let MIDINetworkNotificationSessionDidChange: String = "MIDINetworkNotificationSessionDidChange"
nonisolated(unsafe) public let kMIDIDriverPropertyUsesSerial: CFString = "kMIDIDriverPropertyUsesSerial"
nonisolated(unsafe) public let kMIDIPropertyAssociatedEndpoint: CFString = "associatedEndpoint"
nonisolated(unsafe) public let kMIDIPropertyUMPActiveGroupBitmap: CFString = "UMPActiveGroupBitmap"
nonisolated(unsafe) public let kMIDIPropertyUMPCanTransmitGroupless: CFString = "UMPCanTransmitGroupless"
public let kMIDINoteAttributeManufacturerSpecific: Int = 0
public let kMIDINoteAttributeNone: Int = 0
public let kMIDINoteAttributePitch: Int = 0
public let kMIDINoteAttributeProfileSpecific: Int = 0
