import SwiftUI

/// A bar at the bottom of a page, with grouped buttons. "Select" swaps its items for others.
struct ToolbarPage: View {
    @State private var isSelecting = false

    var body: some View {
        NavigationStack {
            ScrollView { Stripes(count: 40) }
                .navigationTitle("Toolbar")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    if isSelecting {
                        ToolbarItem(placement: .bottomBar) { Button("Delete", systemImage: "trash") {} }
                        ToolbarSpacer(.flexible, placement: .bottomBar)
                        ToolbarItem(placement: .bottomBar) { Text("2 selected").accessibilityIdentifier("status") }
                        ToolbarSpacer(.flexible, placement: .bottomBar)
                        ToolbarItem(placement: .bottomBar) { Button("Done") { isSelecting = false }.buttonStyle(.glassProminent) }
                    } else {
                        ToolbarItemGroup(placement: .bottomBar) {
                            Button("Like", systemImage: "heart") {}
                            Button("Share", systemImage: "square.and.arrow.up") {}
                        }
                        ToolbarSpacer(.flexible, placement: .bottomBar)
                        ToolbarItem(placement: .bottomBar) { Button("Select") { isSelecting = true } }
                        ToolbarSpacer(.fixed, placement: .bottomBar)
                        ToolbarItem(placement: .bottomBar) { Button("New", systemImage: "square.and.pencil") {} }
                    }
                }
        }
    }
}
