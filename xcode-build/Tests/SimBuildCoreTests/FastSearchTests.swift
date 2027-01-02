import Testing
@testable import SimBuildCore

@Suite struct FastSearchTests {
    @Test func findsWords() {
        let text = "import UIKit // schöne Grüße 👋🏽 from NSMapTable<Key>"
        for word in ["import", "UIKit", "Grüße", "👋🏽", "NSMapTable<", "Key>", "i", text, ""] { #expect(text.contains(word), "\(word)") }
        for word in ["SwiftUI", "uikit", "Key>>", text + "x"] { #expect(!text.contains(word), "\(word)") }
        #expect(!"".contains("a"))
        #expect("".contains(""))
        let part = text.dropFirst(7)
        #expect(part.contains("UIKit"))
        #expect(!part.contains("import"))
    }

    @Test func knowsTheSecurityFramework() {
        for text in ["SecItemAdd(q, nil)", "let a = kSecClass", "x:SSLContext", "tls_protocol_version_t", "a.serverTrust", "URLCredential(trust: t)", "sec_identity_t"] {
            #expect(ImportReport.usesSecurity(text), "\(text)")
        }
        for text in ["Section(x)", "mySecItem", "Security", "a.serverTrusted", "tls", "Sec", "éSecItem", ""] { #expect(!ImportReport.usesSecurity(text), "\(text)") }
    }

    @Test func splitsPlainWordsLikeQuotedOnes() {
        #expect(splitWords("  -a\t-b=(c d)\n-e  ") == ["-a", "-b=(c", "d)", "-e"])
        #expect(splitWords("") == [])
        // The same words with something quoted take the slower way.
        #expect(splitWords("  -a\t-b=(c d)\n-e  'f g'") == ["-a", "-b=(c", "d)", "-e", "f g"])
        #expect(splitWords("-a $(inherited b) c") == ["-a", "$(inherited b)", "c"])
    }
}
