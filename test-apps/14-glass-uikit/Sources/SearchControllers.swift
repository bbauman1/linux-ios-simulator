import UIKit

/// Search in an ordinary tab, and the field that a search tab opens.
final class SearchTabsController: UITabBarController {
    private let activatesSearch: Bool

    /// With `activatesSearch`, choosing the search tab also starts a search, which may turn the tab bar into the field.
    init(activatesSearch: Bool = false) {
        self.activatesSearch = activatesSearch
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let search = UISearchTab { _ in Self.page("Everything") }
        search.automaticallyActivatesSearch = activatesSearch
        tabs = [
            UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "home") { _ in Self.page("Home") },
            UITab(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library") { _ in
                UINavigationController(rootViewController: StripesViewController(title: "Library"))
            },
            search,
        ]
    }

    private static func page(_ title: String) -> UIViewController { UINavigationController(rootViewController: SearchableStripesViewController(title: title)) }
}

/// Stripes whose number contains what is typed.
final class SearchableStripesViewController: UIViewController, UISearchResultsUpdating {
    private let scroll = UIScrollView(), result = UILabel()
    private var stripes: StripesView?

    init(title: String) {
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        scroll.frame = view.bounds
        scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(scroll)
        result.frame = CGRect(x: 0, y: 16, width: view.bounds.width, height: 21)
        result.autoresizingMask = .flexibleWidth
        result.textAlignment = .center
        result.accessibilityIdentifier = "result"
        scroll.addSubview(result)
        show("")

        let search = UISearchController(searchResultsController: nil)
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Find a stripe"
        navigationItem.searchController = search
    }

    func updateSearchResults(for searchController: UISearchController) { show(searchController.searchBar.text ?? "") }

    private func show(_ query: String) {
        result.text = query.isEmpty ? "All stripes" : "With \(query)"
        stripes?.removeFromSuperview()
        let stripes = StripesView(count: 40, width: 440, containing: query)
        stripes.frame.origin.y = 53
        scroll.addSubview(stripes)
        scroll.contentSize = CGSize(width: view.bounds.width, height: stripes.frame.maxY)
        self.stripes = stripes
    }
}
