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
// The same initializers for charts, maps, tables and rotors are @_disfavoredOverload. Otherwise the compiler checks the body of
// every ForEach once more with each of their builders, and gives up on bodies with some arithmetic in them.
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
extension DynamicViewContent {
    /// Works on a `ForEach`, which is what stands behind such content.
    nonisolated public func onMove(perform action: ((IndexSet, Int) -> Void)?) -> some DynamicViewContent { editing { $0.onMove(perform: action) } }
    nonisolated public func onDelete(perform action: ((IndexSet) -> Void)?) -> some DynamicViewContent { editing { $0.onDelete(perform: action) } }
    nonisolated private func editing(_ change: (any EditableRows) -> any EditableRows) -> Self { (self as? any EditableRows).flatMap { change($0) as? Self } ?? self }
}
private protocol EditableRows {
    func onMove(perform action: ((IndexSet, Int) -> Void)?) -> Self
    func onDelete(perform action: ((IndexSet) -> Void)?) -> Self
}
extension ForEach: EditableRows where Content: View {}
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
    override var runsAppCode: Bool { true }
    private var nodes: [(id: AnyHashable, node: Node)] = []
    override var children: [Node] { nodes.map(\.node) }
    private struct Repeated: Hashable { let id: AnyHashable, count: Int }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        let type = ForEach<Data, ID, Content>.self, isDeferred = look(view, as: type) { $0.pointee.data is any DeferredElements }
        let isSame = !needsEvaluation && !isDeferred && (host.passesSameViews || !host.passesNewAppViews && self.view.map { viewsMatch($0, view, as: type) } == true)
        super.update(view, env)
        guard isSame, nodes.isEmpty || nodes[0].node is Row == env.appearsWhenDrawn else { return reevaluate() }
        if env.appearsWhenDrawn {
            for entry in nodes { (entry.node as! Row).update(view, env.choosing(entry.id)) }
            if !defersRows { for entry in nodes { (entry.node as! Row).build() } }
        } else {
            for entry in nodes { _ = reconcile(entry.node, entry.node.view!, env.choosing(entry.id)) }
        }
    }
    override func reevaluate() {
        let view = view as! ForEach<Data, ID, Content>
        if let deferred = view.data as? any DeferredElements {
            nodes = [(0, reconcile(nodes.first?.node, evaluate { deferred.rows { AnyView(view.content($0 as! Data.Element)) } }, env))]
            return
        }
        if env.appearsWhenDrawn { return updateRows(view) }
        let contents: [(AnyHashable, any View)] = apart { evaluate { view.data.map { (AnyHashable(view.id($0)), view.content($0)) } } }
        let before = nodes
        var known = Dictionary(nodes.map { ($0.id, $0.node) }, uniquingKeysWith: { a, _ in a })
        var seen: [AnyHashable: Int] = [:]
        nodes = contents.map { id, content in
            // Repeated ids are a mistake in the app, but must not lose rows.
            let count = seen[id, default: 0]
            seen[id] = count + 1
            let key = count == 0 ? id : AnyHashable(Repeated(id: id, count: count))
            return (key, reconcile(known.removeValue(forKey: key), content, env.choosing(id)))
        }
        for node in known.values { node.unmount() }
        if !before.elementsEqual(nodes, by: { $0.node === $1.node }) { host.orderChanged() }
    }
    private typealias Row = RowNode<Data.Element, Content>
    /// How many rows are built at once, needed or not.
    private static var fewRows: Int { 20 }
    /// Set when a row turns out to be several views, or none, or a section. Such rows can't be placed without building them.
    private var hasIrregularRows = false
    private var defersRows = false
    private func updateRows(_ view: ForEach<Data, ID, Content>) {
        let elements = evaluate { view.data.map { (AnyHashable(view.id($0)), $0) } }
        let before = nodes
        var known = Dictionary(nodes.map { ($0.id, $0.node) }, uniquingKeysWith: { a, _ in a })
        var seen: [AnyHashable: Int] = [:]
        nodes = elements.map { id, element in
            let count = seen[id, default: 0]
            seen[id] = count + 1
            let key = count == 0 ? id : AnyHashable(Repeated(id: id, count: count))
            let row = known.removeValue(forKey: key) as? Row ?? Row(NodeContext(host: host, parent: self), element, view.content)
            row.update(element, view.content, view, env.choosing(id))
            return (key, row)
        }
        for node in known.values { node.unmount() }
        if !before.elementsEqual(nodes, by: { $0.node === $1.node }) { host.orderChanged() }
        defersRows = !hasIrregularRows && nodes.count > Self.fewRows
        if defersRows, !Self.isRegular(nodes[0].node.items) { (hasIrregularRows, defersRows) = (true, false) }
        if !defersRows { for entry in nodes { (entry.node as! Row).build() } }
    }
    private static func isRegular(_ items: [LayoutItem]) -> Bool { items.count == 1 && items[0].section == nil }
    private func deferred(_ row: Node, _ key: AnyHashable, _ finish: @escaping (LayoutItem, Int) -> LayoutItem) -> DeferredItem {
        let item = DeferredItem(id: row.id) { [weak self] in
            let items = row.items
            if Self.isRegular(items) { return finish(items[0], 0) }
            // Shows for this one layout only.
            self?.hasIrregularRows = true
            self?.invalidate()
            return items.first ?? LayoutItem(id: row.id)
        }
        item.key = key
        return item
    }
    override func makeItems() -> [LayoutItem] {
        let view = view as! ForEach<Data, ID, Content>
        if view.data is any DeferredElements { return nodes.flatMap(\.node.items) }
        var items: [LayoutItem] = []
        let rows = Data.Element.self == ChildView.self ? Array(view.data) as? [ChildView] : nil, env = env, id = id
        // Where SwiftUI goes through an app's views itself, the ids are its own numbers. An app's row can have the same number as id.
        let isInner = Data.Element.self == ChildView.self || Data.Element.self == EnumeratedSequence<[ChildView]>.Element.self
        for (index, entry) in nodes.enumerated() {
            func finish(_ item: LayoutItem, _ number: Int) -> LayoutItem {
                var base = item
                if number == 0, !isInner, let places = env.scrollPlaces { base = ScrollPlaceItem(item, id: item.id, env: env, places: places, key: entry.id) }
                return TraitItem(base, id: base.id, env: env) { traits in
                    if traits.tag == nil { traits.tag = entry.id }
                    if let delete = view.delete { traits.delete = { delete(IndexSet(integer: index)) } }
                    if traits.isDeleteDisabled { traits.delete = nil }
                    traits.rowDrop = Self.rowDrop(id, index, view, canMove: !traits.isMoveDisabled) ?? traits.rowDrop
                }
            }
            if defersRows {
                // A list puts a row of its own around each of the app's rows, which is known by the app's id.
                let key = rows.map { ($0[index].item as? DeferredItem)?.key ?? entry.id } ?? entry.id
                items.append(deferred(entry.node, key, finish))
            } else {
                for (number, item) in entry.node.items.enumerated() { items += [item].wrapped { finish($0, number) } }
            }
        }
        return items
    }
    private static func rowDrop(_ id: Int, _ index: Int, _ view: ForEach<Data, ID, Content>, canMove: Bool) -> RowDrop? {
        guard view.move != nil || view.insert != nil else { return nil }
        var drop = RowDrop(source: id, index: index)
        drop.insert = view.insert
        if canMove, let move = view.move { drop.move = { move($0, $1) } }
        return drop
    }
}

// MARK: - Sections

public struct Section<Parent, Content, Footer> {
    let header: Parent, content: Content, footer: Footer
    /// Whether a section that folds shows its rows.
    var isExpanded: Binding<Bool>?
    /// Its value, since a binding stays the same when its value changes.
    var isOpen = true
}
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
extension Section where Parent: View, Content: View, Footer == EmptyView {
    public init(isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content, @ViewBuilder header: () -> Parent) { self.init(header: header(), content: content(), footer: EmptyView(), isExpanded: isExpanded, isOpen: isExpanded.wrappedValue) }
}
extension Section where Parent == Text, Content: View, Footer == EmptyView {
    public init(_ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isExpanded: Binding<Bool>, @ViewBuilder content: () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(header: Text(title), content: content(), footer: EmptyView()) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(header: Text(title), content: content(), footer: EmptyView()) }
}
extension Section: PrimitiveView where Parent: View, Content: View, Footer: View {
    func makeNode(_ context: NodeContext) -> Node { SectionNode<Parent, Content, Footer>(context) }
}
private struct FoldingKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var foldsSections: Bool { get { self[FoldingKey.self] } set { self[FoldingKey.self] = newValue } } }
/// Folds a section of a sidebar. In other lists only the app does that.
private struct FoldingHeader<Header: View>: View {
    let header: Header
    @Binding var isExpanded: Bool
    var body: some View {
        Button { withAnimation { isExpanded.toggle() } } label: {
            HStack { header; Spacer(); Image(systemName: "chevron.forward").rotationEffect(.degrees(isExpanded ? 90 : 0)).foregroundStyle(.tint).imageScale(.small).accessibilityHidden(true) }.contentShape(Rectangle())
        }
        .buttonStyle(.plainRow).accessibilityValue(Text(isExpanded ? "Expanded" : "Collapsed"))
    }
}
final class SectionNode<Parent: View, Content: View, Footer: View>: Node {
    private var header: Node?, content: Node?, footer: Node?
    override var children: [Node] { [header, content, footer].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        func label(_ content: some View, isHeader: Bool) -> AnyView {
            env.isInList ? AnyView(ListSectionLabel(content: content, isHeader: isHeader)) : env.isInMenu && isHeader ? AnyView(content.font(.system(size: 12)).foregroundStyle(Color.secondary)) : AnyView(content)
        }
        let folds = env.foldsSections
        let views: (AnyView, (any View)?, AnyView) = apart {
            let view = view as! Section<Parent, Content, Footer>
            let header = view.isExpanded.map { folds ? label(FoldingHeader(header: view.header, isExpanded: $0), isHeader: true) : label(view.header, isHeader: true) } ?? label(view.header, isHeader: true)
            return (header, view.isOpen ? view.content : nil, label(view.footer, isHeader: false))
        }
        header = reconcile(header, views.0, env)
        if let inside = views.1 { content = reconcile(content, inside, env) } else { content?.unmount(); content = nil }
        footer = reconcile(footer, views.2, env)
    }
    override func makeItems() -> [LayoutItem] {
        func mark(_ node: Node?, _ role: SectionTrait.Role) -> [LayoutItem] {
            let section = SectionTrait(id: id, role: role)
            return (node?.items ?? []).wrapped { [env] base in TraitItem(base, id: base.id, env: env) { $0.section = section } }.map { ($0 as? DeferredItem)?.knownSection = section; return $0 }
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
    /// What read it, which knows where it comes from.
    var reader: NodeLink?
    nonisolated var id: Int { item.id }
    /// Builds the view.
    var traits: ItemTraits { item.traits }
    /// Does not build the view.
    var section: SectionTrait? { item.section }
    func makeNode(_ context: NodeContext) -> Node { ChildNode(context) }
}
/// Shows a view that belongs elsewhere in the tree. What is around it here hears of the preferences that the view sets, although
/// only its real place counts for what is around the whole container.
final class ChildNode: Node {
    private var reader: (any ReadsChildren)? { (view as? ChildView)?.reader?.node as? any ReadsChildren }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        let old = reader
        super.update(view, env)
        if let reader { if old !== reader { old?.shown[id] = nil; reader.shown[id] = link }; notePreferences(reader.preferencesInContent) }
    }
    override func willUnmount() { super.willUnmount(); reader?.shown[id] = nil }
    override func makeItems() -> [LayoutItem] { (view as? ChildView).map { [$0.item] } ?? [] }
    /// The containers that are looked into from outside, where the real place has been counted.
    static var isSeenFromOutside = false
    private var source: Node? { Self.isSeenFromOutside ? nil : (view as? ChildView).flatMap { reader?.source(of: $0.item) } }
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? { source?.preference(key) }
    override func preferenceRevisions<K: PreferenceKey>(_ key: K.Type) -> [Int] { source?.preferenceRevisions(key) ?? [] }
}
@MainActor protocol ReadsChildren: AnyObject {
    /// The nodes that show what it read, by id.
    var shown: [Int: NodeLink] { get set }
    var preferencesInContent: UInt64 { get }
    func source(of item: LayoutItem) -> Node?
}
final class ChildrenReaderNode<Content: View, Result: View>: EvaluatingNode, ReadsChildren {
    private var content: Node?, result: Node?
    var shown: [Int: NodeLink] = [:]
    /// What the result was made from.
    private var used: [LayoutItem]?
    override var children: [Node] { [content, result].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        content = reconcile(content, apart { look(view, as: ChildrenReader<Content, Result>.self) { $0.pointee.content as any View } }, env)
        reevaluate()
    }
    override func reevaluate() {
        let items = content?.items ?? [], children = items.map { ChildView(item: $0, reader: link) }
        used = items
        let view: any View = apart { evaluate { (self.view as! ChildrenReader<Content, Result>).build(children) } }
        result = reconcile(result, view, env)
    }
    override func makeItems() -> [LayoutItem] {
        // The children may have changed on their own since the last update. Something in the result may have, too, but making all of it
        // anew for that could go on forever: a tab's popover reports itself again whenever the bar with its button is made.
        if used?.elementsEqual(content?.items ?? [], by: ===) != true { reevaluate() }
        return result?.items ?? []
    }

    override var itemSources: [Node] { result.map { [$0] } ?? [] }
    var preferencesInContent: UInt64 { content?.preferencesBelow ?? 0 }
    override func noted(_ bits: UInt64, below child: Node) {
        if child === content { for link in Array(shown.values) { link.node?.notePreferences(bits) } }
    }
    /// The outermost node that is only this item.
    func source(of item: LayoutItem) -> Node? {
        guard var node = content, var index = node.items.firstIndex(where: { $0.id == item.id }) else { return nil }
        while node.items.count > 1 {
            let parts = node.itemSources
            guard parts.reduce(0, { $0 + $1.items.count }) == node.items.count else { return nil }
            guard let part = parts.first(where: { if index < $0.items.count { return true }; index -= $0.items.count; return false }) else { return nil }
            node = part
        }
        return node
    }
    private func fromOutside<T>(_ work: () -> T) -> T {
        let was = ChildNode.isSeenFromOutside
        ChildNode.isSeenFromOutside = true
        defer { ChildNode.isSeenFromOutside = was }
        return work()
    }
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        let bit = preferenceBit(key)
        let inside = content.flatMap { counts($0, bit) ? $0.preference(key) : nil }, around = result.flatMap { result in counts(result, bit) ? fromOutside { result.preference(key) } : nil }
        guard var value = inside, let around else { return inside ?? around }
        K.reduce(value: &value) { around }
        return value
    }
    override func preferenceRevisions<K: PreferenceKey>(_ key: K.Type) -> [Int] {
        let bit = preferenceBit(key)
        return (content.map { counts($0, bit) ? $0.preferenceRevisions(key) : [] } ?? []) + (result.map { result in counts(result, bit) ? fromOutside { result.preferenceRevisions(key) } : [] } ?? [])
    }
}
/// Keeps a view and its state alive without drawing it.
final class CulledItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] { [] }
}
extension View {
    func screen(isCovered: Bool, by parts: [TransitionPart], resetsAnimation: Bool = true, swipe: (SwipeBack, SwipeBack.Role)? = nil) -> some View { ShownScreens(content: Single(content: self)) { isCovered ? nil : 0 }.modifyItems { ScreenItem($0, id: $1, env: $2, covered: isCovered ? parts : nil, resetsAnimation: resetsAnimation, swipe: swipe) } }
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
