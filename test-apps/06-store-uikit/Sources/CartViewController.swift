import Combine
import UIKit

final class CartViewController: UITableViewController {
    private let cart: Cart
    private var lines: [CartLine] = []
    private var subscription: AnyCancellable?

    init(cart: Cart) {
        self.cart = cart
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Cart"
        // @Published sends the new value before it is stored, so the closure keeps its own copy.
        subscription = cart.$lines.sink { [weak self] lines in
            self?.lines = lines
            self?.tableView.reloadData()
        }
    }

    override func numberOfSections(in tableView: UITableView) -> Int { lines.isEmpty ? 1 : 3 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 && !lines.isEmpty ? lines.count : 1 }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        var content = UIListContentConfiguration.valueCell()
        switch indexPath.section {
        case _ where lines.isEmpty:
            content.text = "Your cart is empty"
            cell.accessibilityIdentifier = "emptyCart"
        case 0:
            let line = lines[indexPath.row]
            content = .subtitleCell()
            content.text = line.product.name
            content.secondaryText = "\(line.quantity) × \(line.product.price.asPrice)"
            content.image = UIImage(named: line.product.image)
            content.imageProperties.maximumSize = CGSize(width: 44, height: 44)
            content.imageProperties.cornerRadius = 8
            cell.accessibilityIdentifier = "line-\(line.id)"
        case 1:
            content.text = "Total"
            content.secondaryText = lines.reduce(0) { $0 + $1.total }.asPrice
            cell.accessibilityIdentifier = "total"
        default:
            content.text = "Check Out"
            content.textProperties.color = .tintColor
            cell.accessibilityIdentifier = "checkout"
        }
        cell.selectionStyle = !lines.isEmpty && indexPath.section == 2 ? .default : .none
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section == 2 else { return }
        let sheet = UIAlertController(title: "Order Placed", message: "This is a test app, so nothing was charged.", preferredStyle: .alert)
        sheet.addAction(UIAlertAction(title: "OK", style: .default) { [cart] _ in cart.clear() })
        present(sheet, animated: true)
    }
}
