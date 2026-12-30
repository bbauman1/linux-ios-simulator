import UIKit

/// A table with one kind of row, whose texts are the rows' identifiers too.
class RowsViewController: UITableViewController {
    var rows: [String] { [] }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "row")
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        makeCell(rows[indexPath.row], at: indexPath)
    }

    func makeCell(_ text: String, at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "row", for: indexPath)
        var content = cell.defaultContentConfiguration()
        content.text = text
        cell.contentConfiguration = content
        cell.accessibilityIdentifier = text
        return cell
    }
}

/// Fruit that can be deleted and moved, and a last row that adds more. "Edit" starts and ends editing.
final class EditingViewController: RowsViewController {
    private var fruit = ["Apple", "Banana", "Cherry", "Date", "Elderberry"]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Fruit"
        navigationItem.rightBarButtonItem = editButtonItem
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "In the basket" : "More"
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? fruit.count : 2 }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 { return makeCell(fruit[indexPath.row], at: indexPath) }
        let cell = makeCell(["Add fruit", "Details"][indexPath.row], at: indexPath)
        if indexPath.row == 1 { cell.accessoryType = .disclosureIndicator }
        return cell
    }

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { indexPath != [1, 1] }

    override func tableView(_ tableView: UITableView, editingStyleForRowAt indexPath: IndexPath) -> UITableViewCell.EditingStyle {
        indexPath.section == 0 ? .delete : .insert
    }

    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool { indexPath.section == 0 }

    override func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        fruit.insert(fruit.remove(at: source.row), at: destination.row)
    }

    override func tableView(
        _ tableView: UITableView,
        targetIndexPathForMoveFromRowAt source: IndexPath,
        toProposedIndexPath proposed: IndexPath
    ) -> IndexPath {
        proposed.section == 0 ? proposed : [0, fruit.count - 1]
    }

    override func tableView(_ tableView: UITableView, commit style: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if style == .delete {
            fruit.remove(at: indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .automatic)
        } else {
            fruit.append("Fig")
            tableView.insertRows(at: [[0, fruit.count - 1]], with: .automatic)
        }
    }
}

/// Several rows can be ticked. Two are from the start.
final class SelectViewController: RowsViewController {
    override var rows: [String] { ["Paris", "Rome", "Oslo", "Lima", "Cairo", "Quito"] }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cities"
        tableView.allowsMultipleSelectionDuringEditing = true
        tableView.setEditing(true, animated: false)
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        for row in [1, 3] { tableView.selectRow(at: [0, row], animated: false, scrollPosition: .none) }
    }
}

/// Three names for each letter, and the letters at the right edge.
final class IndexViewController: RowsViewController {
    private let letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init)

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Names"
    }

    override func numberOfSections(in tableView: UITableView) -> Int { letters.count }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 3 }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { letters[section] }
    override func sectionIndexTitles(for tableView: UITableView) -> [String]? { letters }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        makeCell("\(letters[indexPath.section])-name \(indexPath.row + 1)", at: indexPath)
    }
}

/// Rows that are picked up by holding them, and dropped somewhere else in the table.
final class DragViewController: RowsViewController, UITableViewDragDelegate, UITableViewDropDelegate {
    private var tasks = ["Water plants", "Buy bread", "Call Ana", "Pay rent", "Fix bike", "Read book"]
    override var rows: [String] { tasks }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Tasks"
        tableView.dragInteractionEnabled = true
        tableView.dragDelegate = self
        tableView.dropDelegate = self
    }

    func tableView(_ tableView: UITableView, itemsForBeginning session: UIDragSession, at indexPath: IndexPath) -> [UIDragItem] {
        let item = UIDragItem(itemProvider: NSItemProvider(object: tasks[indexPath.row] as NSString))
        item.localObject = tasks[indexPath.row]
        return [item]
    }

    func tableView(
        _ tableView: UITableView,
        dropSessionDidUpdate session: UIDropSession,
        withDestinationIndexPath destination: IndexPath?
    ) -> UITableViewDropProposal {
        UITableViewDropProposal(operation: .move, intent: .insertAtDestinationIndexPath)
    }

    override func tableView(_ tableView: UITableView, moveRowAt source: IndexPath, to destination: IndexPath) {
        tasks.insert(tasks.remove(at: source.row), at: destination.row)
    }

    func tableView(_ tableView: UITableView, performDropWith coordinator: UITableViewDropCoordinator) {}
}
