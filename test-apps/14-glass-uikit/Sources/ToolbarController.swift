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

/// A bar above the keyboard with a text field and a button that opens a menu, to see what the keyboard does meanwhile.
final class KeyboardMenuController: StripesViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        var look = UIButton.Configuration.glass()
        look.image = UIImage(systemName: "plus")
        let more = UIButton(configuration: look), field = UITextField(), row = UIStackView()
        more.accessibilityLabel = "Attach"
        more.menu = UIMenu(children: ["First", "Second", "Third"].map { UIAction(title: $0) { _ in } })
        more.showsMenuAsPrimaryAction = true
        field.placeholder = "Message"
        field.accessibilityIdentifier = "message"
        field.borderStyle = .roundedRect
        row.spacing = 8
        row.alignment = .center
        row.addArrangedSubview(more)
        row.addArrangedSubview(field)
        row.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(row)
        NSLayoutConstraint.activate([
            more.widthAnchor.constraint(equalToConstant: 44), more.heightAnchor.constraint(equalToConstant: 44), field.heightAnchor.constraint(equalToConstant: 44),
            row.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), row.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            row.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -8),
        ])
    }
}
