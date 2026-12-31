import Foundation

// Containers whose items people move by dragging, new in iOS 27. The finger's part is in Host/Dragging.swift.

/// What a drag in a container changed. The app applies it to its own data.
public struct ReorderDifference<ItemID, CollectionID> {
    public struct Destination {
        public enum Position { case before(ItemID), end }
        public var position: Position, collectionID: CollectionID
        public init(position: Position, collectionID: CollectionID) { (self.position, self.collectionID) = (position, collectionID) }
        public init(position: Position) where CollectionID == ReorderableSingleCollectionIdentifier { self.init(position: position, collectionID: .init()) }
    }
    public var sources: [ItemID], destination: Destination
}
extension ReorderDifference: Equatable where ItemID: Equatable, CollectionID: Equatable {}
extension ReorderDifference: Hashable where ItemID: Hashable, CollectionID: Hashable {}
extension ReorderDifference: Sendable where ItemID: Sendable, CollectionID: Sendable {}
extension ReorderDifference.Destination: Equatable where ItemID: Equatable, CollectionID: Equatable {}
extension ReorderDifference.Destination: Hashable where ItemID: Hashable, CollectionID: Hashable {}
extension ReorderDifference.Destination: Sendable where ItemID: Sendable, CollectionID: Sendable {}
extension ReorderDifference.Destination.Position: Equatable where ItemID: Equatable {}
extension ReorderDifference.Destination.Position: Hashable where ItemID: Hashable {}
extension ReorderDifference.Destination.Position: Sendable where ItemID: Sendable {}
public struct ReorderableSingleCollectionIdentifier: Hashable, Sendable { public init() {} }

/// The container around an item, whatever its types are.
struct ReorderContainer {
    /// Moves an item before another one, or to the end of a collection.
    var move: @MainActor (_ item: Any, _ next: Any?, _ collection: AnyHashable) -> Void
    var accepts: (_ item: Any, _ collection: AnyHashable) -> Bool
}
private struct ReorderContainerKey: EnvironmentKey { static var defaultValue: ReorderContainer? { nil } }
extension EnvironmentValues { var reorderContainer: ReorderContainer? { get { self[ReorderContainerKey.self] } set { self[ReorderContainerKey.self] = newValue } } }

/// Marks an item on its way, so that others know where it comes from.
private struct CarriedItem { let element: Any, collection: AnyHashable, index: Int }
private struct ReorderableItem: ViewModifier {
    let element: Any, next: Any?, collection: AnyHashable, index: Int
    func body(content: Content) -> some View {
        content.modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            if let container = env.reorderContainer, container.accepts(element, collection) {
                interaction.reorderPlaces = (.init(next: element, collection: collection), .init(next: next, collection: collection))
                interaction.lift = { DragPayload(values: [CarriedItem(element: element, collection: collection, index: index)]) }
                func carried(_ payload: DragPayload) -> CarriedItem? { payload.values.first as? CarriedItem }
                interaction.drop = DropTarget(accepts: { carried($0).map { container.accepts($0.element, collection) } ?? false }, dropped: { point in
                    guard let item = carried(point.payload) else { return false }
                    let isOwn = item.collection == collection
                    if isOwn, item.index == index { return true }
                    // It takes the place of the item under the finger, which makes room on the side it came from.
                    if isOwn, item.index < index { container.move(item.element, next, collection) } else { container.move(item.element, element, collection) }
                    return true
                })
            }
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction; $0.contentShape = $0.contentShape ?? Path($0.bounds) }
        }
    }
}
extension DynamicViewContent {
    nonisolated public func reorderable() -> some DynamicViewContent<Data> { reorderable(collectionID: ReorderableSingleCollectionIdentifier()) }
    nonisolated public func reorderable(collectionID: some Hashable & Sendable) -> some DynamicViewContent<Data> { ReorderableContent(base: self, collection: AnyHashable(collectionID)) }
}
private struct ReorderableContent<Base: DynamicViewContent>: DynamicViewContent {
    let base: Base, collection: AnyHashable
    var data: Base.Data { base.data }
    var body: some View { (base as? any ReordersRows)?.reordering(collection) ?? AnyView(base) }
}
@MainActor private protocol ReordersRows { func reordering(_ collection: AnyHashable) -> AnyView }
extension ForEach: ReordersRows where Content: View {
    func reordering(_ collection: AnyHashable) -> AnyView {
        // Places by identifier, because the content only gets the element.
        var places: [ID: Data.Index] = [:]
        for index in data.indices { places[id(data[index])] = index }
        let (content, id, data) = (content, id, data)
        var copy = ForEach<Data, ID, ModifiedContent<Content, ReorderableItem>>(data: data, content: { element in
            let place = places[id(element)] ?? data.startIndex, after = place < data.endIndex ? data.index(after: place) : place
            return content(element).modifier(ReorderableItem(element: element, next: after < data.endIndex ? data[after] : nil, collection: collection, index: place < data.endIndex ? data.distance(from: data.startIndex, to: place) : 0))
        }, id: id)
        (copy.delete, copy.move, copy.insert) = (delete, move, insert)
        return AnyView(copy)
    }
}
extension View {
    nonisolated public func reorderContainer<Item: Identifiable>(for item: Item.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<Item.ID, ReorderableSingleCollectionIdentifier>) -> Void) -> some View where Item.ID: Sendable {
        reorders(isEnabled, { (item: Item) in item.id }, move)
    }
    nonisolated public func reorderContainer<Item: Identifiable, CollectionID: Hashable & Sendable>(for item: Item.Type, in collectionID: CollectionID.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<Item.ID, CollectionID>) -> Void) -> some View where Item.ID: Sendable {
        reorders(isEnabled, { (item: Item) in item.id }, move)
    }
    nonisolated public func reorderContainer<Item, ItemID: Hashable & Sendable>(for item: Item.Type, itemID: KeyPath<Item, ItemID>, isEnabled: Bool = true, move: @escaping (ReorderDifference<ItemID, ReorderableSingleCollectionIdentifier>) -> Void) -> some View {
        reorders(isEnabled, { (item: Item) in item[keyPath: itemID] }, move)
    }
    nonisolated public func reorderContainer<Item, ItemID: Hashable & Sendable, CollectionID: Hashable & Sendable>(for item: Item.Type, itemID: KeyPath<Item, ItemID>, in collectionID: CollectionID.Type, isEnabled: Bool = true, move: @escaping (ReorderDifference<ItemID, CollectionID>) -> Void) -> some View {
        reorders(isEnabled, { (item: Item) in item[keyPath: itemID] }, move)
    }
    nonisolated private func reorders<Item, ItemID, CollectionID>(_ isEnabled: Bool, _ id: @escaping (Item) -> ItemID, _ move: @escaping (ReorderDifference<ItemID, CollectionID>) -> Void) -> some View {
        environment(\.reorderContainer, isEnabled ? ReorderContainer(move: { item, next, collection in
            guard let item = item as? Item, let collection = collection.base as? CollectionID else { return }
            move(ReorderDifference(sources: [id(item)], destination: .init(position: (next as? Item).map { .before(id($0)) } ?? .end, collectionID: collection)))
        }, accepts: { item, collection in item is Item && collection.base is CollectionID }) : nil)
    }
}
