import Foundation

public struct OSLogType: RawRepresentable, Hashable, Sendable {
    public var rawValue: UInt8
    public init(rawValue: UInt8) { self.rawValue = rawValue }
    public init(_ rawValue: UInt8) { self.rawValue = rawValue }

    public static let `default` = OSLogType(0)
    public static let info = OSLogType(1)
    public static let debug = OSLogType(2)
    public static let error = OSLogType(16)
    public static let fault = OSLogType(17)

    var name: String {
        switch self {
        case .info: "info"
        case .debug: "debug"
        case .error: "error"
        case .fault: "fault"
        default: "notice"
        }
    }
}

public final class OSLog: NSObject, Sendable {
    public struct Category: Sendable {
        let name: String
        public static let pointsOfInterest = Category(name: "PointsOfInterest")
        public static let dynamicTracing = Category(name: "DynamicTracing")
        public static let dynamicStackTracing = Category(name: "DynamicStackTracing")
    }

    let label: String, subsystem: String, category: String
    let isOn: Bool

    init(label: String, isOn: Bool, subsystem: String = "", category: String = "") {
        (self.label, self.subsystem, self.category) = (label, subsystem, category)
        self.isOn = isOn
    }
    public convenience init(subsystem: String, category: String) { self.init(label: "[\(subsystem):\(category)] ", isOn: true, subsystem: subsystem, category: category) }
    public convenience init(subsystem: String, category: Category) { self.init(subsystem: subsystem, category: category.name) }

    public static let `default` = OSLog(label: "", isOn: true)
    public static let disabled = OSLog(label: "", isOn: false)

    /// `SIMULATOR_LOG` can be `off`, or the lowest level to show: debug, info, notice, error or fault.
    private static let threshold: Int = {
        let names = ["debug", "info", "notice", "error", "fault", "off"]
        return names.firstIndex(of: ProcessInfo.processInfo.environment["SIMULATOR_LOG"] ?? "") ?? 0
    }()

    public func isEnabled(type: OSLogType) -> Bool {
        let level = switch type { case .debug: 0; case .info: 1; case .error: 3; case .fault: 4; default: 2 }
        return isOn && level >= Self.threshold
    }
    /// Signposts are accepted but not recorded.
    public var signpostsEnabled: Bool { false }

    /// One write per entry, so that entries from different threads do not mix.
    func write(_ type: OSLogType, _ message: @autoclosure () -> String) {
        // What isn't shown can still be read by the app itself
        guard isOn else { return }
        let message = message()
        _LogMemory.shared.add(_LogMemory.Entry(date: Date(), type: type, subsystem: subsystem, category: category, message: message))
        guard isEnabled(type: type) else { return }
        var now = timespec(), local = tm()
        clock_gettime(CLOCK_REALTIME, &now)
        localtime_r(&now.tv_sec, &local)
        let time = String(format: "%02d:%02d:%02d.%03d", local.tm_hour, local.tm_min, local.tm_sec, now.tv_nsec / 1_000_000)
        FileHandle.standardError.write(Data("\(time) \(type.name) \(label)\(message)\n".utf8))
    }
}

/// The last entries of this process, for OSLogStore.
public final class _LogMemory: @unchecked Sendable {
    public struct Entry: Sendable { public let date: Date, type: OSLogType, subsystem: String, category: String, message: String }
    public static let shared = _LogMemory()
    private let lock = NSLock()
    private var kept: [Entry] = []
    private static let most = 5000
    func add(_ entry: Entry) {
        lock.lock(); defer { lock.unlock() }
        kept.append(entry)
        // Half at a time, so that not every entry moves all the others
        if kept.count > 2 * Self.most { kept.removeFirst(Self.most) }
    }
    public var entries: [Entry] { lock.lock(); defer { lock.unlock() }; return kept }
}

public struct Logger: Sendable {
    let log: OSLog

    public init() { log = .default }
    public init(subsystem: String, category: String) { log = OSLog(subsystem: subsystem, category: category) }
    public init(_ logObj: OSLog) { log = logObj }

    /// Everything is written here.
    public func isEnabled(type: OSLogType) -> Bool { log.isEnabled(type: type) }

    public func log(_ message: @autoclosure () -> OSLogMessage) { log.write(.default, message().text) }
    public func log(level: OSLogType, _ message: @autoclosure () -> OSLogMessage) { log.write(level, message().text) }
    public func trace(_ message: @autoclosure () -> OSLogMessage) { log.write(.debug, message().text) }
    public func debug(_ message: @autoclosure () -> OSLogMessage) { log.write(.debug, message().text) }
    public func info(_ message: @autoclosure () -> OSLogMessage) { log.write(.info, message().text) }
    public func notice(_ message: @autoclosure () -> OSLogMessage) { log.write(.default, message().text) }
    public func warning(_ message: @autoclosure () -> OSLogMessage) { log.write(.error, message().text) }
    public func error(_ message: @autoclosure () -> OSLogMessage) { log.write(.error, message().text) }
    public func critical(_ message: @autoclosure () -> OSLogMessage) { log.write(.fault, message().text) }
    public func fault(_ message: @autoclosure () -> OSLogMessage) { log.write(.fault, message().text) }
}

/// `%{public}s` and the like become plain conversions.
private func formatted(_ format: StaticString, _ arguments: [CVarArg]) -> String {
    let text = format.description
    if arguments.isEmpty { return text.replacingOccurrences(of: "%%", with: "%") }
    return String(format: texts(text.replacingOccurrences(of: #"%\{[^}]*\}"#, with: "%", options: .regularExpression), arguments), arguments: arguments)
}
/// `%s` with a string of Swift instead of a C string works on iOS, so it becomes `%@`.
private func texts(_ format: String, _ arguments: [CVarArg]) -> String {
    guard format.contains("s"), arguments.contains(where: { $0 is String || $0 is NSObject }) else { return format }
    var out = "", next = 0, inside = false
    for c in format {
        if !inside { inside = c == "%"; out.append(c); continue }
        if c == "*" { next += 1 }
        if c == "%" { inside = false } else if c == "@" || c.isLetter && !"hlqLzjt".contains(c) {
            let isText = arguments.indices.contains(next) && (arguments[next] is String || arguments[next] is NSObject)
            next += 1; inside = false
            if c == "s", isText { out.append("@"); continue }
        }
        out.append(c)
    }
    return out
}

public func os_log(_ message: OSLogMessage) { OSLog.default.write(.default, message.text) }
public func os_log(_ type: OSLogType, log: OSLog = .default, _ message: OSLogMessage) { log.write(type, message.text) }

@_disfavoredOverload
public func os_log(_ message: StaticString, dso: UnsafeRawPointer? = #dsohandle, log: OSLog = .default, type: OSLogType = .default, _ args: CVarArg...) {
    log.write(type, formatted(message, args))
}
@_disfavoredOverload
public func os_log(_ type: OSLogType, dso: UnsafeRawPointer? = #dsohandle, log: OSLog = .default, _ message: StaticString, _ args: CVarArg...) {
    log.write(type, formatted(message, args))
}
