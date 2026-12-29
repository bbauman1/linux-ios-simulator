import SwiftUI

struct Folder: Identifiable {
    let id: String
    let names: [String]

    static let all = [
        Folder(id: "Fruit", names: ["Apple", "Banana", "Cherry"]),
        Folder(id: "Vegetables", names: ["Carrot", "Leek"]),
        Folder(id: "Drinks", names: ["Coffee", "Tea", "Water"]),
    ]
}

/// A list whose folders open and close.
struct OutlinePage: View {
    @State private var open: Set<String> = ["Fruit"]

    var body: some View {
        List(Folder.all) { folder in
            DisclosureGroup(isExpanded: isOpen(folder.id)) {
                ForEach(folder.names, id: \.self) { Text($0).accessibilityIdentifier("row-\($0)") }
            } label: {
                Text(folder.id).accessibilityIdentifier("row-\(folder.id)")
            }
        }
        .navigationTitle("Outline")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func isOpen(_ id: String) -> Binding<Bool> {
        Binding { open.contains(id) } set: { if $0 { open.insert(id) } else { open.remove(id) } }
    }
}
