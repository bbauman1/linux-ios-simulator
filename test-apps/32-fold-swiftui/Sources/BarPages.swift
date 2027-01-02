import SwiftUI

private let symbols = ["star", "heart", "flag", "bell", "tag", "bolt", "leaf", "moon", "cloud", "book", "gift", "cart"]

struct ButtonsPage: View {
    let count: Int

    var body: some View {
        NavigationStack {
            Facts()
                .navigationTitle("Buttons").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        ForEach(symbols.prefix(count), id: \.self) { symbol in Button(symbol.capitalized, systemImage: symbol) {} }
                    }
                }
        }
    }
}

/// A page that was opened from another one, with a text button, a prominent one, a pinned one and some with priorities.
struct ButtonKindsPage: View {
    @State private var path = [1]

    var body: some View {
        NavigationStack(path: $path) {
            Text("First").navigationTitle("First")
                .navigationDestination(for: Int.self) { _ in
                    Facts()
                        .navigationTitle("Kinds").navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) { Button("Select") {} }
                            ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                            ToolbarItem(placement: .topBarPinnedTrailing) { Button("Pinned", systemImage: "pin") {} }
                            ToolbarItem(placement: .topBarTrailing) { Button("High", systemImage: "arrow.up") {} }.visibilityPriority(.high)
                            ToolbarSpacer(.fixed, placement: .topBarTrailing)
                            ToolbarItem(placement: .topBarTrailing) { Button("Low", systemImage: "arrow.down") {} }.visibilityPriority(.low)
                        }
                }
        }
    }
}

struct BottomPage: View {
    var body: some View {
        NavigationStack {
            Facts()
                .navigationTitle("Bottom").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { Button("Add", systemImage: "plus") {} }
                    ToolbarItemGroup(placement: .bottomBar) {
                        Button("Share", systemImage: "square.and.arrow.up") {}
                        Spacer()
                        Text("3 items")
                        Spacer()
                        Button("Delete", systemImage: "trash") {}
                    }
                }
        }
    }
}

struct TabsPage: View {
    let count: Int
    var buttons = 0

    var body: some View {
        TabView {
            ForEach(symbols.prefix(count), id: \.self) { symbol in
                Tab(symbol.capitalized, systemImage: symbol) {
                    if buttons == 0 { Facts() } else { ButtonsPage(count: buttons) }
                }
            }
        }
    }
}

struct SearchPage: View {
    @State private var text = ""

    var body: some View {
        NavigationStack { Rows().navigationTitle("Search").searchable(text: $text) }
    }
}
