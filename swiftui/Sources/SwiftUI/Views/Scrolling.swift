import Foundation

public struct ScrollView<Content: View>: View {
    let axes: Axis.Set, content: Content
    @Environment(\.scrollMargins) private var margins
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) { (self.axes, self.content) = (axes, content()) }
    public var body: some View {
        let content = content.environment(\.scrollMargins, EdgeInsets())
        ScrollContainer(axes: axes, content: axes == .horizontal ? AnyView(HStack { content }.padding(margins)) : AnyView(VStack { content }.padding(margins)))
    }
}
struct ScrollContainer<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let axes: Axis.Set, content: Content
    func makeNode(_ context: NodeContext) -> Node { ScrollNode<Content>(context) }
}
final class ScrollNode<Content: View>: EvaluatingNode {
    private var child: Node?
    var offset = CGPoint.zero
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        reevaluate()
    }
    override func reevaluate() {
        evaluate {}
        child = reconcile(child, (view as! ScrollContainer<Content>).content, env)
    }
    override func makeItems() -> [LayoutItem] {
        guard let content = child?.singleItem() else { return [] }
        return [ScrollItem(content, id: host.itemID(id, 0), env: env, axes: (view as! ScrollContainer<Content>).axes, offset: { [unowned self] in offset }, setOffset: { [unowned self] in
            guard offset != $0 else { return }
            offset = $0
            invalidate()
        })]
    }
}
final class ScrollItem: UnaryItem {
    let axes: Axis.Set, offset: () -> CGPoint, setOffset: (CGPoint) -> Void
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, axes: Axis.Set, offset: @escaping () -> CGPoint, setOffset: @escaping (CGPoint) -> Void) {
        (self.axes, self.offset, self.setOffset) = (axes, offset, setOffset)
        super.init(base, id: id, env: env)
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: axes.contains(.horizontal) ? nil : p.width, height: axes.contains(.vertical) ? nil : p.height) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let content = base.size(childProposal(p))
        return CGSize(width: axes.contains(.horizontal) ? p.width ?? content.width : content.width, height: axes.contains(.vertical) ? p.height ?? content.height : content.height)
    }
    override func explicitGuide(_ key: AlignmentKey, _ p: ProposedViewSize) -> CGFloat? { nil }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        // Content scrolls under the bars, with insets that keep its ends clear of them.
        let area = context.extended(rect, edges: axes == .horizontal ? .horizontal : .vertical)
        let content = base.size(childProposal(p))
        let limit = CGPoint(x: max(0, content.width - rect.width), y: max(0, content.height - rect.height))
        let current = offset(), position = CGPoint(x: min(max(current.x, 0), limit.x), y: min(max(current.y, 0), limit.y))
        var node = RenderNode(id: id, frame: area)
        node.clip = Path(node.bounds)
        node.contentShape = Path(node.bounds)
        let interaction = Interaction(), axes = axes, setOffset = setOffset
        interaction.onScroll = { delta in
            setOffset(CGPoint(x: axes.contains(.horizontal) ? min(max(position.x - delta.width, 0), limit.x) : 0,
                              y: axes.contains(.vertical) ? min(max(position.y - delta.height, 0), limit.y) : 0))
        }
        node.interaction = interaction
        node.accessibility = AccessibilityProperties(element: .containChildren, role: "scrollView")
        let start = CGPoint(x: isRightToLeft && axes.contains(.horizontal) ? rect.maxX - content.width + position.x : rect.minX - position.x, y: rect.minY - position.y)
        node.children = base.render(in: CGRect(origin: start - area.origin, size: content), childProposal(p), context.moved(by: area.origin))
        return [node]
    }
}
extension View {
    public func scrollIndicators(_ visibility: ScrollIndicatorVisibility) -> some View { self }
    public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?, for placement: ContentMarginPlacement = .automatic) -> some View {
        environment(\.scrollMargins, placement == .scrollIndicators ? EdgeInsets() : EdgeInsets(edges, length ?? 0))
    }
    /// Scrolling does not snap yet.
    public func scrollTargetLayout(isEnabled: Bool = true) -> some View { self }
    public func scrollTargetBehavior(_ behavior: ScrollTargetBehaviorKind) -> some View { self }
    public func scrollDisabled(_ disabled: Bool) -> some View { self }
}
public struct ScrollIndicatorVisibility: Equatable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), visible = Self(name: "visible"), hidden = Self(name: "hidden"), never = Self(name: "never") }

public enum ScrollTargetBehaviorKind: Sendable { case viewAligned, paging }
public enum ContentMarginPlacement: Sendable { case automatic, scrollContent, scrollIndicators }
private struct ScrollMarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets() } }
extension EnvironmentValues { var scrollMargins: EdgeInsets { get { self[ScrollMarginsKey.self] } set { self[ScrollMarginsKey.self] = newValue } } }

// MARK: - List

struct ListTraits { var insets: EdgeInsets?; var background: AnyView?; var hidesSeparator = false }
public enum ListStyleKind: Sendable { case automatic, plain, grouped, insetGrouped }
private struct ListStyleKey: EnvironmentKey { static var defaultValue: ListStyleKind { .automatic } }
private struct InListKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var listStyle: ListStyleKind { get { self[ListStyleKey.self] } set { self[ListStyleKey.self] = newValue } }
    var isInList: Bool { get { self[InListKey.self] } set { self[InListKey.self] = newValue } }
}
public enum Visibility: Hashable, CaseIterable, Sendable { case automatic, visible, hidden }
extension View {
    public func listStyle(_ style: ListStyleKind) -> some View { environment(\.listStyle, style) }
    public func listRowInsets(_ insets: EdgeInsets?) -> some View { trait { $0.list.insets = insets } }
    public func listRowBackground<V: View>(_ view: V?) -> some View { trait { $0.list.background = view.map { AnyView($0) } } }
    public func listRowSeparator(_ visibility: Visibility, edges: Edge.Set = .all) -> some View { trait { $0.list.hidesSeparator = visibility == .hidden } }
}

struct ListSectionLabel<Content: View>: View {
    let content: Content, isHeader: Bool
    @Environment(\.listStyle) private var style
    var body: some View {
        if style == .plain {
            content.font(.headline)
        } else {
            content.font(.footnote).foregroundStyle(Color.secondary).textCase(isHeader ? .uppercase : nil)
        }
    }
}
public struct List<SelectionValue: Hashable, Content: View>: View {
    let content: Content
    @Environment(\.listStyle) private var style
    public init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) { self.content = content() }
    private struct Group: Identifiable { let id: Int; var headers: [ChildView] = [], rows: [ChildView] = [], footers: [ChildView] = [] }
    private static func groups(_ children: [ChildView]) -> [Group] {
        var result: [Group] = []
        for child in children {
            let section = child.traits.section, id = section?.id ?? 0
            if result.last?.id != id { result.append(Group(id: id)) }
            switch section?.role ?? .row {
            case .header: result[result.count - 1].headers.append(child)
            case .row: result[result.count - 1].rows.append(child)
            case .footer: result[result.count - 1].footers.append(child)
            }
        }
        return result
    }
    public var body: some View {
        let isPlain = style == .plain, isInset = style != .plain && style != .grouped
        ScrollContainer(axes: .vertical, content: ChildrenReader(content.environment(\.isInList, true)) { children in
            let groups = Self.groups(children)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(groups) { group in
                    ForEach(group.headers) { $0.padding(EdgeInsets(top: isPlain ? 12 : 16, leading: isInset ? 20 : 16, bottom: isPlain ? 6 : 7, trailing: 16)) }
                    VStack(spacing: 0) {
                        ForEach(group.rows) { row in ListRow(row: row, isLast: row.id == group.rows.last?.id, isInset: isInset) }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: isInset ? 10 : 0))
                    ForEach(group.footers) { $0.padding(EdgeInsets(top: 8, leading: isInset ? 20 : 16, bottom: 8, trailing: 16)) }
                    if !isPlain, group.id != groups.last?.id { Color.clear.frame(height: 19) }
                }
            }
            .padding(EdgeInsets(top: isPlain ? 0 : 20, leading: isInset ? 16 : 0, bottom: isPlain ? 0 : 20, trailing: isInset ? 16 : 0))
        })
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(isPlain ? Color.systemBackground : Color.groupedBackground)
        .transformPreference(BarKey.self) { $0.isGrouped = !isPlain }
    }
}
private struct ListRow: View {
    let row: ChildView, isLast: Bool, isInset: Bool
    @Environment(\.defaultMinListRowHeight) private var minimumHeight
    var body: some View {
        let traits = row.traits
        let insets = traits.list.insets ?? EdgeInsets(top: 11, leading: isInset ? 20 : 16, bottom: 11, trailing: isInset ? 20 : 16)
        row.frame(maxWidth: .infinity, alignment: .leading)
            .padding(insets)
            .frame(minHeight: minimumHeight)
            .background { traits.list.background ?? AnyView(Color.groupedCell) }
            .overlay(alignment: .bottom) { if !isLast, !traits.list.hidesSeparator { Divider().padding(.leading, insets.leading) } }
            .modifyItems { RowItem($0, id: $1, env: $2, delete: traits.delete) }
    }
}
/// Makes the whole row respond when it holds a button, and carries swipe to delete.
private final class RowItem: UnaryItem {
    let delete: (@MainActor () -> Void)?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, delete: (@MainActor () -> Void)?) {
        self.delete = delete
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        node.contentShape = Path(node.bounds)
        func rowAction(_ nodes: [RenderNode]) -> Interaction? {
            for node in nodes {
                if let interaction = node.interaction, interaction.fillsRow { return interaction }
                if let found = rowAction(node.children) { return found }
            }
            return nil
        }
        let interaction = Interaction(), action = rowAction(node.children)
        interaction.isEnabled = action?.isEnabled ?? true
        interaction.onTap = action?.onTap
        interaction.onDelete = delete
        node.interaction = interaction
        return [node]
    }
}
extension List where SelectionValue == Never {
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, Data.Element.ID, Row>, Data.Element: Identifiable { content = ForEach(data, content: rowContent) }
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, ID, Row> { content = ForEach(data, id: id, content: rowContent) }
}
public struct Form<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View { List { content } }
}
