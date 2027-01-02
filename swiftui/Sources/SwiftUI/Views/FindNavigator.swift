import Foundation

private struct FindKey: EnvironmentKey { static var defaultValue: Binding<Bool>? { nil } }
private struct FindDisabledKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct ReplaceDisabledKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var findNavigator: Binding<Bool>? { get { self[FindKey.self] } set { self[FindKey.self] = newValue } }
    var isFindDisabled: Bool { get { self[FindDisabledKey.self] } set { self[FindDisabledKey.self] = newValue } }
    var isReplaceDisabled: Bool { get { self[ReplaceDisabledKey.self] } set { self[ReplaceDisabledKey.self] = newValue } }
}
extension View {
    /// Shows the bar that finds and replaces in the text editor here.
    nonisolated public func findNavigator(isPresented: Binding<Bool>) -> some View { environment(\.findNavigator, isPresented) }
    nonisolated public func findDisabled(_ isDisabled: Bool = true) -> some View { environment(\.isFindDisabled, isDisabled) }
    nonisolated public func replaceDisabled(_ isDisabled: Bool = true) -> some View { environment(\.isReplaceDisabled, isDisabled) }
}

/// Where the words are that somebody looks for in an editor.
@MainActor final class FindPlaces {
    weak var geometry: TextGeometry?, host: ViewHost?
    nonisolated init() {}
    /// Scrolls until some characters are in view.
    func show(_ range: Range<Int>) {
        host?.scheduleAfterLayout { [weak self] in
            guard let self, let geometry, let host, let rect = geometry.rects(range, host.textEngine).first else { return }
            geometry.viewport?.show(rect.offsetBy(dx: geometry.window.x, dy: geometry.window.y).insetBy(dx: 0, dy: -8), at: nil)
        }
    }
    /// Every place of `words`, whatever the case, as numbers of characters.
    static func matches(_ words: String, in text: String) -> [Range<Int>] {
        guard !words.isEmpty else { return [] }
        var found: [Range<Int>] = [], from = text.startIndex, count = 0
        while let range = text.range(of: words, options: [.caseInsensitive, .diacriticInsensitive], range: from..<text.endIndex), !range.isEmpty {
            count += text.distance(from: from, to: range.lowerBound)
            let length = text.distance(from: range.lowerBound, to: range.upperBound)
            found.append(count..<count + length)
            (from, count) = (range.upperBound, count + length)
        }
        return found
    }
    static func marked(_ text: AttributedString, _ matches: [Range<Int>], current: Int) -> AttributedString {
        var text = text, at = text.startIndex, count = 0
        for (number, match) in matches.enumerated() {
            let start = text.index(at, offsetByCharacters: match.lowerBound - count), end = text.index(start, offsetByCharacters: match.count)
            text[start..<end].backgroundColor = number == current ? .yellow : .yellow.opacity(0.35)
            if number == current { text[start..<end].foregroundColor = .black }
            (at, count) = (text.index(text.startIndex, offsetByCharacters: match.upperBound), match.upperBound)
        }
        return text
    }
}
/// The bar below an editor. Its parts are those of iOS, their sizes are estimates.
struct FindBar: View {
    @Binding var text: String
    @Binding var words: String
    @Binding var current: Int
    let count: Int, allowsReplacing: Bool, done: @MainActor () -> Void
    @State private var replacement = ""
    @State private var replaces = false
    @FocusState private var isTyping: Bool
    @Environment(\.usesGlass) private var usesGlass
    init(text: Binding<String>, words: Binding<String>, current: Binding<Int>, count: Int, allowsReplacing: Bool, done: @escaping @MainActor () -> Void) {
        (_text, _words, _current) = (text, words, current)
        (self.count, self.allowsReplacing, self.done) = (count, allowsReplacing, done)
    }
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    if allowsReplacing {
                        Menu {
                            Button("Find", systemImage: "magnifyingglass") { replaces = false }
                            Button("Find and Replace", systemImage: "arrow.left.arrow.right") { replaces = true }
                        } label: { Image(systemName: "magnifyingglass").foregroundStyle(.secondary) }
                    } else { Image(systemName: "magnifyingglass").foregroundStyle(.secondary) }
                    TextField("Find", text: $words).focused($isTyping).onSubmit { move(1) }.accessibilityIdentifier("find-field")
                    if !words.isEmpty { Text(count == 0 ? "Not Found" : "\(current + 1) of \(count)").font(.footnote).foregroundStyle(.secondary).lineLimit(1).fixedSize() }
                }
                .padding(.horizontal, 10).frame(height: 36).background(Color.tertiaryFill, in: RoundedRectangle(cornerRadius: 10))
                Button { move(-1) } label: { Image(systemName: "chevron.up") }.disabled(count == 0).accessibilityLabel("Previous")
                Button { move(1) } label: { Image(systemName: "chevron.down") }.disabled(count == 0).accessibilityLabel("Next")
                Button("Done", action: done).fontWeight(.semibold)
            }
            if replaces, allowsReplacing {
                HStack(spacing: 12) {
                    TextField("Replace", text: $replacement).padding(.horizontal, 10).frame(height: 36).background(Color.tertiaryFill, in: RoundedRectangle(cornerRadius: 10)).accessibilityIdentifier("replace-field")
                    Button("Replace") { replace(all: false) }.disabled(count == 0)
                    Button("All") { replace(all: true) }.disabled(count == 0)
                }
            }
        }
        .font(.body).multilineTextAlignment(.leading).environment(\.foregroundStyle, usesGlass ? AnyShapeStyle(Color.primary) : nil).lineSpacing(0)
        .padding(.horizontal, 12).padding(.vertical, 8).background(.bar).overlay(alignment: .top) { Divider() }
        .onAppear { isTyping = true }
    }
    private func move(_ step: Int) { if count > 0 { current = (current + step + count) % count } }
    private func replace(all: Bool) {
        let matches = FindPlaces.matches(words, in: text)
        var new = text
        for match in (all ? matches : matches.indices.contains(current) ? [matches[current]] : []).reversed() {
            let start = new.index(new.startIndex, offsetBy: match.lowerBound)
            new.replaceSubrange(start..<new.index(start, offsetBy: match.count), with: replacement)
        }
        text = new
    }
}
