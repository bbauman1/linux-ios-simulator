import UIKit

/// Effect views that only constraints to their content views give a size.
final class BlurViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Blur"
        view.backgroundColor = .systemYellow
        let direct = effect(margin: 0), roomy = effect(margin: 12), held = UIView()
        held.translatesAutoresizingMaskIntoConstraints = false
        held.accessibilityIdentifier = "holder"
        let inside = effect(margin: 0)
        view.addSubview(direct)
        view.addSubview(roomy)
        view.addSubview(held)
        held.addSubview(inside)
        let top = view.safeAreaLayoutGuide.topAnchor, middle = view.centerXAnchor
        NSLayoutConstraint.activate([
            direct.topAnchor.constraint(equalTo: top, constant: 20), direct.centerXAnchor.constraint(equalTo: middle),
            roomy.topAnchor.constraint(equalTo: top, constant: 100), roomy.centerXAnchor.constraint(equalTo: middle),
            held.topAnchor.constraint(equalTo: top, constant: 200), held.centerXAnchor.constraint(equalTo: middle),
            inside.topAnchor.constraint(equalTo: held.topAnchor), inside.bottomAnchor.constraint(equalTo: held.bottomAnchor),
            inside.leadingAnchor.constraint(equalTo: held.leadingAnchor), inside.trailingAnchor.constraint(equalTo: held.trailingAnchor),
        ])
    }

    private func effect(margin: CGFloat) -> UIVisualEffectView {
        let effect = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial)), label = UILabel()
        effect.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Label in a blur"
        effect.contentView.addSubview(label)
        let content = effect.contentView
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: content.topAnchor, constant: margin),
            label.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -margin),
            label.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: margin),
            label.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -margin),
        ])
        return effect
    }
}

/// Lists made by a section provider, with headers and footers. The collection view keeps its own background color.
final class ListViewController: UIViewController {
    private let appearance: UICollectionLayoutListConfiguration.Appearance
    private var source: UICollectionViewDiffableDataSource<Int, String>?

    init(appearance: UICollectionLayoutListConfiguration.Appearance) {
        self.appearance = appearance
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "List"
        let appearance = appearance
        let layout = UICollectionViewCompositionalLayout { section, environment in
            var configuration = UICollectionLayoutListConfiguration(appearance: appearance)
            configuration.headerMode = .supplementary
            configuration.footerMode = .supplementary
            if section == 1 { configuration.separatorConfiguration.bottomSeparatorInsets.leading = 84 }
            return .list(using: configuration, layoutEnvironment: environment)
        }
        let list = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        list.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(list)
        let cell = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, item in
            var content = cell.defaultContentConfiguration()
            content.text = item
            cell.contentConfiguration = content
        }
        source = .init(collectionView: list) { view, path, item in
            view.dequeueConfiguredReusableCell(using: cell, for: path, item: item)
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { view, _, _ in
            var content = appearance == .plain ? UIListContentConfiguration.plainHeader() : .groupedHeader()
            content.text = "Header"
            view.contentConfiguration = content
        }
        let footer = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionFooter
        ) { view, _, _ in
            var content = appearance == .plain ? UIListContentConfiguration.plainFooter() : .groupedFooter()
            content.text = "Footer"
            view.contentConfiguration = content
        }
        source?.supplementaryViewProvider = { view, kind, path in
            kind == UICollectionView.elementKindSectionHeader
                ? view.dequeueConfiguredReusableSupplementary(using: header, for: path)
                : view.dequeueConfiguredReusableSupplementary(using: footer, for: path)
        }
        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0, 1])
        snapshot.appendItems(["One", "Two", "Three"], toSection: 0)
        snapshot.appendItems(["Four", "Five"], toSection: 1)
        source?.apply(snapshot, animatingDifferences: false)
    }
}

/// Four rows of cards, 260 points wide with 16 between them, that scroll sideways in different ways.
final class PagingViewController: UIViewController, UICollectionViewDataSource {
    private let ways: [UICollectionLayoutSectionOrthogonalScrollingBehavior] = [
        .groupPagingCentered, .groupPaging, .continuousGroupLeadingBoundary, .paging,
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Paging"
        view.backgroundColor = .systemBackground
        let ways = ways
        let layout = UICollectionViewCompositionalLayout { index, _ in
            let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .fractionalWidth(1), heightDimension: .fractionalHeight(1)))
            let size = NSCollectionLayoutSize(widthDimension: .absolute(260), heightDimension: .absolute(110))
            let section = NSCollectionLayoutSection(group: .horizontal(layoutSize: size, subitems: [item]))
            section.interGroupSpacing = 16
            section.contentInsets = .init(top: 20, leading: 18, bottom: 20, trailing: 18)
            section.orthogonalScrollingBehavior = ways[index]
            return section
        }
        let grid = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        grid.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        grid.register(CardCell.self, forCellWithReuseIdentifier: "card")
        grid.dataSource = self
        view.addSubview(grid)
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int { ways.count }
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { 6 }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "card", for: indexPath)
        (cell as? CardCell)?.label.text = "\(indexPath.section)-\(indexPath.item)"
        return cell
    }
}

final class CardCell: UICollectionViewCell {
    let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .systemTeal
        label.frame = contentView.bounds
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        label.textAlignment = .center
        contentView.addSubview(label)
    }

    required init?(coder: NSCoder) { fatalError("not used") }
}

/// Menus with small and medium elements, and a palette.
final class MenusViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Menus"
        view.backgroundColor = .systemBackground
        let four = [("Cut", "scissors"), ("Copy", "doc.on.doc"), ("Paste", "doc.on.clipboard"), ("Share", "square.and.arrow.up")]
        let menus: [(String, UIMenu)] = [
            ("Small", group(four, .small)), ("Medium", group(Array(four.prefix(3)), .medium)),
            ("Two", group(Array(four.prefix(2)), .small)), ("Words", group(four.prefix(3).map { ($0.0, "") }, .small)),
            ("Five", group(four + [("Trash", "trash")], .small)), ("Palette", palette()),
        ]
        for (index, (name, menu)) in menus.enumerated() {
            let button = UIButton(configuration: .gray())
            button.setTitle(name, for: .normal)
            button.accessibilityIdentifier = name.lowercased()
            button.showsMenuAsPrimaryAction = true
            button.menu = UIMenu(children: [menu, action("Other", ""), action("Last", "star")])
            button.frame = CGRect(x: 16 + CGFloat(index % 3) * 122, y: 120 + CGFloat(index / 3) * 60, width: 112, height: 44)
            view.addSubview(button)
        }
    }

    private func action(_ title: String, _ symbol: String, on: Bool = false) -> UIAction {
        UIAction(title: title, image: symbol.isEmpty ? nil : UIImage(systemName: symbol), state: on ? .on : .off) { _ in }
    }

    private func group(_ parts: [(String, String)], _ size: UIMenu.ElementSize) -> UIMenu {
        UIMenu(options: .displayInline, preferredElementSize: size, children: parts.map { action($0.0, $0.1) })
    }

    private func palette() -> UIMenu {
        let colors: [UIColor] = [.systemRed, .systemOrange, .systemGreen, .systemBlue]
        return UIMenu(options: [.displayInline, .displayAsPalette, .singleSelection], children: colors.enumerated().map { index, color in
            UIAction(title: "Color \(index)", image: UIImage(systemName: "circle.fill")?.withTintColor(color, renderingMode: .alwaysOriginal),
                     state: index == 1 ? .on : .off) { _ in }
        })
    }
}

/// Close buttons: as large as they want, larger, tinted, disabled, and one that is held down.
final class CloseViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Close"
        view.backgroundColor = .systemBackground
        let status = UILabel(frame: CGRect(x: 16, y: 120, width: 361, height: 24))
        status.accessibilityIdentifier = "status"
        view.addSubview(status)
        for index in 0..<4 {
            let button = UIButton(type: .close)
            button.accessibilityIdentifier = "close-\(index)"
            button.sizeToFit()
            if index == 0 { status.text = "\(button.intrinsicContentSize)" }
            if index == 1 { button.bounds.size = CGSize(width: 60, height: 60) }
            if index == 2 { button.tintColor = .systemRed }
            if index == 3 { button.isEnabled = false }
            button.center = CGPoint(x: 60 + CGFloat(index) * 90, y: 200)
            view.addSubview(button)
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close)
    }
}

/// A title view that only its content gives a size.
final class TitleViewController: UIViewController {
    private let subtitle = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let name = UILabel()
        name.text = "Name"
        name.font = .preferredFont(forTextStyle: .headline)
        name.textAlignment = .center
        subtitle.text = "Online"
        subtitle.font = .preferredFont(forTextStyle: .caption1)
        subtitle.textAlignment = .center
        let stack = UIStackView(arrangedSubviews: [name, subtitle])
        stack.axis = .vertical
        stack.accessibilityIdentifier = "stack"
        navigationItem.titleView = stack
        let button = UIButton(configuration: .gray(), primaryAction: UIAction(title: "Longer") { [weak self] _ in
            self?.subtitle.text = "Was online a few minutes ago"
        })
        button.frame = CGRect(x: 16, y: 120, width: 120, height: 44)
        view.addSubview(button)
    }
}

/// Empty and filled fields in an app that goes from right to left. The keyboard is Apple's English one.
final class FieldsViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Fields"
        view.backgroundColor = .systemBackground
        for (index, words) in [("Name", ""), ("\u{0627}\u{0644}\u{0627}\u{0633}\u{0645}", ""), ("Name", "\u{0633}\u{0644}\u{0627}\u{0645}")].enumerated() {
            let field = UITextField(frame: CGRect(x: 16, y: 120 + CGFloat(index) * 60, width: 361, height: 44))
            field.borderStyle = .roundedRect
            field.placeholder = words.0
            field.text = words.1
            field.accessibilityIdentifier = "field-\(index)"
            view.addSubview(field)
        }
        let text = UITextView(frame: CGRect(x: 16, y: 300, width: 361, height: 80))
        text.backgroundColor = .secondarySystemBackground
        text.accessibilityIdentifier = "text"
        view.addSubview(text)
    }
}
