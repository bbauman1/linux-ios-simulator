import Foundation

// Groups of contacts, in a file beside the book. A group can hold others.

open class CNGroup: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
    public let identifier: String
    open internal(set) var name: String
    public override init() { identifier = UUID().uuidString; name = "" }
    init(_ identifier: String, _ name: String) { self.identifier = identifier; self.name = name }
    open func copy(with zone: NSZone? = nil) -> Any { CNGroup(identifier, name) }
    open func mutableCopy(with zone: NSZone? = nil) -> Any { CNMutableGroup(identifier, name) }
    open override func copy() -> Any { copy(with: nil) }
    open override func mutableCopy() -> Any { mutableCopy(with: nil) }
    open override func isEqual(_ object: Any?) -> Bool { (object as? CNGroup).map { $0.identifier == identifier && $0.name == name } ?? false }
    open override var hash: Int { identifier.hashValue }

    private class func matching(_ test: @escaping (CNGroup) -> Bool) -> NSPredicate { NSPredicate { object, _ in (object as? CNGroup).map(test) ?? false } }
    public class func predicateForGroups(withIdentifiers identifiers: [String]) -> NSPredicate { matching { identifiers.contains($0.identifier) } }
    public class func predicateForGroupsInContainer(withIdentifier identifier: String) -> NSPredicate { matching { _ in identifier == CNContainer.local.identifier } }
    public class func predicateForSubgroupsInGroup(withIdentifier parent: String) -> NSPredicate { matching { Groups.read().first { $0.id == parent }?.subgroups.contains($0.identifier) == true } }
}
open class CNMutableGroup: CNGroup, @unchecked Sendable {
    open override var name: String { get { super.name } set { super.name = newValue } }
}

struct Groups: Codable {
    var id: String, name: String, members: [String] = [], subgroups: [String] = []

    private static var file: URL { Book.folder.appendingPathComponent("groups.json") }
    static func read() -> [Groups] { Book.lock.withLock { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([Groups].self, from: $0) } ?? [] } }
    static func write(_ all: [Groups]) throws {
        try FileManager.default.createDirectory(at: Book.folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(all).write(to: file, options: .atomic)
    }

    enum Change { case add(CNGroup), update(CNGroup), delete(CNGroup), join(String, CNGroup), leave(String, CNGroup), nest(CNGroup, CNGroup), free(CNGroup, CNGroup) }
    static func apply(_ change: Change, to all: inout [Groups], people: [CNContact]) throws {
        func find(_ group: CNGroup) throws -> Int { guard let at = all.firstIndex(where: { $0.id == group.identifier }) else { throw CNError(.recordDoesNotExist) }; return at }
        switch change {
        case .add(let new):
            guard !all.contains(where: { $0.id == new.identifier }) else { throw CNError(.insertedRecordAlreadyExists) }
            all.append(Groups(id: new.identifier, name: new.name))
        case .update(let group): all[try find(group)].name = group.name
        case .delete(let group): all.remove(at: try find(group)); for i in all.indices { all[i].subgroups.removeAll { $0 == group.identifier } }
        case .join(let person, let group):
            guard people.contains(where: { $0.identifier == person }) else { throw CNError(.recordDoesNotExist) }
            let at = try find(group); if !all[at].members.contains(person) { all[at].members.append(person) }
        case .leave(let person, let group): all[try find(group)].members.removeAll { $0 == person }
        case .nest(let child, let parent):
            _ = try find(child); let at = try find(parent)
            // A group can't end up inside itself.
            func holds(_ id: String, _ wanted: String) -> Bool { id == wanted || all.first { $0.id == id }?.subgroups.contains { holds($0, wanted) } == true }
            guard !holds(child.identifier, parent.identifier) else { throw CNError(.parentContainerNotWritable) }
            if !all[at].subgroups.contains(child.identifier) { all[at].subgroups.append(child.identifier) }
        case .free(let child, let parent): all[try find(parent)].subgroups.removeAll { $0 == child.identifier }
        }
    }
}

extension CNSaveRequest {
    public func add(_ group: CNMutableGroup, toContainerWithIdentifier identifier: String?) { changes.append(.group(.add(group))) }
    public func update(_ group: CNMutableGroup) { changes.append(.group(.update(group))) }
    public func delete(_ group: CNMutableGroup) { changes.append(.group(.delete(group))) }
    public func addMember(_ contact: CNContact, to group: CNGroup) { changes.append(.group(.join(contact.identifier, group))) }
    public func removeMember(_ contact: CNContact, from group: CNGroup) { changes.append(.group(.leave(contact.identifier, group))) }
    public func addSubgroup(_ subgroup: CNGroup, to group: CNGroup) { changes.append(.group(.nest(subgroup, group))) }
    public func removeSubgroup(_ subgroup: CNGroup, from group: CNGroup) { changes.append(.group(.free(subgroup, group))) }
}

/// All contacts are in one container.
extension CNContainer {
    private class func matching(_ test: @escaping (CNContainer) -> Bool) -> NSPredicate { NSPredicate { object, _ in (object as? CNContainer).map(test) ?? false } }
    public class func predicateForContainers(withIdentifiers identifiers: [String]) -> NSPredicate { matching { identifiers.contains($0.identifier) } }
    public class func predicateForContainerOfContact(withIdentifier identifier: String) -> NSPredicate { matching { _ in CNContactStore.everyone().contains { $0.identifier == identifier } } }
    public class func predicateForContainerOfGroup(withIdentifier identifier: String) -> NSPredicate { matching { _ in Groups.read().contains { $0.id == identifier } } }
}
