import UIKit

/// A pull-down menu with sections, a submenu, a disabled and a destructive item, a pop-up button that keeps a choice,
/// a context menu on a card, and a menu in the navigation bar.
final class MenusViewController: UIViewController, UIContextMenuInteractionDelegate {
    private let status = UILabel()
    private let options = UIButton(configuration: .filled())
    private let size = UIButton(configuration: .gray())
    private let card = UILabel()
    private var sort = "Name"

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Menus"
        view.backgroundColor = .systemBackground

        status.accessibilityIdentifier = "status"
        report("None")

        options.setTitle("Options", for: .normal)
        options.showsMenuAsPrimaryAction = true
        options.accessibilityIdentifier = "options"
        updateOptionsMenu()

        size.menu = UIMenu(children: ["Small", "Medium", "Large"].map { name in
            UIAction(title: name, state: name == "Medium" ? .on : .off) { [weak self] _ in self?.report(name) }
        })
        size.showsMenuAsPrimaryAction = true
        size.changesSelectionAsPrimaryAction = true
        size.accessibilityIdentifier = "size"

        card.text = "Hold me"
        card.textAlignment = .center
        card.textColor = .white
        card.font = .preferredFont(forTextStyle: .headline)
        card.backgroundColor = .systemTeal
        card.layer.cornerRadius = 20
        card.clipsToBounds = true
        card.isUserInteractionEnabled = true
        card.addInteraction(UIContextMenuInteraction(delegate: self))
        card.accessibilityIdentifier = "card"

        let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"), menu: UIMenu(children: [
            action("Select", image: "checkmark.circle"),
            action("Scan", image: "doc.viewfinder"),
        ]))
        more.accessibilityIdentifier = "more"
        more.accessibilityLabel = "More"
        navigationItem.rightBarButtonItem = more

        [status, options, size, card].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        NSLayoutConstraint.activate([
            status.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            status.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            options.topAnchor.constraint(equalTo: status.bottomAnchor, constant: 24),
            options.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            size.centerYAnchor.constraint(equalTo: options.centerYAnchor),
            size.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            card.topAnchor.constraint(equalTo: options.bottomAnchor, constant: 260),
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.widthAnchor.constraint(equalToConstant: 200),
            card.heightAnchor.constraint(equalToConstant: 120),
        ])
    }

    private func report(_ text: String) { status.text = "Last action: \(text)" }

    private func action(_ title: String, image: String? = nil, attributes: UIMenuElement.Attributes = []) -> UIAction {
        UIAction(title: title, image: image.flatMap { UIImage(systemName: $0) }, attributes: attributes) { [weak self] _ in self?.report(title) }
    }

    private func updateOptionsMenu() {
        let sortMenu = UIMenu(title: "Sort By", image: UIImage(systemName: "arrow.up.arrow.down"), options: .singleSelection, children: ["Name", "Date", "Size"].map { name in
            UIAction(title: name, state: name == sort ? .on : .off) { [weak self] _ in
                self?.sort = name
                self?.report("Sort by \(name)")
                self?.updateOptionsMenu()
            }
        })
        options.menu = UIMenu(children: [
            UIMenu(options: .displayInline, children: [
                action("Rename", image: "pencil"),
                action("Duplicate", image: "plus.square.on.square"),
                action("Move", image: "folder", attributes: .disabled),
            ]),
            sortMenu,
            UIMenu(options: .displayInline, children: [action("Delete", image: "trash", attributes: .destructive)]),
        ])
    }

    func contextMenuInteraction(_ interaction: UIContextMenuInteraction, configurationForMenuAtLocation location: CGPoint) -> UIContextMenuConfiguration? {
        UIContextMenuConfiguration(actionProvider: { [weak self] _ in
            guard let self else { return nil }
            return UIMenu(children: [
                action("Copy", image: "doc.on.doc"),
                action("Share", image: "square.and.arrow.up"),
                action("Remove", image: "trash", attributes: .destructive),
            ])
        })
    }
}
