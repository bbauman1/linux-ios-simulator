import Foundation

struct TaskItem: Codable, Identifiable, Hashable {
    enum Priority: String, Codable, CaseIterable {
        case low = "Low", normal = "Normal", high = "High"
    }

    let id: Int
    var title: String
    var notes: String
    var priority: Priority
    var isDone = false
}

enum TaskFilter: String, CaseIterable {
    case all = "All", active = "Active", done = "Done"

    func includes(_ task: TaskItem) -> Bool {
        switch self {
        case .all: true
        case .active: !task.isDone
        case .done: task.isDone
        }
    }
}

/// Saves tasks as JSON in the Documents folder and announces changes through NotificationCenter.
final class TaskStore {
    static let didChange = Notification.Name("TaskStoreDidChange")

    private(set) var tasks: [TaskItem] = []
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("tasks.json")

    init() {
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode([TaskItem].self, from: data) {
            tasks = saved
        }
    }

    func add(title: String, notes: String, priority: TaskItem.Priority) {
        let id = (tasks.map(\.id).max() ?? 0) + 1
        tasks.append(TaskItem(id: id, title: title, notes: notes, priority: priority))
        save()
    }

    func toggle(id: TaskItem.ID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        tasks[index].isDone.toggle()
        save()
    }

    func remove(id: TaskItem.ID) {
        tasks.removeAll { $0.id == id }
        save()
    }

    private func save() {
        do {
            try JSONEncoder().encode(tasks).write(to: file, options: .atomic)
        } catch {
            assertionFailure("Could not save tasks: \(error)")
        }
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}
