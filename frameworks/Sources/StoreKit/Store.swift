@_exported import Foundation

/// The products of a .storekit file, as Xcode writes it, and what this app has bought.
final class Store: @unchecked Sendable {
  static let shared = Store()
  struct Purchase: Codable {
    var id: UInt64, originalID: UInt64, productID: String, date: Date, originalDate: Date, expires: Date?, revoked: Date?, quantity: Int, token: UUID?, finished = false
  }
  private let lock = NSLock()
  private var purchases: [Purchase] = []
  private var listeners: [UUID: AsyncStream<VerificationResult<Transaction>>.Continuation] = [:]
  private(set) var products: [Product] = []
  let currency: Locale
  private let file: URL

  private init() {
    let folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/StoreKit")
    file = folder.appendingPathComponent("simulator-purchases.json")
    let environment = ProcessInfo.processInfo.environment
    let configuration = environment["SIMULATOR_STOREKIT_CONFIG"].map { URL(fileURLWithPath: $0) } ?? Bundle.main.urls(forResourcesWithExtension: "storekit", subdirectory: nil)?.first.map { $0 as URL }
    let root = configuration.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any] ?? [:]
    let settings = root["settings"] as? [String: Any]
    currency = Locale(identifier: settings?["_locale"] as? String ?? "en_US")
    purchases = (try? JSONDecoder().decode([Purchase].self, from: Data(contentsOf: file))) ?? []
    let single = ((root["products"] as? [[String: Any]] ?? []) + (root["nonRenewingSubscriptions"] as? [[String: Any]] ?? [])).compactMap { product($0, nil) }
    let groups = (root["subscriptionGroups"] as? [[String: Any]] ?? []).flatMap { group in (group["subscriptions"] as? [[String: Any]] ?? []).compactMap { product($0, group) } }
    products = single + groups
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
  func all() -> [Purchase] { lock.withLock { purchases } }
  private func save() {
    try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? JSONEncoder().encode(purchases).write(to: file, options: .atomic)
  }
  func buy(_ product: Product, quantity: Int, token: UUID?) -> Transaction {
    let purchase = lock.withLock { () -> Purchase in
      // What does not run out is bought once; buying it again gives the first purchase.
      if product.type == .nonConsumable, let old = purchases.first(where: { $0.productID == product.id && $0.revoked == nil }) { return old }
      let now = Date(), id = (purchases.map(\.id).max() ?? 0) + 1
      let first = product.subscription.flatMap { info in purchases.first { self.product($0.productID)?.subscription?.subscriptionGroupID == info.subscriptionGroupID } }
      let expires = product.subscription.flatMap { info -> Date? in
        let free = info.introductoryOffer.map { $0.paymentMode == .freeTrial && first == nil } ?? false
        let period = free ? info.introductoryOffer!.period : info.subscriptionPeriod
        return Calendar.current.date(byAdding: period.components, to: now)
      }
      let new = Purchase(id: id, originalID: first?.originalID ?? id, productID: product.id, date: now, originalDate: first?.originalDate ?? now, expires: expires, revoked: nil, quantity: quantity, token: token)
      purchases.append(new); save()
      return new
    }
    return Transaction(purchase)
  }
  func finish(_ id: UInt64) { lock.withLock { if let index = purchases.firstIndex(where: { $0.id == id }) { purchases[index].finished = true; save() } } }
  func refund(_ id: UInt64) {
    let changed = lock.withLock { () -> Purchase? in
      guard let index = purchases.firstIndex(where: { $0.id == id }) else { return nil }
      purchases[index].revoked = Date(); save()
      return purchases[index]
    }
    if let changed { announce(Transaction(changed)) }
  }
  func announce(_ transaction: Transaction) { for listener in lock.withLock({ Array(listeners.values) }) { listener.yield(.verified(transaction)) } }
  func listen() -> AsyncStream<VerificationResult<Transaction>> {
    let id = UUID(), (stream, continuation) = AsyncStream.makeStream(of: VerificationResult<Transaction>.self)
    lock.withLock { listeners[id] = continuation }
    continuation.onTermination = { _ in _ = self.lock.withLock { self.listeners.removeValue(forKey: id) } }
    return stream
  }
}
