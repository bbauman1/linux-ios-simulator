import UIKit

/// One square, two labels and a button that counts taps.
/// Uses closures (UIAction) and frames only: no @objc, no #selector, no Auto Layout.
final class HelloViewController: UIViewController {
    private let square = UIView()
    private let titleLabel = UILabel()
    private let countLabel = UILabel()
    private let button = UIButton(type: .custom)
    private var count = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        square.backgroundColor = UIColor(red: 0.20, green: 0.40, blue: 0.90, alpha: 1)
        square.layer.cornerRadius = 24
        square.isAccessibilityElement = true
        square.accessibilityIdentifier = "square"
        square.accessibilityLabel = "Blue square"

        titleLabel.text = "Hello, world"
        titleLabel.font = .systemFont(ofSize: 34, weight: .bold)
        titleLabel.textColor = .black
        titleLabel.textAlignment = .center
        titleLabel.accessibilityIdentifier = "title"

        countLabel.font = .systemFont(ofSize: 17)
        countLabel.textColor = UIColor(white: 0.4, alpha: 1)
        countLabel.textAlignment = .center
        countLabel.accessibilityIdentifier = "count"

        button.setTitle("Tap me", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        button.backgroundColor = square.backgroundColor
        button.layer.cornerRadius = 12
        button.accessibilityIdentifier = "tapButton"
        button.addAction(UIAction { [weak self] _ in
            self?.count += 1
            self?.updateCount()
        }, for: .touchUpInside)

        [square, titleLabel, countLabel, button].forEach(view.addSubview)
        updateCount()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = view.bounds.width
        square.frame = CGRect(x: (width - 120) / 2, y: 200, width: 120, height: 120)
        titleLabel.frame = CGRect(x: 20, y: 352, width: width - 40, height: 41)
        countLabel.frame = CGRect(x: 20, y: 405, width: width - 40, height: 21)
        button.frame = CGRect(x: (width - 200) / 2, y: 458, width: 200, height: 50)
    }

    private func updateCount() {
        countLabel.text = count == 1 ? "Tapped 1 time" : "Tapped \(count) times"
    }
}
