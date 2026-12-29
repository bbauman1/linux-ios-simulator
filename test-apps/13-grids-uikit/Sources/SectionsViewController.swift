import UIKit

/// A compositional layout: cards that scroll sideways and snap, then two grids with different columns.
/// Headers stay at the top while their section scrolls. Every fourth grid tile has a badge.
final class SectionsViewController: UIViewController {
    struct Item: Hashable {
        let section: Int
        let number: Int
    }

    private static let titles = ["Cards", "Three Columns", "Mixed Sizes"]
    private var dataSource: UICollectionViewDiffableDataSource<Int, Item>!

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Sections"
        view.backgroundColor = .systemBackground
        let layout = UICollectionViewCompositionalLayout { section, _ in Self.makeSection(section) }
        let collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.accessibilityIdentifier = "sections"
        view.addSubview(collectionView)

        let cell = UICollectionView.CellRegistration<TileCell, Item> { cell, _, item in
            cell.show(item.number, id: ["card", "tile", "mixed"][item.section])
        }
        let header = UICollectionView.SupplementaryRegistration<LabelView>(elementKind: "header") { view, _, indexPath in
            view.backgroundColor = .systemBackground
            view.label.text = Self.titles[indexPath.section]
            view.label.font = .systemFont(ofSize: 20, weight: .bold)
            view.label.accessibilityIdentifier = "header-\(indexPath.section)"
        }
        let badge = UICollectionView.SupplementaryRegistration<LabelView>(elementKind: "badge") { view, _, indexPath in
            view.isHidden = indexPath.item % 4 != 0
            view.backgroundColor = .systemRed
            view.layer.cornerRadius = 11
            view.label.text = "!"
            view.label.textColor = .white
            view.label.textAlignment = .center
            view.label.font = .systemFont(ofSize: 13, weight: .bold)
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { view, indexPath, item in
            view.dequeueConfiguredReusableCell(using: cell, for: indexPath, item: item)
        }
        dataSource.supplementaryViewProvider = { view, kind, indexPath in
            view.dequeueConfiguredReusableSupplementary(using: kind == "badge" ? badge : header, for: indexPath)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, Item>()
        for (section, count) in [6, 15, 15].enumerated() {
            snapshot.appendSections([section])
            snapshot.appendItems((0..<count).map { Item(section: section, number: $0) })
        }
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    private static func size(_ width: NSCollectionLayoutDimension, _ height: NSCollectionLayoutDimension) -> NSCollectionLayoutSize {
        NSCollectionLayoutSize(widthDimension: width, heightDimension: height)
    }

    private static func makeSection(_ index: Int) -> NSCollectionLayoutSection {
        let full = size(.fractionalWidth(1), .fractionalHeight(1))
        let section: NSCollectionLayoutSection
        switch index {
        case 0:
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size(.absolute(280), .absolute(140)), subitems: [NSCollectionLayoutItem(layoutSize: full)])
            section = NSCollectionLayoutSection(group: group)
            section.orthogonalScrollingBehavior = .groupPaging
        case 1:
            let badge = NSCollectionLayoutSupplementaryItem(
                layoutSize: size(.absolute(22), .absolute(22)), elementKind: "badge",
                containerAnchor: NSCollectionLayoutAnchor(edges: [.top, .trailing], absoluteOffset: CGPoint(x: 6, y: -6)))
            let item = NSCollectionLayoutItem(layoutSize: size(.fractionalWidth(1 / 3), .fractionalHeight(1)), supplementaryItems: [badge])
            let group = NSCollectionLayoutGroup.horizontal(layoutSize: size(.fractionalWidth(1), .absolute(100)), repeatingSubitem: item, count: 3)
            group.interItemSpacing = .fixed(12)
            section = NSCollectionLayoutSection(group: group)
        default:
            // One large tile beside two stacked small ones.
            let large = NSCollectionLayoutItem(layoutSize: size(.fractionalWidth(0.6), .fractionalHeight(1)))
            large.contentInsets.trailing = 12
            let small = NSCollectionLayoutItem(layoutSize: size(.fractionalWidth(1), .fractionalHeight(0.5)))
            let column = NSCollectionLayoutGroup.vertical(layoutSize: size(.fractionalWidth(0.4), .fractionalHeight(1)), repeatingSubitem: small, count: 2)
            column.interItemSpacing = .fixed(12)
            section = NSCollectionLayoutSection(group: .horizontal(layoutSize: size(.fractionalWidth(1), .absolute(200)), subitems: [large, column]))
        }
        section.interGroupSpacing = 12
        section.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 24, trailing: 16)
        let header = NSCollectionLayoutBoundarySupplementaryItem(layoutSize: size(.fractionalWidth(1), .absolute(44)), elementKind: "header", alignment: .top)
        header.pinToVisibleBounds = true
        header.zIndex = 2
        section.boundarySupplementaryItems = [header]
        section.supplementaryContentInsetsReference = .none
        return section
    }
}
