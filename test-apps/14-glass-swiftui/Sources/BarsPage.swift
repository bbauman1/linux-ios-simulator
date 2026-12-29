import SwiftUI

/// A tab bar with a search tab, an accessory above it, and grouped bar buttons, all over scrolling stripes.
/// The tab bar shrinks when the page scrolls down.
struct BarsPage: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { ScrollingStripes(title: "Home") }
            Tab("Library", systemImage: "books.vertical") { ScrollingStripes(title: "Library") }
            Tab(role: .search) { ScrollingStripes(title: "Search") }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory {
            Text("Now playing").frame(maxWidth: .infinity).accessibilityIdentifier("accessory")
        }
    }
}

struct ScrollingStripes: View {
    let title: String

    var body: some View {
        NavigationStack {
            ScrollView { Stripes(count: 40) }
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button("Like", systemImage: "heart") {}
                        Button("Share", systemImage: "square.and.arrow.up") {}
                    }
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") {}.buttonStyle(.glassProminent)
                    }
                }
        }
    }
}
