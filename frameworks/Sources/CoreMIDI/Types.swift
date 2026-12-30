@_exported import Foundation
import CoreFoundation

public typealias MIDIObjectRef = UInt32
public typealias MIDIClientRef = MIDIObjectRef
public typealias MIDIPortRef = MIDIObjectRef
public typealias MIDIDeviceRef = MIDIObjectRef
public typealias MIDIEntityRef = MIDIObjectRef
public typealias MIDIEndpointRef = MIDIObjectRef
public typealias MIDIThruConnectionRef = MIDIObjectRef
public typealias MIDIDeviceListRef = MIDIObjectRef
public typealias MIDISetupRef = MIDIObjectRef
public typealias MIDIUniqueID = Int32
public typealias MIDITimeStamp = UInt64
public typealias MIDIMessage_32 = UInt32
public typealias MIDIChannelNumber = UInt8
public typealias MIDIUInteger2 = UInt8
public typealias MIDIUInteger4 = UInt8
public typealias MIDIUInteger7 = UInt8
public typealias MIDIUInteger14 = UInt16
public typealias MIDIUInteger28 = UInt32
public typealias MIDIUMPGroupNumber = MIDIUInteger4
public typealias MIDIUMPFunctionBlockID = MIDIUInteger7
public typealias MIDICIDeviceID = MIDIUInteger7
public typealias MIDICIMUID = MIDIUInteger28
public typealias MIDICIInitiatiorMUID = NSNumber
public typealias CFPropertyList = AnyObject
public let kMIDIUInteger2Max: MIDIUInteger2 = 3, kMIDIUInteger4Max: MIDIUInteger4 = 15, kMIDIUInteger7Max: MIDIUInteger7 = 127, kMIDIUInteger14Max: MIDIUInteger14 = 0x3FFF, kMIDIUInteger28Max: MIDIUInteger28 = 0xFFF_FFFF
public let kMIDIDeviceIDUMPGroup: MIDICIDeviceID = 0x7E, kMIDIDeviceIDFunctionBlock: MIDICIDeviceID = 0x7F, kMIDI1UPMaxSysexSize: UInt8 = 6, kMIDIInvalidUniqueID: MIDIUniqueID = 0, kMIDIThruConnection_MaxEndpoints = 8, MIDIChannelsWholePort: MIDIChannelNumber = 0x7F

// In C these are function pointers. Swift's own functions fit wherever a closure or a function's name is passed.
public typealias MIDINotifyProc = (UnsafePointer<MIDINotification>, UnsafeMutableRawPointer?) -> Void
public typealias MIDINotifyBlock = (UnsafePointer<MIDINotification>) -> Void
public typealias MIDIReadProc = (UnsafePointer<MIDIPacketList>, UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias MIDIReadBlock = (UnsafePointer<MIDIPacketList>, UnsafeMutableRawPointer?) -> Void
public typealias MIDIReceiveBlock = (UnsafePointer<MIDIEventList>, UnsafeMutableRawPointer?) -> Void
public typealias MIDICompletionProc = (UnsafeMutablePointer<MIDISysexSendRequest>) -> Void
public typealias MIDICompletionProcUMP = (UnsafeMutablePointer<MIDISysexSendRequestUMP>) -> Void
public typealias MIDIEventVisitor = (UnsafeMutableRawPointer?, MIDITimeStamp, MIDIUniversalMessage) -> Void

public let kMIDIInvalidClient: OSStatus = -10830, kMIDIInvalidPort: OSStatus = -10831, kMIDIWrongEndpointType: OSStatus = -10832, kMIDINoConnection: OSStatus = -10833, kMIDIUnknownEndpoint: OSStatus = -10834, kMIDIUnknownProperty: OSStatus = -10835, kMIDIWrongPropertyType: OSStatus = -10836, kMIDINoCurrentSetup: OSStatus = -10837, kMIDIMessageSendErr: OSStatus = -10838, kMIDIServerStartErr: OSStatus = -10839, kMIDISetupFormatErr: OSStatus = -10840, kMIDIWrongThread: OSStatus = -10841, kMIDIObjectNotFound: OSStatus = -10842, kMIDIIDNotUnique: OSStatus = -10843, kMIDINotPermitted: OSStatus = -10844, kMIDIUnknownError: OSStatus = -10845

public enum MIDIProtocolID: Int32, Sendable { case _1_0 = 1, _2_0 = 2 }
public enum MIDIObjectType: Int32, Sendable { case other = -1, device = 0, entity, source, destination, externalDevice = 0x10, externalEntity, externalSource, externalDestination }
public enum MIDINotificationMessageID: Int32, Sendable { case msgSetupChanged = 1, msgObjectAdded, msgObjectRemoved, msgPropertyChanged, msgThruConnectionsChanged, msgSerialPortOwnerChanged, msgIOError, msgInternalStart = 0x1000 }
public enum MIDIMessageType: UInt32, Sendable { case utility = 0, system, channelVoice1, sysEx, channelVoice2, data128, flexData = 0xD, unknownF = 0xF, invalid = 0xFF; public static var stream: MIDIMessageType { .unknownF } }
public enum MIDICVStatus: UInt32, Sendable { case registeredPNC = 0, assignablePNC, registeredControl, assignableControl, relRegisteredControl, relAssignableControl, perNotePitchBend, noteOff = 8, noteOn, polyPressure, controlChange, programChange, channelPressure, pitchBend, perNoteMgmt }
public enum MIDISystemStatus: UInt32, Sendable { case statusStartOfExclusive = 0xF0, statusMTC, statusSongPosPointer, statusSongSelect, statusTuneRequest = 0xF6, statusEndOfExclusive, statusTimingClock, statusStart = 0xFA, statusContinue, statusStop, statusActiveSending = 0xFE, statusSystemReset; public static var statusActiveSensing: MIDISystemStatus { .statusActiveSending } }
public enum MIDISysExStatus: UInt32, Sendable { case complete = 0, start, `continue`, end, mixedDataSetHeader = 8, mixedDataSetPayload }
public enum MIDIUtilityStatus: UInt32, Sendable { case NOOP = 0, jitterReductionClock, jitterReductionTimestamp, deltaClockstampTicksPerQuarterNote, ticksSinceLastEvent }
public enum MIDINoteAttribute: UInt8, Sendable { case none = 0, manufacturerSpecific, profileSpecific, pitch }
public enum MIDITransformType: UInt16, Sendable { case none = 0, filterOut, mapControl, add = 8, scale, minValue, maxValue, mapValue }
public enum MIDITransformControlType: UInt8, Sendable { case controlType_7Bit = 0, controlType_14Bit, controlType_7BitRPN, controlType_14BitRPN, controlType_7BitNRPN, controlType_14BitNRPN }
public enum UMPStreamMessageFormat: UInt8, Sendable { case complete = 0, start, continuing, end }
public enum UMPStreamMessageStatus: UInt32, Sendable { case endpointDiscovery = 0, endpointInfoNotification, deviceIdentityNotification, endpointNameNotification, productInstanceIDNotification, streamConfigurationRequest, streamConfigurationNotification, functionBlockDiscovery = 0x10, functionBlockInfoNotification, functionBlockNameNotification, startOfClip = 0x20, endOfClip }
public enum MIDIUMPFunctionBlockUIHint: Int32, Sendable { case unknown = 0, receiver, sender, senderReceiver }
public enum MIDIUMPFunctionBlockDirection: Int32, Sendable { case unknown = 0, input, output, bidirectional }
public enum MIDIUMPFunctionBlockMIDI1Info: Int32, Sendable { case notMIDI1 = 0, unrestrictedBandwidth, restrictedBandwidth }

public struct MIDINotification: @unchecked Sendable {
  public var messageID: MIDINotificationMessageID = .msgSetupChanged, messageSize: UInt32 = 8
  public init() {}
  public init(messageID: MIDINotificationMessageID, messageSize: UInt32) { self.messageID = messageID; self.messageSize = messageSize }
}
public struct MIDIObjectAddRemoveNotification: @unchecked Sendable {
  public var messageID: MIDINotificationMessageID = .msgObjectAdded, messageSize: UInt32 = 0, parent: MIDIObjectRef = 0, parentType: MIDIObjectType = .other, child: MIDIObjectRef = 0, childType: MIDIObjectType = .other
  public init() {}
  public init(messageID: MIDINotificationMessageID, messageSize: UInt32, parent: MIDIObjectRef, parentType: MIDIObjectType, child: MIDIObjectRef, childType: MIDIObjectType) { self.messageID = messageID; self.messageSize = messageSize; self.parent = parent; self.parentType = parentType; self.child = child; self.childType = childType }
}
public struct MIDIObjectPropertyChangeNotification: @unchecked Sendable {
  public var messageID: MIDINotificationMessageID, messageSize: UInt32, object: MIDIObjectRef, objectType: MIDIObjectType, propertyName: Unmanaged<CFString>
  public init(messageID: MIDINotificationMessageID, messageSize: UInt32, object: MIDIObjectRef, objectType: MIDIObjectType, propertyName: Unmanaged<CFString>) { self.messageID = messageID; self.messageSize = messageSize; self.object = object; self.objectType = objectType; self.propertyName = propertyName }
}
public struct MIDIIOErrorNotification: @unchecked Sendable { public var messageID: MIDINotificationMessageID = .msgIOError, messageSize: UInt32 = 0, driverDevice: MIDIDeviceRef = 0, errorCode: OSStatus = 0; public init() {}; public init(messageID: MIDINotificationMessageID, messageSize: UInt32, driverDevice: MIDIDeviceRef, errorCode: OSStatus) { self.messageID = messageID; self.messageSize = messageSize; self.driverDevice = driverDevice; self.errorCode = errorCode } }

public struct MIDISysexSendRequest: @unchecked Sendable {
  public var destination: MIDIEndpointRef, data: UnsafePointer<UInt8>, bytesToSend: UInt32, complete: DarwinBoolean, reserved: (UInt8, UInt8, UInt8), completionProc: MIDICompletionProc, completionRefCon: UnsafeMutableRawPointer?
  public init(destination: MIDIEndpointRef, data: UnsafePointer<UInt8>, bytesToSend: UInt32, complete: DarwinBoolean, reserved: (UInt8, UInt8, UInt8), completionProc: @escaping MIDICompletionProc, completionRefCon: UnsafeMutableRawPointer?) { self.destination = destination; self.data = data; self.bytesToSend = bytesToSend; self.complete = complete; self.reserved = reserved; self.completionProc = completionProc; self.completionRefCon = completionRefCon }
}
public struct MIDISysexSendRequestUMP: @unchecked Sendable {
  public var destination: MIDIEndpointRef, words: UnsafeMutablePointer<UInt32>, wordsToSend: UInt32, complete: DarwinBoolean, completionProc: MIDICompletionProcUMP, completionRefCon: UnsafeMutableRawPointer?
  public init(destination: MIDIEndpointRef, words: UnsafeMutablePointer<UInt32>, wordsToSend: UInt32, complete: DarwinBoolean, completionProc: @escaping MIDICompletionProcUMP, completionRefCon: UnsafeMutableRawPointer?) { self.destination = destination; self.words = words; self.wordsToSend = wordsToSend; self.complete = complete; self.completionProc = completionProc; self.completionRefCon = completionRefCon }
}

// MARK: Thru connections, laid out as in C, because apps pass them as data

public struct MIDITransform: @unchecked Sendable { var kind: UInt16 = 0; public var param: Int16 = 0; public var transform: MIDITransformType { get { .init(rawValue: kind) ?? .none } set { kind = newValue.rawValue } }; public init() {}; public init(transform: MIDITransformType, param: Int16) { kind = transform.rawValue; self.param = param } }
public struct MIDIThruConnectionEndpoint: @unchecked Sendable { public var endpointRef: MIDIEndpointRef = 0, uniqueID: MIDIUniqueID = 0; public init() {}; public init(endpointRef: MIDIEndpointRef, uniqueID: MIDIUniqueID) { self.endpointRef = endpointRef; self.uniqueID = uniqueID } }
public struct MIDIControlTransform: @unchecked Sendable {
  var from: UInt8 = 0, to: UInt8 = 0; public var controlNumber: UInt16 = 0; var kind: UInt16 = 0; public var param: Int16 = 0
  public var controlType: MIDITransformControlType { get { .init(rawValue: from) ?? .controlType_7Bit } set { from = newValue.rawValue } }
  public var remappedControlType: MIDITransformControlType { get { .init(rawValue: to) ?? .controlType_7Bit } set { to = newValue.rawValue } }
  public var transform: MIDITransformType { get { .init(rawValue: kind) ?? .none } set { kind = newValue.rawValue } }
  public init() {}
  public init(controlType: MIDITransformControlType, remappedControlType: MIDITransformControlType, controlNumber: UInt16, transform: MIDITransformType, param: Int16) { from = controlType.rawValue; to = remappedControlType.rawValue; self.controlNumber = controlNumber; kind = transform.rawValue; self.param = param }
}
public struct MIDIThruConnectionParams: @unchecked Sendable {
  public typealias Ends = (MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint, MIDIThruConnectionEndpoint)
  public var version: UInt32 = 0, numSources: UInt32 = 0
  public var sources: Ends = (.init(), .init(), .init(), .init(), .init(), .init(), .init(), .init())
  public var numDestinations: UInt32 = 0
  public var destinations: Ends = (.init(), .init(), .init(), .init(), .init(), .init(), .init(), .init())
  public var channelMap: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) = (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15)
  public var lowVelocity: UInt8 = 0, highVelocity: UInt8 = 0, lowNote: UInt8 = 0, highNote: UInt8 = 127
  public var noteNumber = MIDITransform(), velocity = MIDITransform(), keyPressure = MIDITransform(), channelPressure = MIDITransform(), programChange = MIDITransform(), pitchBend = MIDITransform()
  public var filterOutSysEx: UInt8 = 0, filterOutMTC: UInt8 = 0, filterOutBeatClock: UInt8 = 0, filterOutTuneRequest: UInt8 = 0
  public var reserved2: (UInt8, UInt8, UInt8) = (0, 0, 0), filterOutAllControls: UInt8 = 0, numControlTransforms: UInt16 = 0, numMaps: UInt16 = 0, reserved3: (UInt16, UInt16, UInt16, UInt16) = (0, 0, 0, 0)
  public init() {}
}
/// Linux has none. A C `Boolean`.
public struct DarwinBoolean: ExpressibleByBooleanLiteral, Equatable, CustomStringConvertible, Sendable { var value: UInt8; public init(_ value: Bool) { self.value = value ? 1 : 0 }; public init(booleanLiteral value: Bool) { self.init(value) }; public var boolValue: Bool { value != 0 }; public var description: String { boolValue.description } }
