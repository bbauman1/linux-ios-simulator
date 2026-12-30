import Dispatch
import Foundation
import FoundationNetworking

/// What Bonjour says about a service besides its name.
public struct NWTXTRecord: Hashable, Sendable, Sequence, CustomDebugStringConvertible {
    public enum Entry: Hashable, Sendable, CustomDebugStringConvertible {
        case none, empty, string(String), data(Data)
        public var debugDescription: String { switch self { case .none: "<none>"; case .empty: "<empty>"; case .string(let s): s; case .data(let d): d.map { String(format: "%02x", $0) }.joined() } }
    }
    public private(set) var dictionary: [String: String]
    public init() { dictionary = [:] }
    public init(_ dictionary: [String: String]) { self.dictionary = dictionary }
    public subscript(key: String) -> String? { get { dictionary[key] } set { dictionary[key] = newValue } }
    public func getEntry(for key: String) -> Entry? { dictionary[key].map { $0.isEmpty ? .empty : .string($0) } }
    @discardableResult public mutating func setEntry(_ entry: Entry, for key: String) -> Bool {
        switch entry {
        case .none, .empty: dictionary[key] = ""
        case .string(let s): dictionary[key] = s
        case .data(let d): guard let s = String(data: d, encoding: .utf8) else { return false }; dictionary[key] = s
        }
        return true
    }
    @discardableResult public mutating func removeEntry(key: String) -> Bool { dictionary.removeValue(forKey: key) != nil }
    public func makeIterator() -> AnyIterator<(key: String, value: Entry)> {
        var rest = dictionary.sorted { $0.key < $1.key }.makeIterator()
        return AnyIterator { rest.next().map { ($0.key, $0.value.isEmpty ? .empty : .string($0.value)) } }
    }
    public var debugDescription: String { dictionary.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ") }
}

/// Looks for services nearby. tapsim has no Bonjour: a browser gets ready and finds nobody, as in a place without other devices.
public final class NWBrowser: @unchecked Sendable, CustomDebugStringConvertible {
    public enum State: Equatable, Sendable { case setup, ready, failed(NWError), cancelled, waiting(NWError) }
    public enum Descriptor: Equatable, Sendable {
        case bonjour(type: String, domain: String?), bonjourWithTXTRecord(type: String, domain: String?), applicationService(name: String)
    }
    public struct Result: Hashable, Sendable {
        public enum Metadata: Hashable, Sendable { case none, bonjour(NWTXTRecord) }
        public enum Change: Hashable, Sendable {
            public struct Flags: OptionSet, Hashable, Sendable {
                public let rawValue: Int
                public init(rawValue: Int) { self.rawValue = rawValue }
                public static let interfaceAdded = Flags(rawValue: 1), interfaceRemoved = Flags(rawValue: 2), metadataChanged = Flags(rawValue: 4), identical = Flags(rawValue: 8)
            }
            case identical, added(Result), removed(Result), changed(old: Result, new: Result, flags: Flags)
        }
        public let endpoint: NWEndpoint, interfaces: [NWInterface], metadata: Metadata
    }
    public let descriptor: Descriptor, parameters: NWParameters
    public init(for descriptor: Descriptor, using parameters: NWParameters) { self.descriptor = descriptor; self.parameters = parameters }

    private let lock = NSLock()
    private var now = State.setup, onState: (@Sendable (State) -> Void)?, onResults: (@Sendable (Set<Result>, Set<Result.Change>) -> Void)?, appQueue: DispatchQueue?
    public var state: State { lock.withLock { now } }
    public var queue: DispatchQueue? { lock.withLock { appQueue } }
    public var browseResults: Set<Result> { [] }
    public var stateUpdateHandler: (@Sendable (State) -> Void)? { get { lock.withLock { onState } } set { lock.withLock { onState = newValue } } }
    public var browseResultsChangedHandler: (@Sendable (Set<Result>, Set<Result.Change>) -> Void)? { get { lock.withLock { onResults } } set { lock.withLock { onResults = newValue } } }
    public func start(queue: DispatchQueue) {
        guard lock.withLock({ if appQueue != nil || now != .setup { return false }; appQueue = queue; return true }) else { return }
        queue.async { [self] in become(.ready) }
    }
    public func cancel() {
        guard let queue = lock.withLock({ if appQueue == nil { now = .cancelled }; return appQueue }) else { return }
        queue.async { [self] in become(.cancelled) }
    }
    private func become(_ new: State) {
        guard let tell = lock.withLock({ () -> (@Sendable (State) -> Void)?? in if now == .cancelled || now == new { return nil }; now = new; return .some(onState) }) else { return }
        tell?(new)
    }
    public var debugDescription: String { "[NWBrowser \(descriptor)]" }
}
