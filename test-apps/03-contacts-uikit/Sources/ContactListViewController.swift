import UIKit

/// Data source and delegate methods, cell reuse, search, swipe to delete and a target-action bar button.
final class ContactListViewController: UITableViewController, UISearchResultsUpdating {
    private var contacts = Contact.samples
    private var sections: [ContactSection] = []
    private var showsCity = true
    private let search = UISearchController(searchResultsController: nil)

    init() { super.init(style: .plain) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Contacts"
        navigationController?.navigationBar.prefersLargeTitles = true
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "contact")
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false
        let button = UIBarButtonItem(title: "Hide Cities", style: .plain, target: self, action: #selector(toggleCities))
        button.accessibilityIdentifier = "toggleCities"
        navigationItem.rightBarButtonItem = button
        reload()
    }

    @objc private func toggleCities(_ sender: UIBarButtonItem) {
        showsCity.toggle()
        sender.title = showsCity ? "Hide Cities" : "Show Cities"
        tableView.reloadData()
    }

    private func reload() {
        sections = ContactSection.make(from: contacts, matching: search.searchBar.text ?? "")
        tableView.reloadData()
    }

    func updateSearchResults(for searchController: UISearchController) { reload() }

    override func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].contacts.count }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].letter }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "contact", for: indexPath)
        let contact = sections[indexPath.section].contacts[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = contact.name
        content.secondaryText = showsCity ? contact.city : nil
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        cell.accessibilityIdentifier = "contact-\(contact.id)"
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let contact = sections[indexPath.section].contacts[indexPath.row]
        navigationController?.pushViewController(ContactDetailViewController(contact: contact), animated: true)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let removed = sections[indexPath.section].contacts[indexPath.row]
        contacts.removeAll { $0 == removed }
        let sectionIsEmpty = sections[indexPath.section].contacts.count == 1
        sections = ContactSection.make(from: contacts, matching: search.searchBar.text ?? "")
        if sectionIsEmpty {
            tableView.deleteSections([indexPath.section], with: .automatic)
        } else {
            tableView.deleteRows(at: [indexPath], with: .automatic)
        }
    }
}
