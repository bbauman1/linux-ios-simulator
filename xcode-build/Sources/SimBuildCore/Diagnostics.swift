import Foundation

public struct Diagnostic: Codable, Hashable, Sendable {
    public enum Severity: String, Codable, Sendable { case error, warning, note }
    public var severity: Severity
    public var message: String
    public var path: String?
    public var line: Int?

    public var description: String {
        var location = path ?? "simbuild"
        if let line { location += ":\(line)" }
        return "\(location): \(severity.rawValue): \(message)"
    }
}

/// Collects problems without stopping, so that one unsupported feature does not hide the rest.
public final class Diagnostics {
    public private(set) var all: [Diagnostic] = []
    private var seen: Set<Diagnostic> = []

    public init() {}

    public func add(_ severity: Diagnostic.Severity, _ message: String, path: String? = nil, line: Int? = nil) {
        let diagnostic = Diagnostic(severity: severity, message: message, path: path, line: line)
        if seen.insert(diagnostic).inserted { all.append(diagnostic) }
    }

    public func warn(_ message: String, path: String? = nil, line: Int? = nil) {
        add(.warning, message, path: path, line: line)
    }

    public func error(_ message: String, path: String? = nil, line: Int? = nil) {
        add(.error, message, path: path, line: line)
    }

    public var hasErrors: Bool { all.contains { $0.severity == .error } }
}

public struct SimBuildError: Error, CustomStringConvertible {
    public var description: String
    public init(_ description: String) { self.description = description }
}
