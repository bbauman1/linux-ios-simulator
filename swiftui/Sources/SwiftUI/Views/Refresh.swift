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
/// How far a scroll view that can be refreshed is pulled down.
struct RefreshPull: Equatable {
    /// The room that the spinner takes while it refreshes, and how far the content comes down before it starts. As `UIRefreshControl` on iOS 18.0.
    static let room: CGFloat = 181 / 3, start: CGFloat = room + 111
    /// How far the content is below its usual place, with that room. Negative once it has scrolled up.
    var distance: CGFloat = 0
    /// Where the spinner is, from the top of the content.
    var place: CGFloat = 0
}
/// The content of a scroll view that can be refreshed.
struct RefreshableContent<Content: View>: View {
    let content: Content, isRefreshing: Bool, pull: StateLocation<RefreshPull>
    var body: some View {
        VStack(spacing: 0) {
            if isRefreshing { Color.clear.frame(height: RefreshPull.room) }
            content
        }
        .overlay(alignment: .top) { RefreshSpinner(isRefreshing: isRefreshing, pull: pull) }
    }
}
/// Its spokes appear one after the other while the content is pulled down. Then they make half a turn, and become those of a spinner.
struct RefreshSpinner: View {
    let isRefreshing: Bool, pull: StateLocation<RefreshPull>
    /// How dark each spoke is after each pull of 170 points, of 144. Measured for UIKit on iOS 18.0.
    nonisolated private static let fill: [(pull: Double, dark: [Double])] = [
        (28, [0, 0, 0, 0, 0, 0, 0, 0]), (50, [16, 2, 0, 0, 0, 0, 0, 0]), (69.1, [37, 9, 0, 0, 0, 0, 0, 0]), (83.4, [56, 22, 0, 0, 0, 0, 0, 0]),
        (96, [74, 39, 0, 0, 0, 0, 0, 0]), (110.1, [95, 62, 30, 0, 0, 0, 0, 0]), (119.8, [108, 80, 52, 24, 0, 0, 0, 0]),
        (126.1, [115, 91, 68, 45, 21, 0, 0, 0]), (132.1, [122, 101, 82, 64, 45, 24, 6, 0]), (138.4, [128, 115, 98, 82, 66, 52, 36, 22]),
        (144.5, [132, 123, 109, 99, 87, 78, 65, 54]), (150.1, [136, 127, 121, 112, 104, 100, 88, 80]), (156.1, [140, 135, 129, 123, 119, 115, 109, 104]),
        (164.8, [142, 141, 139, 137, 135, 135, 132, 129]), (170, [144, 144, 144, 144, 144, 144, 144, 144]),
    ]
    /// How dark the spokes are when the content is pulled down this far, from 0 to 1.
    nonisolated static func spokes(at distance: CGFloat) -> [Double] {
        let pull = distance * 170 / RefreshPull.start, next = min(max(fill.firstIndex { $0.pull >= pull } ?? fill.count - 1, 1), fill.count - 1)
        let (a, b) = (fill[next - 1], fill[next]), part = min(max((pull - a.pull) / (b.pull - a.pull), 0), 1)
        return zip(a.dark, b.dark).map { ($0 + ($1 - $0) * part) / 144 }
    }
    private static let turning = Animation.spring(response: 2 * .pi / 3.86, dampingFraction: 1)
    var body: some View {
        let pull = pull.get(), isShown = isRefreshing || pull.distance > 0.01
        ZStack {
            if isShown {
                ZStack {
                    spokes(isRefreshing ? Array(repeating: 1, count: 8) : Self.spokes(at: pull.distance)).opacity(isRefreshing ? 0 : 1)
                    if isRefreshing { spokes(nil).transition(.opacity) }
                }
                .rotationEffect(.degrees(isRefreshing ? 180 : 0))
                .animation(isRefreshing ? Self.turning : nil, value: isRefreshing)
                .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: "Refresh"))
            }
        }
        .frame(maxWidth: .infinity).frame(height: 0).offset(y: pull.place).allowsHitTesting(false)
        .opacity(pull.distance > 0.01 ? 1 : 0)
    }
    /// Nil for a spinner's, which change with the time.
    private func spokes(_ dark: [Double]?) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { spoke in
                let shape = Capsule().fill(Color.primary.opacity(144 / 255.0)).frame(width: 2.9, height: 7.85).offset(y: -10.925).turned(.degrees(Double(spoke) * 45))
                if let dark { shape.opacity(dark[spoke]) } else { shape.effect { $0.spoke = spoke + 8; $0.opacity = Spinner.opacity(of: spoke + 8) } }
            }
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
