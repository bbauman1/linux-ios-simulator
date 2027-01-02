import SwiftUI
import UIKit

// UIKit text in SwiftUI gets the height that it needs at the width it was given,
// also once it has grown, if it accepts less width than its one line takes.
let long = String(repeating: "A sentence that is too long for one line of the page. ", count: 6)
final class Page: ObservableObject { @Published var text = "Short" }
final class Views { var editor: UITextView?, label: UILabel?, line: UILabel? }
@MainActor let page = Page()
@MainActor let views = Views()

struct Editor: UIViewRepresentable {
    func makeUIView(context: Context) -> UITextView {
        let v = UITextView(); v.isScrollEnabled = false; v.font = .systemFont(ofSize: 17)
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        views.editor = v; return v
    }
    func updateUIView(_ v: UITextView, context: Context) {}
}
struct Label: UIViewRepresentable {
    let text: String, lines: Int
    func makeUIView(context: Context) -> UILabel {
        let v = UILabel(); v.numberOfLines = lines
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        if lines == 0 { views.label = v } else { views.line = v }
        return v
    }
    func updateUIView(_ v: UILabel, context: Context) { v.text = text }
}
struct Root: View {
    @ObservedObject var page: Page
    var body: some View {
        ScrollView { VStack {
            Editor().frame(minHeight: 60).fixedSize(horizontal: false, vertical: true)
            Label(text: page.text, lines: 0).fixedSize(horizontal: false, vertical: true)
            Label(text: page.text, lines: 1).fixedSize(horizontal: false, vertical: true)
        } }.task { await check() }
    }
}
@MainActor func check() async {
    var failures = 0
    func expect(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED", what) } }
    try? await Task.sleep(nanoseconds: 400_000_000)
    guard let editor = views.editor, let label = views.label, let line = views.line else { print("FAILED no views"); exit(1) }
    let one = label.frame.height
    expect(editor.frame.height == 60, "short editor \(editor.frame)")
    expect(one > 15 && one < 30, "short label \(label.frame)")
    editor.text = long; page.text = long
    try? await Task.sleep(nanoseconds: 400_000_000)
    expect(editor.frame.width <= editor.window!.bounds.width && editor.frame.height > 100, "grown editor \(editor.frame)")
    expect(abs(editor.frame.height - editor.sizeThatFits(CGSize(width: editor.frame.width, height: .greatestFiniteMagnitude)).height) < 1, "editor shows all its text \(editor.frame)")
    expect(label.frame.width <= label.window!.bounds.width && label.frame.height > one * 3, "grown label \(label.frame)")
    expect(abs(line.frame.height - one) < 1, "label of one line \(line.frame)")
    print(failures == 0 ? "wrapped text: passed" : "wrapped text: \(failures) failed"); exit(failures == 0 ? 0 : 1)
}
@main struct Tests: App { var body: some Scene { WindowGroup { Root(page: page) } } }
