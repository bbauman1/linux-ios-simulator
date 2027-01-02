// Backgrounds that a view gives to the container around it. A subscription store looks for the ones meant for it and draws them
// behind its header or behind all of itself. For other containers the background goes right behind the view, reaching to the edges.

public struct ContainerBackgroundPlacement: Hashable, Sendable {
    let name: String
    public static let widget = Self(name: "widget"), navigation = Self(name: "navigation"), tabView = Self(name: "tabView"), cardSnippet = Self(name: "cardSnippet")
    /// Behind the columns of a split view, whose columns are opaque here.
    public static let navigationSplitView = Self(name: "navigationSplitView")
    public static let subscriptionStore = Self(name: "subscriptionStore"), subscriptionStoreHeader = Self(name: "subscriptionStoreHeader")
    public static let subscriptionStoreFullHeight = Self(name: "subscriptionStoreFullHeight")
    fileprivate var isForStore: Bool { name.hasPrefix("subscriptionStore") }
}
extension View {
    nonisolated public func containerBackground<S: ShapeStyle>(_ style: S, for placement: ContainerBackgroundPlacement) -> some View {
        containerBackground(for: placement) { Rectangle().fill(style) }
    }
    nonisolated public func containerBackground<V: View>(for placement: ContainerBackgroundPlacement, alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View {
        ContainerBackgroundView(content: self, placement: placement, alignment: alignment, background: content())
    }
    /// Draws the backgrounds that views inside gave for these places, behind all of this one. For the system's own containers.
    public func _showsContainerBackgrounds(for placements: Set<ContainerBackgroundPlacement>) -> some View {
        ContainerBackgroundReader(content: self, placements: placements)
    }
}
private struct ContainerBackgroundKey: PreferenceKey {
    static var defaultValue: [ContainerBackgroundPlacement: LatestBackground] { [:] }
    static func reduce(value: inout [ContainerBackgroundPlacement: LatestBackground], nextValue: () -> [ContainerBackgroundPlacement: LatestBackground]) {
        value.merge(nextValue()) { first, _ in first }
    }
}
private struct GivenBackgroundsKey: EnvironmentKey { static var defaultValue: [ContainerBackgroundPlacement: LatestBackground] { [:] } }
private extension EnvironmentValues {
    var givenContainerBackgrounds: [ContainerBackgroundPlacement: LatestBackground] { get { self[GivenBackgroundsKey.self] } set { self[GivenBackgroundsKey.self] = newValue } }
}
private struct ContainerBackgroundView<Content: View, Background: View>: View {
    let content: Content, placement: ContainerBackgroundPlacement, alignment: Alignment, background: Background
    @State private var latest = LatestBackground()
    @Environment(\.containerBackgroundsAreCollected) private var collected
    nonisolated init(content: Content, placement: ContainerBackgroundPlacement, alignment: Alignment, background: Background) {
        self.content = content; self.placement = placement; self.alignment = alignment; self.background = background
    }
    var body: some View {
        if placement.isForStore {
            let latest = latest, placement = placement
            let _ = latest.view.set(AnyView(Color.clear.overlay(alignment: alignment) { background }), transaction: .current)
            // For a store further out, and for one inside, when the background was given to the store itself.
            content.transformPreference(ContainerBackgroundKey.self) { $0[placement] = latest }
                .changeEnvironment(\.givenContainerBackgrounds, by: ObjectIdentifier(latest)) { $0[placement] = latest }
        } else if collected && placement == .widget {
            content.preference(key: WidgetBackgroundKey.self, value: AnyView(ZStack(alignment: alignment) { background }))
        } else {
            content.background(alignment: alignment) { background.ignoresSafeArea() }
        }
    }
}
private struct ContainerBackgroundReader<Content: View>: View {
    let content: Content, placements: Set<ContainerBackgroundPlacement>
    @State private var found: [ContainerBackgroundPlacement: LatestBackground] = [:]
    @Environment(\.givenContainerBackgrounds) private var given
    var body: some View {
        content.observePreference(ContainerBackgroundKey.self) { new in
            // The content updates with this view, and would report the same ones again without end.
            if new.mapValues(ObjectIdentifier.init) != found.mapValues(ObjectIdentifier.init) { found = new }
        }.background {
            let found = found.merging(given) { inner, _ in inner }
            ForEach(found.keys.filter { placements.contains($0) }.sorted { $0.name < $1.name }, id: \.self) { placement in
                if let background = found[placement] { LatestBackgroundView(latest: background).clipped().ignoresSafeArea() }
            }
        }
    }
}
