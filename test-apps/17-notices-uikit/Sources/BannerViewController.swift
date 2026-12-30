import UIKit
import UserNotifications

/// A plain page. "Ask" asks for permission, "Send" posts a local notification at once.
final class BannerViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let ask = button("Ask", identifier: "ask") {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
        }
        let send = button("Send", identifier: "send") {
            let content = UNMutableNotificationContent()
            content.title = "Order shipped"
            content.body = "Your order has left the warehouse and should arrive on Thursday afternoon."
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "order", content: content, trigger: nil))
        }
        let stack = UIStackView(arrangedSubviews: [ask, send])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    private func button(_ title: String, identifier: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system, primaryAction: UIAction(title: title) { _ in action() })
        button.accessibilityIdentifier = identifier
        return button
    }
}
