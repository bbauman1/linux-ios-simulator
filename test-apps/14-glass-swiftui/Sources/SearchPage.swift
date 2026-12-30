import SwiftUI

/// Search in a page of its own, without a tab bar.
struct FindPage: View {
    var body: some View { SearchableStripes(title: "Find") }
}

/// Search in an ordinary tab, and the field that a search tab opens.
struct SearchPage: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { SearchableStripes(title: "Home") }
            Tab("Library", systemImage: "books.vertical") { ScrollingStripes(title: "Library") }
            Tab(role: .search) { SearchableStripes(title: "Everything") }
        }
    }
}

/// A search tab for a field that belongs to the whole tab view, which may turn the tab bar into the field.
struct ExpandPage: View {
    @State private var query = ""

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { ScrollingStripes(title: "Home") }
            Tab("Library", systemImage: "books.vertical") { ScrollingStripes(title: "Library") }
            Tab(role: .search) {
                NavigationStack {
                    ScrollView {
                        Text(query.isEmpty ? "All stripes" : "With \(query)").accessibilityIdentifier("result").padding()
                        Stripes(count: 40, containing: query)
                    }
                    .navigationTitle("Everything")
                    .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        .searchable(text: $query, prompt: "Find a stripe")
        .tabViewSearchActivation(.searchTabSelection)
    }
}

/// Stripes whose number contains what is typed.
struct SearchableStripes: View {
    let title: String
    @State private var query = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(query.isEmpty ? "All stripes" : "With \(query)").accessibilityIdentifier("result").padding()
                Stripes(count: 40, containing: query)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Find a stripe")
        }
    }
}
