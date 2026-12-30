import Foundation

/// What people may do with the rows of a list that shows a binding
public struct EditActions<Data>: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
}
extension EditActions where Data: MutableCollection { public static var move: Self { Self(rawValue: 1) } }
extension EditActions where Data: RangeReplaceableCollection { public static var delete: Self { Self(rawValue: 2) } }
extension EditActions where Data: MutableCollection & RangeReplaceableCollection { public static var all: Self { [.move, .delete] } }

extension ForEach where Content: View {
    public init<C: MutableCollection & RandomAccessCollection>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, editActions: EditActions<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content)
    where Data == Binding<C> {
        var result = Self(data, id: id, content: content)
        if editActions.rawValue & 1 != 0 {
            result = result.onMove { from, to in
                var items = Array(data.wrappedValue), new = data.wrappedValue
                items.move(fromOffsets: from, toOffset: to)
                for (index, item) in zip(Array(new.indices), items) { new[index] = item }
                data.wrappedValue = new
            }
        }
        if editActions.rawValue & 2 != 0 {
            result = result.onDelete { offsets in
                func without<R: RangeReplaceableCollection>(_ old: R) -> R { var new = R(); for (offset, element) in old.enumerated() where !offsets.contains(offset) { new.append(element) }; return new }
                if let old = data.wrappedValue as? any RangeReplaceableCollection, let new = without(old) as? C { data.wrappedValue = new }
            }
        }
        self = result
    }
    public init<C: MutableCollection & RandomAccessCollection>(_ data: Binding<C>, editActions: EditActions<C>, @ViewBuilder content: @escaping (Binding<C.Element>) -> Content)
    where Data == Binding<C>, C.Element: Identifiable, ID == C.Element.ID { self.init(data, id: \.id, editActions: editActions, content: content) }
}

extension List {
    public init<C: MutableCollection & RandomAccessCollection, Row: View>(_ data: Binding<C>, editActions: EditActions<C>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, C.Element.ID, Row>, C.Element: Identifiable { self.init(selection: selection) { ForEach(data, editActions: editActions, content: rowContent) } }
    public init<C: MutableCollection & RandomAccessCollection, Row: View>(_ data: Binding<C>, editActions: EditActions<C>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, C.Element.ID, Row>, C.Element: Identifiable { self.init(selection: selection) { ForEach(data, editActions: editActions, content: rowContent) } }
    public init<C: MutableCollection & RandomAccessCollection, ID: Hashable, Row: View>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, editActions: EditActions<C>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, ID, Row> { self.init(selection: selection) { ForEach(data, id: id, editActions: editActions, content: rowContent) } }
    public init<C: MutableCollection & RandomAccessCollection, ID: Hashable, Row: View>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, editActions: EditActions<C>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, ID, Row> { self.init(selection: selection) { ForEach(data, id: id, editActions: editActions, content: rowContent) } }
}
extension List where SelectionValue == Never {
    public init<C: MutableCollection & RandomAccessCollection, Row: View>(_ data: Binding<C>, editActions: EditActions<C>, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, C.Element.ID, Row>, C.Element: Identifiable { self.init { ForEach(data, editActions: editActions, content: rowContent) } }
    public init<C: MutableCollection & RandomAccessCollection, ID: Hashable, Row: View>(_ data: Binding<C>, id: KeyPath<C.Element, ID>, editActions: EditActions<C>, @ViewBuilder rowContent: @escaping (Binding<C.Element>) -> Row)
    where Content == ForEach<Binding<C>, ID, Row> { self.init { ForEach(data, id: id, editActions: editActions, content: rowContent) } }
}
