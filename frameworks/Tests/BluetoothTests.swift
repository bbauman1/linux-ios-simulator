import CoreBluetooth

final class Phone: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate, @unchecked Sendable {
  var log: [String] = [], found: [CBPeripheral] = [], heard: [String: Any] = [:]; let bell = DispatchSemaphore(value: 0)
  func note(_ s: String) { log.append(s); bell.signal() }
  func centralManagerDidUpdateState(_ central: CBCentralManager) { note("state \(central.state.rawValue)") }
  func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) { found.append(peripheral); heard = advertisementData; note("found \(peripheral.name ?? "?") \(RSSI)") }
  func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) { note("connected") }
  func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?) { note("disconnected \(error == nil)") }
  func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) { note("services \(peripheral.services?.map(\.uuid.uuidString) ?? [])") }
  func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: (any Error)?) { note("parts \(service.characteristics?.map(\.uuid.uuidString) ?? [])") }
  func peripheral(_ peripheral: CBPeripheral, didDiscoverDescriptorsFor characteristic: CBCharacteristic, error: (any Error)?) { note("about \(characteristic.descriptors?.count ?? -1)") }
  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?) { note("value \(characteristic.value.map { $0.map(String.init).joined(separator: " ") } ?? "none") \((error as? CBATTError)?.code.rawValue ?? 0)") }
  func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor descriptor: CBDescriptor, error: (any Error)?) { note("text \(descriptor.value ?? "none")") }
  func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: (any Error)?) { note("wrote \((error as? CBATTError)?.code.rawValue ?? 0)") }
  func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: (any Error)?) { note("notifies \(characteristic.isNotifying) \(error == nil)") }
  func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: (any Error)?) { note("rssi \(RSSI)") }
}
@main struct Main {
  static func main() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("devices-\(getpid()).json"); defer { try? FileManager.default.removeItem(at: file) }
    try Data("""
      {"devices": [
        {"name": "Strap", "rssi": -48, "manufacturer": "0x4C0001", "services": [
          {"uuid": "180D", "characteristics": [
            {"uuid": "2A37", "properties": ["notify"], "notifies": ["0x0048", "0x0049"], "every": 0.05, "descriptors": {"2901": "Heart Rate"}},
            {"uuid": "2A38", "properties": ["read"], "value": 1},
            {"uuid": "2A39", "properties": ["write", "notify"], "echoes": true}]},
          {"uuid": "180F", "characteristics": [{"uuid": "2A19", "value": 87}]}]},
        {"name": "Lamp", "id": "11111111-2222-3333-4444-555555555555", "connectable": false, "advertises": ["FFE0"]}]}
      """.utf8).write(to: file); setenv("SIM_BLUETOOTH", file.path, 1)
    let phone = Phone(), queue = DispatchQueue(label: "bluetooth"), central = CBCentralManager(delegate: phone, queue: queue)
    /// What comes next, or a mark that nothing came
    func next() -> String { guard phone.bell.wait(timeout: .now() + 3) == .success else { return "nothing" }; return queue.sync { phone.log.removeFirst() } }
    same(next(), "state 5", "on"); central.scanForPeripherals(withServices: nil); check(central.isScanning, "scans"); same([next(), next()], ["found Strap -48", "found Lamp -50"], "both"); central.stopScan()
    central.scanForPeripherals(withServices: [CBUUID(string: "180D")]); same(next(), "found Strap -48", "by service"); queue.sync { check(phone.found[0] === phone.found[2], "the same one") }; central.stopScan(); check(!central.isScanning, "stops")
    same(phone.heard[CBAdvertisementDataManufacturerDataKey] as? Data, Data([0x4C, 0, 1]), "its maker"); same((phone.heard[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID])?.count, 2, "what it offers")
    let strap = phone.found[0]; strap.delegate = phone; strap.discoverServices(nil); same(strap.state, .disconnected, "not connected"); central.connect(strap); same(next(), "connected", "connects, and nothing before that"); same(strap.state, .connected, "its state")
    strap.discoverServices([CBUUID(string: "180D")]); same(next(), "services [\"180D\"]", "one service"); strap.discoverServices(nil); same(next(), "services [\"180D\", \"180F\"]", "all")
    let heart = strap.services![0]; strap.discoverCharacteristics(nil, for: heart); same(next(), "parts [\"2A37\", \"2A38\", \"2A39\"]", "its parts"); let parts = heart.characteristics!
    strap.readValue(for: parts[1]); same(next(), "value 1 0", "reads"); strap.readValue(for: parts[0]); same(next(), "value none 2", "may not be read"); strap.discoverDescriptors(for: parts[0]); same(next(), "about 1", "a descriptor"); strap.readValue(for: parts[0].descriptors![0]); same(next(), "text Heart Rate", "its text")
    strap.setNotifyValue(true, for: parts[0]); same([next(), next(), next(), next()], ["notifies true true", "value 0 72 0", "value 0 73 0", "value 0 72 0"], "tells its values in turn"); strap.setNotifyValue(false, for: parts[0])
    var last = next(); while last.hasPrefix("value") { last = next() }; same(last, "notifies false true", "stops")
    strap.setNotifyValue(true, for: parts[2]); same(next(), "notifies true true", "listens"); strap.writeValue(Data([7]), for: parts[2], type: .withResponse); same([next(), next()], ["wrote 0", "value 7 0"], "an echo"); strap.writeValue(Data([7]), for: parts[1], type: .withResponse); same(next(), "wrote 3", "may not be written")
    strap.setNotifyValue(true, for: parts[1]); same(next(), "notifies false false", "doesn't notify"); strap.readRSSI(); same(next(), "rssi -48", "how near"); same(central.retrieveConnectedPeripherals(withServices: [CBUUID(string: "180F")]).count, 1, "connected ones")
    central.cancelPeripheralConnection(strap); same(next(), "disconnected true", "disconnects, told in the older way"); check(strap.services == nil && !parts[2].isNotifying, "forgets")
    let lamp = central.retrievePeripherals(withIdentifiers: [UUID(uuidString: "11111111-2222-3333-4444-555555555555")!])[0]; central.connect(lamp); same(lamp.state, .connecting, "keeps trying"); central.cancelPeripheralConnection(lamp); same(next(), "disconnected true", "gives up")
    finish("Bluetooth")
  }
}
