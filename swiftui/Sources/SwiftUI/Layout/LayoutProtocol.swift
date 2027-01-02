import Foundation

/// A text or symbol at the top or bottom of a view. What is above or below keeps a distance that depends on its size.
struct TextEdge: Sendable, Equatable {
    var size: CGFloat, isSymbol = false
    /// Between lines of text above and this one.
    var leading: CGFloat = 0
    // Measured on iOS 18.0 and 27.2 with the pages "spacing" and "spacing-inside" of test app 18, to about a third of a point.
    var above: CGFloat { share(isSymbol ? 0.14 : 0.37) }
    var below: CGFloat { share(isSymbol ? 0.2 : 0.62) }
    private func share(_ part: CGFloat) -> CGFloat { (size * part * 3).rounded() / 3 }
}
extension Collection where Element == LayoutItem {
    /// Of views next to each other, the one that wants the largest distance counts, wherever it stands. Others don't.
    var topEdge: TextEdge? { compactMap(\.traits.top).max { $0.above < $1.above } }
    var bottomEdge: TextEdge? { compactMap(\.traits.bottom).max { $0.below < $1.below } }
}
public struct ViewSpacing: Sendable {
    var isFlexibleGap = false, isBlank = false
    var spacerEdges: Edge.Set = []
    var top: TextEdge?, bottom: TextEdge?
    public static let zero = ViewSpacing()
    public init() {}
    func isSame(as other: ViewSpacing) -> Bool { (isFlexibleGap, isBlank, spacerEdges, top, bottom) == (other.isFlexibleGap, other.isBlank, other.spacerEdges, other.top, other.bottom) }
    public func distance(to next: ViewSpacing, along axis: Axis) -> CGFloat {
        if isFlexibleGap || next.isFlexibleGap || spacerEdges.contains(axis == .horizontal ? .trailing : .bottom) || next.spacerEdges.contains(axis == .horizontal ? .leading : .top) { return 0 }
        guard axis == .vertical, !isBlank, !next.isBlank else { return 8 }
        switch (bottom, next.top) {
        case (let above?, let below?):
            return above.isSymbol || below.isSymbol ? 0 : (below.leading * 3 - 0.001).rounded(.up) / 3
        case (let above?, nil): return above.below
        case (nil, let below?): return below.above
        case (nil, nil): break
        }
        return 8
    }
    public mutating func formUnion(_ other: ViewSpacing, edges: Edge.Set = .all) {}
    public func union(_ other: ViewSpacing, edges: Edge.Set = .all) -> ViewSpacing { self }
}

public struct LayoutSubview: Equatable {
    struct Placement { let position: CGPoint, anchor: UnitPoint, proposal: ProposedViewSize }
    final class Recorder { var placements: [Int: Placement] = [:] }
    let item: LayoutItem
    let index: Int
    let recorder: Recorder

    public static func == (a: Self, b: Self) -> Bool { a.item === b.item }
    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { MainActor.assumeIsolated { item.size(proposal) } }
    public func dimensions(in proposal: ProposedViewSize) -> ViewDimensions { MainActor.assumeIsolated { item.dimensions(proposal) } }
    public var priority: Double { MainActor.assumeIsolated { item.traits.layoutPriority } }
    /// A spacer with something around it, such as padding, counts like other views in a ZStack.
    var overlayPriority: Double { MainActor.assumeIsolated { item.traits.yields ? -.infinity : item.traits.layoutPriority == -.infinity ? 0 : item.traits.layoutPriority } }
    public var spacing: ViewSpacing {
        var spacing = ViewSpacing()
        spacing.isFlexibleGap = MainActor.assumeIsolated { item.traits.isSpacer }
        spacing.spacerEdges = MainActor.assumeIsolated { item.traits.spacerEdges }
        spacing.isBlank = MainActor.assumeIsolated { item.traits.isBlankRow }
        (spacing.top, spacing.bottom) = MainActor.assumeIsolated { (item.traits.top, item.traits.bottom) }
        return spacing
    }
    public subscript<K: LayoutValueKey>(key: K.Type) -> K.Value {
        MainActor.assumeIsolated { item.traits.layoutValues[ObjectIdentifier(key)] as? K.Value } ?? K.defaultValue
    }
    public func place(at position: CGPoint, anchor: UnitPoint = .topLeading, proposal: ProposedViewSize) {
        recorder.placements[index] = Placement(position: position, anchor: anchor, proposal: proposal)
    }
}

public struct LayoutSubviews: Equatable, RandomAccessCollection {
    let elements: [LayoutSubview]
    public var layoutDirection: LayoutDirection
    public var startIndex: Int { 0 }
    public var endIndex: Int { elements.count }
    public subscript(index: Int) -> LayoutSubview { elements[index] }
    public typealias SubSequence = Slice<LayoutSubviews>
    public typealias Element = LayoutSubview
    public typealias Index = Int
}

public struct LayoutProperties: Sendable {
    public var stackOrientation: Axis?
    public init() {}
}

public protocol Layout {
    typealias Subviews = LayoutSubviews
    associatedtype Cache = Void
    static var layoutProperties: LayoutProperties { get }
    func makeCache(subviews: Subviews) -> Cache
    func updateCache(_ cache: inout Cache, subviews: Subviews)
    func spacing(subviews: Subviews, cache: inout Cache) -> ViewSpacing
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache)
    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat?
    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat?
}
extension Layout {
    public static var layoutProperties: LayoutProperties { LayoutProperties() }
    public func updateCache(_ cache: inout Cache, subviews: Subviews) { cache = makeCache(subviews: subviews) }
    public func spacing(subviews: Subviews, cache: inout Cache) -> ViewSpacing { ViewSpacing() }
    public func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }
    public func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGFloat? { nil }
    @MainActor @preconcurrency
    public func callAsFunction<V: View>(@ViewBuilder _ content: () -> V) -> some View {
        LayoutView(layout: self, content: content())
    }
}
extension Layout where Cache == Void {
    public func makeCache(subviews: Subviews) {}
}

public struct AnyLayout: Layout {
    private struct Run {
        let size: (ProposedViewSize, LayoutSubviews) -> CGSize
        let place: (CGRect, ProposedViewSize, LayoutSubviews) -> Void
        let properties: LayoutProperties
    }
    private let run: Run
    public init<L: Layout>(_ layout: L) {
        run = Run(size: { proposal, subviews in
            var cache = layout.makeCache(subviews: subviews)
            return layout.sizeThatFits(proposal: proposal, subviews: subviews, cache: &cache)
        }, place: { bounds, proposal, subviews in
            var cache = layout.makeCache(subviews: subviews)
            _ = layout.sizeThatFits(proposal: proposal, subviews: subviews, cache: &cache)
            layout.placeSubviews(in: bounds, proposal: proposal, subviews: subviews, cache: &cache)
        }, properties: L.layoutProperties)
    }
    var orientation: Axis? { run.properties.stackOrientation }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { run.size(proposal, subviews) }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { run.place(bounds, proposal, subviews) }
}

/// Any `Layout` applied to content.
struct LayoutView<L: Layout, Content: View>: View, PrimitiveView {
    typealias Body = Never
    let layout: L
    let content: Content
    /// Whether it places its children from the top down, and builds only those near the screen.
    var isLazy = false
    func makeNode(_ context: NodeContext) -> Node { LayoutNode<L, Content>(context) }
}
final class LayoutNode<L: Layout, Content: View>: Node {
    override var isContainer: Bool { true }
    private var child: Node?
    private lazy var memory = LazyMemory()
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let (content, orientation): (any View, Axis?) = apart { look(view, as: LayoutView<L, Content>.self) { ($0.pointee.content, ($0.pointee.layout as? AnyLayout)?.orientation) } }
        var childEnv = env
        childEnv.stackAxis = orientation ?? L.layoutProperties.stackOrientation
        // Reuse the previous child environment while nothing changed, to keep its identity.
        if let known = childEnvironment, known.parent == env.id, known.axis == childEnv.stackAxis {
            childEnv = known.env
        } else {
            if childEnv.stackAxis == .vertical, env.isInList { childEnv.stacksControls = true }
            if env.barRow == .item { childEnv.barRow = .stack }
            childEnvironment = (env.id, childEnv.stackAxis, childEnv)
        }
        child = reconcile(child, content, childEnv)
    }
    private var childEnvironment: (parent: Int, axis: Axis?, env: EnvironmentValues)?
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let (layout, isLazy, isOneView) = look(view, as: LayoutView<L, Content>.self) { ($0.pointee.layout, $0.pointee.isLazy, { [content = $0.pointee.content] in isAlwaysOneView(content) }) }
        let items = super.makeItems(), id = host.itemID(id, 0), env = env
        func complete() -> LayoutItem {
            let item = LayoutContainerItem(id: id, layout: layout, items: items, env: env)
            if items.count == 1, items[0].traits.yields, layout is VStackLayout || layout is HStackLayout, isOneView() {
                item.traits.holdsOnlySpacer = true
                item.traits.layoutPriority = -.infinity
            }
            return item
        }
        // Sideways from right to left, everything would move when a length changes.
        if isLazy, let layout = layout as? any LineLayout, layout.axis == .vertical || env.layoutDirection == .leftToRight, items.contains(where: { $0 is DeferredItem }) {
            return [LazyLinesItem(id: id, layout: layout, items: items, env: env, memory: memory, complete: complete)]
        }
        return [complete()]
    }
}

final class LayoutContainerItem<L: Layout>: LayoutItem {
    private let layout: L
    private let items: [LayoutItem]
    private let isRightToLeft: Bool
    private let recorder = LayoutSubview.Recorder()
    private let subviews: LayoutSubviews
    private var cache: L.Cache
    private var placed: (proposal: ProposedViewSize, frames: [(rect: CGRect, proposal: ProposedViewSize)])?

    init(id: Int, layout: L, items: [LayoutItem], env: EnvironmentValues) {
        self.layout = layout
        self.items = items
        isRightToLeft = env.layoutDirection == .rightToLeft
        let recorder = recorder
        subviews = LayoutSubviews(elements: items.enumerated().map { LayoutSubview(item: $1, index: $0, recorder: recorder) },
                                  layoutDirection: env.layoutDirection)
        cache = layout.makeCache(subviews: subviews)
        super.init(id: id)
        traits.isBlankRow = layout is HStackLayout && !items.isEmpty && items.allSatisfy(\.traits.isSpacer)
        if env.barRow == .item { traits.holdsBarButtons = items.contains(where: \.traits.isButton) }
        if let first = items.first, let last = items.last {
            if layout is VStackLayout { (traits.top, traits.bottom) = (first.traits.top, last.traits.bottom) }
            if layout is HStackLayout || layout is ZStackLayout { (traits.top, traits.bottom) = (items.topEdge, items.bottomEdge) }
            let ends: (Edge.Set, Edge.Set)? = layout is HStackLayout ? (.leading, .trailing) : layout is VStackLayout ? (.top, .bottom) : nil
            if let ends {
                if first.traits.isSpacer || first.traits.spacerEdges.contains(ends.0) { traits.spacerEdges.formUnion(ends.0) }
                if last.traits.isSpacer || last.traits.spacerEdges.contains(ends.1) { traits.spacerEdges.formUnion(ends.1) }
            }
        }
    }

    override func findDrawnIDs(_ ids: inout [Int]) -> Bool {
        ids.append(id)
        for item in items where !item.findDrawnIDs(&ids) { return false }
        return true
    }
    /// The version of the rows inside that the caches are for.
    private var rowsVersion: Int?
    private func noticingRows<T>(_ work: () -> T) -> T {
        if let rowsVersion, rowsVersion != LayoutItem.rowsVersion {
            cache = layout.makeCache(subviews: subviews)
            (placed, self.rowsVersion) = (nil, nil)
        }
        let (result, depends) = LayoutItem.noticingRows(work)
        if depends { rowsVersion = LayoutItem.rowsVersion }
        return result
    }

    override func computeSize(_ proposal: ProposedViewSize) -> CGSize {
        noticingRows { layout.sizeThatFits(proposal: proposal, subviews: subviews, cache: &cache) }
    }

    /// Child frames relative to the container, before any right-to-left mirroring.
    private func frames(_ proposal: ProposedViewSize) -> [(rect: CGRect, proposal: ProposedViewSize)] { noticingRows { findFrames(proposal) } }
    private func findFrames(_ proposal: ProposedViewSize) -> [(rect: CGRect, proposal: ProposedViewSize)] {
        if let placed, placed.proposal == proposal { return placed.frames }
        let bounds = CGRect(origin: .zero, size: size(proposal))
        recorder.placements = [:]
        layout.placeSubviews(in: bounds, proposal: proposal, subviews: subviews, cache: &cache)
        let placements = recorder.placements
        let frames = items.enumerated().map { index, item -> (rect: CGRect, proposal: ProposedViewSize) in
            // The documented fallback for a subview that was not placed is the center.
            let placement = placements[index] ?? .init(position: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: proposal)
            let size = item.size(placement.proposal)
            let origin = CGPoint(x: placement.position.x - size.width * placement.anchor.x,
                                 y: placement.position.y - size.height * placement.anchor.y)
            return (CGRect(origin: origin, size: size), placement.proposal)
        }
        placed = (proposal, frames)
        return frames
    }

    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        let bounds = CGRect(origin: .zero, size: size(proposal))
        let own = key.axis == .horizontal
            ? layout.explicitAlignment(of: HorizontalAlignment(key.id), in: bounds, proposal: proposal, subviews: subviews, cache: &cache)
            : layout.explicitAlignment(of: VerticalAlignment(key.id), in: bounds, proposal: proposal, subviews: subviews, cache: &cache)
        if let own { return own }
        // Measured on iOS: containers pass on baselines and an app's own guides, but not these.
        if key.isEdgeOrCenter { return nil }
        let values = zip(items, frames(proposal)).compactMap { item, frame -> CGFloat? in
            if frame.rect.minX <= -1e6 { return nil }  // Not chosen by `ViewThatFits`
            return item.explicitGuide(key, frame.proposal).map { $0 + (key.axis == .horizontal ? frame.rect.minX : frame.rect.minY) }
        }
        guard !values.isEmpty else { return nil }
        if key == VerticalAlignment.firstTextBaseline.key { return values.min() }
        if key == VerticalAlignment.lastTextBaseline.key { return values.max() }
        return values.reduce(0, +) / CGFloat(values.count)
    }

    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let frames = frames(proposal)
        var context = context
        let report = context.reportChild
        context.reportChild = nil
        let order = items.indices.sorted { (items[$0].traits.zIndex, $0) < (items[$1].traits.zIndex, $1) }
        return order.flatMap { index -> [RenderNode] in
            var frame = frames[index].rect
            if isRightToLeft { frame.origin.x = rect.width - frame.maxX }
            frame.origin = frame.origin + rect.origin
            report?(frame.offsetBy(dx: context.origin.x, dy: context.origin.y))
            // Views that `ViewThatFits` did not choose are neither drawn nor reported.
            if frames[index].rect.minX <= -1e6 { return [] }
            return items[index].render(in: frame, frames[index].proposal, context)
        }
    }
}
