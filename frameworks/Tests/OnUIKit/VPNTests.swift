import NetworkExtension

@MainActor func wait(_ until: () -> Bool) async { for _ in 0..<150 where !until() { try? await Task.sleep(nanoseconds: 20_000_000) } }
@main struct VPNTests {
  /// The program starts itself again to see what stays.
  @MainActor static func main() async throws {
    let again = CommandLine.arguments.contains("again"), connects = ProcessInfo.processInfo.environment["SIM_VPN"] == "connect"
    if again {
      let all = try await NETunnelProviderManager.loadAllFromPreferences(); same(all.map(\.localizedDescription), ["Mine"], "kept"); let settings = all.first?.protocolConfiguration as? NETunnelProviderProtocol
      same(settings?.serverAddress, "vpn.example.com", "address"); same(settings?.providerConfiguration?["port"] as? Int, 51820, "the app's own settings"); check(all.first?.isEnabled == true, "on")
      finish("VPN, second start")
    }
    var log: [NEVPNStatus] = []; let ear = NotificationCenter.default.addObserver(forName: .NEVPNStatusDidChange, object: nil, queue: nil) { log.append(($0.object as! NEVPNConnection).status) }
    let first = try await NETunnelProviderManager.loadAllFromPreferences(); same(first.count, 0, "none at first")
    let mine = NETunnelProviderManager(), settings = NETunnelProviderProtocol(); same(mine.connection.status, .invalid, "not set up"); check(mine.connection is NETunnelProviderSession, "a session")
    do { try await mine.saveToPreferences(); check(false, "nothing to save") } catch { same((error as? NEVPNError)?.code, .configurationInvalid, "nothing to save") }
    settings.serverAddress = "vpn.example.com"; settings.providerBundleIdentifier = "org.test.tunnel"; settings.providerConfiguration = ["port": 51820]; mine.protocolConfiguration = settings; mine.localizedDescription = "Mine"
    try await mine.saveToPreferences(); await wait { !log.isEmpty }; same(log, [.disconnected], "set up")
    do { try mine.connection.startVPNTunnel(); check(false, "off") } catch { same((error as? NEVPNError)?.code, .configurationDisabled, "off") }
    mine.isEnabled = true; try await mine.saveToPreferences(); let loaded = try await NETunnelProviderManager.loadAllFromPreferences(); check(loaded.count == 1 && loaded[0] === mine, "the same one")
    log = []; try (mine.connection as! NETunnelProviderSession).startTunnel(options: [:]); same(mine.connection.status, .connecting, "tries"); await wait { log.count == 2 }
    if connects {
      same(log, [.connecting, .connected], "connected"); check(mine.connection.connectedDate != nil, "since"); mine.connection.stopVPNTunnel(); await wait { log.count == 4 }; same(log.suffix(2), [.disconnecting, .disconnected], "stopped")
    } else {
      same(log, [.connecting, .disconnected], "no answer"); do { try await mine.connection.fetchLastDisconnectError(); check(false, "why") } catch { same((error as NSError).code, NEVPNConnectionError.serverNotResponding.rawValue, "why") }
    }
    let process = Process(); process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0]); process.arguments = ["again"]; try process.run(); process.waitUntilExit(); same(process.terminationStatus, 0, "second start")
    try await mine.removeFromPreferences(); same(mine.connection.status, .invalid, "removed"); let none = try await NETunnelProviderManager.loadAllFromPreferences(); check(none.isEmpty, "gone")
    let own = NEVPNManager.shared(), ike = NEVPNProtocolIKEv2(); ike.remoteIdentifier = "r"; own.protocolConfiguration = ike; try await own.saveToPreferences(); own.protocolConfiguration = nil; try await own.loadFromPreferences(); same((own.protocolConfiguration as? NEVPNProtocolIKEv2)?.remoteIdentifier, "r", "personal VPN")
    try await own.removeFromPreferences(); _ = ear; finish("VPN")
  }
}
