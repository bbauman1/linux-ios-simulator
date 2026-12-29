import SwiftUI

@main
struct MenusApp: App {
    var body: some Scene {
        WindowGroup { MenusView() }
    }
}

/// A pull-down menu with sections, a submenu, a disabled and a destructive item, a picker shown as a pop-up button,
/// a context menu on a card, and a menu in the navigation bar.
struct MenusView: View {
    @State private var status = "None"
    @State private var sort = "Name"
    @State private var size = "Medium"

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                Text("Last action: \(status)").accessibilityIdentifier("status")
                HStack {
                    OptionsMenu(status: $status, sort: $sort)
                    Spacer()
                    Picker("Size", selection: $size) {
                        ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) }
                    }
                    .pickerStyle(.menu)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("size")
                    .onChange(of: size) { status = size }
                }
                Text("Hold me")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 200, height: 120)
                    .background(.teal, in: .rect(cornerRadius: 20))
                    .contentShape(.contextMenuPreview, .rect(cornerRadius: 20))
                    .contextMenu {
                        Button("Copy", systemImage: "doc.on.doc") { status = "Copy" }
                        Button("Share", systemImage: "square.and.arrow.up") { status = "Share" }
                        Button("Remove", systemImage: "trash", role: .destructive) { status = "Remove" }
                    }
                    .accessibilityIdentifier("card")
                    .frame(maxWidth: .infinity)
                    .padding(.top, 236)
                Spacer()
            }
            .padding(16)
            .navigationTitle("Menus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("More", systemImage: "ellipsis.circle") {
                        Button("Select", systemImage: "checkmark.circle") { status = "Select" }
                        Button("Scan", systemImage: "doc.viewfinder") { status = "Scan" }
                    }
                    .accessibilityIdentifier("more")
                }
            }
        }
    }
}

struct OptionsMenu: View {
    @Binding var status: String
    @Binding var sort: String

    var body: some View {
        Menu("Options") {
            Section {
                Button("Rename", systemImage: "pencil") { status = "Rename" }
                Button("Duplicate", systemImage: "plus.square.on.square") { status = "Duplicate" }
                Button("Move", systemImage: "folder") { status = "Move" }.disabled(true)
            }
            Menu("Sort By", systemImage: "arrow.up.arrow.down") {
                Picker("Sort By", selection: $sort) {
                    ForEach(["Name", "Date", "Size"], id: \.self) { Text($0) }
                }
            }
            Section {
                Button("Delete", systemImage: "trash", role: .destructive) { status = "Delete" }
            }
        }
        .buttonStyle(.borderedProminent)
        .accessibilityIdentifier("options")
        .onChange(of: sort) { status = "Sort by \(sort)" }
    }
}
