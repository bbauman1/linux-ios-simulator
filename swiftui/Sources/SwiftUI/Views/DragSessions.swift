import Foundation

// What an app is told about a drag on its way: by `onDragSessionUpdated` where it started, by `onDropSessionUpdated`
// where it goes. The finger's side of it is in Host/Dragging.swift.

public enum DropOperation: Hashable, Sendable {
    case cancel, forbidden, copy, move, delete
    public struct Set: OptionSet, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let cancel = Self(rawValue: 1), forbidden = Self(rawValue: 2), copy = Self(rawValue: 4), move = Self(rawValue: 8), delete = Self(rawValue: 16)
        init(_ operation: DropOperation) {
            self = switch operation { case .cancel: .cancel; case .forbidden: .forbidden; case .copy: .copy; case .move: .move; case .delete: .delete }
        }
    }
}
/// What may become of the things that are dragged. Copying them within the app is always possible.
public struct DragConfiguration: Sendable {
    public struct OperationsWithinApp: Sendable {
        var allowMove: Bool, allowDelete: Bool
        public init(allowMove: Bool = false) { self.init(allowMove: allowMove, allowDelete: false) }
        public init(allowMove: Bool = false, allowDelete: Bool) { (self.allowMove, self.allowDelete) = (allowMove, allowDelete) }
    }
    /// Kept for the app to read. Nothing can be dragged to other apps here.
    public struct OperationsOutsideApp: Sendable {
        var allowCopy: Bool, allowMove: Bool, allowDelete: Bool
        public init(allowCopy: Bool = true) { self.init(allowCopy: allowCopy, allowMove: false, allowDelete: false) }
        public init(allowCopy: Bool = true, allowMove: Bool, allowDelete: Bool = false) { (self.allowCopy, self.allowMove, self.allowDelete) = (allowCopy, allowMove, allowDelete) }
    }
    public var operationsWithinApp: OperationsWithinApp, operationsOutsideApp: OperationsOutsideApp
    public init(operationsWithinApp: OperationsWithinApp = .init(), operationsOutsideApp: OperationsOutsideApp = .init()) { (self.operationsWithinApp, self.operationsOutsideApp) = (operationsWithinApp, operationsOutsideApp) }
    public init(allowMove: Bool) { self.init(allowMove: allowMove, allowDelete: false) }
    public init(allowMove: Bool = false, allowDelete: Bool) { self.init(operationsWithinApp: .init(allowMove: allowMove, allowDelete: allowDelete)) }
    var suggested: DropOperation.Set {
        var all = DropOperation.Set.copy
        if operationsWithinApp.allowMove { all.insert(.move) }
        if operationsWithinApp.allowDelete { all.insert(.delete) }
        return all
    }
}
public struct DropConfiguration: Sendable {
    public let operation: DropOperation
    public init(operation: DropOperation) { self.operation = operation }
}

public struct DragSession: Identifiable {
    public struct ID: Hashable, Sendable { let value: UUID }
    public enum Phase: Hashable, Sendable {
        case initial, active
        case ending(DropOperation), ended(DropOperation)
        case dataTransferCompleted
    }
    public let id: ID
    public internal(set) var phase: Phase
    /// In the view that listens.
    public var location: CGPoint
    /// Which of the dragged things was under the finger.
    public let draggedItemIndex: Int
    let itemIDs: [AnyHashable]
    public func draggedItemIDs<ItemID: Hashable>(for type: ItemID.Type) -> [ItemID] { itemIDs.compactMap { $0.base as? ItemID } }
}
public struct DropSession: Identifiable {
    public struct ID: Hashable, Sendable { let value: UUID }
    public enum Phase: Hashable, Sendable {
        case entering, active, exiting
        case ended(DropOperation)
        case dataTransferCompleted
    }
    /// All drags start in the app itself here, so there always is one.
    public struct LocalSession {
        let itemIDs: [AnyHashable]
        public func draggedItemIDs<ItemID: Hashable>(for type: ItemID.Type) -> [ItemID] { itemIDs.compactMap { $0.base as? ItemID } }
    }
    public let id: ID
    public internal(set) var phase: Phase
    /// In the view that takes the drop, and that view's size.
    public var location: CGPoint, size: CGSize
    public var itemsCount: Int
    public var suggestedOperations: DropOperation.Set
    public var localSession: LocalSession?
    /// Where in a `reorderContainer` the items would go: before this one, or at the end.
    var place: ReorderPlace?
    /// Nil as long as the finger was over none of the container's items.
    public func reorderDestination<Item: Identifiable, CollectionID>(for item: Item.Type, in collectionID: CollectionID.Type = ReorderableSingleCollectionIdentifier.self) -> ReorderDifference<Item.ID, CollectionID>.Destination? {
        destination({ (item: Item) in item.id })
    }
    public func reorderDestination<Item, ItemID, CollectionID>(for item: Item.Type, itemID: KeyPath<Item, ItemID>, in collectionID: CollectionID.Type = ReorderableSingleCollectionIdentifier.self) -> ReorderDifference<ItemID, CollectionID>.Destination? {
        destination({ (item: Item) in item[keyPath: itemID] })
    }
    private func destination<Item, ItemID, CollectionID>(_ id: (Item) -> ItemID) -> ReorderDifference<ItemID, CollectionID>.Destination? {
        guard let place, let collection = place.collection.base as? CollectionID else { return nil }
        guard let next = place.next else { return .init(position: .end, collectionID: collection) }
        return (next as? Item).map { .init(position: .before(id($0)), collectionID: collection) }
    }
}
struct ReorderPlace { let next: Any?, collection: AnyHashable }

extension View {
    nonisolated public func dragConfiguration(_ configuration: DragConfiguration) -> some View { listening { $0.dragConfiguration = configuration } }
    /// Asked again for every movement. A drop that the source doesn't allow is refused.
    nonisolated public func dropConfiguration(_ configuration: @escaping (DropSession) -> DropConfiguration) -> some View { listening { $0.dropConfiguration = configuration } }
    nonisolated public func onDragSessionUpdated(_ onUpdate: @escaping (DragSession) -> Void) -> some View { listening { $0.dragUpdated = onUpdate } }
    nonisolated public func onDropSessionUpdated(_ onUpdate: @escaping (DropSession) -> Void) -> some View { listening { $0.dropUpdated = onUpdate } }
    /// Found by the finger on its way out from the view it is on.
    nonisolated func listening(_ change: @escaping @MainActor (Interaction) -> Void) -> some View {
        modifyItems { base, id, env in
            let interaction = Interaction()
            change(interaction)
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction }
        }
    }
}
