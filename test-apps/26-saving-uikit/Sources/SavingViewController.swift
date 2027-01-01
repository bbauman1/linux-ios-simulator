import UIKit

class SavingViewController: UIViewController {
    private let label = UILabel()
    private let left = UserDefaults.standard.integer(forKey: "left")
    private let file = FileManager.default.fileExists(atPath: note.path) ? "yes" : "no"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let add = UIButton(type: .system, primaryAction: UIAction(title: "Add") { [unowned self] _ in
            UserDefaults.standard.set(UserDefaults.standard.integer(forKey: "count") + 1, forKey: "count")
            show()
        })
        let stack = UIStackView(arrangedSubviews: [label, add])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: view.centerXAnchor), stack.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
        show()
    }

    private func show() { label.text = "count \(UserDefaults.standard.integer(forKey: "count")), left \(left), file \(file)" }
}
