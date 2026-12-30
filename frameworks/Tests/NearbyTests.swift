import Foundation
import _MultipeerConnectivityCore

/// One device: it advertises, browses, and keeps what happened.
final class Device: NSObject, MCSessionDelegate, MCNearbyServiceAdvertiserDelegate, MCNearbyServiceBrowserDelegate, @unchecked Sendable {
    let peer: MCPeerID, session: MCSession, advertiser: MCNearbyServiceAdvertiser, browser: MCNearbyServiceBrowser
    var accepts = true, invites = false
    private let lock = NSLock(); private var all: [String] = [], peers: [String: MCPeerID] = [:]
    init(_ name: String, service: String = "test-game", info: [String: String]? = nil) {
        peer = MCPeerID(displayName: name); session = MCSession(peer: peer)
        advertiser = MCNearbyServiceAdvertiser(peer: peer, discoveryInfo: info, serviceType: service); browser = MCNearbyServiceBrowser(peer: peer, serviceType: service)
        super.init()
        session.delegate = self; advertiser.delegate = self; browser.delegate = self
    }
    func note(_ text: String) { lock.withLock { all.append(text) } }
    var log: [String] { lock.withLock { all } }
    func found(_ name: String) -> MCPeerID? { lock.withLock { peers[name] } }
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) { note("\(peerID.displayName) \(state)") }
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        let text = data.count < 100 ? String(decoding: data, as: UTF8.self) : "\(data.count) bytes"
        note("\(peerID.displayName): \(text)")
        if text == "ping" { try? session.send(Data("pong".utf8), toPeers: [peerID], with: .reliable) }
    }
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) { note("\(resourceName) \(progress.totalUnitCount)") }
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: (any Error)?) {
        note("\(resourceName) sum \(localURL.flatMap { try? Data(contentsOf: $0) }.map { $0.reduce(0) { $0 + Int($1) } } ?? -1) \(error == nil)")
    }
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        note("invited by \(peerID.displayName) with \(context.map { String(decoding: $0, as: UTF8.self) } ?? "nothing")"); invitationHandler(accepts, session)
    }
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        lock.withLock { peers[peerID.displayName] = peerID }; note("found \(peerID.displayName) \(info ?? [:])")
        if invites { browser.invitePeer(peerID, to: session, withContext: nil, timeout: 5) }
    }
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) { note("lost \(peerID.displayName)") }
}

@main struct Tests {
    static func soon(_ what: String, line: Int = #line, _ test: () -> Bool) {
        for _ in 0..<200 { if test() { return check(true, what) }; usleep(25_000) }
        check(false, what, line: line)
    }
    static func main() async throws {
        if CommandLine.arguments.dropFirst().first == "other" {
            // Another app, which joins whoever invites it until it is killed.
            let device = Device("Other", info: ["level": "3"]); device.advertiser.startAdvertisingPeer()
            while true { try await Task.sleep(nanoseconds: 1_000_000_000) }
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("near-\(UUID().uuidString.prefix(8))")
        setenv("SIM_NEARBY", folder.path, 1)
        let other = Process(); other.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); other.arguments = ["other"]
        other.environment = ProcessInfo.processInfo.environment; other.environment!["SIM_NEARBY"] = folder.path
        try other.run()

        // Two apps
        let a = Device("A"); a.browser.startBrowsingForPeers()
        soon("finds the other app") { a.log.contains(#"found Other ["level": "3"]"#) }
        guard let peer = a.found("Other") else { print(a.log); finish("MultipeerConnectivity") }
        a.browser.invitePeer(peer, to: a.session, withContext: Data("hello".utf8), timeout: 5)
        soon("connected") { a.log.contains("Other connected") }
        same(a.log.filter { $0.hasPrefix("Other") }, ["Other connecting", "Other connected"], "states"); same(a.session.connectedPeers, [peer], "peers")
        try a.session.send(Data("ping".utf8), toPeers: [peer], with: .reliable)
        soon("answered") { a.log.contains("Other: pong") }
        do { try a.session.send(Data(), toPeers: [MCPeerID(displayName: "Nobody")], with: .reliable); check(false, "sent to nobody") } catch { same((error as? MCError)?.code, .notConnected, "sent to nobody") }
        kill(other.processIdentifier, SIGKILL); other.waitUntilExit()
        soon("the other app ended") { a.log.contains("Other notConnected") && a.log.contains("lost Other") }
        same(a.session.connectedPeers, [], "nobody left")

        // Three devices, of which one invites the others
        let b = Device("B"), c = Device("C"), d = Device("D", service: "other-game"), no = Device("No"); no.accepts = false
        for device in [b, c, d, no] { device.advertiser.startAdvertisingPeer() }
        a.invites = true
        soon("everyone is connected to everyone") { [a, b, c].allSatisfy { $0.session.connectedPeers.count == 2 } }
        soon("refused") { a.log.contains("No notConnected") }
        check(b.log.contains("invited by A with nothing") && b.log.contains("C connected") && c.log.contains("B connected"), "B and C met through A")
        check(!a.log.contains { $0.contains("D") }, "another service")
        try b.session.send(Data(repeating: 1, count: 3_000_000), toPeers: b.session.connectedPeers, with: .reliable)
        soon("a large message for both") { a.log.contains("B: 3000000 bytes") && c.log.contains("B: 3000000 bytes") }
        for n in 0..<200 { try c.session.send(Data("n\(n)".utf8), toPeers: [b.peer], with: .reliable) }
        soon("many messages") { b.log.contains("C: n199") }
        same(b.log.filter { $0.hasPrefix("C: n") }, (0..<200).map { "C: n\($0)" }, "in order")

        // Files
        let file = folder.appendingPathComponent("photo"); try Data(repeating: 2, count: 200_001).write(to: file)
        nonisolated(unsafe) var ended: [String] = []
        let progress = a.session.sendResource(at: file, withName: "photo", toPeer: b.peer) { ended.append("\($0 == nil)") }
        soon("a file") { b.log.contains("photo sum 400002 true") && ended == ["true"] }
        check(b.log.contains("photo 200001") && progress?.isFinished == true, "progress")
        try Data().write(to: file); _ = a.session.sendResource(at: file, withName: "empty", toPeer: c.peer) { ended.append("\($0 == nil)") }
        soon("an empty file") { c.log.contains("empty sum 0 true") && ended.count == 2 }

        b.session.disconnect()
        soon("B left") { a.session.connectedPeers == [c.peer] && c.session.connectedPeers == [a.peer] && b.log.contains("A notConnected") }
        b.advertiser.stopAdvertisingPeer(); soon("B can't be found") { a.log.contains("lost B") }
        let kept = try NSKeyedUnarchiver.unarchivedObject(ofClass: MCPeerID.self, from: NSKeyedArchiver.archivedData(withRootObject: b.peer, requiringSecureCoding: true))
        check(kept == b.peer && MCPeerID(displayName: "B") != b.peer, "a peer that is kept")
        try? FileManager.default.removeItem(at: folder)
        finish("MultipeerConnectivity")
    }
}
