import Foundation

struct MaskView<Content: View, Mask: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, mask: Mask
    func makeNode(_ context: NodeContext) -> Node { MaskNode<Content, Mask>(context) }
}
final class MaskNode<Content: View, Mask: View>: Node {
    private var content: Node?, mask: Node?
    override var children: [Node] { [content, mask].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { look(view, as: MaskView<Content, Mask>.self) { ($0.pointee.content, $0.pointee.mask) } }
        content = reconcile(content, views.0, env)
        mask = reconcile(mask, views.1, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let mask = mask?.singleItem()
        return (content?.items ?? []).wrapped { [host, id, env] in MaskItem($0, id: host.itemID(id, $0.id), env: env, mask: mask) }
    }
}
/// The content decides the size, and the mask is laid out in it.
final class MaskItem: UnaryItem {
    let mask: LayoutItem?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, mask: LayoutItem?) {
        self.mask = mask
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let inner = context.moved(by: rect.origin)
        node.children = base.render(in: node.bounds, p, inner)
        node.mask = mask?.render(in: node.bounds, ProposedViewSize(rect.size), inner) ?? []
        return [node]
    }
}
