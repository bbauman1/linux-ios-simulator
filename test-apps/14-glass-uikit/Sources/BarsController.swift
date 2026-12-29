import UIKit

/// A tab bar with a search tab, an accessory above it, and grouped bar buttons, all over scrolling stripes.
/// The tab bar shrinks when the page scrolls down.
final class BarsController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()
        tabs = [
            UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "home") { _ in Self.page("Home") },
            UITab(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library") { _ in Self.page("Library") },
            UISearchTab { _ in Self.page("Search") },
        ]
        tabBarMinimizeBehavior = .onScrollDown
        let label = UILabel()
        label.text = "Now playing"
        label.textAlignment = .center
        label.accessibilityIdentifier = "accessory"
        bottomAccessory = UITabAccessory(contentView: label)
    }

    private static func page(_ title: String) -> UIViewController { UINavigationController(rootViewController: StripesViewController(title: title)) }
}

final class StripesViewController: UIViewController {
    init(title: String) {
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView(frame: view.bounds)
        scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        let stripes = StripesView(count: 40, width: 440)
        scroll.addSubview(stripes)
        scroll.contentSize = CGSize(width: view.bounds.width, height: stripes.bounds.height)
        view.addSubview(scroll)

        func item(_ symbol: String, _ label: String) -> UIBarButtonItem {
            let item = UIBarButtonItem(image: UIImage(systemName: symbol), primaryAction: UIAction { _ in })
            item.image = UIImage(systemName: symbol)
            item.accessibilityLabel = label
            return item
        }
        let done = UIBarButtonItem(title: "Done", primaryAction: UIAction(title: "Done") { _ in })
        done.style = .prominent
        // Items are listed from the trailing edge. The space splits them into two pieces of glass.
        navigationItem.rightBarButtonItems = [done, .fixedSpace(), item("square.and.arrow.up", "Share"), item("heart", "Like")]
    }
}
