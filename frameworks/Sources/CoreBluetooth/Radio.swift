import CoreFoundation
import Foundation
import FoundationAdditions

public typealias CBL2CAPPSM = UInt16

/// What the phone hears. SIM_BLUETOOTH is a JSON file with devices, or `off` or `denied`. The README describes the file.
final class Radio: @unchecked Sendable {
  struct Broken: Error { let why: String }
  final class Part { let uuid: CBUUID, properties: CBCharacteristicProperties, notes: [Data], every: Double, echoes: Bool, about: [(CBUUID, Any)]; var value: Data
    init(_ d: [String: Any]) throws {
      uuid = try Radio.id(d["uuid"]); value = Radio.data(d["value"]) ?? Data(); notes = (d["notifies"] as? [Any])?.compactMap(Radio.data) ?? []; every = (d["every"] as? NSNumber)?.doubleValue ?? 1; echoes = d["echoes"] as? Bool ?? false
      about = try (d["descriptors"] as? [String: Any] ?? [:]).sorted { $0.key < $1.key }.map { (try Radio.id($0.key), $0.value) }
      let names: [String: CBCharacteristicProperties] = ["read": .read, "write": .write, "writeWithoutResponse": .writeWithoutResponse, "notify": .notify, "indicate": .indicate, "broadcast": .broadcast]
      var all: CBCharacteristicProperties = []
      for name in d["properties"] as? [String] ?? ["read"] { guard let one = names[name] else { throw Broken(why: "\"\(name)\" is no property of a characteristic") }; all.insert(one) }
      properties = all
    }
  }
  struct Group { let uuid: CBUUID, isPrimary: Bool, parts: [Part] }
  struct Device { let id: UUID, name: String?, rssi: Int, isConnectable: Bool, groups: [Group], heard: [String: Any], advertised: [CBUUID] }

  static let shared = Radio()
  let state: CBManagerState, authorization: CBManagerAuthorization, devices: [Device]
  private init() {
    guard let text = ProcessInfo.processInfo.environment["SIM_BLUETOOTH"], !text.isEmpty else { state = .unsupported; authorization = .allowedAlways; devices = []; simulatorHint("SIM_BLUETOOTH", "Bluetooth is not supported here, as in Apple's simulator. Start the app with SIM_BLUETOOTH=<file.json>, a list of devices, to find some."); return }
    if text == "off" { state = .poweredOff; authorization = .allowedAlways; devices = []; return }
    if text == "denied" { state = .unauthorized; authorization = .denied; devices = []; return }
    var found: [Device] = []
    do {
      guard let all = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: text))) as? [String: Any], let list = all["devices"] as? [[String: Any]] else { throw Broken(why: "it has no list named \"devices\"") }
      found = try list.enumerated().map { try Self.device($1, $0) }
    } catch { FileHandle.standardError.write(Data("tapsim: SIM_BLUETOOTH: \(text) can't be used: \((error as? Broken)?.why ?? error.localizedDescription)\n".utf8)) }
    state = .poweredOn; authorization = .allowedAlways; devices = found
  }
  private static func device(_ d: [String: Any], _ index: Int) throws -> Device {
    let groups = try (d["services"] as? [[String: Any]] ?? []).map { try Group(uuid: id($0["uuid"]), isPrimary: $0["primary"] as? Bool ?? true, parts: ($0["characteristics"] as? [[String: Any]] ?? []).map(Part.init)) }
    let connects = d["connectable"] as? Bool ?? true, advertised = try (d["advertises"] as? [Any])?.map(id) ?? groups.map(\.uuid)
    var heard: [String: Any] = [CBAdvertisementDataIsConnectable: NSNumber(value: connects)]
    if let name = d["name"] as? String { heard[CBAdvertisementDataLocalNameKey] = name }
    if !advertised.isEmpty { heard[CBAdvertisementDataServiceUUIDsKey] = advertised }
    if let maker = data(d["manufacturer"]) { heard[CBAdvertisementDataManufacturerDataKey] = maker }
    if let extra = d["serviceData"] as? [String: Any] { heard[CBAdvertisementDataServiceDataKey] = Dictionary(try extra.compactMap { key, value in try data(value).map { (try id(key), $0) } }) { $1 } }
    let own = (d["id"] as? String).flatMap(UUID.init) ?? UUID(uuidString: String(format: "7A9551B0-0000-4000-8000-%012X", index + 1))!  // the same in each run
    return Device(id: own, name: d["name"] as? String, rssi: (d["rssi"] as? NSNumber)?.intValue ?? -50, isConnectable: connects, groups: groups, heard: heard, advertised: advertised)
  }
  private static func id(_ any: Any?) throws -> CBUUID {
    guard let text = any as? String, [4, 8, 32].contains(text.filter { $0 != "-" }.count), text.allSatisfy({ $0.isHexDigit || $0 == "-" }) else { throw Broken(why: "\(any ?? "nothing") is not a Bluetooth identifier") }
    return CBUUID(string: text)
  }
  /// "0x01FF" are bytes, other words are text, and a number is one byte.
  static func data(_ any: Any?) -> Data? {
    if let number = any as? NSNumber { return Data([UInt8(truncatingIfNeeded: number.intValue)]) }
    guard let text = any as? String else { return nil }; guard text.hasPrefix("0x") else { return Data(text.utf8) }
    let digits = text.dropFirst(2).compactMap(\.hexDigitValue); guard digits.count % 2 == 0, digits.count == text.count - 2 else { return Data(text.utf8) }
    return Data(stride(from: 0, to: digits.count, by: 2).map { UInt8(digits[$0] << 4 | digits[$0 + 1]) })
  }
}

open class CBManager: NSObject, @unchecked Sendable {
  open fileprivate(set) var state = CBManagerState.unknown
  open class var authorization: CBManagerAuthorization { Radio.shared.authorization }
  open var authorization: CBManagerAuthorization { Radio.shared.authorization }
  fileprivate var queue = DispatchQueue.main
  fileprivate func settle(_ queue: DispatchQueue?, _ tell: @escaping () -> Void) {
    self.queue = queue ?? .main; later { [weak self] in if let self { state = Radio.shared.state; tell() } }
  }
  /// Everything happens on the queue that the app gave.
  fileprivate func later(_ seconds: Double = 0, _ body: @escaping () -> Void) {
    nonisolated(unsafe) let body = body; if seconds == 0 { queue.async { body() } } else { queue.asyncAfter(deadline: .now() + seconds) { body() } }
  }
}

public protocol CBCentralManagerDelegate: NSObjectProtocol {
  func centralManagerDidUpdateState(_ central: CBCentralManager)
  // Optional in Objective-C.
  func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any])
  func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber)
  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral)
  func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: (any Error)?)
  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?)
  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, timestamp: CFAbsoluteTime, isReconnecting: Bool, error: (any Error)?)
  func centralManager(_ central: CBCentralManager, connectionEventDidOccur event: CBConnectionEvent, for peripheral: CBPeripheral)
  func centralManager(_ central: CBCentralManager, didUpdateANCSAuthorizationFor peripheral: CBPeripheral)
}
extension CBCentralManagerDelegate {
  public func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {}
  public func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {}
  public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {}
  public func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: (any Error)?) {}
  public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?) {}
  /// iOS calls this one where an app has it, and else the older one.
  public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, timestamp: CFAbsoluteTime, isReconnecting: Bool, error: (any Error)?) { centralManager(central, didDisconnectPeripheral: peripheral, error: error) }
  public func centralManager(_ central: CBCentralManager, connectionEventDidOccur event: CBConnectionEvent, for peripheral: CBPeripheral) {}
  public func centralManager(_ central: CBCentralManager, didUpdateANCSAuthorizationFor peripheral: CBPeripheral) {}
}
open class CBCentralManager: CBManager, @unchecked Sendable {
  open weak var delegate: (any CBCentralManagerDelegate)?
  open private(set) var isScanning = false
  private var scan = 0, known: [UUID: CBPeripheral] = [:]
  public convenience override init() { self.init(delegate: nil, queue: nil, options: nil) }
  public convenience init(delegate: (any CBCentralManagerDelegate)?, queue: DispatchQueue?) { self.init(delegate: delegate, queue: queue, options: nil) }
  public init(delegate: (any CBCentralManagerDelegate)?, queue: DispatchQueue?, options: [String: Any]?) {
    self.delegate = delegate; super.init()
    settle(queue) { [weak self] in if let self { self.delegate?.centralManagerDidUpdateState(self) } }
  }
  private func peripheral(_ device: Radio.Device) -> CBPeripheral { if let it = known[device.id] { return it }; let it = CBPeripheral(device); it.manager = self; known[device.id] = it; return it }

  open func scanForPeripherals(withServices serviceUUIDs: [CBUUID]?, options: [String: Any]? = nil) {
    guard state == .poweredOn else { return }
    isScanning = true; scan += 1; let mine = scan, repeats = (options?[CBCentralManagerScanOptionAllowDuplicatesKey] as? NSNumber)?.boolValue ?? (options?[CBCentralManagerScanOptionAllowDuplicatesKey] as? Bool ?? false)
    let near = Radio.shared.devices.filter { device in serviceUUIDs?.isEmpty ?? true || device.advertised.contains { serviceUUIDs!.contains($0) } }
    func hear() {
      for (i, device) in near.enumerated() {
        later(0.05 * Double(i + 1)) { [weak self] in
          guard let self, isScanning, scan == mine else { return }
          delegate?.centralManager(self, didDiscover: peripheral(device), advertisementData: device.heard, rssi: NSNumber(value: device.rssi + (repeats ? Int.random(in: -3...3) : 0)))
        }
      }
      if repeats { later(1) { [weak self] in if let self, isScanning, scan == mine { hear() } } }
    }
    hear()
  }
  open func stopScan() { isScanning = false }
  /// A device that takes no connections leaves the app waiting, as on a phone.
  open func connect(_ peripheral: CBPeripheral, options: [String: Any]? = nil) {
    guard state == .poweredOn, peripheral.state == .disconnected else { return }
    peripheral.state = .connecting; peripheral.manager = self; guard peripheral.device.isConnectable else { return }
    later(0.05) { [weak self] in guard let self, peripheral.state == .connecting else { return }; peripheral.state = .connected; delegate?.centralManager(self, didConnect: peripheral) }
  }
  /// iOS calls the newer method where an app has it, and else the older one.
  private func tell(_ delegate: any CBCentralManagerDelegate, withoutNow peripheral: CBPeripheral) {
    let asked: Void? = delegate.centralManager(self, didDisconnectPeripheral: peripheral, timestamp: Date().timeIntervalSinceReferenceDate, isReconnecting: false, error: nil)
    if asked == nil { delegate.centralManager(self, didDisconnectPeripheral: peripheral, error: nil) }   // Only Objective-C's methods can be missing.
  }
  open func cancelPeripheralConnection(_ peripheral: CBPeripheral) {
    guard peripheral.state == .connected || peripheral.state == .connecting else { return }
    peripheral.state = .disconnecting; peripheral.leave()
    later { [weak self] in guard let self, peripheral.state == .disconnecting else { return }; peripheral.state = .disconnected; if let delegate { tell(delegate, withoutNow: peripheral) } }
  }
  open func retrievePeripherals(withIdentifiers identifiers: [UUID]) -> [CBPeripheral] { identifiers.compactMap { id in Radio.shared.devices.first { $0.id == id } }.map(peripheral) }
  open func retrieveConnectedPeripherals(withServices serviceUUIDs: [CBUUID]) -> [CBPeripheral] { known.values.filter { it in it.state == .connected && it.device.groups.contains { serviceUUIDs.contains($0.uuid) } } }
}
open class CBPeer: NSObject, @unchecked Sendable { public let identifier: UUID; init(_ identifier: UUID = UUID()) { self.identifier = identifier } }

open class CBDescriptor: CBAttribute, @unchecked Sendable { open weak var characteristic: CBCharacteristic?; open fileprivate(set) var value: Any?; fileprivate var kept: Any? }
open class CBMutableDescriptor: CBDescriptor, @unchecked Sendable { public init(type UUID: CBUUID, value: Any?) { super.init(UUID); self.value = value } }
open class CBCharacteristic: CBAttribute, @unchecked Sendable {
  open weak var service: CBService?
  fileprivate var part: Radio.Part?, now: Data?, found: [CBDescriptor]?, isTold = false, round = 0
  open var properties: CBCharacteristicProperties { part?.properties ?? [] }
  open var value: Data? { now }
  open var descriptors: [CBDescriptor]? { found }
  open var isNotifying: Bool { isTold }
  open var isBroadcasted: Bool { false }
}
open class CBService: CBAttribute, @unchecked Sendable {
  open weak var peripheral: CBPeripheral?
  fileprivate var group: Radio.Group?, found: [CBCharacteristic]?, inside: [CBService]?
  open var isPrimary: Bool { group?.isPrimary ?? true }
  open var includedServices: [CBService]? { inside }
  open var characteristics: [CBCharacteristic]? { found }
}

public protocol CBPeripheralDelegate: NSObjectProtocol {
  // All optional in Objective-C
  func peripheralDidUpdateName(_ peripheral: CBPeripheral)
  func peripheral(_ peripheral: CBPeripheral, didModifyServices invalidatedServices: [CBService])
  func peripheralDidUpdateRSSI(_ peripheral: CBPeripheral, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didDiscoverIncludedServicesFor service: CBService, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didDiscoverDescriptorsFor characteristic: CBCharacteristic, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor descriptor: CBDescriptor, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didWriteValueFor descriptor: CBDescriptor, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: (any Error)?)
  func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral)
  func peripheral(_ peripheral: CBPeripheral, didOpen channel: CBL2CAPChannel?, error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didCompleteChannelSoundingSession error: (any Error)?)
  func peripheral(_ peripheral: CBPeripheral, didReceive results: CBChannelSoundingProcedureResults?, error: (any Error)?)
}
extension CBPeripheralDelegate {
  public func peripheralDidUpdateName(_ peripheral: CBPeripheral) {}
  public func peripheral(_ peripheral: CBPeripheral, didModifyServices invalidatedServices: [CBService]) {}
  public func peripheralDidUpdateRSSI(_ peripheral: CBPeripheral, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didDiscoverIncludedServicesFor service: CBService, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didDiscoverDescriptorsFor characteristic: CBCharacteristic, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor descriptor: CBDescriptor, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didWriteValueFor descriptor: CBDescriptor, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: (any Error)?) {}
  public func peripheralIsReady(toSendWriteWithoutResponse peripheral: CBPeripheral) {}
  public func peripheral(_ peripheral: CBPeripheral, didOpen channel: CBL2CAPChannel?, error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didCompleteChannelSoundingSession error: (any Error)?) {}
  public func peripheral(_ peripheral: CBPeripheral, didReceive results: CBChannelSoundingProcedureResults?, error: (any Error)?) {}
}
/// A device of the file that SIM_BLUETOOTH names
open class CBPeripheral: CBPeer, @unchecked Sendable {
  open weak var delegate: (any CBPeripheralDelegate)?
  let device: Radio.Device
  fileprivate weak var manager: CBCentralManager?
  private var found: [CBService]?
  open var name: String? { device.name }
  open fileprivate(set) var state = CBPeripheralState.disconnected
  open var services: [CBService]? { found }
  open var canSendWriteWithoutResponse: Bool { state == .connected }
  open var ancsAuthorized: Bool { false }
  init(_ device: Radio.Device) { self.device = device; super.init(device.id) }

  /// Answers a little later, if the connection still stands.
  private func answer(_ body: @escaping (any CBPeripheralDelegate) -> Void) {
    guard state == .connected else { return }
    manager?.later(0.01) { [weak self] in if let self, state == .connected, let delegate { body(delegate) } }
  }
  fileprivate func leave() { for service in found ?? [] { for one in service.found ?? [] { one.isTold = false; one.round += 1 } }; found = nil }
  open func readRSSI() { answer { [self] delegate in delegate.peripheral(self, didReadRSSI: NSNumber(value: device.rssi), error: nil) } }
  open func discoverServices(_ serviceUUIDs: [CBUUID]?) {
    answer { [self] delegate in
      var all = found ?? []
      for group in device.groups where serviceUUIDs?.contains(group.uuid) ?? true && !all.contains(where: { $0.uuid == group.uuid }) { let one = CBService(group.uuid); one.group = group; one.peripheral = self; all.append(one) }
      found = all; delegate.peripheral(self, didDiscoverServices: nil)
    }
  }
  open func discoverIncludedServices(_ includedServiceUUIDs: [CBUUID]?, for service: CBService) { answer { [self] delegate in service.inside = []; delegate.peripheral(self, didDiscoverIncludedServicesFor: service, error: nil) } }
  open func discoverCharacteristics(_ characteristicUUIDs: [CBUUID]?, for service: CBService) {
    answer { [self] delegate in
      var all = service.found ?? []
      for part in service.group?.parts ?? [] where characteristicUUIDs?.contains(part.uuid) ?? true && !all.contains(where: { $0.part === part }) { let one = CBCharacteristic(part.uuid); one.part = part; one.service = service; all.append(one) }
      service.found = all; delegate.peripheral(self, didDiscoverCharacteristicsFor: service, error: nil)
    }
  }
  open func discoverDescriptors(for characteristic: CBCharacteristic) {
    answer { [self] delegate in
      if characteristic.found == nil { characteristic.found = (characteristic.part?.about ?? []).map { let one = CBDescriptor($0.0); one.kept = $0.1; one.characteristic = characteristic; return one } }
      delegate.peripheral(self, didDiscoverDescriptorsFor: characteristic, error: nil)
    }
  }
  open func readValue(for characteristic: CBCharacteristic) {
    answer { [self] delegate in
      guard let part = characteristic.part, part.properties.contains(.read) else { delegate.peripheral(self, didUpdateValueFor: characteristic, error: CBATTError(.readNotPermitted)); return }
      characteristic.now = part.value; delegate.peripheral(self, didUpdateValueFor: characteristic, error: nil)
    }
  }
  open func readValue(for descriptor: CBDescriptor) { answer { [self] delegate in descriptor.value = descriptor.kept; delegate.peripheral(self, didUpdateValueFor: descriptor, error: nil) } }
  open func writeValue(_ data: Data, for descriptor: CBDescriptor) { answer { [self] delegate in descriptor.kept = data; delegate.peripheral(self, didWriteValueFor: descriptor, error: nil) } }
  open func writeValue(_ data: Data, for characteristic: CBCharacteristic, type: CBCharacteristicWriteType) {
    answer { [self] delegate in
      let needed: CBCharacteristicProperties = type == .withResponse ? .write : .writeWithoutResponse
      guard let part = characteristic.part, part.properties.contains(needed) else { if type == .withResponse { delegate.peripheral(self, didWriteValueFor: characteristic, error: CBATTError(.writeNotPermitted)) }; return }
      part.value = data
      if type == .withResponse { delegate.peripheral(self, didWriteValueFor: characteristic, error: nil) }
      if part.echoes, characteristic.isTold { tell(characteristic, data) }
    }
  }
  private func tell(_ characteristic: CBCharacteristic, _ data: Data) { characteristic.now = data; delegate?.peripheral(self, didUpdateValueFor: characteristic, error: nil) }
  open func setNotifyValue(_ enabled: Bool, for characteristic: CBCharacteristic) {
    answer { [self] delegate in
      guard let part = characteristic.part, !part.properties.isDisjoint(with: [.notify, .indicate]) else { delegate.peripheral(self, didUpdateNotificationStateFor: characteristic, error: CBATTError(.requestNotSupported)); return }
      let changes = characteristic.isTold != enabled; characteristic.isTold = enabled; if changes { characteristic.round += 1 }
      delegate.peripheral(self, didUpdateNotificationStateFor: characteristic, error: nil)
      if enabled, changes, !part.notes.isEmpty { send(characteristic, part, 0, characteristic.round) }
    }
  }
  /// Goes through the list again and again.
  private func send(_ characteristic: CBCharacteristic, _ part: Radio.Part, _ index: Int, _ round: Int) {
    manager?.later(max(part.every, 0.01)) { [weak self] in
      guard let self, state == .connected, characteristic.isTold, characteristic.round == round else { return }
      part.value = part.notes[index % part.notes.count]; tell(characteristic, part.value); send(characteristic, part, index + 1, round)
    }
  }
  open func maximumWriteValueLength(for type: CBCharacteristicWriteType) -> Int { type == .withResponse ? 512 : 182 }
  open func openL2CAPChannel(_ PSM: CBL2CAPPSM) { answer { [self] delegate in delegate.peripheral(self, didOpen: nil, error: CBError(.operationNotSupported)) } }
  open func cancelChannelSoundingSession() {}
  open func startChannelSoundingSession(_ configuration: CBChannelSoundingSessionConfiguration) { answer { [self] delegate in delegate.peripheral(self, didCompleteChannelSoundingSession: CBError(.operationNotSupported)) } }
}

/// The phone as a device. Its services and advertising are taken, but nobody else is there to connect.
open class CBPeripheralManager: CBManager, @unchecked Sendable {
  open weak var delegate: (any CBPeripheralManagerDelegate)?
  open private(set) var isAdvertising = false
  private var added: [CBMutableService] = []
  public convenience override init() { self.init(delegate: nil, queue: nil, options: nil) }
  public convenience init(delegate: (any CBPeripheralManagerDelegate)?, queue: DispatchQueue?) { self.init(delegate: delegate, queue: queue, options: nil) }
  public init(delegate: (any CBPeripheralManagerDelegate)?, queue: DispatchQueue?, options: [String: Any]?) {
    self.delegate = delegate; super.init()
    settle(queue) { [weak self] in if let self { self.delegate?.peripheralManagerDidUpdateState(self) } }
  }
  open func startAdvertising(_ advertisementData: [String: Any]?) {
    guard state == .poweredOn else { return }
    later { [weak self] in guard let self else { return }; let again = isAdvertising; isAdvertising = true; delegate?.peripheralManagerDidStartAdvertising(self, error: again ? CBError(.alreadyAdvertising) : nil) }
  }
  open func stopAdvertising() { isAdvertising = false }
  open func add(_ service: CBMutableService) { guard state == .poweredOn else { return }; later { [weak self] in guard let self else { return }; added.append(service); delegate?.peripheralManager(self, didAdd: service, error: nil) } }
  open func remove(_ service: CBMutableService) { added.removeAll { $0 === service } }
  open func removeAllServices() { added = [] }
  open func respond(to request: CBATTRequest, withResult result: CBATTError.Code) {}
  /// Nobody has subscribed, so nothing waits to be sent.
  open func updateValue(_ value: Data, for characteristic: CBMutableCharacteristic, onSubscribedCentrals centrals: [CBCentral]?) -> Bool { state == .poweredOn }
}
