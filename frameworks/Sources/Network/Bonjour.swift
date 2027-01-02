import Dispatch
@_exported import dnssd
import Foundation
import Glibc

// Services are known within the app itself, as in the dnssd module: nothing is sent to the network.

private func plain(_ s: String) -> String { s.hasSuffix(".") ? String(s.dropLast()) : s }

enum Services {
    /// Waits up to a second for a service that isn't there yet.
    static func resolve(_ name: String, _ type: String, _ domain: String) -> (host: String, port: UInt16, text: Data)? {
        final class Box { var found: (String, UInt16, Data)? }
        let box = Box()
        var ref: DNSServiceRef?
        let error = DNSServiceResolve(&ref, 0, 0, name, type, domain.isEmpty ? "local" : domain, { _, _, _, error, _, host, port, count, text, context in
            guard error == 0, let host, let context else { return }
            Unmanaged<Box>.fromOpaque(context).takeUnretainedValue().found = (String(cString: host), UInt16(bigEndian: port), text.map { Data(bytes: $0, count: Int(count)) } ?? Data())
        }, Unmanaged.passUnretained(box).toOpaque())
        guard error == 0, let ref else { return nil }
        defer { DNSServiceRefDeallocate(ref) }
        var wait = pollfd(fd: DNSServiceRefSockFD(ref), events: Int16(POLLIN), revents: 0)
        while box.found == nil { guard poll(&wait, 1, 1000) > 0, DNSServiceProcessResult(ref) == 0 else { return nil } }
        guard let (host, port, text) = box.found else { return nil }
        let mine = (ProcessInfo.processInfo.hostName.split(separator: ".").first.map(String.init) ?? "localhost") + ".local"
        return (plain(host).lowercased() == mine.lowercased() ? "localhost" : plain(host), port, text)
    }

    final class Registration: @unchecked Sendable {
        private(set) var endpoint = NWEndpoint.service(name: "", type: "", domain: "", interface: nil)
        private var ref: DNSServiceRef?
        static func start(_ service: NWListener.Service, _ port: NWEndpoint.Port) -> Result<Registration, NWError> {
            let new = Registration(), text = service.txtRecord ?? Data([0])
            let error = text.withUnsafeBytes {
                DNSServiceRegister(&new.ref, service.noAutoRename ? UInt32(kDNSServiceFlagsNoAutoRename) : 0, 0, service.name, service.type, service.domain, nil, port.rawValue.bigEndian, UInt16($0.count), $0.baseAddress, { _, _, _, name, type, domain, context in
                    guard let name, let type, let domain, let context else { return }
                    Unmanaged<Registration>.fromOpaque(context).takeUnretainedValue().endpoint = .service(name: String(cString: name), type: plain(String(cString: type)), domain: String(cString: domain), interface: nil)
                }, Unmanaged.passUnretained(new).toOpaque())
            }
            guard error == 0, let ref = new.ref, DNSServiceProcessResult(ref) == 0 else { return .failure(.dns(error)) }
            return .success(new)
        }
        func end() { if let ref { DNSServiceRefDeallocate(ref) }; ref = nil }
        deinit { end() }
    }
}

/// The keys and values that come with a service. Keys don't tell upper from lower case.
public struct NWTXTRecord: Hashable, Sendable, CustomDebugStringConvertible {
    public enum Entry: Hashable, Sendable {
        case none, empty, string(String), data(Data)
        public init(_ data: Data?) {
            guard let data else { self = .none; return }
            self = data.isEmpty ? .empty : String(data: data, encoding: .utf8).map(Entry.string) ?? .data(data)
        }
        public var data: Data? {
            switch self {
            case .none: nil
            case .empty: Data()
            case .string(let text): Data(text.utf8)
            case .data(let data): data
            }
        }
    }
    private var list: [(key: String, value: Entry)] = []
    public static func == (a: NWTXTRecord, b: NWTXTRecord) -> Bool { a.list.count == b.list.count && a.list.allSatisfy { b.getEntry(for: $0.key)?.data == $0.value.data && b.getEntry(for: $0.key) != nil } }
    public func hash(into hasher: inout Hasher) { hasher.combine(Set(list.map { $0.key.lowercased() })) }

    public init(_ dictionary: [String: String]) { for key in dictionary.keys.sorted() { setEntry(.string(dictionary[key]!), for: key) } }
    public init(_ dictionary: [String: Data]) { for key in dictionary.keys.sorted() { setEntry(Entry(dictionary[key]), for: key) } }
    public init(_ entries: [String: Entry]) { for key in entries.keys.sorted() { setEntry(entries[key]!, for: key) } }
    /// From the form that DNS uses: a length, then key=value
    public init(_ data: Data) {
        let bytes = [UInt8](data)
        var at = 0
        while at < bytes.count {
            let item = bytes[(at + 1)...].prefix(Int(bytes[at]))
            at += 1 + Int(bytes[at])
            let end = item.firstIndex(of: 0x3d), key = String(decoding: item[..<(end ?? item.endIndex)], as: UTF8.self)
            if !key.isEmpty, getEntry(for: key) == nil { setEntry(end.map { Entry(Data(item[($0 + 1)...])) } ?? .none, for: key) }
        }
    }
    public var data: Data {
        list.reduce(into: Data()) { out, item in
            let body = Data(item.key.utf8) + (item.value.data.map { Data("=".utf8) + $0 } ?? Data())
            out.append(UInt8(body.count)); out.append(body)
        }
    }
    public func getEntry(for key: String) -> Entry? { list.first { $0.key.lowercased() == key.lowercased() }?.value }
    /// False for a key that isn't plain ASCII or has an equals sign, and for an entry over 255 bytes
    @discardableResult public mutating func setEntry(_ entry: Entry, for key: String) -> Bool {
        guard !key.isEmpty, key.utf8.allSatisfy({ (0x20...0x7e).contains($0) && $0 != 0x3d }), key.utf8.count + (entry.data.map { $0.count + 1 } ?? 0) <= 255 else { return false }
        if let i = list.firstIndex(where: { $0.key.lowercased() == key.lowercased() }) { list[i] = (key, entry) } else { list.append((key, entry)) }
        return true
    }
    @discardableResult public mutating func removeEntry(key: String) -> Bool {
        guard let i = list.firstIndex(where: { $0.key.lowercased() == key.lowercased() }) else { return false }
        list.remove(at: i)
        return true
    }
    public subscript(key: String) -> String? {
        get { switch getEntry(for: key) { case .string(let text): text; case .empty: ""; default: nil } }
        set { if let newValue { setEntry(newValue.isEmpty ? .empty : .string(newValue), for: key) } else { removeEntry(key: key) } }
    }
    public var dictionary: [String: String] { list.reduce(into: [:]) { if case .string(let text) = $1.value { $0[$1.key] = text } else if case .empty = $1.value { $0[$1.key] = "" } } }
    public var dataDictionary: [String: Data] { list.reduce(into: [:]) { $0[$1.key] = $1.value.data } }
    public var entries: [String: Entry] { list.reduce(into: [:]) { $0[$1.key] = $1.value } }
    public var debugDescription: String { dictionary.description }
}

/// Finds the services that listeners of this app announce.
public final class NWBrowser: @unchecked Sendable, CustomDebugStringConvertible {
    public enum State: Equatable, Sendable { case setup, ready, failed(NWError), cancelled, waiting(NWError) }
    public enum Descriptor: Equatable, Sendable { case bonjour(type: String, domain: String?), bonjourWithTXTRecord(type: String, domain: String?), applicationService(name: String) }
    public struct Result: Hashable, Sendable {
        public enum Metadata: Hashable, Sendable { case bonjour(NWTXTRecord), none }
        public let endpoint: NWEndpoint, interfaces: [NWInterface], metadata: Metadata
        public enum Change: Hashable, Sendable {
            public struct Flags: OptionSet, Hashable, Sendable {
                public let rawValue: UInt32
                public init(rawValue: UInt32) { self.rawValue = rawValue }
                public static let identical = Flags(rawValue: 1), interfaceAdded = Flags(rawValue: 2), interfaceRemoved = Flags(rawValue: 4), metadataChanged = Flags(rawValue: 8)
            }
            case identical, added(Result), removed(Result), changed(old: Result, new: Result, flags: Flags)
            public init(between old: Result?, _ new: Result?) {
                switch (old, new) {
                case (nil, nil): self = .identical
                case (nil, let new?): self = .added(new)
                case (let old?, nil): self = .removed(old)
                case (let old?, let new?):
                    var flags: Flags = []
                    if !Set(new.interfaces).isSubset(of: old.interfaces) { flags.insert(.interfaceAdded) }
                    if !Set(old.interfaces).isSubset(of: new.interfaces) { flags.insert(.interfaceRemoved) }
                    if old.metadata != new.metadata { flags.insert(.metadataChanged) }
                    self = flags.isEmpty ? .identical : .changed(old: old, new: new, flags: flags)
                }
            }
        }
    }
    public let descriptor: Descriptor, parameters: NWParameters
    private let work = DispatchQueue(label: "NWBrowser"), lock = NSRecursiveLock()
    private var appQueue: DispatchQueue?, now = State.setup, onState: (@Sendable (State) -> Void)?, onChange: (@Sendable (Set<Result>, Set<Result.Change>) -> Void)?, told: Set<Result> = []
    private var ref: DNSServiceRef?, found: [NWEndpoint: Result] = [:], isTelling = false  // only used on `work`

    public init(for descriptor: Descriptor, using parameters: NWParameters) { self.descriptor = descriptor; self.parameters = parameters }
    public var state: State { lock.withLock { now } }
    public var queue: DispatchQueue? { lock.withLock { appQueue } }
    public var browseResults: Set<Result> { lock.withLock { told } }
    public var stateUpdateHandler: (@Sendable (State) -> Void)? { get { lock.withLock { onState } } set { lock.withLock { onState = newValue } } }
    public var browseResultsChangedHandler: (@Sendable (Set<Result>, Set<Result.Change>) -> Void)? { get { lock.withLock { onChange } } set { lock.withLock { onChange = newValue } } }
    public var debugDescription: String { "[\(descriptor)]" }

    private func become(_ new: State) {
        lock.lock(); defer { lock.unlock() }
        if now == new || now == .cancelled { return }
        now = new
        (appQueue ?? .main).async { [self] in stateUpdateHandler?(new) }
    }
    public func start(queue: DispatchQueue) {
        let isFirst = lock.withLock { () -> Bool in
            guard appQueue == nil, now == .setup else { return false }
            appQueue = queue
            return true
        }
        if isFirst { work.async { self.browse() } }
    }
    private func browse() {
        if state == .cancelled { return }
        let (type, domain): (String, String?) = switch descriptor {
        case .bonjour(let type, let domain), .bonjourWithTXTRecord(let type, let domain): (type, domain)
        case .applicationService(let name): ("_\(name.lowercased())._tcp", nil)
        }
        let error = DNSServiceBrowse(&ref, 0, 0, type, domain, { _, flags, _, error, name, type, domain, context in
            guard error == 0, let name, let type, let domain, let context else { return }
            let browser = Unmanaged<NWBrowser>.fromOpaque(context).takeUnretainedValue()
            browser.see(String(cString: name), String(cString: type), String(cString: domain), flags & UInt32(kDNSServiceFlagsAdd) != 0)
        }, Unmanaged.passRetained(self).toOpaque())  // let go in cancel()
        guard error == 0, let ref else { Unmanaged.passUnretained(self).release(); return become(.failed(.dns(error))) }
        _ = DNSServiceSetDispatchQueue(ref, work)
        become(.ready)
    }
    private func see(_ name: String, _ type: String, _ domain: String, _ isThere: Bool) {
        let endpoint = NWEndpoint.service(name: name, type: plain(type), domain: domain, interface: nil)
        if isThere {
            var metadata = Result.Metadata.none
            if case .bonjourWithTXTRecord = descriptor, let text = Services.resolve(name, type, domain)?.text { metadata = .bonjour(NWTXTRecord(text)) }
            found[endpoint] = Result(endpoint: endpoint, interfaces: [], metadata: metadata)
        } else { found[endpoint] = nil }
        if isTelling { return }
        isTelling = true
        work.asyncAfter(deadline: .now() + .milliseconds(20)) { [self] in tell() }  // several at once make one update
    }
    private func tell() {
        isTelling = false
        let new = Set(found.values), old = browseResults
        if new == old || state == .cancelled { return }
        let before = Dictionary(uniqueKeysWithValues: old.map { ($0.endpoint, $0) })
        var changes = Set<Result.Change>()
        for result in new { let change = Result.Change(between: before[result.endpoint], result); if change != .identical { changes.insert(change) } }
        for result in old where found[result.endpoint] == nil { changes.insert(.removed(result)) }
        let all = changes
        (queue ?? .main).async { [self] in lock.withLock { told = new }; browseResultsChangedHandler?(new, all) }
    }
    public func cancel() {
        work.async { [self] in
            become(.cancelled)
            if let ref { DNSServiceRefDeallocate(ref); self.ref = nil; work.async { Unmanaged.passUnretained(self).release() } }
            (queue ?? .main).async { [self] in lock.withLock { onState = nil; onChange = nil } }
        }
    }
}
