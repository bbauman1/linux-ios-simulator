import Foundation

public enum StoreKitError: Error, Sendable { case unknown, userCancelled, networkError(URLError), systemError(any Error), notAvailableInStorefront, notEntitled, unsupported }

public enum VerificationResult<SignedType: Sendable>: Sendable {
  public enum VerificationError: Error, Sendable { case revokedCertificate, invalidCertificateChain, invalidDeviceVerification, invalidEncoding, invalidSignature, missingRequiredProperties }
  case unverified(SignedType, VerificationError), verified(SignedType)
  public var unsafePayloadValue: SignedType { switch self { case .unverified(let value, _), .verified(let value): value } }
  public var payloadValue: SignedType { get throws { switch self { case .verified(let value): return value; case .unverified(_, let error): throw error } } }
}
extension VerificationResult: Equatable where SignedType: Equatable {}
extension VerificationResult: Hashable where SignedType: Hashable {}

public struct Product: Identifiable, Hashable, Sendable {
  public struct ProductType: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let consumable = Self(rawValue: "Consumable"), nonConsumable = Self(rawValue: "Non-Consumable"), nonRenewable = Self(rawValue: "Non-Renewing Subscription"), autoRenewable = Self(rawValue: "Auto-Renewable Subscription")
  }
  public struct SubscriptionPeriod: Hashable, Sendable {
    public enum Unit: Hashable, Sendable { case day, week, month, year }
    public let unit: Unit, value: Int
    public static let weekly = Self(unit: .week, value: 1), monthly = Self(unit: .month, value: 1), yearly = Self(unit: .year, value: 1)
    init(unit: Unit, value: Int) { self.unit = unit; self.value = value }
    /// From a period such as P1M.
    init?(iso: String) {
      guard iso.first == "P", let last = iso.last, let value = Int(iso.dropFirst().dropLast()), let unit: Unit = ["D": .day, "W": .week, "M": .month, "Y": .year][last] else { return nil }
      self.init(unit: unit, value: value)
    }
    var components: DateComponents { switch unit { case .day: .init(day: value); case .week: .init(day: 7 * value); case .month: .init(month: value); case .year: .init(year: value) } }
  }
  public struct SubscriptionOffer: Hashable, Sendable {
    public struct OfferType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let introductory = Self(rawValue: "Introductory"), promotional = Self(rawValue: "AdHoc"), winBack = Self(rawValue: "WinBack") }
    public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let freeTrial = Self(rawValue: "FreeTrial"), payAsYouGo = Self(rawValue: "PayAsYouGo"), payUpFront = Self(rawValue: "PayUpFront") }
    public let id: String?, type: OfferType, price: Decimal, period: SubscriptionPeriod, periodCount: Int, paymentMode: PaymentMode
    let locale: Locale
    public var displayPrice: String { price.formatted(.currency(code: locale.currency?.identifier ?? "USD").locale(locale)) }
  }
  public struct SubscriptionInfo: Hashable, Sendable {
    public let introductoryOffer: SubscriptionOffer?, promotionalOffers: [SubscriptionOffer], subscriptionGroupID: String, groupDisplayName: String, groupLevel: Int, subscriptionPeriod: SubscriptionPeriod
    public var isEligibleForIntroOffer: Bool { get async { await Self.isEligibleForIntroOffer(for: subscriptionGroupID) } }
    public static func isEligibleForIntroOffer(for groupID: String) async -> Bool {
      !Store.shared.all().contains { Store.shared.product($0.productID)?.subscription?.subscriptionGroupID == groupID }
    }
    public struct RenewalState: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
      public static let subscribed = Self(rawValue: 1), expired = Self(rawValue: 2), inBillingRetryPeriod = Self(rawValue: 3), inGracePeriod = Self(rawValue: 4), revoked = Self(rawValue: 5) }
    public struct RenewalInfo: Hashable, Sendable { public let originalTransactionID: UInt64, currentProductID: String, willAutoRenew: Bool, autoRenewPreference: String?, renewalDate: Date? }
    public struct Status: Hashable, Sendable { public let state: RenewalState, transaction: VerificationResult<Transaction>, renewalInfo: VerificationResult<RenewalInfo> }
    public var status: [Status] { get async throws { try await Self.status(for: subscriptionGroupID) } }
    /// Subscriptions end after one period here: they do not renew by themselves.
    public static func status(for groupID: String) async throws -> [Status] {
      guard let last = Store.shared.all().last(where: { Store.shared.product($0.productID)?.subscription?.subscriptionGroupID == groupID }) else { return [] }
      let state: RenewalState = last.revoked != nil ? .revoked : (last.expires ?? .distantFuture) > Date() ? .subscribed : .expired
      return [Status(state: state, transaction: .verified(Transaction(last)), renewalInfo: .verified(.init(originalTransactionID: last.originalID, currentProductID: last.productID, willAutoRenew: false, autoRenewPreference: nil, renewalDate: nil)))]
    }
  }
  public struct PurchaseOption: Hashable, Sendable {
    enum Kind: Hashable { case token(UUID), quantity(Int), other }
    let kind: Kind
    public static func appAccountToken(_ token: UUID) -> Self { .init(kind: .token(token)) }
    public static func quantity(_ quantity: Int) -> Self { .init(kind: .quantity(quantity)) }
    public static func simulatesAskToBuyInSandbox(_ simulate: Bool) -> Self { .init(kind: .other) }
  }
  public enum PurchaseResult: Sendable { case success(VerificationResult<Transaction>), userCancelled, pending }
  public enum PurchaseError: Error, Sendable { case invalidQuantity, productUnavailable, purchaseNotAllowed, ineligibleForOffer, invalidOfferIdentifier, invalidOfferPrice, invalidOfferSignature, missingOfferParameters }

  public let id: String, type: ProductType, displayName: String, description: String, price: Decimal, isFamilyShareable: Bool, subscription: SubscriptionInfo?
  let locale: Locale
  public var displayPrice: String { price.formatted(priceFormatStyle) }
  public var priceFormatStyle: Decimal.FormatStyle.Currency { .currency(code: locale.currency?.identifier ?? "USD").locale(locale) }
  public var subscriptionPeriodUnitFormatStyle: String { "" }

  public static func products<Identifiers: Collection>(for identifiers: Identifiers) async throws -> [Product] where Identifiers.Element == String {
    let wanted = Set(identifiers)
    return Store.shared.products.filter { wanted.contains($0.id) }
  }
  /// Succeeds at once, without a sheet. `SIM_STOREKIT_PURCHASE` can be `cancel`, `pending` or `fail` instead.
  @discardableResult
  public func purchase(options: Set<PurchaseOption> = []) async throws -> PurchaseResult {
    var quantity = 1, token: UUID?
    for option in options { switch option.kind { case .quantity(let value): quantity = value; case .token(let value): token = value; case .other: break } }
    guard (1...10).contains(quantity) else { throw PurchaseError.invalidQuantity }
    switch ProcessInfo.processInfo.environment["SIM_STOREKIT_PURCHASE"] {
    case "cancel": return .userCancelled
    case "pending": return .pending
    case "fail": throw StoreKitError.unknown
    default: return .success(.verified(Store.shared.buy(self, quantity: quantity, token: token)))
    }
  }
  public var latestTransaction: VerificationResult<Transaction>? { get async { await Transaction.latest(for: id) } }
  public var currentEntitlement: VerificationResult<Transaction>? { get async { await Transaction.currentEntitlement(for: id) } }
}

public struct Transaction: Identifiable, Hashable, Sendable {
  public enum OwnershipType: String, Sendable { case purchased = "PURCHASED", familyShared = "FAMILY_SHARED" }
  public struct RevocationReason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let other = Self(rawValue: 0), developerIssue = Self(rawValue: 1) }
  public let id: UInt64, originalID: UInt64, productID: String, subscriptionGroupID: String?, purchaseDate: Date, originalPurchaseDate: Date, expirationDate: Date?, purchasedQuantity: Int
  public let productType: Product.ProductType, appAccountToken: UUID?, revocationDate: Date?
  public var revocationReason: RevocationReason? { revocationDate == nil ? nil : .other }
  public var isUpgraded: Bool { false }
  public var ownershipType: OwnershipType { .purchased }
  public var appBundleID: String { Bundle.main.bundleIdentifier ?? "" }
  public var signedDate: Date { purchaseDate }
  public var webOrderLineItemID: String? { nil }
  public var jsonRepresentation: Data { (try? JSONSerialization.data(withJSONObject: ["transactionId": "\(id)", "originalTransactionId": "\(originalID)", "productId": productID, "quantity": purchasedQuantity, "purchaseDate": purchaseDate.timeIntervalSince1970 * 1000], options: .sortedKeys)) ?? Data() }

  /// What was paid, for all of `purchasedQuantity`. A first purchase that began with an introductory offer has that offer.
  public let price: Decimal?, currency: Locale.Currency?, offer: Offer?
  public var currencyCode: String? { currency?.identifier }
  public struct OfferType: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let introductory = Self(rawValue: 1), promotional = Self(rawValue: 2), code = Self(rawValue: 3), winBack = Self(rawValue: 4) }
  public struct Offer: Hashable, Sendable {
    public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let freeTrial = Self(rawValue: "FREE_TRIAL"), payAsYouGo = Self(rawValue: "PAY_AS_YOU_GO"), payUpFront = Self(rawValue: "PAY_UP_FRONT"), oneTime = Self(rawValue: "ONE_TIME") }
    public let id: String?, type: OfferType, paymentMode: PaymentMode?, period: Product.SubscriptionPeriod?
  }
  public var offerType: OfferType? { offer?.type }
  public var offerID: String? { offer?.id }
  public var offerPaymentModeStringRepresentation: String? { offer?.paymentMode?.rawValue }
  public var offerPeriodStringRepresentation: String? {
    offer?.period.map { period in
      let unit = switch period.unit { case .day: "D"; case .week: "W"; case .month: "M"; case .year: "Y" }
      return "P\(period.value)\(unit)"
    }
  }
  public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let purchase = Self(rawValue: "PURCHASE"), renewal = Self(rawValue: "RENEWAL") }
  public var reason: Reason { id == originalID ? .purchase : .renewal }
  public var reasonStringRepresentation: String { reason.rawValue }
  public var environment: AppStore.Environment { .xcode }
  public var environmentStringRepresentation: String { environment.rawValue }
  public var storefront: Storefront { .here }
  public var storefrontCountryCode: String { storefront.countryCode }

  init(_ purchase: Store.Purchase) {
    id = purchase.id; originalID = purchase.originalID; productID = purchase.productID; purchaseDate = purchase.date; originalPurchaseDate = purchase.originalDate; expirationDate = purchase.expires
    purchasedQuantity = purchase.quantity; appAccountToken = purchase.token; revocationDate = purchase.revoked
    let product = Store.shared.product(purchase.productID)
    productType = product?.type ?? .nonConsumable; subscriptionGroupID = product?.subscription?.subscriptionGroupID
    let introduction = purchase.id == purchase.originalID ? product?.subscription?.introductoryOffer : nil
    offer = introduction.map { offer in
      let mode: Offer.PaymentMode = switch offer.paymentMode { case .freeTrial: .freeTrial; case .payAsYouGo: .payAsYouGo; default: .payUpFront }
      return Offer(id: offer.id, type: .introductory, paymentMode: mode, period: offer.period)
    }
    price = product.map { (introduction?.price ?? $0.price) * Decimal(purchase.quantity) }; currency = product == nil ? nil : Store.shared.currency.currency
  }
  public func finish() async { Store.shared.finish(id) }

  public struct Transactions: AsyncSequence, Sendable {
    public typealias Element = VerificationResult<Transaction>
    let first: [Transaction], live: Bool
    public struct AsyncIterator: AsyncIteratorProtocol {
      var first: ArraySlice<Transaction>, live: AsyncStream<Element>.Iterator?
      public mutating func next() async -> Element? { if let next = first.popFirst() { return .verified(next) }; return await live?.next() }
    }
    public func makeAsyncIterator() -> AsyncIterator { .init(first: first[...], live: live ? Store.shared.listen().makeAsyncIterator() : nil) }
  }
  /// Newest first.
  public static var all: Transactions { .init(first: Store.shared.all().reversed().map(Transaction.init), live: false) }
  public static var unfinished: Transactions { .init(first: Store.shared.all().filter { !$0.finished }.map(Transaction.init), live: false) }
  /// What was bought in an earlier run and not finished comes first.
  public static var updates: Transactions { .init(first: launchLeftovers, live: true) }
  private static let launch = Date()
  private static var launchLeftovers: [Transaction] { Store.shared.all().filter { !$0.finished && $0.date < launch }.map(Transaction.init) }
  public static var currentEntitlements: Transactions { .init(first: entitled(), live: false) }
  private static func entitled() -> [Transaction] {
    var seen = Set<String>()
    return Store.shared.all().reversed().map(Transaction.init).filter { item in
      guard item.productType != .consumable, item.revocationDate == nil, item.productType == .nonRenewable || (item.expirationDate ?? .distantFuture) > Date() else { return false }
      return seen.insert(item.subscriptionGroupID.map { "group " + $0 } ?? item.productID).inserted
    }
  }
  public static func latest(for id: String) async -> VerificationResult<Transaction>? { Store.shared.all().last { $0.productID == id }.map { .verified(Transaction($0)) } }
  public static func currentEntitlement(for id: String) async -> VerificationResult<Transaction>? { entitled().first { $0.productID == id }.map { .verified($0) } }
  /// Takes a purchase back at once, as if the refund was granted.
  public enum RefundRequestStatus: Sendable { case success, userCancelled }
  public enum RefundRequestError: Error, Sendable { case duplicateRequest, failed }
  @MainActor public func beginRefundRequest<Scene: AnyObject>(in scene: Scene) async throws -> RefundRequestStatus { Store.shared.refund(id); return .success }
}

public enum AppStore {
  public struct Environment: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let xcode = Self(rawValue: "Xcode"), sandbox = Self(rawValue: "Sandbox"), production = Self(rawValue: "Production") }
  public static var canMakePayments: Bool { true }
  public static var deviceVerificationID: UUID? { nil }
  public static func sync() async throws {}
  /// These take a UIWindowScene. StoreKit does not depend on UIKit here, so any object will do. Nothing is shown.
  @MainActor public static func requestReview<Scene: AnyObject>(in scene: Scene) { ReviewLog.note() }
  @MainActor public static func showManageSubscriptions<Scene: AnyObject>(in scene: Scene) async throws {}
}
enum ReviewLog { static func note() { NotificationCenter.default.post(name: .init("SimulatorReviewRequested"), object: nil) } }

public struct Storefront: Identifiable, Hashable, Sendable {
  public let countryCode: String, id: String
  static let here = Storefront(countryCode: "USA", id: "143441")
  public static var current: Storefront? { get async { here } }
}
