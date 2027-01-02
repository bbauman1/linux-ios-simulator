import Foundation

/// Gives the view a node of its own, so that its contents have places within it instead of places on the page.
final class GeometryGroupItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
