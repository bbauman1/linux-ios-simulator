// Section snapshots: lists whose items hold other items. UIKit keeps them as numbers, as in Lists.swift.

public struct NSDiffableDataSourceSectionSnapshot<ItemIdentifierType: Hashable> {
  typealias I = ItemIdentifierType
  private var children: [I?: [I]] = [:], parents: [I: I?] = [:], open: Set<I> = []
  public init() {}

  private func below(_ parent: I?, _ into: (I) -> Bool) -> [I] { (children[parent] ?? []).flatMap { [$0] + (into($0) ? below($0, into) : []) } }
  public var items: [ItemIdentifierType] { below(nil) { _ in true } }
  public var rootItems: [ItemIdentifierType] { children[nil] ?? [] }
  public var visibleItems: [ItemIdentifierType] { below(nil) { open.contains($0) } }
  public var expandedItems: [ItemIdentifierType] { items.filter(open.contains) }

  private func known(_ i: I) -> I? {
    guard let parent = parents[i] else { fatalError("Item identifier isn't in this snapshot: \(i)") }
    return parent
  }
  private mutating func add(_ items: [I], under parent: I?, at place: Int) {
    for i in items { precondition(parents[i] == nil, "Item identifiers have to be unique: \(i)"); parents[i] = .some(parent) }
    children[parent, default: []].insert(contentsOf: items, at: place)
  }
  private func place(_ i: I) -> (parent: I?, at: Int) { let parent = known(i); return (parent, children[parent]!.firstIndex(of: i)!) }

  public mutating func append(_ items: [ItemIdentifierType], to parent: ItemIdentifierType? = nil) {
    if let parent { _ = known(parent) }
    add(items, under: parent, at: children[parent]?.count ?? 0)
  }
  public mutating func insert(_ items: [ItemIdentifierType], before item: ItemIdentifierType) { let p = place(item); add(items, under: p.parent, at: p.at) }
  public mutating func insert(_ items: [ItemIdentifierType], after item: ItemIdentifierType) { let p = place(item); add(items, under: p.parent, at: p.at + 1) }
  /// Deletes the items and everything under them.
  public mutating func delete(_ items: [ItemIdentifierType]) {
    for i in items where parents[i] != nil {
      let p = place(i)
      children[p.parent]!.remove(at: p.at)
      for gone in [i] + below(i, { _ in true }) { children[gone] = nil; parents[gone] = nil; open.remove(gone) }
    }
  }
  public mutating func deleteAll() { self = Self() }
  public mutating func expand(_ items: [ItemIdentifierType]) { for i in items { _ = known(i); open.insert(i) } }
  public mutating func collapse(_ items: [ItemIdentifierType]) { for i in items { _ = known(i); open.remove(i) } }

  private mutating func graft(_ s: Self, under parent: I?, at place: Int) {
    add(s.rootItems, under: parent, at: place)
    for i in s.items { if let below = s.children[i], !below.isEmpty { add(below, under: i, at: 0) } }
    open.formUnion(s.open)
  }
  public mutating func replace(childrenOf parent: ItemIdentifierType, using snapshot: Self) {
    _ = known(parent)
    delete(children[parent] ?? []); graft(snapshot, under: parent, at: 0)
  }
  public mutating func insert(_ snapshot: Self, before item: ItemIdentifierType) { let p = place(item); graft(snapshot, under: p.parent, at: p.at) }
  public mutating func insert(_ snapshot: Self, after item: ItemIdentifierType) { let p = place(item); graft(snapshot, under: p.parent, at: p.at + 1) }

  public func isExpanded(_ item: ItemIdentifierType) -> Bool { open.contains(item) }
  public func isVisible(_ item: ItemIdentifierType) -> Bool {
    var i = item
    while let parent = known(i) { if !open.contains(parent) { return false }; i = parent }
    return true
  }
  public func contains(_ item: ItemIdentifierType) -> Bool { parents[item] != nil }
  public func level(of item: ItemIdentifierType) -> Int { var n = 0, i = item; while let parent = known(i) { n += 1; i = parent }; return n }
  public func index(of item: ItemIdentifierType) -> Int? { items.firstIndex(of: item) }
  public func parent(of child: ItemIdentifierType) -> ItemIdentifierType? { known(child) }
  public func snapshot(of parent: ItemIdentifierType, includingParent: Bool = false) -> Self {
    var s = Self()
    if includingParent { s.append([parent]) }
    s.children[includingParent ? parent : nil] = children[parent] ?? []
    for i in children[parent] ?? [] { s.parents[i] = .some(includingParent ? parent : nil) }
    for i in below(parent, { _ in true }) { if let c = children[i] { s.children[i] = c; for x in c { s.parents[x] = .some(i) } } }
    s.open = open.filter { s.parents[$0] != nil }
    return s
  }
  public func visualDescription() -> String { items.map { String(repeating: "  ", count: level(of: $0)) + (isExpanded($0) ? "- " : "+ ") + "\($0)" }.joined(separator: "\n") }
}

extension _Numbers {
  func objc(_ s: NSDiffableDataSourceSectionSnapshot<Value>) -> _NSDiffableDataSourceSectionSnapshot<NSNumber> {
    let o = _NSDiffableDataSourceSectionSnapshot<NSNumber>()
    for i in s.items { o.appendItems([number(i)], intoParentItem: s.parent(of: i).map(number)) }
    o.expandItems(s.expandedItems.map(number))
    return o
  }
  func swift(_ o: _NSDiffableDataSourceSectionSnapshot<NSNumber>) -> NSDiffableDataSourceSectionSnapshot<Value> {
    var s = NSDiffableDataSourceSectionSnapshot<Value>()
    for n in o.items { s.append([value(n)], to: o.parent(ofChildItem: n).map(value)) }
    s.expand(o.expandedItems.map(value))
    return s
  }
}

extension UICollectionViewDiffableDataSource {
  public func apply(_ snapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>, to section: SectionIdentifierType, animatingDifferences: Bool = true, completion: (() -> Void)? = nil) {
    differ.outlines = true
    super.applySnapshot(differ.items.objc(snapshot), toSection: differ.sections.number(.init(section)), animatingDifferences: animatingDifferences, completion: completion)
  }
  public func snapshot(for section: SectionIdentifierType) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType> {
    differ.items.swift(super.snapshot(forSection: differ.sections.number(.init(section))))
  }

  /// What to ask and tell when the user opens or closes an item.
  public struct SectionSnapshotHandlers {
    public var shouldExpandItem: ((ItemIdentifierType) -> Bool)?, willExpandItem: ((ItemIdentifierType) -> Void)?
    public var shouldCollapseItem: ((ItemIdentifierType) -> Bool)?, willCollapseItem: ((ItemIdentifierType) -> Void)?
    public var snapshotForExpandingParent: ((ItemIdentifierType, NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>) -> NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>)?
    public init() {}
  }
  public var sectionSnapshotHandlers: SectionSnapshotHandlers {
    get { differ.handlers as? SectionSnapshotHandlers ?? .init() }
    set {
      differ.handlers = newValue
      let items = differ.items, o = _UICollectionViewDiffableDataSourceSectionSnapshotHandlers<AnyObject>()
      func number(_ x: Any) -> ItemIdentifierType { items.value(x as! NSNumber) }
      o.shouldExpandItemHandler = newValue.shouldExpandItem.map { f in { f(number($0)) } }
      o.willExpandItemHandler = newValue.willExpandItem.map { f in { f(number($0)) } }
      o.shouldCollapseItemHandler = newValue.shouldCollapseItem.map { f in { f(number($0)) } }
      o.willCollapseItemHandler = newValue.willCollapseItem.map { f in { f(number($0)) } }
      o.snapshotForExpandingParentItemHandler = newValue.snapshotForExpandingParent.map { f in { parent, now in
        unsafeDowncast(items.objc(f(number(parent), items.swift(unsafeDowncast(now, to: _NSDiffableDataSourceSectionSnapshot<NSNumber>.self)))), to: _NSDiffableDataSourceSectionSnapshot<AnyObject>.self)
      } }
      __sectionSnapshotHandlers = o
    }
  }
}
