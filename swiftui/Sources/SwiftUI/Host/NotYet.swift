import Foundation

/// Says once in an app's log what the app asked for and doesn't get here, so that nobody has to guess.
enum NotYet {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var said: Set<String> = []
    static func note(_ text: String) {
        lock.lock()
        let isNew = said.insert(text).inserted
        lock.unlock()
        if isNew { FileHandle.standardError.write(Data("[SwiftUI] Not supported yet: \(text)\n".utf8)) }
    }
}
