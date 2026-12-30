// Section snapshots, moving items and list accessories.
import UIKit

@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }

        var tree = NSDiffableDataSourceSectionSnapshot<String>()
        tree.append(["Fruit", "Drinks"])
        tree.append(["Apple", "Banana"], to: "Fruit")
        tree.append(["Tea"], to: "Drinks")
        tree.expand(["Fruit"])
        check("visible", tree.visibleItems == ["Fruit", "Apple", "Banana", "Drinks"] && tree.items.count == 5)
        check("levels", tree.level(of: "Apple") == 1 && tree.parent(of: "Tea") == "Drinks" && !tree.isVisible("Tea"))
        var copy = tree
        copy.delete(["Fruit"])
        check("delete", copy.items == ["Drinks", "Tea"] && tree.contains("Apple"))
        copy.insert(tree.snapshot(of: "Fruit", includingParent: true), after: "Drinks")
        check("graft", copy.items == ["Drinks", "Tea", "Fruit", "Apple", "Banana"] && copy.isExpanded("Fruit"))
        copy.replace(childrenOf: "Fruit", using: .init())
        check("replace", copy.items == ["Drinks", "Tea", "Fruit"])
        check("description", tree.visualDescription().hasPrefix("- Fruit\n  * Apple\n"))

        let view = UICollectionView(frame: CGRect(x: 0, y: 0, width: 393, height: 700), collectionViewLayout: UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped)))
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        window.addSubview(view)
        window.isHidden = false
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
            var c = cell.defaultContentConfiguration()
            c.text = name
            cell.contentConfiguration = c
            cell.accessories = [.delete(), .multiselect(), .insert(), .reorder(), .detail(actionHandler: {}), .outlineDisclosure(options: .init(style: .header))]
        }
        let source = UICollectionViewDiffableDataSource<Int, String>(collectionView: view) { v, p, name in v.dequeueConfiguredReusableCell(using: row, for: p, item: name) }
        source.apply(tree, to: 0, animatingDifferences: false)
        view.layoutIfNeeded()
        check("rows", view.numberOfItems(inSection: 0) == 4 && source.snapshot(for: 0).items == tree.items)
        check("indented", (view.cellForItem(at: IndexPath(item: 1, section: 0)) as? UICollectionViewListCell)?.indentationLevel == 1)
        check("accessories come back", (view.cellForItem(at: IndexPath(item: 1, section: 0)) as? UICollectionViewListCell)?.accessories.count == 6)
        var opened: [String] = []
        source.sectionSnapshotHandlers.willExpandItem = { opened.append($0) }
        source.simToggle?(IndexPath(item: 3, section: 0))
        view.layoutIfNeeded()
        check("opens", opened == ["Drinks"] && source.snapshot().itemIdentifiers == ["Fruit", "Apple", "Banana", "Drinks", "Tea"] && view.numberOfItems(inSection: 0) == 5)

        check("moves need a handler", !source.collectionView(view, canMoveItemAt: IndexPath(item: 1, section: 0)))
        var moved: NSDiffableDataSourceTransaction<Int, String>?
        source.reorderingHandlers.canReorderItem = { $0 != "Fruit" }
        source.reorderingHandlers.willReorder = { moved = $0 }
        check("handler decides", source.collectionView(view, canMoveItemAt: IndexPath(item: 1, section: 0)) && !source.collectionView(view, canMoveItemAt: IndexPath(item: 0, section: 0)))
        check("starts", view.beginInteractiveMovementForItem(at: IndexPath(item: 1, section: 0)))
        view.updateInteractiveMovementTargetPosition(view.layoutAttributesForItem(at: IndexPath(item: 2, section: 0))!.center)
        view.endInteractiveMovement()
        check("moved", moved?.finalSnapshot.itemIdentifiers == ["Fruit", "Banana", "Apple", "Drinks", "Tea"] && source.itemIdentifier(for: IndexPath(item: 2, section: 0)) == "Apple")
        check("tree follows", source.snapshot(for: 0).parent(of: "Apple") == "Fruit" && moved?.sectionTransactions.count == 1 && moved?.difference.count == 2)
        print(failed == 0 ? "ok" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
