import Foundation

public struct DisclosureGroupStyleConfiguration {
    public typealias Label = StyleContent
    public typealias Content = StyleContent
    public let label: Label, content: Content
    @Binding public var isExpanded: Bool
}
@MainActor @preconcurrency public protocol DisclosureGroupStyle {
    associatedtype Body: View
    typealias Configuration = DisclosureGroupStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticDisclosureGroupStyle: DisclosureGroupStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { DisclosureRows(configuration: configuration) }
}
extension DisclosureGroupStyle where Self == AutomaticDisclosureGroupStyle { public static var automatic: Self { .init() } }
/// In a list the label and each part of the content are rows of their own. Elsewhere they are stacked.
private struct DisclosureRows: View {
    let configuration: DisclosureGroupStyleConfiguration
    @Environment(\.isInList) private var isInList
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        if isInList {
            header.trait { $0.tag = nil }
            if configuration.isExpanded { configuration.content.trait { $0.list.indent += 20 } }
        } else {
            // Measured with the page `disclosure` of test-apps/29-used-swiftui.
            VStack(spacing: 0) {
                header.padding(.vertical, 4)
                if configuration.isExpanded { VStack { configuration.content } }
            }
        }
    }
    private var header: some View {
        Button { withAnimation(isInList ? .rows(onGlass: usesGlass) : .default) { configuration.isExpanded.toggle() } } label: {
            HStack {
                if isInList { configuration.label } else { configuration.label.containerForeground(TintShapeStyle()) }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .bold)).foregroundStyle(usesGlass ? AnyShapeStyle(Color.primary) : AnyShapeStyle(TintShapeStyle()))
                    .rotationEffect(.degrees(configuration.isExpanded ? 90 : 0)).padding(.trailing, isInList ? -1 : 0).accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainRow)
    }
}
private struct DisclosureStyleBody<S: DisclosureGroupStyle>: View {
    var box: StyleBox<S>
    let configuration: DisclosureGroupStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
struct AnyDisclosureGroupStyle { let make: @MainActor (DisclosureGroupStyleConfiguration) -> AnyView }
private struct DisclosureStyleKey: EnvironmentKey { static var defaultValue: AnyDisclosureGroupStyle? { nil } }
extension EnvironmentValues { var disclosureStyle: AnyDisclosureGroupStyle? { get { self[DisclosureStyleKey.self] } set { self[DisclosureStyleKey.self] = newValue } } }
extension View {
    nonisolated public func disclosureGroupStyle<S: DisclosureGroupStyle>(_ style: S) -> some View { changeEnvironment(\.disclosureStyle, by: style) { $0 = AnyDisclosureGroupStyle { AnyView(DisclosureStyleBody(box: StyleBox(style: style), configuration: $0)) } } }
}

public struct DisclosureGroup<Label: View, Content: View>: View {
    let label: Label, content: () -> Content, given: Binding<Bool>?
    @State private var isOpen = false
    @Environment(\.disclosureStyle) private var style
    public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content, given) = (label(), content, nil) }
    public init(isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content, given) = (label(), content, isExpanded) }
    public var body: some View {
        let isExpanded = given ?? $isOpen
        // Content that is closed is not built.
        let configuration = DisclosureGroupStyleConfiguration(label: StyleContent(view: AnyView(label)), content: StyleContent(view: isExpanded.wrappedValue ? AnyView(content()) : AnyView(EmptyView())), isExpanded: isExpanded)
        style?.make(configuration) ?? AnyView(DisclosureRows(configuration: configuration))
    }
}
extension DisclosureGroup where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(title) } }
    public init(_ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
}

/// Rows for a tree of data. Elements with children open and close.
public struct OutlineGroup<Data: RandomAccessCollection, ID: Hashable, Parent, Leaf, Subgroup> {
    enum Source { case all(Data), root(Data.Element) }
    let source: Source, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, content: (Data.Element) -> Leaf
}
/// The rows below an element that is open.
public struct OutlineSubgroupChildren: View {
    let rows: () -> AnyView
    public var body: some View { rows() }
}
extension OutlineGroup: View where Parent: View, Leaf: View, Subgroup: View {
    public var body: some View {
        switch source {
        case .all(let data): ForEach(data, id: id) { row($0) }
        case .root(let element): row(element)
        }
    }
    @ViewBuilder private func row(_ element: Data.Element) -> some View {
        if let inner = element[keyPath: children] {
            let (id, children, content) = (id, children, content)
            DisclosureGroup { OutlineSubgroupChildren { AnyView(OutlineGroup<Data, ID, Leaf, Leaf, DisclosureGroup<Leaf, OutlineSubgroupChildren>>(source: .all(inner), id: id, children: children, content: content)) } } label: { content(element) }
        } else { content(element) }
    }
}
extension OutlineGroup where Parent: View, Parent == Leaf, Subgroup == DisclosureGroup<Parent, OutlineSubgroupChildren> {
    public init<DataElement>(_ data: Data, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element {
        self.init(source: .all(data), id: id, children: children, content: content)
    }
    public init<DataElement>(_ root: DataElement, id: KeyPath<DataElement, ID>, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where DataElement == Data.Element {
        self.init(source: .root(root), id: id, children: children, content: content)
    }
    public init<DataElement: Identifiable>(_ data: Data, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement == Data.Element {
        self.init(source: .all(data), id: \.id, children: children, content: content)
    }
    public init<DataElement: Identifiable>(_ root: DataElement, children: KeyPath<DataElement, Data?>, @ViewBuilder content: @escaping (DataElement) -> Leaf) where ID == DataElement.ID, DataElement == Data.Element {
        self.init(source: .root(root), id: \.id, children: children, content: content)
    }
}
extension List where SelectionValue == Never {
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Data.Element: Identifiable, Content == OutlineGroup<Data, Data.Element.ID, Row, Row, DisclosureGroup<Row, OutlineSubgroupChildren>> {
        self.init { OutlineGroup(data, children: children, content: rowContent) }
    }
}

// MARK: Rows of a table

extension OutlineGroup: TableRowContent where Parent: TableRowContent, Leaf: TableRowContent, Subgroup: TableRowContent {
    public typealias TableRowValue = Leaf.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError() }
    public var _rows: [_TableRow<Leaf.TableRowValue>] {
        switch source {
        case .all(let data): data.flatMap(rows)
        case .root(let element): rows(element)
        }
    }
    private func rows(_ element: Data.Element) -> [_TableRow<Leaf.TableRowValue>] {
        content(element)._rows.map { var row = $0; row.children = element[keyPath: children].map { $0.flatMap(rows) } ?? row.children; return row }
    }
}
extension OutlineGroup {
    public init<DataElement: Identifiable>(_ data: Data, children: KeyPath<DataElement, Data?>) where ID == DataElement.ID, Parent == TableRow<DataElement>, Leaf == TableRow<DataElement>, Subgroup == TableRow<DataElement>, DataElement == Data.Element {
        self.init(source: .all(data), id: \.id, children: children, content: { TableRow($0) })
    }
}
