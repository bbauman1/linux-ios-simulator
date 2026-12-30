import Foundation

// Lists, lazy stacks and lazy grids draw only the children near the visible part of the scroll view, and build only
// those of a long `ForEach` (LazyRows.swift). `onAppear` and `task` of a child wait until it is drawn, so an app that loads its next page when the
// last row appears does so when the user gets there.

private struct LazyKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    /// Whether views here appear only once they are drawn.
    var appearsWhenDrawn: Bool { get { self[LazyKey.self] } set { self[LazyKey.self] = newValue } }
}
/// A child that is left out while it is far away.
final class LazyCellItem: UnaryItem {
    /// What holds the ids for `scrollTo`, when that is not simply around the content.
    let source: LayoutItem?
    /// How far away it is still drawn, in lengths of the scroll view.
    let margin: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, source: LayoutItem?, margin: CGFloat = 0.5) { (self.source, self.margin) = (source, margin); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let place = rect.offsetBy(dx: context.origin.x, dy: context.origin.y)
        // Neighbours that only touch the edge are not in view.
        if let visible = context.viewport?.visible, !place.intersects(visible.insetBy(dx: 0.01 - visible.width * margin, dy: 0.01 - visible.height * margin)), context.host.mayLeaveOut(id) {
            node.isLeftOut = true
            // Its place still counts as a target.
            var item: LayoutItem? = source ?? base
            while let current = item {
                if let target = current as? ScrollPlaceItem { target.places.record(target.key, place, context) }
                item = (current as? UnaryItem)?.base
            }
            return [node]
        }
        context.host.drew(id)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
extension View {
    /// Applies to each child. The environment is that of the children.
    func lazyCells(source: LayoutItem? = nil) -> some View { modifyItems { LazyCellItem($0, id: $1, env: $2, source: source) }.environment(\.appearsWhenDrawn, true) }
}
@MainActor protocol DrawnNode: AnyObject {
    /// Whether it stays on hidden tabs and covered screens.
    var ignoresHiding: Bool { get }
    func appear()
    /// Returns whether it had appeared.
    @discardableResult func leave() -> Bool
}
/// Tells a node that its content was drawn.
final class DrawnItem: UnaryItem {
    weak var node: (any DrawnNode)?
    init(_ base: LayoutItem, env: EnvironmentValues, node: any DrawnNode) { self.node = node; super.init(base, id: base.id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        if let node { context.host.drew(node) }
        return super.render(in: rect, p, context)
    }
}
/// What the last layout drew.
@MainActor struct DrawnContent {
    private struct Entry { weak var node: (any DrawnNode)?; var pass: Int }
    private var nodes: [ObjectIdentifier: Entry] = [:], cells: [Int: Int] = [:], pass = 0
    /// Until then something may still move that a change would leave out.
    private var movingUntil = Date.distantPast
    mutating func begin(_ animation: Animation?) {
        pass += 1
        if let animation { movingUntil = max(movingUntil, Date() + min(animation.duration, 3)) }
    }
    mutating func drew(_ cell: Int) { cells[cell] = pass }
    func wasDrawn(_ cell: Int) -> Bool { cells[cell].map { $0 >= pass - 1 } ?? false }
    /// While something moves, what was there stays.
    func mayLeaveOut(_ cell: Int) -> Bool { !wasDrawn(cell) || !isMoving }
    var isMoving: Bool { Date() < movingUntil }
    /// Whether the node is new here.
    mutating func drew(_ node: any DrawnNode) -> Bool {
        let key = ObjectIdentifier(node), isNew = nodes[key]?.node !== node
        nodes[key] = Entry(node: node, pass: pass)
        return isNew
    }
    /// The nodes that are no longer drawn.
    mutating func end() -> [any DrawnNode] {
        cells = cells.filter { $0.value == pass }
        let gone = nodes.filter { $0.value.pass != pass }
        for key in gone.keys { nodes[key] = nil }
        return gone.values.compactMap(\.node)
    }
}
