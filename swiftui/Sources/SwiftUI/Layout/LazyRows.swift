import Foundation

// Long lists build only the rows near the screen. A `ForEach` in a list, lazy stack or lazy grid hands out a
// `DeferredItem` for each row. The container around it (`LazyLinesItem`) knows how to place rows that nobody has built,
// by assuming a height for them. Everything else that asks such an item for anything builds the row and gets the real answer.

/// A row that is built when something first needs to know about it.
final class DeferredItem: LayoutItem {
    private var build: (() -> LayoutItem)?
    private var built: LayoutItem?
    /// What is known without building it.
    var knownSection: SectionTrait?
    /// The id that `scrollTo` knows it by.
    var key: AnyHashable?
    init(id: Int, _ build: @escaping () -> LayoutItem) { self.build = build; super.init(id: id) }
    var item: LayoutItem {
        if let built { return built }
        let new = build!()
        (built, build) = (new, nil)
        return new
    }
    /// The same row with something around it.
    func map(_ transform: @escaping (LayoutItem) -> LayoutItem) -> DeferredItem {
        let new = DeferredItem(id: id) { transform(self.item) }
        (new.knownSection, new.key) = (knownSection, key)
        return new
    }
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { false }
    override var traits: ItemTraits { get { item.traits } set { item.traits = newValue } }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { item.size(proposal) }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? { item.explicitGuide(key, proposal) }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] { item.render(in: rect, proposal, context) }
}
extension LayoutItem {
    /// Which section it is in. Does not build it.
    var section: SectionTrait? { if let row = self as? DeferredItem { row.knownSection } else { traits.section } }
}
extension Array where Element == LayoutItem {
    /// Puts something around each item, later for the ones that are not built yet.
    @MainActor func wrapped(_ transform: @escaping (LayoutItem) -> LayoutItem) -> [LayoutItem] {
        map { item in if let row = item as? DeferredItem { row.map(transform) } else { transform(item) } }
    }
}

/// One element of a `ForEach` in a lazy container. Its content is made when its items are first asked for.
final class RowNode<Element, Content: View>: EvaluatingNode {
    private var element: Element, content: (Element) -> Content
    private var child: Node?, isStale = true, hasNewSurroundings = false
    override var children: [Node] { child.map { [$0] } ?? [] }
    override var runsAppCode: Bool { true }
    init(_ context: NodeContext, _ element: Element, _ content: @escaping (Element) -> Content) {
        (self.element, self.content) = (element, content)
        super.init(context)
    }
    func update(_ element: Element, _ content: @escaping (Element) -> Content, _ view: any View, _ env: EnvironmentValues) {
        (self.element, self.content, isStale) = (element, content, true)
        super.update(view, env)
    }
    /// The same element in a new environment
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        if !isStale { hasNewSurroundings = true }
    }
    override func reevaluate() {
        (isStale, hasNewSurroundings) = (false, false)
        let content = evaluate { self.content(element) }
        child = reconcile(child, content, env)
    }
    func build() {
        if isStale || (hasNewSurroundings && needsEvaluation) { return reevaluate() }
        guard hasNewSurroundings, let child, let view = child.view else { return }
        hasNewSurroundings = false
        host.passesSameViews = true
        let passesNewAppViews = host.passesNewAppViews
        host.passesNewAppViews = false
        defer { (host.passesSameViews, host.passesNewAppViews) = (false, passesNewAppViews) }
        self.child = reconcile(child, view, env)
    }
    override func makeItems() -> [LayoutItem] {
        build()
        return child?.items ?? []
    }
}

/// A layout that places its children line by line, so that each line can be placed without the others. In a vertical one
/// the lines lie below each other, in a horizontal one they stand next to each other.
@MainActor protocol LineLayout {
    /// The direction in which one line follows the other.
    var axis: Axis { get }
    /// How many children a line has when it is offered this length across.
    func columns(in offered: CGFloat?) -> Int
    /// How long the lines are.
    func length(_ items: [LayoutItem], offered: CGFloat?) -> CGFloat
    /// Nil for the default distance, which depends on the children.
    var lineSpacing: CGFloat? { get }
    /// The size of one line, and where its children are in it.
    func line(_ items: [LayoutItem], offered: CGFloat?, in length: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)])
}
extension VStackLayout: LineLayout {
    var axis: Axis { .vertical }
    func columns(in offered: CGFloat?) -> Int { 1 }
    /// That of the first ones, because the others may not be built.
    func length(_ items: [LayoutItem], offered: CGFloat?) -> CGFloat { offered ?? items.prefix(20).reduce(0) { max($0, $1.size(.unspecified).width) } }
    var lineSpacing: CGFloat? { spacing }
    func line(_ items: [LayoutItem], offered: CGFloat?, in length: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)]) {
        let proposal = ProposedViewSize(width: length, height: nil), child = items[0].dimensions(proposal)
        let line = ViewDimensions(width: length, height: child.height) { _ in nil }
        return (CGSize(width: length, height: child.height), [(CGPoint(x: line[alignment] - child[alignment], y: 0), proposal)])
    }
}
extension HStackLayout: LineLayout {
    var axis: Axis { .horizontal }
    func columns(in offered: CGFloat?) -> Int { 1 }
    /// It is as high as its children, also when it is offered more.
    func length(_ items: [LayoutItem], offered: CGFloat?) -> CGFloat { items.prefix(20).reduce(0) { max($0, $1.size(.init(width: nil, height: offered)).height) } }
    var lineSpacing: CGFloat? { spacing }
    func line(_ items: [LayoutItem], offered: CGFloat?, in length: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)]) {
        let proposal = ProposedViewSize(width: nil, height: offered), child = items[0].dimensions(proposal)
        let line = ViewDimensions(width: child.width, height: max(length, child.height)) { _ in nil }
        return (CGSize(width: child.width, height: child.height), [(CGPoint(x: 0, y: line[alignment] - child[alignment]), proposal)])
    }
    /// Texts can only share a baseline when all of them are known.
    var canBeLazy: Bool { [.top, .center, .bottom].contains(alignment) }
}
extension CGRect {
    fileprivate func start(_ axis: Axis) -> CGFloat { axis == .vertical ? minY : minX }
    fileprivate func end(_ axis: Axis) -> CGFloat { axis == .vertical ? maxY : maxX }
}

/// The lines of a grid with sections. A header or footer has a line of its own, and each section starts a new one.
@MainActor struct SectionLines {
    private(set) var ranges: [Range<Int>] = [], lines: [Int] = []
    /// Nil where lines are simply full: with one column, or without sections.
    init?(_ items: [LayoutItem], columns: Int) {
        guard columns > 1, items.contains(where: { $0.section != nil }) else { return nil }
        lines.reserveCapacity(items.count)
        var last: SectionTrait?
        for (index, item) in items.enumerated() {
            let section = item.section
            if let line = ranges.last, line.count < columns, section?.id == last?.id, section?.role ?? .row == .row, last?.role ?? .row == .row {
                ranges[ranges.count - 1] = line.lowerBound..<index + 1
            } else { ranges.append(index..<index + 1) }
            lines.append(ranges.count - 1)
            last = section
        }
    }
}

/// What a lazy container remembers while its content changes.
@MainActor final class LazyMemory {
    /// The last known heights of lines, by the id of their first row.
    var heights: [Int: CGFloat] = [:]
    /// Assumed for lines that were never measured. It stays the same once the first ones were, so that nothing moves without need.
    var estimate: CGFloat?
    /// The rows that the last layout drew.
    var drawn = Set<Int>()
    /// Where everything was in the drawing before this one, and in this one.
    var before: Placed?, now: Placed?
    /// Not the item itself, which has this memory: the two would keep each other, and every row, alive for good.
    @MainActor struct Placed {
        fileprivate let rows: LazyLinesItem.Rows, plan: LazyLinesItem.Plan
        let rect: CGRect, drawing: Int, drawn: Set<Int>
        func origin(of id: Int, _ frame: CGRect) -> CGPoint? {
            guard let index = rows.indices[id] else { return nil }
            let start = rect.start(plan.axis) + plan.tops[plan.line(of: index)]
            return plan.axis == .vertical ? CGPoint(x: frame.minX, y: start) : CGPoint(x: start, y: frame.minY)
        }
    }
    nonisolated init() {}
}

/// A lazy stack or grid with rows that may not be built yet.
final class LazyLinesItem: LayoutItem {
    private let layout: any LineLayout, items: [LayoutItem], env: EnvironmentValues, memory: LazyMemory
    /// For offers of a height, which is shared between all rows.
    private lazy var complete = makeComplete()
    private let makeComplete: () -> LayoutItem
    private var plans: [CGFloat?: Plan] = [:]
    private let rows: Rows
    private lazy var keys = Dictionary(items.enumerated().compactMap { index, item in (item as? DeferredItem)?.key.map { ($0, index) } }, uniquingKeysWith: { a, _ in a })

    private var axis: Axis { layout.axis }
    private var cross: Axis { axis == .vertical ? .horizontal : .vertical }

    @MainActor fileprivate final class Rows {
        private let items: [LayoutItem]
        private(set) lazy var indices = Dictionary(items.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        /// The first row of each section after its header, and its last one, by the section's id.
        private(set) lazy var starts = Dictionary(items.enumerated().compactMap { index, item in item.section.flatMap { $0.role == .header ? nil : ($0.id, index) } }, uniquingKeysWith: { a, _ in a })
        private(set) lazy var ends = Dictionary(items.enumerated().compactMap { index, item in item.section.map { ($0.id, index) } }, uniquingKeysWith: { _, b in b })
        nonisolated init(_ items: [LayoutItem]) { self.items = items }
        private var lines: [Int: SectionLines?] = [:]
        func lines(_ columns: Int) -> SectionLines? {
            if let known = lines[columns] { return known }
            let new = SectionLines(items, columns: columns)
            lines[columns] = .some(new)
            return new
        }
    }
    /// Where the lines are when they are offered one length. `width` is that length across, `heights` go along the axis.
    @MainActor fileprivate final class Plan {
        let width: CGFloat, offered: CGFloat?, columns: Int, axis: Axis
        let sections: SectionLines?, items: Int
        var heights: [CGFloat] = [], isKnown: [Bool] = [], spacings: [ViewSpacing?] = [], tops: [CGFloat] = [], height: CGFloat = 0, fixed: [Int] = [], fullWidth: CGFloat
        init(width: CGFloat, offered: CGFloat?, columns: Int, axis: Axis, sections: SectionLines?, items: Int) {
            (self.width, self.offered, self.columns, self.axis, self.sections, self.items, fullWidth) = (width, offered, columns, axis, sections, items, width)
        }
        var lineCount: Int { sections?.ranges.count ?? (items + columns - 1) / columns }
        func line(of index: Int) -> Int { sections?.lines[index] ?? index / columns }
        func range(_ line: Int) -> Range<Int> { sections?.ranges[line] ?? line * columns..<min((line + 1) * columns, items) }
        func arrange(_ spacing: CGFloat?) {
            tops.removeAll(keepingCapacity: true)
            let usual = spacing == nil ? spacings.first { $0 != nil } ?? nil : nil
            var y: CGFloat = 0
            for index in heights.indices {
                if index > 0 { y += spacing ?? (spacings[index - 1] ?? usual ?? ViewSpacing()).distance(to: spacings[index] ?? usual ?? ViewSpacing(), along: axis) }
                tops.append(y)
                y += heights[index]
            }
            height = y
        }
        /// The first line that ends below `y`.
        func line(below y: CGFloat) -> Int {
            var low = 0, high = tops.count
            while low < high { let middle = (low + high) / 2; if tops[middle] + heights[middle] > y { high = middle } else { low = middle + 1 } }
            return low
        }
    }

    init(id: Int, layout: any LineLayout, items: [LayoutItem], env: EnvironmentValues, memory: LazyMemory, complete: @escaping () -> LayoutItem) {
        (self.layout, self.items, self.env, self.memory, makeComplete, rows) = (layout, items, env, memory, complete, Rows(items))
        super.init(id: id)
    }

    private func range(_ line: Int, _ plan: Plan) -> Range<Int> { plan.range(line) }
    private func isDeferred(_ line: Int, _ plan: Plan) -> Bool { items[range(line, plan)].allSatisfy { $0 is DeferredItem } }
    /// Returns whether the line, or the space around it, is not as high as assumed.
    @discardableResult private func measure(_ line: Int, _ plan: Plan) -> Bool {
        guard !plan.isKnown[line] else { return false }
        let row = Array(items[range(line, plan)]), size = layout.line(row, offered: plan.offered, in: plan.fullWidth).size
        var spacing = ViewSpacing()
        if layout.lineSpacing == nil {
            let traits = row[0].traits
            (spacing.isFlexibleGap, spacing.isBlank, spacing.spacerEdges, spacing.top, spacing.bottom) = (traits.isSpacer, traits.isBlankRow, traits.spacerEdges, traits.top, traits.bottom)
        }
        let old = plan.heights[line], assumed = (plan.spacings.first { $0 != nil } ?? nil) ?? ViewSpacing()
        let hasOtherSpace = layout.lineSpacing == nil && !spacing.isSame(as: assumed)
        let isWider = size[cross] > plan.fullWidth + 0.001
        (plan.isKnown[line], plan.heights[line], plan.spacings[line]) = (true, size[axis], spacing)
        plan.fullWidth = max(plan.fullWidth, size[cross])
        memory.heights[row[0].id] = size[axis]
        return abs(old - size[axis]) > 0.001 || isWider || hasOtherSpace
    }
    private func plan(_ offered: CGFloat?) -> Plan {
        if let known = plans[offered] { return known }
        let columns = max(1, layout.columns(in: offered))
        let plan = Plan(width: layout.length(items, offered: offered), offered: offered, columns: columns, axis: axis, sections: rows.lines(columns), items: items.count)
        let other = axis == .horizontal ? plans.values.first { $0.columns == plan.columns } : nil
        plans[offered] = plan
        let count = plan.lineCount
        plan.heights = Array(repeating: 0, count: count)
        plan.isKnown = Array(repeating: false, count: count)
        plan.spacings = Array(repeating: nil, count: count)
        if let other {
            // The same row, now with a height. Its size came from the other one.
            (plan.heights, plan.spacings, plan.tops, plan.height, plan.fixed) = (other.heights, other.spacings, other.tops, other.height, other.fixed)
            return plan
        }
        var assumed = memory.estimate
        for line in 0..<count {
            if !isDeferred(line, plan) { plan.fixed.append(line); measure(line, plan) }
            else if let height = memory.heights[items[plan.range(line).lowerBound].id] { plan.heights[line] = height }
            else {
                if assumed == nil { measure(line, plan); assumed = plan.heights[line] } else { plan.heights[line] = assumed! }
            }
        }
        if layout.lineSpacing == nil, let line = plan.isKnown.firstIndex(of: false), !plan.isKnown.contains(true) { measure(line, plan) }
        plan.arrange(layout.lineSpacing)
        return plan
    }

    override func computeSize(_ proposal: ProposedViewSize) -> CGSize {
        guard proposal[axis] == nil else { return complete.size(proposal) }
        LayoutItem.dependsOnRows = true
        let plan = plan(proposal[cross])
        var size = CGSize.zero
        (size[axis], size[cross]) = (plan.height, plan.fullWidth)
        return size
    }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        proposal[axis] == nil ? nil : complete.explicitGuide(key, proposal)
    }

    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard proposal[axis] == nil else { return complete.render(in: rect, proposal, context) }
        let axis = axis, isVertical = axis == .vertical, plan = plan(proposal[cross]), host = context.host, corner = context.origin + rect.origin, origin = isVertical ? corner.y : corner.x
        let visible = context.viewport?.visible ?? context.container
        // The same distance at which `LazyCellItem` leaves rows out.
        let margin = visible.size[axis] / 2
        var low = visible.start(axis) - margin - origin, high = visible.end(axis) + margin - origin
        let first = plan.line(below: visible.start(axis) - origin)
        var near = 0..<0, hasChanged = false, shift: CGFloat = 0
        let isAtEnd = context.viewport.map { $0.axes.contains(isVertical ? .vertical : .horizontal) && (isVertical ? $0.position.y > 0 && $0.position.y >= $0.limit.y - 0.5 : $0.position.x > 0 && $0.position.x >= $0.limit.x - 0.5) } ?? false
        // Lines that are higher or lower than assumed change which ones are near.
        while true {
            let start = plan.line(below: low)
            var end = start
            while end < plan.tops.count, plan.tops[end] < high { end += 1 }
            near = start..<end
            var isNew = false
            for line in near where measure(line, plan) { isNew = true }
            guard isNew else { break }
            hasChanged = true
            let top = first < plan.tops.count ? plan.tops[first] : plan.height, height = plan.height
            plan.arrange(layout.lineSpacing)
            // What is at the top of the screen stays there, or at the end, what is at the bottom.
            let change = isAtEnd ? plan.height - height : (first < plan.tops.count ? plan.tops[first] : plan.height) - top
            shift += change; low += change; high += change
        }
        if memory.estimate == nil, !near.isEmpty {
            let sample = near.filter { isDeferred($0, plan) }
            if !sample.isEmpty {
                let estimate = sample.reduce(0) { $0 + plan.heights[$1] } / CGFloat(sample.count)
                memory.estimate = estimate
                for line in plan.heights.indices where !plan.isKnown[line] && memory.heights[items[plan.range(line).lowerBound].id] == nil && plan.heights[line] != estimate {
                    plan.heights[line] = estimate
                    hasChanged = true
                }
                if hasChanged { plan.arrange(layout.lineSpacing) }
            }
        }
        // A sideways row is asked for its size without a height, and drawn with the height that came out. Its length is the drawn one.
        if !isVertical {
            for other in plans.values where other !== plan && other.columns == plan.columns && (abs(other.height - plan.height) > 0.001 || other.offered == nil && other.fullWidth < plan.fullWidth - 0.001) {
                (other.heights, other.spacings, other.tops, other.height) = (plan.heights, plan.spacings, plan.tops, plan.height)
                // Taller cells further on make the whole row taller.
                if other.offered == nil { other.fullWidth = max(other.fullWidth, plan.fullWidth) }
                hasChanged = true
            }
        }
        if hasChanged {
            // Everything around was placed for the assumed heights.
            LayoutItem.rowsVersion += 1
            host.measureAgain()
            if abs(shift) > 0.01, let viewport = context.viewport, viewport.axes.contains(isVertical ? .vertical : .horizontal) {
                viewport.move(viewport.position + (isVertical ? CGPoint(x: 0, y: shift) : CGPoint(x: shift, y: 0)))
            }
        }

        if memory.now?.drawing != host.drawingCount { memory.before = memory.now }
        // Views outside a long `ForEach` leave themselves out. Pinned headers show from far away.
        var lines = Set(near).union(plan.fixed)
        let isMoving = host.isMoving
        // While things move, those that were there stay.
        if isMoving { for id in memory.drawn { if let index = rows.indices[id] { lines.insert(plan.line(of: index)) } } }
        var context = context
        let report = context.reportChild
        context.reportChild = nil
        if isVertical {
            let rows = rows
            context.sectionEnd = { id in rows.ends[id].map { corner.y + plan.tops[plan.line(of: $0)] + plan.heights[plan.line(of: $0)] } }
            context.sectionStart = { id in rows.starts[id].map { corner.y + plan.tops[plan.line(of: $0)] } }
        }
        func place(_ cell: (origin: CGPoint, size: CGSize), _ line: Int) -> CGRect {
            if !isVertical { return CGRect(origin: rect.origin + CGPoint(x: plan.tops[line] + cell.origin.x, y: cell.origin.y), size: cell.size) }
            let x = env.layoutDirection == .rightToLeft ? rect.width - cell.origin.x - cell.size.width : cell.origin.x
            return CGRect(origin: rect.origin + CGPoint(x: x, y: plan.tops[line] + cell.origin.y), size: cell.size)
        }
        if let report {
            for line in plan.heights.indices where !lines.contains(line) {
                report(place((.zero, isVertical ? CGSize(width: plan.width, height: plan.heights[line]) : CGSize(width: plan.heights[line], height: plan.fullWidth)), line).offsetBy(dx: context.origin.x, dy: context.origin.y))
            }
        }
        var children: [(item: LayoutItem, frame: CGRect, proposal: ProposedViewSize, zIndex: Double)] = []
        for line in lines.sorted() {
            measure(line, plan)
            let row = Array(items[range(line, plan)])
            for (item, cell) in zip(row, layout.line(row, offered: plan.offered, in: plan.fullWidth).cells) {
                let frame = place((cell.origin, item.size(cell.proposal)), line)
                report?(frame.offsetBy(dx: context.origin.x, dy: context.origin.y))
                children.append((item, frame, cell.proposal, item.traits.zIndex))
            }
        }
        if let places = env.scrollPlaces { places.find(in: self, memory, context, rect) }
        memory.drawn = Set(children.map(\.item.id))
        let before = isMoving ? memory.before : nil
        let order = children.indices.sorted { (children[$0].zIndex, $0) < (children[$1].zIndex, $1) }
        let nodes = order.flatMap { index -> [RenderNode] in
            let child = children[index]
            var nodes = child.item.render(in: child.frame, child.proposal, context)
            // Rows that come from outside the drawn part move in from where they were.
            if let before, nodes.count == 1, !before.drawn.contains(child.item.id), let start = before.origin(of: child.item.id, child.frame) { nodes[0].cameFrom = start }
            return nodes
        }
        memory.now = .init(rows: rows, plan: plan, rect: rect, drawing: host.drawingCount, drawn: memory.drawn)
        return nodes
    }

    /// Where the row with an id for `scrollTo` is, or is assumed to be. Ids inside of rows are only known once those are built.
    func place(of key: AnyHashable, in rect: CGRect, building: Bool) -> CGRect? {
        guard let plan = plans.values.first(where: { abs($0.fullWidth - rect.size[cross]) < 0.01 }) else { return nil }
        let index = keys[key] ?? (building ? items.firstIndex { ($0 as? DeferredItem).map { Self.has(key, $0) } ?? false } : nil)
        guard let index else { return nil }
        let line = plan.line(of: index)
        if axis == .horizontal { return CGRect(x: rect.minX + plan.tops[line], y: rect.minY, width: plan.heights[line], height: rect.height) }
        return CGRect(x: rect.minX, y: rect.minY + plan.tops[line], width: rect.width, height: plan.heights[line])
    }
    private static func has(_ key: AnyHashable, _ item: LayoutItem) -> Bool {
        var next: LayoutItem? = item
        while let current = next {
            if let place = current as? ScrollPlaceItem, place.key == key { return true }
            next = (current as? DeferredItem)?.item ?? (current as? LazyCellItem)?.source ?? (current as? UnaryItem)?.base
        }
        return false
    }
}
