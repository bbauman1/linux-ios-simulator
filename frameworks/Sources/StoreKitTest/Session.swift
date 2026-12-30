import Foundation
@_exported import StoreKit

/// Buys from a .storekit file and lets a test decide what happens. Each session keeps its purchases in the app's folder.
open class SKTestSession: NSObject, @unchecked Sendable {
  private var quiet = true
  private let grown: Locale
  open var storefront: String = "USA" { didSet { apply() } }
  open var locale: Locale
  /// There is no sheet to confirm a purchase here in any case.
  open var disableDialogs = false
  open var failTransactionsEnabled = false { didSet { apply() } }
  open var failureError: SKError.Code = .unknown { didSet { apply() } }
  open var interruptedPurchasesEnabled = false { didSet { apply() } }
  open var askToBuyEnabled = false { didSet { apply() } }
  open var timeRate: TimeRate = .realTime { didSet { apply() } }
  open var billingGracePeriodIsEnabled = false { didSet { apply() } }
  open var shouldEnterBillingRetryOnRenewal = false { didSet { apply() } }

  /// Looks for the file in the app and in the bundles of the tests.
  public convenience init(configurationFileNamed name: String) throws {
    let name = name.hasSuffix(".storekit") ? String(name.dropLast(9)) : name
    var places = ([Bundle.main] + Bundle.allBundles + Bundle.allFrameworks).compactMap { $0.url(forResource: name, withExtension: "storekit") }
    let near = [Bundle.main.bundleURL, URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent(), URL(fileURLWithPath: FileManager.default.currentDirectoryPath)]
    for folder in near {
      places.append(folder.appendingPathComponent(name + ".storekit"))
      for inner in ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).map(folder.appendingPathComponent) where ["resources", "bundle", "xctest"].contains(inner.pathExtension) { places.append(inner.appendingPathComponent(name + ".storekit")) }
    }
    if let set = ProcessInfo.processInfo.environment["SIMULATOR_STOREKIT_CONFIG"], (set as NSString).lastPathComponent == name + ".storekit" { places.append(URL(fileURLWithPath: set)) }
    guard let url = places.first(where: { FileManager.default.fileExists(atPath: $0.path) }) else { throw SKTestError(.fileNotFound) }
    try self.init(contentsOf: url)
  }
  public init(contentsOf url: URL) throws {
    guard url.isFileURL else { throw SKTestError(.invalidURL) }
    guard FileManager.default.fileExists(atPath: url.path) else { throw SKTestError(.fileNotFound) }
    let purchases = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/StoreKit/test-session-purchases.json")
    guard _SimulatorStore.begin(url, purchases: purchases) else { throw SKTestError(.invalidURL) }
    grown = _SimulatorStore.locale; locale = grown; super.init(); quiet = false; apply()
  }
  public convenience init(contentsOfURL url: URL) throws { try self.init(contentsOf: url) }

  private func apply() {
    guard !quiet else { return }
    _SimulatorStore.rules(asks: askToBuyEnabled, interrupts: interruptedPurchasesEnabled, failure: failTransactionsEnabled ? failureError : nil, grace: billingGracePeriodIsEnabled,
      retries: shouldEnterBillingRetryOnRenewal, storefront: storefront, length: timeRate.length)
  }
  /// The settings only. The purchases stay.
  open func resetToDefaultState() {
    quiet = true; storefront = "USA"; locale = grown; disableDialogs = false; failTransactionsEnabled = false; failureError = .unknown; interruptedPurchasesEnabled = false; askToBuyEnabled = false
    timeRate = .realTime; billingGracePeriodIsEnabled = false; shouldEnterBillingRetryOnRenewal = false; quiet = false; apply()
    for name in _names { _SimulatorStore.setError(nil, for: name) }
  }

  // MARK: Transactions
  open func allTransactions() -> [SKTestTransaction] { _SimulatorStore.items.map(SKTestTransaction.init) }
  open func clearTransactions() { _SimulatorStore.remove(nil) }
  private func item(_ identifier: Int, _ fits: (_SimulatorStore.Item) -> Bool = { _ in true }) throws -> UInt64 {
    guard identifier >= 0, let it = _SimulatorStore.items.first(where: { $0.id == UInt64(identifier) }) else { throw SKTestError(.noTransactionFound) }
    guard fits(it) else { throw SKTestError(.invalidAction) }
    return it.id
  }
  open func deleteTransaction(identifier: Int) throws { _SimulatorStore.remove(try item(identifier)) }
  open func refundTransaction(identifier: Int) throws { _SimulatorStore.refund(try item(identifier) { $0.revoked == nil && !$0.asking }) }
  open func resolveIssueForTransaction(identifier: Int) throws { _SimulatorStore.resolve(try item(identifier) { $0.issue }) }
  open func approveAskToBuyTransaction(identifier: Int) throws { _SimulatorStore.answer(try item(identifier) { $0.asking }, true) }
  open func declineAskToBuyTransaction(identifier: Int) throws { _SimulatorStore.answer(try item(identifier) { $0.asking }, false) }
  open func enableAutoRenewForTransaction(identifier: Int) throws { _SimulatorStore.setRenews(try item(identifier, subscription), true) }
  open func disableAutoRenewForTransaction(identifier: Int) throws { _SimulatorStore.setRenews(try item(identifier, subscription), false) }
  private func subscription(_ it: _SimulatorStore.Item) -> Bool { _SimulatorStore.product(it.productID)?.type == .autoRenewable && (it.expires ?? .distantPast) > Date() }
  open func requestPriceIncreaseConsentForTransaction(identifier: Int) throws { _SimulatorStore.setConsent(try item(identifier, subscription), asked: true, agreed: false) }
  open func consentToPriceIncreaseForTransaction(identifier: Int) throws { _SimulatorStore.setConsent(try item(identifier) { $0.consentPending }, asked: false, agreed: true) }
  open func declinePriceIncreaseForTransaction(identifier: Int) throws { _SimulatorStore.setConsent(try item(identifier) { $0.consentPending }, asked: false, agreed: false) }

  private func current(_ product: String) throws -> _SimulatorStore.Item {
    guard let it = _SimulatorStore.product(product) else { throw SKTestError(.invalidProductIdentifier) }
    guard it.type == .autoRenewable else { throw SKTestError(.invalidProductType) }
    guard let last = _SimulatorStore.items.last(where: { $0.productID == product && !$0.asking && $0.revoked == nil }) else { throw SKTestError(.noSubscriptionFound) }
    return last
  }
  open func forceRenewalOfSubscription(productIdentifier: String) throws {
    guard try current(productIdentifier).renews else { throw SKTestError(.invalidAction) }; _SimulatorStore.renew(productIdentifier)
  }
  open func expireSubscription(productIdentifier: String) throws { _SimulatorStore.expire(try current(productIdentifier).id) }

  /// Buys outside of the app, as from the App Store's page. The app hears of it through its listeners.
  open func buyProduct(productIdentifier: String) throws {
    guard let product = _SimulatorStore.product(productIdentifier) else { throw SKTestError(.invalidProductIdentifier) }; _ = _SimulatorStore.buy(product)
  }
  @discardableResult open func buyProduct(identifier: Product.ID, options: Set<Product.PurchaseOption> = []) async throws -> Transaction {
    guard let product = _SimulatorStore.product(identifier) else { throw SKTestError(.invalidProductIdentifier) }; return _SimulatorStore.buy(product, options: options)
  }

  // MARK: Errors on request
  /// Every later call of this part of StoreKit fails like this, until nil is set.
  open func setSimulatedError<API: FailableStoreKitAPI>(_ error: API.Failure?, forAPI api: API) async throws { _SimulatorStore.setError(error?._error, for: API._name) }
  open func simulatedError<API: FailableStoreKitAPI>(forAPI api: API) async -> API.Failure? { _SimulatorStore.error(for: API._name).flatMap(API.Failure.init(_error:)) }

  public enum TimeRate: Int, Sendable {
    case realTime, oneSecondIsOneDay, thirtySecondsIsOneDay, oneMinuteIsOneDay, fiveMinutesIsOneDay, thirtyMinutesIsOneDay, oneHourIsOneDay
    case monthlyRenewalEveryThirtySeconds, monthlyRenewalEveryFiveMinutes, monthlyRenewalEveryFifteenMinutes, monthlyRenewalEveryThirtyMinutes, monthlyRenewalEveryHour
    case oneRenewalEveryTwoSeconds, oneRenewalEveryTenSeconds, oneRenewalEveryThirtySeconds, oneRenewalEveryMinute, oneRenewalEveryFiveMinutes, oneRenewalEveryFifteenMinutes

    /// How long a subscription's period takes.
    var length: (@Sendable (Product.SubscriptionPeriod) -> TimeInterval)? {
      @Sendable func days(_ period: Product.SubscriptionPeriod) -> Double { Double(period.value) * (period.unit == .day ? 1 : period.unit == .week ? 7 : period.unit == .month ? 30 : 365) }
      func day(_ seconds: Double) -> @Sendable (Product.SubscriptionPeriod) -> TimeInterval { { days($0) * seconds } }
      func always(_ seconds: Double) -> @Sendable (Product.SubscriptionPeriod) -> TimeInterval { { _ in seconds } }
      return switch self {
      case .realTime: nil
      case .oneSecondIsOneDay: day(1); case .thirtySecondsIsOneDay: day(30); case .oneMinuteIsOneDay: day(60); case .fiveMinutesIsOneDay: day(300); case .thirtyMinutesIsOneDay: day(1800); case .oneHourIsOneDay: day(3600)
      case .monthlyRenewalEveryThirtySeconds: day(1); case .monthlyRenewalEveryFiveMinutes: day(10); case .monthlyRenewalEveryFifteenMinutes: day(30); case .monthlyRenewalEveryThirtyMinutes: day(60); case .monthlyRenewalEveryHour: day(120)
      case .oneRenewalEveryTwoSeconds: always(2); case .oneRenewalEveryTenSeconds: always(10); case .oneRenewalEveryThirtySeconds: always(30); case .oneRenewalEveryMinute: always(60)
      case .oneRenewalEveryFiveMinutes: always(300); case .oneRenewalEveryFifteenMinutes: always(900)
      }
    }
  }
}

/// A purchase as it was when the session was asked.
open class SKTestTransaction: NSObject, @unchecked Sendable {
  public let identifier: Int, originalTransactionIdentifier: Int, productIdentifier: String, state: SKPaymentTransactionState, purchaseDate: Date, cancelDate: Date?, expirationDate: Date?
  public let autoRenewingEnabled: Bool, hasPurchaseIssue: Bool, isPendingPriceIncreaseConsent: Bool, pendingAskToBuyConfirmation: Bool
  init(_ it: _SimulatorStore.Item) {
    identifier = Int(it.id); originalTransactionIdentifier = Int(it.originalID); productIdentifier = it.productID; purchaseDate = it.date; cancelDate = it.revoked; expirationDate = it.expires
    autoRenewingEnabled = it.renews; hasPurchaseIssue = it.issue; isPendingPriceIncreaseConsent = it.consentPending; pendingAskToBuyConfirmation = it.asking
    state = it.asking ? .deferred : it.issue ? .failed : .purchased
  }
}

private let _names = ["appStoreSync", "appTransaction", "loadProducts", "manageSubscriptions", "offerCodeRedeem", "purchase", "refundRequest", "subscriptionStatus", "verification"]
public protocol SKTestFailure: Sendable { init?(_error: any Error); var _error: any Error { get } }
public protocol FailableStoreKitAPI: Sendable { associatedtype Failure: SKTestFailure; static var _name: String { get } }
public enum SKTestFailures: Sendable {
  public enum AppStoreSync: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum AppTransaction: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum LoadProducts: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum ManageSubscriptions: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum OfferCodeRedeem: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum Purchase: SKTestFailure {
    case generic(StoreKitError), purchase(Product.PurchaseError)
    public init?(_error: any Error) { if let it = _error as? Product.PurchaseError { self = .purchase(it); return }; guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it; case .purchase(let it): it } }
  }
  public enum RefundRequest: SKTestFailure {
    case generic(StoreKitError), refundRequest(Transaction.RefundRequestError)
    public init?(_error: any Error) { if let it = _error as? Transaction.RefundRequestError { self = .refundRequest(it); return }; guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it; case .refundRequest(let it): it } }
  }
  public enum SubscriptionStatus: SKTestFailure {
    case generic(StoreKitError)
    public init?(_error: any Error) { guard let it = _error as? StoreKitError else { return nil }; self = .generic(it) }
    public var _error: any Error { switch self { case .generic(let it): it } }
  }
  public enum Verification: SKTestFailure {
    case verification(VerificationResult<Any>.VerificationError)
    public init?(_error: any Error) { guard let it = _error as? VerificationResult<Any>.VerificationError else { return nil }; self = .verification(it) }
    public var _error: any Error { switch self { case .verification(let it): it } }
  }
}
public struct StoreKitAppStoreSyncAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.AppStoreSync; public static let _name = "appStoreSync"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitAppStoreSyncAPI { public static var appStoreSync: Self { .init() } }
public struct StoreKitAppTransactionAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.AppTransaction; public static let _name = "appTransaction"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitAppTransactionAPI { public static var appTransaction: Self { .init() } }
public struct StoreKitLoadProductsAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.LoadProducts; public static let _name = "loadProducts"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitLoadProductsAPI { public static var loadProducts: Self { .init() } }
public struct StoreKitManageSubscriptionsAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.ManageSubscriptions; public static let _name = "manageSubscriptions"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitManageSubscriptionsAPI { public static var manageSubscriptions: Self { .init() } }
public struct StoreKitOfferCodeRedeemAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.OfferCodeRedeem; public static let _name = "offerCodeRedeem"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitOfferCodeRedeemAPI { public static var offerCodeRedeem: Self { .init() } }
public struct StoreKitPurchaseAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.Purchase; public static let _name = "purchase"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitPurchaseAPI { public static var purchase: Self { .init() } }
public struct StoreKitRefundRequestAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.RefundRequest; public static let _name = "refundRequest"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitRefundRequestAPI { public static var refundRequest: Self { .init() } }
public struct StoreKitSubscriptionStatusAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.SubscriptionStatus; public static let _name = "subscriptionStatus"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitSubscriptionStatusAPI { public static var subscriptionStatus: Self { .init() } }
public struct StoreKitVerificationAPI: FailableStoreKitAPI { public typealias Failure = SKTestFailures.Verification; public static let _name = "verification"; public init() {} }
extension FailableStoreKitAPI where Self == StoreKitVerificationAPI { public static var verification: Self { .init() } }
