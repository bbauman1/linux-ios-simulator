import Foundation

// Containers that place the views they are given one by one, and the values those views carry for their container.

public protocol ContainerValueKey<Value> {
    associatedtype Value
    static var defaultValue: Value { get }
}
public struct ContainerValues {
    var values: [ObjectIdentifier: Any] = [:]
    var tag: AnyHashable?
    public subscript<K: ContainerValueKey>(key: K.Type) -> K.Value {
        get { values[ObjectIdentifier(key)] as? K.Value ?? K.defaultValue }
        set { values[ObjectIdentifier(key)] = newValue }
    }
    public func tag<V: Hashable>(for type: V.Type) -> V? { tag as? V }
    public func hasTag<V: Hashable>(_ tag: V) -> Bool { self.tag == AnyHashable(tag) }
}
extension View {
    nonisolated public func containerValue<V>(_ keyPath: WritableKeyPath<ContainerValues, V>, _ value: V) -> some View { trait { $0.container[keyPath: keyPath] = value } }
}

/// One of the views in a container, once groups and loops are taken apart.
public struct Subview: View, Identifiable {
    public struct ID: Hashable, Sendable { let value: Int }
    let child: ChildView
    public nonisolated var id: ID { ID(value: child.id) }
    public var containerValues: ContainerValues { var values = child.traits.container; values.tag = child.traits.tag; return values }
    public var body: some View { child }
    /// Whether a container gives all its views the size of the largest along some axes.
    public enum ContainerSizingOptions: Sendable { case uniform(axis: Axis.Set), variable }
}
public struct SubviewsCollection: RandomAccessCollection, View {
    let all: [Subview]
    nonisolated public var startIndex: Int { 0 }
    nonisolated public var endIndex: Int { all.count }
    nonisolated public subscript(position: Int) -> Subview { all[position] }
    nonisolated public subscript(bounds: Range<Int>) -> SubviewsCollectionSlice { SubviewsCollectionSlice(base: self, startIndex: bounds.lowerBound, endIndex: bounds.upperBound) }
    public var body: some View { ForEach(all) { $0 } }
}
public struct SubviewsCollectionSlice: RandomAccessCollection, View {
    let base: SubviewsCollection
    nonisolated public let startIndex: Int, endIndex: Int
    nonisolated public subscript(position: Int) -> Subview { base[position] }
    nonisolated public subscript(bounds: Range<Int>) -> SubviewsCollectionSlice { SubviewsCollectionSlice(base: base, startIndex: bounds.lowerBound, endIndex: bounds.upperBound) }
    public var body: some View { ForEach(Array(base.all[startIndex..<endIndex])) { $0 } }
}
/// A section of a container. Views outside every section are in sections of their own.
public struct SectionConfiguration: Identifiable {
    public struct ID: Hashable, Sendable { let value: Int }
    public nonisolated let id: ID
    public internal(set) var header = SubviewsCollection(all: []), footer = SubviewsCollection(all: []), content = SubviewsCollection(all: [])
    public var containerValues: ContainerValues { content.first?.containerValues ?? ContainerValues() }

    /// The buttons that `sectionActions` gave the section, or nothing.
    public struct Actions: View {
        let content: AnyView?
        public var body: some View { content }
    }
    public var actions: Actions { Actions(content: (content.first ?? header.first ?? footer.first)?.child.traits.sectionActions) }

    static func sections(_ children: [ChildView]) -> [SectionConfiguration] {
        var result: [(section: Int, part: SectionConfiguration)] = []
        for child in children {
            let trait = child.section, id = trait?.id ?? 0
            if result.last?.section != id { result.append((id, SectionConfiguration(id: ID(value: trait?.id ?? -child.id)))) }
            let view = Subview(child: child), last = result.count - 1
            switch trait?.role ?? .row {
            case .header: result[last].part.header = SubviewsCollection(all: result[last].part.header.all + [view])
            case .row: result[last].part.content = SubviewsCollection(all: result[last].part.content.all + [view])
            case .footer: result[last].part.footer = SubviewsCollection(all: result[last].part.footer.all + [view])
            }
        }
        return result.map(\.part)
    }
}
public struct SectionCollection: RandomAccessCollection {
    let all: [SectionConfiguration]
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(position: Int) -> SectionConfiguration { all[position] }
}

public struct GroupElementsOfContent<Base: View, Result: View>: View {
    let base: Base, transform: (SubviewsCollection) -> Result
    public var body: some View { ChildrenReader(base) { children in transform(SubviewsCollection(all: children.map(Subview.init))) } }
}
public struct GroupSectionsOfContent<Base: View, Result: View>: View {
    let base: Base, transform: (SectionCollection) -> Result
    public var body: some View { ChildrenReader(base) { children in transform(SectionCollection(all: SectionConfiguration.sections(children))) } }
}
extension Group {
    public init<Base: View, Result: View>(subviews view: Base, @ViewBuilder transform: @escaping (SubviewsCollection) -> Result) where Content == GroupElementsOfContent<Base, Result> {
        self.init(content: GroupElementsOfContent(base: view, transform: transform))
    }
    public init<Base: View, Result: View>(sections view: Base, @ViewBuilder transform: @escaping (SectionCollection) -> Result) where Content == GroupSectionsOfContent<Base, Result> {
        self.init(content: GroupSectionsOfContent(base: view, transform: transform))
    }
}
/// Stands for views that are only known once they are laid out. `ForEachNode` reads them.
@MainActor protocol DeferredElements { func rows(_ content: @escaping (Any) -> AnyView) -> AnyView }
public struct ForEachSubviewCollection<Content: View>: RandomAccessCollection, DeferredElements {
    let base: AnyView
    nonisolated public var startIndex: Int { 0 }
    nonisolated public var endIndex: Int { 0 }
    nonisolated public subscript(position: Int) -> Subview { fatalError("The views are only known while they are shown") }
    func rows(_ content: @escaping (Any) -> AnyView) -> AnyView { AnyView(ChildrenReader(base) { children in ForEach(children.map(Subview.init)) { content($0) } }) }
}
public struct ForEachSectionCollection<Content: View>: RandomAccessCollection, DeferredElements {
    let base: AnyView
    nonisolated public var startIndex: Int { 0 }
    nonisolated public var endIndex: Int { 0 }
    nonisolated public subscript(position: Int) -> SectionConfiguration { fatalError("The sections are only known while they are shown") }
    func rows(_ content: @escaping (Any) -> AnyView) -> AnyView { AnyView(ChildrenReader(base) { children in ForEach(SectionConfiguration.sections(children)) { content($0) } }) }
}
extension ForEach where Content: View {
    public init<V: View>(subviews view: V, @ViewBuilder content: @escaping (Subview) -> Content) where Data == ForEachSubviewCollection<Content>, ID == Subview.ID {
        self.init(data: ForEachSubviewCollection(base: AnyView(view)), content: content, id: { $0.id })
    }
    public init<V: View>(sections view: V, @ViewBuilder content: @escaping (SectionConfiguration) -> Content) where Data == ForEachSectionCollection<Content>, ID == SectionConfiguration.ID {
        self.init(data: ForEachSectionCollection(base: AnyView(view)), content: content, id: { $0.id })
    }
}
