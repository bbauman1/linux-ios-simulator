import SwiftUI

/// What opens over a page. The flow taps Open.
struct OverPage: View {
    let kind: String
    @State private var isOpen = false

    private func isShown(_ kinds: String...) -> Binding<Bool> { Binding { isOpen && kinds.contains(kind) } set: { isOpen = $0 } }

    var body: some View {
        NavigationStack {
            VStack {
                if kind == "menu" {
                    Menu("Open") {
                        ForEach(1..<6) { number in Button("Action \(number)", systemImage: "\(number).circle") {} }
                    }
                    .accessibilityIdentifier("open")
                } else {
                    Button("Open") { isOpen = true }.accessibilityIdentifier("open")
                        .popover(isPresented: isShown("popover")) { Text("A popover with a line of text").padding().frame(width: 240, height: 160) }
                        .confirmationDialog("A question", isPresented: isShown("dialog"), titleVisibility: .visible) {
                            Button("Keep") {}
                            Button("Delete", role: .destructive) {}
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.green.opacity(0.2))
            .navigationTitle("Over").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Star", systemImage: "star") {} } }
        }
        .sheet(isPresented: isShown("sheet", "sheet-medium")) { SheetContent().presentationDetents(kind == "sheet" ? [.large] : [.medium]) }
        .fullScreenCover(isPresented: isShown("cover")) { SheetContent() }
        .alert("An alert", isPresented: isShown("alert")) {
            Button("Cancel", role: .cancel) {}
            Button("OK") {}
        } message: { Text("It says something in one line.") }
    }
}

private struct SheetContent: View {
    var body: some View {
        NavigationStack {
            Facts(name: "sheet")
                .navigationTitle("Sheet").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") {} }
                    ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                }
        }
    }
}

struct SplitPage: View {
    @State private var chosen: Int? = 2

    var body: some View {
        NavigationSplitView {
            List(1..<31, selection: $chosen) { Text("Row \($0)") }.navigationTitle("List")
        } detail: {
            Facts(name: "detail").navigationTitle("Detail").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Star", systemImage: "star") {} } }
        }
    }
}

struct ThreeColumnsPage: View {
    @State private var visibility = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $visibility) {
            Facts(name: "sidebar").navigationTitle("Sidebar")
        } content: {
            Facts(name: "content").navigationTitle("Content")
        } detail: {
            Facts(name: "detail").navigationTitle("Detail")
        }
    }
}

struct ArrangePage: View {
    let overlay: Bool

    var body: some View {
        if overlay {
            arrangement.arrangementViewStyle(.overlay)
        } else {
            arrangement.arrangementViewStyle(.split)
        }
    }

    private var arrangement: some View {
        ArrangementView {
            Pane(name: "primary")
        } secondary: {
            Pane(name: "secondary")
        }
    }
}

private struct Pane: View {
    let name: String
    @Environment(\.splitArrangementAxis) private var axis
    @Environment(\.overlayArrangementZIndex) private var index

    var body: some View {
        VStack {
            Text("axis \(axis == .horizontal ? "horizontal" : axis == .vertical ? "vertical" : "none"), index \(index)")
            Facts(name: name)
        }
        .frame(maxWidth: name == "primary" ? 320 : .infinity)
        .background(name == "primary" ? Color.orange.opacity(0.4) : Color.purple.opacity(0.2))
    }
}
