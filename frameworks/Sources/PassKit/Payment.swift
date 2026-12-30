import Contacts
import Foundation
import UIKit

// The payment sheet. Like Apple's simulator it pays with a made-up card: the token says "Simulated Identifier" and has no payment data,
// so a server can't take money with it. The sheet looks like a plain list and has none of Apple's logos.

public protocol PKPaymentAuthorizationControllerDelegate: NSObjectProtocol {
  func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController)
  func paymentAuthorizationControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationController)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didRequestMerchantSessionUpdate handler: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didChangeCouponCode couponCode: String, handler completion: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingMethod shippingMethod: PKShippingMethod, handler completion: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingMethod shippingMethod: PKShippingMethod, completion: @escaping (PKPaymentAuthorizationStatus, [PKPaymentSummaryItem]) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingContact contact: PKContact, handler completion: @escaping (PKPaymentRequestShippingContactUpdate) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingContact contact: PKContact, completion: @escaping (PKPaymentAuthorizationStatus, [PKShippingMethod], [PKPaymentSummaryItem]) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectPaymentMethod paymentMethod: PKPaymentMethod, handler completion: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void)
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectPaymentMethod paymentMethod: PKPaymentMethod, completion: @escaping ([PKPaymentSummaryItem]) -> Void)
  func presentationWindow(for controller: PKPaymentAuthorizationController) -> UIWindow?
}
// What a delegate leaves out changes nothing. The newer methods fall back to the older ones.
extension PKPaymentAuthorizationControllerDelegate {
  public func paymentAuthorizationControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationController) {}
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
    paymentAuthorizationController(controller, didAuthorizePayment: payment, completion: { completion(PKPaymentAuthorizationResult(status: $0, errors: nil)) })
  }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void) { completion(.failure) }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didRequestMerchantSessionUpdate handler: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void) { handler(PKPaymentRequestMerchantSessionUpdate(status: .success, merchantSession: nil)) }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didChangeCouponCode couponCode: String, handler completion: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) { completion(PKPaymentRequestCouponCodeUpdate(paymentSummaryItems: controller._now.items)) }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingMethod shippingMethod: PKShippingMethod, handler completion: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) {
    paymentAuthorizationController(controller, didSelectShippingMethod: shippingMethod, completion: { let update = PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: $1); update.status = $0; completion(update) })
  }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingMethod shippingMethod: PKShippingMethod, completion: @escaping (PKPaymentAuthorizationStatus, [PKPaymentSummaryItem]) -> Void) { completion(.success, controller._now.items) }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingContact contact: PKContact, handler completion: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) {
    paymentAuthorizationController(controller, didSelectShippingContact: contact, completion: { let update = PKPaymentRequestShippingContactUpdate(errors: nil, paymentSummaryItems: $2, shippingMethods: $1); update.status = $0; completion(update) })
  }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingContact contact: PKContact, completion: @escaping (PKPaymentAuthorizationStatus, [PKShippingMethod], [PKPaymentSummaryItem]) -> Void) { completion(.success, controller._now.methods, controller._now.items) }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectPaymentMethod paymentMethod: PKPaymentMethod, handler completion: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void) {
    paymentAuthorizationController(controller, didSelectPaymentMethod: paymentMethod, completion: { completion(PKPaymentRequestPaymentMethodUpdate(paymentSummaryItems: $0)) })
  }
  public func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectPaymentMethod paymentMethod: PKPaymentMethod, completion: @escaping ([PKPaymentSummaryItem]) -> Void) { completion(controller._now.items) }
  public func presentationWindow(for controller: PKPaymentAuthorizationController) -> UIWindow? { nil }
}

@preconcurrency @MainActor public protocol PKPaymentAuthorizationViewControllerDelegate: NSObjectProtocol {
  func paymentAuthorizationViewControllerDidFinish(_ controller: PKPaymentAuthorizationViewController)
  func paymentAuthorizationViewControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationViewController)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didRequestMerchantSessionUpdate handler: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didChangeCouponCode couponCode: String, handler completion: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect shippingMethod: PKShippingMethod, handler completion: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect shippingMethod: PKShippingMethod, completion: @escaping (PKPaymentAuthorizationStatus, [PKPaymentSummaryItem]) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, handler completion: @escaping (PKPaymentRequestShippingContactUpdate) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, completion: @escaping (PKPaymentAuthorizationStatus, [PKShippingMethod], [PKPaymentSummaryItem]) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect paymentMethod: PKPaymentMethod, handler completion: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void)
  func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect paymentMethod: PKPaymentMethod, completion: @escaping ([PKPaymentSummaryItem]) -> Void)
}
extension PKPaymentAuthorizationViewControllerDelegate {
  public func paymentAuthorizationViewControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationViewController) {}
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, handler completion: @escaping (PKPaymentAuthorizationResult) -> Void) {
    paymentAuthorizationViewController(controller, didAuthorizePayment: payment, completion: { completion(PKPaymentAuthorizationResult(status: $0, errors: nil)) })
  }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, completion: @escaping (PKPaymentAuthorizationStatus) -> Void) { completion(.failure) }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didRequestMerchantSessionUpdate handler: @escaping (PKPaymentRequestMerchantSessionUpdate) -> Void) { handler(PKPaymentRequestMerchantSessionUpdate(status: .success, merchantSession: nil)) }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didChangeCouponCode couponCode: String, handler completion: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) { completion(PKPaymentRequestCouponCodeUpdate(paymentSummaryItems: controller._now.items)) }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect shippingMethod: PKShippingMethod, handler completion: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) {
    paymentAuthorizationViewController(controller, didSelect: shippingMethod, completion: { (status: PKPaymentAuthorizationStatus, items: [PKPaymentSummaryItem]) in let update = PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: items); update.status = status; completion(update) })
  }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect shippingMethod: PKShippingMethod, completion: @escaping (PKPaymentAuthorizationStatus, [PKPaymentSummaryItem]) -> Void) { completion(.success, controller._now.items) }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, handler completion: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) {
    paymentAuthorizationViewController(controller, didSelectShippingContact: contact, completion: { let update = PKPaymentRequestShippingContactUpdate(errors: nil, paymentSummaryItems: $2, shippingMethods: $1); update.status = $0; completion(update) })
  }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, completion: @escaping (PKPaymentAuthorizationStatus, [PKShippingMethod], [PKPaymentSummaryItem]) -> Void) { completion(.success, controller._now.methods, controller._now.items) }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect paymentMethod: PKPaymentMethod, handler completion: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void) {
    paymentAuthorizationViewController(controller, didSelect: paymentMethod, completion: { (items: [PKPaymentSummaryItem]) in completion(PKPaymentRequestPaymentMethodUpdate(paymentSummaryItems: items)) })
  }
  public func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect paymentMethod: PKPaymentMethod, completion: @escaping ([PKPaymentSummaryItem]) -> Void) { completion(controller._now.items) }
}

/// What the sheet shows at the moment
final class PaymentState {
  var items: [PKPaymentSummaryItem], methods: [PKShippingMethod], chosen: PKShippingMethod?, contact: PKContact?, coupon: String
  init(_ request: PKPaymentRequest) { items = request.paymentSummaryItems; methods = request.shippingMethods ?? []; chosen = methods.first; coupon = request.couponCode ?? ""; contact = request.shippingContact }
}

private func canPay(_ networks: [PKPaymentNetwork]) -> Bool { networks.contains { PKPaymentNetwork.all.contains($0) } }

/// Shows the sheet over whatever the app shows, for apps that don't use view controllers.
open class PKPaymentAuthorizationController: NSObject {
  open class func canMakePayments() -> Bool { true }
  open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork]) -> Bool { canPay(networks) }
  open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { canPay(networks) }
  open class func supportsDisbursements() -> Bool { false }
  open class func supportsDisbursements(using networks: [PKPaymentNetwork]) -> Bool { false }
  open class func supportsDisbursements(using networks: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { false }
  open weak var delegate: (any PKPaymentAuthorizationControllerDelegate)?
  let _request: PKPaymentRequest, _now: PaymentState
  private var sheet: PKPaymentAuthorizationViewController?, relay: Relay?
  public init(paymentRequest request: PKPaymentRequest) { _request = request; _now = PaymentState(request); super.init() }
  public convenience init(disbursementRequest request: PKDisbursementRequest) { let empty = PKPaymentRequest(); empty.merchantIdentifier = request.merchantIdentifier; self.init(paymentRequest: empty) }
  /// The controller stays alive while its sheet is there.
  open func present(completion: ((Bool) -> Void)? = nil) {
    DispatchQueue.main.async { MainActor.assumeIsolated {
      guard self.sheet == nil, let sheet = PKPaymentAuthorizationViewController(self._request, self._now), let top = _topController(self.delegate?.presentationWindow(for: self)) else { completion?(false); return }
      let relay = Relay(self); self.relay = relay; self.sheet = sheet; sheet.delegate = relay
      top.present(sheet, animated: true) { completion?(true) }
    } }
  }
  open func present() async -> Bool { await withCheckedContinuation { done in present { done.resume(returning: $0) } } }
  open func dismiss(completion: (() -> Void)? = nil) {
    DispatchQueue.main.async { MainActor.assumeIsolated {
      let sheet = self.sheet; self.sheet = nil; self.relay = nil
      if let from = sheet?.presentingViewController { from.dismiss(animated: true, completion: completion) } else { completion?() }
    } }
  }
  open func dismiss() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in dismiss { done.resume() } } }

  private final class Relay: NSObject, PKPaymentAuthorizationViewControllerDelegate {
    let owner: PKPaymentAuthorizationController; var delegate: (any PKPaymentAuthorizationControllerDelegate)? { owner.delegate }
    init(_ owner: PKPaymentAuthorizationController) { self.owner = owner }
    func paymentAuthorizationViewControllerDidFinish(_ controller: PKPaymentAuthorizationViewController) { delegate?.paymentAuthorizationControllerDidFinish(owner) }
    func paymentAuthorizationViewControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationViewController) { delegate?.paymentAuthorizationControllerWillAuthorizePayment(owner) }
    func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didAuthorizePayment payment: PKPayment, handler: @escaping (PKPaymentAuthorizationResult) -> Void) {
      if let delegate { delegate.paymentAuthorizationController(owner, didAuthorizePayment: payment, handler: handler) } else { handler(PKPaymentAuthorizationResult(status: .failure, errors: nil)) }
    }
    func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didChangeCouponCode code: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) { delegate?.paymentAuthorizationController(owner, didChangeCouponCode: code, handler: handler) }
    func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect method: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) { delegate?.paymentAuthorizationController(owner, didSelectShippingMethod: method, handler: handler) }
    func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelectShippingContact contact: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) { delegate?.paymentAuthorizationController(owner, didSelectShippingContact: contact, handler: handler) }
    func paymentAuthorizationViewController(_ controller: PKPaymentAuthorizationViewController, didSelect method: PKPaymentMethod, handler: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void) { delegate?.paymentAuthorizationController(owner, didSelectPaymentMethod: method, handler: handler) }
  }
}

@preconcurrency @MainActor open class PKPaymentAuthorizationViewController: UIViewController {
  open class func canMakePayments() -> Bool { true }
  open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork]) -> Bool { canPay(networks) }
  open class func canMakePayments(usingNetworks networks: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { canPay(networks) }
  open class func supportsDisbursements() -> Bool { false }
  open class func supportsDisbursements(using networks: [PKPaymentNetwork]) -> Bool { false }
  open class func supportsDisbursements(using networks: [PKPaymentNetwork], capabilities: PKMerchantCapability) -> Bool { false }
  open weak var delegate: (any PKPaymentAuthorizationViewControllerDelegate)?
  let _request: PKPaymentRequest, _now: PaymentState
  private let rows = UIStackView(), pay = UIButton(type: .system), cancel = UIButton(type: .system), note = UILabel(), coupon = UITextField()
  private var isBusy = false, isStarted = false, isFinished = false
  private lazy var method: PKPaymentMethod = {
    let one = PKPaymentMethod(); one._name = "Simulated Instrument"; one._type = _request.merchantCapabilities.contains(.debit) && !_request.merchantCapabilities.contains(.credit) ? .debit : .credit
    one._network = _request.supportedNetworks.first { PKPaymentNetwork.all.contains($0) }; return one
  }()

  /// Nil if the request lacks something that Apple asks for.
  public convenience init?(paymentRequest request: PKPaymentRequest) { self.init(request, PaymentState(request)) }
  public convenience init(disbursementRequest request: PKDisbursementRequest) { let empty = PKPaymentRequest(); self.init(unchecked: empty, PaymentState(empty)) }
  convenience init?(_ request: PKPaymentRequest, _ now: PaymentState) {
    func missing(_ what: String) { FileHandle.standardError.write(Data("PassKit: the payment request has no \(what)\n".utf8)) }
    if request.merchantIdentifier.isEmpty { missing("merchantIdentifier"); return nil }
    if request.countryCode.count != 2 { missing("countryCode"); return nil }
    if request.currencyCode.count != 3 { missing("currencyCode"); return nil }
    if !canPay(request.supportedNetworks) { missing("supportedNetworks"); return nil }
    if request.paymentSummaryItems.isEmpty { missing("paymentSummaryItems"); return nil }
    self.init(unchecked: request, now)
  }
  private init(unchecked request: PKPaymentRequest, _ now: PaymentState) { _request = request; _now = now; super.init(nibName: nil, bundle: nil); isModalInPresentation = true }
  public required init?(coder: NSCoder) { fatalError("made with a request") }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemGroupedBackground
    let title = UILabel(); title.text = "Apple Pay"; title.font = .systemFont(ofSize: 20, weight: .semibold)
    cancel.setTitle("Cancel", for: .normal); cancel.addTarget(self, action: #selector(cancelled), for: .touchUpInside)
    pay.setTitle("Pay with Passcode", for: .normal); pay.setTitleColor(.white, for: .normal); pay.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold); pay.backgroundColor = .systemBlue; pay.layer.cornerRadius = 12
    pay.addTarget(self, action: #selector(payNow), for: .touchUpInside)
    note.font = .systemFont(ofSize: 13); note.textColor = .systemRed; note.numberOfLines = 0; note.textAlignment = .center
    coupon.placeholder = "Coupon Code"; coupon.text = _now.coupon; coupon.returnKeyType = .done; coupon.autocorrectionType = .no; coupon.addTarget(self, action: #selector(couponDone), for: .editingDidEndOnExit)
    rows.axis = .vertical; rows.spacing = 1
    let scroll = UIScrollView(); for one in [title, cancel, scroll, note, pay] as [UIView] { one.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(one) }
    rows.translatesAutoresizingMaskIntoConstraints = false; scroll.addSubview(rows)
    let safe = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      title.topAnchor.constraint(equalTo: view.topAnchor, constant: 18), title.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
      cancel.centerYAnchor.constraint(equalTo: title.centerYAnchor), cancel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
      scroll.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 16), scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16), scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      rows.topAnchor.constraint(equalTo: scroll.topAnchor), rows.leadingAnchor.constraint(equalTo: scroll.leadingAnchor), rows.trailingAnchor.constraint(equalTo: scroll.trailingAnchor), rows.bottomAnchor.constraint(equalTo: scroll.bottomAnchor), rows.widthAnchor.constraint(equalTo: scroll.widthAnchor),
      note.topAnchor.constraint(equalTo: scroll.bottomAnchor, constant: 8), note.leadingAnchor.constraint(equalTo: scroll.leadingAnchor), note.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
      pay.topAnchor.constraint(equalTo: note.bottomAnchor, constant: 8), pay.leadingAnchor.constraint(equalTo: scroll.leadingAnchor), pay.trailingAnchor.constraint(equalTo: scroll.trailingAnchor), pay.heightAnchor.constraint(equalToConstant: 50), pay.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -12)
    ])
    if _now.contact == nil, !_request.requiredShippingContactFields.isEmpty { _now.contact = Self.person }
    show()
  }
  /// The app hears of the card and the address before anybody touches the sheet.
  open override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated); if isStarted { return }; isStarted = true
    guard let delegate else { return }
    ask { delegate.paymentAuthorizationViewController(self, didSelect: self.method, handler: $0 as (PKPaymentRequestPaymentMethodUpdate) -> Void) } then: { [self] in
      if let contact = _now.contact, _request.requiredShippingContactFields.contains(.postalAddress) { ask { delegate.paymentAuthorizationViewController(self, didSelectShippingContact: Self.partly(contact), handler: $0 as (PKPaymentRequestShippingContactUpdate) -> Void) } }
    }
  }
  private static var person: PKContact {
    let one = PKContact(), address = CNMutablePostalAddress(); address.street = "1 Test Street"; address.city = "Cupertino"; address.state = "CA"; address.postalCode = "95014"; address.country = "United States"; address.isoCountryCode = "US"
    one.name = PersonNameComponents(); one.name?.givenName = "Test"; one.name?.familyName = "Person"; one.postalAddress = address; one.emailAddress = "test@example.com"; one.phoneNumber = CNPhoneNumber(stringValue: "(555) 555-0100"); return one
  }
  /// Until the payment is allowed, an app learns only roughly where the parcel goes.
  private static func partly(_ contact: PKContact) -> PKContact {
    let one = PKContact(), address = CNMutablePostalAddress(); guard let full = contact.postalAddress else { return one }
    address.city = full.city; address.state = full.state; address.postalCode = full.postalCode; address.country = full.country; address.isoCountryCode = full.isoCountryCode; one.postalAddress = address; return one
  }

  private func ask<Update: PKPaymentRequestUpdate>(_ question: (@escaping (Update) -> Void) -> Void, then: (() -> Void)? = nil) {
    isBusy = true; pay.isEnabled = false; pay.alpha = 0.4
    question { update in DispatchQueue.main.async { MainActor.assumeIsolated {
      self.isBusy = false; self.pay.isEnabled = true
      if !update.paymentSummaryItems.isEmpty { self._now.items = update.paymentSummaryItems }
      if !update.shippingMethods.isEmpty { self._now.methods = update.shippingMethods; let old = self._now.chosen; self._now.chosen = update.shippingMethods.first { $0.identifier == old?.identifier } ?? update.shippingMethods.first }
      self.tell(update._errors, failed: update.status != .success); self.show(); then?()
    } } }
  }
  private func tell(_ errors: [any Error], failed: Bool) {
    note.text = errors.isEmpty ? failed ? "Something about this order doesn’t fit." : nil : errors.map(\.localizedDescription).joined(separator: "\n")
    pay.alpha = errors.isEmpty && !failed ? 1 : 0.4; pay.isEnabled = errors.isEmpty && !failed
  }

  private func money(_ item: PKPaymentSummaryItem) -> String {
    if item.type == .pending { return "Amount Pending" }
    let writer = NumberFormatter(); writer.numberStyle = .currency; writer.currencyCode = _request.currencyCode; return writer.string(from: item.amount) ?? "\(item.amount)"
  }
  private func row(_ left: String, _ right: String, bold: Bool = false, detail: String? = nil) -> UIView {
    let name = UILabel(), value = UILabel(), line = UIStackView(arrangedSubviews: [name, value])
    name.text = left; value.text = right; value.textAlignment = .right; name.numberOfLines = 0; value.numberOfLines = 0
    for one in [name, value] { one.font = .systemFont(ofSize: bold ? 20 : 15, weight: bold ? .semibold : .regular) }
    if let detail, !detail.isEmpty { let text = NSMutableAttributedString(string: left + "\n"); text.append(NSAttributedString(string: detail, attributes: [.foregroundColor: UIColor.secondaryLabel, .font: UIFont.systemFont(ofSize: 13)])); name.attributedText = text }
    value.setContentHuggingPriority(.required, for: .horizontal); value.setContentCompressionResistancePriority(.required, for: .horizontal)
    line.spacing = 12; line.isLayoutMarginsRelativeArrangement = true; line.layoutMargins = UIEdgeInsets(top: 11, left: 14, bottom: 11, right: 14); line.backgroundColor = .secondarySystemGroupedBackground
    return line
  }
  private func show() {
    guard isViewLoaded else { return }
    for old in rows.arrangedSubviews where old !== coupon.superview { old.removeFromSuperview() }
    rows.arrangedSubviews.forEach { rows.removeArrangedSubview($0) }
    var all = [row("Simulated Instrument", method.network?.rawValue ?? "")]
    if let contact = _now.contact {
      let wanted = _request.requiredShippingContactFields
      if wanted.contains(.postalAddress), let address = contact.postalAddress { all.append(row("Ship to", [contact.name.map { PersonNameComponentsFormatter().string(from: $0) }, address.street, "\(address.city) \(address.state) \(address.postalCode)"].compactMap { $0 }.joined(separator: "\n"))) }
      let reach = [wanted.contains(.emailAddress) ? contact.emailAddress : nil, wanted.contains(.phoneNumber) ? contact.phoneNumber?.stringValue : nil].compactMap { $0 }
      if !reach.isEmpty { all.append(row("Contact", reach.joined(separator: "\n"))) }
    }
    for (index, way) in _now.methods.enumerated() {
      let line = row((way === _now.chosen ? "✓ " : "") + way.label, money(way), detail: way.detail); line.tag = index; line.isAccessibilityElement = true; line.accessibilityLabel = way.label
      line.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(choose(_:)))); all.append(line)
    }
    if _request.supportsCouponCode {
      if coupon.superview == nil { let line = row("", ""); line.subviews.forEach { $0.removeFromSuperview() }; (line as? UIStackView)?.addArrangedSubview(coupon) }
      if let line = coupon.superview { all.append(line) }
    }
    all += _now.items.dropLast().map { row($0.label, money($0)) }
    if let total = _now.items.last { all.append(row("Pay \(total.label)", money(total), bold: true)) }
    all.forEach(rows.addArrangedSubview)
  }

  @objc func choose(_ tap: UITapGestureRecognizer) {
    guard !isBusy, let index = tap.view?.tag, _now.methods.indices.contains(index), _now.methods[index] !== _now.chosen else { return }
    let way = _now.methods[index]; _now.chosen = way; show()
    if let delegate { ask { delegate.paymentAuthorizationViewController(self, didSelect: way, handler: $0 as (PKPaymentRequestShippingMethodUpdate) -> Void) } }
  }
  @objc func couponDone() {
    let code = coupon.text ?? ""; guard !isBusy, code != _now.coupon else { return }; _now.coupon = code
    if let delegate { ask { delegate.paymentAuthorizationViewController(self, didChangeCouponCode: code, handler: $0) } }
  }
  @objc func cancelled() { finish() }
  private func finish() { if !isFinished { isFinished = true; delegate?.paymentAuthorizationViewControllerDidFinish(self) } }
  @objc func payNow() {
    guard !isBusy, !isFinished, let delegate else { return }
    isBusy = true; cancel.isEnabled = false; pay.setTitle("Processing", for: .normal); delegate.paymentAuthorizationViewControllerWillAuthorizePayment(self)
    let payment = PKPayment(); payment._token._method = method; payment._token._identifier = "Simulated Identifier"; payment._way = _now.chosen
    payment._shipping = _request.requiredShippingContactFields.isEmpty ? nil : _now.contact
    payment._billing = _request.requiredBillingContactFields.isEmpty ? nil : _request.billingContact ?? Self.person
    delegate.paymentAuthorizationViewController(self, didAuthorizePayment: payment, handler: { result in DispatchQueue.main.async { MainActor.assumeIsolated {
      self.isBusy = false; self.cancel.isEnabled = true
      if result.status == .success { self.note.text = nil; self.pay.setTitle("Done ✓", for: .normal); DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { MainActor.assumeIsolated { self.finish() } } } else {
        self.pay.setTitle("Pay with Passcode", for: .normal); self.note.text = result.errors.flatMap { $0.isEmpty ? nil : $0.map(\.localizedDescription).joined(separator: "\n") } ?? "Payment Not Completed"
      }
    } } } as (PKPaymentAuthorizationResult) -> Void)
  }
}
