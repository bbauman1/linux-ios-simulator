import UIKit

private let symbols = ["star", "heart", "flag", "bell", "tag", "bolt", "leaf", "moon", "cloud", "book", "gift", "cart"]

@MainActor private func button(_ symbol: String) -> UIBarButtonItem {
    UIBarButtonItem(title: symbol.capitalized, image: UIImage(systemName: symbol), primaryAction: nil, menu: nil)
}

final class ButtonsController: UINavigationController {
    convenience init(count: Int) {
        let page = FactsController(title: "Buttons")
        page.navigationItem.rightBarButtonItems = symbols.prefix(count).reversed().map { button($0) }
        self.init(rootViewController: page)
    }
}

/// A page that was opened from another one, with a text button, a prominent one and a pinned one.
final class ButtonKindsController: UINavigationController {
    convenience init() {
        let first = UIViewController(), page = FactsController(title: "Kinds")
        first.title = "First"
        self.init(rootViewController: first)
        let done = button("checkmark")
        done.style = .prominent
        page.navigationItem.rightBarButtonItems = [done, button("arrow.up"), UIBarButtonItem(title: "Select", primaryAction: UIAction { _ in })]
        page.navigationItem.pinnedTrailingGroup = UIBarButtonItemGroup(barButtonItems: [button("pin")], representativeItem: nil)
        pushViewController(page, animated: false)
    }
}

final class BottomController: UINavigationController {
    convenience init() {
        let page = FactsController(title: "Bottom")
        page.navigationItem.rightBarButtonItem = button("plus")
        page.toolbarItems = [button("square.and.arrow.up"), .flexibleSpace(), button("trash")]
        self.init(rootViewController: page)
        isToolbarHidden = false
    }
}

final class LargeTitleController: UINavigationController {
    convenience init() {
        let page = RowsController(style: .plain)
        page.title = "Large title"
        self.init(rootViewController: page)
        navigationBar.prefersLargeTitles = true
    }
}

final class RowsController: UITableViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.accessibilityIdentifier = "rows"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 30 }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = "Row \(indexPath.row + 1)"
        cell.contentConfiguration = content
        return cell
    }
}

final class TabsController: UITabBarController {
    convenience init(count: Int, buttons: Int = 0) {
        self.init(nibName: nil, bundle: nil)
        viewControllers = symbols.prefix(count).enumerated().map { index, symbol in
            let page = buttons == 0 ? FactsController(title: symbol.capitalized) : ButtonsController(count: buttons)
            page.tabBarItem = UITabBarItem(title: symbol.capitalized, image: UIImage(systemName: symbol), tag: index)
            return page
        }
    }
}
