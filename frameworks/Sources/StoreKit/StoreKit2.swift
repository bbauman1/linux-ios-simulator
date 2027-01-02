import Foundation
import FoundationAdditions

public enum StoreKitError: Error, Sendable, LocalizedError { case unknown, userCancelled, networkError(URLError), systemError(any Error), notAvailableInStorefront, notEntitled, unsupported, invalidPresentationContext }

public enum VerificationResult<SignedType: Sendable>: Sendable {
  public enum VerificationError: Error, Sendable { case revokedCertificate, invalidCertificateChain, invalidDeviceVerification, invalidEncoding, invalidSignature, missingRequiredProperties }
  case unverified(SignedType, VerificationError), verified(SignedType)
  public var unsafePayloadValue: SignedType { switch self { case .unverified(let value, _), .verified(let value): value } }
  public var payloadValue: SignedType { get throws { switch self { case .verified(let value): return value; case .unverified(_, let error): throw error } } }
}
/// Every transaction is genuine here, unless a test wants to see how the app takes one that isn't.
func seen(_ transaction: Transaction) -> VerificationResult<Transaction> {
  guard let error = Store.shared.rules.errors["verification"] else { return .verified(transaction) }
  let kind: VerificationResult<Transaction>.VerificationError = switch "\(error)" {
  case "revokedCertificate": .revokedCertificate; case "invalidCertificateChain": .invalidCertificateChain; case "invalidDeviceVerification": .invalidDeviceVerification
  case "invalidEncoding": .invalidEncoding; case "missingRequiredProperties": .missingRequiredProperties; default: .invalidSignature }
  return .unverified(transaction, kind)
}
/// What the signature would be made of, with an empty signature: nobody has signed it.
private func unsigned(_ json: Data) -> String {
  func part(_ data: Data) -> String { data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
  return part(Data(#"{"alg":"none"}"#.utf8)) + "." + part(json) + "."
}
extension VerificationResult: CustomDebugStringConvertible where SignedType: CustomDebugStringConvertible { public var debugDescription: String { unsafePayloadValue.debugDescription } }
extension VerificationResult where SignedType == Transaction { public var jwsRepresentation: String { unsigned(unsafePayloadValue.jsonRepresentation) } }
extension VerificationResult where SignedType == Product.SubscriptionInfo.RenewalInfo { public var jwsRepresentation: String { unsigned(unsafePayloadValue.jsonRepresentation) } }
extension VerificationResult where SignedType == AppTransaction { public var jwsRepresentation: String { unsigned(unsafePayloadValue.jsonRepresentation) } }
extension VerificationResult: Equatable where SignedType: Equatable {}
extension VerificationResult: Hashable where SignedType: Hashable {}

public struct Product: Identifiable, Hashable, Sendable {
  public struct ProductType: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let consumable = Self(rawValue: "Consumable"), nonConsumable = Self(rawValue: "Non-Consumable"), nonRenewable = Self(rawValue: "Non-Renewing Subscription"), autoRenewable = Self(rawValue: "Auto-Renewable Subscription")
  }
  public struct SubscriptionPeriod: Hashable, Sendable {
    public enum Unit: Hashable, Sendable, CustomDebugStringConvertible {
      case day, week, month, year
      private var plain: String { switch self { case .day: "Day"; case .week: "Week"; case .month: "Month"; case .year: "Year" } }
      /// English only
      public var localizedDescription: String { plain }
      public var debugDescription: String { plain }
      public struct FormatStyle: Foundation.FormatStyle, Sendable { public var locale: Locale; public init(locale: Locale = .autoupdatingCurrent) { self.locale = locale }; public func locale(_ locale: Locale) -> Self { Self(locale: locale) }; public func format(_ value: Unit) -> String { value.plain.lowercased() } }
      public func formatted(_ format: FormatStyle = FormatStyle()) -> String { format.format(self) }
    }
    public let unit: Unit, value: Int
    public static let weekly = Self(unit: .week, value: 1), monthly = Self(unit: .month, value: 1), yearly = Self(unit: .year, value: 1)
    public static let everyThreeDays = Self(unit: .day, value: 3), everyTwoWeeks = Self(unit: .week, value: 2), everyTwoMonths = Self(unit: .month, value: 2), everyThreeMonths = Self(unit: .month, value: 3), everySixMonths = Self(unit: .month, value: 6)
    init(unit: Unit, value: Int) { self.unit = unit; self.value = value }
    /// One period from the date on
    public func dateRange(referenceDate: Date = .now) -> Range<Date> { referenceDate..<(Calendar.current.date(byAdding: components, to: referenceDate) ?? referenceDate) }
    public func formatted<S: Foundation.FormatStyle>(_ format: S, referenceDate: Date = .now) -> S.FormatOutput where S.FormatInput == Range<Date> { format.format(dateRange(referenceDate: referenceDate)) }
    public func formatted<S: Foundation.FormatStyle>(_ format: S, referenceDate: Date = .now) -> S.FormatOutput where S.FormatInput == Swift.Duration {
      let range = dateRange(referenceDate: referenceDate); return format.format(.seconds(range.upperBound.timeIntervalSince(range.lowerBound)))
    }
    /// From a period such as P1M.
    init?(iso: String) {
      guard iso.first == "P", let last = iso.last, let value = Int(iso.dropFirst().dropLast()), let unit: Unit = ["D": .day, "W": .week, "M": .month, "Y": .year][last] else { return nil }
      self.init(unit: unit, value: value)
    }
    var components: DateComponents { switch unit { case .day: .init(day: value); case .week: .init(day: 7 * value); case .month: .init(month: value); case .year: .init(year: value) } }
  }
  public struct SubscriptionOffer: Hashable, Sendable {
    public struct OfferType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let introductory = Self(rawValue: "IntroOffer"), promotional = Self(rawValue: "AdhocOffer"), winBack = Self(rawValue: "Winback") }
    public struct PaymentMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let freeTrial = Self(rawValue: "FreeTrial"), payAsYouGo = Self(rawValue: "PayAsYouGo"), payUpFront = Self(rawValue: "PayUpFront") }
    public let id: String?, type: OfferType, price: Decimal, period: SubscriptionPeriod, periodCount: Int, paymentMode: PaymentMode
    let locale: Locale
    public var displayPrice: String { price.formatted(.currency(code: locale.currency?.identifier ?? "USD").locale(locale)) }
  }
  public struct SubscriptionInfo: Hashable, Sendable {
    public struct BillingPlanType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let monthly = Self(rawValue: "MONTHLY"), upFront = Self(rawValue: "BILLED_UPFRONT") }
    /// How a subscription is paid. Every product here is paid for the whole period at its start.
    public struct PricingTerms: Hashable, Sendable {
      public struct CommitmentInfo: Hashable, Sendable { public let period: SubscriptionPeriod, price: Decimal, displayPrice: String }
      public let billingPlanType: BillingPlanType, billingPrice: Decimal, billingDisplayPrice: String, billingPeriod: SubscriptionPeriod, commitmentInfo: CommitmentInfo, subscriptionOffers: [SubscriptionOffer]
      public subscript(offers type: SubscriptionOffer.OfferType) -> [SubscriptionOffer] { subscriptionOffers.filter { $0.type == type } }
    }
    public internal(set) var pricingTerms: [PricingTerms] = []
    public var winBackOffers: [SubscriptionOffer] { [] }
    public let introductoryOffer: SubscriptionOffer?, promotionalOffers: [SubscriptionOffer], subscriptionGroupID: String, groupDisplayName: String, groupLevel: Int, subscriptionPeriod: SubscriptionPeriod
    public var isEligibleForIntroOffer: Bool { get async { await Self.isEligibleForIntroOffer(for: subscriptionGroupID) } }
    public static func isEligibleForIntroOffer(for groupID: String) async -> Bool {
      !Store.shared.all().contains { Store.shared.product($0.productID)?.subscription?.subscriptionGroupID == groupID }
    }
    public struct RenewalState: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
      public static let subscribed = Self(rawValue: 1), expired = Self(rawValue: 2), inBillingRetryPeriod = Self(rawValue: 3), inGracePeriod = Self(rawValue: 4), revoked = Self(rawValue: 5) }
    public struct RenewalInfo: Hashable, Sendable { public let originalTransactionID: UInt64, currentProductID: String, willAutoRenew: Bool, autoRenewPreference: String?, renewalDate: Date?
      var consent: Store.Consent? = nil, retrying = false, grace: Date? = nil
      public struct ExpirationReason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
        public static let autoRenewDisabled = Self(rawValue: 1), billingError = Self(rawValue: 2), didNotConsentToPriceIncrease = Self(rawValue: 3), productUnavailable = Self(rawValue: 4), unknown = Self(rawValue: 5) }
      public enum PriceIncreaseStatus: Hashable, Sendable { case noIncreasePending, pending, agreed }
      private var next: Product? { willAutoRenew ? Store.shared.product(autoRenewPreference ?? currentProductID) : nil }
      /// What the next period costs. Nil when there is none.
      public var renewalPrice: Decimal? { next?.price }
      public var currency: Locale.Currency? { next?.locale.currency }
      public var currencyCode: String? { currency?.identifier }
      public var expirationReason: ExpirationReason? { willAutoRenew ? nil : retrying ? .billingError : consent == .declined || consent == .pending ? .didNotConsentToPriceIncrease : .autoRenewDisabled }
      public var priceIncreaseStatus: PriceIncreaseStatus { switch consent { case .pending: .pending; case .agreed: .agreed; default: .noIncreasePending } }
      public var isInBillingRetry: Bool { retrying }
      public var gracePeriodExpirationDate: Date? { grace }
      public var offerID: String? { nil }
      public var eligibleWinBackOfferIDs: [String] { [] }
      public var environment: AppStore.Environment { .xcode }
      public var signedDate: Date { Date() }
      public var recentSubscriptionStartDate: Date { Store.shared.all().first { $0.id == originalTransactionID }?.date ?? .distantPast }
      public var jsonRepresentation: Data { json(["originalTransactionId": "\(originalTransactionID)", "productId": currentProductID, "autoRenewStatus": willAutoRenew ? 1 : 0, "environment": environment.rawValue]) }
    }
    public struct Status: Hashable, Sendable {
      public let state: RenewalState, transaction: VerificationResult<Transaction>, renewalInfo: VerificationResult<RenewalInfo>
      /// Each group with its statuses, for the groups that something was bought from.
      public static var all: AsyncStream<(groupID: String, statuses: [Status])> {
        AsyncStream { out in
          let task = Task { for group in groups { out.yield((group, (try? await SubscriptionInfo.status(for: group)) ?? [])) }; out.finish() }
          out.onTermination = { _ in task.cancel() }
        }
      }
      /// Each change of a subscription: bought elsewhere, taken back, cancelled or moved to another plan.
      public static var updates: AsyncStream<Status> {
        AsyncStream { out in
          let task = Task { for await change in Store.shared.changes() { if let group = change.group, let now = try? await SubscriptionInfo.status(for: group).first { out.yield(now) } }; out.finish() }
          out.onTermination = { _ in task.cancel() }
        }
      }
    }
    public var status: [Status] { get async throws { try await Self.status(for: subscriptionGroupID) } }
    private static var groups: [String] { var seen: Set<String> = []; return Store.shared.all().compactMap { Store.shared.product($0.productID)?.subscription?.subscriptionGroupID }.filter { seen.insert($0).inserted } }
    public static func status(for groupID: String) async throws -> [Status] {
      guard let last = Store.shared.all().last(where: { Store.shared.product($0.productID)?.subscription?.subscriptionGroupID == groupID }) else { return [] }
      if let error = Store.shared.rules.errors["subscriptionStatus"] { throw error }
      let grace = last.retrying == true && Store.shared.rules.grace
      let state: RenewalState = last.revoked != nil ? .revoked : last.retrying == true ? (grace ? .inGracePeriod : .inBillingRetryPeriod) : (last.expires ?? .distantFuture) > Date() ? .subscribed : .expired
      let renews = last.renews == true && last.retrying != true && last.revoked == nil
      return [Status(state: state, transaction: seen(Transaction(last)), renewalInfo: .verified(.init(originalTransactionID: last.originalID, currentProductID: last.productID, willAutoRenew: renews,
        autoRenewPreference: renews ? last.next ?? last.productID : nil, renewalDate: renews ? last.expires : nil, consent: last.consent, retrying: last.retrying == true, grace: grace ? last.expires?.addingTimeInterval(16 * 86400) : nil)))]
    }
  }
  public struct PurchaseOption: Hashable, Sendable {
    enum Kind: Hashable { case token(UUID), quantity(Int), other }
    let kind: Kind
    public static func appAccountToken(_ token: UUID) -> Self { .init(kind: .token(token)) }
    public static func quantity(_ quantity: Int) -> Self { .init(kind: .quantity(quantity)) }
    public static func simulatesAskToBuyInSandbox(_ simulate: Bool) -> Self { .init(kind: .other) }
    // Offers are accepted without a look at their signature, and the price stays the normal one.
    public static func promotionalOffer(offerID: String, keyID: String, nonce: UUID, signature: Data, timestamp: Int) -> Self { .init(kind: .other) }
    public static func promotionalOffer(_ offerID: String, compactJWS: String) -> [Self] { [.init(kind: .other)] }
    public static func introductoryOfferEligibility(compactJWS: String) -> Self { .init(kind: .other) }
    public static func winBackOffer(_ offer: SubscriptionOffer) -> Self { .init(kind: .other) }
    public static func billingPlanType(_ type: SubscriptionInfo.BillingPlanType) -> Self { .init(kind: .other) }
    @preconcurrency public static func onStorefrontChange(shouldContinuePurchase: @escaping @Sendable (Storefront) -> Bool) -> Self { .init(kind: .other) }
    public static func custom(key: String, value: String) -> Self { .init(kind: .other) }
    public static func custom(key: String, value: Double) -> Self { .init(kind: .other) }
    public static func custom(key: String, value: Bool) -> Self { .init(kind: .other) }
    public static func custom(key: String, value: Data) -> Self { .init(kind: .other) }
  }
  public enum PurchaseResult: Sendable { case success(VerificationResult<Transaction>), userCancelled, pending }
  public enum PurchaseError: Error, Sendable { case invalidQuantity, productUnavailable, purchaseNotAllowed, ineligibleForOffer, invalidOfferIdentifier, invalidOfferPrice, invalidOfferSignature, missingOfferParameters, paymentMethodBindingConfigurationRequired }

  public let id: String, type: ProductType, displayName: String, description: String, price: Decimal, isFamilyShareable: Bool, subscription: SubscriptionInfo?
  let locale: Locale
  public var displayPrice: String { price.formatted(priceFormatStyle) }
  /// "1 week", "3 months", in the language of the store
  public var subscriptionPeriodFormatStyle: Date._ComponentsFormatStyle { .init(style: .wide, locale: locale) }
  public var subscriptionPeriodUnitFormatStyle: SubscriptionPeriod.Unit.FormatStyle { .init(locale: locale) }
  public var priceFormatStyle: Decimal.FormatStyle.Currency { .currency(code: locale.currency?.identifier ?? "USD").locale(locale) }
  public var jsonRepresentation: Data { json(["id": id, "attributes": ["name": displayName, "description": ["standard": description], "kind": type.rawValue, "isFamilyShareable": isFamilyShareable, "offers": [["price": "\(price)", "currencyCode": locale.currency?.identifier ?? "USD"]]]]) }

  public static func products<Identifiers: Collection>(for identifiers: Identifiers) async throws -> [Product] where Identifiers.Element == String {
    if let error = Store.shared.rules.errors["loadProducts"] { throw error }
    let wanted = Set(identifiers)
    return Store.shared.products(named: Set(wanted))
  }
  /// Succeeds at once, without a sheet. `SIM_STOREKIT_PURCHASE` can be `cancel`, `pending` or `fail` instead.
  /// iOS shows its sheet in this scene or above this view controller.
  @MainActor @discardableResult public func purchase<Place: AnyObject>(confirmIn place: Place, options: Set<PurchaseOption> = []) async throws -> PurchaseResult { try await purchase(options: options) }
  @discardableResult
  public func purchase(options: Set<PurchaseOption> = []) async throws -> PurchaseResult {
    var quantity = 1, token: UUID?
    for option in options { switch option.kind { case .quantity(let value): quantity = value; case .token(let value): token = value; case .other: break } }
    guard (1...10).contains(quantity) else { throw PurchaseError.invalidQuantity }
    let rules = Store.shared.rules
    if rules.active {
      if let error = rules.errors["purchase"] { throw error }
      if rules.failure != nil { throw StoreKitError.unknown }
      if rules.asks { _ = Store.shared.purchase(self, quantity: quantity, token: token, asking: true); return .pending }
      if rules.interrupts { _ = Store.shared.purchase(self, quantity: quantity, token: token, issue: true); return .userCancelled }
    }
    switch ProcessInfo.processInfo.environment["SIM_STOREKIT_PURCHASE"] {
    case "cancel": return .userCancelled
    case "pending": return .pending
    case "fail": throw StoreKitError.unknown
    default: return .success(seen(Store.shared.buy(self, quantity: quantity, token: token)))
    }
  }
  public var latestTransaction: VerificationResult<Transaction>? { get async { await Transaction.latest(for: id) } }
  public var currentEntitlement: VerificationResult<Transaction>? { get async { await Transaction.currentEntitlement(for: id) } }
}

public struct Transaction: Identifiable, Hashable, Sendable {
  public struct OwnershipType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let purchased = Self(rawValue: "PURCHASED"), familyShared = Self(rawValue: "FAMILY_SHARED"), assigned = Self(rawValue: "ASSIGNED")
    public var localizedDescription: String { self == .purchased ? "Purchased" : self == .familyShared ? "Family Shared" : "Assigned" } }
  public struct RevocationReason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let other = Self(rawValue: 0), developerIssue = Self(rawValue: 1)
    public var localizedDescription: String { self == .developerIssue ? "Developer Issue" : "Other" } }
  public let id: UInt64, originalID: UInt64, productID: String, subscriptionGroupID: String?, purchaseDate: Date, originalPurchaseDate: Date, expirationDate: Date?, purchasedQuantity: Int
  public let productType: Product.ProductType, appAccountToken: UUID?, revocationDate: Date?
  public var revocationReason: RevocationReason? { revocationDate == nil ? nil : .other }
  public var isUpgraded: Bool { false }
  public var ownershipType: OwnershipType { .purchased }
  public var appBundleID: String { Bundle.main.bundleIdentifier ?? "" }
  public var signedDate: Date { purchaseDate }
  public var billingPlanType: Product.SubscriptionInfo.BillingPlanType? { nil }
  public var deviceVerification: Data { Data() }
  public var deviceVerificationNonce: UUID { UUID() }
  public var appTransactionID: String { "0" }
  public var subscriptionStatus: Product.SubscriptionInfo.Status? { get async { guard let subscriptionGroupID else { return nil }; return try? await Product.SubscriptionInfo.status(for: subscriptionGroupID).first } }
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
    let code = purchase.code.flatMap { name in Store.shared.codes.first { $0.name == name } }
    let introduction = code != nil ? code!.offer : purchase.id == purchase.originalID ? product?.subscription?.introductoryOffer : nil
    offer = introduction.map { offer in
      let mode: Offer.PaymentMode = switch offer.paymentMode { case .freeTrial: .freeTrial; case .payAsYouGo: .payAsYouGo; default: .payUpFront }
      return Offer(id: code?.name ?? offer.id, type: code == nil ? .introductory : .code, paymentMode: mode, period: offer.period)
    }
    price = product.map { (introduction?.price ?? $0.price) * Decimal(purchase.quantity) }; currency = product == nil ? nil : Store.shared.currency.currency
  }
  public func finish() async { Store.shared.finish(id) }

  public struct Transactions: AsyncSequence, Sendable {
    public typealias Element = VerificationResult<Transaction>
    let first: [Transaction], live: Bool
    public struct AsyncIterator: AsyncIteratorProtocol {
      var first: ArraySlice<Transaction>, live: AsyncStream<Element>.Iterator?
      public mutating func next() async -> Element? { if let next = first.popFirst() { return seen(next) }; return await live?.next() }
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
  public static func currentEntitlements(for productID: String) -> Transactions { .init(first: entitled().filter { $0.productID == productID }, live: false) }
  private static func entitled() -> [Transaction] {
    var seen = Set<String>(); let grace = Store.shared.rules.grace ? Set(Store.shared.all().filter { $0.retrying == true }.map(\.id)) : []
    return Store.shared.all().reversed().map(Transaction.init).filter { item in
      guard item.productType != .consumable, item.revocationDate == nil, item.productType == .nonRenewable || (item.expirationDate ?? .distantFuture) > Date() || grace.contains(item.id) else { return false }
      return seen.insert(item.subscriptionGroupID.map { "group " + $0 } ?? item.productID).inserted
    }
  }
  public static func latest(for id: String) async -> VerificationResult<Transaction>? { Store.shared.all().last { $0.productID == id }.map { seen(Transaction($0)) } }
  public static func currentEntitlement(for id: String) async -> VerificationResult<Transaction>? { entitled().first { $0.productID == id }.map { seen($0) } }
  /// Asks, and takes the purchase back at once, as if the refund was granted.
  public enum RefundRequestStatus: Sendable { case success, userCancelled }
  public enum RefundRequestError: Error, Sendable { case duplicateRequest, failed }
  @MainActor public static func beginRefundRequest<Scene: AnyObject>(for transactionID: UInt64, in scene: Scene) async throws -> RefundRequestStatus {
    guard SimulatorAppStore.canAsk, let product = SimulatorAppStore.product(of: transactionID) else { try SimulatorAppStore.refund(transactionID); return .success }
    let wanted = await ask("refund \(transactionID)", "Request a Refund", "\(product.displayName), \(product.displayPrice)", "Cancel", "Request Refund")
    guard wanted else { return .userCancelled }
    try SimulatorAppStore.refund(transactionID); return .success
  }
  @MainActor public func beginRefundRequest<Scene: AnyObject>(in scene: Scene) async throws -> RefundRequestStatus { try await Self.beginRefundRequest(for: id, in: scene) }
}

public enum AppStore {
  public struct Environment: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let xcode = Self(rawValue: "Xcode"), sandbox = Self(rawValue: "Sandbox"), production = Self(rawValue: "Production") }
  public static var canMakePayments: Bool { true }
  public static var deviceVerificationID: UUID? { nil }
  public static func sync() async throws { if let error = Store.shared.rules.errors["appStoreSync"] { throw error } }
  /// These take a UIWindowScene. StoreKit does not depend on UIKit here, so any object will do.
  @MainActor public static func requestReview<Scene: AnyObject>(in scene: Scene) { ReviewLog.note() }
  @MainActor public static func showManageSubscriptions<Scene: AnyObject>(in scene: Scene) async throws { await manage(group: nil) }
  @MainActor public static func showManageSubscriptions<Scene: AnyObject>(in scene: Scene, subscriptionGroupID: String) async throws { await manage(group: subscriptionGroupID) }
  @MainActor private static func manage(group: String?) async {
    guard SimulatorAppStore.canAsk else { return }
    let all = SimulatorAppStore.subscriptions(group: group)
    if all.isEmpty { _ = await ask("subscriptions", "Subscriptions", "You have no subscriptions.", "OK", ""); return }
    for item in all {
      let change = await ask("subscription \(item.id)", item.product.displayName, item.summary, "Done", item.renews ? "Cancel Subscription" : "Resubscribe")
      if change { item.set(renews: !item.renews) }
    }
  }
}

public struct Storefront: Identifiable, Hashable, Sendable {
  public let countryCode: String, id: String
  static var here: Storefront { let code = Store.shared.rules.storefront; return Storefront(countryCode: code, id: numbers[code] ?? "143441") }
  private static let numbers = ["USA": "143441", "FRA": "143442", "DEU": "143443", "GBR": "143444", "AUT": "143445", "BEL": "143446", "ITA": "143450", "NLD": "143452", "ESP": "143454", "CAN": "143455", "SWE": "143456", "CHE": "143459", "AUS": "143460", "JPN": "143462", "CHN": "143465", "KOR": "143466", "IND": "143467", "MEX": "143468", "BRA": "143503"]
  public var currency: Locale.Currency? { Store.shared.currency.currency }
  public static var current: Storefront? { get async { here } }
  /// It never changes.
  public static var updates: AsyncStream<Storefront> { never() }
}

func json(_ object: [String: Any]) -> Data { (try? JSONSerialization.data(withJSONObject: object, options: .sortedKeys)) ?? Data() }
/// A stream that stays open and says nothing
func never<Element>() -> AsyncStream<Element> { AsyncStream { _ in } }

/// The app itself, as if it had been bought when its files were made.
public struct AppTransaction: Hashable, Sendable {
  public var appID: UInt64? { nil }
  public var appVersionID: UInt64? { nil }
  public var bundleID: String { Bundle.main.bundleIdentifier ?? "" }
  public var appVersion: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1" }
  public var originalAppVersion: String { appVersion }
  public let originalPurchaseDate: Date, signedDate: Date
  public var preorderDate: Date? { nil }
  public var environment: AppStore.Environment { .xcode }
  public var appTransactionID: String { "0" }
  public var deviceVerification: Data { Data() }
  public var deviceVerificationNonce: UUID { UUID() }
  public var jsonRepresentation: Data { json(["bundleId": bundleID, "applicationVersion": appVersion, "originalApplicationVersion": originalAppVersion, "receiptType": environment.rawValue, "originalPurchaseDate": originalPurchaseDate.timeIntervalSince1970 * 1000]) }
  private static let here = AppTransaction(originalPurchaseDate: (try? Bundle.main.bundleURL.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? Date(), signedDate: Date())
  public static var shared: VerificationResult<AppTransaction> { get async throws { if let error = Store.shared.rules.errors["appTransaction"] { throw error }; return .verified(here) } }
  public static func refresh() async throws -> VerificationResult<AppTransaction> { .verified(here) }
}

/// What the App Store wants to tell people. It never does.
public struct Message: Hashable, Sendable {
  public struct Reason: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let generic = Self(rawValue: 1), priceIncreaseConsent = Self(rawValue: 2), billingIssue = Self(rawValue: 4), winBackOffer = Self(rawValue: 5) }
  public let reason: Reason
  @MainActor public func display<Scene: AnyObject>(in scene: Scene) throws {}
  public static var messages: AsyncStream<Message> { never() }
}
/// A purchase that somebody began in the App Store. It never happens.
public struct PurchaseIntent: Hashable, Sendable, Identifiable {
  public let product: Product, offer: Product.SubscriptionOffer?
  public var id: Product.ID { product.id }
  public static var intents: AsyncStream<PurchaseIntent> { never() }
}
/// Links to buy outside the App Store. No app may here.
public enum ExternalPurchaseCustomLink {
  public enum NoticeType: String, Hashable, Sendable { case browser, withinApp }
  public enum NoticeResult: Hashable, Sendable { case continued, cancelled }
  public struct Token: Hashable, Sendable { public let value: String }
  public static var isEligible: Bool { get async { false } }
  public static func token(for type: String) async throws -> Token? { nil }
  public static func showNotice(type: NoticeType) async throws -> NoticeResult { throw StoreKitError.notEntitled }
}
public enum ExternalPurchase {
  public enum NoticeResult: Hashable, Sendable { case continuedWithExternalPurchaseToken(token: String), cancelled }
  public static var canPresent: Bool { get async { false } }
  public static func presentNoticeSheet() async throws -> NoticeResult { throw StoreKitError.notEntitled }
}

extension Product {
  /// For SubscriptionStoreView, which lives in a module of its own
  public static func simulatorSubscriptions(in groupID: String) -> [Product] { Store.shared.products.filter { $0.subscription?.subscriptionGroupID == groupID } }
}

extension Transaction: CustomDebugStringConvertible { public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) } }
extension Product.SubscriptionInfo.RenewalInfo: CustomDebugStringConvertible { public var debugDescription: String { String(decoding: jsonRepresentation, as: UTF8.self) } }
