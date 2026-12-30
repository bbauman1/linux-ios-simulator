import CoreFoundation
import CoreMIDI
import Foundation

final class Box: @unchecked Sendable { let lock = NSLock(); private var list: [String] = []; var all: [String] { lock.withLock { list } }; func add(_ text: String) { lock.withLock { list.append(text) } }; func clear() { lock.withLock { list = [] } } }
func hex(_ values: some Sequence<some FixedWidthInteger>) -> String { values.map { let text = String($0, radix: 16, uppercase: true); return String(repeating: "0", count: $0.bitWidth / 4 - text.count) + text }.joined(separator: " ") }
func wait(_ box: Box, _ count: Int) { let end = Date() + 2; while box.all.count < count, Date() < end { RunLoop.main.run(until: Date() + 0.005) } }

@main struct CoreMIDITests {
  static func main() {
    same(MemoryLayout<MIDIPacket>.stride, 268, "C layout of a packet"); same(MemoryLayout<MIDIPacketList>.stride, 272, "of a list"); same(MemoryLayout<MIDIEventPacket>.stride, 268, "of an event packet"); same(MemoryLayout<MIDIEventList>.stride, 276, "of an event list")
    let notes = Box(), got = Box(), virtual = Box(), words = Box(); var client = MIDIClientRef()
    same(MIDIClientCreateWithBlock("Test" as NSString, &client) { note in
      if note.pointee.messageID == .msgObjectAdded { UnsafeRawPointer(note).withMemoryRebound(to: MIDIObjectAddRemoveNotification.self, capacity: 1) { notes.add("added \($0.pointee.childType)") } } else { notes.add("\(note.pointee.messageID)") }
    }, 0, "client")
    var source = MIDIEndpointRef(), destination = MIDIEndpointRef(), input = MIDIPortRef(), modern = MIDIPortRef(), output = MIDIPortRef()
    same(MIDISourceCreate(client, "Piano" as NSString, &source), 0, "source"); same(MIDIGetNumberOfSources(), 1, "count"); same(MIDIGetSource(0), source, "first source")
    same(MIDIDestinationCreateWithBlock(client, "Synth" as NSString, &destination) { list, _ in for packet in list.unsafeSequence() { virtual.add(hex(packet.bytes())) } }, 0, "destination")
    wait(notes, 4); same(notes.all, ["added source", "msgSetupChanged", "added destination", "msgSetupChanged"], "notifications")
    MIDIInputPortCreateWithBlock(client, "In" as NSString, &input) { list, context in for packet in list.unsafeSequence() { got.add(hex(packet.sequence()) + (context == nil ? "" : "!")) } }.ok("port")
    MIDIInputPortCreateWithProtocol(client, "In 2" as NSString, ._2_0, &modern) { list, _ in for packet in list.unsafeSequence() { words.add(hex(packet.words())) } }.ok("port for 2.0")
    MIDIOutputPortCreate(client, "Out" as NSString, &output).ok("output")
    MIDIPortConnectSource(input, source, UnsafeMutableRawPointer(bitPattern: 1)).ok("connect"); MIDIPortConnectSource(modern, source, nil).ok("connect")
    same(MIDIPortConnectSource(input, destination, nil), kMIDIWrongEndpointType, "a destination isn't a source"); same(MIDIPortConnectSource(output, source, nil), kMIDIInvalidPort, "nor an output an input")

    // The way that most code makes a list
    var list = MIDIPacketList(), packet = MIDIPacketListInit(&list); packet = MIDIPacketListAdd(&list, 1024, packet, 0, 3, [0x90, 60, 127]); packet = MIDIPacketListAdd(&list, 1024, packet, 0, 3, [0xB0, 7, 64]); same(list.numPackets, 1, "the same time shares a packet"); same(list.packet.length, 6, "length"); check(list.packet.data.0 == 0x90 && list.packet.data.5 == 64, "data")
    MIDIReceived(source, &list).ok("received"); wait(got, 1); wait(words, 1); same(got.all, ["90 3C 7F B0 07 40!"], "arrives with its context"); same(words.all, ["40903C00 FFFF0000 40B00700 80000000"], "as MIDI 2.0")
    got.clear(); words.clear()
    let builder = MIDIPacketList.Builder(byteSize: 512); let now = hostClock(); builder.append(timestamp: now + 80_000_000, data: [0x80, 60, 0]); builder.append(timestamp: now + 1, data: [0xF0, 1, 2, 3, 4, 5, 6, 7, 8, 9]); builder.append(timestamp: now + 2, data: [10, 0xF7]); same(builder.count, 3, "builder")
    builder.withUnsafePointer { MIDISend(output, destination, $0).ok("send"); MIDIReceived(source, $0).ok("receive") }; wait(virtual, 3); same(virtual.all.last, "80 3C 00", "waits for its time"); check(hostClock() >= now + 80_000_000, "not too early")
    wait(words, 3); same(words.all.prefix(2).joined(separator: " "), "30160102 03040506 30230708 09000000 30310A00 00000000", "system exclusive over two packets"); same(MIDISend(output, source, &list), kMIDIWrongEndpointType, "sending to a source"); same(MIDISend(input, destination, &list), kMIDIInvalidPort, "through an input")

    virtual.clear(); let events = MIDIEventList.Builder(inProtocol: ._2_0, wordSize: 64); let on = MIDI2NoteOn(0, 1, 64, 0, 0, 0x100), rpn = MIDI2RegisteredControl(0, 0, 0, 1, 0x8000_0000), program = MIDI2ProgramChange(0, 2, true, 5, 1, 2); events.append(timestamp: 0, words: [on.word0, on.word1, rpn.word0, rpn.word1, program.word0, program.word1])
    events.withUnsafePointer { MIDISendEventList(output, destination, $0).ok("events") }; wait(virtual, 1); same(virtual.all, ["91 40 01 B0 65 00 B0 64 01 B0 06 40 B0 26 00 B2 00 01 B2 20 02 C2 05"], "2.0 to bytes")
    same(MIDI1UPNoteOn(1, 2, 60, 100), 0x2192_3C64, "note on"); same(MIDIMessageTypeForUPWord(0x4090_0000), .channelVoice2, "type");
    var seen: [String] = []; events.withUnsafePointer { MIDIEventListForEachEvent($0, { _, _, message in seen.append("\(message.channelVoice2.status) \(message.channelVoice2.channel)") }, nil) }; same(seen, ["noteOn 1", "registeredControl 0", "programChange 2"], "visiting")

    // Properties
    var text: Unmanaged<CFString>?; MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &text).ok("display name"); same(text!.takeRetainedValue() as String, "Piano", "display name"); var id: Int32 = 0; MIDIObjectGetIntegerProperty(source, kMIDIPropertyUniqueID, &id).ok("id"); var found = MIDIObjectRef(), type = MIDIObjectType.other; MIDIObjectFindByUniqueID(id, &found, &type).ok("find"); check(found == source && type == .source, "found by its ID")
    same(MIDIObjectSetIntegerProperty(destination, kMIDIPropertyUniqueID, id), kMIDIIDNotUnique, "IDs are unique"); same(MIDIObjectGetStringProperty(source, "none" as NSString, &text), kMIDIUnknownProperty, "unknown property"); same(MIDIObjectGetIntegerProperty(source, kMIDIPropertyName, &id), kMIDIWrongPropertyType, "wrong type")

    // Source to destination, one octave up, channel 1 to 3, no controls
    virtual.clear(); var way = MIDIThruConnectionParams(); MIDIThruConnectionParamsInitialize(&way); way.numSources = 1; way.sources.0.endpointRef = source; way.numDestinations = 1; way.destinations.0.endpointRef = destination; way.noteNumber = MIDITransform(transform: .add, param: 12); way.channelMap.0 = 2; way.filterOutAllControls = 1
    var thru = MIDIThruConnectionRef(); MIDIThruConnectionCreate("me" as NSString, NSData(bytes: &way, length: MIDIThruConnectionParamsSize(&way)), &thru).ok("thru"); same(MIDIThruConnectionParamsSize(&way), 204, "C layout of a thru connection"); MIDIReceived(source, &list).ok("in"); wait(virtual, 1); same(virtual.all, ["92 48 7F"], "through it"); MIDIThruConnectionDispose(thru).ok("dispose")

    virtual.clear(); let bytes: [UInt8] = [0xF0] + Array(repeating: 1, count: 300) + [0xF7], data = UnsafeMutablePointer<UInt8>.allocate(capacity: 302); data.initialize(from: bytes, count: 302); let ended = Box(), request = UnsafeMutablePointer<MIDISysexSendRequest>.allocate(capacity: 1)
    request.initialize(to: MIDISysexSendRequest(destination: destination, data: data, bytesToSend: 302, complete: false, reserved: (0, 0, 0), completionProc: { ended.add("\($0.pointee.complete) \($0.pointee.bytesToSend)") }, completionRefCon: nil)); MIDISendSysex(request).ok("sysex"); wait(ended, 1); same(ended.all, ["true 0"], "completion"); same(virtual.all.joined(separator: " ").split(separator: " ").count, 302, "all of it arrives")

    let session = MIDINetworkSession.default(); session.isEnabled = true; same(MIDIGetNumberOfSources(), 2, "network session"); MIDIObjectGetStringProperty(session.sourceEndpoint(), kMIDIPropertyDisplayName, &text).ok("name"); same(text!.takeRetainedValue() as String, "Network Session 1", "its name"); var entity = MIDIEntityRef(), device = MIDIDeviceRef(); MIDIEndpointGetEntity(session.sourceEndpoint(), &entity).ok("entity"); MIDIEntityGetDevice(entity, &device).ok("device"); same(MIDIGetDevice(0), device, "device"); session.isEnabled = false; same(MIDIGetNumberOfDevices(), 0, "off again")
    MIDIPortDisconnectSource(input, source).ok("disconnect"); same(MIDIPortDisconnectSource(input, source), kMIDINoConnection, "twice"); MIDIEndpointDispose(source).ok("dispose"); same(MIDIGetNumberOfSources(), 0, "gone"); MIDIClientDispose(client).ok("client"); same(MIDIGetNumberOfDestinations(), 0, "a client takes its endpoints along")
    finish("CoreMIDI")
  }
}
func hostClock() -> UInt64 { var now = timespec(); clock_gettime(CLOCK_MONOTONIC, &now); return UInt64(now.tv_sec) * 1_000_000_000 + UInt64(now.tv_nsec) }
extension OSStatus { func ok(_ what: String, line: Int = #line) { same(self, 0, what, line: line) } }
