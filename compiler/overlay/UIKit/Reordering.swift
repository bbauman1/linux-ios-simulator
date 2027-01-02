// What an app hears when the user drags an item to another place. UIKit keeps the items as numbers, as in Lists.swift.

public struct NSDiffableDataSourceTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
  public let initialSnapshot, finalSnapshot: NSDiffableDataSourceSnapshot<SectionIdentifierType, ItemIdentifierType>
  public let difference: CollectionDifference<ItemIdentifierType>
  public let sectionTransactions: [NSDiffableDataSourceSectionTransaction<SectionIdentifierType, ItemIdentifierType>]
}
public struct NSDiffableDataSourceSectionTransaction<SectionIdentifierType: Hashable, ItemIdentifierType: Hashable> {
  public let sectionIdentifier: SectionIdentifierType
  public let initialSnapshot, finalSnapshot: NSDiffableDataSourceSectionSnapshot<ItemIdentifierType>
  public let difference: CollectionDifference<ItemIdentifierType>
}

extension _Differ {
  func swift(_ t: _NSDiffableDataSourceTransaction<NSNumber, NSNumber>) -> NSDiffableDataSourceTransaction<S, I> {
    let old = swift(t.initialSnapshot), new = swift(t.finalSnapshot)
    return .init(initialSnapshot: old, finalSnapshot: new, difference: new.itemIdentifiers.difference(from: old.itemIdentifiers), sectionTransactions: t.sectionTransactions.map {
      let a = items.swift($0.initialSnapshot), b = items.swift($0.finalSnapshot)
      return .init(sectionIdentifier: sections.value($0.sectionIdentifier).value, initialSnapshot: a, finalSnapshot: b, difference: b.items.difference(from: a.items))
    })
  }
}

extension UICollectionViewDiffableDataSource {
  public struct ReorderingHandlers {
    /// Items can't be moved without it.
    public var canReorderItem: ((ItemIdentifierType) -> Bool)?
    public var willReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?
    public var didReorder: ((NSDiffableDataSourceTransaction<SectionIdentifierType, ItemIdentifierType>) -> Void)?
    public init() {}
  }
  public var reorderingHandlers: ReorderingHandlers {
    get { differ.moves as? ReorderingHandlers ?? .init() }
    set {
      differ.moves = newValue
      let o = _UICollectionViewDiffableDataSourceReorderingHandlers<NSNumber, NSNumber>(), differ = differ
      o.canReorderItemHandler = newValue.canReorderItem.map { f in { f(differ.items.value($0)) } }
      o.willReorderHandler = { t in
        let t = differ.swift(t)
        newValue.willReorder?(t)
        differ.current = t.finalSnapshot
      }
      o.didReorderHandler = newValue.didReorder.map { f in { f(differ.swift($0)) } }
      __reorderingHandlers = o
    }
  }
}
