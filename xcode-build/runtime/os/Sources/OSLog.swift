@_exported import os
// Apple's OSLog is built on Foundation's headers, so an import of it brings them along.
@_exported import Foundation

/// Reads what the app itself has logged since it started, up to some thousand entries.
public final class OSLogStore: @unchecked Sendable {
    public enum Scope: Int, Sendable { case system, currentProcessIdentifier }
    private init() {}
    public convenience init(scope: Scope) throws {
        // Other processes' logs are closed to apps, as on a device
        guard scope == .currentProcessIdentifier else { throw CocoaError(.fileReadNoPermission) }
        self.init()
    }
    private let start = ProcessInfo.processInfo.systemUptime
    public func position(date: Date) -> OSLogPosition { OSLogPosition(date) }
    public func position(timeIntervalSinceEnd seconds: TimeInterval) -> OSLogPosition { OSLogPosition(Date(timeIntervalSinceNow: seconds)) }
    public func position(timeIntervalSinceLatestBoot seconds: TimeInterval) -> OSLogPosition { OSLogPosition(Date(timeIntervalSinceNow: seconds - ProcessInfo.processInfo.systemUptime)) }
    public func getEntries(with options: OSLogEnumerator.Options = [], at position: OSLogPosition? = nil, matching predicate: NSPredicate? = nil) throws -> AnySequence<OSLogEntry> {
        var found = _LogMemory.shared.entries.filter { position == nil || $0.date >= position!.date }.map(OSLogEntryLog.init)
        if let predicate { found = found.filter { predicate.evaluate(with: $0.facts) } }
        return AnySequence(options.contains(.reverse) ? found.reversed() : found)
    }
    /// The same under the name that Objective-C's method has in Swift.
    public func __entriesEnumerator(options: OSLogEnumerator.Options = [], position: OSLogPosition?, predicate: NSPredicate?) throws -> AnySequence<OSLogEntry> { try getEntries(with: options, at: position, matching: predicate) }
}
public final class OSLogPosition: Sendable { let date: Date; init(_ d: Date) { date = d } }
public enum OSLogEnumerator {
    public struct Options: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let reverse = Self(rawValue: 1) }
}
public class OSLogEntry: @unchecked Sendable {
    public enum StoreCategory: Int, Sendable { case undefined, metadata, shortTerm, longTermAuto, longTerm1, longTerm3, longTerm7, longTerm14, longTerm30 }
    let entry: _LogMemory.Entry
    init(_ e: _LogMemory.Entry) { entry = e }
    public var date: Date { entry.date }
    public var composedMessage: String { entry.message }
    public var storeCategory: StoreCategory { .undefined }
}
public protocol OSLogEntryFromProcess { var process: String { get }; var processIdentifier: pid_t { get }; var sender: String { get }; var threadIdentifier: UInt64 { get } }
public protocol OSLogEntryWithPayload { var subsystem: String { get }; var category: String { get }; var formatString: String { get } }
public final class OSLogEntryLog: OSLogEntry, OSLogEntryFromProcess, OSLogEntryWithPayload, @unchecked Sendable {
    public enum Level: Int, Sendable { case undefined, debug, info, notice, error, fault }
    public var level: Level { switch entry.type { case .debug: .debug; case .info: .info; case .error: .error; case .fault: .fault; default: .notice } }
    public var subsystem: String { entry.subsystem }
    public var category: String { entry.category }
    public var formatString: String { entry.message }
    public var process: String { ProcessInfo.processInfo.processName }
    public var processIdentifier: pid_t { ProcessInfo.processInfo.processIdentifier }
    public var sender: String { process }
    public var threadIdentifier: UInt64 { 0 }
    var facts: NSDictionary { ["subsystem": subsystem, "category": category, "composedMessage": composedMessage, "date": date, "messageType": level.rawValue, "process": process] as NSDictionary }
}
