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
    /// Info.plist says that the app opens links of this kind.
    @_spi(Host) nonisolated public static func opensLinks(like url: URL) -> Bool {
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        guard let scheme = url.scheme?.lowercased() else { return false }
        return types.contains { ($0["CFBundleURLSchemes"] as? [String] ?? []).contains { $0.lowercased() == scheme } }
    }
    /// Gives a link from outside to the app. Returns why the app didn't take it, or nil.
    @_spi(Host) public static func takeLink(_ text: String) -> String? {
        guard let url = URL(string: text), let scheme = url.scheme else { return "this is not a link: it needs a scheme, as in myapp://page" }
        let isWeb = ["http", "https"].contains(scheme.lowercased())
        guard isWeb || url.isFileURL || opensLinks(like: url) else { return "the app doesn't open \(scheme): links; its Info.plist lists the schemes it opens under CFBundleURLTypes" }
        return open(url) ? nil : isWeb ? "nothing in the app takes links to web pages" : "the app has no handler for links"
    }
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
extension View {
    /// Links in here open in the app itself if they can. Here they are only printed either way.
    nonisolated public func onOpenURL(prefersInApp: Bool) -> some View { environment(\.openURL, OpenURLAction { _ in .systemAction(prefersInApp: prefersInApp) }) }
}

#if canImport(FoundationAdditions)
/// Keeps an activity of the app up to date while its view is shown.
struct UserActivityModifier: ViewModifier {
    let type: String, update: ((NSUserActivity) -> Void)?
    @State private var held = Held()
    final class Held { var activity: NSUserActivity?; nonisolated init() {} }
    func body(content: Content) -> some View {
        content.onMount(perform: show) { [held] in held.activity?.invalidate(); held.activity = nil }.onChange(of: update != nil) { show() }
    }
    private func show() {
        guard let update else { held.activity?.resignCurrent(); return }
        let activity = held.activity ?? NSUserActivity(activityType: type)
        held.activity = activity
        update(activity)
        activity.becomeCurrent()
    }
}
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
