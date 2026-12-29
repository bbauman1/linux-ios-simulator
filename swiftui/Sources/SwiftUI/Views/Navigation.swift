import Foundation

public struct NavigationPath: Equatable {
    var values: [AnyHashable] = []
    public init() {}
    public init<S: Sequence>(_ elements: S) where S.Element: Hashable { values = elements.map { AnyHashable($0) } }
    public var count: Int { values.count }
    public var isEmpty: Bool { values.isEmpty }
    public mutating func append<V: Hashable>(_ value: V) { values.append(AnyHashable(value)) }
    public mutating func removeLast(_ count: Int = 1) { values.removeLast(count) }
}

/// One pushed screen: a value to look up in the registered destinations, or a view.
struct NavigationEntry: Identifiable {
    enum Target { case value(AnyHashable), view(AnyView) }
    let id: Int
    let target: Target
}
struct Navigator {
    let push: @MainActor (NavigationEntry.Target) -> Void
}
private struct NavigatorKey: EnvironmentKey { static var defaultValue: Navigator? { nil } }
extension EnvironmentValues { var navigator: Navigator? { get { self[NavigatorKey.self] } set { self[NavigatorKey.self] = newValue } } }

/// Builds the screen for a pushed value. The revision changes when the declaring view ran again.
struct NavigationDestination { let revision: Int, make: (AnyHashable) -> AnyView }
struct DestinationKey: PreferenceKey {
    static var defaultValue: [ObjectIdentifier: NavigationDestination] { [:] }
    static func reduce(value: inout [ObjectIdentifier: NavigationDestination], nextValue: () -> [ObjectIdentifier: NavigationDestination]) { value.merge(nextValue()) { a, _ in a } }
}
public enum NavigationBarItemTitleDisplayMode: Hashable, Sendable { case automatic, inline, large }
public struct NavigationBarItem { public typealias TitleDisplayMode = NavigationBarItemTitleDisplayMode }
struct BarContent {
    var title: Text?
    var mode = NavigationBarItemTitleDisplayMode.automatic
    var items: [ToolbarEntry] = []
    var isHidden = false
    var search: SearchContent?
    /// The content is a grouped list, whose background continues under the bar.
    var isGrouped = false
}
struct BarKey: PreferenceKey {
    static var defaultValue: BarContent { BarContent() }
    static func reduce(value: inout BarContent, nextValue: () -> BarContent) {
        let next = nextValue()
        value.title = value.title ?? next.title
        if value.mode == .automatic { value.mode = next.mode }
        value.items += next.items
        value.isHidden = value.isHidden || next.isHidden
        value.search = value.search ?? next.search
        value.isGrouped = value.isGrouped || next.isGrouped
    }
}
extension View {
    public func navigationTitle(_ title: Text) -> some View { transformPreference(BarKey.self) { $0.title = title } }
    public func navigationTitle(_ title: LocalizedStringKey) -> some View { navigationTitle(Text(title)) }
    @_disfavoredOverload public func navigationTitle<S: StringProtocol>(_ title: S) -> some View { navigationTitle(Text(title)) }
    public func navigationBarTitleDisplayMode(_ mode: NavigationBarItem.TitleDisplayMode) -> some View { transformPreference(BarKey.self) { $0.mode = mode } }
    public func navigationBarHidden(_ hidden: Bool) -> some View { transformPreference(BarKey.self) { $0.isHidden = hidden } }
    public func navigationDestination<D: Hashable, C: View>(for data: D.Type, @ViewBuilder destination: @escaping (D) -> C) -> some View {
        PreferenceView<Self, DestinationKey>(content: self) { value, revision in
            var value = value ?? [:]
            value[ObjectIdentifier(D.self)] = NavigationDestination(revision: revision) { AnyView(destination($0.base as! D)) }
            return value
        }
    }
    public func toolbar<C: ToolbarContent>(@ToolbarContentBuilder content: () -> C) -> some View {
        let entries = content().entries
        return transformPreference(BarKey.self) { $0.items += entries }
    }
    public func toolbar<C: View>(@ViewBuilder content: () -> C) -> some View {
        let entry = ToolbarEntry(placement: .automatic, content: AnyView(content()))
        return transformPreference(BarKey.self) { $0.items.append(entry) }
    }
}

// MARK: - Toolbar

public struct ToolbarItemPlacement: Equatable, Sendable {
    enum Side { case leading, trailing, center, bottom }
    let side: Side
    public static let automatic = Self(side: .trailing), primaryAction = Self(side: .trailing), confirmationAction = Self(side: .trailing), topBarTrailing = Self(side: .trailing), navigationBarTrailing = Self(side: .trailing)
    public static let cancellationAction = Self(side: .leading), topBarLeading = Self(side: .leading), navigationBarLeading = Self(side: .leading), navigation = Self(side: .leading)
    public static let principal = Self(side: .center), bottomBar = Self(side: .bottom)
}
struct ToolbarEntry { let placement: ToolbarItemPlacement, content: AnyView }
@MainActor @preconcurrency public protocol ToolbarContent { var _entries: _ToolbarEntries { get } }
public struct _ToolbarEntries { let list: [ToolbarEntry] }
extension ToolbarContent { var entries: [ToolbarEntry] { _entries.list } }
public struct ToolbarItem<Content: View>: ToolbarContent {
    let placement: ToolbarItemPlacement, content: Content
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (self.placement, self.content) = (placement, content()) }
    public var _entries: _ToolbarEntries { .init(list: [ToolbarEntry(placement: placement, content: AnyView(content))]) }
}
public struct ToolbarItemGroup<Content: View>: ToolbarContent {
    let placement: ToolbarItemPlacement, content: Content
    public init(placement: ToolbarItemPlacement = .automatic, @ViewBuilder content: () -> Content) { (self.placement, self.content) = (placement, content()) }
    public var _entries: _ToolbarEntries { .init(list: [ToolbarEntry(placement: placement, content: AnyView(content))]) }
}
public struct _ToolbarList: ToolbarContent { public let _entries: _ToolbarEntries }
@MainActor @resultBuilder public struct ToolbarContentBuilder {
    public static func buildExpression<C: ToolbarContent>(_ content: C) -> _ToolbarList { .init(_entries: content._entries) }
    public static func buildBlock(_ parts: _ToolbarList...) -> _ToolbarList { join(parts) }
    public static func buildOptional(_ part: _ToolbarList?) -> _ToolbarList { part ?? join([]) }
    public static func buildEither(first: _ToolbarList) -> _ToolbarList { first }
    public static func buildEither(second: _ToolbarList) -> _ToolbarList { second }
    private static func join(_ parts: [_ToolbarList]) -> _ToolbarList { .init(_entries: .init(list: parts.flatMap(\._entries.list))) }
}

// MARK: - Stack

public struct NavigationStack<Data, Root: View>: View {
    let root: Root
    let path: Binding<[AnyHashable]>?
    @State private var entries: [NavigationEntry] = []
    @State private var nextID = 1
    @State private var store = NavigationStore()

    public init(@ViewBuilder root: () -> Root) where Data == NavigationPath { (self.root, path) = (root(), nil) }
    public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath {
        (self.root, self.path) = (root(), path.derived("values", get: { $0.values }, set: { $0.values = $1 }))
    }
    public init(path: Binding<Data>, @ViewBuilder root: () -> Root) where Data: MutableCollection & RandomAccessCollection & RangeReplaceableCollection, Data.Element: Hashable {
        (self.root, self.path) = (root(), path.derived("values", get: { $0.map { AnyHashable($0) } }, set: { $0 = Data($1.compactMap { $0.base as? Data.Element }) }))
    }

    /// Screens above the root. With a path binding, its values come first, then pushed views.
    private var screens: [NavigationEntry] {
        guard let path else { return entries }
        return path.wrappedValue.enumerated().map { NavigationEntry(id: -$0 - 1, target: .value($1)) } + entries
    }
    private func push(_ target: NavigationEntry.Target) {
        withAnimation {
            if case .value(let value) = target, let path { path.wrappedValue.append(value); return }
            entries.append(NavigationEntry(id: nextID, target: target))
            nextID += 1
        }
    }
    private func pop() {
        withAnimation {
            if !entries.isEmpty { entries.removeLast() } else if let path, !path.wrappedValue.isEmpty { path.wrappedValue.removeLast() }
        }
    }
    private func content(_ entry: NavigationEntry) -> AnyView {
        switch entry.target {
        case .view(let view): return view
        case .value(let value): return AnyView(DestinationView(value: value, destination: store.destination(for: type(of: value.base))))
        }
    }
    public var body: some View {
        let screens = screens
        ZStack {
            screen(root, id: 0, previous: nil).culled(!screens.isEmpty)
            ForEach(Array(screens.enumerated()), id: \.element.id) { index, entry in
                screen(content(entry), id: entry.id, previous: index == 0 ? 0 : screens[index - 1].id).culled(index != screens.count - 1)
            }
        }
        .environment(\.navigator, Navigator(push: push))
        .observePreference(DestinationKey.self) { [store] in store.update($0) }
    }
    private func screen(_ content: some View, id: Int, previous: Int?) -> some View {
        let bar = store.bar(for: id)
        return VStack(spacing: 0) {
            NavigationBarHost(bar: bar, previous: previous.map(store.bar(for:)), back: pop)
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
                .observePreference(BarKey.self) { bar.set($0, transaction: .current) }
        }
        .background(Color.systemBackground)
        .transformEnvironment(\.dismiss) { if previous != nil { $0 = DismissAction(action: pop) } }
        .environment(\.isPresented, previous != nil)
    }
}
/// What the screens of a stack report. Each part is stored separately and read by its own small
/// view, so that a report never re-runs the screen it came from.
@MainActor final class NavigationStore {
    private var bars: [Int: StateLocation<BarContent>] = [:]
    private var destinations: [ObjectIdentifier: StateLocation<NavigationDestination?>] = [:]
    nonisolated init() {}
    func bar(for screen: Int) -> StateLocation<BarContent> {
        if let known = bars[screen] { return known }
        let new = StateLocation(BarContent())
        bars[screen] = new
        return new
    }
    func destination(for type: Any.Type) -> StateLocation<NavigationDestination?> {
        if let known = destinations[ObjectIdentifier(type)] { return known }
        let new = StateLocation<NavigationDestination?>(nil)
        destinations[ObjectIdentifier(type)] = new
        return new
    }
    func update(_ reported: [ObjectIdentifier: NavigationDestination]) {
        for (type, destination) in reported {
            let location = destinations[type] ?? StateLocation(nil)
            destinations[type] = location
            if location.current?.revision != destination.revision { location.set(destination, transaction: .current) }
        }
    }
}
private struct DestinationView: View {
    let value: AnyHashable, destination: StateLocation<NavigationDestination?>
    var body: some View { destination.get()?.make(value) ?? AnyView(Image(systemName: "exclamationmark.triangle.fill")) }
}
private struct NavigationBarHost: View {
    let bar: StateLocation<BarContent>, previous: StateLocation<BarContent>?, back: @MainActor () -> Void
    var body: some View {
        let content = bar.get()
        if !content.isHidden { NavigationBar(bar: content, isRoot: previous == nil, backTitle: previous?.get().title, back: back).background(content.isGrouped ? Color.groupedBackground : Color.systemBackground) }
    }
}
public typealias NavigationView = NavigationStack

extension View {
    /// Reports a preference on each update of this view, for values that cannot be compared.
    func observePreference<K: PreferenceKey>(_ key: K.Type, _ action: @escaping @MainActor (K.Value) -> Void) -> some View { PreferenceReporter<Self, K>(content: self, action: action) }
}
struct PreferenceReporter<Content: View, K: PreferenceKey>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, action: @MainActor (K.Value) -> Void
    func makeNode(_ context: NodeContext) -> Node { PreferenceReporterNode<Content, K>(context) }
}
/// Reports when a view that sets the preference ran again, came or went. Merely laying the
/// content out again, or updating it with the same values, is not a change.
final class PreferenceReporterNode<Content: View, K: PreferenceKey>: Node {
    private var child: Node?
    private var checked: [LayoutItem]?
    private var reported: [Int]?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, (view as! PreferenceReporter<Content, K>).content, env)
        host.observePreferences(self) { [unowned self] in
            // Items are rebuilt whenever something below changed, so equal ones settle it cheaply.
            let new = child?.items ?? []
            if let checked, checked.elementsEqual(new, by: ===) { return }
            checked = new
            let revisions = child?.preferenceRevisions(K.self) ?? []
            guard revisions != reported else { return }
            reported = revisions
            (self.view as! PreferenceReporter<Content, K>).action(child?.preference(K.self) ?? K.defaultValue)
        }
    }
    override func willUnmount() { host.stopObservingPreferences(self) }
}

struct NavigationBar: View {
    let bar: BarContent, isRoot: Bool, backTitle: Text?, back: @MainActor () -> Void
    private func items(_ side: ToolbarItemPlacement.Side) -> [(offset: Int, element: ToolbarEntry)] { Array(bar.items.filter { $0.placement.side == side }.enumerated()) }
    var body: some View {
        let isLarge = bar.title != nil && (bar.mode == .large || (bar.mode == .automatic && isRoot))
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 16) {
                if !isRoot {
                    Button(action: back) { HStack(spacing: 6) { Image(systemName: "chevron.backward").fontWeight(.semibold).accessibilityHidden(true); backTitle ?? Text("Back") } }
                }
                ForEach(items(.leading), id: \.offset) { $0.element.content }
                Spacer(minLength: 0)
                ForEach(items(.trailing), id: \.offset) { $0.element.content }
            }
            .environment(\.labelStyle, .iconOnly)
            .padding(.horizontal, 16)
            .frame(height: 44)
            .overlay {
                if let entry = items(.center).first { entry.element.content } else if let title = bar.title, !isLarge { title.font(.headline).lineLimit(1).accessibilityAddTraits(.isHeader) }
            }
            if isLarge, let title = bar.title {
                title.font(.largeTitle.bold()).lineLimit(1).accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 16).frame(minHeight: 52)
            }
            if let search = bar.search { SearchField(search: search).padding(EdgeInsets(top: 1, leading: 16, bottom: 15, trailing: 16)) }
        }
    }
}

public struct NavigationLink<Label: View, Destination: View>: View {
    let label: Label, target: NavigationEntry.Target?
    @Environment(\.navigator) private var navigator
    @Environment(\.isInList) private var isInList
    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), .view(AnyView(destination()))) }
    public init(destination: Destination, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), .view(AnyView(destination))) }
    public var body: some View {
        let button = Button { if let target { navigator?.push(target) } } label: {
            if isInList {
                HStack {
                    label
                    Spacer()
                    Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.tertiary).accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            } else { label }
        }
        .disabled(target == nil || navigator == nil)
        if isInList { button.buttonStyle(.plain) } else { button }
    }
}
extension NavigationLink where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(title) } }
    public init(_ title: LocalizedStringKey, destination: Destination) { self.init(destination: destination) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder destination: () -> Destination) { self.init(destination: destination) { Text(title) } }
}
extension NavigationLink where Destination == Never {
    public init<P: Hashable>(value: P?, @ViewBuilder label: () -> Label) { (self.label, target) = (label(), value.map { .value(AnyHashable($0)) }) }
}
extension NavigationLink where Label == Text, Destination == Never {
    public init<P: Hashable>(_ title: LocalizedStringKey, value: P?) { self.init(value: value) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol, P: Hashable>(_ title: S, value: P?) { self.init(value: value) { Text(title) } }
}

// MARK: - Presentations

struct Presentation: Identifiable {
    enum Kind { case sheet, cover, alert, dialog }
    let id: Int, kind: Kind, content: AnyView
    let dismiss: @MainActor () -> Void
}
struct PresentationKey: PreferenceKey {
    static var defaultValue: [Presentation] { [] }
    static func reduce(value: inout [Presentation], nextValue: () -> [Presentation]) { value += nextValue() }
}
/// Shows what the content presents, above it and with the presenter's environment.
struct PresentationRoot<Content: View>: View {
    let content: Content
    @State private var presented: [Presentation] = []
    var body: some View {
        ZStack {
            // A cover takes the whole window, so what is under it stays alive without drawing.
            Single(content: content).observePreference(PresentationKey.self) { presented = $0 }.culled(presented.contains { $0.kind == .cover })
            ForEach(presented) { PresentationView(item: $0) }
        }
    }
}
private struct PresentationView: View {
    let item: Presentation
    var body: some View {
        switch item.kind {
        case .cover: item.content.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.systemBackground)
        case .sheet:
            ZStack {
                Color.black.opacity(0.2).ignoresSafeArea().onTapGesture(perform: item.dismiss)
                item.content.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.systemBackground)
                    .clipShape(SheetShape()).padding(.top, 10)
            }
        case .alert, .dialog:
            ZStack(alignment: item.kind == .alert ? .center : .bottom) {
                Color.black.opacity(0.2).ignoresSafeArea()
                item.content.padding(item.kind == .alert ? 0 : 8)
            }
        }
    }
}
/// Rounded at the top, and open at the bottom so that the sheet covers the home indicator area.
private struct SheetShape: Shape {
    func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(topLeadingRadius: 10, topTrailingRadius: 10).path(in: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + 200))
    }
}
/// Adds a presentation while `isPresented`.
private struct PresentationSource<Content: View, Presented: View>: View {
    let content: Content, isPresented: Bool, kind: Presentation.Kind
    let dismiss: @MainActor () -> Void
    let presented: () -> Presented
    @Environment(\.self) private var environment
    @State private var id = PresentationSource.makeID()
    private static func makeID() -> Int { Int.random(in: 1...Int.max) }
    var body: some View {
        let environment = environment, dismiss = dismiss
        content.transformPreference(PresentationKey.self) { list in
            guard isPresented else { return }
            let view = PresentationRoot(content: presented())
                .transformEnvironment(\.self) {
                    $0 = environment
                    $0.dismiss = DismissAction(action: dismiss)
                    $0.isPresented = true
                    $0.navigator = nil
                    $0.isInList = false
                }
            list.append(Presentation(id: id, kind: kind, content: AnyView(view), dismiss: dismiss))
        }
    }
}
struct AlertBody<Message: View, Actions: View>: View {
    let title: Text, message: Message, actions: Actions, isDialog: Bool
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) { title.font(.headline); message.font(.footnote) }.multilineTextAlignment(.center).padding(16)
            ChildrenReader(actions) { children in
                VStack(spacing: 0) {
                    if children.isEmpty { Divider(); Button("OK") { dismiss() }.frame(maxWidth: .infinity, minHeight: 44) }
                    ForEach(children) { child in
                        Divider()
                        // Every choice also closes the alert.
                        child.frame(maxWidth: .infinity, minHeight: 44).modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: dismiss) }
                    }
                }
            }
        }
        .frame(maxWidth: isDialog ? .infinity : 270)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.groupedCell, in: RoundedRectangle(cornerRadius: 14))
    }
}
private final class AlertActionItem: UnaryItem {
    let dismiss: DismissAction
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, dismiss: DismissAction) { self.dismiss = dismiss; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        node.contentShape = Path(node.bounds)
        func wrap(_ nodes: [RenderNode]) -> Interaction? {
            for node in nodes { if let found = node.interaction ?? wrap(node.children) { return found } }
            return nil
        }
        if let action = wrap(node.children), let tap = action.onTap, action.isEnabled {
            action.onTap = { [dismiss] in dismiss(); tap() }
            node.interaction = action
        }
        return [node]
    }
}
extension View {
    private func present<V: View>(_ isPresented: Bool, _ kind: Presentation.Kind, dismiss: @escaping @MainActor () -> Void, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> AnyView {
        AnyView(PresentationSource(content: self, isPresented: isPresented, kind: kind, dismiss: dismiss, presented: content)
            .onChange(of: isPresented) { _, new in if !new { onDismiss?() } })
    }
    public func sheet<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .sheet, dismiss: { isPresented.wrappedValue = false }, onDismiss: onDismiss, content: content) })
    }
    public func fullScreenCover<V: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .cover, dismiss: { isPresented.wrappedValue = false }, onDismiss: onDismiss, content: content) })
    }
    public func sheet<Item: Identifiable, V: View>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> V) -> some View {
        modifier(ItemPresentation(item: item) { view, value in
            view.present(value != nil, .sheet, dismiss: { item.wrappedValue = nil }, onDismiss: onDismiss) { if let value { content(value).id(value.id) } }
        })
    }
    public func alert<A: View, M: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: @escaping () -> A, @ViewBuilder message: @escaping () -> M) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .alert, dismiss: { isPresented.wrappedValue = false }) { AlertBody(title: Text(title), message: message(), actions: actions(), isDialog: false) } })
    }
    public func alert<A: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, @ViewBuilder actions: @escaping () -> A) -> some View { alert(title, isPresented: isPresented, actions: actions) { EmptyView() } }
    public func confirmationDialog<A: View>(_ title: LocalizedStringKey, isPresented: Binding<Bool>, titleVisibility: Visibility = .automatic, @ViewBuilder actions: @escaping () -> A) -> some View {
        modifier(BoolPresentation(isPresented: isPresented) { $0.present($1, .dialog, dismiss: { isPresented.wrappedValue = false }) { AlertBody(title: Text(title), message: EmptyView(), actions: actions(), isDialog: true) } })
    }
}
/// These read the binding in a body, so that the presenter updates when it changes.
private struct BoolPresentation: ViewModifier {
    @Binding var isPresented: Bool
    let build: (Content, Bool) -> AnyView
    init(isPresented: Binding<Bool>, build: @escaping (Content, Bool) -> AnyView) { (_isPresented, self.build) = (isPresented, build) }
    func body(content: Content) -> some View { build(content, isPresented) }
}
private struct ItemPresentation<Item>: ViewModifier {
    @Binding var item: Item?
    let build: (Content, Item?) -> AnyView
    init(item: Binding<Item?>, build: @escaping (Content, Item?) -> AnyView) { (_item, self.build) = (item, build) }
    func body(content: Content) -> some View { build(content, item) }
}

// MARK: - Tabs

struct TabItemKey: PreferenceKey {
    struct Item { let label: AnyView; var badge: Text? }
    static var defaultValue: [Item] { [] }
    static func reduce(value: inout [Item], nextValue: () -> [Item]) { value += nextValue() }
}
extension View {
    public func tabItem<V: View>(@ViewBuilder _ label: () -> V) -> some View {
        let label = AnyView(label())
        return Single(content: self).preference(key: TabItemKey.self, value: [.init(label: label)])
    }
}
public struct TabView<SelectionValue: Hashable, Content: View>: View {
    let selection: Binding<SelectionValue>?, content: Content
    @State private var index = 0
    @State private var labels: [TabItemKey.Item] = []
    @State private var isBarHidden = false
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { (self.selection, self.content) = (selection, content()) }
    public var body: some View {
        let selected = selection?.wrappedValue
        VStack(spacing: 0) {
            ChildrenReader(content) { children in
                let current = selected.flatMap { value in children.firstIndex { $0.traits.tag == AnyHashable(value) } } ?? index
                ZStack { ForEach(Array(children.enumerated()), id: \.element.id) { $1.frame(maxWidth: .infinity, maxHeight: .infinity).culled($0 != current) } }
                if !isBarHidden { HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { offset, item in
                        Button {
                            index = offset
                            if offset < children.count, let tag = children[offset].traits.tag?.base as? SelectionValue { selection?.wrappedValue = tag }
                        } label: {
                            TabLabel(content: item.label).foregroundStyle(offset == current ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.gray))
                                .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
                                .overlay(alignment: .top) {
                                    if let badge = item.badge {
                                        badge.font(.system(size: 13)).foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
                                            .background(Color.red, in: Capsule()).offset(x: 14, y: 2).accessibilityHidden(true)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.badge ?? Text(verbatim: ""))
                    }
                }
                .frame(height: 49)
                .background(.bar)
                .overlay(alignment: .top) { Divider() } }
            }
        }
        .onPreferenceChange(TabBarHiddenKey.self) { isBarHidden = $0 }
        .observePreference(TabItemKey.self) { labels = $0 }
    }
}
extension TabView where SelectionValue == Int { public init(@ViewBuilder content: () -> Content) { (selection, self.content) = (nil, content()) } }
private struct TabLabel: View {
    let content: AnyView
    var body: some View { VStack(spacing: 2) { content }.environment(\.isTabLabel, true).font(.system(size: 10, weight: .medium)) }
}
private struct TabLabelKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isTabLabel: Bool { get { self[TabLabelKey.self] } set { self[TabLabelKey.self] = newValue } } }
