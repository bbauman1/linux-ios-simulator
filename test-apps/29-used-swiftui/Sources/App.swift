import SwiftUI

/// What open source apps call most, as far as no other test app uses it. The page comes from the launch argument `-page <name>`.
@main struct UsedApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "rows"
    var body: some Scene {
        WindowGroup {
            switch page {
            case "rows": RowsPage().listStyle(.insetGrouped)
            case "rows-plain": RowsPage().listStyle(.plain)
            case "rows-backdrop": RowsBackdropPage()
            case "sections": SectionsPage()
            case "sections-plain": SectionsPage().listStyle(.plain)
            case "disclosure": DisclosurePage()
            case "gestures": GesturesPage()
            case "gestures-nested": NestedGesturesPage()
            case "gestures-scroll": ScrolledGesturesPage()
            case "scroll-to": ScrollToPage()
            case "scroll-to-list": ScrollToListPage()
            case "scroll-position": ScrollPositionPage()
            case "scroll-geometry": ScrollGeometryPage()
            case "scroll-options": ScrollOptionsPage()
            case "scroll-keyboard": ScrollKeyboardPage()
            case "pages": PagesPage()
            case "filters": FiltersPage()
            case "unavailable": UnavailablePage(kind: 0)
            case "unavailable-search": UnavailablePage(kind: 1)
            case "redacted": RedactedPage()
            case "editors": EditorsPage()
            case "links": LinksPage()
            case "variants": VariantsPage()
            case "type-sizes": TypeSizesPage()
            case "old-bar": OldBarPage(mode: .large)
            case "old-bar-inline": OldBarPage(mode: .inline)
            case "bar-colors": BarColorsPage()
            case "scheme": SchemePage()
            case "sheet-clear": SheetPage(kind: 0)
            case "sheet-color": SheetPage(kind: 1)
            case "sheet-beside": SheetPage(kind: 2)
            case "questions": QuestionsPage()
            case "menus": MenusPage()
            case "changes": ChangesPage()
            case "taps-more": MoreTapsPage()
            case "presses": PressesPage()
            case "masks": MasksPage()
            case "row-heights": RowHeightsPage()
            case "row-heights-plain": RowHeightsPage().listStyle(.plain)
            case "weights": WeightsPage()
            case "fills": FillsPage()
            case "handed": HandedPage()
            case "handed-off": HandedOffPage()
            default: Text("No such page")
            }
        }
    }
}

/// What happened, in order. It is also the accessibility label of a text, so that the captured tree holds it.
final class EventLog: ObservableObject {
    @Published private(set) var lines: [String] = []
    func add(_ line: String) { lines.append(line) }
}
struct LogText: View {
    @ObservedObject var log: EventLog
    var body: some View {
        Text(log.lines.isEmpty ? "nothing" : log.lines.joined(separator: "\n")).font(.system(size: 11).monospacedDigit())
            .accessibilityIdentifier("log")
    }
}
func short(_ value: CGFloat) -> String { String(Int(value.rounded())) }
func short(_ size: CGSize) -> String { "\(short(size.width)),\(short(size.height))" }
func short(_ point: CGPoint) -> String { "\(short(point.x)),\(short(point.y))" }
func short(_ rect: CGRect) -> String { "\(short(rect.origin)) \(short(rect.size))" }
