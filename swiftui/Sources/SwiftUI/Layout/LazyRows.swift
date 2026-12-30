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
    private var child: Node?, isStale = true
    override var children: [Node] { child.map { [$0] } ?? [] }
    init(_ context: NodeContext, _ element: Element, _ content: @escaping (Element) -> Content) {
        (self.element, self.content) = (element, content)
        super.init(context)
    }
    func update(_ element: Element, _ content: @escaping (Element) -> Content, _ view: any View, _ env: EnvironmentValues) {
        (self.element, self.content, isStale) = (element, content, true)
        super.update(view, env)
    }
    override func reevaluate() {
        isStale = false
        let content = evaluate { self.content(element) }
        child = reconcile(child, content, env)
    }
    func build() { if isStale { reevaluate() } }
    override func makeItems() -> [LayoutItem] {
        build()
        return child?.items ?? []
    }
}

/// A layout that places its children line by line from the top, so that each line can be placed without the others.
@MainActor protocol LineLayout {
    /// How many children a line has.
    func columns(in width: CGFloat) -> Int
    /// How wide it is when it may choose.
    func idealWidth(_ items: [LayoutItem]) -> CGFloat
    /// Nil for the default distance, which depends on the children.
    var lineSpacing: CGFloat? { get }
    /// The size of one line, and where its children are in it.
    func line(_ items: [LayoutItem], in width: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)])
}
extension VStackLayout: LineLayout {
    func columns(in width: CGFloat) -> Int { 1 }
    /// That of the first ones, because the others may not be built.
    func idealWidth(_ items: [LayoutItem]) -> CGFloat { items.prefix(20).reduce(0) { max($0, $1.size(.unspecified).width) } }
    var lineSpacing: CGFloat? { spacing }
    func line(_ items: [LayoutItem], in width: CGFloat) -> (size: CGSize, cells: [(origin: CGPoint, proposal: ProposedViewSize)]) {
        let proposal = ProposedViewSize(width: width, height: nil), child = items[0].dimensions(proposal)
        let line = ViewDimensions(width: width, height: child.height) { _ in nil }
        return (CGSize(width: width, height: child.height), [(CGPoint(x: line[alignment] - child[alignment], y: 0), proposal)])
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
    struct Placed { let item: LazyLinesItem, rect: CGRect, drawing: Int, drawn: Set<Int> }
    nonisolated init() {}
}

/// A lazy stack or grid with rows that may not be built yet.
final class LazyLinesItem: LayoutItem {
    private let layout: any LineLayout, items: [LayoutItem], env: EnvironmentValues, memory: LazyMemory
    /// For offers of a height, which is shared between all rows.
    private lazy var complete = makeComplete()
    private let makeComplete: () -> LayoutItem
    private var plans: [CGFloat: Plan] = [:]
    private lazy var indices = Dictionary(items.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
    private lazy var keys = Dictionary(items.enumerated().compactMap { index, item in (item as? DeferredItem)?.key.map { ($0, index) } }, uniquingKeysWith: { a, _ in a })

    /// Where the lines are at one width.
    @MainActor private final class Plan {
        let width: CGFloat, columns: Int
        var heights: [CGFloat] = [], isKnown: [Bool] = [], spacings: [ViewSpacing?] = [], tops: [CGFloat] = [], height: CGFloat = 0, fixed: [Int] = [], fullWidth: CGFloat
        init(width: CGFloat, columns: Int) { (self.width, self.columns, fullWidth) = (width, columns, width) }
        func arrange(_ spacing: CGFloat?) {
            tops.removeAll(keepingCapacity: true)
            let usual = spacing == nil ? spacings.first { $0 != nil } ?? nil : nil
            var y: CGFloat = 0
            for index in heights.indices {
                if index > 0 { y += spacing ?? (spacings[index - 1] ?? usual ?? ViewSpacing()).distance(to: spacings[index] ?? usual ?? ViewSpacing(), along: .vertical) }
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
        (self.layout, self.items, self.env, self.memory, makeComplete) = (layout, items, env, memory, complete)
        super.init(id: id)
    }

    private func range(_ line: Int, _ plan: Plan) -> Range<Int> { line * plan.columns..<min((line + 1) * plan.columns, items.count) }
    private func isDeferred(_ line: Int, _ plan: Plan) -> Bool { items[range(line, plan)].allSatisfy { $0 is DeferredItem } }
    /// Returns whether the line is not as high as assumed.
    @discardableResult private func measure(_ line: Int, _ plan: Plan) -> Bool {
        guard !plan.isKnown[line] else { return false }
        let row = Array(items[range(line, plan)]), size = layout.line(row, in: plan.width).size
        var spacing = ViewSpacing()
        if layout.lineSpacing == nil {
            let traits = row[0].traits
            (spacing.isFlexibleGap, spacing.textLeading) = (traits.isSpacer, traits.textLeading)
        }
        let old = plan.heights[line]
        (plan.isKnown[line], plan.heights[line], plan.spacings[line]) = (true, size.height, spacing)
        plan.fullWidth = max(plan.fullWidth, size.width)
        memory.heights[row[0].id] = size.height
        return abs(old - size.height) > 0.001
    }
    private func plan(_ width: CGFloat) -> Plan {
        if let known = plans[width] { return known }
        let plan = Plan(width: width, columns: max(1, layout.columns(in: width)))
        plans[width] = plan
        let count = (items.count + plan.columns - 1) / plan.columns
        plan.heights = Array(repeating: 0, count: count)
        plan.isKnown = Array(repeating: false, count: count)
        plan.spacings = Array(repeating: nil, count: count)
        var assumed = memory.estimate
        for line in 0..<count {
            if !isDeferred(line, plan) { plan.fixed.append(line); measure(line, plan) }
            else if let height = memory.heights[items[line * plan.columns].id] { plan.heights[line] = height }
            else {
                if assumed == nil { measure(line, plan); assumed = plan.heights[line] } else { plan.heights[line] = assumed! }
            }
        }
        if layout.lineSpacing == nil, let line = plan.isKnown.firstIndex(of: false), !plan.isKnown.contains(true) { measure(line, plan) }
        plan.arrange(layout.lineSpacing)
        return plan
    }
    private lazy var idealWidth = layout.idealWidth(items)
    /// The width of the lines.
    private func lineWidth(_ proposal: ProposedViewSize) -> CGFloat? {
        guard proposal.height == nil else { return nil }
        return proposal.width ?? idealWidth
    }

    override func computeSize(_ proposal: ProposedViewSize) -> CGSize {
        guard let width = lineWidth(proposal) else { return complete.size(proposal) }
        LayoutItem.dependsOnRows = true
        let plan = plan(width)
        return CGSize(width: plan.fullWidth, height: plan.height)
    }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        lineWidth(proposal) == nil ? complete.explicitGuide(key, proposal) : nil
    }

    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard let width = lineWidth(proposal) else { return complete.render(in: rect, proposal, context) }
        let plan = plan(width), host = context.host, origin = context.origin + rect.origin
        let visible = context.viewport?.visible ?? context.container
        // The same distance at which `LazyCellItem` leaves rows out.
        var low = visible.minY - visible.height / 2 - origin.y, high = visible.maxY + visible.height / 2 - origin.y
        let first = plan.line(below: visible.minY - origin.y)
        var near = 0..<0, hasChanged = false, shift: CGFloat = 0
        let isAtEnd = context.viewport.map { $0.axes.contains(.vertical) && $0.position.y > 0 && $0.position.y >= $0.limit.y - 0.5 } ?? false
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
                for line in plan.heights.indices where !plan.isKnown[line] && memory.heights[items[line * plan.columns].id] == nil && plan.heights[line] != estimate {
                    plan.heights[line] = estimate
                    hasChanged = true
                }
                if hasChanged { plan.arrange(layout.lineSpacing) }
            }
        }
        if hasChanged {
            // Everything around was placed for the assumed heights.
            LayoutItem.rowsVersion += 1
            host.measureAgain()
            if abs(shift) > 0.01, let viewport = context.viewport, viewport.axes.contains(.vertical) {
                viewport.move(CGPoint(x: viewport.position.x, y: viewport.position.y + shift))
            }
        }

        if memory.now?.drawing != host.drawingCount { memory.before = memory.now }
        // Views outside a long `ForEach` leave themselves out. Pinned headers show from far away.
        var lines = Set(near).union(plan.fixed)
        let isMoving = host.isMoving
        // While things move, those that were there stay.
        if isMoving { for id in memory.drawn { if let index = indices[id] { lines.insert(index / plan.columns) } } }
        var context = context
        let report = context.reportChild
        context.reportChild = nil
        func place(_ cell: (origin: CGPoint, size: CGSize), _ line: Int) -> CGRect {
            let x = env.layoutDirection == .rightToLeft ? rect.width - cell.origin.x - cell.size.width : cell.origin.x
            return CGRect(origin: rect.origin + CGPoint(x: x, y: plan.tops[line] + cell.origin.y), size: cell.size)
        }
        if let report {
            for line in plan.heights.indices where !lines.contains(line) {
                report(place((.zero, CGSize(width: plan.width, height: plan.heights[line])), line).offsetBy(dx: context.origin.x, dy: context.origin.y))
            }
        }
        var children: [(item: LayoutItem, frame: CGRect, proposal: ProposedViewSize, zIndex: Double)] = []
        for line in lines.sorted() {
            measure(line, plan)
            let row = Array(items[range(line, plan)])
            for (item, cell) in zip(row, layout.line(row, in: plan.width).cells) {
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
            if let before, nodes.count == 1, !before.drawn.contains(child.item.id), let start = before.item.origin(of: child.item.id, in: before.rect, child.frame) { nodes[0].cameFrom = start }
            return nodes
        }
        memory.now = .init(item: self, rect: rect, drawing: host.drawingCount, drawn: memory.drawn)
        return nodes
    }
    private func origin(of id: Int, in rect: CGRect, _ frame: CGRect) -> CGPoint? {
        guard let index = indices[id], let plan = plans.values.first(where: { abs($0.fullWidth - rect.width) < 0.01 }) else { return nil }
        return CGPoint(x: frame.minX, y: rect.minY + plan.tops[index / plan.columns])
    }

    /// Where the row with an id for `scrollTo` is, or is assumed to be. Ids inside of rows are only known once those are built.
    func place(of key: AnyHashable, in rect: CGRect, building: Bool) -> CGRect? {
        guard let plan = plans.values.first(where: { abs($0.fullWidth - rect.width) < 0.01 }) else { return nil }
        let index = keys[key] ?? (building ? items.firstIndex { ($0 as? DeferredItem).map { Self.has(key, $0) } ?? false } : nil)
        guard let index else { return nil }
        let line = index / plan.columns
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
