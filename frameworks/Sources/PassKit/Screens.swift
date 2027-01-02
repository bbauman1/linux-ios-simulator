import CoreImage
import Foundation
import UIKit

// Buttons and screens for payments and passes. Apple's logos are Apple's, so the buttons have words only.

extension PKPaymentButtonType {
  public var _words: String {
    switch self {
    case .plain: "Apple Pay"; case .buy: "Buy with Apple Pay"; case .addMoney: "Add Money with Apple Pay"; case .book: "Book with Apple Pay"; case .checkout: "Check out with Apple Pay"
    case .continue: "Continue with Apple Pay"; case .contribute: "Contribute with Apple Pay"; case .donate: "Donate with Apple Pay"; case .inStore: "Pay with Apple Pay"; case .order: "Order with Apple Pay"
    case .reload: "Reload with Apple Pay"; case .rent: "Rent with Apple Pay"; case .setUp: "Set up Apple Pay"; case .subscribe: "Subscribe with Apple Pay"; case .support: "Support with Apple Pay"
    case .tip: "Tip with Apple Pay"; case .topUp: "Top Up with Apple Pay"
    }
  }
}

/// A button with one line of words that fills its shape.
@preconcurrency @MainActor open class _WordButton: UIButton {
  let size: CGSize; private var fontSize: CGFloat = 0
  open var cornerRadius: CGFloat = 4 { didSet { layer.cornerRadius = cornerRadius } }
  init(_ words: String, _ size: CGSize, back: UIColor, front: UIColor, line: UIColor? = nil) {
    self.size = size; super.init(frame: CGRect(origin: .zero, size: size)); setTitle(words, for: .normal); setTitleColor(front, for: .normal); accessibilityLabel = words
    backgroundColor = back; layer.cornerRadius = cornerRadius; if let line { layer.borderWidth = 1; layer.borderColor = line.cgColor }
    titleLabel?.adjustsFontSizeToFitWidth = true; titleLabel?.minimumScaleFactor = 0.5; titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  open override var intrinsicContentSize: CGSize { size }
  open override func layoutSubviews() {
    super.layoutSubviews(); let now = min(max(bounds.height * 0.43, 10), 24); if now != fontSize { fontSize = now; titleLabel?.font = .systemFont(ofSize: now, weight: .medium) }
  }
  open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
}

@preconcurrency @MainActor open class PKPaymentButton: _WordButton, @unchecked Sendable {
  public init(paymentButtonType type: PKPaymentButtonType, paymentButtonStyle style: PKPaymentButtonStyle) {
    let size = CGSize(width: type == .plain ? 100 : 160, height: 30)
    switch style {
    case .white: super.init(type._words, size, back: .white, front: .black)
    case .whiteOutline: super.init(type._words, size, back: .white, front: .black, line: .black)
    case .black: super.init(type._words, size, back: .black, front: .white)
    case .automatic: super.init(type._words, size, back: .label, front: .systemBackground)
    }
  }
  public convenience init(paymentButtonType type: PKPaymentButtonType, paymentButtonStyle style: PKPaymentButtonStyle, disableCardArt: Bool) { self.init(paymentButtonType: type, paymentButtonStyle: style) }
  public convenience init(type: PKPaymentButtonType, style: PKPaymentButtonStyle, disableCardArt: Bool) { self.init(paymentButtonType: type, paymentButtonStyle: style) }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
@preconcurrency @MainActor open class PKAddPassButton: _WordButton, @unchecked Sendable {
  open var addPassButtonStyle: PKAddPassButtonStyle { didSet { layer.borderWidth = addPassButtonStyle == .blackOutline ? 1 : 0 } }
  public init(addPassButtonStyle style: PKAddPassButtonStyle) {
    addPassButtonStyle = style; super.init("Add to Apple Wallet", CGSize(width: 180, height: 48), back: .black, front: .white, line: .lightGray); cornerRadius = 9; layer.borderWidth = style == .blackOutline ? 1 : 0
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}
@preconcurrency @MainActor open class PKIdentityButton: _WordButton, @unchecked Sendable {
  public enum Label: Int, Sendable { case verifyIdentity, verify, verifyAge, `continue`
    public var _words: String { switch self { case .verifyIdentity: "Verify Identity with Apple Wallet"; case .verify: "Verify with Apple Wallet"; case .verifyAge: "Verify Age with Apple Wallet"; case .continue: "Continue with Apple Wallet" } } }
  public enum Style: Int, Sendable { case black, blackOutline }
  public init(label: Label, style: Style) { super.init(label._words, CGSize(width: 220, height: 40), back: .black, front: .white, line: style == .blackOutline ? .lightGray : nil) }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
}

@preconcurrency @MainActor public protocol PKPayLaterViewDelegate: NSObjectProtocol { func payLaterViewDidUpdateHeight(_ view: PKPayLaterView) }
/// Apple has ended this offer, and its view stays empty.
@preconcurrency @MainActor open class PKPayLaterView: UIView, @unchecked Sendable {
  open var amount: Decimal, currency: Locale.Currency, displayStyle = PKPayLaterDisplayStyle.standard, action = PKPayLaterAction.learnMore
  open weak var delegate: (any PKPayLaterViewDelegate)?
  public init(amount: Decimal, currency: Locale.Currency) { self.amount = amount; self.currency = currency; super.init(frame: .zero) }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  open override var intrinsicContentSize: CGSize { .zero }
}

// MARK: Adding passes
@preconcurrency @MainActor public protocol PKAddPassesViewControllerDelegate: NSObjectProtocol { func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) }
extension PKAddPassesViewControllerDelegate { public func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) { controller.dismiss(animated: true) } }

/// Shows passes with an Add button. Without a delegate it closes itself.
@preconcurrency @MainActor open class PKAddPassesViewController: UIViewController, @unchecked Sendable {
  open class func canAddPasses() -> Bool { true }
  open weak var delegate: (any PKAddPassesViewControllerDelegate)?
  private let passes: [PKPass]
  public convenience init?(pass: PKPass) { self.init(passes: [pass]) }
  public init?(passes: [PKPass]) { if passes.isEmpty || passes.contains(where: { $0._data.isEmpty }) { return nil }; self.passes = passes; super.init(nibName: nil, bundle: nil) }
  public convenience init(issuerData: Data, signature: Data) throws { throw PKPassKitError(code: .notEntitledError) }
  public convenience init?(passesData: [Data]) { self.init(passes: passesData.compactMap { try? PKPass(data: $0) }) }
  public convenience init?(passesArchiveData data: Data) { self.init(passesData: PKPassLibrary._archive(data)) }
  public convenience init?(passesArchiveAt url: URL) { guard let data = try? Data(contentsOf: url) else { return nil }; self.init(passesArchiveData: data) }
  public convenience init?(passesArchiveAtFileURL url: URL) { self.init(passesArchiveAt: url) }
  public required init?(coder: NSCoder) { fatalError("made with passes") }
  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemGroupedBackground
    let bar = UINavigationBar(), item = UINavigationItem(title: passes.count == 1 ? "" : "\(passes.count) Passes"), scroll = UIScrollView(), stack = UIStackView(arrangedSubviews: passes.map(PassView.init)), library = PKPassLibrary()
    item.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(finished))
    let isThere = passes.allSatisfy { library.pass(withPassTypeIdentifier: $0.passTypeIdentifier, serialNumber: $0.serialNumber)?._data == $0._data }
    item.rightBarButtonItem = UIBarButtonItem(title: isThere ? "Added" : passes.count == 1 ? "Add" : "Add All", style: .done, target: self, action: #selector(add)); item.rightBarButtonItem?.isEnabled = !isThere
    bar.setItems([item], animated: false); stack.axis = .vertical; stack.spacing = 20
    for one in [scroll, bar] as [UIView] { one.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(one) }
    stack.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(stack)
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      scroll.topAnchor.constraint(equalTo: bar.bottomAnchor), scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor), scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 16), stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -16), stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16), stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
    ])
  }
  @objc func add() { PKPassLibrary()._add(passes); finished() }
  @objc func finished() { if let delegate { delegate.addPassesViewControllerDidFinish(self) } else { dismiss(animated: true) } }
}

/// The front of a pass: its logo and header, the big fields, the small ones, and the code to scan.
final class PassView: UIView {
  init(_ pass: PKPass) {
    super.init(frame: .zero)
    let front = pass._color("foregroundColor") ?? .label, faint = pass._color("labelColor") ?? front, column = UIStackView(); column.axis = .vertical; column.spacing = 14
    backgroundColor = pass._color("backgroundColor") ?? .secondarySystemGroupedBackground; layer.cornerRadius = 12; clipsToBounds = true
    func label(_ text: String, _ size: CGFloat, _ color: UIColor, _ weight: UIFont.Weight = .regular) -> UILabel { let one = UILabel(); one.text = text; one.font = .systemFont(ofSize: size, weight: weight); one.textColor = color; one.adjustsFontSizeToFitWidth = true; one.minimumScaleFactor = 0.5; return one }
    func field(_ one: PKPass.Field, _ size: CGFloat, right: Bool = false) -> UIView {
      let both = UIStackView(arrangedSubviews: [label(one.label.uppercased(), 11, faint, .semibold), label(one.text, size, front)]); both.axis = .vertical; both.spacing = 1; both.alignment = right ? .trailing : .leading; return both
    }
    func line(_ fields: [PKPass.Field], _ size: CGFloat) { if !fields.isEmpty { let row = UIStackView(arrangedSubviews: fields.enumerated().map { field($1, size, right: fields.count > 1 && $0 == fields.count - 1) }); row.distribution = .fillEqually; row.spacing = 10; column.addArrangedSubview(row) } }
    let head = UIStackView(); head.spacing = 8; head.alignment = .center
    if let logo = pass._picture("logo") {
      let picture = UIImageView(image: logo); picture.contentMode = .scaleAspectFit; head.addArrangedSubview(picture); let scale = min(1, 50 / max(logo.size.height, 1), 160 / max(logo.size.width, 1))
      picture.widthAnchor.constraint(equalToConstant: logo.size.width * scale).isActive = true; picture.heightAnchor.constraint(equalToConstant: logo.size.height * scale).isActive = true
    }
    head.addArrangedSubview(label((pass._json["logoText"] as? String).map { pass._words[$0] ?? $0 } ?? (pass._picture("logo") == nil ? pass.organizationName : ""), 17, front, .medium))
    for one in pass._fields("headerFields") { head.addArrangedSubview(field(one, 16, right: true)) }
    column.addArrangedSubview(head)
    if let strip = pass._picture("strip") { let picture = UIImageView(image: strip); picture.contentMode = .scaleAspectFill; picture.clipsToBounds = true; picture.heightAnchor.constraint(equalToConstant: 123).isActive = true; column.addArrangedSubview(picture) }
    line(pass._fields("primaryFields"), pass._kind == "boardingPass" ? 36 : 28); line(pass._fields("auxiliaryFields"), 17); line(pass._fields("secondaryFields"), 17)
    if let code = (pass._json["barcodes"] as? [[String: Any]])?.first ?? pass._json["barcode"] as? [String: Any], let message = code["message"] as? String, let image = Self.code(message, code["format"] as? String ?? "") {
      let box = UIStackView(), picture = UIImageView(image: image); picture.contentMode = .scaleAspectFit; picture.layer.magnificationFilter = .nearest; box.axis = .vertical; box.spacing = 6; box.alignment = .center; box.isLayoutMarginsRelativeArrangement = true
      box.layoutMargins = UIEdgeInsets(top: 10, left: 10, bottom: 8, right: 10); box.backgroundColor = .white; box.layer.cornerRadius = 6; box.addArrangedSubview(picture); let isWide = image.size.width > image.size.height * 1.5
      picture.widthAnchor.constraint(equalToConstant: isWide ? 240 : 140).isActive = true; picture.heightAnchor.constraint(equalToConstant: isWide ? 70 : 140).isActive = true
      if let text = code["altText"] as? String { box.addArrangedSubview(label(text, 13, .black)) }
      let middle = UIStackView(arrangedSubviews: [box]); middle.axis = .vertical; middle.alignment = .center; column.addArrangedSubview(middle)
    }
    column.translatesAutoresizingMaskIntoConstraints = false; addSubview(column); isAccessibilityElement = false
    NSLayoutConstraint.activate([column.topAnchor.constraint(equalTo: topAnchor, constant: 12), column.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14), column.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14), column.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14)])
  }
  required init?(coder: NSCoder) { fatalError("made with a pass") }
  private static func code(_ message: String, _ format: String) -> UIImage? {
    let name = ["PKBarcodeFormatQR": "CIQRCodeGenerator", "PKBarcodeFormatPDF417": "CIPDF417BarcodeGenerator", "PKBarcodeFormatAztec": "CIAztecCodeGenerator", "PKBarcodeFormatCode128": "CICode128BarcodeGenerator"][format]
    guard let name, let filter = CIFilter(name: name) else { return nil }
    filter.setValue(message.data(using: .isoLatin1) ?? Data(message.utf8), forKey: "inputMessage")
    return filter.outputImage.flatMap { CIContext().createCGImage($0, from: $0.extent) }.map { UIImage(cgImage: $0) }
  }
}

// MARK: Cards from banks, which need a phone's secure chip
@preconcurrency @MainActor public protocol PKAddPaymentPassViewControllerDelegate: NSObjectProtocol {
  func addPaymentPassViewController(_ controller: PKAddPaymentPassViewController, generateRequestWithCertificateChain certificates: [Data], nonce: Data, nonceSignature: Data, completionHandler handler: @escaping (PKAddPaymentPassRequest) -> Void)
  func addPaymentPassViewController(_ controller: PKAddPaymentPassViewController, didFinishAdding pass: PKPaymentPass?, error: (any Error)?)
}
@preconcurrency @MainActor open class PKAddPaymentPassViewController: UIViewController, @unchecked Sendable {
  open class func canAddPaymentPass() -> Bool { false }
  open weak var delegate: (any PKAddPaymentPassViewControllerDelegate)?
  public init?(requestConfiguration configuration: PKAddPaymentPassRequestConfiguration, delegate: (any PKAddPaymentPassViewControllerDelegate)?) { return nil }
  public required init?(coder: NSCoder) { nil }
}
@preconcurrency @MainActor public protocol PKAddSecureElementPassViewControllerDelegate: NSObjectProtocol {
  func addSecureElementPassViewController(_ controller: PKAddSecureElementPassViewController, didFinishAdding pass: PKSecureElementPass?, error: (any Error)?)
  func addSecureElementPassViewController(_ controller: PKAddSecureElementPassViewController, didFinishAddingSecureElementPasses passes: [PKSecureElementPass]?, error: (any Error)?)
}
extension PKAddSecureElementPassViewControllerDelegate {
  public func addSecureElementPassViewController(_ controller: PKAddSecureElementPassViewController, didFinishAdding pass: PKSecureElementPass?, error: (any Error)?) {}
  public func addSecureElementPassViewController(_ controller: PKAddSecureElementPassViewController, didFinishAddingSecureElementPasses passes: [PKSecureElementPass]?, error: (any Error)?) {}
}
@preconcurrency @MainActor open class PKAddSecureElementPassViewController: UIViewController, @unchecked Sendable {
  open class func canAddSecureElementPass(configuration: PKAddSecureElementPassConfiguration) -> Bool { false }
  open weak var delegate: (any PKAddSecureElementPassViewControllerDelegate)?
  public init?(configuration: PKAddSecureElementPassConfiguration, delegate: (any PKAddSecureElementPassViewControllerDelegate)?) { return nil }
  public required init?(coder: NSCoder) { nil }
}
@preconcurrency @MainActor public protocol PKShareSecureElementPassViewControllerDelegate: NSObjectProtocol {
  func shareSecureElementPassViewController(_ controller: PKShareSecureElementPassViewController, didFinishWith result: PKShareSecureElementPassResult)
  func shareSecureElementPassViewController(_ controller: PKShareSecureElementPassViewController, didCreateShare universalShareURL: URL?, activationCode: String?)
}
extension PKShareSecureElementPassViewControllerDelegate { public func shareSecureElementPassViewController(_ controller: PKShareSecureElementPassViewController, didCreateShare universalShareURL: URL?, activationCode: String?) {} }
@preconcurrency @MainActor open class PKShareSecureElementPassViewController: UIViewController, @unchecked Sendable {
  open weak var delegate: (any PKShareSecureElementPassViewControllerDelegate)?
  open var promptToShareURL = false
  public init(secureElementPass: PKSecureElementPass, delegate: (any PKShareSecureElementPassViewControllerDelegate)?) { self.delegate = delegate; super.init(nibName: nil, bundle: nil) }
  public required init?(coder: NSCoder) { nil }
  open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); delegate?.shareSecureElementPassViewController(self, didFinishWith: .failed) }
}
