import Foundation

public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content> {
    public var data: Data
    public var content: (Data.Element) -> Content
    let id: (Data.Element) -> ID
    var delete: ((IndexSet) -> Void)?
    var move: ((IndexSet, Int) -> Void)?
    var insert: RowInsertion?
}
extension ForEach {
    /// For builders of other things than views, such as the pins of a map.
    @_spi(Builders) public init(_data data: Data, id: @escaping (Data.Element) -> ID, content: @escaping (Data.Element) -> Content) { self.init(data: data, content: content, id: id) }
    @_spi(Builders) public func _id(of element: Data.Element) -> ID { id(element) }
}
extension ForEach: View where Content: View { public typealias Body = Never }
extension ForEach where Content: View {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.init(data: data, content: content, id: { $0[keyPath: id] })
    }
    public init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID {
        self.init(data: data, content: content, id: { $0.id })
    }
    public init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int {
        self.init(data: data, content: content, id: { $0 })
    }
    public init<C: MutableCollection & RandomAccessCollection>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content)
    where Data == Binding<C> {
        self.init(data: data, content: content, id: { $0.wrappedValue[keyPath: id] })
    }
    public func onDelete(perform action: ((IndexSet) -> Void)?) -> Self { var copy = self; copy.delete = action; return copy }
    public func onMove(perform action: ((IndexSet, Int) -> Void)?) -> Self { var copy = self; copy.move = action; return copy }
}
public protocol DynamicViewContent<Data>: View {
    associatedtype Data: Collection
    var data: Data { get }
}
extension ForEach: DynamicViewContent where Content: View {}
extension View {
    /// Keeps a row where it is.
    nonisolated public func moveDisabled(_ isDisabled: Bool) -> some View { trait { if isDisabled { $0.isMoveDisabled = true } } }
    nonisolated public func deleteDisabled(_ isDisabled: Bool) -> some View { trait { if isDisabled { $0.isDeleteDisabled = true } } }
}
extension ForEach: PrimitiveView where Content: View {
    func makeNode(_ context: NodeContext) -> Node { ForEachNode<Data, ID, Content>(context) }
}
final class ForEachNode<Data: RandomAccessCollection, ID: Hashable, Content: View>: EvaluatingNode {
    override var isExchangeable: Bool { true }
    private var nodes: [(id: AnyHashable, node: Node)] = []
    override var children: [Node] { nodes.map(\.node) }
    private struct Repeated: Hashable { let id: AnyHashable, count: Int }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        reevaluate()
    }
    override func reevaluate() {
        let view = view as! ForEach<Data, ID, Content>
        if let deferred = view.data as? any DeferredElements {
            nodes = [(0, reconcile(nodes.first?.node, evaluate { deferred.rows { AnyView(view.content($0 as! Data.Element)) } }, env))]
            return
        }
        let contents = evaluate { view.data.map { (AnyHashable(view.id($0)), view.content($0)) } }
        var known = Dictionary(nodes.map { ($0.id, $0.node) }, uniquingKeysWith: { a, _ in a })
        var seen: [AnyHashable: Int] = [:]
        nodes = contents.map { id, content in
            // Repeated ids are a mistake in the app, but must not lose rows.
            let count = seen[id, default: 0]
            seen[id] = count + 1
            let key = count == 0 ? id : AnyHashable(Repeated(id: id, count: count))
            return (key, reconcile(known.removeValue(forKey: key), content, env))
        }
        for node in known.values { node.unmount() }
    }
    override func makeItems() -> [LayoutItem] {
        let view = view as! ForEach<Data, ID, Content>
        if view.data is any DeferredElements { return nodes.flatMap(\.node.items) }
        var items: [LayoutItem] = []
        for (index, entry) in nodes.enumerated() {
            for (number, item) in entry.node.items.enumerated() {
                var base = item
                if number == 0, let places = env.scrollPlaces { base = ScrollPlaceItem(item, id: item.id, env: env, places: places, key: entry.id) }
                items.append(TraitItem(base, id: base.id, env: env) { traits in
                    if traits.tag == nil { traits.tag = entry.id }
                    if let delete = view.delete { traits.delete = { delete(IndexSet(integer: index)) } }
                    if traits.isDeleteDisabled { traits.delete = nil }
                    traits.rowDrop = rowDrop(index, view, canMove: !traits.isMoveDisabled)
                })
            }
        }
        return items
    }
    private func rowDrop(_ index: Int, _ view: ForEach<Data, ID, Content>, canMove: Bool) -> RowDrop? {
        guard view.move != nil || view.insert != nil else { return nil }
        var drop = RowDrop(source: id, index: index)
        drop.insert = view.insert
        if canMove, let move = view.move { drop.move = { move($0, $1) } }
        return drop
    }
}

// MARK: - Sections

public struct Section<Parent, Content, Footer> { let header: Parent, content: Content, footer: Footer }
extension Section: View where Parent: View, Content: View, Footer: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent, @ViewBuilder footer: () -> Footer) { self.init(header: header(), content: content(), footer: footer()) }
}
extension Section where Parent: View, Content: View, Footer == EmptyView {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(header: header(), content: content(), footer: EmptyView()) }
    public init(header: Parent, @ViewBuilder content: () -> Content) { self.init(header: header, content: content(), footer: EmptyView()) }
}
extension Section where Parent: View, Content: View, Footer: View {
    public init(header: Parent, footer: Footer, @ViewBuilder content: () -> Content) { self.init(header: header, content: content(), footer: footer) }
}
extension Section where Parent == EmptyView, Content: View, Footer: View {
    public init(footer: Footer, @ViewBuilder content: () -> Content) { self.init(header: EmptyView(), content: content(), footer: footer) }
    public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) { self.init(header: EmptyView(), content: content(), footer: footer()) }
}
extension Section where Parent == EmptyView, Content: View, Footer == EmptyView {
    public init(@ViewBuilder content: () -> Content) { self.init(header: EmptyView(), content: content(), footer: EmptyView()) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(header: Text(title), content: content(), footer: EmptyView()) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(header: Text(title), content: content(), footer: EmptyView()) }
}
extension Section: PrimitiveView where Parent: View, Content: View, Footer: View {
    func makeNode(_ context: NodeContext) -> Node { SectionNode<Parent, Content, Footer>(context) }
}
final class SectionNode<Parent: View, Content: View, Footer: View>: Node {
    private var header: Node?, content: Node?, footer: Node?
    override var children: [Node] { [header, content, footer].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let view = view as! Section<Parent, Content, Footer>
        func label(_ content: some View, isHeader: Bool) -> AnyView {
            env.isInList ? AnyView(ListSectionLabel(content: content, isHeader: isHeader)) : AnyView(content)
        }
        header = reconcile(header, label(view.header, isHeader: true), env)
        content = reconcile(content, view.content, env)
        footer = reconcile(footer, label(view.footer, isHeader: false), env)
    }
    override func makeItems() -> [LayoutItem] {
        func mark(_ node: Node?, _ role: SectionTrait.Role) -> [LayoutItem] {
            (node?.items ?? []).map { base in TraitItem(base, id: base.id, env: env) { $0.section = SectionTrait(id: id, role: role) } }
        }
        return mark(header, .header) + mark(content, .row) + mark(footer, .footer)
    }
}

// MARK: - Reading the children of a view

/// Builds a view from the separate children of `content`. Containers such as List and Picker
/// use it to look at tags and sections and to place each child themselves.
struct ChildrenReader<Content: View, Result: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content
    let build: ([ChildView]) -> Result
    init(_ content: Content, @ViewBuilder build: @escaping ([ChildView]) -> Result) { (self.content, self.build) = (content, build) }
    func makeNode(_ context: NodeContext) -> Node { ChildrenReaderNode<Content, Result>(context) }
}
struct ChildView: View, PrimitiveView, Identifiable {
    typealias Body = Never
    let item: LayoutItem
    nonisolated var id: Int { item.id }
    var traits: ItemTraits { item.traits }
    func makeNode(_ context: NodeContext) -> Node { LeafNode(context) { ($1 as! ChildView).item } }
}
final class ChildrenReaderNode<Content: View, Result: View>: EvaluatingNode {
    private var content: Node?, result: Node?
    override var children: [Node] { [content, result].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        content = reconcile(content, (view as! ChildrenReader<Content, Result>).content, env)
        reevaluate()
    }
    override func reevaluate() {
        let children = (content?.items ?? []).map(ChildView.init)
        let view = evaluate { (self.view as! ChildrenReader<Content, Result>).build(children) }
        result = reconcile(result, view, env)
    }
    override func makeItems() -> [LayoutItem] {
        // The children may have changed on their own since the last update.
        reevaluate()
        return result?.items ?? []
    }
}
/// Keeps a view and its state alive without drawing it.
final class CulledItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] { [] }
}
/// A screen that another one can cover. It then keeps its state and leaves a mark in the drawing,
/// from which the animator knows that it is behind something rather than gone.
final class ScreenItem: UnaryItem {
    let covered: [TransitionPart]?, resetsAnimation: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, covered: [TransitionPart]?, resetsAnimation: Bool) { self.resetsAnimation = resetsAnimation; self.covered = covered?.mirrored(env.layoutDirection == .rightToLeft); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.covered = covered
        node.resetsAnimation = resetsAnimation
        if covered == nil { node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin)) }
        return [node]
    }
}
extension View {
    func screen(isCovered: Bool, by parts: [TransitionPart], resetsAnimation: Bool = true) -> some View { ShownScreens(content: Single(content: self)) { isCovered ? nil : 0 }.modifyItems { ScreenItem($0, id: $1, env: $2, covered: isCovered ? parts : nil, resetsAnimation: resetsAnimation) } }
    func culled(_ isCulled: Bool) -> some View { modifyItems { isCulled ? CulledItem($0, id: $1, env: $2) : $0 } }
}

// MARK: - Collection helpers that SwiftUI adds

extension RangeReplaceableCollection where Self: MutableCollection, Index == Int {
    public mutating func remove(atOffsets offsets: IndexSet) {
        for index in offsets.reversed() { remove(at: self.index(startIndex, offsetBy: index)) }
    }
}
extension MutableCollection where Self: RangeReplaceableCollection, Index == Int {
    public mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moved = source.map { self[$0] }
        let insertion = destination - source.count(in: 0..<destination)
        remove(atOffsets: source)
        insert(contentsOf: moved, at: insertion)
    }
}
