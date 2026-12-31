import Foundation
import Testing
@testable import SimBuildCore

@Suite struct UnreachablePackageTests {
    @Test func findsAWayAroundClosedRepositories() throws {
        let errors = """
        warning: 'fonts': skipping cache due to an error: Failed to clone repository git@example.com:company/fonts.git:
        error: Failed to clone repository git@example.com:company/fonts.git:
            Cloning into bare repository
        error: Failed to clone repository ssh://git@example.com:22/company/open.git:
        """
        let addresses = UnreachablePackages.addresses(in: errors)
        #expect(addresses == ["git@example.com:company/fonts.git", "ssh://git@example.com:22/company/open.git"])
        #expect(UnreachablePackages.https("https://example.com/a/b") == nil)

        let file = NSTemporaryDirectory().appending(path: "unreachable-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(atPath: file) }
        var packages = UnreachablePackages(file: file), asked: [String] = []
        func ask(_ address: String) -> ProcessResult {
            asked.append(address)
            let closed = address.hasSuffix("fonts.git")
            return ProcessResult(status: closed ? 128 : 0, data: Data(), output: "", errors: closed ? "fatal: could not read Username for 'https://example.com'" : "")
        }
        let added = packages.add(addresses, ask: ask)
        #expect(added)
        #expect(asked == ["https://example.com/company/fonts.git", "https://example.com/company/open.git"])
        #expect(packages.ways[addresses[0]] == .missing)
        #expect(packages.ways[addresses[1]] == .address("https://example.com/company/open.git"))
        try packages.save()
        #expect(UnreachablePackages(file: file).ways == packages.ways)
        // Nothing new the second time, so that SwiftPM isn't asked forever.
        let again = packages.add(addresses, ask: ask)
        #expect(!again)
    }

    @Test func aNetworkFailureStaysAnError() {
        var packages = UnreachablePackages(file: "/nonexistent")
        let added = packages.add(["https://example.com/a/b.git"]) { _ in
            ProcessResult(status: 128, data: Data(), output: "", errors: "fatal: unable to access: Could not resolve host: example.com")
        }
        #expect(!added && packages.ways.isEmpty)
    }
}
