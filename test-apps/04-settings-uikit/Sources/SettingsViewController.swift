import UIKit

/// One row for each common control, in an inset grouped table with self-sizing cells.
final class SettingsViewController: UITableViewController, UITextFieldDelegate {
    private var sections: [(title: String?, rows: [UITableViewCell])] = []
    private let nameField = UITextField()
    private let wifiSwitch = UISwitch()
    private let networkCell = UITableViewCell(style: .value1, reuseIdentifier: nil)
    private let slider = UISlider()
    private let volumeLabel = UILabel()
    private let stepper = UIStepper()
    private let copiesLabel = UILabel()
    private let theme = UISegmentedControl(items: ["Auto", "Light", "Dark"])
    private let language = UIButton(type: .system)
    private let date = UIDatePicker()
    private let progress = UIProgressView(progressViewStyle: .default)
    private let resetCell = UITableViewCell(style: .default, reuseIdentifier: nil)

    init() { super.init(style: .insetGrouped) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        navigationController?.navigationBar.prefersLargeTitles = true

        nameField.placeholder = "Your name"
        nameField.font = .preferredFont(forTextStyle: .body)
        nameField.adjustsFontForContentSizeCategory = true
        nameField.returnKeyType = .done
        nameField.autocorrectionType = .no
        nameField.delegate = self
        wifiSwitch.addTarget(self, action: #selector(wifiChanged), for: .valueChanged)
        slider.addTarget(self, action: #selector(volumeChanged), for: .valueChanged)
        stepper.minimumValue = 1
        stepper.maximumValue = 9
        stepper.addTarget(self, action: #selector(copiesChanged), for: .valueChanged)
        language.changesSelectionAsPrimaryAction = true
        language.showsMenuAsPrimaryAction = true
        language.menu = UIMenu(children: ["English", "Français", "日本語"].map { UIAction(title: $0) { _ in } })
        date.datePickerMode = .date
        date.preferredDatePickerStyle = .compact
        date.timeZone = TimeZone(identifier: "UTC")

        for (view, id) in [(nameField, "name"), (wifiSwitch, "wifi"), (networkCell, "network"), (slider, "volume"), (volumeLabel, "volumeLabel"),
                           (stepper, "copies"), (copiesLabel, "copiesLabel"), (theme, "theme"), (language, "language"), (date, "date"),
                           (progress, "progress"), (resetCell, "reset")] as [(UIView, String)] {
            view.accessibilityIdentifier = id
        }

        networkCell.textLabel?.text = "Network"
        networkCell.detailTextLabel?.text = "Home"
        networkCell.selectionStyle = .none
        resetCell.textLabel?.text = "Reset All Settings"
        resetCell.textLabel?.textColor = .systemRed

        sections = [
            ("Profile", [cell([nameField])]),
            ("Connection", [cell([text("Wi-Fi"), wifiSwitch]), networkCell]),
            ("Controls", [
                cell([volumeLabel, slider]), cell([copiesLabel, stepper]), cell([theme]),
                cell([text("Language"), language]), cell([text("Start date"), date]), cell([progress]),
            ]),
            (nil, [resetCell]),
        ]
        restoreDefaults()
    }

    private func restoreDefaults() {
        nameField.text = nil
        wifiSwitch.isOn = true
        slider.value = 0.5
        stepper.value = 1
        theme.selectedSegmentIndex = 0
        progress.progress = 0.3
        date.date = Date(timeIntervalSince1970: 1_767_225_600) // 1 January 2026
        wifiChanged()
        volumeChanged()
        copiesChanged()
    }

    @objc private func wifiChanged() { networkCell.detailTextLabel?.text = wifiSwitch.isOn ? "Home" : "Off" }
    @objc private func volumeChanged() { volumeLabel.text = "Volume \(Int((slider.value * 100).rounded()))%" }
    @objc private func copiesChanged() { copiesLabel.text = "Copies: \(Int(stepper.value))" }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    private func text(_ string: String) -> UILabel {
        let label = UILabel()
        label.text = string
        return label
    }

    private func cell(_ views: [UIView]) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none
        for case let label as UILabel in views {
            label.font = .preferredFont(forTextStyle: .body)
            label.adjustsFontForContentSizeCategory = true
            label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        }
        let stack = UIStackView(arrangedSubviews: views)
        stack.spacing = 12
        stack.alignment = .center
        if views.contains(slider) { slider.widthAnchor.constraint(equalToConstant: 180).isActive = true }
        stack.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(stack)
        let margins = cell.contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: margins.topAnchor),
            stack.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
        ])
        return cell
    }

    override func numberOfSections(in tableView: UITableView) -> Int { sections.count }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].title }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { sections[indexPath.section].rows[indexPath.row] }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard sections[indexPath.section].rows[indexPath.row] === resetCell else { return }
        let alert = UIAlertController(title: "Reset All Settings?", message: "Every value on this screen returns to its default.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Reset", style: .destructive) { [weak self] _ in self?.restoreDefaults() })
        present(alert, animated: true)
    }
}
