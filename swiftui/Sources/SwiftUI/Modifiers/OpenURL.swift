import Foundation

/// The handlers of `onOpenURL`, newest last.
@MainActor final class OpenURLHandlers {
    static let shared = OpenURLHandlers()
    private var handlers: [ObjectIdentifier: (order: Int, run: (URL) -> Void)] = [:], count = 0
    func set(_ owner: AnyObject, _ run: ((URL) -> Void)?) {
        guard let run else { handlers[ObjectIdentifier(owner)] = nil; return }
        count += 1
        handlers[ObjectIdentifier(owner)] = (handlers[ObjectIdentifier(owner)]?.order ?? count, run)
    }
    func open(_ url: URL) -> Bool {
        for handler in handlers.values.sorted(by: { $0.order < $1.order }) { handler.run(url) }
        return !handlers.isEmpty
    }
}
extension ViewHost {
    /// Gives a link to the app, as when another app opens it. False when no view takes links.
    @_spi(Host) @discardableResult public static func open(_ url: URL) -> Bool { OpenURLHandlers.shared.open(url) }
}
private struct OpenURLModifier: ViewModifier {
    let action: (URL) -> Void
    @State private var owner = Owner()
    final class Owner { nonisolated init() {} }
    func body(content: Content) -> some View {
        content.onAppear { OpenURLHandlers.shared.set(owner, action) }.onDisappear { OpenURLHandlers.shared.set(owner, nil) }
    }
}
extension View { nonisolated public func onOpenURL(perform action: @escaping (URL) -> Void) -> some View { modifier(OpenURLModifier(action: action)) } }
