import UIKit
import UserNotifications

@main class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        let tabs = UITabBarController()
        let pages: [(UIViewController, String, String)] = [(UINavigationController(rootViewController: ItemsViewController()), "Items", "list.bullet"), (FormViewController(), "Form", "square.and.pencil"), (MoreViewController(), "More", "ellipsis")]
        for (number, page) in pages.enumerated() { page.0.tabBarItem = UITabBarItem(title: page.1, image: UIImage(systemName: page.2), tag: number) }
        tabs.viewControllers = pages.map(\.0)
        tabs.selectedIndex = pages.firstIndex { $0.1 == UserDefaults.standard.string(forKey: "tab") } ?? 0
        window = UIWindow(windowScene: scene)
        window?.rootViewController = tabs
        window?.makeKeyAndVisible()
    }
}

class ItemsViewController: UITableViewController {
    var items = (1...40).map { "Item \($0)" }, added = 0
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Items"
        navigationController?.navigationBar.prefersLargeTitles = true
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Add", primaryAction: UIAction(title: "Add") { [weak self] _ in
            guard let self else { return }
            added += 1
            items.insert("New \(added)", at: 0)
            tableView.insertRows(at: [IndexPath(row: 0, section: 0)], with: .automatic)
        })
        navigationItem.rightBarButtonItem?.accessibilityIdentifier = "add"
    }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { items.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = items[indexPath.row]
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let detail = UIViewController(), label = UILabel()
        detail.title = items[indexPath.row]
        detail.navigationItem.largeTitleDisplayMode = .never
        detail.view.backgroundColor = .systemBackground
        label.text = "Detail of \(items[indexPath.row])"
        label.accessibilityIdentifier = "detail"
        label.translatesAutoresizingMaskIntoConstraints = false
        detail.view.addSubview(label)
        NSLayoutConstraint.activate([label.centerXAnchor.constraint(equalTo: detail.view.centerXAnchor), label.centerYAnchor.constraint(equalTo: detail.view.centerYAnchor)])
        navigationController?.pushViewController(detail, animated: true)
    }
    override func tableView(_ tableView: UITableView, commit style: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        items.remove(at: indexPath.row)
        tableView.deleteRows(at: [indexPath], with: .automatic)
    }
}

class StackViewController: UIViewController {
    let stack = UIStackView(), scroll = UIScrollView()
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        stack.axis = .vertical
        stack.spacing = 14
        for one in [scroll, stack] { one.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor), scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor), scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 16), stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 16), stack.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -16)
        ])
    }
    @discardableResult func text(_ text: String, _ name: String? = nil) -> UILabel {
        let label = UILabel()
        label.text = text
        label.accessibilityIdentifier = name
        stack.addArrangedSubview(label)
        return label
    }
    @discardableResult func button(_ title: String, _ action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system, primaryAction: UIAction(title: title) { _ in action() })
        stack.addArrangedSubview(button)
        return button
    }
}

class FormViewController: StackViewController, UITextFieldDelegate, UIPickerViewDataSource, UIPickerViewDelegate {
    let name = UITextField(), password = UITextField(), fruits = ["Apple", "Banana", "Cherry", "Date"]
    var greeting: UILabel!, greet: UIButton!, fruit: UILabel!
    override func viewDidLoad() {
        super.viewDidLoad()
        for (field, words) in [(name, "Name"), (password, "Password")] {
            field.placeholder = words
            field.accessibilityIdentifier = words.lowercased()
            field.borderStyle = .roundedRect
            field.autocorrectionType = .no
            field.delegate = self
            stack.addArrangedSubview(field)
        }
        password.isSecureTextEntry = true
        greet = button("Greet") { [unowned self] in greeting.text = "Hello, \(name.text ?? "")!"; view.endEditing(true) }
        greet.isEnabled = false
        name.addAction(UIAction { [unowned self] _ in greet.isEnabled = name.text?.isEmpty == false }, for: .editingChanged)
        greeting = text(ProcessInfo.processInfo.environment["START_TEXT"] ?? "Nobody yet", "greeting")

        let toggle = UISwitch(), row = UIStackView(), words = UILabel()
        words.text = "Notify"
        toggle.accessibilityLabel = "Notify"
        words.isAccessibilityElement = false
        row.addArrangedSubview(words)
        row.addArrangedSubview(toggle)
        stack.addArrangedSubview(row)
        let state = text("Notifications off")
        toggle.addAction(UIAction { [unowned toggle] _ in state.text = toggle.isOn ? "Notifications on" : "Notifications off" }, for: .valueChanged)

        let slider = UISlider()
        slider.value = 0.5
        slider.accessibilityIdentifier = "volume"
        stack.addArrangedSubview(slider)
        let volume = text("Volume 50", "volumeText")
        slider.addAction(UIAction { [unowned slider] _ in volume.text = "Volume \(Int((slider.value * 100).rounded()))" }, for: .valueChanged)

        let stepper = UIStepper()
        let count = text("Count 0")
        stack.addArrangedSubview(stepper)
        stepper.addAction(UIAction { [unowned stepper] _ in count.text = "Count \(Int(stepper.value))" }, for: .valueChanged)

        let sizes = UISegmentedControl(items: ["Small", "Medium", "Large"])
        sizes.selectedSegmentIndex = 0
        stack.addArrangedSubview(sizes)
        let size = text("Size Small")
        sizes.addAction(UIAction { [unowned sizes] _ in size.text = "Size \(sizes.titleForSegment(at: sizes.selectedSegmentIndex)!)" }, for: .valueChanged)

        let wheel = UIPickerView()
        wheel.dataSource = self
        wheel.delegate = self
        wheel.heightAnchor.constraint(equalToConstant: 120).isActive = true
        stack.addArrangedSubview(wheel)
        fruit = text("Fruit Apple")
        let gap = UIView()
        gap.heightAnchor.constraint(equalToConstant: 500).isActive = true
        stack.addArrangedSubview(gap)
        text("The end", "end")
    }
    func textFieldShouldReturn(_ field: UITextField) -> Bool {
        if field === name { greeting.text = "Submitted \(name.text ?? "")" }
        field.resignFirstResponder()
        return true
    }
    func numberOfComponents(in picker: UIPickerView) -> Int { 1 }
    func pickerView(_ picker: UIPickerView, numberOfRowsInComponent component: Int) -> Int { fruits.count }
    func pickerView(_ picker: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? { fruits[row] }
    func pickerView(_ picker: UIPickerView, didSelectRow row: Int, inComponent component: Int) { fruit.text = "Fruit \(fruits[row])" }
}

class MoreViewController: StackViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let answer = text("No answer", "answer")
        button("Show alert") { [unowned self] in
            let alert = UIAlertController(title: "Delete everything?", message: "You can't undo this.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { _ in answer.text = "Deleted" })
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in answer.text = "Canceled" })
            present(alert, animated: true)
        }
        button("Show sheet") { [unowned self] in
            let sheet = StackViewController()
            sheet.loadViewIfNeeded()
            sheet.text("Inside the sheet")
            sheet.button("Close") { [unowned sheet] in sheet.dismiss(animated: true) }
            present(sheet, animated: true)
        }
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.accessibilityIdentifier = "spinner"
        button("Load") { [unowned self] in
            spinner.startAnimating()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { spinner.stopAnimating(); self.text("Loaded") }
        }
        stack.addArrangedSubview(spinner)
        button("Ask to notify") {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { granted, _ in DispatchQueue.main.async { answer.text = granted ? "Allowed" : "Denied" } }
        }
        let gesture = text("No gesture", "gesture")
        gesture.backgroundColor = .yellow
        gesture.isUserInteractionEnabled = true
        let twice = UITapGestureRecognizer(target: self, action: #selector(doubleTap))
        twice.numberOfTapsRequired = 2
        let long = UILongPressGestureRecognizer(target: self, action: #selector(longPress))
        long.minimumPressDuration = 0.8
        gesture.addGestureRecognizer(twice)
        gesture.addGestureRecognizer(long)
    }
    @objc func doubleTap(_ gesture: UITapGestureRecognizer) { (gesture.view as? UILabel)?.text = "Double tap" }
    @objc func longPress(_ gesture: UILongPressGestureRecognizer) { if gesture.state == .began { (gesture.view as? UILabel)?.text = "Long press" } }
}
