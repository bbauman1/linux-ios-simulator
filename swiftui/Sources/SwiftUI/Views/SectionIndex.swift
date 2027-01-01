import Foundation

// The letters at the side of a list that jump to its sections.

struct SectionIndexEntry: Equatable { let group: Int, label: Text }
struct SectionIndexKey: PreferenceKey {
    static var defaultValue: [SectionIndexEntry] { [] }
    static func reduce(value: inout [SectionIndexEntry], nextValue: () -> [SectionIndexEntry]) { value += nextValue() }
}
private struct IndexVisibilityKey: EnvironmentKey { static var defaultValue: Visibility { .automatic } }
extension EnvironmentValues { var sectionIndexVisibility: Visibility { get { self[IndexVisibilityKey.self] } set { self[IndexVisibilityKey.self] = newValue } } }
extension View {
    /// What stands for the section in the index at the side of the list.
    nonisolated public func sectionIndexLabel(_ label: Text?) -> some View { trait { $0.list.indexLabel = label } }
    @_disfavoredOverload nonisolated public func sectionIndexLabel(_ label: String?) -> some View { sectionIndexLabel(label.map { Text(verbatim: $0) }) }
    nonisolated public func listSectionIndexVisibility(_ visibility: Visibility) -> some View { environment(\.sectionIndexVisibility, visibility) }
}
/// Marks where a section starts.
struct SectionStart: View {
    let group: Int, places: ScrollPlaces
    var body: some View { Color.clear.frame(height: 0).modifyItems { ScrollPlaceItem($0, id: $1, env: $2, places: places, key: group) } }
}
/// Beside a list, over its end.
struct SectionIndexModifier: ViewModifier {
    let places: ScrollPlaces
    @State private var entries: [SectionIndexEntry] = []
    @State private var last: Int?
    @Environment(\.sectionIndexVisibility) private var visibility
    func body(content: Content) -> some View {
        content.observePreference(SectionIndexKey.self) { if entries != $0 { entries = $0 } }
            .overlay(alignment: .trailing) { if visibility != .hidden, !entries.isEmpty { GeometryReader { index($0.size.height) }.frame(width: Self.width) } }
    }
    /// Measured in UIKit on iOS 18.
    static let width: CGFloat = 15, line: CGFloat = 41 / 3
    /// The entries that fit, with nil for a dot: letters and dots in turn, with the first and the last letter.
    static func shown(_ count: Int, in height: CGFloat) -> [Int?] {
        let room = max(1, Int(height / line))
        if count <= room { return (0..<count).map { $0 } }
        let letters = max(2, (room + 1) / 2)
        return (0..<letters).flatMap { ($0 > 0 ? [nil] : []) + [Int((Double($0 * (count - 1)) / Double(letters - 1)).rounded())] as [Int?] }
    }
    private func index(_ height: CGFloat) -> some View {
        let shown = Self.shown(entries.count, in: height), length = CGFloat(shown.count) * Self.line, top = ((height - length) / 2).rounded(.down)
        return VStack(spacing: 0) {
            ForEach(Array(shown.enumerated()), id: \.offset) { _, entry in
                (entry.map { entries[$0].label } ?? Text(verbatim: "\u{2022}")).font(.system(size: 11, weight: .semibold)).lineLimit(1).fixedSize().frame(width: Self.width, height: Self.line)
            }
        }
        .foregroundStyle(TintShapeStyle())
        .padding(.top, top).frame(width: Self.width, height: height, alignment: .top)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            let at = min(max(Int((value.location.y - top) / max(length, 1) * CGFloat(entries.count)), 0), entries.count - 1)
            if at != last { last = at; places.scroll(to: entries[at].group, .top) }
        }.onEnded { _ in last = nil })
        .accessibilityElement(children: .ignore).accessibilityLabel(Text(verbatim: "Section index"))
    }
}
