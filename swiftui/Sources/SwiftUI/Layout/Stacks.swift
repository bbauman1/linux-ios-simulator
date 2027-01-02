import Foundation

/// The stack algorithm Apple describes publicly: subtract the spacing, then offer the least
/// flexible children an equal share of what is left, highest layout priority first.
struct StackSolver {
    let axis: Axis
    let spacing: CGFloat?
    let alignment: AlignmentKey

    struct Result {
        var size = CGSize.zero
        var children: [(position: CGPoint, proposal: ProposedViewSize)] = []
    }

    func solve(_ proposal: ProposedViewSize, _ subviews: LayoutSubviews) -> Result {
        guard !subviews.isEmpty else { return Result() }
        let cross: Axis = axis == .horizontal ? .vertical : .horizontal
        let gaps = subviews.indices.dropLast().map { spacing ?? subviews[$0].spacing.distance(to: subviews[$0 + 1].spacing, along: axis) }
        let totalGap = gaps.reduce(0, +)
        func offer(_ length: CGFloat?) -> ProposedViewSize {
            var result = proposal
            result[axis] = length
            return result
        }
        var proposals = Array(repeating: offer(nil), count: subviews.count)

        if let available = proposal[axis] {
            var remaining = available - totalGap
            let least = subviews.map { $0.sizeThatFits(offer(0))[axis] }
            let groups = Dictionary(grouping: subviews.indices, by: { subviews[$0].priority }).sorted { $0.key > $1.key }
            var reserved = least.reduce(0, +)
            for (_, group) in groups {
                reserved -= group.reduce(0) { $0 + least[$1] }
                var budget = remaining - reserved
                let flexibility = Dictionary(uniqueKeysWithValues: group.map {
                    ($0, group.count == 1 ? 0 : subviews[$0].sizeThatFits(offer(.infinity))[axis] - least[$0])
                })
                let order = group.sorted { (flexibility[$0]!, -least[$0], $0) < (flexibility[$1]!, -least[$1], $1) }
                for (position, index) in order.enumerated() {
                    // A child that can't be as small as its share is offered what it needs, so that what fills it fits (offers-list, K).
                    let share = max(0, budget / CGFloat(order.count - position), least[index])
                    proposals[index] = offer(share)
                    let taken = subviews[index].sizeThatFits(proposals[index])[axis]
                    budget -= taken
                    remaining -= taken
                }
            }
        }

        let dimensions = subviews.indices.map { subviews[$0].dimensions(in: proposals[$0]) }
        var result = Result()
        var crossMin = CGFloat.infinity, crossMax = -CGFloat.infinity
        var position: CGFloat = 0
        for index in subviews.indices {
            let size = CGSize(width: dimensions[index].width, height: dimensions[index].height)
            let start = -dimensions[index].value(alignment)
            crossMin = min(crossMin, start)
            crossMax = max(crossMax, start + size[cross])
            result.children.append((axis == .horizontal ? CGPoint(x: position, y: start) : CGPoint(x: start, y: position), proposals[index]))
            position += size[axis] + (index < gaps.count ? gaps[index] : 0)
        }
        for index in result.children.indices {
            if axis == .horizontal { result.children[index].position.y -= crossMin } else { result.children[index].position.x -= crossMin }
        }
        result.size[axis] = position
        result.size[cross] = dimensions.contains { (cross == .horizontal ? $0.width : $0.height) == .infinity } ? .infinity : crossMax - crossMin
        return result
    }

    typealias Cache = [ProposedViewSize: Result]
    func solve(_ proposal: ProposedViewSize, _ subviews: LayoutSubviews, _ cache: inout Cache) -> Result {
        if let known = cache[proposal] { return known }
        let result = solve(proposal, subviews)
        cache[proposal] = result
        return result
    }
    /// Children that take all they get become as tall as the row (or as wide as the column) even when nothing said how much
    /// room there is, as in a scroll view or inside fixedSize.
    func place(in bounds: CGRect, _ proposal: ProposedViewSize, _ subviews: LayoutSubviews, _ cache: inout Cache) {
        let cross: Axis = axis == .horizontal ? .vertical : .horizontal
        var proposal = proposal
        if proposal[cross] == nil {
            let own = solve(proposal, subviews, &cache).children, sizes = zip(subviews, own).map { $0.sizeThatFits($1.proposal)[cross] }
            proposal[cross] = max(bounds.size[cross], sizes.max() ?? 0)
        }
        for (subview, child) in zip(subviews, solve(proposal, subviews, &cache).children) {
            subview.place(at: bounds.origin + child.position, proposal: child.proposal)
        }
    }
}

public struct VStackLayout: Layout {
    public struct Cache { var results: [ProposedViewSize: StackSolver.Result] = [:] }
    public var alignment: HorizontalAlignment
    public var spacing: CGFloat?
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil) { (self.alignment, self.spacing) = (alignment, spacing) }
    public static var layoutProperties: LayoutProperties { var p = LayoutProperties(); p.stackOrientation = .vertical; return p }
    private var solver: StackSolver { .init(axis: .vertical, spacing: spacing, alignment: alignment.key) }
    public func makeCache(subviews: Subviews) -> Cache { Cache() }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize { solver.solve(proposal, subviews, &cache.results).size }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) { solver.place(in: bounds, proposal, subviews, &cache.results) }
}
public struct HStackLayout: Layout {
    public struct Cache { var results: [ProposedViewSize: StackSolver.Result] = [:] }
    public var alignment: VerticalAlignment
    public var spacing: CGFloat?
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil) { (self.alignment, self.spacing) = (alignment, spacing) }
    public static var layoutProperties: LayoutProperties { var p = LayoutProperties(); p.stackOrientation = .horizontal; return p }
    private var solver: StackSolver { .init(axis: .horizontal, spacing: spacing, alignment: alignment.key) }
    public func makeCache(subviews: Subviews) -> Cache { Cache() }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize { solver.solve(proposal, subviews, &cache.results).size }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) { solver.place(in: bounds, proposal, subviews, &cache.results) }
}
public struct ZStackLayout: Layout {
    public var alignment: Alignment
    public init(alignment: Alignment = .center) { self.alignment = alignment }
    /// Children around a shared alignment point, and the box that holds them. Only those of the highest priority make the box, and
    /// the others are offered its size. Spacers have the lowest. Measured on iOS 27.2 with test-apps/18-details-swiftui, page lone-spacers.
    private func box(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (box: CGRect, starts: [CGPoint], others: ProposedViewSize?) {
        let priorities = subviews.map(\.overlayPriority), highest = priorities.max() ?? 0
        guard priorities.contains(where: { $0 < highest }) else { let (box, starts) = simpleBox(proposal, Array(subviews)); return (box, starts, nil) }
        let box = simpleBox(proposal, subviews.filter { $0.overlayPriority == highest }).box, others = ProposedViewSize(box.size)
        let starts = subviews.map { subview -> CGPoint in
            let d = subview.dimensions(in: subview.overlayPriority == highest ? proposal : others)
            return CGPoint(x: -d[alignment.horizontal], y: -d[alignment.vertical])
        }
        return (box, starts, others)
    }
    private func simpleBox(_ proposal: ProposedViewSize, _ subviews: [LayoutSubview]) -> (box: CGRect, starts: [CGPoint]) {
        var box = CGRect.null
        let starts = subviews.map { subview -> CGPoint in
            let d = subview.dimensions(in: proposal)
            let start = CGPoint(x: -d[alignment.horizontal], y: -d[alignment.vertical])
            box = box.union(CGRect(x: start.x, y: start.y, width: d.width, height: d.height))
            return start
        }
        // Alignment has no meaning in an unlimited space, only the size does.
        if subviews.contains(where: { $0.sizeThatFits(proposal).width == .infinity }) { box.origin.x = 0; box.size.width = .infinity }
        if subviews.contains(where: { $0.sizeThatFits(proposal).height == .infinity }) { box.origin.y = 0; box.size.height = .infinity }
        return (box.isNull ? .zero : box, starts)
    }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { box(proposal, subviews).box.size }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        // What fills the space fills the stack, also where nothing said how large that is, or where another child is larger than the
        // space. Measured on iOS 27.2 with test-apps/14-glass-swiftui, page menu-places.
        var proposal = proposal
        for axis in [Axis.horizontal, .vertical] { if let p = proposal[axis], bounds.size[axis] > p { proposal[axis] = bounds.size[axis] } }
        for axis in [Axis.horizontal, .vertical] where proposal[axis] == nil {
            proposal[axis] = max(bounds.size[axis], subviews.map { $0.sizeThatFits(proposal)[axis] }.max() ?? 0)
        }
        let (box, starts, others) = box(proposal, subviews), highest = others == nil ? 0 : subviews.map(\.overlayPriority).max() ?? 0
        for (subview, start) in zip(subviews, starts) {
            subview.place(at: bounds.origin + (start - box.origin), proposal: others.flatMap { subview.overlayPriority < highest ? $0 : nil } ?? proposal)
        }
    }
}

/// Whether content is one view whatever happens, unlike an `if`. EmptyView doesn't count.
@MainActor func isAlwaysOneView(_ content: any View) -> Bool {
    if type(of: content) is any SeveralViews.Type, let several = content as? any SeveralViews { let real = several.views.filter { !($0 is EmptyView) }; return real.count == 1 && isAlwaysOneView(real[0]) }
    let kind = type(of: content)  // `is` would also find what an optional holds
    return kind == Spacer.self || kind is any Stack.Type
}
private protocol Stack {}
extension HStack: Stack {}
extension VStack: Stack {}
protocol SeveralViews { var views: [any View] { get } }
extension TupleView: SeveralViews {}

public struct VStack<Content: View>: View {
    nonisolated(unsafe) let layout: VStackLayout, content: Content
    nonisolated public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        (layout, self.content) = (VStackLayout(alignment: alignment, spacing: spacing), content())
    }
    public var body: some View { LayoutView(layout: layout, content: content) }
}
public struct HStack<Content: View>: View {
    nonisolated(unsafe) let layout: HStackLayout, content: Content
    nonisolated public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        (layout, self.content) = (HStackLayout(alignment: alignment, spacing: spacing), content())
    }
    public var body: some View { LayoutView(layout: layout, content: content) }
}
public struct ZStack<Content: View>: View {
    nonisolated(unsafe) let layout: ZStackLayout, content: Content
    nonisolated public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {
        (layout, self.content) = (ZStackLayout(alignment: alignment), content())
    }
    public var body: some View { LayoutView(layout: layout, content: content) }
}
public struct PinnedScrollableViews: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let sectionHeaders = Self(rawValue: 1), sectionFooters = Self(rawValue: 2)
}
/// They take the full cross-axis width, as on iOS.
public struct LazyVStack<Content: View>: View {
    let layout: VStackLayout, content: Content, pins: PinnedScrollableViews
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {
        (layout, self.content, pins) = (VStackLayout(alignment: alignment, spacing: spacing), content(), pinnedViews)
    }
    @ViewBuilder public var body: some View {
        let alignment = Alignment(horizontal: layout.alignment, vertical: .center)
        if !pins.isEmpty {
            ChildrenReader(content.environment(\.appearsWhenDrawn, true)) { children in
                LayoutView(layout: layout, content: PinnedSections(children: children, pins: pins), isLazy: true).frame(maxWidth: .infinity, alignment: alignment)
            }
        } else { LayoutView(layout: layout, content: content.lazyCells(), isLazy: true).frame(maxWidth: .infinity, alignment: alignment) }
    }
}
/// Keeps each header at the top of the scroll view until its section has gone by, and each footer at the bottom from when
/// its section begins. They lie over the rows, and are placed after them, once it is known where the section ends.
private struct PinnedSections: View {
    let children: [ChildView], pins: PinnedScrollableViews
    private func isPinned(_ section: SectionTrait) -> Bool {
        switch section.role { case .header: pins.contains(.sectionHeaders); case .footer: pins.contains(.sectionFooters); case .row: false }
    }
    var body: some View {
        let extents = Dictionary(uniqueKeysWithValues: Set(children.compactMap { $0.section?.id }).map { ($0, SectionExtent(section: $0)) })
        let starts = Dictionary(children.compactMap { child in child.section.flatMap { $0.role == .header ? nil : ($0.id, child.id) } }, uniquingKeysWith: { a, _ in a })
        ForEach(children) { child in
            if let section = child.section, let extent = extents[section.id] {
                let isPinned = isPinned(section)
                child.lazyCells(if: !isPinned).modifyItems { isPinned ? PinnedItem($0, id: $1, env: $2, extent: extent, hasBar: false) : SectionExtentItem($0, id: $1, env: $2, extent: extent, startsSection: starts[section.id] == child.id) }.zIndex(isPinned ? 1 : 0)
            } else { child.lazyCells(if: true) }
        }
    }
}
extension ChildView {
    @ViewBuilder fileprivate func lazyCells(if isLazy: Bool) -> some View { if isLazy { modifyItems { [item] in LazyCellItem($0, id: $1, env: $2, source: item) } } else { self } }
}
public struct LazyHStack<Content: View>: View {
    let layout: HStackLayout, content: Content
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {
        (layout, self.content) = (HStackLayout(alignment: alignment, spacing: spacing), content())
    }
    public var body: some View {
        LayoutView(layout: layout, content: content.lazyCells(), isLazy: layout.canBeLazy).frame(maxHeight: .infinity, alignment: Alignment(horizontal: .leading, vertical: layout.alignment))
    }
}

// MARK: - Grids

public struct GridItem: Sendable, Equatable {
    public enum Size: Sendable, Equatable {
        case fixed(CGFloat)
        case flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity)
        case adaptive(minimum: CGFloat, maximum: CGFloat = .infinity)
    }
    public var size: Size, spacing: CGFloat?, alignment: Alignment?
    public init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) { (self.size, self.spacing, self.alignment) = (size, spacing, alignment) }
}
struct LazyGridLayout: Layout, LineLayout {
    let axis: Axis  // the scrolling axis: lines fill the other one
    let tracks: [GridItem]
    let alignment: Alignment
    let spacing: CGFloat?

    /// Resolves the tracks to sizes and offsets across the grid.
    private func resolve(_ available: CGFloat) -> [(start: CGFloat, length: CGFloat, alignment: Alignment)] {
        let gapTotal = tracks.dropLast().reduce(0) { $0 + ($1.spacing ?? 8) }
        var remaining = available - gapTotal
        var flexible = 0
        for track in tracks {
            if case .fixed(let length) = track.size { remaining -= length } else { flexible += 1 }
        }
        var result: [(start: CGFloat, length: CGFloat, alignment: Alignment)] = []
        var position: CGFloat = 0
        for track in tracks {
            let gap = track.spacing ?? 8, alignment = track.alignment ?? alignment
            switch track.size {
            case .fixed(let length):
                result.append((position, length, alignment))
                position += length + gap
            case .flexible(let minimum, let maximum):
                let length = min(max(remaining / CGFloat(flexible), minimum), maximum)
                (remaining, flexible) = (remaining - length, flexible - 1)
                result.append((position, length, alignment))
                position += length + gap
            case .adaptive(let minimum, let maximum):
                // A minimum that doesn't fit gives one column of the width there is, as Apple's Backyard Birds expects.
                let part = remaining / CGFloat(flexible), share = part > 0 ? part : minimum
                let count = max(1, Int((share + gap) / (minimum + gap)))
                let length = min(maximum, (share - gap * CGFloat(count - 1)) / CGFloat(count))
                for _ in 0..<count {
                    result.append((position, length, alignment))
                    position += length + gap
                }
                (remaining, flexible) = (remaining - share, flexible - 1)
            }
        }
        return result
    }
    private func solve(_ proposal: ProposedViewSize, _ subviews: Subviews) -> (size: CGSize, cells: [(CGPoint, ProposedViewSize)]) {
        let cross: Axis = axis == .vertical ? .horizontal : .vertical
        let tracks = resolve(proposal[cross] ?? 0)
        guard !tracks.isEmpty else { return (.zero, []) }
        var cells: [(CGPoint, ProposedViewSize)] = []
        var position: CGFloat = 0
        let items = MainActor.assumeIsolated { subviews.map(\.item) }
        let lines = MainActor.assumeIsolated { SectionLines(items, columns: tracks.count)?.ranges } ?? stride(from: 0, to: subviews.count, by: tracks.count).map { $0..<min($0 + tracks.count, subviews.count) }
        var headings: [Int] = []
        for line in lines {
            let isLast = line.upperBound == subviews.count
            // Headers and footers go across all tracks.
            if MainActor.assumeIsolated({ items[line.lowerBound].section?.role ?? .row }) != .row {
                var offer = ProposedViewSize.unspecified
                offer[cross] = proposal[cross]
                headings.append(cells.count)
                var origin = CGPoint.zero
                if axis == .vertical { origin.y = position } else { origin.x = position }
                cells.append((origin, offer))
                position += subviews[line.lowerBound].sizeThatFits(offer)[axis] + (isLast ? 0 : spacing ?? 8)
                continue
            }
            var offers: [ProposedViewSize] = []
            for (column, _) in line.enumerated() {
                var offer = ProposedViewSize.unspecified
                offer[cross] = tracks[column].length
                offers.append(offer)
            }
            let extent = zip(line, offers).map { subviews[$0].sizeThatFits($1)[axis] }.max() ?? 0
            for (column, index) in line.enumerated() {
                let child = subviews[index].dimensions(in: offers[column])
                var cell = CGSize.zero
                cell[cross] = tracks[column].length
                cell[axis] = extent
                var origin = tracks[column].alignment.offset(of: child, in: ViewDimensions(width: cell.width, height: cell.height) { _ in nil })
                if axis == .vertical { origin.x += tracks[column].start; origin.y += position } else { origin.y += tracks[column].start; origin.x += position }
                cells.append((origin, offers[column]))
            }
            position += extent + (isLast ? 0 : spacing ?? 8)
        }
        var size = CGSize.zero
        size[axis] = position
        let used = tracks.last!.start + tracks.last!.length
        size[cross] = max(proposal[cross] ?? 0, used)
        if size[cross] > used {
            // Tracks that don't fill the space sit in it as the grid's alignment says.
            var all = size
            all[cross] = used
            let shift = alignment.offset(of: ViewDimensions(width: all.width, height: all.height) { _ in nil }, in: ViewDimensions(width: size.width, height: size.height) { _ in nil })
            for index in cells.indices { if axis == .vertical { cells[index].0.x += shift.x } else { cells[index].0.y += shift.y } }
        }
        for index in headings {
            let child = subviews[index].dimensions(in: cells[index].1)
            var line = CGSize(width: child.width, height: child.height)
            line[cross] = size[cross]
            let shift = alignment.offset(of: child, in: ViewDimensions(width: line.width, height: line.height) { _ in nil })
            if axis == .vertical { cells[index].0.x = shift.x } else { cells[index].0.y = shift.y }
        }
        return (size, cells)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { solve(proposal, subviews).size }
    func columns(in offered: CGFloat?) -> Int { resolve(offered ?? 0).count }
    func length(_ items: [LayoutItem], offered: CGFloat?) -> CGFloat { offered ?? 0 }
    var lineSpacing: CGFloat? { spacing ?? 8 }
    func line(_ items: [LayoutItem], offered: CGFloat?, in length: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)]) {
        let recorder = LayoutSubview.Recorder(), subviews = LayoutSubviews(elements: items.enumerated().map { LayoutSubview(item: $1, index: $0, recorder: recorder) }, layoutDirection: .leftToRight)
        let line = solve(axis == .vertical ? ProposedViewSize(width: offered ?? 0, height: nil) : ProposedViewSize(width: nil, height: offered ?? 0), subviews)
        return (line.size, line.cells.map { ($0.0, $0.1) })
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, cell) in zip(subviews, solve(proposal, subviews).cells) { subview.place(at: bounds.origin + cell.0, proposal: cell.1) }
    }
}
public struct LazyVGrid<Content: View>: View {
    let layout: LazyGridLayout, content: Content, pins: PinnedScrollableViews
    public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {
        layout = LazyGridLayout(axis: .vertical, tracks: columns, alignment: Alignment(horizontal: alignment, vertical: .center), spacing: spacing)
        (self.content, pins) = (content(), pinnedViews)
    }
    @ViewBuilder public var body: some View {
        if !pins.isEmpty {
            ChildrenReader(content.environment(\.appearsWhenDrawn, true)) { children in LayoutView(layout: layout, content: PinnedSections(children: children, pins: pins), isLazy: true) }
        } else { LayoutView(layout: layout, content: content.lazyCells(), isLazy: true) }
    }
}
public struct LazyHGrid<Content: View>: View {
    let layout: LazyGridLayout, content: Content
    public init(rows: [GridItem], alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, pinnedViews: PinnedScrollableViews = [], @ViewBuilder content: () -> Content) {
        layout = LazyGridLayout(axis: .horizontal, tracks: rows, alignment: Alignment(horizontal: .center, vertical: alignment), spacing: spacing)
        self.content = content()
    }
    public var body: some View { LayoutView(layout: layout, content: content.lazyCells(), isLazy: true) }
}

public struct ViewThatFits<Content: View>: View {
    private struct Choice: Layout {
        let axes: Axis.Set
        func pick(_ proposal: ProposedViewSize, _ subviews: Subviews) -> LayoutSubview? {
            subviews.first {
                // Along the other axis there is as much room as there will be.
                let ideal = $0.sizeThatFits(ProposedViewSize(width: axes.contains(.horizontal) ? nil : proposal.width, height: axes.contains(.vertical) ? nil : proposal.height))
                return (!axes.contains(.horizontal) || ideal.width <= proposal.width ?? .infinity)
                    && (!axes.contains(.vertical) || ideal.height <= proposal.height ?? .infinity)
            } ?? subviews.last
        }
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { pick(proposal, subviews)?.sizeThatFits(proposal) ?? .zero }
        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            guard let chosen = pick(proposal, subviews) else { return }
            for subview in subviews {
                // Views that were not chosen are kept out of the window.
                subview.place(at: subview == chosen ? bounds.origin : CGPoint(x: -1e6, y: -1e6), proposal: proposal)
            }
        }
    }
    let axes: Axis.Set, content: Content
    public init(in axes: Axis.Set = [.horizontal, .vertical], @ViewBuilder content: () -> Content) { (self.axes, self.content) = (axes, content()) }
    @State private var shown = StateLocation<Int?>(nil)
    /// Only the chosen view is drawn, and only it can open sheets, popovers and alerts.
    public var body: some View {
        let shown = shown, id = shown.get()
        LayoutView(layout: Choice(axes: axes), content: ShownScreens(choices: content.modifyItems {
            let id = $1
            return AnchorItem($0, id: id, env: $2) { _, _, host in if shown.current != id { host.scheduleAfterLayout { shown.set(id, transaction: Transaction()) } } }
        }) { items in items.firstIndex { $0.id == id } ?? 0 })
    }
}

// MARK: - Spacer and Divider

public struct Spacer: View, PrimitiveView {
    public typealias Body = Never
    public var minLength: CGFloat?
    nonisolated public init(minLength: CGFloat? = nil) { self.minLength = minLength }
    func makeNode(_ context: NodeContext) -> Node {
        LeafNode(context) { node, view in SpacerItem(id: node.host.itemID(node.id, 0), minLength: (view as! Spacer).minLength ?? 8, axis: node.env.stackAxis) }
    }
}
final class SpacerItem: LayoutItem {
    let minLength: CGFloat, axis: Axis?
    init(id: Int, minLength: CGFloat, axis: Axis?) {
        (self.minLength, self.axis) = (minLength, axis)
        super.init(id: id)
        traits.isSpacer = true
        // Below every ordinary view, so a spacer only takes what the others leave.
        traits.layoutPriority = -.infinity
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize {
        CGSize(width: axis == .vertical ? 0 : max(minLength, proposal.width ?? minLength),
               height: axis == .horizontal ? 0 : max(minLength, proposal.height ?? minLength))
    }
}

public struct Divider: View, PrimitiveView {
    public typealias Body = Never
    nonisolated public init() {}
    func makeNode(_ context: NodeContext) -> Node {
        LeafNode(context) { node, _ in
            let vertical = node.env.stackAxis == .horizontal, thickness = node.env.pixelLength
            let color = Paint.color(Color.separator.resolve(in: node.env))
            let item = ContentItem(id: node.host.itemID(node.id, 0), size: {
                vertical ? CGSize(width: thickness, height: $0.height ?? 10) : CGSize(width: $0.width ?? 10, height: thickness)
            }, content: { .shape(Path($0), color, .init()) })
            item.traits.menu.isDivider = true
            return item
        }
    }
}

/// A node with no children that contributes one item.
final class LeafNode: Node {
    private let makeItem: (LeafNode, any View) -> LayoutItem
    /// Whether two views give the same item in the same environment. Without it the item is made anew with each update.
    private let isSame: ((any View, any View) -> Bool)?
    private var made: (view: any View, environment: Int, items: [LayoutItem])?
    init(_ context: NodeContext, isSame: (@MainActor (any View, any View) -> Bool)? = nil, makeItem: @escaping @MainActor (LeafNode, any View) -> LayoutItem) {
        (self.makeItem, self.isSame) = (makeItem, isSame)
        super.init(context)
    }
    override func makeItems() -> [LayoutItem] {
        guard let view else { return [] }
        guard let isSame else { return [makeItem(self, view)] }
        // In a page that moves, most shapes stay as they are, and what was measured stays with them.
        if let made, made.environment == env.id, isSame(made.view, view) { return made.items }
        let items = [makeItem(self, view)]
        made = (view, env.id, items)
        return items
    }
}
/// An item that draws one thing. `content` receives the bounds, with the origin at zero.
final class ContentItem: LayoutItem {
    private let sizing: (ProposedViewSize) -> CGSize
    private let content: (CGRect) -> RenderContent
    /// Distance from the bottom edge up to the text baseline.
    private let baseline: CGFloat?
    private let morph: ShapeMorph?
    /// How far the drawing goes over the top and bottom edges.
    private let reach: CGFloat
    var opacity = 1.0
    init(id: Int, size: @escaping (ProposedViewSize) -> CGSize, content: @escaping (CGRect) -> RenderContent, baseline: CGFloat? = nil, morph: ShapeMorph? = nil, reach: CGFloat = 0) {
        (sizing, self.content, self.baseline, self.morph, self.reach) = (size, content, baseline, morph, reach)
        super.init(id: id)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { sizing(proposal) }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        guard let baseline, key == VerticalAlignment.firstTextBaseline.key || key == VerticalAlignment.lastTextBaseline.key else { return nil }
        return size(proposal).height - baseline
    }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let rect = reach == 0 ? rect : rect.insetBy(dx: 0, dy: -reach)
        let drawn = ContainerArea.drawing(context.containerShape, at: context.origin + rect.origin) { content(CGRect(origin: .zero, size: rect.size)) }
        var node = RenderNode(id: id, frame: rect, content: drawn, morph: morph)
        // The states in between follow the same container.
        if let morph, let area = context.containerShape {
            node.morph = ShapeMorph(type: morph.type, numbers: morph.numbers) { [origin = context.origin + rect.origin] rect, numbers in MainActor.assumeIsolated { ContainerArea.drawing(area, at: origin) { morph.path(rect, numbers) } } }
        }
        node.opacity = opacity
        return [node]
    }
}
