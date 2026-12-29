import SwiftUI

@main
struct SheetsApp: App {
    var body: some Scene {
        WindowGroup { SheetsView() }
    }
}

/// One button per kind of presentation. The label shows what the last one returned.
struct SheetsView: View {
    @State private var status = "Nothing yet"
    @State private var showsSheet = false
    @State private var showsResizable = false
    @State private var detent = PresentationDetent.medium
    @State private var showsCover = false
    @State private var showsAlert = false
    @State private var showsPrompt = false
    @State private var showsChoices = false
    @State private var showsPopover = false
    @State private var folder = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Result: \(status)").accessibilityIdentifier("status")
                WideButton(title: "Sheet", id: "sheet") { showsSheet = true }
                    .sheet(isPresented: $showsSheet) { PageView(name: "Sheet") { status = "Sheet closed" } }
                WideButton(title: "Resizable sheet", id: "detents") { showsResizable = true }
                    .sheet(isPresented: $showsResizable) {
                        PageView(name: "Resizable") { status = "Resizable closed" }
                            .presentationDetents([.height(200), .medium, .large], selection: $detent)
                            .presentationDragIndicator(.visible)
                    }
                WideButton(title: "Full screen", id: "cover") { showsCover = true }
                    .fullScreenCover(isPresented: $showsCover) { PageView(name: "Full screen") { status = "Full screen closed" } }
                WideButton(title: "Alert", id: "alert") { showsAlert = true }
                    .alert("Delete photo?", isPresented: $showsAlert) {
                        Button("Cancel", role: .cancel) { status = "Cancel" }
                        Button("Delete", role: .destructive) { status = "Delete" }
                    } message: {
                        Text("This cannot be undone.")
                    }
                WideButton(title: "Alert with text", id: "prompt") { showsPrompt = true }
                    .alert("New Folder", isPresented: $showsPrompt) {
                        TextField("Name", text: $folder).autocorrectionDisabled()
                        Button("Cancel", role: .cancel) { status = "Cancel" }
                        Button("Save") { status = folder }
                    } message: {
                        Text("Enter a name.")
                    }
                WideButton(title: "Choices", id: "choices") { showsChoices = true }
                    .confirmationDialog("Photo", isPresented: $showsChoices, titleVisibility: .visible) {
                        Button("Save") { status = "Save" }
                        Button("Share") { status = "Share" }
                        Button("Delete", role: .destructive) { status = "Delete" }
                        Button("Cancel", role: .cancel) { status = "Cancel" }
                    } message: {
                        Text("Choose an action.")
                    }
                WideButton(title: "Popover", id: "popover") { showsPopover = true }
                    .popover(isPresented: $showsPopover) {
                        Text("A small note")
                            .frame(width: 200, height: 80)
                            .accessibilityIdentifier("note")
                            .presentationCompactAdaptation(.popover)
                    }
                Spacer()
            }
            .padding(16)
            .navigationTitle("Sheets")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct WideButton: View {
    let title: String
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) { Text(title).frame(maxWidth: .infinity, minHeight: 30) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier(id)
    }
}

struct PageView: View {
    @Environment(\.dismiss) private var dismiss
    let name: String
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            Text("\(name) content")
                .accessibilityIdentifier("content")
                .padding(.top, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .navigationTitle(name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            onClose()
                            dismiss()
                        }
                        .accessibilityIdentifier("done")
                    }
                }
        }
    }
}
