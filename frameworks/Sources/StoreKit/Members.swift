// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Foundation
import FoundationAdditions

extension ProductIconPhase {
}
extension SubscriptionStoreControlStyleConfiguration {
}
extension SubscriptionStoreControlStyleConfiguration.Option {
  public var subscription: Product { _missing() }
}
extension SubscriptionStoreControlStyleConfiguration.PickerOption {
  public var subscription: Product { _missing() }
}
extension SubscriptionOfferViewStyleConfiguration {
}
extension Product {
  public var subscriptionPeriodFormatStyle: Date.ComponentsFormatStyle { _missing() }
  public var currentEntitlements: Transaction.Transactions { _missing() }
  public var supportsMultiSeatPurchase: Bool { false }
}
extension Product.PurchaseOption {
}
extension Product.SubscriptionInfo {
  public var bundledSubscriptions: [Product.SubscriptionInfo.BundledSubscription] { [] }
}
extension Product.SubscriptionInfo.RenewalInfo {
  public var appAccountToken: UUID? { nil }
  public var appTransactionID: String { "" }
  public var bundleProductID: String? { nil }
  public var bundleSubscriptionGroupID: String? { nil }
  public var bundleOriginalTransactionID: String? { nil }
  public var willUnbundle: Bool { false }
  public var offer: Transaction.Offer? { nil }
  public var renewalQuantity: Int? { nil }
  public var multiSeatInfo: Product.SubscriptionInfo.RenewalInfo.MultiSeatInfo? { nil }
  public var deviceVerification: Data { Data() }
  public var deviceVerificationNonce: UUID { UUID() }
  public var advancedCommerceInfo: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo? { nil }
  public var environmentStringRepresentation: String { "" }
  public var offerType: Transaction.OfferType? { nil }
  public var offerPaymentModeStringRepresentation: String? { nil }
  public var offerPeriodStringRepresentation: String? { nil }
  public var commitmentInfo: Product.SubscriptionInfo.RenewalInfo.CommitmentInfo? { nil }
  public var renewalBillingPlanType: SubscriptionInfo.BillingPlanType? { nil }
}
extension Product.SubscriptionInfo.RenewalInfo.ExpirationReason {
  public var localizedDescription: String { "" }
}
extension Transaction.OfferType {
  public var localizedDescription: String { "" }
}
extension Product.SubscriptionInfo.RenewalInfo.PriceIncreaseStatus {
  public var localizedDescription: String { "" }
}
extension Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo {
  public var period: SubscriptionPeriod { _missing() }
}
extension Product.SubscriptionInfo.RenewalInfo.CommitmentInfo {
  public var renewalBillingPlanType: SubscriptionInfo.BillingPlanType { _missing() }
}
extension Product.SubscriptionInfo.RenewalState {
  public var localizedDescription: String { "" }
}
extension Product.SubscriptionInfo.PricingTerms {
  public var pricingModel: Product.SubscriptionInfo.PricingTerms.PricingModel { _missing() }
}
extension Product.SubscriptionInfo.CommitmentInfo {
  public var period: SubscriptionPeriod { _missing() }
}
extension Product.SubscriptionOffer.OfferType {
  public var localizedDescription: String { "" }
}
extension Product.SubscriptionOffer.PaymentMode {
  public var localizedDescription: String { "" }
}
extension Product.ProductType {
  public var localizedDescription: String { "" }
}
extension Transaction {
  public var bundleProductID: String? { nil }
  public var bundleSubscriptionGroupID: String? { nil }
  public var bundleTransactionID: String? { nil }
  public var bundleOriginalTransactionID: String? { nil }
  public var multiSeatInfo: Transaction.MultiSeatInfo? { nil }
  public var additionalTransactionReason: Transaction.AdditionalTransactionReason? { nil }
  public var revocationType: Transaction.RevocationType? { nil }
  public var advancedCommerceInfo: Transaction.AdvancedCommerceInfo? { nil }
  public var commitmentInfo: Transaction.CommitmentInfo? { nil }
  public var previousOriginalTransactionID: UInt64? { nil }
  public var revocationPercentage: Decimal? { nil }
  public var revocationTypeStringRepresentation: String? { nil }
}
extension Transaction.OwnershipType {
  public var localizedDescription: String { "" }
}
extension Transaction.RevocationReason {
}
extension VerificationResult {
  public var deviceVerification: Data { Data() }
  public var deviceVerificationNonce: UUID { UUID() }
  public var signedDate: Date { Date(timeIntervalSince1970: 0) }
  public var headerData: Data { Data() }
  public var payloadData: Data { Data() }
  public var signedData: Data { Data() }
  public var signatureData: Data { Data() }
}
extension AppStore {
  public static var ageRatingCode: Int? { nil }
}
extension AppTransaction {
  public var originalPlatform: AppStore.Platform { _missing() }
  public var storeType: AppTransaction.StoreType { _missing() }
  public var originalPlatformStringRepresentation: String { "" }
  public var storeTypeStringRepresentation: String { "" }
  public var revocationDate: Date? { nil }
}
extension AdvancedCommerceProduct {
  public var allTransactions: Transaction.Transactions { _missing() }
  public var currentEntitlements: Transaction.Transactions { _missing() }
}
extension SKProduct {
  public var contentLengths: [NSNumber] { get { _simKept(self, "contentLengths") ?? [] } set { _simKeep(self, "contentLengths", newValue) } }
  public var downloadable: Bool { get { _simKept(self, "downloadable") ?? false } set { _simKeep(self, "downloadable", newValue) } }
}
extension SKPaymentTransaction {
  public var transactionReceipt: Data? { get { _simKept(self, "transactionReceipt") ?? nil } set { _simKeep(self, "transactionReceipt", newValue) } }
}
extension SKDownload {
  public var contentLength: Int64 { get { _simKept(self, "contentLength") ?? 0 } set { _simKeep(self, "contentLength", newValue) } }
  public var downloadState: SKDownloadState { get { _simKept(self, "downloadState") ?? .waiting } set { _simKeep(self, "downloadState", newValue) } }
}
extension SKProductStorePromotionController {
  public func fetchStorePromotionOrder(completionHandler: (([SKProduct], (any Error)?) -> Void)? = nil) { completionHandler?([], _unavailable()) }
  public func update(storePromotionOrder: [SKProduct], completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func fetchStorePromotionVisibility(for a: SKProduct, completionHandler: ((SKProductStorePromotionVisibility, (any Error)?) -> Void)? = nil) { completionHandler?(.`default`, _unavailable()) }
  public func update(storePromotionVisibility: SKProductStorePromotionVisibility, for b: SKProduct, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func fetchStorePromotionOrder() async throws -> [SKProduct] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[SKProduct], any Error>) in fetchStorePromotionOrder(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  public func update(storePromotionOrder: [SKProduct]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in update(storePromotionOrder: storePromotionOrder, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public func fetchStorePromotionVisibility(for a: SKProduct) async throws -> SKProductStorePromotionVisibility { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SKProductStorePromotionVisibility, any Error>) in fetchStorePromotionVisibility(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  public func update(storePromotionVisibility: SKProductStorePromotionVisibility, for b: SKProduct) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in update(storePromotionVisibility: storePromotionVisibility, for: b, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension Message.Reason {
  public var localizedDescription: String { "" }
}
extension SKOverlay {
}
extension SKAdNetwork {
  public static func startImpression(_ a: SKAdImpression, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func endImpression(_ a: SKAdImpression, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func startImpression(_ a: SKAdImpression) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startImpression(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func endImpression(_ a: SKAdImpression) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in endImpression(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
