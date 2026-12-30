import Foundation
import Glibc

private func checked(_ type: String) -> String {
    let good = (1...15).contains(type.utf8.count) && type.utf8.allSatisfy { (97...122).contains($0) || (65...90).contains($0) || (48...57).contains($0) || $0 == 45 }
        && type.contains { $0.isLetter } && !type.hasPrefix("-") && !type.hasSuffix("-") && !type.contains("--")
    precondition(good, "\"\(type)\" can't be a service type: it has 1 to 15 letters, digits and single hyphens, with at least one letter")
    return type
}

public protocol MCNearbyServiceAdvertiserDelegate: NSObjectProtocol {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void)
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: any Error)
}
extension MCNearbyServiceAdvertiserDelegate { public func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: any Error) {} }

open class MCNearbyServiceAdvertiser: NSObject, @unchecked Sendable {
    open weak var delegate: (any MCNearbyServiceAdvertiserDelegate)?
    public let myPeerID: MCPeerID, discoveryInfo: [String: String]?, serviceType: String
    private var door: Door?, file: URL?, invitations: [ObjectIdentifier: Wire] = [:]

    public init(peer myPeerID: MCPeerID, discoveryInfo info: [String: String]?, serviceType: String) {
        self.myPeerID = myPeerID; discoveryInfo = info; self.serviceType = checked(serviceType)
    }
    deinit { stopAdvertisingPeer() }

    open func startAdvertisingPeer() {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard door == nil, let folder = Nearby.folder else { return }
        door = Door { [weak self] wire in self?.answer(wire) }
        guard let door else { return Nearby.delegates.async { [weak self] in self.map { $0.delegate?.advertiser($0, didNotStartAdvertisingPeer: MCError(.unavailable)) } } }
        let file = folder.appendingPathComponent(Nearby.newID() + ".json")
        try? JSONEncoder().encode(Announcement(service: serviceType, peer: myPeerID.record, info: discoveryInfo, address: door.address, process: getpid())).write(to: file, options: .atomic)
        self.file = file
    }
    open func stopAdvertisingPeer() {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        if let file { unlink(file.path) }
        file = nil; door = nil
    }
    private func answer(_ wire: Wire) {
        let key = ObjectIdentifier(wire)
        Nearby.lock.withLock { invitations[key] = wire }
        wire.onEnd = { [weak self] in Nearby.lock.withLock { self?.invitations[key] = nil } }
        wire.onMessage = { [weak self, weak wire] message, context in
            guard case .invite(let peer) = message, let wire else { return }
            Nearby.delegates.async {
                guard let self, let delegate = self.delegate else { return wire.send(.answer(address: nil)) }
                delegate.advertiser(self, didReceiveInvitationFromPeer: MCPeerID(peer), withContext: context.isEmpty ? nil : context) { accepts, session in
                    guard Nearby.lock.withLock({ self.invitations.removeValue(forKey: key) }) != nil else { return }
                    let address = accepts ? session?.open() : nil
                    if address != nil { session!.expect(peer) }
                    wire.onEnd = nil
                    wire.send(.answer(address: address)); wire.close()
                }
            }
        }
    }
}

public protocol MCNearbyServiceBrowserDelegate: NSObjectProtocol {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?)
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID)
    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: any Error)
}
extension MCNearbyServiceBrowserDelegate { public func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: any Error) {} }

open class MCNearbyServiceBrowser: NSObject, @unchecked Sendable {
    open weak var delegate: (any MCNearbyServiceBrowserDelegate)?
    public let myPeerID: MCPeerID, serviceType: String
    private var timer: (any DispatchSourceTimer)?, found: [String: Announcement] = [:]

    public init(peer myPeerID: MCPeerID, serviceType: String) { self.myPeerID = myPeerID; self.serviceType = checked(serviceType) }
    deinit { timer?.cancel() }

    open func startBrowsingForPeers() {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard timer == nil, Nearby.folder != nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: Nearby.queue)
        timer.schedule(deadline: .now(), repeating: 0.3)
        timer.setEventHandler { [weak self] in self?.look() }
        self.timer = timer
        timer.resume()
    }
    open func stopBrowsingForPeers() { Nearby.lock.withLock { timer?.cancel(); timer = nil; found = [:] } }

    /// The advertisers in the folder. Files of apps that have ended go away here.
    private func announcements() -> [String: Announcement] {
        guard let folder = Nearby.folder, let files = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return [:] }
        var all: [String: Announcement] = [:]
        for file in files.sorted() where file.hasSuffix(".json") {
            let url = folder.appendingPathComponent(file)
            guard let data = try? Data(contentsOf: url), let one = try? JSONDecoder().decode(Announcement.self, from: data) else { continue }
            if !Nearby.isAlive(one.process) { unlink(url.path); unlink(one.address); continue }
            if one.service == serviceType, one.peer.id != myPeerID.record.id { all[one.peer.id] = one }
        }
        return all
    }
    private func look() {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard timer != nil else { return }
        let now = announcements()
        for (id, one) in found where now[id]?.address != one.address { Nearby.delegates.async { [weak self] in self.map { $0.delegate?.browser($0, lostPeer: MCPeerID(one.peer)) } } }
        for one in now.values.sorted(by: { $0.peer.name < $1.peer.name }) where found[one.peer.id]?.address != one.address {
            Nearby.delegates.async { [weak self] in self.map { $0.delegate?.browser($0, foundPeer: MCPeerID(one.peer), withDiscoveryInfo: one.info) } }
        }
        found = now
    }

    open func invitePeer(_ peerID: MCPeerID, to session: MCSession, withContext context: Data?, timeout: TimeInterval) {
        Nearby.queue.async { [self] in
            session.expect(peerID.record)
            guard let place = announcements()[peerID.record.id] else { return session.giveUp(peerID.record) }
            let wire = Wire(to: place.address)
            nonisolated(unsafe) var isOpen = true
            // The wire keeps the session until there is an answer.
            func end(_ address: String?) {
                guard isOpen else { return }
                isOpen = false; wire.onEnd = nil; wire.onMessage = nil; wire.close()
                if let address { session.join(Place(peer: peerID.record, address: address), isExpected: true) } else { session.giveUp(peerID.record) }
            }
            wire.onEnd = { end(nil) }
            wire.onMessage = { message, _ in if case .answer(let address) = message { end(address) } }
            wire.start(); wire.send(.invite(myPeerID.record), context ?? Data())
            Nearby.queue.asyncAfter(deadline: .now() + (timeout > 0 ? timeout : 30)) { end(nil) }
        }
    }
}
