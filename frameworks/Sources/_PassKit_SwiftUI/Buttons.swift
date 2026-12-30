@_exported import PassKit
@_exported import SwiftUI
import UIKit

// SwiftUI's buttons for payments and passes. They look like the ones of PassKit and call the same screens.

private struct Words: View {
  let text: String, back: Color, front: Color, line: Color?, action: () -> Void
  var body: some View {
    Button(action: action) { Text(text).font(.system(size: 17, weight: .medium)).lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 8).frame(minWidth: 100, maxWidth: .infinity, minHeight: 30, maxHeight: 54).foregroundStyle(front) }
      .buttonStyle(.plain).background(back, in: RoundedRectangle(cornerRadius: 6)).overlay { if let line { RoundedRectangle(cornerRadius: 6).strokeBorder(line, lineWidth: 1) } }
  }
}

// MARK: Paying
public struct PayWithApplePayButtonLabel: Hashable, Sendable {
  let type: PKPaymentButtonType
  public static let addMoney = Self(type: .addMoney), book = Self(type: .book), buy = Self(type: .buy), checkout = Self(type: .checkout), `continue` = Self(type: .continue), contribute = Self(type: .contribute), donate = Self(type: .donate)
  public static let inStore = Self(type: .inStore), order = Self(type: .order), plain = Self(type: .plain), reload = Self(type: .reload), rent = Self(type: .rent), setUp = Self(type: .setUp), subscribe = Self(type: .subscribe)
  public static let support = Self(type: .support), tip = Self(type: .tip), topUp = Self(type: .topUp)
}
public struct PayWithApplePayButtonStyle: Hashable, Sendable {
  let style: PKPaymentButtonStyle
  public static let automatic = Self(style: .automatic), black = Self(style: .black), white = Self(style: .white), whiteOutline = Self(style: .whiteOutline)
}
public enum PayWithApplePayButtonPaymentAuthorizationPhase: Sendable {
  case willAuthorize
  case didAuthorize(payment: PKPayment, resultHandler: (PKPaymentAuthorizationResult) -> Void)
  case didFinish
}
private struct PayStyle: EnvironmentKey { static var defaultValue: PayWithApplePayButtonStyle { .automatic } }
private struct WalletStyle: EnvironmentKey { static var defaultValue: AddPassToWalletButtonStyle { .black } }
private struct IdentityStyle: EnvironmentKey { static var defaultValue: VerifyIdentityWithWalletButtonStyle { .black } }
private struct Changes: EnvironmentKey { static var defaultValue: PayChanges { PayChanges() } }
private struct PayChanges {
  var method: ((PKPaymentMethod) async -> PKPaymentRequestPaymentMethodUpdate)?, way: ((PKShippingMethod) async -> PKPaymentRequestShippingMethodUpdate)?
  var contact: ((PKContact) async -> PKPaymentRequestShippingContactUpdate)?, coupon: ((String) async -> PKPaymentRequestCouponCodeUpdate)?
}
extension EnvironmentValues {
  fileprivate var payStyle: PayWithApplePayButtonStyle { get { self[PayStyle.self] } set { self[PayStyle.self] = newValue } }
  fileprivate var walletStyle: AddPassToWalletButtonStyle { get { self[WalletStyle.self] } set { self[WalletStyle.self] = newValue } }
  fileprivate var identityStyle: VerifyIdentityWithWalletButtonStyle { get { self[IdentityStyle.self] } set { self[IdentityStyle.self] = newValue } }
  fileprivate var payChanges: PayChanges { get { self[Changes.self] } set { self[Changes.self] = newValue } }
}
extension View {
  nonisolated public func payWithApplePayButtonStyle(_ style: PayWithApplePayButtonStyle) -> some View { environment(\.payStyle, style) }
  nonisolated public func payWithApplePayButtonDisableCardArt() -> some View { self }
  nonisolated public func addPassToWalletButtonStyle(_ style: AddPassToWalletButtonStyle) -> some View { environment(\.walletStyle, style) }
  nonisolated public func verifyIdentityWithWalletButtonStyle(_ style: VerifyIdentityWithWalletButtonStyle) -> some View { environment(\.identityStyle, style) }
  nonisolated public func onApplePayPaymentMethodChange(perform action: @escaping (PKPaymentMethod) async -> PKPaymentRequestPaymentMethodUpdate) -> some View { transformEnvironment(\.payChanges) { $0.method = action } }
  nonisolated public func onApplePayShippingMethodChange(perform action: @escaping (PKShippingMethod) async -> PKPaymentRequestShippingMethodUpdate) -> some View { transformEnvironment(\.payChanges) { $0.way = action } }
  nonisolated public func onApplePayShippingContactChange(perform action: @escaping (PKContact) async -> PKPaymentRequestShippingContactUpdate) -> some View { transformEnvironment(\.payChanges) { $0.contact = action } }
  nonisolated public func onApplePayCouponCodeChange(perform action: @escaping (String) async -> PKPaymentRequestCouponCodeUpdate) -> some View { transformEnvironment(\.payChanges) { $0.coupon = action } }
}

private final class Payer: NSObject, PKPaymentAuthorizationControllerDelegate {
  static var current: Payer?
  let phase: (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, changes: PayChanges, controller: PKPaymentAuthorizationController, request: PKPaymentRequest
  init(_ request: PKPaymentRequest, _ changes: PayChanges, _ phase: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void) { self.request = request; self.phase = phase; self.changes = changes; controller = .init(paymentRequest: request); super.init(); controller.delegate = self }
  func start() { Self.current = self; controller.present { if !$0 { Self.current = nil } } }
  func paymentAuthorizationControllerWillAuthorizePayment(_ controller: PKPaymentAuthorizationController) { phase(.willAuthorize) }
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didAuthorizePayment payment: PKPayment, handler: @escaping (PKPaymentAuthorizationResult) -> Void) { phase(.didAuthorize(payment: payment, resultHandler: handler)) }
  func paymentAuthorizationControllerDidFinish(_ controller: PKPaymentAuthorizationController) { controller.dismiss { Self.current = nil; self.phase(.didFinish) } }
  // An answer without items or methods leaves the sheet as it is.
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectPaymentMethod method: PKPaymentMethod, handler: @escaping (PKPaymentRequestPaymentMethodUpdate) -> Void) {
    if let ask = changes.method { Task { @MainActor in handler(await ask(method)) } } else { handler(.init(paymentSummaryItems: [])) }
  }
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingMethod way: PKShippingMethod, handler: @escaping (PKPaymentRequestShippingMethodUpdate) -> Void) {
    if let ask = changes.way { Task { @MainActor in handler(await ask(way)) } } else { handler(.init(paymentSummaryItems: [])) }
  }
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didSelectShippingContact contact: PKContact, handler: @escaping (PKPaymentRequestShippingContactUpdate) -> Void) {
    if let ask = changes.contact { Task { @MainActor in handler(await ask(contact)) } } else { handler(.init(paymentSummaryItems: [])) }
  }
  func paymentAuthorizationController(_ controller: PKPaymentAuthorizationController, didChangeCouponCode code: String, handler: @escaping (PKPaymentRequestCouponCodeUpdate) -> Void) {
    if let ask = changes.coupon { Task { @MainActor in handler(await ask(code)) } } else { handler(.init(paymentSummaryItems: [])) }
  }
}

public struct PayWithApplePayButton<Fallback: View>: View {
  let label: PayWithApplePayButtonLabel, act: (PayChangesBox) -> Void, fallback: Fallback
  struct PayChangesBox { fileprivate let changes: PayChanges }
  @Environment(\.payStyle) private var style
  @Environment(\.colorScheme) private var scheme
  @Environment(\.payChanges) private var changes
  public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { self.label = label; act = { _ in action() }; self.fallback = fallback() }
  public init(_ label: PayWithApplePayButtonLabel = .plain, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, @ViewBuilder fallback: () -> Fallback) {
    self.label = label; act = { Payer(request, $0.changes, onPaymentAuthorizationChange).start() }; self.fallback = fallback()
  }
  public init(_ label: PayWithApplePayButtonLabel = .plain, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, onMerchantSessionRequested: @escaping () async -> PKPaymentRequestMerchantSessionUpdate, @ViewBuilder fallback: () -> Fallback) {
    self.init(label, request: request, onPaymentAuthorizationChange: onPaymentAuthorizationChange, fallback: fallback)
  }
  public var body: some View {
    if PKPaymentAuthorizationController.canMakePayments() {
      let colors: (Color, Color, Color?) = switch style.style { case .white: (.white, .black, nil); case .whiteOutline: (.white, .black, .black); case .black: (.black, .white, nil); case .automatic: (.primary, scheme == .dark ? .black : .white, nil) }
      Words(text: label.type._words, back: colors.0, front: colors.1, line: colors.2) { act(PayChangesBox(changes: changes)) }
    } else { fallback }
  }
}
extension PayWithApplePayButton where Fallback == EmptyView {
  public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void) { self.init(label, action: action) { EmptyView() } }
  public init(_ label: PayWithApplePayButtonLabel = .plain, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void) { self.init(label, request: request, onPaymentAuthorizationChange: onPaymentAuthorizationChange) { EmptyView() } }
  public init(_ label: PayWithApplePayButtonLabel = .plain, request: PKPaymentRequest, onPaymentAuthorizationChange: @escaping (PayWithApplePayButtonPaymentAuthorizationPhase) -> Void, onMerchantSessionRequested: @escaping () async -> PKPaymentRequestMerchantSessionUpdate) { self.init(label, request: request, onPaymentAuthorizationChange: onPaymentAuthorizationChange) { EmptyView() } }
}

// MARK: Passes
public struct AddPassToWalletButtonStyle: Hashable, Sendable { let outlined: Bool; public static let black = Self(outlined: false), blackOutline = Self(outlined: true) }
public struct AddPassToWalletButtonFilter: Sendable {
  public static func paymentNetwork(_ network: PKPaymentNetwork) -> Self { Self() }
  public static func primaryAccountIdentifier(_ identifier: String) -> Self { Self() }
  public static func productIdentifier(_ identifier: String) -> Self { Self() }
}
public struct AddPassToWalletButtonResponse: Sendable { public let certificates: [Data], nonce: Data, nonceSignature: Data }

private final class Adder: NSObject, PKAddPassesViewControllerDelegate {
  static var current: Adder?
  let passes: [PKPass], done: (Bool) -> Void
  init(_ passes: [PKPass], _ done: @escaping (Bool) -> Void) { self.passes = passes; self.done = done }
  @MainActor func start() {
    guard let screen = PKAddPassesViewController(passes: passes) else { done(false); return }
    var top = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { !$0.isHidden }?.rootViewController; while let next = top?.presentedViewController { top = next }
    guard let top else { done(false); return }; Self.current = self; screen.delegate = self; top.present(screen, animated: true)
  }
  func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) { controller.dismiss(animated: true); let library = PKPassLibrary(); done(passes.allSatisfy(library.containsPass)); Self.current = nil }
}
/// Bank cards and car keys need a phone's secure chip, so only the fallback shows for them.
public struct AddPassToWalletButton<Fallback: View>: View {
  let action: (() -> Void)?, fallback: Fallback
  @Environment(\.walletStyle) private var style
  private init(can action: (() -> Void)?, _ fallback: Fallback) { self.action = action; self.fallback = fallback }
  public init(_ passes: [PKPass], onCompletion: @escaping (Bool) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: { MainActor.assumeIsolated { Adder(passes, onCompletion).start() } }, fallback()) }
  public init(action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: action, fallback()) }
  public init(_ configuration: PKAddSecureElementPassConfiguration, onCompletion: @escaping (Result<[PKSecureElementPass], any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: nil, fallback()) }
  public init(_ configuration: PKAddPaymentPassRequestConfiguration, onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: nil, fallback()) }
  public init(_ scheme: PKEncryptionScheme, cardholderName: String, passStyle: PKAddPaymentPassStyle, primaryAccountSuffix: String? = nil, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: nil, fallback()) }
  public init(_ scheme: PKEncryptionScheme, primaryAccountSuffix: String, passStyle: PKAddPaymentPassStyle, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: nil, fallback()) }
  public init(carKeyPassword: String, supportedRadioTechnologies: PKRadioTechnology, issuerIdentifier: String, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.init(can: nil, fallback()) }
  public var body: some View { if let action { Words(text: "Add to Apple Wallet", back: .black, front: .white, line: style.outlined ? .gray : nil, action: action) } else { fallback } }
}
extension AddPassToWalletButton where Fallback == EmptyView {
  public init(_ passes: [PKPass], onCompletion: @escaping (Bool) -> Void) { self.init(passes, onCompletion: onCompletion) { EmptyView() } }
  public init(action: @escaping () -> Void) { self.init(action: action) { EmptyView() } }
  public init(_ configuration: PKAddSecureElementPassConfiguration, onCompletion: @escaping (Result<[PKSecureElementPass], any Error>) -> Void) { self.init(can: nil, EmptyView()) }
  public init(_ configuration: PKAddPaymentPassRequestConfiguration, onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) { self.init(can: nil, EmptyView()) }
  public init(_ scheme: PKEncryptionScheme, cardholderName: String, passStyle: PKAddPaymentPassStyle, primaryAccountSuffix: String? = nil, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) { self.init(can: nil, EmptyView()) }
  public init(_ scheme: PKEncryptionScheme, primaryAccountSuffix: String, passStyle: PKAddPaymentPassStyle, cardDetails: [PKLabeledValue]? = nil, description: String? = nil, filters: [AddPassToWalletButtonFilter], onRequest: @escaping (AddPassToWalletButtonResponse) async -> PKAddPaymentPassRequest, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) { self.init(can: nil, EmptyView()) }
  public init(carKeyPassword: String, supportedRadioTechnologies: PKRadioTechnology, issuerIdentifier: String, onCompletion: @escaping (Result<PKSecureElementPass, any Error>) -> Void) { self.init(can: nil, EmptyView()) }
}

// MARK: Identity
public struct VerifyIdentityWithWalletButtonLabel: Hashable, Sendable {
  let label: PKIdentityButton.Label
  public static let `continue` = Self(label: .continue), verify = Self(label: .verify), verifyAge = Self(label: .verifyAge), verifyIdentity = Self(label: .verifyIdentity)
}
public struct VerifyIdentityWithWalletButtonStyle: Hashable, Sendable { let outlined: Bool; public static let black = Self(outlined: false), blackOutline = Self(outlined: true) }
/// Nobody has an identity card in the simulator, so a request shows the fallback.
public struct VerifyIdentityWithWalletButton<Fallback: View>: View {
  let label: VerifyIdentityWithWalletButtonLabel, action: (() -> Void)?, fallback: Fallback
  @Environment(\.identityStyle) private var style
  public init(_ label: VerifyIdentityWithWalletButtonLabel, request: PKIdentityRequest, onCompletion: @escaping (Result<PKIdentityDocument, any Error>) -> Void, @ViewBuilder fallback: () -> Fallback) { self.label = label; action = nil; self.fallback = fallback() }
  public var body: some View { if let action { Words(text: label.label._words, back: .black, front: .white, line: style.outlined ? .gray : nil, action: action) } else { fallback } }
}
extension VerifyIdentityWithWalletButton where Fallback == EmptyView {
  public init(_ label: VerifyIdentityWithWalletButtonLabel, action: @escaping () -> Void) { self.label = label; self.action = action; fallback = EmptyView() }
  public init(_ label: VerifyIdentityWithWalletButtonLabel, request: PKIdentityRequest, onCompletion: @escaping (Result<PKIdentityDocument, any Error>) -> Void) { self.init(label, request: request, onCompletion: onCompletion) { EmptyView() } }
}

// MARK: Offers to pay later, which Apple has ended, and advertising for Apple Pay
public struct PayLaterViewAction: Hashable, Sendable { let name: String; public static let calculator = Self(name: "calculator"), learnMore = Self(name: "learnMore") }
public struct PayLaterViewDisplayStyle: Hashable, Sendable { let name: String; public static let standard = Self(name: "standard"), badge = Self(name: "badge"), checkout = Self(name: "checkout"), price = Self(name: "price") }
public struct PayLaterView: View { public init(amount: Decimal, currency: Locale.Currency) {}; public var body: some View { EmptyView() } }
extension View {
  nonisolated public func payLaterViewDisplayStyle(_ style: PayLaterViewDisplayStyle) -> some View { self }
  nonisolated public func payLaterViewAction(_ action: PayLaterViewAction) -> some View { self }
}
public struct ApplePayMerchandisingAction: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static var learnMore: Self { Self(rawValue: "learnMore") } }
public struct ApplePayMerchandisingStyle: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static var standard: Self { Self(rawValue: "standard") } }
public struct ApplePayMerchandisingPartnerConfiguration: Sendable { public static let all = Self(), none = Self(); public static func limited(partnerIdentifiers: [String]) -> Self { Self() } }
public struct ApplePayMerchandisingView<Fallback: View>: View {
  let fallback: Fallback
  public init(amount: Decimal, currency: Locale.Currency, region: Locale.Region, action: ApplePayMerchandisingAction = .learnMore, style: ApplePayMerchandisingStyle = .standard, partners: ApplePayMerchandisingPartnerConfiguration = .all, @ViewBuilder fallback: () -> Fallback) { self.fallback = fallback() }
  public var body: some View { fallback }
}
