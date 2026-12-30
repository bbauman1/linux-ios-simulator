import CoreFoundation
import Foundation

// MARK: Making universal MIDI packets, as the MIDI 2.0 documents define them

private func word(_ type: UInt32, _ group: UInt8, _ status: UInt8, _ a: UInt8 = 0, _ b: UInt8 = 0) -> UInt32 { type << 28 | UInt32(group & 15) << 24 | UInt32(status) << 16 | UInt32(a) << 8 | UInt32(b) }
public func MIDI1UPChannelVoiceMessage(_ group: UInt8, _ status: UInt8, _ channel: UInt8, _ data1: UInt8, _ data2: UInt8) -> MIDIMessage_32 { word(2, group, status << 4 | channel & 15, data1 & 127, data2 & 127) }
public func MIDI1UPNoteOff(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ velocity: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 8, channel, note, velocity) }
public func MIDI1UPNoteOn(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ velocity: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 9, channel, note, velocity) }
public func MIDI1UPPolyPressure(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ pressure: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 10, channel, note, pressure) }
public func MIDI1UPControlChange(_ group: UInt8, _ channel: UInt8, _ index: UInt8, _ data: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 11, channel, index, data) }
public func MIDI1UPProgramChange(_ group: UInt8, _ channel: UInt8, _ program: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 12, channel, program, 0) }
public func MIDI1UPChannelPressure(_ group: UInt8, _ channel: UInt8, _ pressure: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 13, channel, pressure, 0) }
public func MIDI1UPPitchBend(_ group: UInt8, _ channel: UInt8, _ low: UInt8, _ high: UInt8) -> MIDIMessage_32 { MIDI1UPChannelVoiceMessage(group, 14, channel, low, high) }
public func MIDI1UPSystemCommon(_ group: UInt8, _ status: UInt8, _ byte1: UInt8, _ byte2: UInt8) -> MIDIMessage_32 { word(1, group, status, byte1, byte2) }
public func MIDI1UPSysEx(_ group: UInt8, _ status: UInt8, _ bytesUsed: UInt8, _ b1: UInt8, _ b2: UInt8, _ b3: UInt8, _ b4: UInt8, _ b5: UInt8, _ b6: UInt8) -> MIDIMessage_64 { .init(word0: word(3, group, status << 4 | bytesUsed & 15, b1, b2), word1: UInt32(b3) << 24 | UInt32(b4) << 16 | UInt32(b5) << 8 | UInt32(b6)) }
public func MIDI1UPSysExArray(_ group: UInt8, _ status: UInt8, _ begin: UnsafePointer<UInt8>!, _ end: UnsafePointer<UInt8>!) -> MIDIMessage_64 { let count = min(6, max(0, begin.distance(to: end))), at = { (i: Int) -> UInt8 in i < count ? begin[i] : 0 }; return MIDI1UPSysEx(group, status, UInt8(count), at(0), at(1), at(2), at(3), at(4), at(5)) }
public func MIDIMessageTypeForUPWord(_ word: UInt32) -> MIDIMessageType { .init(rawValue: word >> 28) ?? .invalid }
public func MIDI2ChannelVoiceMessage(_ group: UInt8, _ status: UInt8, _ channel: UInt8, _ index: UInt16, _ value: UInt32) -> MIDIMessage_64 { .init(word0: word(4, group, status << 4 | channel & 15, UInt8(index >> 8), UInt8(index & 255)), word1: value) }
private func voice(_ group: UInt8, _ status: UInt8, _ channel: UInt8, _ a: UInt8, _ b: UInt8, _ value: UInt32) -> MIDIMessage_64 { MIDI2ChannelVoiceMessage(group, status, channel, UInt16(a) << 8 | UInt16(b), value) }
public func MIDI2NoteOn(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ attributeType: UInt8, _ attribute: UInt16, _ velocity: UInt16) -> MIDIMessage_64 { voice(group, 9, channel, note & 127, attributeType, UInt32(velocity) << 16 | UInt32(attribute)) }
public func MIDI2NoteOff(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ attributeType: UInt8, _ attribute: UInt16, _ velocity: UInt16) -> MIDIMessage_64 { voice(group, 8, channel, note & 127, attributeType, UInt32(velocity) << 16 | UInt32(attribute)) }
public func MIDI2PolyPressure(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 10, channel, note, 0, value) }
public func MIDI2RegisteredPNC(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 0, channel, note, index, value) }
public func MIDI2AssignablePNC(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 1, channel, note, index, value) }
public func MIDI2RegisteredControl(_ group: UInt8, _ channel: UInt8, _ bank: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 2, channel, bank, index, value) }
public func MIDI2AssignableControl(_ group: UInt8, _ channel: UInt8, _ bank: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 3, channel, bank, index, value) }
public func MIDI2RelRegisteredControl(_ group: UInt8, _ channel: UInt8, _ bank: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 4, channel, bank, index, value) }
public func MIDI2RelAssignableControl(_ group: UInt8, _ channel: UInt8, _ bank: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 5, channel, bank, index, value) }
public func MIDI2PerNotePitchBend(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 6, channel, note, 0, value) }
public func MIDI2PerNoteManagment(_ group: UInt8, _ channel: UInt8, _ note: UInt8, _ detach: Bool, _ reset: Bool) -> MIDIMessage_64 { voice(group, 15, channel, note, (detach ? 2 : 0) | (reset ? 1 : 0), 0) }
public func MIDI2ControlChange(_ group: UInt8, _ channel: UInt8, _ index: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 11, channel, index, 0, value) }
public func MIDI2ProgramChange(_ group: UInt8, _ channel: UInt8, _ bankIsValid: Bool, _ program: UInt8, _ bankHigh: UInt8, _ bankLow: UInt8) -> MIDIMessage_64 { voice(group, 12, channel, 0, bankIsValid ? 1 : 0, UInt32(program) << 24 | (bankIsValid ? UInt32(bankHigh) << 8 | UInt32(bankLow) : 0)) }
public func MIDI2ChannelPressure(_ group: UInt8, _ channel: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 13, channel, 0, 0, value) }
public func MIDI2PitchBend(_ group: UInt8, _ channel: UInt8, _ value: UInt32) -> MIDIMessage_64 { voice(group, 14, channel, 0, 0, value) }

public func MIDINoOpMessage() -> MIDIMessage_32 { 0 }
public func MIDIJitterReductionClockMessage(_ time: UInt16) -> MIDIMessage_32 { 1 << 20 | UInt32(time) }
public func MIDIJitterReductionTimestampMessage(_ time: UInt16) -> MIDIMessage_32 { 2 << 20 | UInt32(time) }
public func MIDIDeltaClockstampTicksPerQuarterNoteMessage(_ ticks: UInt16) -> MIDIMessage_32 { 3 << 20 | UInt32(ticks) }
public func MIDITicksSinceLastEventMessage(_ ticks: UInt32) -> MIDIMessage_32 { 4 << 20 | ticks & 0xFFFFF }
public func MIDI2StreamMessage(_ format: UMPStreamMessageFormat, _ status: UMPStreamMessageStatus, _ data: UInt16, _ word1: UInt32, _ word2: UInt32, _ word3: UInt32) -> MIDIMessage_128 { .init(word0: 0xF << 28 | UInt32(format.rawValue) << 26 | status.rawValue << 16 | UInt32(data), word1: word1, word2: word2, word3: word3) }
/// Up to 14 bytes after the status
public func MIDI2StreamMessageFromData(_ format: UMPStreamMessageFormat, _ status: UMPStreamMessageStatus, _ bytes: UnsafePointer<UInt8>!, _ length: Int) -> MIDIMessage_128 { stream(format, status, (0..<min(14, length)).map { bytes[$0] }) }
private func stream(_ format: UMPStreamMessageFormat, _ status: UMPStreamMessageStatus, _ bytes: [UInt8]) -> MIDIMessage_128 { let all = bytes + Array(repeating: 0, count: 14 - bytes.count), four = { (i: Int) in UInt32(all[i]) << 24 | UInt32(all[i + 1]) << 16 | UInt32(all[i + 2]) << 8 | UInt32(all[i + 3]) }; return MIDI2StreamMessage(format, status, UInt16(all[0]) << 8 | UInt16(all[1]), four(2), four(6), four(10)) }
private func bits(_ all: Bool...) -> UInt32 { all.reduce(0) { $0 << 1 | ($1 ? 1 : 0) } }
public func MIDI2EndpointDiscoveryMessage(_ major: UInt8, _ minor: UInt8, _ info: Bool, _ identity: Bool, _ name: Bool, _ product: Bool, _ configuration: Bool) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .endpointDiscovery, UInt16(major) << 8 | UInt16(minor), bits(configuration, product, name, identity, info), 0, 0) }
public func MIDI2EndpointInfoNotificationMessage(_ major: UInt8, _ minor: UInt8, _ isStatic: Bool, _ blocks: UInt8, _ midi2: Bool, _ midi1: Bool, _ receivesJR: Bool, _ transmitsJR: Bool) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .endpointInfoNotification, UInt16(major) << 8 | UInt16(minor), (isStatic ? 1 << 31 : 0) | UInt32(blocks & 127) << 24 | bits(midi2, midi1) << 8 | bits(receivesJR, transmitsJR), 0, 0) }
public func MIDI2EndpointDeviceIdentityNotificationMessage(_ id1: MIDIUInteger7, _ id2: MIDIUInteger7, _ id3: MIDIUInteger7, _ family: MIDIUInteger14, _ model: MIDIUInteger14, _ revision: MIDIUInteger28) -> MIDIMessage_128 { let two = { (value: UInt16) in UInt32(value & 127) << 8 | UInt32(value >> 7 & 127) }; return MIDI2StreamMessage(.complete, .deviceIdentityNotification, 0, UInt32(id1) << 16 | UInt32(id2) << 8 | UInt32(id3), two(family) << 16 | two(model), (revision & 127) << 24 | (revision >> 7 & 127) << 16 | (revision >> 14 & 127) << 8 | revision >> 21 & 127) }
public func MIDI2EndpointNameNotificationMessage(_ format: UMPStreamMessageFormat, _ text: UnsafePointer<CChar>!, _ length: Int) -> MIDIMessage_128 { stream(format, .endpointNameNotification, (0..<min(14, length)).map { UInt8(bitPattern: text[$0]) }) }
public func MIDI2EndpointProductInstanceIDNotificationMessage(_ format: UMPStreamMessageFormat, _ text: UnsafePointer<CChar>!, _ length: Int) -> MIDIMessage_128 { stream(format, .productInstanceIDNotification, (0..<min(14, length)).map { UInt8(bitPattern: text[$0]) }) }
public func MIDI2StreamConfigurationRequestMessage(_ kind: UInt8, _ receivesJR: Bool, _ transmitsJR: Bool) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .streamConfigurationRequest, UInt16(kind) << 8 | UInt16(bits(receivesJR, transmitsJR)), 0, 0, 0) }
public func MIDI2StreamConfigurationNotificationMessage(_ kind: UInt8, _ receivesJR: Bool, _ transmitsJR: Bool) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .streamConfigurationNotification, UInt16(kind) << 8 | UInt16(bits(receivesJR, transmitsJR)), 0, 0, 0) }
public func MIDI2FunctionBlockDiscoveryMessage(_ block: UInt8, _ info: Bool, _ name: Bool) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .functionBlockDiscovery, UInt16(block) << 8 | UInt16(bits(name, info)), 0, 0, 0) }
public func MIDI2FunctionBlockInfoNotificationMessage(_ active: Bool, _ block: MIDIUInteger7, _ hint: MIDIUMPFunctionBlockUIHint, _ midi1: MIDIUMPFunctionBlockMIDI1Info, _ direction: MIDIUMPFunctionBlockDirection, _ firstGroup: UInt8, _ groups: UInt8, _ version: UInt8, _ streams: UInt8) -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .functionBlockInfoNotification, (active ? 1 << 15 : 0) | UInt16(block & 127) << 8 | UInt16(hint.rawValue) << 4 | UInt16(midi1.rawValue) << 2 | UInt16(direction.rawValue), UInt32(firstGroup) << 24 | UInt32(groups) << 16 | UInt32(version) << 8 | UInt32(streams), 0, 0) }
public func MIDI2FunctionBlockNameNotificationMessage(_ format: UMPStreamMessageFormat, _ block: UInt8, _ text: UnsafePointer<CChar>!, _ length: Int) -> MIDIMessage_128 { stream(format, .functionBlockNameNotification, [block] + (0..<min(13, length)).map { UInt8(bitPattern: text[$0]) }) }
public func MIDI2StartOfClipMessage() -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .startOfClip, 0, 0, 0, 0) }
public func MIDI2EndOfClipMessage() -> MIDIMessage_128 { MIDI2StreamMessage(.complete, .endOfClip, 0, 0, 0, 0) }
public func MIDI2FlexDataMessage(_ group: MIDIUInteger4, _ format: MIDIUInteger2, _ address: MIDIUInteger2, _ channel: MIDIUInteger4, _ bank: UInt8, _ status: UInt8, _ word1: UInt32, _ word2: UInt32, _ word3: UInt32) -> MIDIMessage_128 { .init(word0: word(0xD, group, format << 6 | (address & 3) << 4 | channel & 15, bank, status), word1: word1, word2: word2, word3: word3) }

// MARK: Reading them

/// How many words a message takes, by its type
func length(_ word: UInt32) -> Int { [1, 1, 1, 2, 2, 4, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4][Int(word >> 28)] }
func messages(_ words: some Collection<UInt32>) -> [[UInt32]] { var all: [[UInt32]] = [], rest = Array(words)[...]; while let first = rest.first { all.append(Array(rest.prefix(length(first)))); rest = rest.dropFirst(length(first)) }; return all }

/// One message, of the kinds that `type` names. In C this is a union; here each kind reads the words.
public struct MIDIUniversalMessage: @unchecked Sendable {
  public var type: MIDIMessageType, group: UInt8, reserved: (UInt8, UInt8, UInt8) = (0, 0, 0); let words: [UInt32]
  init(_ words: [UInt32]) { self.words = words; type = MIDIMessageTypeForUPWord(words[0]); group = [0, 15].contains(words[0] >> 28) ? 0 : UInt8(words[0] >> 24 & 15) }
  public init() { self.init([0]) }
  private func byte(_ i: Int) -> UInt8 { i / 4 < words.count ? UInt8(truncatingIfNeeded: words[i / 4] >> (24 - i % 4 * 8)) : 0 }
  public struct ChannelVoice1 { public var status: MIDICVStatus, channel: UInt8, note: (number: UInt8, velocity: UInt8), polyPressure: (noteNumber: UInt8, pressure: UInt8), controlChange: (index: UInt8, data: UInt8), program: UInt8, channelPressure: UInt8, pitchBend: UInt16 }
  public var channelVoice1: ChannelVoice1 { let a = byte(2), b = byte(3); return .init(status: MIDICVStatus(rawValue: UInt32(byte(1) >> 4)) ?? .noteOff, channel: byte(1) & 15, note: (a, b), polyPressure: (a, b), controlChange: (a, b), program: a, channelPressure: a, pitchBend: UInt16(b) << 7 | UInt16(a)) }
  public struct System { public var status: MIDISystemStatus, timeCode: UInt8, songPositionPointer: UInt16, songSelect: UInt8 }
  public var system: System { .init(status: MIDISystemStatus(rawValue: UInt32(byte(1))) ?? .statusSystemReset, timeCode: byte(2), songPositionPointer: UInt16(byte(3)) << 7 | UInt16(byte(2)), songSelect: byte(2)) }
  public struct SysEx { public var status: MIDISysExStatus, channel: UInt8, data: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8), reserved: UInt8 }
  public var sysEx: SysEx { .init(status: MIDISysExStatus(rawValue: UInt32(byte(1) >> 4)) ?? .complete, channel: byte(1) & 15, data: (byte(2), byte(3), byte(4), byte(5), byte(6), byte(7)), reserved: 0) }
  public struct ChannelVoice2 { public var status: MIDICVStatus, channel: UInt8, note: (number: UInt8, attributeType: MIDINoteAttribute, velocity: UInt16, attribute: UInt16), polyPressure: (noteNumber: UInt8, reserved: UInt8, pressure: UInt32), controlChange: (index: UInt8, reserved: UInt8, data: UInt32), programChange: (options: MIDIProgramChangeOptions, program: UInt8, reserved: (UInt8, UInt8), bank: UInt16), channelPressure: (data: UInt32, reserved: (UInt8, UInt8)), pitchBend: (data: UInt32, reserved: (UInt8, UInt8)), controller: (bank: UInt8, index: UInt8, data: UInt32), perNotePitchBend: (noteNumber: UInt8, reserved: UInt8, bend: UInt32), perNoteManagement: (note: UInt8, options: MIDIPerNoteManagementOptions, reserved: (UInt8, UInt8, UInt8, UInt8)) }
  public var channelVoice2: ChannelVoice2 { let a = byte(2), b = byte(3), v = words.count > 1 ? words[1] : 0; return .init(status: MIDICVStatus(rawValue: UInt32(byte(1) >> 4)) ?? .noteOff, channel: byte(1) & 15, note: (a, MIDINoteAttribute(rawValue: b) ?? .none, UInt16(v >> 16), UInt16(v & 0xFFFF)), polyPressure: (a, 0, v), controlChange: (a, 0, v), programChange: (.init(rawValue: b), byte(4), (0, 0), UInt16(byte(6)) << 7 | UInt16(byte(7))), channelPressure: (v, (0, 0)), pitchBend: (v, (0, 0)), controller: (a, b, v), perNotePitchBend: (a, 0, v), perNoteManagement: (a, .init(rawValue: b), (0, 0, 0, 0))) }
}
public func MIDIEventListForEachEvent(_ list: UnsafePointer<MIDIEventList>!, _ visitor: MIDIEventVisitor!, _ context: UnsafeMutableRawPointer!) { for packet in list.unsafeSequence() { for message in messages(packet.words()) { visitor(context, packet.pointee.timeStamp, MIDIUniversalMessage(message)) } } }
/// The bytes of the system exclusive messages of one group in a packet
public func MIDIEventPacketSysexBytesForGroup(_ packet: UnsafePointer<MIDIEventPacket>, _ group: UInt8, _ data: UnsafeMutablePointer<Unmanaged<CFData>?>) -> OSStatus { var out: [UInt8] = []; for one in messages(packet.words()) where one[0] >> 28 == 3 && one[0] >> 24 & 15 == UInt32(group) { out += cable(one) }; guard !out.isEmpty else { return kMIDIUnknownError }; data.pointee = .passRetained(NSData(data: Data(out))); return 0 }

// MARK: From one form to another

/// A message of MIDI 1.0 as the bytes on a cable. Parts of system exclusive get F0 and F7 only where it starts and ends.
func cable(_ message: [UInt32]) -> [UInt8] {
  let w = message[0], status = UInt8(w >> 16 & 255), a = UInt8(w >> 8 & 127), b = UInt8(w & 127)
  switch w >> 28 {
  case 1: return [status] + [0xF1: [a], 0xF2: [a, b], 0xF3: [a]][status, default: []]
  case 2: return status >> 4 == 12 || status >> 4 == 13 ? [status, a] : [status, a, b]
  case 3: let count = Int(status & 15), all = (2..<8).map { UInt8(truncatingIfNeeded: message[$0 / 4] >> (24 - $0 % 4 * 8)) }, part = status >> 4; return (part < 2 ? [0xF0] : []) + all.prefix(count) + (part == 0 || part == 3 ? [0xF7] : [])
  default: return []
  }
}
/// Reads bytes, and remembers a system exclusive message that goes on in the next packet
struct ByteReader {
  var inside = false, started = false, held: [UInt8] = []
  private mutating func part(_ last: Bool) -> [UInt32] { let status: UInt8 = last ? (started ? 3 : 0) : (started ? 2 : 1), all = held.withUnsafeBufferPointer { MIDI1UPSysExArray(0, status, $0.baseAddress ?? UnsafePointer(bitPattern: 1)!, ($0.baseAddress ?? UnsafePointer(bitPattern: 1)!) + $0.count) }; started = true; held = []; return [all.word0, all.word1] }
  mutating func words(_ bytes: some Collection<UInt8>) -> [UInt32] {
    var out: [UInt32] = [], rest = Array(bytes)[...]
    while let byte = rest.popFirst() {
      if byte >= 0xF8 { out.append(MIDI1UPSystemCommon(0, byte, 0, 0)); continue }
      if inside { if byte < 0x80 { if held.count == 6 { out += part(false) }; held.append(byte); continue }; out += part(true); inside = false; if byte == 0xF7 { continue } }
      if byte == 0xF0 { inside = true; started = false; held = []; continue }; guard byte >= 0x80, byte != 0xF7 else { continue }
      let count = byte < 0xC0 || byte >= 0xE0 && byte < 0xF0 || byte == 0xF2 ? 2 : byte < 0xE0 || byte == 0xF1 || byte == 0xF3 ? 1 : 0, data = rest.prefix(count); guard data.count == count, data.allSatisfy({ $0 < 0x80 }) else { continue }; rest = rest.dropFirst(count)
      let a = data.first ?? 0, b = count == 2 ? data.last! : 0; out.append(byte < 0xF0 ? MIDI1UPChannelVoiceMessage(0, byte >> 4, byte, a, b) : MIDI1UPSystemCommon(0, byte, a, b))
    }
    if inside, !held.isEmpty { out += part(false) }; return out
  }
}
/// More bits, so that the smallest, middle and largest values stay what they are
func widen(_ value: UInt32, _ from: UInt32, _ to: UInt32) -> UInt32 { let shift = to - from; var out = value << shift; guard value > 1 << (from - 1) else { return out }; let size = from - 1; var again = value & (1 << size - 1); again = shift > size ? again << (shift - size) : again >> (size - shift); while again != 0 { out |= again; again >>= size }; return out }
func toMIDI2(_ m: [UInt32]) -> [UInt32] {
  guard m[0] >> 28 == 2 else { return m }; let head = m[0] & 0x0FFF_0000 | 4 << 28, a = m[0] >> 8 & 127, b = m[0] & 127
  switch m[0] >> 20 & 15 {
  case 9 where b == 0: return [head & ~(1 << 20) | a << 8, 0]
  case 8, 9: return [head | a << 8, widen(b, 7, 16) << 16]
  case 10, 11: return [head | a << 8, widen(b, 7, 32)]
  case 12: return [head, a << 24]
  case 13: return [head, widen(a, 7, 32)]
  case 14: return [head, widen(b << 7 | a, 14, 32)]
  default: return []
  }
}
func toMIDI1(_ m: [UInt32]) -> [UInt32] {
  guard m[0] >> 28 == 4 else { return m }; let head = m[0] & 0x0F0F_0000 | 2 << 28, status = m[0] >> 20 & 15, a = m[0] >> 8 & 127, b = m[0] & 127, v = m[1], control = { (index: UInt32, value: UInt32) in head | 11 << 20 | index << 8 | value & 127 }
  switch status {
  case 9: return [head | status << 20 | a << 8 | max(1, v >> 25)]
  case 8, 10, 11: return [head | status << 20 | a << 8 | v >> 25]
  case 12: return (m[0] & 1 == 1 ? [control(0, v >> 8), control(32, v)] : []) + [head | status << 20 | (v >> 24 & 127) << 8]
  case 13: return [head | status << 20 | (v >> 25) << 8]
  case 14: return [head | status << 20 | (v >> 18 & 127) << 8 | v >> 25]
  case 2, 3: let first: UInt32 = status == 2 ? 101 : 99; return [control(first, a), control(first - 1, b), control(6, v >> 25), control(38, v >> 18)]
  default: return []
  }
}
