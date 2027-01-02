import Foundation
import UIKit

/// Sign in with Apple's button: text in the middle of a black or white shape. Apple's logo is Apple's, so it is missing.
@preconcurrency @MainActor open class ASAuthorizationAppleIDButton: UIControl, @unchecked Sendable {
  public enum ButtonType: Int, Sendable { case signIn, `continue`, signUp; public static let `default` = signIn
    public var title: String { switch self { case .signIn: "Sign in with Apple"; case .continue: "Continue with Apple"; case .signUp: "Sign up with Apple" } } }
  public enum Style: Int, Sendable { case white, whiteOutline, black }
  private let label = UILabel()
  private var fontSize: CGFloat = 0
  open var cornerRadius: CGFloat = 6 { didSet { layer.cornerRadius = cornerRadius } }
  public convenience init() { self.init(type: .default, style: .black) }
  public convenience init(type: ButtonType, style: Style) { self.init(authorizationButtonType: type, authorizationButtonStyle: style) }
  public init(authorizationButtonType type: ButtonType, authorizationButtonStyle style: Style) {
    super.init(frame: CGRect(x: 0, y: 0, width: 210, height: 44))
    label.text = type.title; label.textAlignment = .center; label.textColor = style == .black ? .white : .black; label.isUserInteractionEnabled = false
    addSubview(label)
    backgroundColor = style == .black ? .black : .white
    layer.cornerRadius = cornerRadius
    if style == .whiteOutline { layer.borderWidth = 1; layer.borderColor = UIColor.black.cgColor }
    isAccessibilityElement = true; accessibilityLabel = type.title; accessibilityTraits = .button
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  open override var intrinsicContentSize: CGSize { CGSize(width: 210, height: 30) }
  open override func layoutSubviews() {
    super.layoutSubviews()
    // A new font asks for another layout, so only when the size is another.
    let size = min(bounds.height * 0.43, 32)
    if size != fontSize { fontSize = size; label.font = .systemFont(ofSize: size, weight: .medium) }
    label.frame = bounds
  }
  open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
}
