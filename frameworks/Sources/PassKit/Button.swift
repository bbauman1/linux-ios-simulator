import Foundation
import UIKit

/// The button that starts a payment, in words: Apple's logo isn't ours to draw.
open class PKPaymentButton: UIButton {
    private let words = UILabel(), type: PKPaymentButtonType, look: PKPaymentButtonStyle
    public init(paymentButtonType type: PKPaymentButtonType, paymentButtonStyle style: PKPaymentButtonStyle) {
        self.type = type; look = style
        super.init(frame: CGRect(x: 0, y: 0, width: 140, height: 44))
        let verb = switch type {
        case .buy: "Buy with "
        case .setUp: "Set up "
        case .donate: "Donate with "
        case .checkout: "Check out with "
        case .book: "Book with "
        case .subscribe: "Subscribe with "
        case .reload: "Reload with "
        case .addMoney: "Add money with "
        case .topUp: "Top up with "
        case .order: "Order with "
        case .rent: "Rent with "
        case .support: "Support with "
        case .contribute: "Contribute with "
        case .tip: "Tip with "
        case .continue: "Continue with "
        case .plain, .inStore: ""
        }
        words.text = verb + "Apple Pay"; words.font = .systemFont(ofSize: 19, weight: .medium); words.textAlignment = .center; words.adjustsFontSizeToFitWidth = true
        accessibilityLabel = words.text
        addSubview(words); layer.cornerRadius = 4; paint()
    }
    public required init?(coder: NSCoder) { fatalError("PKPaymentButton in a storyboard doesn't work yet") }
    open var cornerRadius: CGFloat { get { layer.cornerRadius } set { layer.cornerRadius = newValue } }
    private func paint() {
        let isDark = traitCollection.userInterfaceStyle == .dark, isBlack = look == .black || look == .automatic && !isDark
        backgroundColor = isBlack ? .black : .white; words.textColor = isBlack ? .white : .black
        layer.borderColor = UIColor.black.cgColor; layer.borderWidth = look == .whiteOutline ? 1 : 0
    }
    open override var intrinsicContentSize: CGSize { CGSize(width: max(100, words.intrinsicContentSize.width + 32), height: 30) }
    open override func layoutSubviews() { super.layoutSubviews(); words.frame = bounds.insetBy(dx: 8, dy: 0); paint() }
}

/// Offers to add passes to Wallet. There is no Wallet here: canAddPasses() says so, and none can be made.
open class PKAddPassesViewController: UIViewController {
  open weak var delegate: (any PKAddPassesViewControllerDelegate)?
  open class func canAddPasses() -> Bool { false }
  public init?(pass: PKPass) { return nil }
  public init?(passes: [PKPass]) { return nil }
  public required init?(coder: NSCoder) { return nil }
}
