// The order in which `onChange`, `onAppear`, `onDisappear` and `task` run after an update.
//
// Measured with the page `order` of test-apps/18-details-swiftui, the same on iOS 18.0 and 27.2 but for tasks: changes come first, then
// appearances, and what goes away hears of it last, when the changes that these made are through. Within each kind the views made
// last come first, so the last of two siblings is before the first, and both are before what is around them. But a part of the
// tree that can be exchanged, such as content with an `id`, comes after everything outside of it, and so do its siblings.
// That the same holds for `if`, `ForEach`, readers, tabs and the pages of a navigation stack is a guess.

enum LifecycleKind { case change, appearance, disappearance }
struct LifecycleEvent {
    weak var node: Node?
    let id: Int, kind: LifecycleKind, action: () -> Void
}
extension Node {
    /// Whether some of the views that this hands to the container around it can come and go. Containers end the search.
    fileprivate var handsOutParts: Bool {
        isExchangeable || !isContainer && children.contains { $0.handsOutParts }
    }
}

@MainActor struct LifecycleOrder {
    private var levels: [ObjectIdentifier: Int] = [:], parts: [ObjectIdentifier: Bool] = [:]
    /// How many exchangeable parts a node is in.
    private mutating func level(_ node: Node?) -> Int {
        guard let node else { return 0 }
        let key = ObjectIdentifier(node)
        if let known = levels[key] { return known }
        var level = level(node.parent)
        if let parent = node.parent {
            if parent.isExchangeable {
                level += 1
            } else if parent.isList {
                let list = ObjectIdentifier(parent)
                if parts[list] == nil { parts[list] = parent.handsOutParts }
                if parts[list] == true { level += 1 }
            }
        }
        levels[key] = level
        return level
    }
    mutating func sort(_ events: [LifecycleEvent]) -> [LifecycleEvent] {
        guard events.count > 1 else { return events }
        return events.map { ($0, level($0.node)) }.sorted { $0.1 != $1.1 ? $0.1 < $1.1 : $0.0.id > $1.0.id }.map(\.0)
    }
}
