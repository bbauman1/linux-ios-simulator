import UIKit

/// Compositional layout: a horizontal carousel of featured products above a two-column grid, with section headers.
final class ShopViewController: UICollectionViewController {
    private enum Section: String, CaseIterable { case featured = "Featured", all = "Everything" }

    private let cart: Cart
    private var products: [Product] = []

    init(cart: Cart) {
        self.cart = cart
        super.init(collectionViewLayout: UICollectionViewCompositionalLayout { index, environment in
            let isFeatured = index == 0
            let columnWidth = (environment.container.effectiveContentSize.width - 48) / 2
            let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: isFeatured ? .fractionalWidth(1) : .absolute(columnWidth), heightDimension: .fractionalHeight(1)))
            let group = NSCollectionLayoutGroup.horizontal(
                layoutSize: .init(widthDimension: isFeatured ? .absolute(260) : .fractionalWidth(1), heightDimension: .absolute(isFeatured ? 200 : 230)),
                repeatingSubitem: item, count: isFeatured ? 1 : 2)
            group.interItemSpacing = .fixed(16)
            let section = NSCollectionLayoutSection(group: group)
            section.interGroupSpacing = 16
            section.contentInsets = .init(top: 8, leading: 16, bottom: 24, trailing: 16)
            if isFeatured { section.orthogonalScrollingBehavior = .groupPaging }
            section.boundarySupplementaryItems = [.init(
                layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .absolute(30)),
                elementKind: UICollectionView.elementKindSectionHeader, alignment: .top)]
            return section
        })
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Shop"
        collectionView.register(ProductCell.self, forCellWithReuseIdentifier: "product")
        collectionView.register(HeaderView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "header")
        Task {
            products = (try? await Product.load()) ?? []
            collectionView.reloadData()
        }
    }

    private func products(in section: Int) -> [Product] {
        Section.allCases[section] == .featured ? products.filter(\.featured) : products
    }

    override func numberOfSections(in collectionView: UICollectionView) -> Int { products.isEmpty ? 0 : Section.allCases.count }

    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { products(in: section).count }

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "product", for: indexPath) as! ProductCell
        let product = products(in: indexPath.section)[indexPath.item]
        cell.show(product, id: "\(Section.allCases[indexPath.section])-\(product.id)")
        return cell
    }

    override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "header", for: indexPath) as! HeaderView
        header.label.text = Section.allCases[indexPath.section].rawValue
        return header
    }

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        let product = products(in: indexPath.section)[indexPath.item]
        navigationController?.pushViewController(ProductViewController(product: product, cart: cart), animated: true)
    }
}

final class HeaderView: UICollectionReusableView {
    let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = .preferredFont(forTextStyle: .headline)
        label.frame = bounds
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(label)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

final class ProductCell: UICollectionViewCell {
    private let image = UIImageView()
    private let name = UILabel()
    private let price = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        image.contentMode = .scaleAspectFill
        image.clipsToBounds = true
        image.layer.cornerRadius = 14
        image.layer.cornerCurve = .continuous
        name.font = .preferredFont(forTextStyle: .subheadline)
        price.font = .preferredFont(forTextStyle: .footnote)
        price.textColor = .secondaryLabel
        image.setContentHuggingPriority(.defaultLow, for: .vertical)
        image.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        let stack = UIStackView(arrangedSubviews: [image, name, price])
        stack.axis = .vertical
        stack.spacing = 4
        stack.frame = contentView.bounds
        stack.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        contentView.addSubview(stack)
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func show(_ product: Product, id: String) {
        image.image = UIImage(named: product.image)
        name.text = product.name
        price.text = product.price.asPrice
        accessibilityLabel = "\(product.name), \(product.price.asPrice)"
        accessibilityIdentifier = id
    }
}
