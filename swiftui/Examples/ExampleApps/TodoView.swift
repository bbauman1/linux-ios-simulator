import SwiftUI

public struct TodoItem: Identifiable, Hashable {
    public let id: Int
    public var title: String
    public var isDone = false
}

@Observable
public final class TodoStore {
    public var items = [TodoItem(id: 1, title: "Buy milk"), TodoItem(id: 2, title: "Walk the dog"), TodoItem(id: 3, title: "Write tests", isDone: true)]
    public var remaining: Int { items.filter { !$0.isDone }.count }
    public init() {}
    public func add(_ title: String) { items.append(TodoItem(id: (items.map(\.id).max() ?? 0) + 1, title: title)) }
}

/// A list with adding, toggling, deleting, pushed details, a sheet and an alert.
public struct TodoView: View {
    @State private var store = TodoStore()
    @State private var isAdding = false
    @State private var isConfirming = false
    public init() {}

    public var body: some View {
        NavigationStack {
            List {
                Section("Tasks") {
                    ForEach($store.items) { $item in
                        NavigationLink(value: item.id) {
                            HStack {
                                Text(item.title).strikethrough(item.isDone)
                                Spacer()
                                if item.isDone { Image(systemName: "checkmark").accessibilityIdentifier("done-\(item.id)") }
                            }
                        }
                    }
                    .onDelete { store.items.remove(atOffsets: $0) }
                }
                Section {
                    Text("\(store.remaining) left").accessibilityIdentifier("remaining")
                    Button("Clear all", role: .destructive) { isConfirming = true }
                } footer: {
                    Text("Swipe a task to delete it.")
                }
            }
            .navigationTitle("To do")
            .navigationDestination(for: Int.self) { id in
                if let index = store.items.firstIndex(where: { $0.id == id }) { TodoDetail(item: $store.items[index]) }
            }
            .toolbar { ToolbarItem(placement: .primaryAction) { Button("Add") { isAdding = true } } }
        }
        .sheet(isPresented: $isAdding) { AddTodo().environment(store) }
        .alert("Clear all tasks?", isPresented: $isConfirming) {
            Button("Clear", role: .destructive) { store.items.removeAll() }
            Button("Cancel", role: .cancel) {}
        }
    }
}

struct TodoDetail: View {
    @Binding var item: TodoItem
    var body: some View {
        Form {
            TextField("Title", text: $item.title).accessibilityIdentifier("titleField")
            Toggle("Done", isOn: $item.isDone).accessibilityIdentifier("doneToggle")
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddTodo: View {
    @Environment(TodoStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @FocusState private var isFocused: Bool
    var body: some View {
        VStack(spacing: 20) {
            TextField("New task", text: $title).focused($isFocused).accessibilityIdentifier("newTask")
            Button("Save") { store.add(title); dismiss() }.disabled(title.isEmpty)
        }
        .padding()
        .onAppear { isFocused = true }
    }
}
