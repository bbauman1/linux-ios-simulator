import Foundation

// Looking for a word in a source file. Foundation's own search compares characters, with all their accents, and takes most of the time that
// planning a large app needs. Here the bytes are compared, which is the same for the plain names that the build looks for.
extension String {
    func contains(_ word: String) -> Bool { self[...].contains(word) }

    static func isWord(_ byte: UInt8) -> Bool {
        switch byte {
        case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "_"), 0x80...: true
        default: false
        }
    }
    /// Whether a word begins with one of these, followed by a byte that fits. nil stands for the end of the text.
    func hasWord(_ starts: [String], before fits: (UInt8?) -> Bool) -> Bool {
        var text = self
        return text.withUTF8 { text in
            guard let base = text.baseAddress else { return false }
            return starts.contains { start in
                var start = start
                return start.withUTF8 { start in
                    var from = 0
                    while let found = memmem(base + from, text.count - from, start.baseAddress!, start.count) {
                        let place = UnsafeRawPointer(found) - UnsafeRawPointer(base), end = place + start.count
                        if place == 0 || !Self.isWord(text[place - 1]), fits(end < text.count ? text[end] : nil) { return true }
                        from = place + 1
                    }
                    return false
                }
            }
        }
    }
}
extension Substring {
    func contains(_ word: String) -> Bool {
        var word = word
        return word.withUTF8 { word in
            guard let start = word.baseAddress, !word.isEmpty else { return true }
            func search(_ text: UnsafeBufferPointer<UInt8>) -> Bool { text.baseAddress.map { memmem($0, text.count, start, word.count) != nil } ?? false }
            return utf8.withContiguousStorageIfAvailable(search) ?? Array(utf8).withUnsafeBufferPointer(search)
        }
    }
}
