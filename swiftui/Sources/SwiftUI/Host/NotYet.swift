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
/// The same for the frameworks that add names to SwiftUI.
public func _noteNotYet(_ text: String) { NotYet.note(text) }
extension View {
    /// For a sheet of Apple's that there is nothing for here: it closes as soon as it is asked for, and the log says so once.
    nonisolated public func _closesAtOnce(_ isPresented: Binding<Bool>, _ name: String, _ done: @escaping @MainActor () -> Void = {}) -> some View {
        onChange(of: isPresented.wrappedValue, initial: true) { _, shown in if shown { NotYet.note(name); isPresented.wrappedValue = false; MainActor.assumeIsolated(done) } }
    }
}
