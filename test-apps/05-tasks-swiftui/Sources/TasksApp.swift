import SwiftUI

@main
struct TasksApp: App {
    @State private var store = TaskStore()

    var body: some Scene {
        WindowGroup {
            TaskListView().environment(store)
        }
    }
}

struct TaskListView: View {
    @Environment(TaskStore.self) private var store
    @State private var filter = TaskFilter.all
    @State private var isAdding = false

    var body: some View {
        let visible = store.tasks.filter(filter.includes)
        NavigationStack {
            VStack(spacing: 8) {
                Picker("Filter", selection: $filter) {
                    ForEach(TaskFilter.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .accessibilityIdentifier("filter")
                List {
                    ForEach(visible) { task in
                        Button {
                            withAnimation { store.toggle(id: task.id) }
                        } label: {
                            TaskRow(title: task.title, notes: task.notes, isHigh: task.priority == .high, isDone: task.isDone)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("task-\(task.id)")
                        .swipeActions {
                            Button("Delete", role: .destructive) { store.remove(id: task.id) }
                        }
                    }
                }
                .listStyle(.plain)
                .overlay {
                    if visible.isEmpty {
                        Text("No tasks")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("empty")
                    }
                }
            }
            .navigationTitle("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add", systemImage: "plus") { isAdding = true }.accessibilityIdentifier("add")
                }
            }
            .sheet(isPresented: $isAdding) { TaskEditorView() }
        }
    }
}

struct TaskRow: View {
    let title: String
    let notes: String
    let isHigh: Bool
    let isDone: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                .imageScale(.large)
                .foregroundStyle(.tint)
            VStack(alignment: .leading) {
                Text(title).strikethrough(isDone).foregroundStyle(isDone ? .secondary : .primary)
                if !notes.isEmpty {
                    Text(notes).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if isHigh {
                Text("High").foregroundStyle(.red)
            }
        }
        .contentShape(.rect)
    }
}

struct TaskEditorView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""
    @State private var priority = TaskItem.Priority.normal

    var body: some View {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
        NavigationStack {
            VStack(spacing: 16) {
                TextField("Title", text: $title).accessibilityIdentifier("title")
                TextField("Notes", text: $notes).accessibilityIdentifier("notes")
                Picker("Priority", selection: $priority) {
                    ForEach(TaskItem.Priority.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                Spacer()
            }
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .padding(16)
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.add(title: trimmedTitle, notes: notes, priority: priority)
                        dismiss()
                    }
                    .disabled(trimmedTitle.isEmpty)
                    .accessibilityIdentifier("save")
                }
            }
        }
    }
}
