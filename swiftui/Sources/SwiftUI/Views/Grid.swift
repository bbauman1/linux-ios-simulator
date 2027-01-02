import Foundation

struct GridCell {
    /// The row it belongs to. A view outside any `GridRow` is a row by itself, as wide as the grid.
    var row: Int?, alignment: VerticalAlignment?
    var span = 1, anchor: UnitPoint?, column: HorizontalAlignment?, unsized: Axis.Set = []
}
private struct GridCellKey: LayoutValueKey { static var defaultValue: GridCell { GridCell() } }
extension ItemTraits { fileprivate var grid: GridCell { get { self.layoutValues[ObjectIdentifier(GridCellKey.self)] as? GridCell ?? GridCell() } set { self.layoutValues[ObjectIdentifier(GridCellKey.self)] = newValue } } }

/// Rows and columns that line up. Every column is as wide as its widest cell.
public struct Grid<Content: View>: View {
    let layout: GridLayout, content: Content
    public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        (layout, self.content) = (GridLayout(alignment: alignment, horizontalSpacing: horizontalSpacing, verticalSpacing: verticalSpacing), content())
    }
    public var body: some View { LayoutView(layout: layout, content: content) }
}
/// Its views are cells of the grid around it, so modifiers of a row apply to each cell.
public struct GridRow<Content: View>: View, PrimitiveView {
    public typealias Body = Never
    let alignment: VerticalAlignment?, content: Content
    public init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> Content) { (self.alignment, self.content) = (alignment, content()) }
    func makeNode(_ context: NodeContext) -> Node { GridRowNode<Content>(context) }
}
final class GridRowNode<Content: View>: Node {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: GridRow<Content>.self) { $0.pointee.content as any View } }, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let alignment = look(view, as: GridRow<Content>.self) { $0.pointee.alignment }
        return super.makeItems().map { [id, host, env] in TraitItem($0, id: host.itemID(id, $0.id), env: env) { $0.grid.row = id; $0.grid.alignment = alignment } }
    }
}
extension View {
    nonisolated public func gridCellColumns(_ count: Int) -> some View { trait { $0.grid.span = max(count, 1) } }
    nonisolated public func gridCellAnchor(_ anchor: UnitPoint) -> some View { trait { $0.grid.anchor = anchor } }
    nonisolated public func gridColumnAlignment(_ guide: HorizontalAlignment) -> some View { trait { $0.grid.column = guide } }
    nonisolated public func gridCellUnsizedAxes(_ axes: Axis.Set) -> some View { trait { $0.grid.unsized = axes } }
}
/// The same without being a view, for `AnyLayout`.
public struct GridLayout: Layout {
    public var alignment: Alignment, horizontalSpacing: CGFloat?, verticalSpacing: CGFloat?
    nonisolated public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) { (self.alignment, self.horizontalSpacing, self.verticalSpacing) = (alignment, horizontalSpacing, verticalSpacing) }
    public struct Cache {}
    public func makeCache(subviews: Subviews) -> Cache { Cache() }
    private struct Cell { let index: Int, column: Int, info: GridCell }
    private struct Solution { var rows: [[Cell]] = [], widths: [CGFloat] = [], heights: [CGFloat] = []; var gaps: [CGFloat] = [] }
    private var columnGap: CGFloat { horizontalSpacing ?? 8 }

    /// Gives each part its share of the space, the ones that can stretch least first.
    private func share(_ total: CGFloat, _ limits: [(least: CGFloat, most: CGFloat)]) -> [CGFloat] {
        var result = [CGFloat](repeating: 0, count: limits.count), left = total, count = CGFloat(limits.count)
        for index in limits.indices.sorted(by: { limits[$0].most - limits[$0].least < limits[$1].most - limits[$1].least }) {
            result[index] = min(max(left / count, limits[index].least), limits[index].most)
            (left, count) = (max(left - result[index], 0), count - 1)
        }
        return result
    }
    private func width(_ cell: Cell, _ widths: [CGFloat]) -> CGFloat {
        guard cell.info.row != nil else { return widths.reduce(0, +) + columnGap * CGFloat(max(widths.count - 1, 0)) }
        return widths[cell.column..<min(cell.column + cell.info.span, widths.count)].reduce(0, +) + columnGap * CGFloat(cell.info.span - 1)
    }
    private func solve(_ p: ProposedViewSize, _ views: Subviews) -> Solution {
        var solution = Solution()
        for (index, view) in views.enumerated() {
            let info = view[GridCellKey.self]
            if let row = info.row, let last = solution.rows.last?.last, last.info.row == row {
                solution.rows[solution.rows.count - 1].append(Cell(index: index, column: last.column + last.info.span, info: info))
            } else { solution.rows.append([Cell(index: index, column: 0, info: info)]) }
        }
        let cells = solution.rows.joined(), count = max(cells.filter { $0.info.row != nil }.map { $0.column + $0.info.span }.max() ?? 1, 1)
        func isSingle(_ cell: Cell) -> Bool { cell.info.row != nil && cell.info.span == 1 && !cell.info.unsized.contains(.horizontal) }
        // A cell over several columns widens them only by what they lack, each by the same.
        func widen(_ widths: inout [CGFloat], offer: (Cell, [CGFloat]) -> CGFloat?) {
            for cell in cells where (cell.info.row == nil || cell.info.span > 1) && !cell.info.unsized.contains(.horizontal) {
                let columns = cell.info.row == nil ? 0..<count : cell.column..<min(cell.column + cell.info.span, count)
                let wide = views[cell.index].sizeThatFits(ProposedViewSize(width: offer(cell, widths), height: nil)).width
                if wide == .infinity { for column in columns { widths[column] = .infinity }; continue }
                let missing = wide - width(cell, widths)
                if missing > 0 { for column in columns { widths[column] += missing / CGFloat(columns.count) } }
            }
        }
        func measure(_ offer: CGFloat?) -> [CGFloat] {
            var widths = [CGFloat](repeating: 0, count: count)
            for cell in cells where isSingle(cell) { widths[cell.column] = max(widths[cell.column], views[cell.index].sizeThatFits(ProposedViewSize(width: offer, height: nil)).width) }
            widen(&widths) { _, _ in offer }
            return widths
        }
        let gaps = columnGap * CGFloat(count - 1)
        if let total = p.width {
            // Like a stack: the columns that can stretch least choose first, and what they leave goes to the others.
            // A cell over several columns makes each of them as flexible as it is itself.
            let least = measure(0), most = measure(.infinity)
            var left = max(total - gaps, 0), waiting = CGFloat(count)
            solution.widths = [CGFloat](repeating: 0, count: count)
            func flexibility(_ column: Int) -> CGFloat { most[column].isFinite ? most[column] - least[column] : .infinity }
            for column in (0..<count).sorted(by: { (flexibility($0), $0) < (flexibility($1), $1) }) {
                for cell in cells where cell.column == column && isSingle(cell) {
                    solution.widths[column] = max(solution.widths[column], views[cell.index].sizeThatFits(ProposedViewSize(width: left / waiting, height: nil)).width)
                }
                (left, waiting) = (left.isFinite ? max(left - solution.widths[column], 0) : left, waiting - 1)
            }
            // Such a cell is offered what the other columns leave.
            widen(&solution.widths) { cell, widths in total.isFinite ? width(cell, widths) + max(total - gaps - widths.reduce(0, +), 0) : .infinity }
        } else { solution.widths = measure(nil) }

        func height(_ row: [Cell], _ offer: CGFloat?) -> CGFloat {
            let measured = row.filter { !$0.info.unsized.contains(.vertical) }.map { views[$0.index].sizeThatFits(ProposedViewSize(width: width($0, solution.widths), height: offer)).height }
            return measured.max() ?? 0
        }
        for (above, below) in zip(solution.rows, solution.rows.dropFirst()) {
            solution.gaps.append(verticalSpacing ?? above.flatMap { a in below.map { views[a.index].spacing.distance(to: views[$0.index].spacing, along: .vertical) } }.max() ?? 8)
        }
        if let total = p.height {
            solution.heights = share(max(total - solution.gaps.reduce(0, +), 0), solution.rows.map { let least = height($0, 0); return (least, max(least, height($0, .infinity))) })
            solution.heights = zip(solution.rows, solution.heights).map { height($0, $1) }
        } else { solution.heights = solution.rows.map { height($0, nil) } }
        return solution
    }
    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let s = solve(proposal, subviews)
        return CGSize(width: s.widths.reduce(0, +) + columnGap * CGFloat(max(s.widths.count - 1, 0)), height: s.heights.reduce(0, +) + s.gaps.reduce(0, +))
    }
    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let s = solve(proposal, subviews)
        var columns = [HorizontalAlignment?](repeating: nil, count: s.widths.count), y = bounds.minY
        for cell in s.rows.joined() { if let guide = cell.info.column, cell.column < columns.count { columns[cell.column] = guide } }
        for (number, row) in s.rows.enumerated() {
            let height = s.heights[number], vertical = row.first?.info.alignment ?? alignment.vertical
            let offers = row.map { ProposedViewSize(width: width($0, s.widths), height: height) }
            let sizes = zip(row, offers).map { subviews[$0.index].dimensions(in: $1) }
            // Text baselines line up with each other, not with a place in the row.
            let isBaseline = vertical == .firstTextBaseline || vertical == .lastTextBaseline, line = isBaseline ? sizes.map { $0[vertical] }.max() ?? 0 : 0
            for (index, cell) in row.enumerated() {
                let x = bounds.minX + s.widths[..<min(cell.column, s.widths.count)].reduce(0, +) + columnGap * CGFloat(cell.column), room = offers[index].width ?? 0, size = sizes[index]
                let area = ViewDimensions(width: room, height: height) { _ in nil }, horizontal = (cell.info.row == nil ? nil : columns[cell.column]) ?? alignment.horizontal
                var origin = CGPoint(x: area[horizontal] - size[horizontal], y: isBaseline ? line - size[vertical] : area[vertical] - size[vertical])
                if let anchor = cell.info.anchor { origin = CGPoint(x: (room - size.width) * anchor.x, y: (height - size.height) * anchor.y) }
                subviews[cell.index].place(at: CGPoint(x: x + origin.x, y: y + origin.y), proposal: offers[index])
            }
            y += height + (number < s.gaps.count ? s.gaps[number] : 0)
        }
    }
}
