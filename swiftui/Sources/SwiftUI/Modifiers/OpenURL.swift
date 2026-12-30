import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif

/// The handlers of `onOpenURL`, newest last.
@MainActor final class OpenURLHandlers {
    static let shared = OpenURLHandlers()
    /// The handlers of `onContinueUserActivity` for links to web pages.
    static let web = OpenURLHandlers()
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
    @_spi(Host) @discardableResult public static func open(_ url: URL) -> Bool {
        let isWeb = ["http", "https"].contains(url.scheme?.lowercased() ?? ""), continued = isWeb && OpenURLHandlers.web.open(url)
        return OpenURLHandlers.shared.open(url) || continued
    }
}
private struct OpenURLModifier: ViewModifier {
    let action: (URL) -> Void
    @State private var owner = Owner()
    final class Owner { nonisolated init() {} }
    func body(content: Content) -> some View {
        content.onMount { OpenURLHandlers.shared.set(owner, action) } onRemoval: { OpenURLHandlers.shared.set(owner, nil) }
    }
}
extension View { nonisolated public func onOpenURL(perform action: @escaping (URL) -> Void) -> some View { modifier(OpenURLModifier(action: action)) } }

#if canImport(FoundationAdditions)
/// The only activity that arrives here is a link to a web page. A view that waits for another type never hears of one.
private struct WebActivityModifier: ViewModifier {
    let type: String, action: (NSUserActivity) -> Void
    @State private var owner = Owner()
    final class Owner { nonisolated init() {} }
    func body(content: Content) -> some View {
        content.onMount {
            guard type == NSUserActivityTypeBrowsingWeb else { return }
            OpenURLHandlers.web.set(owner) { url in
                let activity = NSUserActivity(activityType: type)
                activity.webpageURL = url
                action(activity)
            }
        } onRemoval: { OpenURLHandlers.web.set(owner, nil) }
    }
}
extension View {
    nonisolated public func onContinueUserActivity(_ activityType: String, perform action: @escaping (NSUserActivity) -> Void) -> some View { modifier(WebActivityModifier(type: activityType, action: action)) }
}
#endif
