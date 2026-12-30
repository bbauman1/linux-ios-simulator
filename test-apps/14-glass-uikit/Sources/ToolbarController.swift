import UIKit

/// A bar at the bottom of a page, with grouped buttons. "Select" swaps its items for others.
final class ToolbarController: UINavigationController {
    private let page = StripesViewController(title: "Toolbar")

    override func viewDidLoad() {
        super.viewDidLoad()
        setViewControllers([page], animated: false)
        page.loadViewIfNeeded()
        page.view.backgroundColor = .systemBackground  // otherwise the black window shows behind the bar
        page.navigationItem.rightBarButtonItems = nil
        show(isSelecting: false, animated: false)
        setToolbarHidden(false, animated: false)
    }

    private func show(isSelecting: Bool, animated: Bool) {
        func symbol(_ name: String, _ label: String) -> UIBarButtonItem {
            let item = UIBarButtonItem(image: UIImage(systemName: name), primaryAction: UIAction { _ in })
            item.image = UIImage(systemName: name)
            item.accessibilityLabel = label
            return item
        }
        func text(_ title: String, _ action: @escaping () -> Void) -> UIBarButtonItem {
            UIBarButtonItem(title: title, primaryAction: UIAction(title: title) { _ in action() })
        }
        if isSelecting {
            let status = UILabel()
            status.text = "2 selected"
            status.accessibilityIdentifier = "status"
            let done = text("Done") { [weak self] in self?.show(isSelecting: false, animated: true) }
            done.style = .prominent
            page.setToolbarItems([symbol("trash", "Delete"), .flexibleSpace(), UIBarButtonItem(customView: status), .flexibleSpace(), done], animated: animated)
        } else {
            let select = text("Select") { [weak self] in self?.show(isSelecting: true, animated: true) }
            page.setToolbarItems([symbol("heart", "Like"), symbol("square.and.arrow.up", "Share"), .flexibleSpace(), select, .fixedSpace(), symbol("square.and.pencil", "New")], animated: animated)
        }
    }
}
