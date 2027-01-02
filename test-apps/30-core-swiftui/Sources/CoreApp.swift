import SwiftUI

/// Pages that print what SwiftUI's core does: places, sizes, and which views it updates in which order.
/// The answers are texts, so the accessibility trees hold them exactly.
@main
struct CoreApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "places"

    var body: some Scene {
        WindowGroup {
            switch page {
            case "updates": UpdatesPage()
            case "identity": IdentityPage()
            case "scaled": ScaledPage()
            case "nested": NestedPage()
            case "wrapped": WrappedPage()
            case "grids": GridsPage()
            case "grids-words": GridsPage(which: 1)
            case "grid-texts": GridTextsPage()
            case "labels": LabelsPage()
            case "list-widths": ListWidthsPage()
            case "grid-spans": GridSpansPage()
            case "list-behind": ListBehindPage()
            case "keyboard-fills": KeyboardFillsPage(mode: UserDefaults.standard.string(forKey: "mode") ?? "style")
            default: PlacesPage()
            }
        }
    }
}

@MainActor
final class Notes {
    static let shared = Notes()
    private(set) var lines: [String] = []
    func add(_ text: String) { if lines.count < 70 { lines.append(text) } }
    /// Counts a body that runs.
    static func body(_ name: String) { shared.add("body \(name)") }
}

/// Shows the notes taken so far, but only when asked, so that showing them doesn't add to them.
struct NotesView: View {
    @State private var shown: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Button("Show") { shown = Notes.shared.lines }
            ForEach(Array(shown.enumerated()), id: \.offset) { Text("\($0.offset + 1) \($0.element)").font(.system(size: 9)).frame(height: 10) }
        }
    }
}

func short(_ r: CGRect) -> String { [r.minX, r.minY, r.width, r.height].map { String(format: "%.1f", $0) }.joined(separator: " ") }
func short(_ s: CGSize) -> String { String(format: "%.1f %.1f", s.width, s.height) }
