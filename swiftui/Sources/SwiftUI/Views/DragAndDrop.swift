#if canImport(CoreTransferable)
@_exported import CoreTransferable
import FoundationAdditions
import UniformTypeIdentifiers

// Drag and drop inside the app. Nothing comes in from other apps. How the finger lifts and carries things is in
// Host/Dragging.swift.

public struct DropProposal: Sendable {
    public let operation: DropOperation
    /// Kept for the app to read, because all drags stay in the app here.
    public let operationOutsideApplication: DropOperation?
    public init(operation: DropOperation) { (self.operation, operationOutsideApplication) = (operation, nil) }
    public init(withinApplication: DropOperation, outsideApplication: DropOperation) { (operation, operationOutsideApplication) = (withinApplication, outsideApplication) }
}
public struct DropInfo {
    /// In the coordinates of the view that takes the drop.
    public let location: CGPoint
    let providers: [NSItemProvider]
    public func hasItemsConforming(to types: [UTType]) -> Bool { !itemProviders(for: types).isEmpty }
    public func hasItemsConforming(to types: [String]) -> Bool { !itemProviders(for: types).isEmpty }
    public func itemProviders(for types: [UTType]) -> [NSItemProvider] { itemProviders(for: types.map(\.identifier)) }
    public func itemProviders(for types: [String]) -> [NSItemProvider] { providers.filter { provider in types.contains { provider.hasItemConformingToTypeIdentifier($0) } } }
}
@MainActor @preconcurrency public protocol DropDelegate {
    func validateDrop(info: DropInfo) -> Bool
    func performDrop(info: DropInfo) -> Bool
    func dropEntered(info: DropInfo)
    func dropUpdated(info: DropInfo) -> DropProposal?
    func dropExited(info: DropInfo)
}
extension DropDelegate {
    public func validateDrop(info: DropInfo) -> Bool { true }
    public func dropEntered(info: DropInfo) {}
    public func dropUpdated(info: DropInfo) -> DropProposal? { nil }
    public func dropExited(info: DropInfo) {}
}
extension DragPayload {
    var items: [NSItemProvider] { providers.compactMap { $0 as? NSItemProvider } }
    func items(_ types: [String]) -> [NSItemProvider] { DropInfo(location: .zero, providers: items).itemProviders(for: types) }
    /// Items of a type: at once when the app dragged that type itself, otherwise once they are converted.
    @MainActor func load<T: Transferable>(_ type: T.Type, _ done: @escaping @MainActor ([T]) -> Void) {
        let own = values.compactMap { $0 as? T }
        guard own.isEmpty else { return done(own) }
        let providers = items.filter { $0.hasItem(for: type) }
        nonisolated(unsafe) let sources = providers
        Task { @MainActor in
            var loaded: [T] = []
            for provider in sources {
                nonisolated(unsafe) let provider = provider
                let result: Loaded<T> = await withCheckedContinuation { next in provider.loadTransferable(type: type) { next.resume(returning: Loaded(value: try? $0.get())) } }
                if let value = result.value { loaded.append(value) }
            }
            if !loaded.isEmpty { done(loaded) }
        }
    }
    func holds<T: Transferable>(_ type: T.Type) -> Bool { values.contains { $0 is T } || items.contains { $0.hasItem(for: type) } }
}
private struct Loaded<T>: @unchecked Sendable { let value: T? }

private struct DragSource<Preview: View>: ViewModifier {
    let payload: @MainActor () -> DragPayload?, preview: Preview?
    func body(content: Content) -> some View {
        content.modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            interaction.lift = {
                guard var payload = payload() else { return nil }
                if let preview {
                    // Laid out by itself, at its own size.
                    payload.preview = { [unowned host = env.editing!.host] in host.draw(preview, in: env) }
                }
                return payload
            }
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction; $0.contentShape = $0.contentShape ?? Path($0.bounds) }
        }
    }
}
extension View {
    nonisolated public func onDrag(_ data: @escaping () -> NSItemProvider) -> some View {
        modifier(DragSource<EmptyView>(payload: { DragPayload(providers: [data()], operations: [.copy, .move]) }, preview: nil))
    }
    nonisolated public func onDrag<V: View>(_ data: @escaping () -> NSItemProvider, @ViewBuilder preview: () -> V) -> some View {
        modifier(DragSource(payload: { DragPayload(providers: [data()], operations: [.copy, .move]) }, preview: preview()))
    }
    nonisolated public func draggable<T: Transferable>(_ payload: @autoclosure @escaping () -> T) -> some View { modifier(DragSource<EmptyView>(payload: { .holding(payload()) }, preview: nil)) }
    nonisolated public func draggable<V: View, T: Transferable>(_ payload: @autoclosure @escaping () -> T, @ViewBuilder preview: () -> V) -> some View { modifier(DragSource(payload: { .holding(payload()) }, preview: preview())) }

    // Forms that name the thing, so that a container can carry others along with it.
    nonisolated public func draggable<Item: Transferable & Identifiable>(_ item: @autoclosure @escaping () -> Item, containerNamespace: Namespace.ID) -> some View where Item.ID: Sendable { dragged(containerNamespace) { let item = item(); return (item, item.id) } }
    nonisolated public func draggable<Item: Transferable & Identifiable, Preview: View>(_ item: @autoclosure @escaping () -> Item, containerNamespace: Namespace.ID, @ViewBuilder preview: () -> Preview) -> some View where Item.ID: Sendable {
        modifier(DragSource(payload: { let item = item(); return .named(item, item.id, containerNamespace) }, preview: preview()))
    }
    nonisolated public func draggable<Item: Transferable & Identifiable>(_ itemType: Item.Type = Item.self, item: @autoclosure @escaping () -> Item?, containerNamespace: Namespace.ID? = nil) -> some View where Item.ID: Sendable { dragged(containerNamespace) { item().map { ($0, $0.id) } } }
    nonisolated public func draggable<Item: Transferable & Identifiable>(_ itemType: Item.Type = Item.self, containerNamespace: Namespace.ID? = nil, _ item: @escaping () -> Item?) -> some View where Item.ID: Sendable { dragged(containerNamespace) { item().map { ($0, $0.id) } } }
    nonisolated public func draggable<Item: Transferable, ItemID: Hashable & Sendable>(_ itemType: Item.Type = Item.self, id: KeyPath<Item, ItemID>, item: @autoclosure @escaping () -> Item?, containerNamespace: Namespace.ID? = nil) -> some View { dragged(containerNamespace) { item().map { ($0, $0[keyPath: id]) } } }
    nonisolated public func draggable<Item: Transferable, ItemID: Hashable & Sendable>(_ itemType: Item.Type = Item.self, id: KeyPath<Item, ItemID>, containerNamespace: Namespace.ID? = nil, _ payload: @escaping () -> Item?) -> some View { dragged(containerNamespace) { payload().map { ($0, $0[keyPath: id]) } } }
    nonisolated private func dragged<Item: Transferable, ItemID: Hashable>(_ namespace: Namespace.ID?, _ item: @escaping () -> (Item, ItemID)?) -> some View {
        modifier(DragSource<EmptyView>(payload: { item().map { .named($0, $1, namespace) } }, preview: nil))
    }
    nonisolated public func draggable<ItemID: Hashable & Sendable>(containerItemID: ItemID, containerNamespace: Namespace.ID? = nil) -> some View {
        modifier(DragSource<EmptyView>(payload: { DragPayload(ids: [AnyHashable(containerItemID)], isFromContainer: true, needsContainer: true, namespace: containerNamespace.map { AnyHashable($0) }) }, preview: nil))
    }

    /// Says what is dragged with the items inside it: those that are selected if the finger lifts one of them, otherwise the one alone.
    nonisolated public func dragContainer<Item: Transferable & Identifiable, Data: Collection>(for itemType: Item.Type = Item.self, in namespace: Namespace.ID? = nil, _ payload: @escaping ([Item.ID]) -> Data) -> some View where Item == Data.Element, Item.ID: Sendable {
        dragContainer(for: itemType, itemID: \.id, in: namespace, payload)
    }
    nonisolated public func dragContainer<ItemID: Hashable & Sendable, Item: Transferable, Data: Collection>(for itemType: Item.Type = Item.self, itemID: KeyPath<Item, ItemID>, in namespace: Namespace.ID? = nil, _ payload: @escaping ([ItemID]) -> Data) -> some View where Item == Data.Element {
        dragContainer(for: itemType, in: namespace, payload)
    }
    /// The things need no names of their own, as long as the views have them.
    @_disfavoredOverload nonisolated public func dragContainer<ItemID: Hashable, Item: Transferable, Data: Collection>(for itemType: Item.Type = Item.self, in namespace: Namespace.ID? = nil, _ payload: @escaping ([ItemID]) -> Data) -> some View where Item == Data.Element {
        listening {
            $0.dragContainer = DragContainer(namespace: namespace.map { AnyHashable($0) }) { all in
                let ids = all.compactMap { $0.base as? ItemID }
                guard ids.count == all.count else { return nil }
                return ids.isEmpty ? DragPayload() : payload(ids).reduce(into: DragPayload()) { all, item in
                    let one = DragPayload.holding(item)
                    all.providers += one.providers; all.values += one.values
                }
            }
        }
    }
    nonisolated public func dragContainerSelection<ItemID: Hashable & Sendable>(_ selection: @autoclosure @escaping () -> [ItemID], containerNamespace: Namespace.ID? = nil) -> some View {
        listening { $0.dragSelection = { selection().map { AnyHashable($0) } } }
    }

    nonisolated public func onDrop(of types: [UTType], delegate: any DropDelegate) -> some View { onDrop(of: types.map(\.identifier), delegate: delegate) }
    nonisolated public func onDrop(of types: [String], delegate: any DropDelegate) -> some View {
        func info(_ point: DropPoint) -> DropInfo { DropInfo(location: point.location, providers: point.payload.items) }
        return dropTarget(DropTarget(accepts: { !$0.items(types).isEmpty && delegate.validateDrop(info: DropInfo(location: .zero, providers: $0.items)) },
                                     entered: { delegate.dropEntered(info: info($0)) }, moved: {
            switch delegate.dropUpdated(info: info($0))?.operation {
            case .cancel, .forbidden: .refused
            case let operation?: .accepted(operation)
            case nil: .accepted(.copy)
            }
        }, exited: { delegate.dropExited(info: info($0)) }, dropped: { delegate.performDrop(info: info($0)) }))
    }
    nonisolated public func onDrop(of types: [UTType], isTargeted: Binding<Bool>?, perform action: @escaping (_ providers: [NSItemProvider], _ location: CGPoint) -> Bool) -> some View { onDrop(of: types.map(\.identifier), isTargeted: isTargeted, perform: action) }
    nonisolated public func onDrop(of types: [UTType], isTargeted: Binding<Bool>?, perform action: @escaping (_ providers: [NSItemProvider]) -> Bool) -> some View { onDrop(of: types.map(\.identifier), isTargeted: isTargeted) { providers, _ in action(providers) } }
    nonisolated public func onDrop(of types: [String], isTargeted: Binding<Bool>?, perform action: @escaping (_ providers: [NSItemProvider]) -> Bool) -> some View { onDrop(of: types, isTargeted: isTargeted) { providers, _ in action(providers) } }
    nonisolated public func onDrop(of types: [String], isTargeted: Binding<Bool>?, perform action: @escaping (_ providers: [NSItemProvider], _ location: CGPoint) -> Bool) -> some View {
        dropTarget(DropTarget(accepts: { !$0.items(types).isEmpty }, entered: { _ in isTargeted?.wrappedValue = true }, exited: { _ in isTargeted?.wrappedValue = false }, dropped: {
            isTargeted?.wrappedValue = false
            return action($0.payload.items(types), $0.location)
        }))
    }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, action: @escaping (_ items: [T], _ location: CGPoint) -> Bool, isTargeted: @escaping (Bool) -> Void = { _ in }) -> some View {
        dropTarget(DropTarget(accepts: { $0.holds(type) }, entered: { _ in isTargeted(true) }, exited: { _ in isTargeted(false) }, dropped: { point in
            isTargeted(false)
            point.payload.load(type) { _ = action($0, point.location) }
            return true
        }))
    }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, isEnabled: Bool = true, action: @escaping ([T], DropSession) -> Void) -> some View {
        dropTarget(DropTarget(accepts: { isEnabled && $0.holds(type) }, dropped: { point in
            point.payload.load(type) { action($0, point.session) }
            return true
        }))
    }
    private func dropTarget(_ target: DropTarget) -> some View {
        modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            interaction.drop = target
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction; $0.contentShape = $0.contentShape ?? Path($0.bounds) }
        }
    }
    /// For drags out of a list. The same as `onDrag`.
    @_disfavoredOverload nonisolated public func itemProvider(_ action: (() -> NSItemProvider?)?) -> some View {
        modifier(DragSource<EmptyView>(payload: { DragPayload(providers: [action?()].compactMap { $0 }) }, preview: nil))
    }
}
extension DragPayload {
    static func holding<T: Transferable>(_ value: T) -> DragPayload {
        let provider = NSItemProvider()
        nonisolated(unsafe) let item = value
        provider.register(item)
        // Things that have a name can be told apart, and carried along by a container.
        let id: AnyHashable? = if let named = value as? any Identifiable { name(named) } else { nil }
        return DragPayload(providers: [provider], values: [value], ids: id.map { [$0] } ?? [], isFromContainer: id != nil)
    }
    private static func name(_ item: some Identifiable) -> AnyHashable { AnyHashable(item.id) }
    static func named<T: Transferable>(_ value: T, _ id: some Hashable, _ namespace: Namespace.ID?) -> DragPayload {
        var payload = holding(value)
        (payload.ids, payload.isFromContainer, payload.namespace) = ([AnyHashable(id)], true, namespace.map { AnyHashable($0) })
        return payload
    }
}
extension DynamicViewContent {
    /// Works on a `ForEach`, also after `onDelete` and `onMove`.
    public func onInsert(of types: [UTType], perform action: @escaping (Int, [NSItemProvider]) -> Void) -> Self { onInsert(of: types.map(\.identifier), perform: action) }
    public func onInsert(of types: [String], perform action: @escaping (Int, [NSItemProvider]) -> Void) -> Self {
        inserting(RowInsertion(accepts: { !$0.items(types).isEmpty }, perform: { action($0, $1.items(types)) }))
    }
    public func dropDestination<T: Transferable>(for type: T.Type = T.self, action: @escaping ([T], Int) -> Void) -> Self {
        inserting(RowInsertion(accepts: { $0.holds(type) }, perform: { index, payload in payload.load(type) { action($0, index) } }))
    }
    private func inserting(_ insertion: RowInsertion) -> Self { (self as? any TakesRows)?.taking(insertion) as? Self ?? self }
}
private protocol TakesRows { func taking(_ insertion: RowInsertion) -> Self }
extension ForEach: TakesRows { func taking(_ insertion: RowInsertion) -> Self { var copy = self; copy.insert = insertion; return copy } }
#endif
