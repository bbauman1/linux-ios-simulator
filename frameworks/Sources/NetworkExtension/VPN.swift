import Foundation
import FoundationAdditions

// VPN settings, kept in the app's home folder, and connections that go through the states of real ones. No traffic is sent through a tunnel.
// SIM_VPN=connect lets them connect, without it they fail after a moment, as they do when a server doesn't answer.

extension NSNotification.Name {
  public static let NEVPNStatusDidChange = NSNotification.Name("com.apple.networkextension.statuschange")
  public static let NEVPNConfigurationChange = NSNotification.Name("com.apple.networkextension.configurationchange")
}

private final class Settings: @unchecked Sendable {
  static let shared = Settings()
  private let lock = NSRecursiveLock(), file = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Preferences/com.apple.networkextension.plist")
  private var saved: [[String: Any]]
  var isAllowed: Bool
  init() {
    let all = (try? Data(contentsOf: file)).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [String: Any]
    saved = all?["configurations"] as? [[String: Any]] ?? []; isAllowed = all?["allowed"] as? Bool ?? false
  }
  func all(_ kind: String) -> [[String: Any]] { lock.withLock { saved.filter { $0["kind"] as? String == kind } } }
  /// nil removes it.
  func set(_ id: String, _ value: [String: Any]?) throws {
    try lock.withLock {
      var next = saved
      if let at = next.firstIndex(where: { $0["id"] as? String == id }) { if let value { next[at] = value } else { next.remove(at: at) } } else if let value { next.append(value) }
      let data = try PropertyListSerialization.data(fromPropertyList: ["allowed": isAllowed, "configurations": next] as [String: Any], format: .binary, options: 0)
      try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try data.write(to: file, options: .atomic); saved = next
    }
  }
}

open class NEVPNManager: NSObject, @unchecked Sendable {
  private static let one = NEVPNManager()
  open class func shared() -> NEVPNManager { one }
  open var isEnabled = false, isOnDemandEnabled = false
  open var protocolConfiguration: NEVPNProtocol?
  open var `protocol`: NEVPNProtocol? { get { protocolConfiguration } set { protocolConfiguration = newValue } }
  open var localizedDescription: String?
  open var onDemandRules: [NEOnDemandRule]?
  open private(set) lazy var connection: NEVPNConnection = makeConnection()
  fileprivate var id = "personal", isSaved = false, needsLoading = true
  fileprivate var kind: String { "personal" }
  fileprivate func makeConnection() -> NEVPNConnection { NEVPNConnection(self) }

  fileprivate func read(_ d: [String: Any]) {
    isSaved = true; isEnabled = d["enabled"] as? Bool ?? false; isOnDemandEnabled = d["onDemand"] as? Bool ?? false; localizedDescription = d["name"] as? String
    guard let p = d["protocol"] as? [String: Any] else { return }
    let new: NEVPNProtocol
    switch p["type"] as? String {
    case "ikev2": let it = NEVPNProtocolIKEv2(); it.remoteIdentifier = p["remote"] as? String; it.localIdentifier = p["local"] as? String; new = it
    case "ipsec": let it = NEVPNProtocolIPSec(); it.remoteIdentifier = p["remote"] as? String; it.localIdentifier = p["local"] as? String; new = it
    case "tunnel": let it = NETunnelProviderProtocol(); it.providerBundleIdentifier = p["provider"] as? String; it.providerConfiguration = p["configuration"] as? [String: Any]; new = it
    default: new = NEVPNProtocol()
    }
    new.serverAddress = p["server"] as? String; new.username = p["user"] as? String; new.passwordReference = p["password"] as? Data
    new.includeAllNetworks = p["everything"] as? Bool ?? false; new.disconnectOnSleep = p["sleeps"] as? Bool ?? false; protocolConfiguration = new
  }
  private var written: [String: Any] {
    var d: [String: Any] = ["id": id, "kind": kind, "enabled": isEnabled, "onDemand": isOnDemandEnabled], p: [String: Any] = [:]
    d["name"] = localizedDescription; guard let now = protocolConfiguration else { return d }
    p["server"] = now.serverAddress; p["user"] = now.username; p["password"] = now.passwordReference; p["everything"] = now.includeAllNetworks; p["sleeps"] = now.disconnectOnSleep
    if let it = now as? NEVPNProtocolIPSec { p["type"] = it is NEVPNProtocolIKEv2 ? "ikev2" : "ipsec"; p["remote"] = it.remoteIdentifier; p["local"] = it.localIdentifier }
    if let it = now as? NETunnelProviderProtocol { p["type"] = "tunnel"; p["provider"] = it.providerBundleIdentifier; p["configuration"] = it.providerConfiguration }
    d["protocol"] = p; return d
  }

  open func loadFromPreferences(completionHandler: @escaping ((any Error)?) -> Void) {
    if let d = Settings.shared.all(kind).first(where: { $0["id"] as? String == id }) { read(d); connection.known() }
    main { completionHandler(nil) }
  }
  open func saveToPreferences(completionHandler: (((any Error)?) -> Void)? = nil) {
    nonisolated(unsafe) let done = completionHandler
    guard protocolConfiguration != nil else { return main { done?(NEVPNError(.configurationInvalid)) } }
    let save: @Sendable (Bool) -> Void = { [self] allowed in
      guard allowed else { return main { done?(NEVPNError(.configurationReadWriteFailed, userInfo: [NSLocalizedDescriptionKey: "permission denied"])) } }
      Settings.shared.isAllowed = true
      do { try Settings.shared.set(id, written) } catch { return main { done?(NEVPNError(.configurationReadWriteFailed, userInfo: [NSLocalizedDescriptionKey: "\(error)"])) } }
      isSaved = true
      main { [self] in connection.known(); NotificationCenter.default.post(name: .NEVPNConfigurationChange, object: self); done?(nil) }
    }
    if Settings.shared.isAllowed { return save(true) }
    let app = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ProcessInfo.processInfo.processName
    simulatorAsk(identifier: "vpn", title: "“\(app)” Would Like to Add VPN Configurations", message: "All network activity on this iPhone may be filtered or monitored when using VPN.", answer: save)
  }
  open func removeFromPreferences(completionHandler: (((any Error)?) -> Void)? = nil) {
    nonisolated(unsafe) let done = completionHandler
    do { try Settings.shared.set(id, nil) } catch { return main { done?(NEVPNError(.configurationReadWriteFailed)) } }
    isSaved = false; isEnabled = false; protocolConfiguration = nil; connection.forgotten()
    main { [self] in NotificationCenter.default.post(name: .NEVPNConfigurationChange, object: self); done?(nil) }
  }
  open func loadFromPreferences() async throws { try await finished { loadFromPreferences(completionHandler: $0) } }
  open func saveToPreferences() async throws { try await finished { saveToPreferences(completionHandler: $0) } }
  open func removeFromPreferences() async throws { try await finished { removeFromPreferences(completionHandler: $0) } }
}
private func main(_ body: @escaping () -> Void) { nonisolated(unsafe) let body = body; DispatchQueue.main.async { body() } }
private func finished(_ start: (@escaping ((any Error)?) -> Void) -> Void) async throws {
  try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in start { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } }
}

open class NEVPNConnection: NSObject, @unchecked Sendable {
  private weak var owner: NEVPNManager?
  open var manager: NEVPNManager { owner ?? .shared() }
  open private(set) var status = NEVPNStatus.invalid
  open private(set) var connectedDate: Date?
  private var turn = 0, lastError: (any Error)?
  public override init() {}
  fileprivate init(_ manager: NEVPNManager) { owner = manager }

  private func become(_ new: NEVPNStatus) {
    guard new != status else { return }
    status = new; if new == .connected { connectedDate = Date() } else if new != .reasserting { connectedDate = nil }
    main { [self] in NotificationCenter.default.post(name: .NEVPNStatusDidChange, object: self) }
  }
  fileprivate func known() { if status == .invalid { become(.disconnected) } }
  fileprivate func forgotten() { turn += 1; become(.invalid) }
  private func later(_ seconds: Double, _ body: @escaping () -> Void) {
    turn += 1; let mine = turn; nonisolated(unsafe) let body = body
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [self] in if turn == mine { body() } }
  }
  open func startVPNTunnel() throws { try startVPNTunnel(options: nil) }
  open func startVPNTunnel(options: [String: NSObject]?) throws {
    guard manager.isSaved, manager.protocolConfiguration != nil else { throw NEVPNError(.configurationInvalid) }
    guard manager.isEnabled else { throw NEVPNError(.configurationDisabled) }
    guard status == .disconnected || status == .disconnecting else { return }
    become(.connecting); lastError = nil
    later(0.5) { [self] in
      if let word = ProcessInfo.processInfo.environment["SIM_VPN"], ["connect", "connected", "1"].contains(word) { return become(.connected) }
      lastError = NSError(domain: NEVPNConnectionErrorDomain, code: NEVPNConnectionError.serverNotResponding.rawValue, userInfo: [NSLocalizedDescriptionKey: "The VPN server did not respond."])
      simulatorHint("SIM_VPN", "The VPN could not connect. Start the app with SIM_VPN=connect to let it believe that it is connected."); become(.disconnected)
    }
  }
  open func stopVPNTunnel() {
    guard status == .connected || status == .connecting || status == .reasserting else { return }
    become(.disconnecting); later(0.2) { [self] in become(.disconnected) }
  }
  open func fetchLastDisconnectError(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(lastError) }
  open func fetchLastDisconnectError() async throws { if let lastError { throw lastError } }
}
/// The app's own tunnel. Its extension doesn't run here, so it gets no messages.
open class NETunnelProviderSession: NEVPNConnection, @unchecked Sendable {
  open func startTunnel(options: [String: Any]? = nil) throws { try startVPNTunnel(options: nil) }
  open func stopTunnel() { stopVPNTunnel() }
  open func sendProviderMessage(_ message: Data, responseHandler: ((Data?) -> Void)? = nil) throws {
    guard manager.isSaved else { throw NEVPNError(.configurationInvalid) }
    if let responseHandler { main { responseHandler(nil) } }
  }
}
open class NETunnelProviderManager: NEVPNManager, @unchecked Sendable {
  private static let lock = NSLock(); nonisolated(unsafe) private static var open: [String: NETunnelProviderManager] = [:]
  open internal(set) var routingMethod = NETunnelProviderRoutingMethod.destinationIP
  open var appRules: [NEAppRule] = [], excludedDomains: [String] = [], associatedDomains: [String] = [], calendarDomains: [String] = [], contactsDomains: [String] = [], mailDomains: [String] = [], safariDomains: [String] = []
  public override init() { super.init(); id = UUID().uuidString }
  fileprivate override var kind: String { "tunnel" }
  fileprivate override func makeConnection() -> NEVPNConnection { NETunnelProviderSession(self) }
  open func copyAppRules() -> [NEAppRule]? { appRules.isEmpty ? nil : appRules }
  open class func forPerAppVPN() -> NETunnelProviderManager { let it = NETunnelProviderManager(); it.routingMethod = .sourceApplication; return it }
  /// The same settings always come with the same connection, so an app that loads them again sees that it is connected.
  open class func loadAllFromPreferences(completionHandler: @escaping ([NETunnelProviderManager]?, (any Error)?) -> Void) {
    let all = Settings.shared.all("tunnel").map { d in
      let id = d["id"] as? String ?? "", it = lock.withLock { () -> NETunnelProviderManager in if let it = open[id] { return it }; let it = NETunnelProviderManager(); it.id = id; open[id] = it; return it }
      it.read(d); it.connection.known(); return it
    }
    main { completionHandler(all, nil) }
  }
  open class func loadAllFromPreferences() async throws -> [NETunnelProviderManager] {
    nonisolated(unsafe) var found: [NETunnelProviderManager] = []; try await finished { done in loadAllFromPreferences { found = $0 ?? []; done($1) } }; return found
  }
  open override func saveToPreferences(completionHandler: (((any Error)?) -> Void)? = nil) { Self.lock.withLock { Self.open[id] = self }; super.saveToPreferences(completionHandler: completionHandler) }
}
