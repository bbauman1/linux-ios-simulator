import Matter

/// Asks the system to add a Matter accessory to the app's own home. There are no accessories here, so that fails.
public struct MatterAddDeviceRequest: @unchecked Sendable {
  public struct Home: Hashable, Codable, Sendable { public var displayName: String; public init(displayName: String) { self.displayName = displayName } }
  public struct Room: Hashable, Codable, Sendable { public var displayName: String; public init(displayName: String) { self.displayName = displayName } }
  public struct Topology: Hashable, Codable, Sendable { public var ecosystemName: String, homes: [Home]; public init(ecosystemName: String, homes: [Home]) { self.ecosystemName = ecosystemName; self.homes = homes } }
  public indirect enum DeviceCriteria: Hashable, Codable, Sendable { case allDevices, all([DeviceCriteria]), any([DeviceCriteria]), commissioningID(UUID), fabricNode(rootPublicKey: Data, nodeID: UInt64), not(DeviceCriteria), productID(Int), serialNumber(String), vendorID(Int) }
  public static var isSupported: Bool { false }
  public var topology: Topology, setupPayload: MTRSetupPayload?, showDeviceCriteria: DeviceCriteria, shouldScanNetworks: Bool
  public init(topology: Topology, setupPayload: MTRSetupPayload? = nil, showing deviceCriteria: DeviceCriteria = .allDevices, shouldScanNetworks: Bool = true) { self.topology = topology; self.setupPayload = setupPayload; showDeviceCriteria = deviceCriteria; self.shouldScanNetworks = shouldScanNetworks }
  public func perform() async throws { throw _unavailable() }
}
