import Foundation

/// The snapshot that a fetched results controller gives its delegate. It belongs to UIKit on Apple's systems; here Core Data has to
/// see it too, without UIKit. The Swift form is UIKit's NSDiffableDataSourceSnapshot.
open class NSDiffableDataSourceSnapshotReference: NSObject, NSCopying {
  private var sections: [(id: AnyHashable, items: [AnyHashable])] = []
  public private(set) var reloadedSectionIdentifiers: [Any] = [], reloadedItemIdentifiers: [Any] = [], reconfiguredItemIdentifiers: [Any] = []
  public override init() { super.init() }
  private func hashable(_ id: Any) -> AnyHashable {
    guard let id = id as? AnyHashable else { fatalError("Identifiers of a snapshot have to be hashable: \(id)") }
    return id
  }
  private func place(_ section: Any) -> Int {
    let id = hashable(section)
    guard let place = sections.firstIndex(where: { $0.id == id }) else { fatalError("Invalid section identifier for snapshot: \(section)") }
    return place
  }

  public var numberOfItems: Int { sections.reduce(0) { $0 + $1.items.count } }
  public var numberOfSections: Int { sections.count }
  public var sectionIdentifiers: [Any] { sections.map(\.id.base) }
  public var itemIdentifiers: [Any] { sections.flatMap { $0.items.map(\.base) } }
  public func numberOfItems(inSection section: Any) -> Int { sections[place(section)].items.count }
  public func itemIdentifiersInSection(withIdentifier section: Any) -> [Any] { sections[place(section)].items.map(\.base) }
  public func sectionIdentifier(forSectionContainingItemIdentifier item: Any) -> Any? { let id = hashable(item); return sections.first { $0.items.contains(id) }?.id.base }
  public func index(ofItemIdentifier item: Any) -> Int { let id = hashable(item); return sections.flatMap(\.items).firstIndex(of: id) ?? NSNotFound }
  public func index(ofSectionIdentifier section: Any) -> Int { let id = hashable(section); return sections.firstIndex { $0.id == id } ?? NSNotFound }

  public func appendSections(withIdentifiers ids: [Any]) { sections += ids.map { (hashable($0), []) } }
  public func deleteSections(withIdentifiers ids: [Any]) { let gone = Set(ids.map(hashable)); sections.removeAll { gone.contains($0.id) } }
  public func reloadSections(withIdentifiers ids: [Any]) { reloadedSectionIdentifiers += ids }
  public func appendItems(withIdentifiers ids: [Any]) {
    precondition(!sections.isEmpty, "There are currently no sections in the data source. Please add a section first.")
    sections[sections.count - 1].items += ids.map(hashable)
  }
  public func appendItems(withIdentifiers ids: [Any], intoSectionWithIdentifier section: Any) { sections[place(section)].items += ids.map(hashable) }
  public func deleteItems(withIdentifiers ids: [Any]) { let gone = Set(ids.map(hashable)); for s in sections.indices { sections[s].items.removeAll { gone.contains($0) } } }
  public func deleteAllItems() { sections = [] }
  public func reloadItems(withIdentifiers ids: [Any]) { reloadedItemIdentifiers += ids }
  public func reconfigureItems(withIdentifiers ids: [Any]) { reconfiguredItemIdentifiers += ids }

  public func copy(with zone: NSZone? = nil) -> Any {
    let made = NSDiffableDataSourceSnapshotReference(); made.sections = sections; made.reloadedSectionIdentifiers = reloadedSectionIdentifiers
    made.reloadedItemIdentifiers = reloadedItemIdentifiers; made.reconfiguredItemIdentifiers = reconfiguredItemIdentifiers; return made
  }
}
