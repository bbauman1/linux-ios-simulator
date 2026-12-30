import Foundation

public enum TextSelectionAffinity: Hashable, Sendable { case automatic, upstream, downstream }
/// What is selected in a text field or editor: a place for the cursor, or some of the text.
public struct TextSelection: Hashable, Sendable {
    public enum Indices: Hashable, Sendable { case selection(Range<String.Index>), multiSelection(RangeSet<String.Index>) }
    public var indices: Indices
    public internal(set) var affinity = TextSelectionAffinity.automatic
    public init(range: Range<String.Index>) { indices = .selection(range) }
    public init(insertionPoint: String.Index) { indices = .selection(insertionPoint..<insertionPoint) }
    public init(ranges: RangeSet<String.Index>) { indices = .multiSelection(ranges) }
    public var isInsertion: Bool { switch indices { case .selection(let range): range.isEmpty; case .multiSelection(let ranges): ranges.isEmpty } }

    /// From characters counted from the start.
    init(_ offsets: Range<Int>, in text: String, affinity: TextSelectionAffinity) {
        let start = text.index(text.startIndex, offsetBy: offsets.lowerBound)
        self.init(range: start..<text.index(start, offsetBy: offsets.count))
        self.affinity = affinity
    }
    /// Places after the end count as the end, since the text may have become shorter. Several ranges become one, as a phone has only one.
    func offsets(in text: String) -> Range<Int> {
        func offset(_ index: String.Index) -> Int { text.distance(from: text.startIndex, to: min(index, text.endIndex)) }
        switch indices {
        case .selection(let range): return offset(range.lowerBound)..<offset(range.upperBound)
        case .multiSelection(let ranges):
            guard let first = ranges.ranges.first, let last = ranges.ranges.last else { return text.count..<text.count }
            return offset(first.lowerBound)..<offset(last.upperBound)
        }
    }
}

private struct FieldSelectionKey: EnvironmentKey { static var defaultValue: Binding<TextSelection?>? { nil } }
private struct SelectionAffinityKey: EnvironmentKey { static var defaultValue: TextSelectionAffinity { .automatic } }
extension EnvironmentValues {
    /// Where the field below keeps its selection for the app.
    var fieldSelection: Binding<TextSelection?>? { get { self[FieldSelectionKey.self] } set { self[FieldSelectionKey.self] = newValue } }
    public var textSelectionAffinity: TextSelectionAffinity { get { self[SelectionAffinityKey.self] } set { self[SelectionAffinityKey.self] = newValue } }
}
extension View {
    /// Which end the cursor belongs to, where text of both directions meets. It is only passed on to the app here.
    nonisolated public func textSelectionAffinity(_ affinity: TextSelectionAffinity) -> some View { environment(\.textSelectionAffinity, affinity) }
}
extension TextField where Label == Text {
    public init(_ title: LocalizedStringKey, text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil) {
        self.init(prompt: prompt ?? Text(title), text: text, isMultiline: axis == .vertical); self.selection = selection
    }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil) {
        self.init(prompt: prompt ?? Text(title), text: text, isMultiline: axis == .vertical); self.selection = selection
    }
}
extension TextField {
    public init(text: Binding<String>, selection: Binding<TextSelection?>, prompt: Text? = nil, axis: Axis? = nil, @ViewBuilder label: () -> Label) {
        self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), text: text, isMultiline: axis == .vertical); self.selection = selection
    }
}

extension TextInputNode {
    /// Takes over a selection that the app has set, and otherwise tells the app what is selected.
    func syncSelection(_ binding: Binding<TextSelection?>, _ text: String) {
        let wanted = binding.wrappedValue
        guard let editing = host.editing else { return }
        guard editing.focusedID.current == id else { return }
        if let wanted, wanted != toldSelection {
            toldSelection = wanted
            let range = wanted.offsets(in: text)
            if range != editing.range { editing.select(range.isEmpty && range.lowerBound == text.count ? nil : range) }
        } else {
            let new = TextSelection(editing.range, in: text, affinity: env.textSelectionAffinity)
            toldSelection = new
            if new != wanted { binding.wrappedValue = new }
        }
    }
}
