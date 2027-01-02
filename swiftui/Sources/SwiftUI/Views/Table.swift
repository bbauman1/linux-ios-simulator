import Foundation

// Tables. A phone shows the first column only, as a list, which is what iOS does in compact widths.


public struct _TableColumn<RowValue: Identifiable> {
    let label: AnyView, content: (RowValue) -> AnyView
    var width: CGFloat?, minimum: CGFloat?, ideal: CGFloat?, maximum: CGFloat?, alignment = Alignment.leading
    /// Sorts by this column, or turns the order around if the table is already sorted by it. Then whether it is, and which way.
    var comparator: Any?, isHidden = false, customID: String?
}
@MainActor @preconcurrency public protocol TableColumnContent<TableRowValue, TableColumnSortComparator> {
    associatedtype TableRowValue: Identifiable = Never
    associatedtype TableColumnSortComparator: SortComparator = Never
    associatedtype TableColumnBody: TableColumnContent = Never
    var tableColumnBody: TableColumnBody { get }
    var _columns: [_TableColumn<TableRowValue>] { get }
    nonisolated static func _makeContent(content: _GraphValue<Self>, inputs: _TableColumnInputs) -> _TableColumnOutputs
}
/// SwiftUI's own names for a value inside a view. Packages that wrap the contents of a table pass them on.
public struct _GraphValue<Value> {
    nonisolated(unsafe) let value: Value
    public subscript<Part>(path: KeyPath<Value, Part>) -> _GraphValue<Part> { .init(value: value[keyPath: path]) }
}
public struct _TableColumnInputs {}
public struct _TableColumnOutputs { nonisolated(unsafe) let columns: @MainActor () -> Any }
extension TableColumnContent {
    nonisolated public static func _makeContent(content: _GraphValue<Self>, inputs: _TableColumnInputs) -> _TableColumnOutputs { .init(columns: { content.value._columns }) }
}
extension Never: TableColumnContent {
    public var tableColumnBody: Never { fatalError() }
    public var _columns: [_TableColumn<Never>] { [] }
}
extension TableColumnContent where TableColumnBody == Never {
    public var tableColumnBody: Never { fatalError() }
    public var _columns: [_TableColumn<TableRowValue>] { Self._makeContent(content: .init(value: self), inputs: .init()).columns() as? [_TableColumn<TableRowValue>] ?? [] }
}
extension TableColumnContent where TableColumnBody.TableRowValue == TableRowValue { public var _columns: [_TableColumn<TableRowValue>] { tableColumnBody._columns } }

public struct TableColumn<RowValue: Identifiable, Sort: SortComparator, Content: View, Label: View>: TableColumnContent {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    var column: _TableColumn<RowValue>
    public var _columns: [_TableColumn<RowValue>] { [column] }
    init(label: Label, comparator: Sort?, content: @escaping (RowValue) -> Content) {
        column = .init(label: AnyView(label), content: { AnyView(content($0)) }, comparator: comparator)
    }
    private func change(_ change: (inout _TableColumn<RowValue>) -> Void) -> Self { var copy = self; change(&copy.column); return copy }
    public func width(_ width: CGFloat? = nil) -> TableColumn { change { $0.width = width } }
    public func width(min: CGFloat? = nil, ideal: CGFloat? = nil, max: CGFloat? = nil) -> TableColumn { change { ($0.minimum, $0.ideal, $0.maximum) = (min, ideal, max) } }
}
public enum TableColumnAlignment: Hashable, Sendable {
    case automatic, leading, center, trailing, numeric
    public static func numeric(_ system: Locale.NumberingSystem) -> Self { .numeric }
}
extension TableColumnContent {
    private func change(_ change: (inout _TableColumn<TableRowValue>) -> Void) -> _TableColumns<TableRowValue, TableColumnSortComparator> {
        .init(_columns: _columns.map { var column = $0; change(&column); return column })
    }
    public func alignment(_ alignment: TableColumnAlignment) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> {
        change { $0.alignment = switch alignment { case .automatic, .leading: .leading; case .center: .center; case .trailing, .numeric: .trailing } }
    }
    public func defaultVisibility(_ visibility: Visibility) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { change { $0.isHidden = visibility == .hidden } }
    public func customizationID(_ id: String) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { change { $0.customID = id } }
    /// Nobody can rearrange the columns of a table on iOS, so there is nothing to forbid.
    public func disabledCustomizationBehavior(_ behavior: TableColumnCustomizationBehavior) -> some TableColumnContent<TableRowValue, TableColumnSortComparator> { change { _ in } }
}
extension TableColumn where Sort == Never, Label == Text {
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(titleKey), comparator: nil, content: content)
    }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(title), comparator: nil, content: content)
    }
    public init(_ text: Text, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: text, comparator: nil, content: content)
    }
}
extension TableColumn where Sort == Never, Content == Text, Label == Text {
    public init(_ titleKey: LocalizedStringKey, value: KeyPath<RowValue, String>) {
        self.init(label: Text(titleKey), comparator: nil, content: { Text($0[keyPath: value]) })
    }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, value: KeyPath<RowValue, String>) {
        self.init(label: Text(title), comparator: nil, content: { Text($0[keyPath: value]) })
    }
    public init(_ text: Text, value: KeyPath<RowValue, String>) {
        self.init(label: text, comparator: nil, content: { Text($0[keyPath: value]) })
    }
}
extension TableColumn where Sort == KeyPathComparator<RowValue>, Label == Text {
    public init<V: Comparable>(_ titleKey: LocalizedStringKey, value: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(titleKey), comparator: KeyPathComparator(value), content: content)
    }
    @_disfavoredOverload public init<S: StringProtocol, V: Comparable>(_ title: S, value: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(title), comparator: KeyPathComparator(value), content: content)
    }
    public init<V: Comparable>(_ text: Text, value: KeyPath<RowValue, V>, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: text, comparator: KeyPathComparator(value), content: content)
    }
    public init<C: SortComparator>(_ titleKey: LocalizedStringKey, value: KeyPath<RowValue, C.Compared>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(titleKey), comparator: KeyPathComparator(value, comparator: comparator), content: content)
    }
    @_disfavoredOverload public init<S: StringProtocol, C: SortComparator>(_ title: S, value: KeyPath<RowValue, C.Compared>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(title), comparator: KeyPathComparator(value, comparator: comparator), content: content)
    }
    public init<C: SortComparator>(_ text: Text, value: KeyPath<RowValue, C.Compared>, comparator: C, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: text, comparator: KeyPathComparator(value, comparator: comparator), content: content)
    }
}
extension TableColumn where Sort == KeyPathComparator<RowValue>, Content == Text, Label == Text {
    public init(_ titleKey: LocalizedStringKey, value: KeyPath<RowValue, String>, comparator: String.StandardComparator = .lexical) {
        self.init(label: Text(titleKey), comparator: KeyPathComparator(value, comparator: comparator), content: { Text($0[keyPath: value]) })
    }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, value: KeyPath<RowValue, String>, comparator: String.StandardComparator = .lexical) {
        self.init(label: Text(title), comparator: KeyPathComparator(value, comparator: comparator), content: { Text($0[keyPath: value]) })
    }
    public init(_ text: Text, value: KeyPath<RowValue, String>, comparator: String.StandardComparator = .lexical) {
        self.init(label: text, comparator: KeyPathComparator(value, comparator: comparator), content: { Text($0[keyPath: value]) })
    }
}
extension TableColumn where Label == Text {
    public init(_ titleKey: LocalizedStringKey, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(titleKey), comparator: comparator, content: content)
    }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: Text(title), comparator: comparator, content: content)
    }
    public init(_ text: Text, sortUsing comparator: Sort, @ViewBuilder content: @escaping (RowValue) -> Content) {
        self.init(label: text, comparator: comparator, content: content)
    }
}

public struct _TableColumns<RowValue: Identifiable, Sort: SortComparator>: TableColumnContent {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    public var _columns: [_TableColumn<RowValue>]
}
@MainActor @preconcurrency @resultBuilder public struct TableColumnBuilder<RowValue: Identifiable, Sort: SortComparator> {
    public typealias Columns = _TableColumns<RowValue, Sort>
    public static func buildExpression<Content: View, Label: View>(_ column: TableColumn<RowValue, Sort, Content, Label>) -> Columns { .init(_columns: column._columns) }
    @_disfavoredOverload public static func buildExpression<Content: View, Label: View>(_ column: TableColumn<RowValue, Never, Content, Label>) -> Columns where Sort: SortComparator { .init(_columns: column._columns) }
    @_disfavoredOverload public static func buildExpression<C: TableColumnContent>(_ columns: C) -> Columns where C.TableRowValue == RowValue { .init(_columns: columns._columns) }
    public static func buildBlock(_ parts: Columns...) -> Columns { .init(_columns: parts.flatMap(\._columns)) }
    public static func buildIf(_ part: Columns?) -> Columns { part ?? .init(_columns: []) }
    public static func buildEither(first: Columns) -> Columns { first }
    public static func buildEither(second: Columns) -> Columns { second }
    public static func buildLimitedAvailability(_ part: Columns) -> Columns { part }
}

// MARK: - Rows

public struct _TableRow<Value: Identifiable> {
    let value: Value
    /// Rows of the same section have the same number, which starts anew in each block of rows.
    var section: [Int] = [], header: AnyView?, footer: AnyView?
    var change: (AnyView) -> AnyView = { $0 }
    /// Rows that this one shows and hides. How deep the row itself is.
    var children: [_TableRow]?, isExpanded: Binding<Bool>?, depth = 0
}
@MainActor @preconcurrency public protocol TableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable = Never
    associatedtype TableRowBody: TableRowContent = Never
    var tableRowBody: TableRowBody { get }
    var _rows: [_TableRow<TableRowValue>] { get }
}
extension Never: TableRowContent {
    public var tableRowBody: Never { fatalError() }
    public var _rows: [_TableRow<Never>] { [] }
}
extension TableRowContent where TableRowBody == Never {
    public var tableRowBody: Never { fatalError() }
    public var _rows: [_TableRow<TableRowValue>] { [] }
}
extension TableRowContent where TableRowBody.TableRowValue == TableRowValue { public var _rows: [_TableRow<TableRowValue>] { tableRowBody._rows } }
public struct TableRow<Value: Identifiable>: TableRowContent {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    let value: Value
    public init(_ value: Value) { self.value = value }
    public var _rows: [_TableRow<Value>] { [.init(value: value)] }
}
public struct EmptyTableRowContent<Value: Identifiable>: TableRowContent {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    public init() {}
    public var _rows: [_TableRow<Value>] { [] }
}
public struct _TableRows<Value: Identifiable>: TableRowContent {
    public typealias TableRowValue = Value
    public typealias TableRowBody = Never
    public var _rows: [_TableRow<Value>]
}
extension TableRowContent {
    fileprivate func change(_ change: @escaping (AnyView) -> AnyView) -> _TableRows<TableRowValue> {
        .init(_rows: _rows.map { row in var row = row; let inner = row.change; row.change = { change(inner($0)) }; return row })
    }
    public func contextMenu<M: View>(@ViewBuilder menuItems: () -> M) -> some TableRowContent<TableRowValue> { let menu = menuItems(); return change { AnyView($0.contextMenu { menu }) } }
    public func contextMenu<M: View, P: View>(@ViewBuilder menuItems: () -> M, @ViewBuilder preview: () -> P) -> some TableRowContent<TableRowValue> { let menu = menuItems(), preview = preview(); return change { AnyView($0.contextMenu { menu } preview: { preview }) } }
    public func onHover(perform action: @escaping (Bool) -> Void) -> some TableRowContent<TableRowValue> { change { $0 } }
    public func selectionDisabled(_ isDisabled: Bool = true) -> some TableRowContent<TableRowValue> { change { AnyView($0.selectionDisabled(isDisabled)) } }
}
@MainActor @preconcurrency @resultBuilder public struct TableRowBuilder<Value: Identifiable> {
    public static func buildExpression<C: TableRowContent>(_ rows: C) -> _TableRows<Value> where C.TableRowValue == Value { .init(_rows: rows._rows) }
    public static func buildBlock(_ parts: _TableRows<Value>...) -> _TableRows<Value> {
        .init(_rows: parts.enumerated().flatMap { index, part in part._rows.map { var row = $0; if !row.section.isEmpty { row.section.insert(index, at: 0) }; return row } })
    }
    public static func buildIf(_ part: _TableRows<Value>?) -> _TableRows<Value> { part ?? .init(_rows: []) }
    public static func buildEither(first: _TableRows<Value>) -> _TableRows<Value> { first }
    public static func buildEither(second: _TableRows<Value>) -> _TableRows<Value> { second }
    public static func buildLimitedAvailability(_ part: _TableRows<Value>) -> _TableRows<Value> { part }
}
extension ForEach: TableRowContent where Content: TableRowContent {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError() }
    public var _rows: [_TableRow<Content.TableRowValue>] { data.flatMap { content($0)._rows } }
    @_disfavoredOverload public init(_ data: Data, id: KeyPath<Data.Element, ID>, @TableRowBuilder<Content.TableRowValue> content: @escaping (Data.Element) -> Content) { self.init(data: data, content: content, id: { $0[keyPath: id] }) }
    @_disfavoredOverload public init<V>(_ data: Data, @TableRowBuilder<V> content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, V == Content.TableRowValue { self.init(data: data, content: content, id: { $0.id }) }
}
extension Section: TableRowContent where Parent: View, Content: TableRowContent, Footer: View {
    public typealias TableRowValue = Content.TableRowValue
    public typealias TableRowBody = Never
    public var tableRowBody: Never { fatalError() }
    public var _rows: [_TableRow<Content.TableRowValue>] {
        content._rows.map { var row = $0; row.section = [0]; row.header = Parent.self == EmptyView.self ? nil : AnyView(header); row.footer = Footer.self == EmptyView.self ? nil : AnyView(footer); return row }
    }
}
extension Section where Parent == EmptyView, Content: TableRowContent, Footer == EmptyView {
    @_disfavoredOverload public init<V>(@TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: EmptyView(), content: content(), footer: EmptyView()) }
}
extension Section where Parent == Text, Content: TableRowContent, Footer == EmptyView {
    @_disfavoredOverload public init<V>(_ title: LocalizedStringKey, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(title), content: content(), footer: EmptyView()) }
    @_disfavoredOverload public init<V, S: StringProtocol>(_ title: S, @TableRowBuilder<V> content: () -> Content) where V == Content.TableRowValue { self.init(header: Text(title), content: content(), footer: EmptyView()) }
}
extension Section where Parent: View, Content: TableRowContent, Footer == EmptyView {
    @_disfavoredOverload public init<V>(@TableRowBuilder<V> content: () -> Content, @ViewBuilder header: () -> Parent) where V == Content.TableRowValue { self.init(header: header(), content: content(), footer: EmptyView()) }
}
/// The rows of a table that was made from a collection.
public struct TableForEachContent<Data: RandomAccessCollection>: TableRowContent where Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never
    let data: Data
    public var _rows: [_TableRow<Data.Element>] { data.map { .init(value: $0) } }
}

// MARK: - The table

public struct Table<Value: Identifiable, Rows: TableRowContent, Columns: TableColumnContent>: View where Rows.TableRowValue == Value, Columns.TableRowValue == Value {
    private let allColumns: [_TableColumn<Value>]
    let rows: Rows
    /// What the app says about a column by its name.
    private var visibility: ((String) -> Visibility)?
    /// Rows that show others, unless the app keeps that itself.
    @State private var open: Set<Value.ID> = []
    var selection: ListSelection?
    /// Sorts by a column's comparator. Then its order now, if it is the first one.
    var sort: (@MainActor (Any) -> Void)?, order: (@MainActor (Any) -> SortOrder?)?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.tableHeaders) private var headers
    @Environment(\.usesGlass) private var usesGlass

    private init(_ rows: Rows, _ columns: Columns, _ selection: ListSelection?) { (self.rows, allColumns, self.selection) = (rows, columns._columns, selection) }
    private init<Sort: SortComparator>(_ rows: Rows, _ columns: Columns, _ selection: ListSelection?, _ sortOrder: Binding<[Sort]>) {
        self.init(rows, columns, selection)
        func place(_ comparator: Any) -> (Int, Sort)? {
            guard var wanted = comparator as? Sort else { return nil }
            wanted.order = .forward
            for (index, var known) in sortOrder.wrappedValue.enumerated() { let own = known; known.order = .forward; if known == wanted { return (index, own) } }
            return nil
        }
        sort = { comparator in
            guard var first = comparator as? Sort else { return }
            var all = sortOrder.wrappedValue
            if let (index, own) = place(comparator) {
                all.remove(at: index)
                if index == 0 { first = own; first.order = own.order == .forward ? .reverse : .forward }
            }
            sortOrder.wrappedValue = [first] + all
        }
        order = { comparator in place(comparator).flatMap { $0.0 == 0 ? $0.1.order : nil } }
    }

    private var columns: [_TableColumn<Value>] {
        allColumns.filter { column in
            switch column.customID.flatMap({ visibility?($0) }) ?? .automatic { case .visible: true; case .hidden: false; case .automatic: !column.isHidden }
        }
    }
    fileprivate func customized(_ customization: Binding<TableColumnCustomization<Value>>?) -> Self {
        guard let customization else { return self }
        var table = self
        table.visibility = { customization.wrappedValue[visibility: $0] }
        return table
    }
    private struct Group: Identifiable { let id: Int; var rows: [_TableRow<Value>] }
    private func isOpen(_ row: _TableRow<Value>) -> Binding<Bool> {
        let id = row.value.id
        return row.isExpanded ?? Binding(get: { open.contains(id) }, set: { if $0 { open.insert(id) } else { open.remove(id) } })
    }
    /// With the rows that open ones show, each knowing how deep it is.
    private func flat(_ rows: [_TableRow<Value>], _ depth: Int = 0) -> [_TableRow<Value>] {
        rows.flatMap { row in
            var own = row
            own.depth = depth
            guard let children = row.children, isOpen(row).wrappedValue else { return [own] }
            return [own] + flat(children.map { var child = $0; (child.section, child.header, child.footer) = (row.section, row.header, row.footer); return child }, depth + 1)
        }
    }
    private func groups(_ isWide: Bool) -> [Group] {
        var result: [Group] = []
        for row in isWide ? flat(rows._rows) : rows._rows {
            if result.last?.rows.last?.section == row.section { result[result.count - 1].rows.append(row) } else { result.append(.init(id: result.count, rows: [row])) }
        }
        return result
    }
    private var isWide: Bool { sizeClass == .regular }
    private func cells(_ make: @escaping (_TableColumn<Value>) -> AnyView) -> some View {
        let columns = columns
        return TableRowLayout(widths: columns.map { [$0.width ?? $0.minimum, $0.width ?? $0.ideal, $0.width ?? $0.maximum] }) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, column in make(column).lineLimit(1).frame(maxWidth: .infinity, alignment: column.alignment) }
        }
    }
    private var header: some View {
        cells { column in
            guard let comparator = column.comparator, let sort else { return column.label }
            let order = order?(comparator)
            return AnyView(Button { sort(comparator) } label: {
                HStack(spacing: 4) { column.label; if let order { Image(systemName: order == .forward ? "chevron.up" : "chevron.down").imageScale(.small).accessibilityHidden(true) } }
            }.buttonStyle(.plain))
        }
        .font(.subheadline.weight(.medium)).padding(.horizontal, usesGlass ? 20 : 16).padding(.vertical, 8)
    }
    public var body: some View {
        let isWide = isWide
        VStack(spacing: 0) {
            if isWide, headers != .hidden { header; Divider() }
            List(content: rowViews(isWide), selection: selection).listStyle(.plain)
        }
    }
    private func rowViews(_ isWide: Bool) -> some View {
        ForEach(groups(isWide)) { group in
            Section {
                ForEach(group.rows, id: \.value.id) { row in
                    isWide ? AnyView(row.change(AnyView(wide(row))).tag(row.value.id)) : narrow(row)
                }
            } header: { group.rows.first?.header } footer: { group.rows.first?.footer }
        }
    }
}
extension Table {
    /// An arrow in front of the first column opens the row. Its place is not measured.
    private func wide(_ row: _TableRow<Value>) -> some View {
        let first = columns.first, isTree = row.depth > 0 || row.children != nil || rows is any OutlineRows, isOpen = isOpen(row)
        var number = 0
        return cells { column in
            defer { number += 1 }
            guard isTree, number == 0, first != nil else { return column.content(row.value) }
            return AnyView(HStack(spacing: 6) {
                Button { withAnimation { isOpen.wrappedValue.toggle() } } label: {
                    Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(TintShapeStyle()).rotationEffect(.degrees(isOpen.wrappedValue ? 90 : 0)).frame(width: 16).contentShape(Rectangle())
                }
                .buttonStyle(.plain).opacity(row.children == nil ? 0 : 1).disabled(row.children == nil).accessibilityHidden(row.children == nil)
                .accessibilityLabel(Text(verbatim: isOpen.wrappedValue ? "Collapse" : "Expand"))
                column.content(row.value)
            }.padding(.leading, CGFloat(row.depth) * 20))
        }
    }
    /// The first column alone, which opens like a tree in a list.
    private func narrow(_ row: _TableRow<Value>) -> AnyView {
        let view = AnyView(row.change(columns.first?.content(row.value) ?? AnyView(EmptyView())).tag(row.value.id))
        guard let children = row.children else { return view }
        return AnyView(DisclosureGroup(isExpanded: isOpen(row)) { ForEach(children, id: \.value.id) { narrow($0) } } label: { view })
    }
}
extension List where SelectionValue == Never { fileprivate init(content: Content, selection: ListSelection?) { (self.content, self.selection) = (content, selection) } }
/// Fixed columns first; the others share what is left within their limits.
private struct TableRowLayout: Layout {
    let widths: [[CGFloat?]]
    private func solve(_ total: CGFloat) -> [CGFloat] {
        var result: [CGFloat?] = widths.map { $0[0] != nil && $0[0] == $0[2] ? $0[0] : nil }, open = widths.indices.filter { result[$0] == nil }
        var room = total - result.reduce(0) { $0 + ($1 ?? 0) } - CGFloat(max(widths.count - 1, 0)) * 16
        while !open.isEmpty {
            let share = max(room / CGFloat(open.count), 0)
            let bound = open.compactMap { i -> (Int, CGFloat)? in let low = widths[i][0] ?? 0, high = widths[i][2] ?? .infinity; return share < low ? (i, low) : share > high ? (i, high) : nil }
            if bound.isEmpty { for i in open { result[i] = share }; break }
            for (i, width) in bound { result[i] = width; room -= width; open.removeAll { $0 == i } }
        }
        return result.map { $0 ?? 0 }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 600, parts = solve(width)
        return CGSize(width: width, height: zip(subviews, parts).map { $0.sizeThatFits(.init(width: $1, height: nil)).height }.max() ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, width) in zip(subviews, solve(bounds.width)) { view.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: .init(width: width, height: bounds.height)); x += width + 16 }
    }
}
extension Table {
    public init(@TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), nil) }
    public init(of valueType: Value.Type, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), nil) }
    public init<Sort: SortComparator>(sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), nil, sortOrder) }
    public init<Sort: SortComparator>(of valueType: Value.Type, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), nil, sortOrder) }
    public init(selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), ListSelection(single: selection)) }
    public init(of valueType: Value.Type, selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), ListSelection(single: selection)) }
    public init<Sort: SortComparator>(selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), ListSelection(single: selection), sortOrder) }
    public init<Sort: SortComparator>(of valueType: Value.Type, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), ListSelection(single: selection), sortOrder) }
    public init(selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), ListSelection(set: selection)) }
    public init(of valueType: Value.Type, selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self.init(rows(), columns(), ListSelection(set: selection)) }
    public init<Sort: SortComparator>(selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), ListSelection(set: selection), sortOrder) }
    public init<Sort: SortComparator>(of valueType: Value.Type, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(rows(), columns(), ListSelection(set: selection), sortOrder) }
}
extension Table {
    public init<Data: RandomAccessCollection>(_ data: Data, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self.init(TableForEachContent(data: data), columns(), nil) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(TableForEachContent(data: data), columns(), nil, sortOrder) }
    public init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self.init(TableForEachContent(data: data), columns(), ListSelection(single: selection)) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(TableForEachContent(data: data), columns(), ListSelection(single: selection), sortOrder) }
    public init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Set<Value.ID>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self.init(TableForEachContent(data: data), columns(), ListSelection(set: selection)) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self.init(TableForEachContent(data: data), columns(), ListSelection(set: selection), sortOrder) }
}

/// What a table style gets: the table as it is.
public struct TableStyleConfiguration { let table: AnyView }
@MainActor @preconcurrency public protocol TableStyle {
    associatedtype Body: View
    typealias Configuration = TableStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticTableStyle: TableStyle { public nonisolated init() {}; public func makeBody(configuration: Configuration) -> some View { configuration.table } }
public struct InsetTableStyle: TableStyle { public nonisolated init() {}; public func makeBody(configuration: Configuration) -> some View { configuration.table } }
extension TableStyle where Self == AutomaticTableStyle { public static var automatic: Self { .init() } }
extension TableStyle where Self == InsetTableStyle { public static var inset: Self { .init() } }
private struct TableStyleBody<S: TableStyle, Table: View>: View { let style: S, table: Table; var body: some View { style.makeBody(configuration: .init(table: AnyView(table))) } }
private struct TableHeadersKey: EnvironmentKey { static var defaultValue: Visibility { .automatic } }
extension EnvironmentValues { fileprivate var tableHeaders: Visibility { get { self[TableHeadersKey.self] } set { self[TableHeadersKey.self] = newValue } } }
extension View {
    nonisolated public func tableStyle<S: TableStyle>(_ style: S) -> some View { TableStyleBody(style: style, table: self) }
    nonisolated public func tableColumnHeaders(_ visibility: Visibility) -> some View { environment(\.tableHeaders, visibility) }
}

// MARK: - Which columns show, trees and columns from data

/// Which columns a table shows. An app sets it, because on iOS nobody can rearrange the columns.
public struct TableColumnCustomization<RowValue: Identifiable>: Equatable, Codable, Sendable {
    private var shown: [String: Bool] = [:]
    public init() {}
    public subscript(visibility id: String) -> Visibility {
        get { shown[id].map { $0 ? .visible : .hidden } ?? .automatic }
        set { shown[id] = newValue == .automatic ? nil : newValue == .visible }
    }
    public mutating func resetOrder() {}
}
extension AppStorage {
    public init<RowValue: Identifiable>(wrappedValue: Value = TableColumnCustomization<RowValue>(), _ key: String, store: UserDefaults? = nil) where Value == TableColumnCustomization<RowValue> {
        self.init(key: key, store: store, read: { store, key in store.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) } ?? wrappedValue }, write: { $0.set(try? JSONEncoder().encode($2), forKey: $1) })
    }
}
public struct TableColumnCustomizationBehavior: SetAlgebra, Hashable, Sendable {
    private var names: Set<Int>
    public init() { names = [] }
    private init(_ names: Set<Int>) { self.names = names }
    public static let reorder = Self([0]), resize = Self([1]), visibility = Self([2])
    public static var all: Self { Self([0, 1, 2]) }
    public func contains(_ member: Self) -> Bool { names.isSuperset(of: member.names) }
    public func union(_ other: Self) -> Self { Self(names.union(other.names)) }
    public func intersection(_ other: Self) -> Self { Self(names.intersection(other.names)) }
    public func symmetricDifference(_ other: Self) -> Self { Self(names.symmetricDifference(other.names)) }
    @discardableResult public mutating func insert(_ new: Self) -> (inserted: Bool, memberAfterInsert: Self) { let had = contains(new); names.formUnion(new.names); return (!had, new) }
    @discardableResult public mutating func remove(_ member: Self) -> Self? { let common = intersection(member); names.subtract(member.names); return common.names.isEmpty ? nil : common }
    @discardableResult public mutating func update(with new: Self) -> Self? { let common = intersection(new); names.formUnion(new.names); return common.names.isEmpty ? nil : common }
    public mutating func formUnion(_ other: Self) { names.formUnion(other.names) }
    public mutating func formIntersection(_ other: Self) { names.formIntersection(other.names) }
    public mutating func formSymmetricDifference(_ other: Self) { names.formSymmetricDifference(other.names) }
}
/// Columns made from data.
public struct TableColumnForEach<Data: RandomAccessCollection, ID: Hashable, RowValue: Identifiable, Sort: SortComparator, Content: TableColumnContent>: TableColumnContent where Content.TableRowValue == RowValue, Content.TableColumnSortComparator == Sort {
    public typealias TableRowValue = RowValue
    public typealias TableColumnSortComparator = Sort
    public typealias TableColumnBody = Never
    public var data: Data, content: (Data.Element) -> Content
    public init(_ data: Data, @TableColumnBuilder<RowValue, Sort> content: @escaping (Data.Element) -> Content) where ID == Data.Element.ID, Data.Element: Identifiable { (self.data, self.content) = (data, content) }
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @TableColumnBuilder<RowValue, Sort> content: @escaping (Data.Element) -> Content) { (self.data, self.content) = (data, content) }
    public var _columns: [_TableColumn<RowValue>] { data.flatMap { content($0)._columns } }
}
/// A row that shows and hides others.
public struct DisclosureTableRow<Label: TableRowContent, Content: TableRowContent>: TableRowContent where Label.TableRowValue == Content.TableRowValue {
    public typealias TableRowValue = Label.TableRowValue
    public typealias TableRowBody = Never
    let label: Label, isExpanded: Binding<Bool>?, content: () -> Content
    public init<Value>(_ value: Value, isExpanded: Binding<Bool>? = nil, @TableRowBuilder<Value> content: @escaping () -> Content) where Label == TableRow<Value>, Value == Content.TableRowValue { (label, self.isExpanded, self.content) = (TableRow(value), isExpanded, content) }
    public var _rows: [_TableRow<TableRowValue>] { label._rows.map { var row = $0; (row.children, row.isExpanded) = (content()._rows, isExpanded); return row } }
}
/// Rows of which any may open, so all leave room for the arrow.
private protocol OutlineRows {}
public struct TableOutlineGroupContent<Data: RandomAccessCollection>: TableRowContent, OutlineRows where Data.Element: Identifiable {
    public typealias TableRowValue = Data.Element
    public typealias TableRowBody = Never
    let data: Data, children: KeyPath<Data.Element, Data?>
    public var _rows: [_TableRow<Data.Element>] { rows(data) }
    private func rows(_ data: Data) -> [_TableRow<Data.Element>] { data.map { var row = _TableRow(value: $0); row.children = $0[keyPath: children].map(rows); return row } }
}
extension Table {
    public init<Data: RandomAccessCollection>(_ data: Data, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableForEachContent(data: data), columns(), nil).customized(columnCustomization) }
    public init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), nil).customized(columnCustomization) }
    public init(of valueType: Value.Type = Value.self, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self = Self(rows(), columns(), nil).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableForEachContent(data: data), columns(), nil, sortOrder).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), nil, sortOrder).customized(columnCustomization) }
    public init<Sort: SortComparator>(of valueType: Value.Type = Value.self, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(rows(), columns(), nil, sortOrder).customized(columnCustomization) }
    public init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableForEachContent(data: data), columns(), ListSelection(single: selection)).customized(columnCustomization) }
    public init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), ListSelection(single: selection)).customized(columnCustomization) }
    public init(of valueType: Value.Type = Value.self, selection: Binding<Value.ID?>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self = Self(rows(), columns(), ListSelection(single: selection)).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableForEachContent(data: data), columns(), ListSelection(single: selection), sortOrder).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), ListSelection(single: selection), sortOrder).customized(columnCustomization) }
    public init<Sort: SortComparator>(of valueType: Value.Type = Value.self, selection: Binding<Value.ID?>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(rows(), columns(), ListSelection(single: selection), sortOrder).customized(columnCustomization) }
    public init<Data: RandomAccessCollection>(_ data: Data, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableForEachContent(data: data), columns(), ListSelection(set: selection)).customized(columnCustomization) }
    public init<Data: RandomAccessCollection>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Never> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Never { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), ListSelection(set: selection)).customized(columnCustomization) }
    public init(of valueType: Value.Type = Value.self, selection: Binding<Set<Value.ID>>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Never> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Never { self = Self(rows(), columns(), ListSelection(set: selection)).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableForEachContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableForEachContent(data: data), columns(), ListSelection(set: selection), sortOrder).customized(columnCustomization) }
    public init<Data: RandomAccessCollection, Sort: SortComparator>(_ data: Data, children: KeyPath<Value, Data?>, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>? = nil, @TableColumnBuilder<Value, Sort> columns: () -> Columns) where Rows == TableOutlineGroupContent<Data>, Data.Element == Value, Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(TableOutlineGroupContent(data: data, children: children), columns(), ListSelection(set: selection), sortOrder).customized(columnCustomization) }
    public init<Sort: SortComparator>(of valueType: Value.Type = Value.self, selection: Binding<Set<Value.ID>>, sortOrder: Binding<[Sort]>, columnCustomization: Binding<TableColumnCustomization<Value>>, @TableColumnBuilder<Value, Sort> columns: () -> Columns, @TableRowBuilder<Value> rows: () -> Rows) where Columns.TableColumnSortComparator == Sort, Sort.Compared == Value { self = Self(rows(), columns(), ListSelection(set: selection), sortOrder).customized(columnCustomization) }
}

/// Rows made from data, which can take more between them.
@MainActor @preconcurrency public protocol DynamicTableRowContent<TableRowValue>: TableRowContent {
    associatedtype Data: Collection
    var data: Data { get }
}
extension ForEach: DynamicTableRowContent where Content: TableRowContent {}
#if canImport(CoreTransferable)
import CoreTransferable
import FoundationAdditions
import UniformTypeIdentifiers

private struct InsertingRows<Base: DynamicTableRowContent>: DynamicTableRowContent {
    typealias TableRowValue = Base.TableRowValue
    typealias TableRowBody = Never
    let base: Base, insertion: RowInsertion
    var data: Base.Data { base.data }
    var _rows: [_TableRow<TableRowValue>] {
        base._rows.enumerated().map { index, row in
            var row = row
            let inner = row.change
            row.change = { [insertion] in AnyView(inner($0).trait { $0.rowDrop = RowDrop(source: -1, index: index, insert: insertion) }) }
            return row
        }
    }
}
extension DynamicTableRowContent {
    public func onInsert(of types: [UTType], perform action: @escaping (Int, [NSItemProvider]) -> Void) -> some DynamicTableRowContent<TableRowValue> {
        let names = types.map(\.identifier)
        return InsertingRows(base: self, insertion: RowInsertion(accepts: { !$0.items(names).isEmpty }, perform: { action($0, $1.items(names)) }))
    }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, action: @escaping (Int, [T]) -> Void) -> some DynamicTableRowContent<TableRowValue> {
        InsertingRows(base: self, insertion: RowInsertion(accepts: { $0.holds(type) }, perform: { index, payload in payload.load(type) { action(index, $0) } }))
    }
}
extension TableRowContent {
    public func itemProvider(_ action: (() -> NSItemProvider?)?) -> some TableRowContent<TableRowValue> { change { AnyView($0.itemProvider(action)) } }
    public func draggable<T: Transferable>(_ payload: @autoclosure @escaping () -> T) -> some TableRowContent<TableRowValue> { change { AnyView($0.draggable(payload())) } }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, action: @escaping ([T]) -> Void) -> some TableRowContent<TableRowValue> { change { AnyView($0.dropDestination(for: type) { items, _ in action(items); return true }) } }
}
#endif
