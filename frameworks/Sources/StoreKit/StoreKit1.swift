import Foundation
import FoundationAdditions

public let SKErrorDomain = "SKErrorDomain"
public struct SKError: CustomNSError, Error, Sendable {
  public enum Code: Int, Sendable {
    case unknown, clientInvalid, paymentCancelled, paymentInvalid, paymentNotAllowed, storeProductNotAvailable, cloudServicePermissionDenied, cloudServiceNetworkConnectionFailed, cloudServiceRevoked
    case privacyAcknowledgementRequired, unauthorizedRequestData, invalidOfferIdentifier, invalidSignature, missingOfferParams, invalidOfferPrice
    case overlayCancelled, overlayInvalidConfiguration, overlayTimeout, ineligibleForOffer, unsupportedPlatform, overlayPresentedInBackgroundScene, paymentMethodBindingConfigurationRequired
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? SKError)?.code == code }
  }
  public let code: Code
  nonisolated(unsafe) public let userInfo: [String: Any]
  public init(_ code: Code) { self.init(code, userInfo: [:]) }
  public init(_nsError e: NSError) { self.init(Code(rawValue: e.code) ?? .unknown, userInfo: e.userInfo) }
  public init(_ code: Code, userInfo: [String: Any]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { SKErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { userInfo }
  public static let unknown = Code.unknown, clientInvalid = Code.clientInvalid, paymentCancelled = Code.paymentCancelled, paymentInvalid = Code.paymentInvalid, paymentNotAllowed = Code.paymentNotAllowed, storeProductNotAvailable = Code.storeProductNotAvailable, cloudServicePermissionDenied = Code.cloudServicePermissionDenied, cloudServiceNetworkConnectionFailed = Code.cloudServiceNetworkConnectionFailed, cloudServiceRevoked = Code.cloudServiceRevoked, privacyAcknowledgementRequired = Code.privacyAcknowledgementRequired, unauthorizedRequestData = Code.unauthorizedRequestData, invalidOfferIdentifier = Code.invalidOfferIdentifier, invalidSignature = Code.invalidSignature, missingOfferParams = Code.missingOfferParams, invalidOfferPrice = Code.invalidOfferPrice, overlayCancelled = Code.overlayCancelled, overlayInvalidConfiguration = Code.overlayInvalidConfiguration, overlayTimeout = Code.overlayTimeout, ineligibleForOffer = Code.ineligibleForOffer, unsupportedPlatform = Code.unsupportedPlatform, overlayPresentedInBackgroundScene = Code.overlayPresentedInBackgroundScene
}

/// Values that an app sets by name, as unit tests and previews do to make products of their own.
final class Named: @unchecked Sendable {
  private let lock = NSLock(); private var values: [String: Any] = [:]
  func set(_ value: Any?, _ key: String) { lock.withLock { values[key] = value } }
  func get<T>(_ key: String) -> T? { lock.withLock { values[key] }.flatMap { $0 as? T } }
  /// An enumeration can also come as its number.
  func get<T: RawRepresentable>(_ key: String) -> T? where T.RawValue == UInt {
    let value: Any? = get(key); return value as? T ?? (value as? UInt ?? (value as? Int).map(UInt.init(bitPattern:)) ?? (value as? NSNumber)?.uintValue).flatMap(T.init)
  }
}
/*@objc(SKProductSubscriptionPeriod)*/ /*@objcMembers*/ open class SKProductSubscriptionPeriod: NSObject, @unchecked Sendable {
  private var units = 0, kind = SKProduct.PeriodUnit.day; private let named = Named()
  open var numberOfUnits: Int { named.get("numberOfUnits") ?? units }
  open var unit: SKProduct.PeriodUnit { named.get("unit") ?? kind }
  public override init() {}
  #if SIM_OBJC_RUNTIME
  open override func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #else
  open func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #endif
  init(_ period: Product.SubscriptionPeriod) { units = period.value; kind = switch period.unit { case .day: .day; case .week: .week; case .month: .month; case .year: .year } }
}
/*@objc(SKProductDiscount)*/ /*@objcMembers*/ open class SKProductDiscount: NSObject, @unchecked Sendable {
  /*@objc(SKProductDiscountPaymentMode)*/ public enum PaymentMode: UInt, Sendable { case payAsYouGo, payUpFront, freeTrial }
  /*@objc(SKProductDiscountType)*/ public enum `Type`: UInt, Sendable { case introductory, subscription }
  let offer: Product.SubscriptionOffer?; private let named = Named()
  public override init() { offer = nil }
  init(_ offer: Product.SubscriptionOffer) { self.offer = offer }
  #if SIM_OBJC_RUNTIME
  open override func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #else
  open func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #endif
  open var identifier: String? { named.get("identifier") ?? offer?.id }
  open var type: `Type` { named.get("type") ?? (offer.map { $0.type == .introductory } ?? true ? .introductory : .subscription) }
  open var price: NSDecimalNumber { named.get("price") ?? NSDecimalNumber(decimal: offer?.price ?? 0) }
  open var priceLocale: Locale { named.get("priceLocale") ?? offer?.locale ?? Locale(identifier: "en_US") }
  open var numberOfPeriods: Int { named.get("numberOfPeriods") ?? offer?.periodCount ?? 0 }
  open var subscriptionPeriod: SKProductSubscriptionPeriod { named.get("subscriptionPeriod") ?? offer.map { .init($0.period) } ?? .init() }
  open var paymentMode: PaymentMode {
    if let mode: PaymentMode = named.get("paymentMode") { return mode }
    return switch offer?.paymentMode { case .payUpFront: .payUpFront; case .freeTrial: .freeTrial; default: .payAsYouGo }
  }
}
/*@objc(SKProduct)*/ /*@objcMembers*/ open class SKProduct: NSObject, @unchecked Sendable {
  /*@objc(SKProductPeriodUnit)*/ public enum PeriodUnit: UInt, Sendable { case day, week, month, year }
  /// None in a product that the app makes itself.
  let product: Product?; private let named = Named()
  public override init() { product = nil }
  init(_ product: Product) { self.product = product }
  #if SIM_OBJC_RUNTIME
  open override func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #else
  open func setValue(_ value: Any?, forKey key: String) { named.set(value, key) }
  #endif
  open var productIdentifier: String { named.get("productIdentifier") ?? product?.id ?? "" }
  open var localizedTitle: String { named.get("localizedTitle") ?? product?.displayName ?? "" }
  open var localizedDescription: String { named.get("localizedDescription") ?? product?.description ?? "" }
  open var price: NSDecimalNumber { named.get("price") ?? NSDecimalNumber(decimal: product?.price ?? 0) }
  open var priceLocale: Locale { named.get("priceLocale") ?? product?.locale ?? Locale(identifier: "en_US") }
  /*@objc(isFamilyShareable)*/ open var isFamilyShareable: Bool { named.get("isFamilyShareable") ?? product?.isFamilyShareable ?? false }
  open var subscriptionGroupIdentifier: String? { named.get("subscriptionGroupIdentifier") ?? product?.subscription?.subscriptionGroupID }
  open var subscriptionPeriod: SKProductSubscriptionPeriod? { named.get("subscriptionPeriod") ?? product?.subscription.map { .init($0.subscriptionPeriod) } }
  open var introductoryPrice: SKProductDiscount? { named.get("introductoryPrice") ?? product?.subscription?.introductoryOffer.map(SKProductDiscount.init) }
  open var discounts: [SKProductDiscount] { named.get("discounts") ?? product?.subscription?.promotionalOffers.map(SKProductDiscount.init) ?? [] }
  /// Content that Apple hosted for a purchase. Apple stopped this.
  /*@objc(isDownloadable)*/ open var isDownloadable: Bool { false }
  open var downloadContentLengths: [NSNumber] { [] }
  open var downloadContentVersion: String { "" }
  open var contentVersion: String { "" }
}

#if SIM_OBJC_RUNTIME  // Stock Swift has no optional methods on Linux, so there each has a default.
@objc(SKRequestDelegate) public protocol SKRequestDelegate: NSObjectProtocol {
  @objc optional func requestDidFinish(_ request: SKRequest)
  @objc optional func request(_ request: SKRequest, didFailWithError error: any Error)
}
@objc(SKProductsRequestDelegate) public protocol SKProductsRequestDelegate: SKRequestDelegate { @objc(productsRequest:didReceiveResponse:) func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) }
@objc(SKPaymentTransactionObserver) public protocol SKPaymentTransactionObserver: NSObjectProtocol {
  func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction])
  @objc optional func paymentQueue(_ queue: SKPaymentQueue, removedTransactions transactions: [SKPaymentTransaction])
  @objc optional func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: any Error)
  @objc optional func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue)
  @objc(paymentQueue:shouldAddStorePayment:forProduct:) optional func paymentQueue(_ queue: SKPaymentQueue, shouldAddStorePayment payment: SKPayment, for product: SKProduct) -> Bool
  @objc optional func paymentQueueDidChangeStorefront(_ queue: SKPaymentQueue)
  @objc optional func paymentQueue(_ queue: SKPaymentQueue, updatedDownloads downloads: [SKDownload])
  @objc optional func paymentQueue(_ queue: SKPaymentQueue, didRevokeEntitlementsForProductIdentifiers productIdentifiers: [String])
}
@objc(SKPaymentQueueDelegate) public protocol SKPaymentQueueDelegate: NSObjectProtocol {
  @objc(paymentQueue:shouldContinueTransaction:inStorefront:) optional func paymentQueue(_ paymentQueue: SKPaymentQueue, shouldContinue transaction: SKPaymentTransaction, in newStorefront: SKStorefront) -> Bool
  @objc optional func paymentQueueShouldShowPriceConsent(_ paymentQueue: SKPaymentQueue) -> Bool
}
extension SKRequestDelegate { func _finished(_ request: SKRequest) { requestDidFinish?(request) } }
extension SKPaymentTransactionObserver {
  func _removed(_ queue: SKPaymentQueue, _ transactions: [SKPaymentTransaction]) { paymentQueue?(queue, removedTransactions: transactions) }
  func _restored(_ queue: SKPaymentQueue) { paymentQueueRestoreCompletedTransactionsFinished?(queue) }
}
#else
public protocol SKRequestDelegate: NSObjectProtocol { func requestDidFinish(_ request: SKRequest); func request(_ request: SKRequest, didFailWithError error: any Error) }
extension SKRequestDelegate { public func requestDidFinish(_ request: SKRequest) {}; public func request(_ request: SKRequest, didFailWithError error: any Error) {} }
public protocol SKProductsRequestDelegate: SKRequestDelegate { func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) }
public protocol SKPaymentTransactionObserver: NSObjectProtocol {
  func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction])
  func paymentQueue(_ queue: SKPaymentQueue, removedTransactions transactions: [SKPaymentTransaction])
  func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: any Error)
  func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue)
  func paymentQueue(_ queue: SKPaymentQueue, shouldAddStorePayment payment: SKPayment, for product: SKProduct) -> Bool
}
extension SKPaymentTransactionObserver {
  public func paymentQueue(_ queue: SKPaymentQueue, removedTransactions transactions: [SKPaymentTransaction]) {}
  public func paymentQueue(_ queue: SKPaymentQueue, restoreCompletedTransactionsFailedWithError error: any Error) {}
  public func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) {}
  public func paymentQueue(_ queue: SKPaymentQueue, shouldAddStorePayment payment: SKPayment, for product: SKProduct) -> Bool { false }
}
extension SKPaymentTransactionObserver {
  public func paymentQueueDidChangeStorefront(_ queue: SKPaymentQueue) {}
  public func paymentQueue(_ queue: SKPaymentQueue, updatedDownloads downloads: [SKDownload]) {}
  public func paymentQueue(_ queue: SKPaymentQueue, didRevokeEntitlementsForProductIdentifiers productIdentifiers: [String]) {}
}
public protocol SKPaymentQueueDelegate: NSObjectProtocol {
  func paymentQueue(_ paymentQueue: SKPaymentQueue, shouldContinue transaction: SKPaymentTransaction, in newStorefront: SKStorefront) -> Bool
  func paymentQueueShouldShowPriceConsent(_ paymentQueue: SKPaymentQueue) -> Bool
}
extension SKPaymentQueueDelegate {
  public func paymentQueue(_ paymentQueue: SKPaymentQueue, shouldContinue transaction: SKPaymentTransaction, in newStorefront: SKStorefront) -> Bool { true }
  public func paymentQueueShouldShowPriceConsent(_ paymentQueue: SKPaymentQueue) -> Bool { true }
}
extension SKRequestDelegate { func _finished(_ request: SKRequest) { requestDidFinish(request) } }
extension SKPaymentTransactionObserver {
  func _removed(_ queue: SKPaymentQueue, _ transactions: [SKPaymentTransaction]) { paymentQueue(queue, removedTransactions: transactions) }
  func _restored(_ queue: SKPaymentQueue) { paymentQueueRestoreCompletedTransactionsFinished(queue) }
}
#endif
/*@objc(SKRequest)*/ /*@objcMembers*/ open class SKRequest: NSObject, @unchecked Sendable {
  open weak var delegate: (any SKRequestDelegate)?
  var cancelled = false
  open func cancel() { cancelled = true }
  open func start() { DispatchQueue.main.async { if !self.cancelled { self.finish(); self.delegate?._finished(self) } } }
  func finish() {}
}
/*@objc(SKReceiptRefreshRequest)*/ /*@objcMembers*/ open class SKReceiptRefreshRequest: SKRequest, @unchecked Sendable { public override init() {}; public init(receiptProperties: [String: Any]? = nil) {} }
/*@objc(SKProductsResponse)*/ /*@objcMembers*/ open class SKProductsResponse: NSObject, @unchecked Sendable {
  private let found: [SKProduct], missing: [String]
  open var products: [SKProduct] { found }
  open var invalidProductIdentifiers: [String] { missing }
  public override init() { found = []; missing = [] }
  init(_ products: [SKProduct], _ invalid: [String]) { found = products; missing = invalid }
}
/*@objc(SKProductsRequest)*/ /*@objcMembers*/ open class SKProductsRequest: SKRequest, @unchecked Sendable {
  private let identifiers: Set<String>
  public init(productIdentifiers: Set<String>) { identifiers = productIdentifiers }
  /// Asks for nothing.
  public override init() { identifiers = [] }
  override func finish() {
    let found = Store.shared.products(named: Set(identifiers))
    (delegate as? any SKProductsRequestDelegate)?.productsRequest(self, didReceive: SKProductsResponse(found.map(SKProduct.init), identifiers.subtracting(found.map(\.id)).sorted()))
  }
}

/// Signed by the app's own server. Nobody checks it here.
/*@objc(SKPaymentDiscount)*/ /*@objcMembers*/ open class SKPaymentDiscount: NSObject, @unchecked Sendable {
  public let identifier: String, keyIdentifier: String, nonce: UUID, signature: String, timestamp: NSNumber
  public init(identifier: String, keyIdentifier: String, nonce: UUID, signature: String, timestamp: NSNumber) { self.identifier = identifier; self.keyIdentifier = keyIdentifier; self.nonce = nonce; self.signature = signature; self.timestamp = timestamp }
}
/*@objc(SKPayment)*/ /*@objcMembers*/ open class SKPayment: NSObject, @unchecked Sendable {
  open fileprivate(set) var productIdentifier: String, quantity = 1, applicationUsername: String?, simulatesAskToBuyInSandbox = false, paymentDiscount: SKPaymentDiscount?, requestData: Data?
  public init(product: SKProduct) { productIdentifier = product.productIdentifier }
  public override init() { productIdentifier = "" }
  fileprivate init(_ id: String, _ quantity: Int) { productIdentifier = id; self.quantity = quantity }
}
/*@objc(SKMutablePayment)*/ /*@objcMembers*/ open class SKMutablePayment: SKPayment, @unchecked Sendable {
  open override var productIdentifier: String { get { super.productIdentifier } set { super.productIdentifier = newValue } }
  open override var quantity: Int { get { super.quantity } set { super.quantity = newValue } }
  open override var applicationUsername: String? { get { super.applicationUsername } set { super.applicationUsername = newValue } }
  open override var simulatesAskToBuyInSandbox: Bool { get { super.simulatesAskToBuyInSandbox } set { super.simulatesAskToBuyInSandbox = newValue } }
  open override var paymentDiscount: SKPaymentDiscount? { get { super.paymentDiscount } set { super.paymentDiscount = newValue } }
  open override var requestData: Data? { get { super.requestData } set { super.requestData = newValue } }
}
/*@objc(SKPaymentTransactionState)*/ public enum SKPaymentTransactionState: Int, Sendable { case purchasing, purchased, failed, restored, deferred }
/*@objc(SKPaymentTransaction)*/ /*@objcMembers*/ open class SKPaymentTransaction: NSObject, @unchecked Sendable {
  private let paid: SKPayment
  open var payment: SKPayment { paid }
  open fileprivate(set) var transactionState = SKPaymentTransactionState.purchasing, error: (any Error)?, transactionIdentifier: String?, transactionDate: Date?
  /*@objc(originalTransaction)*/ open fileprivate(set) var original: SKPaymentTransaction?
  open var downloads: [SKDownload] { [] }
  public override init() { paid = SKPayment() }
  init(_ payment: SKPayment) { paid = payment }
}
/*@objc(SKDownloadState)*/ public enum SKDownloadState: Int, Sendable { case waiting, active, paused, finished, failed, cancelled }
/// Content that Apple hosted for a purchase. Apple stopped this, so there are no objects of it.
/*@objc(SKDownload)*/ /*@objcMembers*/ open class SKDownload: NSObject, @unchecked Sendable {
  public let transaction: SKPaymentTransaction
  open var state: SKDownloadState { .waiting }
  open var contentIdentifier: String { "" }
  open var contentURL: URL? { nil }
  open var contentVersion: String { "" }
  open var expectedContentLength: Int64 { 0 }
  open var progress: Float { 0 }
  open var timeRemaining: TimeInterval { -1 }
  open var error: (any Error)? { nil }
  init(_ transaction: SKPaymentTransaction) { self.transaction = transaction }
  open class func contentURL(forProductID productID: String) -> URL? { nil }
  open class func deleteContent(forProductID productID: String) {}
}
/*@objc(SKStorefront)*/ /*@objcMembers*/ open class SKStorefront: NSObject, @unchecked Sendable {
  public let countryCode: String, identifier: String
  init(_ storefront: Storefront) { countryCode = storefront.countryCode; identifier = storefront.id }
}
/// The older way to buy. Observers are called on the main queue.
/*@objc(SKPaymentQueue)*/ /*@objcMembers*/ open class SKPaymentQueue: NSObject, @unchecked Sendable {
  private static let shared = SKPaymentQueue()
  /*@objc(defaultQueue)*/ open class func `default`() -> SKPaymentQueue { shared }
  open class func canMakePayments() -> Bool { true }
  open weak var delegate: (any SKPaymentQueueDelegate)?
  open var storefront: SKStorefront? { SKStorefront(.here) }
  open func showPriceConsentIfNeeded() {}
  // Apple stopped hosting content, so a purchase never has any
  /*@objc(startDownloads:)*/ open func start(_ downloads: [SKDownload]) {}
  /*@objc(pauseDownloads:)*/ open func pause(_ downloads: [SKDownload]) {}
  /*@objc(resumeDownloads:)*/ open func resume(_ downloads: [SKDownload]) {}
  /*@objc(cancelDownloads:)*/ open func cancel(_ downloads: [SKDownload]) {}
  open func restoreCompletedTransactions(withApplicationUsername username: String?) { restoreCompletedTransactions() }
  open func presentCodeRedemptionSheet() {}
  private let lock = NSLock()
  private var observers: [any SKPaymentTransactionObserver] = [], waiting: [SKPaymentTransaction] = []
  open var transactions: [SKPaymentTransaction] { lock.withLock { waiting } }
  open var transactionObservers: [any SKPaymentTransactionObserver] { lock.withLock { observers } }
  /*@objc(addTransactionObserver:)*/ open func add(_ observer: any SKPaymentTransactionObserver) { _ = Self.listening; lock.withLock { observers.append(observer) } }
  /// Purchases of a test session that didn't start here: renewals, approvals, purchases that the test makes.
  private static let listening: Void = Store.shared.outside.append { purchase, there in
    let queue = SKPaymentQueue.default(), id = "\(purchase.id)", known = queue.lock.withLock { queue.waiting.first { $0.transactionIdentifier == id } }
    let transaction = known ?? SKPaymentTransaction(SKPayment(purchase.productID, purchase.quantity)); transaction.transactionIdentifier = id; transaction.transactionDate = purchase.date
    if purchase.id != purchase.originalID { let first = SKPaymentTransaction(transaction.payment); first.transactionState = .purchased; first.transactionIdentifier = "\(purchase.originalID)"; first.transactionDate = purchase.originalDate; transaction.original = first }
    if known == nil { queue.lock.withLock { queue.waiting.append(transaction) } }
    queue.update(transaction, there ? .purchased : .failed, error: there ? nil : SKError(.paymentCancelled))
  }
  /*@objc(removeTransactionObserver:)*/ open func remove(_ observer: any SKPaymentTransactionObserver) { lock.withLock { observers.removeAll { $0 === observer } } }
  private func tell(_ body: @escaping @Sendable (SKPaymentQueue, any SKPaymentTransactionObserver) -> Void) { DispatchQueue.main.async { for observer in self.transactionObservers { body(self, observer) } } }
  private func update(_ transaction: SKPaymentTransaction, _ state: SKPaymentTransactionState, error: (any Error)? = nil) {
    DispatchQueue.main.async {
      transaction.transactionState = state; transaction.error = error
      for observer in self.transactionObservers { observer.paymentQueue(self, updatedTransactions: [transaction]) }
    }
  }
  /*@objc(addPayment:)*/ open func add(_ payment: SKPayment) {
    let transaction = SKPaymentTransaction(payment)
    lock.withLock { waiting.append(transaction) }
    update(transaction, .purchasing)
    guard let product = Store.shared.product(payment.productIdentifier) else { return update(transaction, .failed, error: SKError(.storeProductNotAvailable)) }
    let rules = Store.shared.rules
    if rules.active {
      if let code = rules.failure { return update(transaction, .failed, error: SKError(code)) }
      if rules.asks { transaction.transactionIdentifier = "\(Store.shared.purchase(product, quantity: payment.quantity, token: nil, asking: true).id)"; return update(transaction, .deferred) }
      if rules.interrupts { _ = Store.shared.purchase(product, quantity: payment.quantity, token: nil, issue: true); return update(transaction, .failed, error: SKError(.unknown)) }
    }
    switch ProcessInfo.processInfo.environment["SIM_STOREKIT_PURCHASE"] {
    case "cancel": update(transaction, .failed, error: SKError(.paymentCancelled))
    case "pending": update(transaction, .deferred)
    case "fail": update(transaction, .failed, error: SKError(.unknown))
    default:
      let bought = Store.shared.buy(product, quantity: payment.quantity, token: nil)
      transaction.transactionIdentifier = "\(bought.id)"; transaction.transactionDate = bought.purchaseDate
      update(transaction, .purchased)
    }
  }
  open func finishTransaction(_ transaction: SKPaymentTransaction) {
    lock.withLock { waiting.removeAll { $0 === transaction } }
    if transaction.transactionState == .purchased, let id = transaction.transactionIdentifier.flatMap(UInt64.init) { Store.shared.finish(id) }
    tell { $1._removed($0, [transaction]) }
  }
  open func restoreCompletedTransactions() {
    let restored = Store.shared.all().filter { $0.revoked == nil && Store.shared.product($0.productID)?.type != .consumable }.map { purchase -> SKPaymentTransaction in
      let transaction = SKPaymentTransaction(SKPayment(purchase.productID, purchase.quantity)), original = SKPaymentTransaction(transaction.payment)
      original.transactionState = .purchased; original.transactionIdentifier = "\(purchase.originalID)"; original.transactionDate = purchase.originalDate
      transaction.transactionState = .restored; transaction.original = original; transaction.transactionIdentifier = "\(purchase.id)"; transaction.transactionDate = purchase.date
      return transaction
    }
    lock.withLock { waiting += restored }
    tell { if !restored.isEmpty { $1.paymentQueue($0, updatedTransactions: restored) }; $1._restored($0) }
  }
}

/*@objc(SKStoreReviewController)*/ /*@objcMembers*/ open class SKStoreReviewController: NSObject {
  open class func requestReview() { ReviewLog.note() }
  open class func requestReview<Scene: AnyObject>(in scene: Scene) { ReviewLog.note() }
}

/// Reports nothing: there is no ad network to report to.
/*@objc(SKAdNetwork)*/ /*@objcMembers*/ open class SKAdNetwork: NSObject {
  public struct CoarseConversionValue: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let low = Self(rawValue: "low"), medium = Self(rawValue: "medium"), high = Self(rawValue: "high") }
  open class func registerAppForAdNetworkAttribution() {}
  open class func updateConversionValue(_ value: Int) {}
  @preconcurrency open class func updatePostbackConversionValue(_ value: Int, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { completionHandler?(nil) }
  @preconcurrency open class func updatePostbackConversionValue(_ value: Int, coarseValue: CoarseConversionValue, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { completionHandler?(nil) }
  @preconcurrency open class func updatePostbackConversionValue(_ value: Int, coarseValue: CoarseConversionValue, lockWindow: Bool, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { completionHandler?(nil) }
}

/// Apple's sheets with a product page. Loading one fails, because there is no App Store.
public let SKStoreProductParameterITunesItemIdentifier = "id", SKStoreProductParameterProductIdentifier = "offerName", SKStoreProductParameterAffiliateToken = "at", SKStoreProductParameterCampaignToken = "ct"
