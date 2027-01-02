@_exported import Foundation
import FoundationAdditions

/// The products of a .storekit file, as Xcode writes it, and what this app has bought.
final class Store: @unchecked Sendable {
  static let shared = Store()
  struct Purchase: Codable {
    var id: UInt64, originalID: UInt64, productID: String, date: Date, originalDate: Date, expires: Date?, revoked: Date?, quantity: Int, token: UUID?, finished = false
    /// Whether a subscription goes on after this period, and with which plan if the customer has picked another. `code` is the offer that was redeemed for it.
    var renews: Bool?, next: String?, code: String?
    // Only StoreKitTest sets these. A purchase that waits for a parent or for its issue doesn't exist for the app yet.
    var asking: Bool?, issue: Bool?, consent: Consent?, retrying: Bool?
    var hidden: Bool { asking == true || issue == true && retrying != true }
  }
  enum Consent: String, Codable { case pending, agreed, declined }
  /// What a test session has asked for.
  struct Rules {
    var active = false, asks = false, interrupts = false, failure: SKError.Code?, grace = false, retries = false, storefront = "USA", errors: [String: any Error] = [:]
    var length: (@Sendable (Product.SubscriptionPeriod) -> TimeInterval)?
  }
  private var _rules = Rules()
  var rules: Rules { get { lock.withLock { _rules } } set { lock.withLock { _rules = newValue } } }
  /// Purchases that the older API's queue didn't start itself: nil means declined.
  var outside: [@Sendable (Purchase, Bool) -> Void] = []
  private let lock = NSLock()
  private var purchases: [Purchase] = []
  private var listeners: [UUID: AsyncStream<VerificationResult<Transaction>>.Continuation] = [:]
  private var changeListeners: [UUID: AsyncStream<Change>.Continuation] = [:]
  private(set) var products: [Product] = []
  /// What a code gives, by the product it is for
  struct CodeOffer: Sendable { let name: String, product: Product, offer: Product.SubscriptionOffer }
  private(set) var codes: [CodeOffer] = []
  private(set) var currency: Locale = Locale(identifier: "en_US")
  private var file: URL

  private init() {
    let folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/StoreKit")
    file = folder.appendingPathComponent("simulator-purchases.json")
    let environment = ProcessInfo.processInfo.environment
    let configuration = environment["SIMULATOR_STOREKIT_CONFIG"].map { URL(fileURLWithPath: $0) } ?? Bundle.main.urls(forResourcesWithExtension: "storekit", subdirectory: nil)?.first.map { $0 as URL }
    purchases = (try? JSONDecoder().decode([Purchase].self, from: Data(contentsOf: file))) ?? []
    if let configuration { _ = load(configuration) }
  }
  /// Reads the products of a file. A test session uses it too, and gives its own place for the purchases.
  func load(_ configuration: URL, purchases place: URL? = nil) -> Bool {
    guard let root = (try? Data(contentsOf: configuration)).flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any] else { return false }
    let settings = root["settings"] as? [String: Any]
    currency = Locale(identifier: settings?["_locale"] as? String ?? "en_US")
    if let place { lock.withLock { file = place; purchases = (try? JSONDecoder().decode([Purchase].self, from: Data(contentsOf: place))) ?? [] } }
    let single = ((root["products"] as? [[String: Any]] ?? []) + (root["nonRenewingSubscriptions"] as? [[String: Any]] ?? [])).compactMap { product($0, nil) }
    let groups = (root["subscriptionGroups"] as? [[String: Any]] ?? []).flatMap { group in (group["subscriptions"] as? [[String: Any]] ?? []).compactMap { product($0, group) } }
    products = single + groups
    codes = (root["subscriptionGroups"] as? [[String: Any]] ?? []).flatMap { $0["subscriptions"] as? [[String: Any]] ?? [] }.flatMap { entry in
      (entry["codeOffers"] as? [[String: Any]] ?? []).compactMap { code in
        guard let product = products.first(where: { $0.id == entry["productID"] as? String }), let offer = offer(code, .promotional) else { return nil }
        return CodeOffer(name: code["referenceName"] as? String ?? offer.id ?? product.displayName, product: product, offer: offer)
      }
    }
    return true
  }

  /// The products with these names. The app's output says why some are missing, since stores just show nothing then.
  func products(named names: Set<String>) -> [Product] {
    let found = products.filter { names.contains($0.id) }, missing = names.subtracting(found.map(\.id)).sorted().joined(separator: ", ")
    if products.isEmpty, !names.isEmpty { simulatorHint("SIMULATOR_STOREKIT_CONFIG", "There are no products to buy. The app asked for \(missing). Start it with SIMULATOR_STOREKIT_CONFIG=<file.storekit> that describes them.") }
    else if !missing.isEmpty { simulatorHint("products", "The StoreKit configuration has no \(missing).") }
    return found
  }

  private func product(_ entry: [String: Any], _ group: [String: Any]?) -> Product? {
    guard let id = entry["productID"] as? String else { return nil }
    let texts = entry["localizations"] as? [[String: Any]] ?? [], language = Locale.preferredLanguages.first?.prefix(2) ?? "en"
    let text = texts.first { ($0["locale"] as? String)?.hasPrefix(language) == true } ?? texts.first
    let price = Decimal(string: entry["displayPrice"] as? String ?? "") ?? 0
    let kind: Product.ProductType = switch entry["type"] as? String {
    case "Consumable": .consumable; case "NonRenewingSubscription": .nonRenewable; case "RecurringSubscription": .autoRenewable; default: .nonConsumable }
    var subscription: Product.SubscriptionInfo?
    if let group, let period = (entry["recurringSubscriptionPeriod"] as? String).flatMap(Product.SubscriptionPeriod.init(iso:)) {
      let offer = entry["introductoryOffer"] as? [String: Any]
      subscription = .init(introductoryOffer: offer.flatMap { self.offer($0, .introductory) }, promotionalOffers: (entry["adHocOffers"] as? [[String: Any]] ?? []).compactMap { self.offer($0, .promotional) },
                           subscriptionGroupID: group["id"] as? String ?? "", groupDisplayName: group["name"] as? String ?? "", groupLevel: entry["groupNumber"] as? Int ?? 1, subscriptionPeriod: period)
      let display = price.formatted(.currency(code: currency.currency?.identifier ?? "USD").locale(currency)), offers = [subscription!.introductoryOffer].compactMap { $0 } + subscription!.promotionalOffers
      subscription!.pricingTerms = [.init(billingPlanType: .upFront, billingPrice: price, billingDisplayPrice: display, billingPeriod: period, commitmentInfo: .init(period: period, price: price, displayPrice: display), subscriptionOffers: offers)]
    }
    return Product(id: id, type: kind, displayName: text?["displayName"] as? String ?? entry["referenceName"] as? String ?? "", description: text?["description"] as? String ?? "",
                   price: price, isFamilyShareable: entry["familyShareable"] as? Bool ?? false, subscription: subscription, locale: currency)
  }
  private func offer(_ entry: [String: Any], _ type: Product.SubscriptionOffer.OfferType) -> Product.SubscriptionOffer? {
    guard let period = (entry["subscriptionPeriod"] as? String).flatMap(Product.SubscriptionPeriod.init(iso:)) else { return nil }
    let mode: Product.SubscriptionOffer.PaymentMode = switch entry["paymentMode"] as? String { case "payAsYouGo": .payAsYouGo; case "payUpFront": .payUpFront; default: .freeTrial }
    return .init(id: entry["offerID"] as? String, type: type, price: Decimal(string: entry["displayPrice"] as? String ?? "") ?? 0, period: period, periodCount: entry["numberOfPeriods"] as? Int ?? 1, paymentMode: mode, locale: currency)
  }

  func product(_ id: String) -> Product? { products.first { $0.id == id } }

  // MARK: Purchases
  func all() -> [Purchase] { renew(); return lock.withLock { purchases.filter { !$0.hidden } } }
  func everything() -> [Purchase] { renew(); return lock.withLock { purchases } }
  private func save() {
    try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? JSONEncoder().encode(purchases).write(to: file, options: .atomic)
  }
  func buy(_ product: Product, quantity: Int, token: UUID?) -> Transaction { Transaction(purchase(product, quantity: quantity, token: token)) }
  func purchase(_ product: Product, quantity: Int, token: UUID?, asking: Bool = false, issue: Bool = false, code: CodeOffer? = nil) -> Purchase {
    let purchase = lock.withLock { () -> Purchase in
      // What does not run out is bought once; buying it again gives the first purchase.
      if product.type == .nonConsumable, let old = purchases.first(where: { $0.productID == product.id && $0.revoked == nil && !$0.hidden }) { return old }
      let now = Date(), id = (purchases.map(\.id).max() ?? 0) + 1
      let first = product.subscription.flatMap { info in purchases.first { !$0.hidden && self.product($0.productID)?.subscription?.subscriptionGroupID == info.subscriptionGroupID } }
      let expires = product.subscription.flatMap { info -> Date? in
        if let code { return code.offer.paymentMode == .freeTrial ? end(code.offer.period, now) : end(info.subscriptionPeriod, now) }
        let free = info.introductoryOffer.map { $0.paymentMode == .freeTrial && first == nil } ?? false
        let period = free ? info.introductoryOffer!.period : info.subscriptionPeriod
        return end(period, now)
      }
      var new = Purchase(id: id, originalID: first?.originalID ?? id, productID: product.id, date: now, originalDate: first?.originalDate ?? now, expires: expires, revoked: nil, quantity: quantity, token: token)
      new.code = code?.name
      // As in Xcode, a subscription goes on until it is cancelled.
      if product.type == .autoRenewable { new.renews = true }
      if _rules.active { if asking { new.asking = true }; if issue { new.issue = true } }
      purchases.append(new); save()
      return new
    }
    wake(purchase); if !purchase.hidden { announce(changed: purchase.productID) }
    return purchase
  }
  private func end(_ period: Product.SubscriptionPeriod, _ from: Date) -> Date? { _rules.length.map { from + $0(period) } ?? Calendar.current.date(byAdding: period.components, to: from) }

  // MARK: Renewals
  private func wake(_ purchase: Purchase) {
    guard purchase.renews == true, let expires = purchase.expires, expires.timeIntervalSinceNow < 86400 else { return }
    DispatchQueue.global().asyncAfter(deadline: .now() + max(0, expires.timeIntervalSinceNow) + 0.01) { self.renew() }
  }
  /// Adds the periods that have begun since the last look.
  func renew(now product: String? = nil) {
    var new: [Purchase] = []
    lock.withLock {
      var forced = product
      for _ in 0..<1000 {
        guard let index = purchases.indices.first(where: { i in
          let it = purchases[i]; guard it.renews == true, !it.hidden, it.revoked == nil, it.retrying != true, let expires = it.expires, expires <= Date() || it.productID == forced else { return false }
          return !purchases[(i + 1)...].contains { $0.originalID == it.originalID && !$0.hidden }
        }), let item = self.product(purchases[index].next ?? purchases[index].productID), let period = item.subscription?.subscriptionPeriod else { break }
        let old = purchases[index]
        if old.consent == .pending || old.consent == .declined { purchases[index].renews = false; continue }
        if _rules.retries, forced == nil { purchases[index].retrying = true; purchases[index].issue = true; continue }
        let from = forced == nil ? old.expires! : Date(), id = (purchases.map(\.id).max() ?? 0) + 1; if forced != nil { purchases[index].expires = from; forced = nil }
        var next = Purchase(id: id, originalID: old.originalID, productID: item.id, date: from, originalDate: old.originalDate, expires: end(period, from), revoked: nil, quantity: 1, token: old.token); next.renews = true
        purchases[index].renews = false; purchases.append(next); new.append(next)
      }
      if !new.isEmpty || product != nil { save() }
    }
    for item in new { announce(Transaction(item)); for tell in outside { tell(item, true) } }
    if let last = new.last { wake(last) }
  }
  /// Changes one purchase; nil if there is none with this number.
  func change(_ id: UInt64, _ body: (inout Purchase) -> Void) -> Purchase? {
    lock.withLock { guard let index = purchases.firstIndex(where: { $0.id == id }) else { return nil }; body(&purchases[index]); save(); return purchases[index] }
  }
  func remove(_ id: UInt64?) { lock.withLock { if let id { purchases.removeAll { $0.id == id } } else { purchases = [] }; save() } }
  /// The purchase is there for the app from now on.
  func appear(_ purchase: Purchase) { announce(Transaction(purchase)); for tell in outside { tell(purchase, true) }; wake(purchase) }
  func finish(_ id: UInt64) { lock.withLock { if let index = purchases.firstIndex(where: { $0.id == id }) { purchases[index].finished = true; save() } } }
  func refund(_ id: UInt64) {
    let changed = lock.withLock { () -> Purchase? in
      guard let index = purchases.firstIndex(where: { $0.id == id }) else { return nil }
      purchases[index].revoked = Date(); save()
      return purchases[index]
    }
    if let changed { announce(Transaction(changed)) }
  }
  func announce(_ transaction: Transaction) {
    for listener in lock.withLock({ Array(listeners.values) }) { listener.yield(seen(transaction)) }
    announce(changed: transaction.productID)
  }
  /// What the customer has is different. Unlike `listen`, this also tells of the app's own purchases and of plans for the next period.
  struct Change: Sendable { let productID: String, group: String? }
  private func announce(changed id: String) {
    let change = Change(productID: id, group: product(id)?.subscription?.subscriptionGroupID)
    for listener in lock.withLock({ Array(changeListeners.values) }) { listener.yield(change) }
  }
  func changes() -> AsyncStream<Change> {
    let id = UUID(), (stream, continuation) = AsyncStream.makeStream(of: Change.self)
    lock.withLock { changeListeners[id] = continuation }
    continuation.onTermination = { _ in _ = self.lock.withLock { self.changeListeners.removeValue(forKey: id) } }
    return stream
  }
  /// The customer changes what comes after this period.
  func plan(_ id: UInt64, renews: Bool, next: String?) {
    guard let changed = change(id, { $0.renews = renews; $0.next = next }) else { return }
    announce(changed: changed.productID)
  }
  func listen() -> AsyncStream<VerificationResult<Transaction>> {
    let id = UUID(), (stream, continuation) = AsyncStream.makeStream(of: VerificationResult<Transaction>.self)
    lock.withLock { listeners[id] = continuation }
    continuation.onTermination = { _ in _ = self.lock.withLock { self.listeners.removeValue(forKey: id) } }
    return stream
  }
}
