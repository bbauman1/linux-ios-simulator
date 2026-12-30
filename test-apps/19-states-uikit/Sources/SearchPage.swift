import UIKit

/// A list with search that dims the page, and scopes. With `tokens`, it opens with two tokens in the field.
final class SearchViewController: RowsViewController {
    private let tokens: Bool
    private let search = UISearchController(searchResultsController: nil)
    override var rows: [String] { (1...20).map { "Song \($0)" } }

    init(tokens: Bool) {
        self.tokens = tokens
        super.init(style: .plain)
        title = "Music"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.navigationBar.prefersLargeTitles = true
        search.obscuresBackgroundDuringPresentation = true
        search.searchBar.placeholder = "Songs"
        search.searchBar.searchTextField.accessibilityIdentifier = "search"
        if !tokens {
            search.searchBar.scopeButtonTitles = ["All", "Downloaded", "Shared"]
        }
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard tokens else { return }
        let field = search.searchBar.searchTextField
        field.tokens = [
            UISearchToken(icon: UIImage(systemName: "person.fill"), text: "Ana"),
            UISearchToken(icon: nil, text: "2024"),
        ]
        search.isActive = true
    }
}
