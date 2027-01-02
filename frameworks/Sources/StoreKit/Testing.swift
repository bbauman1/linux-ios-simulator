import Foundation

/// How StoreKitTest reaches the store. Not for apps.
public enum _SimulatorStore {
  public struct Item: Sendable {
    public let id: UInt64, originalID: UInt64, productID: String, date: Date, expires: Date?, revoked: Date?, renews: Bool, issue: Bool, asking: Bool, consentPending: Bool
    init(_ it: Store.Purchase) {
      id = it.id; originalID = it.originalID; productID = it.productID; date = it.date; expires = it.expires; revoked = it.revoked; renews = it.renews == true; issue = it.issue == true; asking = it.asking == true; consentPending = it.consent == .pending
    }
  }
  /// Starts a session with the products of this file. False if it can't be read.
  public static func begin(_ configuration: URL, purchases: URL) -> Bool { guard Store.shared.load(configuration, purchases: purchases) else { return false }; Store.shared.rules = .init(active: true); return true }
  public static var locale: Locale { Store.shared.currency }
  @preconcurrency public static func rules(asks: Bool, interrupts: Bool, failure: SKError.Code?, grace: Bool, retries: Bool, storefront: String, length: (@Sendable (Product.SubscriptionPeriod) -> TimeInterval)?) {
    var it = Store.shared.rules; it.asks = asks; it.interrupts = interrupts; it.failure = failure; it.grace = grace; it.retries = retries; it.storefront = storefront; it.length = length; Store.shared.rules = it
  }
  public static func setError(_ error: (any Error)?, for name: String) { Store.shared.rules.errors[name] = error }
  public static func error(for name: String) -> (any Error)? { Store.shared.rules.errors[name] }
  public static var items: [Item] { Store.shared.everything().map(Item.init) }
  public static func product(_ id: String) -> Product? { Store.shared.product(id) }
  public static func remove(_ id: UInt64?) { Store.shared.remove(id) }
  public static func buy(_ product: Product, quantity: Int = 1, token: UUID? = nil) -> Transaction { let it = Store.shared.purchase(product, quantity: quantity, token: token); Store.shared.appear(it); return Transaction(it) }
  public static func buy(_ product: Product, options: Set<Product.PurchaseOption>) -> Transaction {
    var quantity = 1, token: UUID?; for option in options { switch option.kind { case .quantity(let value): quantity = value; case .token(let value): token = value; case .other: break } }
    return buy(product, quantity: quantity, token: token)
  }
  /// The parent has answered.
  public static func answer(_ id: UInt64, _ allowed: Bool) {
    guard let it = Store.shared.change(id, { $0.asking = nil }) else { return }
    if allowed { Store.shared.appear(it) } else { Store.shared.remove(id); for tell in Store.shared.outside { tell(it, false) } }
  }
  /// The payment works again: what was interrupted is bought, and what couldn't renew does.
  public static func resolve(_ id: UInt64) {
    var retried = false; guard let it = Store.shared.change(id, { retried = $0.retrying == true; $0.issue = nil; $0.retrying = nil }) else { return }
    if retried { Store.shared.renew(now: it.productID) } else { Store.shared.appear(it) }
  }
  public static func setRenews(_ id: UInt64, _ renews: Bool) { if let it = Store.shared.change(id, { $0.renews = renews }) { Store.shared.announce(Transaction(it)) } }
  public static func renew(_ product: String) { Store.shared.renew(now: product) }
  public static func expire(_ id: UInt64) { if let it = Store.shared.change(id, { $0.expires = Date(); $0.renews = false }) { Store.shared.announce(Transaction(it)) } }
  public static func refund(_ id: UInt64) { Store.shared.refund(id) }
  public static func setConsent(_ id: UInt64, asked: Bool, agreed: Bool) { if let it = Store.shared.change(id, { $0.consent = asked ? .pending : agreed ? .agreed : .declined }) { Store.shared.announce(Transaction(it)) } }
}
