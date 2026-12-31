#if canImport(CoreTransferable)
@_exported import CoreTransferable
import FoundationAdditions
import UniformTypeIdentifiers

// Drag and drop inside the app. Nothing comes in from other apps. How the finger lifts and carries things is in
// Host/Dragging.swift.

public enum DropOperation: Hashable, Sendable { case cancel, forbidden, copy, move, delete }
public struct DropProposal: Sendable {
    public let operation: DropOperation
    public init(operation: DropOperation) { self.operation = operation }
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

private struct DragContainerKey: EnvironmentKey { static let defaultValue: (@MainActor (AnyHashable, [AnyHashable]) -> DragPayload)? = nil }
private struct DragContainerSelectionKey: EnvironmentKey { static let defaultValue: @MainActor () -> [AnyHashable] = { [] } }
extension EnvironmentValues {
    fileprivate var dragContainer: (@MainActor (AnyHashable, [AnyHashable]) -> DragPayload)? { get { self[DragContainerKey.self] } set { self[DragContainerKey.self] = newValue } }
    fileprivate var dragContainerSelection: @MainActor () -> [AnyHashable] { get { self[DragContainerSelectionKey.self] } set { self[DragContainerSelectionKey.self] = newValue } }
}
private struct DragSource<Preview: View>: ViewModifier {
    let payload: @MainActor () -> DragPayload, preview: Preview?
    /// Instead of a payload: which item of the container around it this is.
    var containerItem: AnyHashable?
    func body(content: Content) -> some View {
        content.modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            interaction.lift = {
                var payload = containerItem.map { env.dragContainer?($0, env.dragContainerSelection()) ?? DragPayload() } ?? payload()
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
        modifier(DragSource<EmptyView>(payload: { DragPayload(providers: [data()]) }, preview: nil))
    }
    nonisolated public func onDrag<V: View>(_ data: @escaping () -> NSItemProvider, @ViewBuilder preview: () -> V) -> some View {
        modifier(DragSource(payload: { DragPayload(providers: [data()]) }, preview: preview()))
    }
    nonisolated public func draggable<T: Transferable>(_ payload: @autoclosure @escaping () -> T) -> some View { modifier(DragSource<EmptyView>(payload: { .holding(payload()) }, preview: nil)) }
    nonisolated public func draggable<V: View, T: Transferable>(_ payload: @autoclosure @escaping () -> T, @ViewBuilder preview: () -> V) -> some View { modifier(DragSource(payload: { .holding(payload()) }, preview: preview())) }

    /// Says what is dragged with the items inside it: those that are selected if the finger lifts one of them, otherwise the one alone.
    nonisolated public func dragContainer<ItemID: Hashable, Item: Transferable, Items: Collection>(for type: Item.Type = Item.self, in namespace: Namespace.ID? = nil, _ payload: @escaping ([ItemID]) -> Items) -> some View where Items.Element == Item {
        environment(\.dragContainer) { item, selection in
            let chosen = selection.contains(item) ? selection : [item]
            return payload(chosen.compactMap { $0.base as? ItemID }).reduce(into: DragPayload()) { all, item in
                let one = DragPayload.holding(item)
                all.providers += one.providers; all.values += one.values
            }
        }
    }
    nonisolated public func dragContainerSelection<ItemID: Hashable>(_ selection: @autoclosure @escaping () -> [ItemID], containerNamespace: Namespace.ID? = nil) -> some View {
        environment(\.dragContainerSelection) { selection().map { AnyHashable($0) } }
    }
    nonisolated public func draggable<ItemID: Hashable>(containerItemID: ItemID, containerNamespace: Namespace.ID? = nil) -> some View {
        modifier(DragSource<EmptyView>(payload: { DragPayload() }, preview: nil, containerItem: AnyHashable(containerItemID)))
    }

    nonisolated public func onDrop(of types: [UTType], delegate: any DropDelegate) -> some View { onDrop(of: types.map(\.identifier), delegate: delegate) }
    nonisolated public func onDrop(of types: [String], delegate: any DropDelegate) -> some View {
        func info(_ point: DropPoint) -> DropInfo { DropInfo(location: point.location, providers: point.payload.items) }
        return dropTarget(DropTarget(accepts: { !$0.items(types).isEmpty && delegate.validateDrop(info: DropInfo(location: .zero, providers: $0.items)) },
                                     entered: { delegate.dropEntered(info: info($0)) }, moved: {
            switch delegate.dropUpdated(info: info($0))?.operation {
            case .cancel, .forbidden: .refused
            default: .accepted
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
        return DragPayload(providers: [provider], values: [value])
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
