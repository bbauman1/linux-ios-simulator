import UIKit

/// A list that refreshes for two seconds when pulled down.
/// `pulled` holds it that many points down, as if a finger rested there.
final class RefreshViewController: RowsViewController {
    private let pulled: CGFloat
    private let refreshTitle: String?
    override var rows: [String] { (1...20).map { "Message \($0)" } }

    init(title: String?, pulled: CGFloat) {
        refreshTitle = title
        self.pulled = pulled
        super.init(style: .plain)
        self.title = "Inbox"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let refresh = UIRefreshControl()
        if let refreshTitle { refresh.attributedTitle = NSAttributedString(string: refreshTitle) }
        refresh.addAction(UIAction { [weak refresh] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { refresh?.endRefreshing() }
        }, for: .valueChanged)
        refreshControl = refresh
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard pulled > 0 else { return }
        tableView.contentOffset.y = -tableView.adjustedContentInset.top - pulled
    }
}
