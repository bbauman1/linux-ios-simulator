import UIKit

/// A list under a bar with a line of text above its title (`navigationItem.prompt`).
final class PromptViewController: UITableViewController {
    private let largeTitle: Bool

    init(largeTitle: Bool) {
        self.largeTitle = largeTitle
        super.init(style: .plain)
        title = "Messages"
        navigationItem.prompt = "Choose a message to move"
        navigationItem.largeTitleDisplayMode = largeTitle ? .always : .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { _ in })
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationController?.navigationBar.prefersLargeTitles = largeTitle
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 30 }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = "Message \(indexPath.row + 1)"
        cell.contentConfiguration = content
        cell.accessibilityIdentifier = "message-\(indexPath.row + 1)"
        return cell
    }
}
