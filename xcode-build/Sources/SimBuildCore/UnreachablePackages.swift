import Foundation

/// Packages that a project names but that can't be fetched here: SSH addresses on a machine without a key for them, and private
/// repositories, such as those with a company's fonts. SwiftPM gives up on all packages when one of them fails.
///
/// An SSH address is replaced by the HTTPS one if that can be read. Any other package is left out, with a warning, when its host
/// says that it isn't open to everyone. A host that can't be reached at all stays an error, since that may pass.
struct UnreachablePackages {
    enum Way: Equatable { case address(String), missing }
    private(set) var ways: [String: Way] = [:]
    private let file: String

    /// What was found out before is kept in `file`.
    init(file: String) {
        self.file = file
        let known = FileManager.default.contents(atPath: file).flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
        ways = known.mapValues { $0.isEmpty ? .missing : .address($0) }
    }

    /// The addresses in SwiftPM's messages about repositories that it could not clone.
    static func addresses(in errors: String) -> [String] {
        var found: [String] = []
        for match in errors.matches(of: #/Failed to clone repository (\S+?):?(?=\s|$)/#) where !found.contains(String(match.1)) { found.append(String(match.1)) }
        return found
    }

    /// `git@host:owner/name.git` and `ssh://git@host/owner/name.git` as an HTTPS address. Nil for others.
    static func https(_ address: String) -> String? {
        if let match = address.wholeMatch(of: #/ssh://(?:[^@/]+@)?([^/:]+)(?::[0-9]+)?/(.+)/#) { return "https://\(match.1)/\(match.2)" }
        if !address.contains("://"), let match = address.wholeMatch(of: #/(?:[^@/:]+@)([^/:]+):(.+)/#) { return "https://\(match.1)/\(match.2)" }
        return nil
    }

    /// Whether git's message says that the repository is closed or doesn't exist, and not that the network failed.
    static func isRefusal(_ message: String) -> Bool {
        ["could not read Username", "Authentication failed", "Repository not found", "The requested URL returned error: 40"].contains { message.contains($0) }
    }

    /// Finds a way around the addresses. False if there is none for one of them, or nothing new.
    mutating func add(_ addresses: [String], ask: (String) throws -> ProcessResult = Self.ask) rethrows -> Bool {
        var new = ways
        for address in addresses {
            guard ways[address] == nil else { return false }
            let open = Self.https(address) ?? address
            let answer = try ask(open)
            if answer.status == 0 {
                guard open != address else { return false }
                new[address] = .address(open)
            } else if Self.isRefusal(answer.errors) {
                new[address] = .missing
            } else { return false }
        }
        guard new != ways else { return false }
        ways = new
        return true
    }

    /// Never waits for a name or a password.
    static func ask(_ address: String) throws -> ProcessResult {
        try runProcess(["GIT_TERMINAL_PROMPT=0", "GIT_ASKPASS=true", "timeout", "60", "git", "ls-remote", "--heads", "--", address])
    }

    func save() throws {
        let known = ways.mapValues { way in if case .address(let other) = way { other } else { "" } }
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try Files.writeIfChanged(encoder.encode(known), to: file)
    }
}
