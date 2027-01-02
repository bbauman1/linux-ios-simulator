import SwiftUI

/// Colors, insets and lines of single rows.
struct RowsPage: View {
    var body: some View {
        List {
            Section("Backgrounds") {
                Text("Usual")
                Text("Yellow").listRowBackground(Color.yellow)
                Text("Clear").listRowBackground(Color.clear)
                Text("Gradient").listRowBackground(LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing))
                Text("Own shape").listRowBackground(RoundedRectangle(cornerRadius: 10).fill(.green.opacity(0.4)).padding(.vertical, 4))
            }
            Section("Insets") {
                Color.teal.frame(height: 24).listRowInsets(EdgeInsets())
                Text("Leading 40").listRowInsets(EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 0))
                Text("Top 20").listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 4, trailing: 20))
            }
            Section("Lines") {
                Text("Hidden").listRowSeparator(.hidden)
                Text("Hidden above").listRowSeparator(.hidden, edges: .top)
                Text("Red").listRowSeparatorTint(.red)
                Label("With an icon", systemImage: "star")
                HStack { Image(systemName: "circle.fill").font(.largeTitle); Text("With a large symbol") }
                Text("Last")
            }
        }
    }
}

/// A list without its own background, as apps use for pictures and gradients behind it.
struct RowsBackdropPage: View {
    var body: some View {
        NavigationStack {
            List {
                Section { Text("One"); Text("Two").listRowBackground(Color.white.opacity(0.3)) } header: { Text("Header") } footer: { Text("A footer below the rows") }
                Section { Text("Three").listRowBackground(Rectangle().fill(.ultraThinMaterial)) }
            }
            .scrollContentBackground(.hidden)
            .background(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
            .navigationTitle("Backdrop")
        }
    }
}

struct SectionsPage: View {
    var body: some View {
        List {
            Section("Usual header") { Text("One"); Text("Two") }
            Section { Text("No header") }
            Section { Text("Increased") } header: { Text("Large header") }.headerProminence(.increased)
            Section { Text("As written") } header: { Text("Mixed Case header").textCase(nil) } footer: { Text("A footer with a longer text that needs more than one line on a phone") }
            Section { Text("Close to the next") }.listSectionSpacing(6)
            Section { Text("Close to the last") }.listSectionSpacing(.compact)
            Section { Text("No lines"); Text("around") }.listSectionSeparator(.hidden)
            Section { Text("End") }
        }
    }
}

struct DisclosurePage: View {
    @State private var isOpen = true
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            DisclosureGroup("Closed") { Text("Inside") }
            DisclosureGroup("Open", isExpanded: $isOpen) { Text("First"); Text("Second") }.accessibilityIdentifier("open")
            List {
                DisclosureGroup("Closed in a list") { Text("Inside") }
                DisclosureGroup("Open in a list", isExpanded: $isOpen) { Text("First"); Label("Second", systemImage: "leaf") }
                Text("After")
            }
        }
        .padding(.top)
        .safeAreaInset(edge: .bottom) { Button("Turn over") { isOpen.toggle() }.accessibilityIdentifier("turn") }
    }
}
