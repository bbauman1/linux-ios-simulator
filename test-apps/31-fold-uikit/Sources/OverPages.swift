import UIKit

/// What opens over a page. The flow taps Open.
final class OverController: UIViewController {
    private let kind: String
    private let open = UIButton(type: .system)

    init(kind: String) {
        self.kind = kind
        super.init(nibName: nil, bundle: nil)
        title = "Over"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Star", image: UIImage(systemName: "star"), primaryAction: nil, menu: nil)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.8, green: 0.95, blue: 0.83, alpha: 1)
        open.setTitle("Open", for: .normal)
        open.accessibilityIdentifier = "open"
        open.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(open)
        NSLayoutConstraint.activate([
            open.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
            open.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
        ])
        if kind == "menu" {
            open.menu = UIMenu(children: (1..<6).map { number in
                UIAction(title: "Action \(number)", image: UIImage(systemName: "\(number).circle")) { _ in }
            })
            open.showsMenuAsPrimaryAction = true
        } else {
            open.addAction(UIAction { [weak self] _ in self?.show() }, for: .primaryActionTriggered)
        }
    }

    private func show() {
        switch kind {
        case "alert", "dialog":
            let alert = UIAlertController(title: "A question", message: "It says something in one line.", preferredStyle: kind == "alert" ? .alert : .actionSheet)
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive))
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.popoverPresentationController?.sourceView = open
            present(alert, animated: true)
        case "popover":
            let page = FactsController(title: "popover")
            page.modalPresentationStyle = .popover
            page.preferredContentSize = CGSize(width: 240, height: 160)
            page.popoverPresentationController?.sourceView = open
            page.popoverPresentationController?.delegate = self
            present(page, animated: true)
        default:
            let page = FactsController(title: "Sheet")
            page.navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close)
            page.navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done)
            let sheet = UINavigationController(rootViewController: page)
            sheet.modalPresentationStyle = kind == "cover" ? .fullScreen : .pageSheet
            if kind == "sheet-medium" { sheet.sheetPresentationController?.detents = [.medium()] }
            present(sheet, animated: true)
        }
    }
}

extension OverController: UIPopoverPresentationControllerDelegate {
    func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }
}

final class SplitController: UISplitViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        if style == .tripleColumn {
            setViewController(FactsController(title: "Sidebar"), for: .primary)
            setViewController(FactsController(title: "Content"), for: .supplementary)
            preferredDisplayMode = .twoBesideSecondary
        } else {
            let rows = RowsController(style: .plain)
            rows.title = "List"
            setViewController(rows, for: .primary)
            preferredDisplayMode = .oneBesideSecondary
        }
        let detail = FactsController(title: "Detail")
        detail.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Star", image: UIImage(systemName: "star"), primaryAction: nil, menu: nil)
        setViewController(detail, for: .secondary)
    }
}
