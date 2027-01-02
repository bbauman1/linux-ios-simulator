import PencilKit
import UIKit

/// What looks or works differently on an iPad. The page comes from the launch argument `-page <name>`.
/// The small gray lines say how large a column or card is, what of it is covered, its margins and its size classes.
@MainActor func makePage(_ name: String) -> UIViewController {
    switch name {
    case "split-three": return SplitPage(style: .tripleColumn)
    case "split-overlay": return SplitPage(style: .doubleColumn, behavior: .overlay)
    case "split-displace": return SplitPage(style: .doubleColumn, behavior: .displace)
    case "split-classic": return classicSplit()
    case "sidebar-bands": return sidebarOverBands()
    case "tabs": return tabs(hasSidebar: false)
    case "tabs-sidebar": return tabs(hasSidebar: true)
    case "tabs-sections": return SectionTabs()
    case "tabs-many": return manyTabs()
    case "tabs-bars": return barsInTabs()
    case "tabs-split": return splitInTabs()
    case "tabs-accessory": return accessoryTabs(hasSidebar: false)
    case "tabs-accessory-sidebar": return accessoryTabs(hasSidebar: true)
    case "split-inspector": return inspectorSplit(.doubleColumn)
    case "split-inspector-three": return inspectorSplit(.tripleColumn)
    case "sheets": return UINavigationController(rootViewController: SheetsPage())
    case "margins": return UINavigationController(rootViewController: MarginsPage())
    case "lists": return UINavigationController(rootViewController: TablePage(style: .insetGrouped))
    case "lists-plain": return UINavigationController(rootViewController: TablePage(style: .plain))
    case "keys": return UINavigationController(rootViewController: KeysPage())
    case "menus": return UINavigationController(rootViewController: MenusPage())
    case "bars": return UINavigationController(rootViewController: BarsPage())
    case "share": return UINavigationController(rootViewController: SharePage())
    case "bar-popover": return UINavigationController(rootViewController: BarPopoverPage())
    case "bar-symbols": return UINavigationController(rootViewController: BarSymbolsPage())
    case "bar-groups": return groupsInTabs()
    case "symbol-names": return SymbolNamesPage()
    case "tools": return UINavigationController(rootViewController: ToolsPage())
    default: return SplitPage(style: .doubleColumn)
    }
}

// MARK: - Measuring

final class MetricsLabel: UILabel {
    private let name: String

    init(_ name: String, in view: UIView) {
        self.name = name
        super.init(frame: .zero)
        accessibilityIdentifier = "metrics-\(name)"
        font = .systemFont(ofSize: 11)
        textColor = .gray
        textAlignment = .center
        numberOfLines = 0
        translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(self)
        NSLayoutConstraint.activate([
            bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError() }

    func update() {
        guard let view = superview else { return }
        func text(_ value: CGFloat) -> String { String(format: "%g", (Double(value) * 100).rounded() / 100) }
        let place = view.convert(view.bounds, to: nil), safe = view.safeAreaInsets, margins = view.layoutMargins
        let readable = view.readableContentGuide.layoutFrame, traits = view.traitCollection
        self.text = "\(name): \(text(place.width)) x \(text(place.height)) at \(text(place.minX)), \(text(place.minY)), "
            + "safe \(text(safe.top)) \(text(safe.left)) \(text(safe.bottom)) \(text(safe.right)), "
            + "margins \(text(margins.left)) \(text(margins.right)), readable \(text(readable.minX)) \(text(readable.width)), "
            + "\(traits.horizontalSizeClass == .regular ? "regular" : "compact") x \(traits.verticalSizeClass == .regular ? "regular" : "compact")"
    }
}

class MeasuredPage: UIViewController {
    private var metrics: MetricsLabel?
    var metricsName: String { "page" }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        metrics = MetricsLabel(metricsName, in: view)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        metrics?.update()
    }
}

final class ContentPage: MeasuredPage {
    private let name: String
    init(_ title: String, name: String = "detail") {
        self.name = name
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }
    required init?(coder: NSCoder) { fatalError() }
    override var metricsName: String { name }

    override func viewDidLoad() {
        super.viewDidLoad()
        let label = UILabel()
        label.text = "Content of \(title ?? "")"
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
        ])
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "arrowshape.turn.up.left"), style: .plain, target: nil, action: nil)
    }
}

// MARK: - Split views

let folders = [("Inbox", "tray"), ("Drafts", "doc"), ("Sent", "paperplane"), ("Archive", "archivebox"), ("Trash", "trash")]

final class FolderPage: UICollectionViewController {
    private var source: UICollectionViewDiffableDataSource<String, String>!
    private var metrics: MetricsLabel?
    var picked: ((String) -> Void)?

    init() {
        var list = UICollectionLayoutListConfiguration(appearance: .sidebar)
        list.headerMode = .supplementary
        super.init(collectionViewLayout: UICollectionViewCompositionalLayout.list(using: list))
        title = "Folders"
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .edit)
        let row = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
            var content = UIListContentConfiguration.sidebarCell()
            content.text = name
            content.image = folders.first { $0.0 == name }.flatMap { UIImage(systemName: $0.1) }
            cell.contentConfiguration = content
            cell.accessibilityIdentifier = name
        }
        source = UICollectionViewDiffableDataSource(collectionView: collectionView) { list, path, name in
            list.dequeueConfiguredReusableCell(using: row, for: path, item: name)
        }
        let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(elementKind: UICollectionView.elementKindSectionHeader) { cell, _, path in
            var content = UIListContentConfiguration.sidebarHeader()
            content.text = path.section == 0 ? "Mail" : "Other"
            cell.contentConfiguration = content
        }
        source.supplementaryViewProvider = { list, _, path in list.dequeueConfiguredReusableSupplementary(using: header, for: path) }
        var rows = NSDiffableDataSourceSnapshot<String, String>()
        rows.appendSections(["Mail", "Other"])
        rows.appendItems(folders.prefix(3).map(\.0), toSection: "Mail")
        rows.appendItems(folders.suffix(2).map(\.0), toSection: "Other")
        source.apply(rows, animatingDifferences: false)
        collectionView.selectItem(at: IndexPath(item: 0, section: 0), animated: false, scrollPosition: [])
        metrics = MetricsLabel("sidebar", in: view)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        metrics?.update()
    }
    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt path: IndexPath) {
        if let name = source.itemIdentifier(for: path) { picked?(name) }
    }
}

final class TablePage: UITableViewController {
    private var metrics: MetricsLabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        title = title ?? "List"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .add)
        metrics = MetricsLabel("list", in: view)
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        metrics?.update()
    }
    override func numberOfSections(in tableView: UITableView) -> Int { 2 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? 3 : 8 }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { "Section \(section + 1)" }
    override func tableView(_ tableView: UITableView, cellForRowAt path: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: path)
        var content = cell.defaultContentConfiguration()
        content.text = "Row \(path.section + 1).\(path.row + 1)"
        content.secondaryText = "The first line of this row"
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt path: IndexPath) {
        show(ContentPage("Row \(path.section + 1).\(path.row + 1)"), sender: self)
    }
}

final class SplitPage: UISplitViewController {
    init(style: UISplitViewController.Style, behavior: UISplitViewController.SplitBehavior = .automatic) {
        super.init(style: style)
        preferredSplitBehavior = behavior
        let sidebar = FolderPage()
        sidebar.picked = { [weak self] in self?.setViewController(ContentPage($0), for: .secondary) }
        setViewController(sidebar, for: .primary)
        if style == .tripleColumn { setViewController(TablePage(style: .plain), for: .supplementary) }
        let detail = ContentPage("Inbox")
        detail.toolbarItems = [
            UIBarButtonItem(title: "All columns", primaryAction: UIAction(title: "All columns") { [weak self] _ in self?.show(.primary) }),
            UIBarButtonItem(title: "Only detail", primaryAction: UIAction(title: "Only detail") { [weak self] _ in
                guard let self else { return }
                UIView.animate(withDuration: 0.3) { self.preferredDisplayMode = .secondaryOnly }
            }),
        ]
        setViewController(detail, for: .secondary)
        detail.navigationController?.isToolbarHidden = false
    }
    required init?(coder: NSCoder) { fatalError() }
}

/// The older way, with two view controllers and a button of the split view's own.
@MainActor func classicSplit() -> UISplitViewController {
    let split = UISplitViewController()
    let detail = ContentPage("Detail")
    detail.navigationItem.leftBarButtonItem = split.displayModeButtonItem
    split.viewControllers = [UINavigationController(rootViewController: TablePage(style: .plain)), UINavigationController(rootViewController: detail)]
    return split
}

/// The column on the right, which came with iOS 26.
@MainActor func inspectorSplit(_ style: UISplitViewController.Style) -> UISplitViewController {
    let split = SplitPage(style: style)
    guard #available(iOS 26.0, *) else { return split }
    let inspector = ContentPage("Info", name: "inspector")
    split.setViewController(UINavigationController(rootViewController: inspector), for: .inspector)
    split.show(.inspector)
    let page = (split.viewController(for: .secondary) as? UINavigationController)?.topViewController ?? split.viewController(for: .secondary)
    let toggle = UIBarButtonItem(image: UIImage(systemName: "sidebar.trailing"), primaryAction: UIAction { [weak split] _ in
        guard let split else { return }
        if split.isShowing(.inspector) { split.hide(.inspector) } else { split.show(.inspector) }
    })
    toggle.accessibilityLabel = "Toggle Info"
    page?.loadViewIfNeeded()  // the page sets its own button when it loads
    page?.navigationItem.rightBarButtonItem = toggle
    return split
}

// MARK: - Tabs

/// A view of the app's own at the bottom, as players have it. It fills the room that it gets.
@MainActor func accessoryTabs(hasSidebar: Bool) -> UITabBarController {
    let tabs = tabs(hasSidebar: hasSidebar)
    guard #available(iOS 26.0, *) else { return tabs }
    let player = AccessoryView()
    player.accessibilityIdentifier = "player"
    tabs.bottomAccessory = UITabAccessory(contentView: player)
    tabs.tabBarMinimizeBehavior = .onScrollDown
    return tabs
}

final class AccessoryView: UIView {
    private let label = UILabel()
    override init(frame: CGRect) {
        super.init(frame: frame)
        label.font = .systemFont(ofSize: 13)
        label.numberOfLines = 0
        addSubview(label)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 16, dy: 2)
        let place = convert(bounds, to: nil)
        var kind = ""
        if #available(iOS 26.0, *) { kind = ["none", "regular", "inline"].indices.contains(traitCollection.tabAccessoryEnvironment.rawValue) ? "environment \(traitCollection.tabAccessoryEnvironment.rawValue)" : "other" }
        label.text = "player: \(place.width) x \(place.height) at \(place.minX), \(place.minY), \(kind)"
    }
}

@MainActor func tabs(hasSidebar: Bool) -> UITabBarController {
    func page(_ title: String) -> UIViewController {
        let page = TablePage(style: .plain)
        page.title = title
        return UINavigationController(rootViewController: page)
    }
    let tabs = UITabBarController()
    let library = UITab(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library") { _ in page("Library") }
    library.badgeValue = "3"
    let playlists = UITabGroup(title: "Playlists", image: UIImage(systemName: "music.note.list"), identifier: "playlists", children: [
        UITab(title: "Road Trip", image: UIImage(systemName: "car"), identifier: "trip") { _ in page("Road Trip") },
        UITab(title: "Dinner", image: UIImage(systemName: "fork.knife"), identifier: "dinner") { _ in page("Dinner") },
    ]) { _ in page("Playlists") }
    tabs.tabs = [
        UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "home") { _ in page("Home") },
        library,
        UITab(title: "Radio", image: UIImage(systemName: "dot.radiowaves.left.and.right"), identifier: "radio") { _ in page("Radio") },
        UISearchTab { _ in page("Search") },
        playlists,
    ]
    if hasSidebar { tabs.mode = .tabSidebar }
    return tabs
}

/// More tabs than fit at the top.
@MainActor func manyTabs() -> UITabBarController {
    let names = ["Home", "Library", "Radio", "Podcasts", "Audiobooks", "Downloads", "Favorites", "Settings", "Account"]
    let tabs = UITabBarController()
    tabs.tabs = names.map { name in
        UITab(title: name, image: UIImage(systemName: "star"), identifier: name) { _ in
            let page = TablePage(style: .plain)
            page.title = name
            // One without a navigation controller, for the list of tabs that an iPhone has.
            return name == "Downloads" ? page : UINavigationController(rootViewController: page)
        }
    } + [UISearchTab { _ in UINavigationController(rootViewController: TablePage(style: .plain)) }]
    return tabs
}

/// A split view in a tab: its sidebar and the row with the tabs meet at the top.
@MainActor func splitInTabs() -> UITabBarController {
    let tabs = UITabBarController()
    tabs.tabs = [
        UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "home") { _ in UINavigationController(rootViewController: ContentPage("Home")) },
        UITab(title: "Mail", image: UIImage(systemName: "envelope"), identifier: "mail") { _ in SplitPage(style: .doubleColumn) },
        UITab(title: "Radio", image: UIImage(systemName: "dot.radiowaves.left.and.right"), identifier: "radio") { _ in UINavigationController(rootViewController: ContentPage("Radio")) },
    ]
    tabs.selectedTab = tabs.tabs[1]
    return tabs
}

/// Everything that the sidebar of tabs can have besides tabs.
final class SectionTabs: UITabBarController, UITabBarController.Sidebar.Delegate {
    override func viewDidLoad() {
        super.viewDidLoad()
        func tab(_ title: String, _ symbol: String, _ placement: UITab.Placement = .automatic) -> UITab {
            let tab = UITab(title: title, image: UIImage(systemName: symbol), identifier: title.lowercased()) { _ in
                let page = TablePage(style: .plain)
                page.title = title
                return UINavigationController(rootViewController: page)
            }
            tab.preferredPlacement = placement
            return tab
        }
        let groups = [("Playlists", ["Road Trip", "Dinner"]), ("Closed", ["Hidden Row"]), ("Inline", ["Loose"])].map { title, children in
            UITabGroup(title: title, image: UIImage(systemName: "folder"), identifier: title.lowercased(), children: children.map { tab($0, "music.note") }) { _ in
                let page = TablePage(style: .plain)
                page.title = title
                return UINavigationController(rootViewController: page)
            }
        }
        groups[0].sidebarActions = [UIAction(title: "New Playlist", image: UIImage(systemName: "plus")) { _ in groups[0].children.append(tab("Added", "star")) }]
        if #available(iOS 26.1, *) { groups[1].isCollapsedByDefault = true }
        groups[2].sidebarAppearance = .inline
        mode = .tabSidebar
        sidebar.delegate = self
        var header = UIListContentConfiguration.sidebarHeader()
        header.text = "Header"
        sidebar.headerContentConfiguration = header
        var footer = UIListContentConfiguration.sidebarCell()
        footer.text = "Footer"
        footer.secondaryText = "Below all rows"
        sidebar.footerContentConfiguration = footer
        let bottom = UIButton(configuration: .plain())
        bottom.configuration?.title = "Bottom Bar"
        sidebar.bottomBarView = bottom
        tabs = [tab("Home", "house"), tab("Pinned", "pin", .pinned), tab("Fixed", "lock", .fixed), tab("Optional", "questionmark", .optional), tab("Archive", "archivebox", .sidebarOnly)] + groups
    }
    func tabBarController(_ tabBarController: UITabBarController, sidebar: UITabBarController.Sidebar, itemFor request: UITabSidebarItem.Request) -> UITabSidebarItem {
        let item = UITabSidebarItem(request: request)
        if case .tab(let tab) = request.content, tab.identifier == "optional" {
            var content = item.defaultContentConfiguration()
            content.secondaryText = "A second line"
            item.contentConfiguration = content
            item.accessories = [.label(text: "7")]
        }
        return item
    }
}

// MARK: - Sheets

final class SheetPage: MeasuredPage {
    private let field = UITextField()
    override var metricsName: String { "sheet" }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Sheet"
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.dismiss(animated: true) })
        field.placeholder = "Name"
        field.borderStyle = .roundedRect
        field.accessibilityIdentifier = "name"
        field.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(field)
        NSLayoutConstraint.activate([
            field.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            field.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            field.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
        ])
    }
}

final class NotePage: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        preferredContentSize = CGSize(width: 200, height: 80)
        let label = UILabel()
        label.text = "A small note"
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
        ])
    }
}

final class SheetsPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Sheets"
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        func add(_ title: String, _ id: String, _ action: @escaping (UIButton) -> Void) {
            let button = UIButton(type: .system)
            button.setTitle(title, for: .normal)
            button.accessibilityIdentifier = id
            button.addAction(UIAction { action($0.sender as! UIButton) }, for: .touchUpInside)
            stack.addArrangedSubview(button)
        }
        func sheet(_ style: UIModalPresentationStyle, size: CGSize? = nil, change: ((UIViewController) -> Void)? = nil) -> (UIButton) -> Void {
            { [weak self] _ in
                let page = UINavigationController(rootViewController: SheetPage())
                page.modalPresentationStyle = style
                if let size { page.preferredContentSize = size }
                change?(page)
                self?.present(page, animated: true)
            }
        }
        add("Automatic", "sheet", sheet(.automatic))
        add("Page sheet", "page", sheet(.pageSheet))
        add("Form sheet", "form", sheet(.formSheet))
        add("Form sheet of its own size", "sized", sheet(.formSheet, size: CGSize(width: 400, height: 300)))
        add("Medium height", "medium", sheet(.pageSheet) { $0.sheetPresentationController?.detents = [.medium(), .large()] })
        add("Attached to the edge", "edge", sheet(.pageSheet) {
            $0.sheetPresentationController?.detents = [.medium(), .large()]
            $0.sheetPresentationController?.prefersEdgeAttachedInCompactHeight = true
            $0.sheetPresentationController?.prefersGrabberVisible = true
        })
        func popover(_ directions: UIPopoverArrowDirection) -> (UIButton) -> Void {
            { [weak self] button in
                let note = NotePage()
                note.modalPresentationStyle = .popover
                note.popoverPresentationController?.sourceView = button
                note.popoverPresentationController?.permittedArrowDirections = directions
                self?.present(note, animated: true)
            }
        }
        add("Popover", "popover", popover(.any))
        add("Popover to the side", "side", popover(.left))
        add("Alert", "alert") { [weak self] _ in
            let alert = UIAlertController(title: "Delete photo?", message: "This cannot be undone.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive))
            self?.present(alert, animated: true)
        }
        add("Choices", "choices") { [weak self] button in
            let choices = UIAlertController(title: "Photo", message: "Choose an action.", preferredStyle: .actionSheet)
            choices.addAction(UIAlertAction(title: "Save", style: .default))
            choices.addAction(UIAlertAction(title: "Share", style: .default))
            choices.addAction(UIAlertAction(title: "Delete", style: .destructive))
            choices.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            choices.popoverPresentationController?.sourceView = button
            self?.present(choices, animated: true)
        }
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
        ])
        let info = UIBarButtonItem(image: UIImage(systemName: "info.circle"), primaryAction: UIAction { [weak self] in
            let note = NotePage()
            note.modalPresentationStyle = .popover
            note.popoverPresentationController?.barButtonItem = $0.sender as? UIBarButtonItem
            self?.present(note, animated: true)
        })
        info.accessibilityIdentifier = "info"
        navigationItem.rightBarButtonItem = info
    }
}

// MARK: - Margins and bars

/// Texts that keep to the view's margins and to the width that is good for reading.
final class MarginsPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Margins"
        navigationController?.navigationBar.prefersLargeTitles = true
        let words = "A text that is long enough to need several lines, so that its width can be seen well. It says nothing else. "
        var top = view.safeAreaLayoutGuide.topAnchor
        for guide in [view.layoutMarginsGuide, view.readableContentGuide] {
            let label = UILabel()
            label.text = words + words + words
            label.numberOfLines = 0
            label.backgroundColor = .secondarySystemBackground
            label.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(label)
            NSLayoutConstraint.activate([
                label.topAnchor.constraint(equalTo: top, constant: 20),
                label.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
                label.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            ])
            top = label.bottomAnchor
        }
    }
}

final class BarsPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bars"
        navigationItem.style = .editor
        navigationItem.customizationIdentifier = "bars"
        navigationItem.centerItemGroups = ["bold", "italic", "underline"].map {
            UIBarButtonItem(title: $0.capitalized, image: UIImage(systemName: $0)).creatingFixedGroup()
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .action)
        navigationItem.searchController = UISearchController()
        toolbarItems = [UIBarButtonItem(title: "Export"), .flexibleSpace(), UIBarButtonItem(systemItem: .trash)]
        navigationController?.isToolbarHidden = false
    }
}

/// The share sheet from a button in the bar and from one in the page. The last two buttons forget to say where they are, which stops an app on an iPad.
final class SharePage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Share"
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .action, primaryAction: UIAction { [weak self] action in
            self?.share("https://swift.org") { $0.barButtonItem = action.sender as? UIBarButtonItem }
        })
        let rows: [(String, (UIButton) -> Void)] = [
            ("Share text", { [weak self] button in self?.share("Hello") { $0.sourceView = button; $0.sourceRect = button.bounds } }),
            ("Choices without a place", { [weak self] _ in
                let choices = UIAlertController(title: "Pick", message: nil, preferredStyle: .actionSheet)
                choices.addAction(UIAlertAction(title: "One", style: .default))
                self?.present(choices, animated: true)
            }),
            ("Popover without a place", { [weak self] _ in
                let page = UIViewController()
                page.modalPresentationStyle = .popover
                self?.present(page, animated: true)
            }),
        ]
        for (index, row) in rows.enumerated() {
            let button = UIButton(type: .system, primaryAction: UIAction(title: row.0) { row.1($0.sender as! UIButton) })
            button.frame = CGRect(x: 40, y: 400 + 80 * index, width: 240, height: 44)
            view.addSubview(button)
        }
    }

    private func share(_ text: String, place: (UIPopoverPresentationController) -> Void) {
        let sheet = UIActivityViewController(activityItems: [URL(string: text).flatMap { $0.scheme == nil ? nil : $0 } ?? text], applicationActivities: nil)
        sheet.popoverPresentationController.map(place)
        present(sheet, animated: true)
    }
}

// MARK: - Keyboards and menus

/// One field. The launch argument `-keys <name>` chooses its keyboard, `-return <name>` its return key.
final class KeysPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Keys"
        let types: [String: UIKeyboardType] = [
            "email": .emailAddress, "url": .URL, "web": .webSearch, "twitter": .twitter, "numbers": .numbersAndPunctuation,
            "number": .numberPad, "decimal": .decimalPad, "phone": .phonePad, "name": .namePhonePad, "ascii": .asciiCapable,
        ]
        let returns: [String: UIReturnKeyType] = ["go": .go, "search": .search, "send": .send, "done": .done, "continue": .continue]
        let field = UITextField(frame: CGRect(x: 40, y: 140, width: 400, height: 44)), defaults = UserDefaults.standard
        field.borderStyle = .roundedRect
        field.placeholder = "Text"
        field.accessibilityIdentifier = "field"
        field.isSecureTextEntry = defaults.string(forKey: "keys") == "secure"
        field.keyboardType = types[defaults.string(forKey: "keys") ?? ""] ?? .default
        field.returnKeyType = returns[defaults.string(forKey: "return") ?? ""] ?? .default
        view.addSubview(field)
    }
}

/// Buttons with menus from the top to the bottom, at the left and at the right.
final class MenusPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Menus"
        for (index, y) in [140, 480, 600, 720, 900, 1080].enumerated() {
            for isRight in [false, true] {
                let button = UIButton(type: .system)
                button.setTitle("Menu \(index + 1)", for: .normal)
                button.accessibilityIdentifier = "\(isRight ? "right" : "left")-\(index + 1)"
                button.frame = CGRect(x: isRight ? view.bounds.width - 140 : 40, y: CGFloat(y), width: 100, height: 44)
                if isRight { button.autoresizingMask = .flexibleLeftMargin }
                button.showsMenuAsPrimaryAction = true
                button.menu = UIMenu(children: [
                    UIMenu(title: "Edit", options: .displayInline, children: [
                        UIAction(title: "Copy", image: UIImage(systemName: "doc.on.doc")) { _ in },
                        UIAction(title: "Share", image: UIImage(systemName: "square.and.arrow.up")) { _ in },
                    ]),
                    UIMenu(title: "Sort by", image: UIImage(systemName: "arrow.up.arrow.down"), children: [
                        UIAction(title: "Name", state: .on) { _ in }, UIAction(title: "Date") { _ in },
                    ]),
                    UIAction(title: "Delete", image: UIImage(systemName: "trash"), attributes: .destructive) { _ in },
                ])
                view.addSubview(button)
            }
        }
    }
}

// MARK: - A sidebar over plain colors

/// Bands of gray and color that go on under an empty sidebar, to measure what its glass makes of them.
final class BandsPage: UIViewController {
    static let colors: [[CGFloat]] = [0, 32, 64, 96, 128, 160, 192, 224, 255].map { [$0, $0, $0] } + [
        [255, 0, 0], [0, 255, 0], [0, 0, 255], [255, 255, 0], [0, 255, 255], [255, 0, 255], [128, 64, 64], [64, 64, 128],
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        for (index, color) in Self.colors.enumerated() {
            let band = UIView(frame: CGRect(x: 0, y: 100 + 64 * index, width: 2000, height: 64))
            band.backgroundColor = UIColor(red: color[0] / 255, green: color[1] / 255, blue: color[2] / 255, alpha: 1)
            view.addSubview(band)
        }
    }
}

@MainActor func sidebarOverBands() -> UIViewController {
    let split = UISplitViewController(style: .doubleColumn)
    split.preferredSplitBehavior = .overlay
    split.preferredDisplayMode = .secondaryOnly
    split.setViewController(UIViewController(), for: .primary)
    split.setViewController(BandsPage(), for: .secondary)
    return split
}

/// What shares the row with the tabs: small titles, something in the middle, and more buttons than there is room for.
@MainActor func barsInTabs() -> UITabBarController {
    func buttons(_ names: [String]) -> [UIBarButtonItem] { names.map { UIBarButtonItem(image: UIImage(systemName: $0), style: .plain, target: nil, action: nil) } }
    func tab(_ name: String, _ title: String, _ number: Int, _ change: @escaping @MainActor (UINavigationItem, UIViewController) -> Void) -> UITab {
        UITab(title: name, image: UIImage(systemName: "\(number).circle"), identifier: name) { _ in
            let page = TablePage(style: .plain)
            page.title = title
            page.navigationItem.largeTitleDisplayMode = .never
            change(page.navigationItem, page)
            return UINavigationController(rootViewController: page)
        }
    }
    let tabs = UITabBarController()
    tabs.tabs = [
        tab("Small", "Small title", 1) { item, _ in item.rightBarButtonItems = buttons(["plus"]) },
        tab("Middle", "Middle", 2) { item, _ in
            let button = UIButton(type: .system)
            button.setTitle("Dec 2026", for: .normal)
            item.titleView = button
            item.leftBarButtonItems = buttons(["folder"])
            item.rightBarButtonItems = buttons(["ellipsis"])
        },
        tab("Picker", "Picker", 3) { item, _ in
            let parts = UISegmentedControl(items: ["Income", "Spending"])
            parts.selectedSegmentIndex = 0
            item.titleView = parts
        },
        tab("Many", "Many buttons", 4) { item, _ in
            item.leftBarButtonItems = buttons(["folder", "tray", "doc", "book", "bell", "tag"])
            item.rightBarButtonItems = buttons(["plus", "trash", "pencil", "flag", "star", "heart"])
        },
        tab("Search", "With search", 5) { item, _ in
            item.searchController = UISearchController(searchResultsController: nil)
            item.rightBarButtonItems = buttons(["plus"])
        },
    ]
    return tabs
}

// MARK: - Title bars, popovers from their buttons, and what symbols are called

final class BarPopoverPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Popovers"
        let open = { [weak self] (action: UIAction) in
            let page = UIViewController()
            page.view.backgroundColor = .systemYellow
            page.preferredContentSize = CGSize(width: 260, height: 180)
            page.modalPresentationStyle = .popover
            page.popoverPresentationController?.barButtonItem = action.sender as? UIBarButtonItem
            self?.present(page, animated: true)
        }
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Start", primaryAction: UIAction(title: "Start", handler: open))
        navigationItem.rightBarButtonItem = UIBarButtonItem(primaryAction: UIAction(image: UIImage(systemName: "star"), handler: open))
    }
}

/// How far symbols in a bar are from each other, without tabs in the way.
final class BarSymbolsPage: MeasuredPage {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Symbols"
        func buttons(_ names: [String]) -> [UIBarButtonItem] {
            names.map { UIBarButtonItem(image: UIImage(systemName: $0), style: .plain, target: nil, action: nil) }
        }
        navigationItem.leftBarButtonItems = buttons(["folder", "tag"])
        navigationItem.rightBarButtonItems = buttons(["plus", "ellipsis.circle", "square.and.arrow.up"])
        toolbarItems = [.flexibleSpace()] + buttons(["trash", "pencil"])
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.isToolbarHidden = false
    }
}

/// Groups in the middle of a bar that has an iPad's tabs in the middle too.
@MainActor func groupsInTabs() -> UITabBarController {
    let page = MeasuredPage()
    page.title = "Groups"
    let items = ["bold", "italic", "underline"].map { UIBarButtonItem(image: UIImage(systemName: $0), style: .plain, target: nil, action: nil) }
    page.navigationItem.style = .editor
    page.navigationItem.centerItemGroups = items.map { $0.creatingFixedGroup() }
    page.navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done)
    let tabs = UITabBarController()
    tabs.tabs = ["Groups", "Second", "Third"].map { name in
        UITab(title: name, image: UIImage(systemName: "circle"), identifier: name) { _ in UINavigationController(rootViewController: name == "Groups" ? page : UIViewController()) }
    }
    return tabs
}

/// Buttons with only a symbol. What each is called is in the accessibility tree, in this order.
final class SymbolNamesPage: UIViewController {
    static let names = [
        "plus", "minus", "xmark", "checkmark", "ellipsis", "ellipsis.circle", "magnifyingglass", "gear", "gearshape", "trash", "pencil", "square.and.pencil",
        "square.and.arrow.up", "square.and.arrow.down", "arrow.up", "arrow.down", "arrow.left", "arrow.right", "arrow.clockwise", "arrow.counterclockwise", "chevron.left", "chevron.right", "chevron.up", "chevron.down",
        "house", "person", "person.2", "person.crop.circle", "bell", "bell.fill", "envelope", "phone", "message", "bubble.left", "paperplane", "paperclip",
        "photo", "camera", "video", "mic", "play", "play.fill", "pause", "stop", "backward", "forward", "speaker.wave.2", "music.note",
        "heart", "heart.fill", "star", "star.fill", "bookmark", "tag", "flag", "folder", "doc", "doc.text", "book", "tray",
        "calendar", "clock", "timer", "map", "location", "globe", "lock", "lock.open", "key", "eye", "eye.slash", "hand.thumbsup",
        "info.circle", "questionmark.circle", "exclamationmark.triangle", "line.3.horizontal", "line.3.horizontal.decrease.circle", "list.bullet", "square.grid.2x2", "slider.horizontal.3", "cart", "creditcard", "gift", "wifi",
    ]
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        for (index, name) in Self.names.enumerated() {
            let button = UIButton(type: .system)
            button.setImage(UIImage(systemName: name), for: .normal)
            button.accessibilityIdentifier = name
            button.frame = CGRect(x: 16 + 60 * (index % 6), y: 70 + 50 * (index / 6), width: 56, height: 44)
            view.addSubview(button)
        }
    }
}

// MARK: - Drawing

/// Apple's drawing tools above a canvas that takes fingers too. The line at the bottom says what the tools cover.
final class ToolsPage: UIViewController, PKToolPickerObserver {
    private let canvas = PKCanvasView(), tools = PKToolPicker()
    private lazy var metrics = MetricsLabel("tools", in: view)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Drawing"
        view.backgroundColor = .systemBackground
        canvas.drawingPolicy = .anyInput
        canvas.backgroundColor = .clear
        canvas.frame = view.bounds
        canvas.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(canvas)
        tools.addObserver(canvas)
        tools.addObserver(self)
        tools.setVisible(true, forFirstResponder: canvas)
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        canvas.becomeFirstResponder()
        toolPickerFramesObscuredDidChange(tools)
    }
    func toolPickerFramesObscuredDidChange(_ toolPicker: PKToolPicker) {
        let covered = toolPicker.frameObscured(in: view)
        metrics.text = covered.isNull ? "covers nothing" : "covers \(Int(covered.minX)), \(Int(covered.minY)), \(Int(covered.width)) x \(Int(covered.height))"
        view.bringSubviewToFront(metrics)
    }
}
