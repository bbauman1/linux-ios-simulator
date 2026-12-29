import UIKit

protocol TaskEditorDelegate: AnyObject {
    func taskEditor(_ editor: TaskEditorViewController, didSaveTitle title: String, notes: String, priority: TaskItem.Priority)
}

final class TaskEditorViewController: UIViewController {
    weak var delegate: TaskEditorDelegate?
    private let titleField = UITextField()
    private let notesField = UITextField()
    private let priority = UISegmentedControl(items: TaskItem.Priority.allCases.map(\.rawValue))

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "New Task"
        view.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel))
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(save))
        navigationItem.rightBarButtonItem?.isEnabled = false
        navigationItem.leftBarButtonItem?.accessibilityIdentifier = "cancel"
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "save"

        for (field, placeholder, id) in [(titleField, "Title", "title"), (notesField, "Notes", "notes")] {
            field.placeholder = placeholder
            field.borderStyle = .roundedRect
            field.autocorrectionType = .no
            field.accessibilityIdentifier = id
        }
        titleField.addTarget(self, action: #selector(titleChanged), for: .editingChanged)
        priority.selectedSegmentIndex = 1

        let stack = UIStackView(arrangedSubviews: [titleField, notesField, priority])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private var trimmedTitle: String { (titleField.text ?? "").trimmingCharacters(in: .whitespaces) }

    @objc private func titleChanged() { navigationItem.rightBarButtonItem?.isEnabled = !trimmedTitle.isEmpty }
    @objc private func cancel() { dismiss(animated: true) }
    @objc private func save() {
        delegate?.taskEditor(self, didSaveTitle: trimmedTitle, notes: notesField.text ?? "", priority: TaskItem.Priority.allCases[priority.selectedSegmentIndex])
    }
}
