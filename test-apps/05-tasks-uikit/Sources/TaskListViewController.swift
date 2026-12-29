import UIKit

/// Collection view list with a diffable data source, swipe actions, a filter, an empty state and a modal editor.
final class TaskListViewController: UIViewController, UICollectionViewDelegate, TaskEditorDelegate {
    private let store: TaskStore
    private let filter = UISegmentedControl(items: TaskFilter.allCases.map(\.rawValue))
    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Int, TaskItem>!

    init(store: TaskStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Tasks"
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        let add = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addTask))
        add.accessibilityIdentifier = "add"
        navigationItem.rightBarButtonItem = add

        filter.selectedSegmentIndex = 0
        filter.accessibilityIdentifier = "filter"
        filter.addTarget(self, action: #selector(refresh), for: .valueChanged)

        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            guard let self, let task = dataSource.itemIdentifier(for: indexPath) else { return nil }
            return UISwipeActionsConfiguration(actions: [UIContextualAction(style: .destructive, title: "Delete") { _, _, done in
                self.store.remove(id: task.id)
                done(true)
            }])
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: UICollectionViewCompositionalLayout.list(using: configuration))
        collectionView.delegate = self

        let cell = UICollectionView.CellRegistration<UICollectionViewListCell, TaskItem> { cell, _, task in
            var content = cell.defaultContentConfiguration()
            content.attributedText = NSAttributedString(string: task.title, attributes: task.isDone
                ? [.strikethroughStyle: NSUnderlineStyle.single.rawValue, .foregroundColor: UIColor.secondaryLabel]
                : [:])
            content.secondaryText = task.notes.isEmpty ? nil : task.notes
            content.image = UIImage(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
            cell.contentConfiguration = content
            cell.accessories = task.priority == .high ? [.label(text: "High", options: .init(tintColor: .systemRed))] : []
            cell.accessibilityIdentifier = "task-\(task.id)"
        }
        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { view, indexPath, task in
            view.dequeueConfiguredReusableCell(using: cell, for: indexPath, item: task)
        }

        [filter, collectionView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
        }
        NSLayoutConstraint.activate([
            filter.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            filter.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            filter.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            collectionView.topAnchor.constraint(equalTo: filter.bottomAnchor, constant: 8),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(refresh), name: TaskStore.didChange, object: store)
        refresh()
    }

    @objc private func refresh() {
        let selected = TaskFilter.allCases[filter.selectedSegmentIndex]
        let visible = store.tasks.filter(selected.includes)
        var snapshot = NSDiffableDataSourceSnapshot<Int, TaskItem>()
        snapshot.appendSections([0])
        snapshot.appendItems(visible)
        dataSource.apply(snapshot, animatingDifferences: view.window != nil)

        let empty = UILabel()
        empty.text = "No tasks"
        empty.font = .preferredFont(forTextStyle: .title2)
        empty.textColor = .secondaryLabel
        empty.textAlignment = .center
        empty.accessibilityIdentifier = "empty"
        collectionView.backgroundView = visible.isEmpty ? empty : nil
    }

    @objc private func addTask() {
        let editor = TaskEditorViewController()
        editor.delegate = self
        present(UINavigationController(rootViewController: editor), animated: true)
    }

    func taskEditor(_ editor: TaskEditorViewController, didSaveTitle title: String, notes: String, priority: TaskItem.Priority) {
        store.add(title: title, notes: notes, priority: priority)
        dismiss(animated: true)
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        if let task = dataSource.itemIdentifier(for: indexPath) { store.toggle(id: task.id) }
    }
}
