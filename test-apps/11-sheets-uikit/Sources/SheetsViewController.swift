import UIKit

/// One button per kind of presentation. The label shows what the last one returned.
final class SheetsViewController: UIViewController, UIPopoverPresentationControllerDelegate {
    private let status = UILabel()
    private let stack = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Sheets"
        view.backgroundColor = .systemBackground
        status.accessibilityIdentifier = "status"
        report("Nothing yet")

        stack.axis = .vertical
        stack.spacing = 12
        stack.addArrangedSubview(status)
        addButton("Sheet", id: "sheet") { $0.showSheet() }
        addButton("Resizable sheet", id: "detents") { $0.showResizableSheet() }
        addButton("Full screen", id: "cover") { $0.showCover() }
        addButton("Alert", id: "alert") { $0.showAlert() }
        addButton("Alert with text", id: "prompt") { $0.showPrompt() }
        addButton("Choices", id: "choices") { $0.showChoices() }
        addButton("Popover", id: "popover") { $0.showPopover() }
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func addButton(_ title: String, id: String, action: @escaping (SheetsViewController) -> Void) {
        let button = UIButton(configuration: .gray(), primaryAction: UIAction(title: title) { [weak self] _ in
            if let self { action(self) }
        })
        button.accessibilityIdentifier = id
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        stack.addArrangedSubview(button)
    }

    private func report(_ text: String) { status.text = "Result: \(text)" }

    private func showSheet() {
        present(UINavigationController(rootViewController: PageViewController(name: "Sheet") { [weak self] in self?.report("Sheet closed") }), animated: true)
    }

    private func showResizableSheet() {
        let page = PageViewController(name: "Resizable") { [weak self] in self?.report("Resizable closed") }
        let navigation = UINavigationController(rootViewController: page)
        if let sheet = navigation.sheetPresentationController {
            sheet.detents = [.custom { _ in 200 }, .medium(), .large()]
            sheet.selectedDetentIdentifier = .medium
            sheet.prefersGrabberVisible = true
        }
        present(navigation, animated: true)
    }

    private func showCover() {
        let navigation = UINavigationController(rootViewController: PageViewController(name: "Full screen") { [weak self] in self?.report("Full screen closed") })
        navigation.modalPresentationStyle = .fullScreen
        present(navigation, animated: true)
    }

    private func showAlert() {
        let alert = UIAlertController(title: "Delete photo?", message: "This cannot be undone.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in self.report("Cancel") })
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in self.report("Delete") })
        present(alert, animated: true)
    }

    private func showPrompt() {
        let alert = UIAlertController(title: "New Folder", message: "Enter a name.", preferredStyle: .alert)
        alert.addTextField {
            $0.placeholder = "Name"
            $0.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in self.report("Cancel") })
        let save = UIAlertAction(title: "Save", style: .default) { [weak alert] _ in self.report(alert?.textFields?.first?.text ?? "") }
        alert.addAction(save)
        alert.preferredAction = save
        present(alert, animated: true)
    }

    private func showChoices() {
        let choices = UIAlertController(title: "Photo", message: "Choose an action.", preferredStyle: .actionSheet)
        choices.addAction(UIAlertAction(title: "Save", style: .default) { _ in self.report("Save") })
        choices.addAction(UIAlertAction(title: "Share", style: .default) { _ in self.report("Share") })
        choices.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in self.report("Delete") })
        choices.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in self.report("Cancel") })
        // iOS 26 and later show an action sheet beside its source, even on iPhone.
        choices.popoverPresentationController?.sourceItem = stack.arrangedSubviews[6]
        present(choices, animated: true)
    }

    private func showPopover() {
        let label = UILabel()
        label.text = "A small note"
        label.textAlignment = .center
        label.accessibilityIdentifier = "note"
        let page = UIViewController()
        page.view = label
        page.modalPresentationStyle = .popover
        page.preferredContentSize = CGSize(width: 200, height: 80)
        page.popoverPresentationController?.sourceItem = stack.arrangedSubviews[7]
        page.popoverPresentationController?.delegate = self
        present(page, animated: true)
    }

    func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none }
}

final class PageViewController: UIViewController {
    private let name: String
    private let onClose: () -> Void

    init(name: String, onClose: @escaping () -> Void) {
        self.name = name
        self.onClose = onClose
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = name
        view.backgroundColor = .systemBackground
        let done = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(close))
        done.accessibilityIdentifier = "done"
        navigationItem.rightBarButtonItem = done
        let label = UILabel()
        label.text = "\(name) content"
        label.accessibilityIdentifier = "content"
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    @objc private func close() {
        onClose()
        dismiss(animated: true)
    }
}
