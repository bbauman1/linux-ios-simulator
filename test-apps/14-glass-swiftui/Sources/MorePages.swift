import SwiftUI

/// Wide symbols, each alone on its glass, in the top bar and at the bottom: how wide the glass gets.
struct WideSymbolsPage: View {
    @State private var set = 0
    private let sets = [["eye.fill", "person.3.fill", "house", "rectangle.split.3x1", "bed.double.fill"],
                        ["gearshape.2.fill", "arrow.left.arrow.right", "ellipsis.bubble", "book.fill", "cloud.sun.fill"]]

    var body: some View {
        NavigationStack {
            Button("Next symbols") { set = 1 - set }
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.55, green: 0.6, blue: 0.7))
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { symbol(0) }
                    ToolbarItem(placement: .topBarTrailing) { symbol(1) }
                    ToolbarItem(placement: .bottomBar) { symbol(2) }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) { symbol(3) }
                    ToolbarSpacer(.flexible, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) { symbol(4) }
                }
        }
    }
    private func symbol(_ i: Int) -> some View { Button(sets[set][i], systemImage: sets[set][i]) {} }
}

/// Buttons with labels of several lines: which shape they get by themselves.
struct TallButtonsPage: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                row { $0.buttonStyle(.glass) }
                row { $0.buttonStyle(.glassProminent) }
                row { $0.buttonStyle(.bordered) }
                row { $0.buttonStyle(.borderedProminent) }
                row { $0.buttonStyle(.glass).controlSize(.large) }
            }.padding(12)
        }
        .background(Color(red: 0.55, green: 0.6, blue: 0.7))
    }
    private func row(_ style: @escaping (AnyView) -> some View) -> some View {
        HStack(spacing: 12) {
            ForEach(1..<4) { lines in
                style(AnyView(Button {} label: {
                    VStack(alignment: .leading) { ForEach(0..<lines, id: \.self) { Text("Line \($0)") } }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, lines == 3 ? 8 : 0)
                }))
            }
        }
    }
}

/// A tab bar and a navigation bar with a scheme of their own, in an app with a tint.
struct SchemeTintPage: View {
    var body: some View {
        TabView {
            Tab("Dark", systemImage: "moon") { page("Dark").toolbarColorScheme(.dark, for: .navigationBar, .tabBar) }
            Tab("Light", systemImage: "sun.max") { page("Light").toolbarColorScheme(.light, for: .navigationBar, .tabBar) }
            Tab("Plain", systemImage: "circle") { page("Plain") }
        }
        .tint(.orange)
    }
    private func page(_ title: String) -> some View {
        NavigationStack {
            Color(red: 0.35, green: 0.3, blue: 0.5).ignoresSafeArea().navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Star", systemImage: "star") {} }
                    ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) {} }
                }
        }
    }
}

/// Filled buttons in a bar with tints from orange to yellow and some others: where their labels turn from white to black.
struct BetweenTintsPage: View {
    @State private var tint = 0
    private let tints: [Color] = [Color(red: 1, green: 0.62, blue: 0), Color(red: 1, green: 0.68, blue: 0), Color(red: 1, green: 0.74, blue: 0), Color(red: 0.3, green: 0.85, blue: 0.4),
                                  Color(red: 0.4, green: 0.8, blue: 1), Color(white: 0.7), Color(white: 0.8)]

    var body: some View {
        NavigationStack {
            Button("Next tint") { tint = (tint + 1) % tints.count }
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 0.55, green: 0.6, blue: 0.7))
                .navigationTitle("Tint \(tint)").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Save") {}.buttonStyle(.glassProminent) }
                    ToolbarItem(placement: .confirmationAction) { Button(role: .confirm) {} }
                }
        }
        .tint(tints[tint])
    }
}
