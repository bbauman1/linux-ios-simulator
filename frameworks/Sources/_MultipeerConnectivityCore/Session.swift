@_exported import Foundation

public let MCErrorDomain = "MCErrorDomain"
public let kMCSessionMinimumNumberOfPeers = 2, kMCSessionMaximumNumberOfPeers = 8

public struct MCError: CustomNSError, LocalizedError, Hashable, Sendable {
    public enum Code: Int, Sendable { case unknown, notConnected, invalidParameter, unsupported, timedOut, cancelled, unavailable }
    public let code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { MCErrorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorUserInfo: [String: Any] { errorDescription.map { [NSLocalizedDescriptionKey: $0] } ?? [:] }
    public var errorDescription: String? {
        switch code {
        case .unknown: "Unknown error"
        case .notConnected: "Peer is not connected"
        case .invalidParameter: "Invalid parameter"
        case .unsupported: "Not supported"
        case .timedOut: "Timed out"
        case .cancelled: "Cancelled"
        case .unavailable: "Unavailable"
        }
    }
    public static var unknown: Code { .unknown }
    public static var notConnected: Code { .notConnected }
    public static var invalidParameter: Code { .invalidParameter }
    public static var unsupported: Code { .unsupported }
    public static var timedOut: Code { .timedOut }
    public static var cancelled: Code { .cancelled }
    public static var unavailable: Code { .unavailable }
}

public class MCPeerID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let record: PeerRecord
    public var displayName: String { record.name }
    public init(displayName myDisplayName: String) {
        precondition((1...63).contains(myDisplayName.utf8.count), "The name of a peer has 1 to 63 bytes")
        record = PeerRecord(id: Nearby.newID(), name: myDisplayName)
    }
    init(_ record: PeerRecord) { self.record = record }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(record.id as NSString, forKey: "id"); coder.encode(record.name as NSString, forKey: "name") }
    public required init?(coder: NSCoder) {
        guard let id = coder.decodeObject(of: NSString.self, forKey: "id"), let name = coder.decodeObject(of: NSString.self, forKey: "name") else { return nil }
        record = PeerRecord(id: id as String, name: name as String)
    }
    /// Two peers with one name are not the same.
    public override func isEqual(_ object: Any?) -> Bool { (object as? MCPeerID)?.record.id == record.id }
    public override var hash: Int { record.id.hashValue }
    public override var description: String { "<MCPeerID: DisplayName = \(displayName)>" }
}

public enum MCSessionState: Int, Sendable { case notConnected, connecting, connected }
public enum MCSessionSendDataMode: Int, Sendable { case reliable, unreliable }
public enum MCEncryptionPreference: Int, Sendable { case optional, required, none }

public protocol MCSessionDelegate: NSObjectProtocol {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState)
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID)
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID)
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress)
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: (any Error)?)
    // Optional in Objective-C.
    func session(_ session: MCSession, didReceiveCertificate certificate: [Any]?, fromPeer peerID: MCPeerID, certificateHandler: @escaping (Bool) -> Void)
}
extension MCSessionDelegate {
    public func session(_ session: MCSession, didReceiveCertificate certificate: [Any]?, fromPeer peerID: MCPeerID, certificateHandler: @escaping (Bool) -> Void) { certificateHandler(true) }
}

/// A group in which everyone is connected to everyone.
open class MCSession: NSObject, @unchecked Sendable {
    open weak var delegate: (any MCSessionDelegate)?
    public let myPeerID: MCPeerID, securityIdentity: [Any]?, encryptionPreference: MCEncryptionPreference

    private final class Link {
        let peer: MCPeerID, wire: Wire, address: String
        var arriving: [String: (name: String, file: URL, handle: FileHandle, progress: Progress)] = [:]
        var leaving: [String: (((any Error)?) -> Void)?] = [:]
        init(_ peer: MCPeerID, _ wire: Wire, _ address: String) { self.peer = peer; self.wire = wire; self.address = address }
    }
    private var links: [Link] = [], waiting: [ObjectIdentifier: Wire] = [:], connecting: Set<String> = [], door: Door?

    public convenience init(peer myPeerID: MCPeerID) { self.init(peer: myPeerID, securityIdentity: nil, encryptionPreference: .optional) }
    public init(peer myPeerID: MCPeerID, securityIdentity identity: [Any]?, encryptionPreference: MCEncryptionPreference) {
        self.myPeerID = myPeerID; securityIdentity = identity; self.encryptionPreference = encryptionPreference
        super.init()
    }
    deinit { for wire in links.map(\.wire) + waiting.values { wire.onMessage = nil; wire.onEnd = nil; wire.close() } }

    open var connectedPeers: [MCPeerID] { Nearby.lock.withLock { links.map(\.peer) } }

    // MARK: Joining
    /// Where others reach this session. nil if there is nobody nearby.
    func open() -> String? {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        if door == nil { door = Door { [weak self] wire in self?.greet(wire, says: false) } }
        return door?.address
    }
    /// An invited peer is expected already.
    func join(_ place: Place, isExpected: Bool = false) {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        if !isExpected { if connecting.contains(place.peer.id) { return }; expect(place.peer) }
        guard open() != nil, connecting.contains(place.peer.id), !links.contains(where: { $0.peer.record == place.peer }) else { return }
        let wire = Wire(to: place.address)
        greet(wire, says: true, to: place.peer); wire.start()
    }
    func expect(_ peer: PeerRecord) { Nearby.lock.withLock { if !links.contains(where: { $0.peer.record == peer }), connecting.insert(peer.id).inserted { tell(MCPeerID(peer), .connecting) } } }
    func giveUp(_ peer: PeerRecord) { Nearby.lock.withLock { if connecting.remove(peer.id) != nil { tell(MCPeerID(peer), .notConnected) } } }

    private func greet(_ wire: Wire, says first: Bool, to peer: PeerRecord? = nil) {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        let key = ObjectIdentifier(wire)
        waiting[key] = wire
        wire.onEnd = { [weak self] in Nearby.lock.withLock { self?.waiting[key] = nil; if let peer { self?.giveUp(peer) } } }
        wire.onMessage = { [weak self, weak wire] message, _ in if case .hello(let place) = message, let wire { self?.welcome(place, wire, answers: !first) } }
        if first, let address = open() { wire.send(.hello(Place(peer: myPeerID.record, address: address))) }
    }
    private func welcome(_ place: Place, _ wire: Wire, answers: Bool) {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        waiting[ObjectIdentifier(wire)] = nil
        guard let address = open(), !links.contains(where: { $0.peer.record == place.peer }) else { wire.onEnd = nil; wire.onMessage = nil; return wire.close() }
        if answers { wire.send(.hello(Place(peer: myPeerID.record, address: address))) }
        let link = Link(MCPeerID(place.peer), wire, place.address)
        wire.onEnd = { [weak self, weak link] in if let link { self?.lost(link) } }
        wire.onMessage = { [weak self, weak link] message, body in if let link { self?.take(message, body, link) } }
        // Everyone learns of the others, and the peer with the smaller id connects.
        wire.send(.others(links.map { Place(peer: $0.peer.record, address: $0.address) }))
        for other in links { other.wire.send(.others([place])) }
        links.append(link); connecting.remove(place.peer.id)
        tell(link.peer, .connected)
    }
    private func lost(_ link: Link) {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard let index = links.firstIndex(where: { $0 === link }) else { return }
        links.remove(at: index)
        for (_, item) in link.arriving { finish(item.name, item.file, item.handle, link.peer, MCError(.notConnected)) }
        for done in link.leaving.values { Nearby.delegates.async { done?(MCError(.notConnected)) } }
        tell(link.peer, .notConnected)
    }
    open func disconnect() {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        door = nil; connecting = []
        for wire in waiting.values { wire.onEnd = nil; wire.close() }
        waiting = [:]
        for link in links { link.wire.onEnd = nil; link.wire.onMessage = nil; link.wire.close(); lost(link) }
    }
    open func cancelConnectPeer(_ peerID: MCPeerID) { giveUp(peerID.record) }

    private func tell(_ peer: MCPeerID, _ state: MCSessionState) { Nearby.delegates.async { [weak self] in self.map { $0.delegate?.session($0, peer: peer, didChange: state) } } }

    // MARK: Data
    private func link(to peer: MCPeerID) throws -> Link {
        guard let link = links.first(where: { $0.peer == peer }) else { throw MCError(.notConnected) }
        return link
    }
    open func send(_ data: Data, toPeers peerIDs: [MCPeerID], with mode: MCSessionSendDataMode) throws {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard !peerIDs.isEmpty else { throw MCError(.invalidParameter) }
        for link in try peerIDs.map(link) { link.wire.send(.data, data) }
    }
    /// There are no streams between apps here.
    open func startStream(withName streamName: String, toPeer peerID: MCPeerID) throws -> OutputStream { throw MCError(.unsupported) }

    @discardableResult
    @preconcurrency
    open func sendResource(at resourceURL: URL, withName resourceName: String, toPeer peerID: MCPeerID, withCompletionHandler completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) -> Progress? {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        guard let link = try? link(to: peerID) else { Nearby.delegates.async { completionHandler?(MCError(.notConnected)) }; return nil }
        let handle: FileHandle, size: Int64
        do { handle = try FileHandle(forReadingFrom: resourceURL); size = Int64(try handle.seekToEnd()); try handle.seek(toOffset: 0) } catch { Nearby.delegates.async { completionHandler?(error) }; return nil }
        let id = Nearby.newID(), progress = Progress(totalUnitCount: size), wire = link.wire
        link.leaving[id] = completionHandler
        wire.send(.resource(id: id, name: resourceName, size: size))
        func next(_ sent: Int64) {
            if progress.isCancelled {
                wire.send(.failed(id: id))
                let done = Nearby.lock.withLock { link.leaving.removeValue(forKey: id) }
                Nearby.delegates.async { done??(MCError(.cancelled)) }
                return
            }
            let part = (try? handle.read(upToCount: 1 << 16)) ?? Data(), total = sent + Int64(part.count), isLast = part.isEmpty || total >= size
            wire.send(.chunk(id: id, isLast: isLast), part) { good in progress.completedUnitCount = total; if good, !isLast { next(total) } }
        }
        next(0)
        return progress
    }

    private func take(_ message: Message, _ body: Data, _ link: Link) {
        Nearby.lock.lock(); defer { Nearby.lock.unlock() }
        let peer = link.peer
        switch message {
        case .data: Nearby.delegates.async { [weak self] in self.map { $0.delegate?.session($0, didReceive: body, fromPeer: peer) } }
        case .others(let places): for place in places where place.peer.id != myPeerID.record.id && myPeerID.record.id < place.peer.id { join(place) }
        case .resource(let id, let name, let size):
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("nearby-" + Nearby.newID())
            FileManager.default.createFile(atPath: file.path, contents: nil)
            guard let handle = try? FileHandle(forWritingTo: file) else { return link.wire.send(.failed(id: id)) }
            let progress = Progress(totalUnitCount: size)
            link.arriving[id] = (name, file, handle, progress)
            Nearby.delegates.async { [weak self] in self.map { $0.delegate?.session($0, didStartReceivingResourceWithName: name, fromPeer: peer, with: progress) } }
        case .chunk(let id, let isLast):
            guard let item = link.arriving[id] else { return }
            do { try item.handle.write(contentsOf: body) } catch {
                link.arriving[id] = nil; link.wire.send(.failed(id: id))
                return finish(item.name, item.file, item.handle, peer, error)
            }
            item.progress.completedUnitCount += Int64(body.count)
            if isLast { link.arriving[id] = nil; link.wire.send(.taken(id: id)); finish(item.name, item.file, item.handle, peer, nil) }
        case .failed(let id):
            if let item = link.arriving.removeValue(forKey: id) { finish(item.name, item.file, item.handle, peer, MCError(.cancelled)) }
            if let done = link.leaving.removeValue(forKey: id) { Nearby.delegates.async { done?(MCError(.unknown)) } }
        case .taken(let id): if let done = link.leaving.removeValue(forKey: id) { Nearby.delegates.async { done?(nil) } }
        default: break
        }
    }
    /// The file is the delegate's to move, and is gone afterwards.
    private func finish(_ name: String, _ file: URL, _ handle: FileHandle, _ peer: MCPeerID, _ error: (any Error)?) {
        try? handle.close()
        Nearby.delegates.async { [weak self] in
            self.map { $0.delegate?.session($0, didFinishReceivingResourceWithName: name, fromPeer: peer, at: error == nil ? file : nil, withError: error) }
            try? FileManager.default.removeItem(at: file)
        }
    }
}
