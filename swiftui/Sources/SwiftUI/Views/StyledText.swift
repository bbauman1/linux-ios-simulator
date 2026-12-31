import Foundation

// Editing attributed text, new in iOS 26. The field itself edits plain characters; this carries each change over to the
// attributed text, so everything outside the change keeps its attributes.

/// What is selected in an editor of attributed text.
public struct AttributedTextSelection: Equatable, Sendable {
    public enum Indices: Equatable, Sendable { case insertionPoint(AttributedString.Index), ranges(RangeSet<AttributedString.Index>) }
    /// Nil until someone selects something, which means the end of the text.
    private var place: Indices?
    private var typing: AttributeContainer?
    public init() {}
    public init(insertionPoint: AttributedString.Index, typingAttributes: AttributeContainer? = nil) { (place, typing) = (.insertionPoint(insertionPoint), typingAttributes) }
    public init(range: Range<AttributedString.Index>) { place = range.isEmpty ? .insertionPoint(range.lowerBound) : .ranges(RangeSet(range)) }
    public init(ranges: RangeSet<AttributedString.Index>) { place = .ranges(ranges) }

    public func indices(in text: AttributedString) -> Indices { place ?? .insertionPoint(text.endIndex) }
    /// What new text gets here: what the app or `transformAttributes` chose, or the look of the text before.
    public func typingAttributes(in text: AttributedString) -> AttributeContainer { typing ?? text.attributes(before: range(in: text).lowerBound) }
    public func affinity(in text: AttributedString) -> TextSelectionAffinity { .automatic }
    /// The attributes of all that is selected, one container for each run, or those that new text gets.
    public struct Attributes<Text>: Sequence, Sendable {
        let text: AttributedString, ranges: [Range<AttributedString.Index>], typing: AttributeContainer
        public func makeIterator() -> AnyIterator<AttributeContainer> {
            if ranges.isEmpty { return AnyIterator([typing].makeIterator()) }
            return AnyIterator(ranges.lazy.flatMap { text[$0].runs.map(\.attributes) }.makeIterator())
        }
        /// Runs that differ only in other attributes count as one.
        public subscript<K: AttributedStringKey>(type: K.Type) -> some Sequence<K.Value?> where K.Value: Sendable {
            ranges.isEmpty ? [typing[type]] : ranges.flatMap { text[$0].runs[type].map(\.0) }
        }
        public subscript<K: AttributedStringKey>(keyPath: KeyPath<AttributeDynamicLookup, K>) -> some Sequence<K.Value?> where K.Value: Sendable { self[K.self] }
    }
    public func attributes(in text: AttributedString) -> Attributes<AttributedString> {
        var selected: [Range<AttributedString.Index>] = []
        if case .ranges(let set) = indices(in: text) { selected = set.ranges.map { $0.clamped(to: text.startIndex..<text.endIndex) }.filter { !$0.isEmpty } }
        return Attributes(text: text, ranges: selected, typing: typingAttributes(in: text))
    }

    /// From the first selected character to the last.
    func range(in text: AttributedString) -> Range<AttributedString.Index> {
        func inside(_ index: AttributedString.Index) -> AttributedString.Index { min(max(index, text.startIndex), text.endIndex) }
        switch indices(in: text) {
        case .insertionPoint(let index): return inside(index)..<inside(index)
        case .ranges(let set):
            guard let first = set.ranges.first, let last = set.ranges.last else { return text.endIndex..<text.endIndex }
            return inside(first.lowerBound)..<inside(last.upperBound)
        }
    }
    func ranges(in text: AttributedString) -> [Range<AttributedString.Index>] {
        if case .ranges(let set) = indices(in: text), !set.isEmpty { return Array(set.ranges) }
        return [range(in: text)]
    }
    mutating func move(to ranges: [Range<AttributedString.Index>]) {
        let kept = typing
        self = ranges.count == 1 ? Self(range: ranges[0]) : Self(ranges: RangeSet(ranges))
        typing = kept
    }
    mutating func setTyping(_ attributes: AttributeContainer) { typing = attributes }
}
extension AttributedString {
    fileprivate func attributes(before index: Index) -> AttributeContainer {
        guard startIndex < endIndex else { return AttributeContainer() }
        return runs[index > startIndex ? characters.index(before: index) : startIndex].attributes
    }
    /// Changes the text and keeps the selection on the same characters.
    public mutating func transform<E>(updating selection: inout AttributedTextSelection, body: (inout AttributedString) throws(E) -> Void) throws(E) {
        var ranges = selection.ranges(in: self)
        try transform(updating: &ranges, body: body)
        selection.move(to: ranges)
    }
    /// Puts text in the place of the selection, and the cursor after it.
    public mutating func replaceSelection(_ selection: inout AttributedTextSelection, with new: some AttributedStringProtocol) {
        let ranges = selection.ranges(in: self), start = characters.distance(from: startIndex, to: ranges[0].lowerBound)
        for range in ranges.dropFirst().reversed() { removeSubrange(range) }
        replaceSubrange(ranges[0], with: new)
        selection = AttributedTextSelection(insertionPoint: index(startIndex, offsetByCharacters: start + new.characters.count))
    }
    public mutating func replaceSelection(_ selection: inout AttributedTextSelection, withCharacters new: some Collection<Character>) {
        replaceSelection(&selection, with: AttributedString(String(new), attributes: selection.typingAttributes(in: self)))
    }
    /// Changes the look of what is selected, or of what is typed next.
    public mutating func transformAttributes<E>(in selection: inout AttributedTextSelection, body: (inout AttributeContainer) throws(E) -> Void) throws(E) {
        let ranges = selection.ranges(in: self)
        if ranges.allSatisfy(\.isEmpty) {
            var attributes = selection.typingAttributes(in: self)
            try body(&attributes)
            return selection.setTyping(attributes)
        }
        // Attributes don't move any text, so places stay valid.
        for range in ranges {
            for (part, old) in self[range].runs.map({ ($0.range, $0.attributes) }) {
                var attributes = old
                try body(&attributes)
                self[part].setAttributes(attributes)
            }
        }
    }
    public subscript(selection: AttributedTextSelection) -> AttributedSubstring { self[selection.range(in: self)] }

    /// The same text with other characters: only what lies between the common start and end is new.
    func edited(to new: String, typing: AttributeContainer?) -> (text: AttributedString, cursor: Int) {
        let old = Array(characters), new = Array(new)
        var start = 0, end = 0
        while start < min(old.count, new.count), old[start] == new[start] { start += 1 }
        while end < min(old.count, new.count) - start, old[old.count - 1 - end] == new[new.count - 1 - end] { end += 1 }
        var result = self
        let from = index(startIndex, offsetByCharacters: start), to = index(from, offsetByCharacters: old.count - start - end)
        result.replaceSubrange(from..<to, with: AttributedString(String(new[start..<(new.count - end)]), attributes: typing ?? attributes(before: from)))
        return (result, new.count - end)
    }
}

/// Shows attributed text to a field of plain characters.
@MainActor struct StyledEditing {
    let string: Binding<String>, range: Binding<TextSelection?>?

    init(text: Binding<AttributedString>, selection: Binding<AttributedTextSelection>?) {
        string = Binding(get: { String(text.wrappedValue.characters) }, set: { new in
            let old = text.wrappedValue
            guard new != String(old.characters) else { return }
            let (result, cursor) = old.edited(to: new, typing: selection?.wrappedValue.typingAttributes(in: old))
            // The selection first: an app that changes the text's look as it is typed reads the selection then.
            selection?.wrappedValue = AttributedTextSelection(insertionPoint: result.index(result.startIndex, offsetByCharacters: cursor))
            text.wrappedValue = result
        })
        range = selection.map { selection in
            Binding(get: {
                let whole = text.wrappedValue, string = String(whole.characters), range = selection.wrappedValue.range(in: whole)
                let start = whole.characters.distance(from: whole.startIndex, to: range.lowerBound), count = whole.characters.distance(from: range.lowerBound, to: range.upperBound)
                return TextSelection(start..<start + count, in: string, affinity: .automatic)
            }, set: { new in
                guard let new else { return }
                let whole = text.wrappedValue, offsets = new.offsets(in: String(whole.characters)), start = whole.index(whole.startIndex, offsetByCharacters: offsets.lowerBound)
                let next = AttributedTextSelection(range: start..<whole.index(start, offsetByCharacters: offsets.count))
                if next.range(in: whole) != selection.wrappedValue.range(in: whole) { selection.wrappedValue = next }
            })
        }
    }
}

@MainActor @preconcurrency public protocol TextEditorStyle {
    associatedtype Body: View
    typealias Configuration = TextEditorStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// The text editor that a style changes. As on iOS, only the styles of the system can show it.
public struct TextEditorStyleConfiguration { let view: AnyView }
private struct EditorStyleBody<S: TextEditorStyle>: View {
    var box: StyleBox<S>
    let view: AnyView
    var body: some View { box.style.makeBody(configuration: .init(view: view)) }
}
public struct AutomaticTextEditorStyle: TextEditorStyle { public nonisolated init() {}; public func makeBody(configuration: Configuration) -> some View { configuration.view } }
public struct PlainTextEditorStyle: TextEditorStyle { public nonisolated init() {}; public func makeBody(configuration: Configuration) -> some View { configuration.view } }
public struct RoundedBorderTextEditorStyle: TextEditorStyle { public nonisolated init() {}; public func makeBody(configuration: Configuration) -> some View { configuration.view } }
extension TextEditorStyle where Self == AutomaticTextEditorStyle { public static var automatic: Self { Self() } }
extension TextEditorStyle where Self == PlainTextEditorStyle { public static var plain: Self { Self() } }
extension TextEditorStyle where Self == RoundedBorderTextEditorStyle { public static var roundedBorder: Self { Self() } }
extension View {
    /// On iOS the styles look the same: text on the background of the screen.
    nonisolated public func textEditorStyle(_ style: some TextEditorStyle) -> some View { EditorStyleBody(box: StyleBox(style: style), view: AnyView(self)) }
}
