import CoreFoundation
import Foundation

// What Apple's MIDI server does for all apps happens here inside the app: its own virtual endpoints, the network session's
// endpoints, and with SIM_MIDI a keyboard that plays. Messages arrive on one queue, in the order of their times.

final class Entry { let ref: MIDIObjectRef, type: MIDIObjectType; var values: [String: AnyObject] = [:], parent: MIDIObjectRef = 0, children: [MIDIObjectRef] = [], client: MIDIClientRef = 0, end = End(); init(_ ref: MIDIObjectRef, _ type: MIDIObjectType) { self.ref = ref; self.type = type } }
/// Where messages go: one of the three kinds of functions that an app can give
enum Receiver { case bytes(MIDIReadBlock), words(MIDIProtocolID, MIDIReceiveBlock) }
struct End { var isPort = false, receiver: Receiver?, connected: [MIDIEndpointRef: UnsafeMutableRawPointer?] = [:], first: UnsafeMutableRawPointer?, second: UnsafeMutableRawPointer?, reader = ByteReader(), age = 0, kind = MIDIProtocolID._1_0 }
/// What goes from a sender to a receiver
enum Packets { case bytes([(MIDITimeStamp, [UInt8])]), words(MIDIProtocolID, [(MIDITimeStamp, [UInt32])]) }

func hostTime() -> MIDITimeStamp { var now = timespec(); clock_gettime(CLOCK_MONOTONIC, &now); return UInt64(now.tv_sec) * 1_000_000_000 + UInt64(now.tv_nsec) }

final class Server: @unchecked Sendable {
  static let shared = Server()
  let lock = NSRecursiveLock(), queue = DispatchQueue(label: "com.apple.coremidi", qos: .userInteractive)
  var all: [MIDIObjectRef: Entry] = [:], last: MIDIObjectRef = 0x100, notify: [MIDIClientRef: MIDINotifyBlock] = [:], sources: [MIDIEndpointRef] = [], destinations: [MIDIEndpointRef] = [], devices: [MIDIDeviceRef] = [], thru: [MIDIThruConnectionRef: (String?, MIDIThruConnectionParams)] = [:]
  private init() { if let notes = ProcessInfo.processInfo.environment["SIM_MIDI"] { addKeyboard(notes) } }
  func locked<T>(_ work: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return work() }

  func make(_ type: MIDIObjectType, _ name: String?, client: MIDIClientRef = 0, parent: MIDIObjectRef = 0) -> Entry {
    last += 1; let new = Entry(last, type); new.client = client; new.parent = parent; all[last] = new; if let name { new.values["name"] = NSString(string: name) }
    if type != .other { var id = Int32.random(in: 1 ... .max); while find(id) != nil { id = .random(in: 1 ... .max) }; new.values["uniqueID"] = NSNumber(value: id); new.values["offline"] = NSNumber(value: 0); new.values["private"] = NSNumber(value: 0) }
    all[parent]?.children.append(last); return new
  }
  func find(_ id: MIDIUniqueID) -> Entry? { all.values.first { ($0.values["uniqueID"] as? NSNumber)?.int32Value == id } }
  func value(_ entry: Entry, _ name: String) -> AnyObject? {
    if let own = entry.values[name] { return own }
    if name == "displayName" { let own = entry.values["name"] as? NSString; guard let device = all[entry.parent].flatMap({ all[$0.parent] ?? $0 })?.values["name"] as? NSString, let own, device != own else { return own }; return NSString(string: "\(device) \(own)") }
    return name == "uniqueID" || name == "name" ? nil : all[entry.parent].flatMap { value($0, name) }
  }

  // MARK: Telling clients

  /// On the main queue, as Core MIDI does on the run loop where the first client was made
  func tell<T>(_ note: T) { let all = locked { Array(notify.values) }; DispatchQueue.main.async { for one in all { withUnsafePointer(to: note) { one(UnsafeRawPointer($0).assumingMemoryBound(to: MIDINotification.self)) } } } }
  func changed(added: Bool, _ entry: Entry) { let parent = all[entry.parent]; tell(MIDIObjectAddRemoveNotification(messageID: added ? .msgObjectAdded : .msgObjectRemoved, messageSize: UInt32(MemoryLayout<MIDIObjectAddRemoveNotification>.size), parent: parent?.ref ?? 0, parentType: parent?.type ?? .other, child: entry.ref, childType: entry.type)); tell(MIDINotification(messageID: .msgSetupChanged, messageSize: 8)) }

  func addEndpoint(_ type: MIDIObjectType, _ name: String?, client: MIDIClientRef, parent: MIDIObjectRef = 0, _ kind: MIDIProtocolID, _ receiver: Receiver?) -> Entry { let new = make(type, name, client: client, parent: parent); new.end.receiver = receiver; new.end.kind = kind; new.values["protocol"] = NSNumber(value: kind.rawValue); if type == .source { sources.append(new.ref) } else { destinations.append(new.ref) }; return new }
  func remove(_ ref: MIDIObjectRef, quietly: Bool = false) {
    guard let old = all[ref] else { return }; for child in old.children { remove(child, quietly: true) }
    all[ref] = nil; sources.removeAll { $0 == ref }; destinations.removeAll { $0 == ref }; devices.removeAll { $0 == ref }; all[old.parent]?.children.removeAll { $0 == ref }; for one in all.values where one.end.isPort { one.end.connected[ref] = nil }
    if !quietly, old.type != .other { changed(added: false, old) }
  }
  func addDevice(_ name: String, maker: String, model: String, entity: String, _ receiver: Receiver?) -> (device: Entry, source: MIDIEndpointRef, destination: MIDIEndpointRef) {
    let device = make(.device, name); device.values["manufacturer"] = NSString(string: maker); device.values["model"] = NSString(string: model); devices.append(device.ref); let part = make(.entity, entity, parent: device.ref)
    return (device, addEndpoint(.source, entity, client: 0, parent: part.ref, ._1_0, nil).ref, addEndpoint(.destination, entity, client: 0, parent: part.ref, ._1_0, receiver).ref)
  }
  private func addKeyboard(_ text: String) {
    let notes = text.split { !$0.isNumber }.compactMap { UInt8($0) }.filter { $0 < 128 }, (_, source, _) = addDevice("Keyboard", maker: "Simulator", model: "Keyboard", entity: "Keyboard", nil); guard !notes.isEmpty else { return }
    var at = 0; func play() { DispatchQueue.global().asyncAfter(deadline: .now() + 0.25) { let note = notes[at / 2 % notes.count]; self.received(source, .bytes([(0, [at % 2 == 0 ? 0x90 : 0x80, note, at % 2 == 0 ? 100 : 0])])); at += 1; play() } }; play()
  }

  // MARK: Messages on their way

  func send(to ref: MIDIEndpointRef, _ packets: Packets) -> OSStatus {
    guard let to = locked({ all[ref] }) else { return kMIDIUnknownEndpoint }; guard to.type == .destination || to.type == .externalDestination else { return kMIDIWrongEndpointType }
    later(packets) { packets in guard let (receiver, second) = self.locked({ self.all[ref].flatMap { to in to.end.receiver.map { ($0, to.end.second) } } }) else { return }; self.deliver(packets, receiver, second, key: ref) } still: { [age = to.end.age] in self.locked { self.all[ref]?.end.age == age } }; return 0
  }
  func received(_ ref: MIDIEndpointRef, _ packets: Packets) {
    later(packets) { packets in
      let ports = self.locked { self.all.values.filter { $0.end.isPort && $0.end.connected[ref] != nil }.sorted { $0.ref < $1.ref }.map { ($0.end.receiver!, $0.end.connected[ref]!) } }; for (receiver, context) in ports { self.deliver(packets, receiver, context, key: ref) }
      let id = self.locked { (self.all[ref]?.values["uniqueID"] as? NSNumber)?.int32Value }, ways = self.locked { self.thru.values.map(\.1).filter { way in ends(way.sources, way.numSources).contains { $0.endpointRef == ref || $0.uniqueID != 0 && $0.uniqueID == id } } }
      for way in ways { let changed = pass(self.words(packets, key: ref | 1 << 31), through: way); for one in ends(way.destinations, way.numDestinations) { if let to = self.locked({ self.all[one.endpointRef]?.ref ?? self.find(one.uniqueID)?.ref }) { _ = self.send(to: to, changed) } } }
    } still: { true }
  }
  /// Packets with a time in the future wait for it, and the others go on together
  private func later(_ packets: Packets, _ work: @escaping (Packets) -> Void, still: @escaping () -> Bool) {
    let now = hostTime(); func split<T>(_ list: [(MIDITimeStamp, T)], _ make: @escaping ([(MIDITimeStamp, T)]) -> Packets) { let early = list.filter { $0.0 <= now }; if !early.isEmpty { queue.async { work(make(early)) } }; for one in list where one.0 > now { queue.asyncAfter(deadline: .now() + .nanoseconds(Int(one.0 - now))) { if still() { work(make([one])) } } } }
    switch packets { case .bytes(let list): split(list) { .bytes($0) }; case .words(let kind, let list): split(list) { .words(kind, $0) } }
  }
  private var readers: [MIDIObjectRef: ByteReader] = [:]
  private func words(_ packets: Packets, key: MIDIObjectRef) -> Packets { guard case .bytes(let list) = packets else { return packets }; var reader = readers[key] ?? ByteReader(); defer { readers[key] = reader }; return .words(._1_0, list.map { ($0.0, reader.words($0.1)) }) }
  private func deliver(_ packets: Packets, _ receiver: Receiver, _ context: UnsafeMutableRawPointer?, key: MIDIObjectRef) {
    switch receiver {
    case .bytes(let block):
      let list: [(MIDITimeStamp, [UInt8])]; switch packets { case .bytes(let some): list = some; case .words(_, let some): list = some.map { time, words in (time, messages(words).flatMap { one in messages(toMIDI1(one)).flatMap(cable) }) }.filter { !$0.1.isEmpty } }
      guard !list.isEmpty else { return }; let out = MIDIPacketList.Builder(byteSize: 16 + list.reduce(0) { $0 + $1.1.count + 32 }); for (time, bytes) in list { out.append(timestamp: time, data: bytes) }; out.withUnsafePointer { block($0, context) }
    case .words(let kind, let block):
      guard case .words(let from, let list) = words(packets, key: key) else { return }; let some = list.map { time, words in (time, from == kind ? words : messages(words).flatMap(kind == ._2_0 ? toMIDI2 : toMIDI1)) }.filter { !$0.1.isEmpty }; guard !some.isEmpty else { return }
      let out = MIDIEventList.Builder(inProtocol: kind, wordSize: some.reduce(8) { $0 + $1.1.count * 2 + 70 }); for (time, words) in some { var part: [UInt32] = []; for one in messages(words) { if part.count + one.count > 64 { out.append(timestamp: time, words: part); part = [] }; part += one }; out.append(timestamp: time, words: part) }; out.withUnsafePointer { block($0, context) }
    }
  }
}
private func ends(_ all: MIDIThruConnectionParams.Ends, _ count: UInt32) -> [MIDIThruConnectionEndpoint] { Array([all.0, all.1, all.2, all.3, all.4, all.5, all.6, all.7].prefix(Int(count))) }
/// What a thru connection lets through, and how it changes notes, controls and channels
private func pass(_ packets: Packets, through way: MIDIThruConnectionParams) -> Packets {
  guard case .words(_, let list) = packets else { return packets }; let map = withUnsafeBytes(of: way.channelMap) { Array($0) }
  func apply(_ how: MIDITransform, _ value: Int, _ top: Int = 127) -> Int? { let p = Int(how.param); let out: Int; switch how.transform { case .filterOut: return nil; case .add: out = value + p; case .scale: out = value * p >> 12; case .minValue: out = max(value, p); case .maxValue: out = min(value, p); default: out = value }; return min(top, max(0, out)) }
  func change(_ m: [UInt32]) -> [UInt32]? {
    let w = m[0], a = Int(w >> 8 & 127), b = Int(w & 127), byte = w >> 16 & 255
    switch w >> 28 {
    case 1: return byte == 0xF1 && way.filterOutMTC != 0 || (byte == 0xF2 || byte == 0xF3 || (0xF8...0xFC).contains(byte)) && way.filterOutBeatClock != 0 || byte == 0xF6 && way.filterOutTuneRequest != 0 ? nil : m
    case 3: return way.filterOutSysEx != 0 ? nil : m
    case 2:
      let channel = map[Int(byte & 15)]; guard channel < 16 else { return nil }; var x: Int? = a, y: Int? = b
      switch byte >> 4 { case 8, 9: guard way.lowNote <= way.highNote ? (way.lowNote...way.highNote).contains(UInt8(a)) : a >= way.lowNote || a <= way.highNote else { return nil }; x = apply(way.noteNumber, a); if byte >> 4 == 9, b > 0 { guard b >= way.lowVelocity, way.highVelocity == 0 || b <= way.highVelocity else { return nil }; y = apply(way.velocity, b) }; case 10: y = apply(way.keyPressure, b); case 11: if way.filterOutAllControls != 0, a < 120 { return nil }; case 12: x = apply(way.programChange, a); case 13: x = apply(way.channelPressure, a); default: guard let bend = apply(way.pitchBend, b << 7 | a, 0x3FFF) else { return nil }; x = bend & 127; y = bend >> 7 }
      guard let x, let y else { return nil }; return [w & 0xFFF0_0000 | UInt32(channel) << 16 | UInt32(x) << 8 | UInt32(y)]
    default: return m
    }
  }
  return .words(._1_0, list.map { ($0.0, messages($0.1).flatMap { change($0) ?? [] }) }.filter { !$0.1.isEmpty })
}

private let server = Server.shared
private func with(_ ref: MIDIObjectRef, _ work: (Entry) -> OSStatus) -> OSStatus { server.locked { server.all[ref].map(work) ?? kMIDIObjectNotFound } }

// MARK: Clients and ports

public func MIDIClientCreate(_ name: CFString, _ notify: MIDINotifyProc?, _ context: UnsafeMutableRawPointer?, _ client: UnsafeMutablePointer<MIDIClientRef>) -> OSStatus { MIDIClientCreateWithBlock(name, client, notify.map { call in { call($0, context) } }) }
public func MIDIClientCreateWithBlock(_ name: CFString, _ client: UnsafeMutablePointer<MIDIClientRef>, _ notify: MIDINotifyBlock?) -> OSStatus { server.locked { client.pointee = server.make(.other, name as String).ref; server.notify[client.pointee] = notify; server.all[client.pointee]!.client = client.pointee; return 0 } }
public func MIDIClientDispose(_ client: MIDIClientRef) -> OSStatus { server.locked { guard server.all[client]?.client == client else { return kMIDIInvalidClient }; server.notify[client] = nil; for one in server.all.values.filter({ $0.client == client }) { server.remove(one.ref) }; return 0 } }
private func port(_ client: MIDIClientRef, _ name: CFString, _ out: UnsafeMutablePointer<MIDIPortRef>, _ receiver: Receiver?) -> OSStatus { server.locked { guard server.all[client]?.client == client else { return kMIDIInvalidClient }; let new = server.make(.other, name as String, client: client); new.end.isPort = receiver != nil; new.end.receiver = receiver; out.pointee = new.ref; return 0 } }
public func MIDIInputPortCreate(_ client: MIDIClientRef, _ name: CFString, _ read: @escaping MIDIReadProc, _ context: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<MIDIPortRef>) -> OSStatus { port(client, name, out, .bytes { read($0, context, $1) }) }
public func MIDIInputPortCreateWithBlock(_ client: MIDIClientRef, _ name: CFString, _ out: UnsafeMutablePointer<MIDIPortRef>, _ read: @escaping MIDIReadBlock) -> OSStatus { port(client, name, out, .bytes(read)) }
public func MIDIInputPortCreateWithProtocol(_ client: MIDIClientRef, _ name: CFString, _ kind: MIDIProtocolID, _ out: UnsafeMutablePointer<MIDIPortRef>, _ receive: @escaping MIDIReceiveBlock) -> OSStatus { port(client, name, out, .words(kind, receive)) }
public func MIDIOutputPortCreate(_ client: MIDIClientRef, _ name: CFString, _ out: UnsafeMutablePointer<MIDIPortRef>) -> OSStatus { port(client, name, out, nil) }
public func MIDIPortDispose(_ port: MIDIPortRef) -> OSStatus { server.locked { guard let old = server.all[port], old.type == .other, old.client != port else { return kMIDIInvalidPort }; server.remove(port); return 0 } }
public func MIDIPortConnectSource(_ port: MIDIPortRef, _ source: MIDIEndpointRef, _ context: UnsafeMutableRawPointer?) -> OSStatus { server.locked { guard let port = server.all[port], port.end.isPort else { return kMIDIInvalidPort }; guard let from = server.all[source] else { return kMIDIUnknownEndpoint }; guard from.type == .source else { return kMIDIWrongEndpointType }; port.end.connected.updateValue(context, forKey: source); return 0 } }
public func MIDIPortDisconnectSource(_ port: MIDIPortRef, _ source: MIDIEndpointRef) -> OSStatus { server.locked { guard let port = server.all[port], port.end.isPort else { return kMIDIInvalidPort }; return port.end.connected.removeValue(forKey: source) == nil ? kMIDINoConnection : 0 } }

// MARK: Devices and endpoints

public func MIDIGetNumberOfDevices() -> Int { server.locked { server.devices.count } }
public func MIDIGetDevice(_ index: Int) -> MIDIDeviceRef { server.locked { server.devices.indices.contains(index) ? server.devices[index] : 0 } }
public func MIDIGetNumberOfExternalDevices() -> Int { 0 }
public func MIDIGetExternalDevice(_ index: Int) -> MIDIDeviceRef { 0 }
private func parts(_ ref: MIDIObjectRef, _ type: MIDIObjectType) -> [MIDIObjectRef] { server.locked { server.all[ref]?.children.filter { server.all[$0]?.type == type } ?? [] } }
private func part(_ ref: MIDIObjectRef, _ type: MIDIObjectType, _ index: Int) -> MIDIObjectRef { let all = parts(ref, type); return all.indices.contains(index) ? all[index] : 0 }
public func MIDIDeviceGetNumberOfEntities(_ device: MIDIDeviceRef) -> Int { parts(device, .entity).count }
public func MIDIDeviceGetEntity(_ device: MIDIDeviceRef, _ index: Int) -> MIDIEntityRef { part(device, .entity, index) }
public func MIDIEntityGetNumberOfSources(_ entity: MIDIEntityRef) -> Int { parts(entity, .source).count }
public func MIDIEntityGetSource(_ entity: MIDIEntityRef, _ index: Int) -> MIDIEndpointRef { part(entity, .source, index) }
public func MIDIEntityGetNumberOfDestinations(_ entity: MIDIEntityRef) -> Int { parts(entity, .destination).count }
public func MIDIEntityGetDestination(_ entity: MIDIEntityRef, _ index: Int) -> MIDIEndpointRef { part(entity, .destination, index) }
private func parent(_ ref: MIDIObjectRef, _ out: UnsafeMutablePointer<MIDIObjectRef>?) -> OSStatus { with(ref) { out?.pointee = $0.parent; return $0.parent == 0 ? kMIDIObjectNotFound : 0 } }
public func MIDIEntityGetDevice(_ entity: MIDIEntityRef, _ device: UnsafeMutablePointer<MIDIDeviceRef>?) -> OSStatus { parent(entity, device) }
public func MIDIEndpointGetEntity(_ endpoint: MIDIEndpointRef, _ entity: UnsafeMutablePointer<MIDIEntityRef>?) -> OSStatus { parent(endpoint, entity) }
public func MIDIGetNumberOfSources() -> Int { server.locked { server.sources.count } }
public func MIDIGetSource(_ index: Int) -> MIDIEndpointRef { server.locked { server.sources.indices.contains(index) ? server.sources[index] : 0 } }
public func MIDIGetNumberOfDestinations() -> Int { server.locked { server.destinations.count } }
public func MIDIGetDestination(_ index: Int) -> MIDIEndpointRef { server.locked { server.destinations.indices.contains(index) ? server.destinations[index] : 0 } }
private func endpoint(_ client: MIDIClientRef, _ name: CFString, _ type: MIDIObjectType, _ kind: MIDIProtocolID, _ out: UnsafeMutablePointer<MIDIEndpointRef>, _ receiver: Receiver?) -> OSStatus { server.locked { guard server.all[client]?.client == client else { return kMIDIInvalidClient }; let new = server.addEndpoint(type, name as String, client: client, kind, receiver); out.pointee = new.ref; server.changed(added: true, new); return 0 } }
public func MIDISourceCreate(_ client: MIDIClientRef, _ name: CFString, _ out: UnsafeMutablePointer<MIDIEndpointRef>) -> OSStatus { endpoint(client, name, .source, ._1_0, out, nil) }
public func MIDISourceCreateWithProtocol(_ client: MIDIClientRef, _ name: CFString, _ kind: MIDIProtocolID, _ out: UnsafeMutablePointer<MIDIEndpointRef>) -> OSStatus { endpoint(client, name, .source, kind, out, nil) }
public func MIDIDestinationCreate(_ client: MIDIClientRef, _ name: CFString, _ read: @escaping MIDIReadProc, _ context: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<MIDIEndpointRef>) -> OSStatus { endpoint(client, name, .destination, ._1_0, out, .bytes { read($0, context, $1) }) }
public func MIDIDestinationCreateWithBlock(_ client: MIDIClientRef, _ name: CFString, _ out: UnsafeMutablePointer<MIDIEndpointRef>, _ read: @escaping MIDIReadBlock) -> OSStatus { endpoint(client, name, .destination, ._1_0, out, .bytes(read)) }
public func MIDIDestinationCreateWithProtocol(_ client: MIDIClientRef, _ name: CFString, _ kind: MIDIProtocolID, _ out: UnsafeMutablePointer<MIDIEndpointRef>, _ receive: @escaping MIDIReceiveBlock) -> OSStatus { endpoint(client, name, .destination, kind, out, .words(kind, receive)) }
public func MIDIEndpointDispose(_ endpoint: MIDIEndpointRef) -> OSStatus { server.locked { guard let old = server.all[endpoint], old.type != .other else { return kMIDIUnknownEndpoint }; server.remove(endpoint); return 0 } }
public func MIDIEndpointSetRefCons(_ endpoint: MIDIEndpointRef, _ first: UnsafeMutableRawPointer?, _ second: UnsafeMutableRawPointer?) -> OSStatus { with(endpoint) { $0.end.first = first; $0.end.second = second; return 0 } }
public func MIDIEndpointGetRefCons(_ endpoint: MIDIEndpointRef, _ first: UnsafeMutablePointer<UnsafeMutableRawPointer>?, _ second: UnsafeMutablePointer<UnsafeMutableRawPointer>?) -> OSStatus { with(endpoint) { one in for (out, value) in [(first, one.end.first), (second, one.end.second)] { if let out { UnsafeMutableRawPointer(out).storeBytes(of: value, as: UnsafeMutableRawPointer?.self) } }; return 0 } }
// Making devices is for drivers, which iOS doesn't let apps be
public func MIDIDeviceNewEntity(_ device: MIDIDeviceRef, _ name: CFString, _ kind: MIDIProtocolID, _ embedded: Bool, _ sources: Int, _ destinations: Int, _ out: UnsafeMutablePointer<MIDIEntityRef>) -> OSStatus { kMIDINotPermitted }
public func MIDIDeviceAddEntity(_ device: MIDIDeviceRef, _ name: CFString, _ embedded: Bool, _ sources: Int, _ destinations: Int, _ out: UnsafeMutablePointer<MIDIEntityRef>) -> OSStatus { kMIDINotPermitted }
public func MIDIDeviceRemoveEntity(_ device: MIDIDeviceRef, _ entity: MIDIEntityRef) -> OSStatus { kMIDINotPermitted }
public func MIDIEntityAddOrRemoveEndpoints(_ entity: MIDIEntityRef, _ sources: Int, _ destinations: Int) -> OSStatus { kMIDINotPermitted }
public func MIDISetupAddDevice(_ device: MIDIDeviceRef) -> OSStatus { kMIDINotPermitted }
public func MIDISetupRemoveDevice(_ device: MIDIDeviceRef) -> OSStatus { kMIDINotPermitted }
public func MIDIExternalDeviceCreate(_ name: CFString, _ maker: CFString, _ model: CFString, _ out: UnsafeMutablePointer<MIDIDeviceRef>) -> OSStatus { kMIDINotPermitted }
public func MIDISetupAddExternalDevice(_ device: MIDIDeviceRef) -> OSStatus { kMIDINotPermitted }
public func MIDISetupRemoveExternalDevice(_ device: MIDIDeviceRef) -> OSStatus { kMIDINotPermitted }
public func MIDIRestart() -> OSStatus { 0 }
public func MIDIBluetoothDriverActivateAllConnections() -> OSStatus { 0 }
public func MIDIBluetoothDriverDisconnect(_ id: CFString) -> OSStatus { kMIDIObjectNotFound }

// MARK: Properties

public func MIDIObjectFindByUniqueID(_ id: MIDIUniqueID, _ object: UnsafeMutablePointer<MIDIObjectRef>?, _ type: UnsafeMutablePointer<MIDIObjectType>?) -> OSStatus { server.locked { guard let found = server.find(id) else { object?.pointee = 0; return kMIDIObjectNotFound }; object?.pointee = found.ref; type?.pointee = found.type; return 0 } }
private func get<T: AnyObject>(_ ref: MIDIObjectRef, _ name: CFString, _ out: UnsafeMutablePointer<Unmanaged<T>?>) -> OSStatus { with(ref) { guard let found = server.value($0, name as String) else { return kMIDIUnknownProperty }; guard let value = found as? T else { return kMIDIWrongPropertyType }; out.pointee = .passRetained(value); return 0 } }
private func set(_ ref: MIDIObjectRef, _ name: CFString, _ value: AnyObject?) -> OSStatus {
  with(ref) { one in
    let key = name as String; if key == "uniqueID", let id = (value as? NSNumber)?.int32Value, let other = server.find(id), other !== one { return kMIDIIDNotUnique }; if value == nil, one.values[key] == nil { return kMIDIUnknownProperty }
    one.values[key] = value; if one.type != .other { server.tell(MIDIObjectPropertyChangeNotification(messageID: .msgPropertyChanged, messageSize: UInt32(MemoryLayout<MIDIObjectPropertyChangeNotification>.size), object: ref, objectType: one.type, propertyName: .passRetained(name))) }; return 0
  }
}
public func MIDIObjectGetStringProperty(_ object: MIDIObjectRef, _ name: CFString, _ out: UnsafeMutablePointer<Unmanaged<CFString>?>) -> OSStatus { get(object, name, out) }
public func MIDIObjectSetStringProperty(_ object: MIDIObjectRef, _ name: CFString, _ value: CFString) -> OSStatus { set(object, name, value) }
public func MIDIObjectGetIntegerProperty(_ object: MIDIObjectRef, _ name: CFString, _ out: UnsafeMutablePointer<Int32>) -> OSStatus { with(object) { guard let found = server.value($0, name as String) else { return kMIDIUnknownProperty }; guard let value = found as? NSNumber else { return kMIDIWrongPropertyType }; out.pointee = value.int32Value; return 0 } }
public func MIDIObjectSetIntegerProperty(_ object: MIDIObjectRef, _ name: CFString, _ value: Int32) -> OSStatus { set(object, name, NSNumber(value: value)) }
public func MIDIObjectGetDataProperty(_ object: MIDIObjectRef, _ name: CFString, _ out: UnsafeMutablePointer<Unmanaged<CFData>?>) -> OSStatus { get(object, name, out) }
public func MIDIObjectSetDataProperty(_ object: MIDIObjectRef, _ name: CFString, _ value: CFData) -> OSStatus { set(object, name, value) }
public func MIDIObjectGetDictionaryProperty(_ object: MIDIObjectRef, _ name: CFString, _ out: UnsafeMutablePointer<Unmanaged<CFDictionary>?>) -> OSStatus { get(object, name, out) }
public func MIDIObjectSetDictionaryProperty(_ object: MIDIObjectRef, _ name: CFString, _ value: CFDictionary) -> OSStatus { set(object, name, value) }
public func MIDIObjectRemoveProperty(_ object: MIDIObjectRef, _ name: CFString) -> OSStatus { set(object, name, nil) }
public func MIDIObjectGetProperties(_ object: MIDIObjectRef, _ out: UnsafeMutablePointer<Unmanaged<CFPropertyList>?>, _ deep: Bool) -> OSStatus {
  func list(_ one: Entry) -> NSDictionary { let new = NSMutableDictionary(); for (name, value) in one.values { new.setObject(value, forKey: NSString(string: name)) }; if deep { for (name, type) in [("entities", MIDIObjectType.entity), ("sources", .source), ("destinations", .destination)] { let some = one.children.compactMap { server.all[$0] }.filter { $0.type == type }; if !some.isEmpty { new.setObject(NSArray(array: some.map(list)), forKey: NSString(string: name)) } } }; return new }
  return with(object) { out.pointee = .passRetained(list($0)); return 0 }
}

// MARK: Sending

private func read(_ list: UnsafePointer<MIDIPacketList>) -> Packets { .bytes(list.unsafeSequence().map { ($0.pointee.timeStamp, Array($0.bytes())) }) }
private func read(_ list: UnsafePointer<MIDIEventList>) -> Packets { .words(list.pointee.protocol, list.unsafeSequence().map { ($0.pointee.timeStamp, Array($0.words())) }) }
private func isOutput(_ port: MIDIPortRef) -> Bool { server.locked { server.all[port].map { $0.type == .other && !$0.end.isPort && $0.client != port } ?? false } }
public func MIDISend(_ port: MIDIPortRef, _ destination: MIDIEndpointRef, _ list: UnsafePointer<MIDIPacketList>) -> OSStatus { isOutput(port) ? server.send(to: destination, read(list)) : kMIDIInvalidPort }
public func MIDISendEventList(_ port: MIDIPortRef, _ destination: MIDIEndpointRef, _ list: UnsafePointer<MIDIEventList>) -> OSStatus { isOutput(port) ? server.send(to: destination, read(list)) : kMIDIInvalidPort }
private func arrive(_ source: MIDIEndpointRef, _ packets: Packets) -> OSStatus { guard let type = server.locked({ server.all[source]?.type }) else { return kMIDIUnknownEndpoint }; guard type == .source else { return kMIDIWrongEndpointType }; server.received(source, packets); return 0 }
public func MIDIReceived(_ source: MIDIEndpointRef, _ list: UnsafePointer<MIDIPacketList>) -> OSStatus { arrive(source, read(list)) }
public func MIDIReceivedEventList(_ source: MIDIEndpointRef, _ list: UnsafePointer<MIDIEventList>) -> OSStatus { arrive(source, read(list)) }
public func MIDIFlushOutput(_ destination: MIDIEndpointRef) -> OSStatus { server.locked { for one in destination == 0 ? server.destinations : [destination] { server.all[one]?.end.age += 1 }; return 0 } }
public func MIDISendSysex(_ request: UnsafeMutablePointer<MIDISysexSendRequest>) -> OSStatus {
  let bytes = Array(UnsafeBufferPointer(start: request.pointee.data, count: Int(request.pointee.bytesToSend))), result = server.send(to: request.pointee.destination, .bytes(stride(from: 0, to: bytes.count, by: 256).map { (at: Int) -> (MIDITimeStamp, [UInt8]) in (0, Array(bytes[at..<min(at + 256, bytes.count)])) })); guard result == 0 else { return result }
  nonisolated(unsafe) let request = request; server.queue.async { request.pointee.data += Int(request.pointee.bytesToSend); request.pointee.bytesToSend = 0; request.pointee.complete = true; request.pointee.completionProc(request) }; return 0
}
public func MIDISendUMPSysex(_ request: UnsafeMutablePointer<MIDISysexSendRequestUMP>) -> OSStatus {
  let words = Array(UnsafeBufferPointer(start: request.pointee.words, count: Int(request.pointee.wordsToSend))), result = server.send(to: request.pointee.destination, .words(._1_0, [(MIDITimeStamp(0), words)])); guard result == 0 else { return result }
  nonisolated(unsafe) let request = request; server.queue.async { request.pointee.words += Int(request.pointee.wordsToSend); request.pointee.wordsToSend = 0; request.pointee.complete = true; request.pointee.completionProc(request) }; return 0
}
public func MIDISendUMPSysex8(_ request: UnsafeMutablePointer<MIDISysexSendRequestUMP>) -> OSStatus { MIDISendUMPSysex(request) }

// MARK: Thru connections

public func MIDIThruConnectionParamsInitialize(_ way: UnsafeMutablePointer<MIDIThruConnectionParams>) { way.pointee = MIDIThruConnectionParams() }
public func MIDIThruConnectionParamsSize(_ way: UnsafePointer<MIDIThruConnectionParams>) -> Int { MemoryLayout<MIDIThruConnectionParams>.size + Int(way.pointee.numControlTransforms) * MemoryLayout<MIDIControlTransform>.size + Int(way.pointee.numMaps) * 128 }
private func way(_ data: CFData) -> MIDIThruConnectionParams? { let size = MemoryLayout<MIDIThruConnectionParams>.size; guard data.length >= size else { return nil }; var new = MIDIThruConnectionParams(); withUnsafeMutableBytes(of: &new) { data.getBytes($0.baseAddress!, length: size) }; return new }
public func MIDIThruConnectionCreate(_ owner: CFString?, _ data: CFData, _ out: UnsafeMutablePointer<MIDIThruConnectionRef>) -> OSStatus { guard let new = way(data) else { return kMIDIUnknownError }; server.locked { server.last += 1; out.pointee = server.last; server.thru[server.last] = (owner as String?, new) }; server.tell(MIDINotification(messageID: .msgThruConnectionsChanged, messageSize: 8)); return 0 }
public func MIDIThruConnectionDispose(_ ref: MIDIThruConnectionRef) -> OSStatus { guard server.locked({ server.thru.removeValue(forKey: ref) }) != nil else { return kMIDIObjectNotFound }; server.tell(MIDINotification(messageID: .msgThruConnectionsChanged, messageSize: 8)); return 0 }
public func MIDIThruConnectionGetParams(_ ref: MIDIThruConnectionRef, _ out: UnsafeMutablePointer<Unmanaged<CFData>>) -> OSStatus { guard let way = server.locked({ server.thru[ref]?.1 }) else { return kMIDIObjectNotFound }; out.initialize(to: .passRetained(withUnsafeBytes(of: way) { NSData(data: Data($0)) })); return 0 }
public func MIDIThruConnectionSetParams(_ ref: MIDIThruConnectionRef, _ data: CFData) -> OSStatus { guard let new = way(data) else { return kMIDIUnknownError }; return server.locked { guard server.thru[ref] != nil else { return kMIDIObjectNotFound }; server.thru[ref]!.1 = new; return 0 } }
/// A list of 32-bit references, of the connections that outlive the app
public func MIDIThruConnectionFind(_ owner: CFString, _ out: UnsafeMutablePointer<Unmanaged<CFData>>) -> OSStatus { let all = server.locked { server.thru.filter { $0.value.0 == owner as String }.keys.sorted() }; out.initialize(to: .passRetained(all.withUnsafeBytes { NSData(data: Data($0)) })); return 0 }

// MARK: The network session

public enum MIDINetworkConnectionPolicy: UInt, Sendable { case noOne, hostsInContactList, anyone }
open class MIDINetworkHost: NSObject, @unchecked Sendable {
  public let name: String, address: String, port: Int, netServiceName: String?, netServiceDomain: String?
  public init(name: String, address: String, port: Int) { self.name = name; self.address = address; self.port = port; netServiceName = nil; netServiceDomain = nil }
  public init(name: String, netServiceName: String, netServiceDomain: String) { self.name = name; address = ""; port = 0; self.netServiceName = netServiceName; self.netServiceDomain = netServiceDomain }
  open func hasSameAddress(as other: MIDINetworkHost) -> Bool { address == other.address && port == other.port && netServiceName == other.netServiceName && netServiceDomain == other.netServiceDomain }
}
open class MIDINetworkConnection: NSObject, @unchecked Sendable { public let host: MIDINetworkHost; public init(host: MIDINetworkHost) { self.host = host } }
/// Its endpoints are there while it is on, but nothing goes out over the network
open class MIDINetworkSession: NSObject, @unchecked Sendable {
  private static let one = MIDINetworkSession(); private var device: MIDIDeviceRef = 0, source: MIDIEndpointRef = 0, destination: MIDIEndpointRef = 0, hosts: Set<MIDINetworkHost> = [], links: Set<MIDINetworkConnection> = []
  override init() { super.init() }
  public static func `default`() -> MIDINetworkSession { one }
  open var connectionPolicy: MIDINetworkConnectionPolicy = .noOne
  open var isEnabled: Bool { get { device != 0 } set { guard newValue != isEnabled else { return }; server.locked { if newValue { let new = server.addDevice("Network", maker: "Apple Inc.", model: "", entity: "Session 1", nil); (device, source, destination) = (new.device.ref, new.source, new.destination); server.changed(added: true, new.device) } else { server.remove(device); (device, source, destination) = (0, 0, 0) } }; changed(MIDINetworkNotificationSessionDidChange) } }
  open var localName: String { "iPhone" }
  open var networkName: String { "iPhone" }
  open var networkPort: Int { isEnabled ? 5004 : 0 }
  open func sourceEndpoint() -> MIDIEndpointRef { source }
  open func destinationEndpoint() -> MIDIEndpointRef { destination }
  open func connections() -> Set<MIDINetworkConnection> { links }
  open func addConnection(_ connection: MIDINetworkConnection) -> Bool { false }
  open func removeConnection(_ connection: MIDINetworkConnection) -> Bool { false }
  open func contacts() -> Set<MIDINetworkHost> { hosts }
  open func addContact(_ contact: MIDINetworkHost) -> Bool { defer { changed(MIDINetworkNotificationContactsDidChange) }; return hosts.insert(contact).inserted }
  open func removeContact(_ contact: MIDINetworkHost) -> Bool { defer { changed(MIDINetworkNotificationContactsDidChange) }; return hosts.remove(contact) != nil }
  private func changed(_ name: String) { NotificationCenter.default.post(name: Notification.Name(name), object: self) }
}
