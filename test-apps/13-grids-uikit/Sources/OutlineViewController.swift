import UIKit

/// A list whose folders open and close, built with section snapshots.
final class OutlineViewController: UIViewController {
    private static let folders = [("Fruit", ["Apple", "Banana", "Cherry"]), ("Vegetables", ["Carrot", "Leek"]), ("Drinks", ["Coffee", "Tea", "Water"])]
    private var dataSource: UICollectionViewDiffableDataSource<Int, String>!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Outline"
        let layout = UICollectionViewCompositionalLayout.list(using: UICollectionLayoutListConfiguration(appearance: .insetGrouped))
        let collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(collectionView)

        let row = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
            var content = cell.defaultContentConfiguration()
            content.text = name
            cell.contentConfiguration = content
            cell.accessories = Self.folders.contains { $0.0 == name } ? [.outlineDisclosure(options: .init(style: .header))] : []
            cell.accessibilityIdentifier = "row-\(name)"
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { view, indexPath, name in
            view.dequeueConfiguredReusableCell(using: row, for: indexPath, item: name)
        }
        var snapshot = NSDiffableDataSourceSectionSnapshot<String>()
        for (folder, names) in Self.folders {
            snapshot.append([folder])
            snapshot.append(names, to: folder)
        }
        snapshot.expand(["Fruit"])
        dataSource.apply(snapshot, to: 0, animatingDifferences: false)
    }
}
