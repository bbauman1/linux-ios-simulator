import Foundation

/// Runs what `refreshable` was given.
public struct RefreshAction: Sendable {
    let action: @Sendable () async -> Void
    public func callAsFunction() async { await action() }
}
private struct RefreshKey: EnvironmentKey { static var defaultValue: RefreshAction? { nil } }
extension EnvironmentValues { public internal(set) var refresh: RefreshAction? { get { self[RefreshKey.self] } set { self[RefreshKey.self] = newValue } } }
extension View {
    /// Pulling a scroll view inside down runs `action`, with a spinner above the content until it returns.
    nonisolated public func refreshable(@_inheritActorContext action: @escaping @Sendable () async -> Void) -> some View { modifier(SteadyAction(keyPath: \.refresh, action: action) { newest in RefreshAction { await newest()() } }) }
}
/// The content of a scroll view that can be refreshed.
struct RefreshableContent<Content: View>: View {
    static var pullDistance: CGFloat { 80 }
    let content: Content, isRefreshing: Bool
    var body: some View {
        VStack(spacing: 0) {
            if isRefreshing { ProgressView().controlSize(.large).frame(maxWidth: .infinity).frame(height: 60) }
            content
        }
    }
}

// MARK: - Equatable views and modifiers from the environment

/// Runs its content again only when the new content is not equal to the old one.
public struct EquatableView<Content: View & Equatable>: View, Equatable {
    public var content: Content
    public init(content: Content) { self.content = content }
    nonisolated public static func == (a: Self, b: Self) -> Bool { MainActor.assumeIsolated { a.content == b.content } }
    public var body: some View { content }
}
extension View where Self: Equatable { public func equatable() -> EquatableView<Self> { EquatableView(content: self) } }

/// A modifier that is worked out from the environment of the view it is applied to.
@MainActor @preconcurrency public protocol EnvironmentalModifier: ViewModifier {
    associatedtype ResolvedModifier: ViewModifier
    @MainActor @preconcurrency func resolve(in environment: EnvironmentValues) -> ResolvedModifier
}
extension EnvironmentalModifier { public func body(content: Content) -> some View { ResolvingView(modifier: self, content: content) } }
private struct ResolvingView<M: EnvironmentalModifier>: View {
    let modifier: M, content: M.Content
    @Environment(\.self) private var environment
    var body: some View { content.modifier(modifier.resolve(in: environment)) }
}

extension View {
    /// Mirrors the view when the text runs from right to left.
    nonisolated public func flipsForRightToLeftLayoutDirection(_ enabled: Bool) -> some View { modifier(MirrorModifier(isEnabled: enabled)) }
}
private struct MirrorModifier: ViewModifier {
    let isEnabled: Bool
    @Environment(\.layoutDirection) private var direction
    func body(content: Content) -> some View { content.scaleEffect(x: isEnabled && direction == .rightToLeft ? -1 : 1, y: 1) }
}
