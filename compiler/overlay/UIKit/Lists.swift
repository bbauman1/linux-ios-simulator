// Cell registrations and diffable data sources, which are generic Swift types for apps. Based on uikit-bridge/Sources/UIKit/Lists.swift.

extension UICollectionView {
    public struct CellRegistration<Cell: UICollectionViewCell, Item> {
        public typealias Handler = (_ cell: Cell, _ indexPath: IndexPath, _ itemIdentifier: Item) -> Void
        let id = "registration " + UUID().uuidString, nib: UINib?, handler: Handler
        public init(handler: @escaping Handler) { nib = nil; self.handler = handler }
        public init(cellNib: UINib, handler: @escaping Handler) { nib = cellNib; self.handler = handler }
    }
    public struct SupplementaryRegistration<Supplementary: UICollectionReusableView> {
        public typealias Handler = (_ supplementaryView: Supplementary, _ elementKind: String, _ indexPath: IndexPath) -> Void
        let id = "registration " + UUID().uuidString, kind: String, nib: UINib?, handler: Handler
        public init(elementKind: String, handler: @escaping Handler) { kind = elementKind; nib = nil; self.handler = handler }
        public init(supplementaryNib: UINib, elementKind: String, handler: @escaping Handler) { kind = elementKind; nib = supplementaryNib; self.handler = handler }
    }
    public func dequeueConfiguredReusableCell<Cell: UICollectionViewCell, Item>(using r: CellRegistration<Cell, Item>, for indexPath: IndexPath, item: Item?) -> Cell {
        if let nib = r.nib { register(nib, forCellWithReuseIdentifier: r.id) } else { register(Cell.self, forCellWithReuseIdentifier: r.id) }
        let cell = dequeueReusableCell(withReuseIdentifier: r.id, for: indexPath) as! Cell
        if let item { r.handler(cell, indexPath, item) }
        return cell
    }
    public func dequeueConfiguredReusableSupplementary<View: UICollectionReusableView>(using r: SupplementaryRegistration<View>, for indexPath: IndexPath) -> View {
        if let nib = r.nib { register(nib, forSupplementaryViewOfKind: r.kind, withReuseIdentifier: r.id) }
        else { register(View.self, forSupplementaryViewOfKind: r.kind, withReuseIdentifier: r.id) }
        let view = dequeueReusableSupplementaryView(ofKind: r.kind, withReuseIdentifier: r.id, for: indexPath) as! View
        r.handler(view, r.kind, indexPath)
        return view
    }
}

// MARK: Diffable data

/// `snapshot as NSDiffableDataSourceSnapshot<String, NSManagedObjectID>`, for what a fetched results controller gives its delegate
extension NSDiffableDataSourceSnapshot: _ObjectiveCBridgeable {
    public func _bridgeToObjectiveC() -> NSDiffableDataSourceSnapshotReference {
        let made = NSDiffableDataSourceSnapshotReference(); made.appendSections(withIdentifiers: sections.map(\.id.any.base))
        for s in sections { made.appendItems(withIdentifiers: s.items, intoSectionWithIdentifier: s.id.any.base) }
        made.reloadSections(withIdentifiers: reloadedSections.map(\.any.base)); made.reloadItems(withIdentifiers: reloadedItemIdentifiers)
        made.reconfigureItems(withIdentifiers: reconfiguredItemIdentifiers); return made
    }
    public static func _conditionallyBridgeFromObjectiveC(_ source: NSDiffableDataSourceSnapshotReference, result: inout Self?) -> Bool {
        var made = Self()
        for id in source.sectionIdentifiers {
            guard let items = source.itemIdentifiersInSection(withIdentifier: id) as? [ItemIdentifierType] else { return false }
            made.sections.append((_SectionID(from: id), items))
        }
        guard let items = source.reloadedItemIdentifiers as? [ItemIdentifierType],
              let changed = source.reconfiguredItemIdentifiers as? [ItemIdentifierType] else { return false }
        made.reloadedSections = source.reloadedSectionIdentifiers.map { _SectionID(from: $0) }; made.reloadItems(items); made.reconfigureItems(changed); result = made; return true
    }
    public static func _forceBridgeFromObjectiveC(_ source: NSDiffableDataSourceSnapshotReference, result: inout Self?) {
        guard _conditionallyBridgeFromObjectiveC(source, result: &result) else { fatalError("The snapshot has identifiers of other types than \(Self.self)") }
    }
    public static func _unconditionallyBridgeFromObjectiveC(_ source: NSDiffableDataSourceSnapshotReference?) -> Self {
        var result: Self?; source.map { _forceBridgeFromObjectiveC($0, result: &result) }; return result ?? Self()
    }
}

/// Apps often name another type than a fetched results controller's strings for its sections, mostly Int. iOS minds only when they read one.
struct _SectionID<S: Hashable>: Hashable {
    let any: AnyHashable
    init(_ s: S) { any = AnyHashable(s) }
    init(from id: Any) { any = (id as? S).map { AnyHashable($0) } ?? AnyHashable(id as AnyObject as! NSObject) }
    var value: S { guard let s = any.base as? S else { fatalError("The section identifier \(any.base) is not of the type \(S.self)") }; return s }
}
public struct NSDiffableDataSourceSnapshot<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
    typealias S = SectionIdentifierType
    typealias ID = _SectionID<S>
    typealias I = ItemIdentifierType
    var sections: [(id: ID, items: [I])] = [], reloadedSections: [ID] = []
    public var reloadedSectionIdentifiers: [SectionIdentifierType] { reloadedSections.map(\.value) }
    public private(set) var reloadedItemIdentifiers: [ItemIdentifierType] = []
    public private(set) var reconfiguredItemIdentifiers: [ItemIdentifierType] = []
    public init() {}

    public var numberOfItems: Int { sections.reduce(0) { $0 + $1.items.count } }
    public var numberOfSections: Int { sections.count }
    public var sectionIdentifiers: [SectionIdentifierType] { sections.map(\.id.value) }
    public var itemIdentifiers: [ItemIdentifierType] { sections.flatMap(\.items) }
    public func numberOfItems(inSection s: SectionIdentifierType) -> Int { sections[place(s)].items.count }
    public func itemIdentifiers(inSection s: SectionIdentifierType) -> [ItemIdentifierType] { sections[place(s)].items }
    public func sectionIdentifier(containingItem i: ItemIdentifierType) -> SectionIdentifierType? { find(i).map { sections[$0.0].id.value } }
    public func indexOfItem(_ i: ItemIdentifierType) -> Int? { itemIdentifiers.firstIndex(of: i) }
    public func indexOfSection(_ s: SectionIdentifierType) -> Int? { let s = ID(s); return sections.firstIndex { $0.id == s } }

    public mutating func appendItems(_ items: [ItemIdentifierType], toSection s: SectionIdentifierType? = nil) {
        precondition(!sections.isEmpty, "There are currently no sections in the data source. Please add a section first.")
        sections[s.map(place) ?? sections.count - 1].items += items
    }
    public mutating func insertItems(_ items: [ItemIdentifierType], beforeItem i: ItemIdentifierType) { let (s, n) = spot(i); sections[s].items.insert(contentsOf: items, at: n) }
    public mutating func insertItems(_ items: [ItemIdentifierType], afterItem i: ItemIdentifierType) { let (s, n) = spot(i); sections[s].items.insert(contentsOf: items, at: n + 1) }
    public mutating func deleteItems(_ items: [ItemIdentifierType]) { let gone = Set(items); for s in sections.indices { sections[s].items.removeAll { gone.contains($0) } } }
    public mutating func deleteAllItems() { sections = [] }
    public mutating func moveItem(_ i: ItemIdentifierType, beforeItem other: ItemIdentifierType) { precondition(i != other); deleteItems([i]); insertItems([i], beforeItem: other) }
    public mutating func moveItem(_ i: ItemIdentifierType, afterItem other: ItemIdentifierType) { precondition(i != other); deleteItems([i]); insertItems([i], afterItem: other) }
    public mutating func reloadItems(_ items: [ItemIdentifierType]) { reloadedItemIdentifiers += items }
    public mutating func reconfigureItems(_ items: [ItemIdentifierType]) { reconfiguredItemIdentifiers += items }

    public mutating func appendSections(_ ids: [SectionIdentifierType]) { sections += ids.map { (ID($0), []) } }
    public mutating func insertSections(_ ids: [SectionIdentifierType], beforeSection s: SectionIdentifierType) { sections.insert(contentsOf: ids.map { (ID($0), []) }, at: place(s)) }
    public mutating func insertSections(_ ids: [SectionIdentifierType], afterSection s: SectionIdentifierType) { sections.insert(contentsOf: ids.map { (ID($0), []) }, at: place(s) + 1) }
    public mutating func deleteSections(_ ids: [SectionIdentifierType]) { let gone = Set(ids.map { ID($0) }); sections.removeAll { gone.contains($0.id) } }
    public mutating func moveSection(_ s: SectionIdentifierType, beforeSection other: SectionIdentifierType) { let x = sections.remove(at: place(s)); sections.insert(x, at: place(other)) }
    public mutating func moveSection(_ s: SectionIdentifierType, afterSection other: SectionIdentifierType) { let x = sections.remove(at: place(s)); sections.insert(x, at: place(other) + 1) }
    public mutating func reloadSections(_ ids: [SectionIdentifierType]) { reloadedSections += ids.map { ID($0) } }

    private func place(_ s: S) -> Int { guard let n = indexOfSection(s) else { fatalError("Invalid section identifier for snapshot: \(s)") }; return n }
    private func find(_ i: I) -> (Int, Int)? { for (s, x) in sections.enumerated() { if let n = x.items.firstIndex(of: i) { return (s, n) } }; return nil }
    private func spot(_ i: I) -> (Int, Int) { guard let p = find(i) else { fatalError("Invalid item identifier specified: \(i)") }; return p }
    func path(_ i: I) -> IndexPath? { find(i).map { IndexPath(item: $0.1, section: $0.0) } }
    func item(_ p: IndexPath) -> I? { sections.indices.contains(p.section) && sections[p.section].items.indices.contains(p.item) ? sections[p.section].items[p.item] : nil }
    /// Without the marks for one update.
    var settled: Self { var s = self; s.reloadedSections = []; s.reloadedItemIdentifiers = []; s.reconfiguredItemIdentifiers = []; return s }
}

/// Objective-C sees a number in place of each section and item. Equal values get the same number.
final class _Numbers<Value: Hashable> {
    private var numbers: [Value: Int] = [:], values: [Int: Value] = [:], last = 0
    func number(_ v: Value) -> NSNumber {
        let n = numbers[v] ?? { last += 1; numbers[v] = last; return last }()
        values[n] = v  // the newest of several equal values
        return NSNumber(value: n)
    }
    func value(_ n: NSNumber) -> Value { values[n.intValue]! }
    func keep(_ used: Set<Value>) { for (v, n) in numbers where !used.contains(v) { numbers[v] = nil; values[n] = nil } }
}
final class _Differ<S: Hashable, I: Hashable> {
    var current = NSDiffableDataSourceSnapshot<S, I>()
    let sections = _Numbers<_SectionID<S>>(), items = _Numbers<I>()
    var outlines = false, handlers: Any?, moves: Any?  // see Outlines.swift and Reordering.swift
    func objc(_ s: NSDiffableDataSourceSnapshot<S, I>) -> _NSDiffableDataSourceSnapshot<NSNumber, NSNumber> {
        if !outlines { items.keep(Set(current.itemIdentifiers).union(s.itemIdentifiers)); sections.keep(Set(current.sections.map(\.id)).union(s.sections.map(\.id))) }
        let o = _NSDiffableDataSourceSnapshot<NSNumber, NSNumber>()
        for x in s.sections {
            let n = sections.number(x.id)
            o.appendSections(withIdentifiers: [n])
            if !x.items.isEmpty { o.appendItems(withIdentifiers: x.items.map(items.number), intoSectionWithIdentifier: n) }
        }
        if !s.reloadedSections.isEmpty { o.reloadSections(withIdentifiers: s.reloadedSections.map(sections.number)) }
        if !s.reloadedItemIdentifiers.isEmpty { o.reloadItems(withIdentifiers: s.reloadedItemIdentifiers.map(items.number)) }
        if !s.reconfiguredItemIdentifiers.isEmpty { o.reconfigureItems(withIdentifiers: s.reconfiguredItemIdentifiers.map(items.number)) }
        current = s.settled
        return o
    }
    func swift(_ o: _NSDiffableDataSourceSnapshot<NSNumber, NSNumber>) -> NSDiffableDataSourceSnapshot<S, I> {
        var s = NSDiffableDataSourceSnapshot<S, I>()
        for n in o.sectionIdentifiers {
            s.sections.append((sections.value(n), []))
            s.appendItems(o.itemIdentifiersInSection(withIdentifier: n).map(items.value))
        }
        return s
    }
}

open class UICollectionViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: _UICollectionViewDiffableDataSource<NSNumber, NSNumber> {
    public typealias CellProvider = (_ collectionView: UICollectionView, _ indexPath: IndexPath, _ itemIdentifier: ItemIdentifierType) -> UICollectionViewCell?
    public typealias SupplementaryViewProvider = (_ collectionView: UICollectionView, _ elementKind: String, _ indexPath: IndexPath) -> UICollectionReusableView?
    let differ: _Differ<SectionIdentifierType, ItemIdentifierType>
    public init(collectionView: UICollectionView, cellProvider: @escaping CellProvider) {
        let d = _Differ<SectionIdentifierType, ItemIdentifierType>(), items = d.items
        differ = d
        super.init(collectionView: collectionView) { cellProvider($0, $1, items.value($2)) }
    }
    @nonobjc open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> {
        guard differ.outlines else { return differ.current }
        return differ.swift(super.snapshot())  // items under a closed one aren't in the ordinary snapshot
    }
    @nonobjc open func apply(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        super.applySnapshot(differ.objc(snapshot), animatingDifferences: animatingDifferences, completion: completion)
    }
    @nonobjc open func applySnapshotUsingReloadData(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) {
        super.applySnapshot(usingReloadData: differ.objc(snapshot)); completion?()
    }
    @nonobjc open func itemIdentifier(for indexPath: IndexPath) -> ItemIdentifierType? { snapshot().item(indexPath) }
    @nonobjc open func indexPath(for itemIdentifier: ItemIdentifierType) -> IndexPath? { snapshot().path(itemIdentifier) }
    @nonobjc open func sectionIdentifier(for index: Int) -> SectionIdentifierType? { let s = snapshot().sections; return s.indices.contains(index) ? s[index].id.value : nil }
    @nonobjc open func index(for sectionIdentifier: SectionIdentifierType) -> Int? { snapshot().indexOfSection(sectionIdentifier) }
}

open class UITableViewDiffableDataSource<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable>: _UITableViewDiffableDataSource<NSNumber, NSNumber> {
    public typealias CellProvider = (_ tableView: UITableView, _ indexPath: IndexPath, _ itemIdentifier: ItemIdentifierType) -> UITableViewCell?
    let differ: _Differ<SectionIdentifierType, ItemIdentifierType>
    public init(tableView: UITableView, cellProvider: @escaping CellProvider) {
        let d = _Differ<SectionIdentifierType, ItemIdentifierType>(), items = d.items
        differ = d
        super.init(tableView: tableView) { cellProvider($0, $1, items.value($2)) }
    }
    @nonobjc open func snapshot() -> NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType> { differ.current }
    @nonobjc open func apply(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
        super.applySnapshot(differ.objc(snapshot), animatingDifferences: animatingDifferences, completion: completion)
    }
    @nonobjc open func applySnapshotUsingReloadData(_ snapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>, completion: (() -> Void)? = nil) {
        super.applySnapshot(usingReloadData: differ.objc(snapshot)); completion?()
    }
    @nonobjc open func itemIdentifier(for indexPath: IndexPath) -> ItemIdentifierType? { differ.current.item(indexPath) }
    @nonobjc open func indexPath(for itemIdentifier: ItemIdentifierType) -> IndexPath? { differ.current.path(itemIdentifier) }
    @nonobjc open func sectionIdentifier(for index: Int) -> SectionIdentifierType? { differ.current.sections.indices.contains(index) ? differ.current.sections[index].id.value : nil }
    @nonobjc open func index(for sectionIdentifier: SectionIdentifierType) -> Int? { differ.current.indexOfSection(sectionIdentifier) }
}
