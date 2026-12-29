import UIKit

/// Auto Layout with anchors and stack views, text styles and semantic colors.
final class ContactDetailViewController: UIViewController {
    private let contact: Contact

    init(contact: Contact) {
        self.contact = contact
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = contact.name
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemBackground

        let avatar = label(contact.initials, .largeTitle, .white, id: "initials")
        avatar.textAlignment = .center
        avatar.backgroundColor = .systemIndigo
        avatar.layer.cornerRadius = 50
        avatar.clipsToBounds = true

        let name = label(contact.name, .title1, .label, id: "name")
        let rows = UIStackView(arrangedSubviews: [row("Phone", contact.phone), separator(), row("City", contact.city)])
        rows.axis = .vertical
        rows.spacing = 12
        rows.isLayoutMarginsRelativeArrangement = true
        rows.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        rows.backgroundColor = .secondarySystemBackground
        rows.layer.cornerRadius = 12

        [avatar, name, rows].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        NSLayoutConstraint.activate([
            avatar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            avatar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            avatar.widthAnchor.constraint(equalToConstant: 100),
            avatar.heightAnchor.constraint(equalTo: avatar.widthAnchor),
            name.topAnchor.constraint(equalTo: avatar.bottomAnchor, constant: 16),
            name.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            rows.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 24),
            rows.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            rows.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }

    private func label(_ text: String, _ style: UIFont.TextStyle, _ color: UIColor, id: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.accessibilityIdentifier = id
        return label
    }

    private func row(_ title: String, _ value: String) -> UIView {
        let stack = UIStackView(arrangedSubviews: [
            label(title, .body, .secondaryLabel, id: "\(title.lowercased())-title"),
            label(value, .body, .label, id: "\(title.lowercased())-value"),
        ])
        stack.distribution = .equalSpacing
        return stack
    }

    private func separator() -> UIView {
        let line = UIView()
        line.backgroundColor = .separator
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }
}
