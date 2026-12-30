import Foundation

// The older way for a container to take its views apart. Many packages use it, although Apple never documented it.
// Newer code uses `Group(subviews:)`.

public protocol _ViewTraitKey {
    associatedtype Value
    static var defaultValue: Value { get }
}
extension View {
    /// Gives a view a value that the container around it can read.
    nonisolated public func _trait<K: _ViewTraitKey>(_ key: K.Type, _ value: K.Value) -> some View { trait { $0.container.values[ObjectIdentifier(key)] = value } }
}

public protocol _VariadicView_Root {}
@MainActor @preconcurrency public protocol _VariadicView_ViewRoot: _VariadicView_Root {
    associatedtype Body: View
    @ViewBuilder func body(children: _VariadicView.Children) -> Body
}
/// Makes one view.
public protocol _VariadicView_UnaryViewRoot: _VariadicView_ViewRoot {}
/// Makes several views, which the container around it places one by one.
public protocol _VariadicView_MultiViewRoot: _VariadicView_ViewRoot {}

public enum _VariadicView {
    public typealias Root = _VariadicView_Root
    public typealias ViewRoot = _VariadicView_ViewRoot
    public typealias UnaryViewRoot = _VariadicView_UnaryViewRoot
    public typealias MultiViewRoot = _VariadicView_MultiViewRoot
    public typealias Children = _VariadicView_Children
    public struct Tree<Root: _VariadicView_Root, Content> {
        public var root: Root, content: Content
        nonisolated public init(root: Root, content: Content) { (self.root, self.content) = (root, content) }
        nonisolated public init(_ root: Root, @ViewBuilder content: () -> Content) { (self.root, self.content) = (root, content()) }
    }
}
extension _VariadicView.Tree: View where Root: _VariadicView_ViewRoot, Content: View {
    public var body: some View { VariadicTree(box: VariadicRootBox(root: root), content: content) }
}
/// The root may have state of its own.
private struct VariadicRootBox<Root: _VariadicView_ViewRoot>: DynamicPropertyBox { var root: Root }
private struct VariadicTree<Root: _VariadicView_ViewRoot, Content: View>: View {
    var box: VariadicRootBox<Root>
    let content: Content
    var body: some View { ChildrenReader(content) { [root = box.root] children in root.body(children: _VariadicView_Children(all: children.map { .init(child: $0) })) } }
}

public struct _VariadicView_Children: RandomAccessCollection, View {
    public struct Element: View, Identifiable {
        let child: ChildView
        /// What the container changed.
        var changed: [ObjectIdentifier: Any] = [:]
        nonisolated public var id: AnyHashable { AnyHashable(child.id) }
        /// The value that the app gave with `tag`, if it has this type.
        public func id<ID: Hashable>(as type: ID.Type = ID.self) -> ID? { child.traits.tag as? ID }
        public subscript<K: _ViewTraitKey>(key: K.Type) -> K.Value {
            get { (changed[ObjectIdentifier(key)] ?? child.traits.container.values[ObjectIdentifier(key)]) as? K.Value ?? K.defaultValue }
            set { changed[ObjectIdentifier(key)] = newValue }
        }
        public var body: some View { child.trait { [changed] in $0.container.values.merge(changed) { $1 } } }
    }
    let all: [Element]
    nonisolated public var startIndex: Int { 0 }
    nonisolated public var endIndex: Int { all.count }
    nonisolated public subscript(position: Int) -> Element { all[position] }
    public var body: some View { ForEach(all) { $0 } }
}
