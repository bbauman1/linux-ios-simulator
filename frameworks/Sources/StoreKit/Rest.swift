// Names of StoreKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("StoreKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("StoreKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ProductView: @unchecked Sendable {
  public init(_ a: Product, prefersPromotionalIcon: Bool) {  }
  public init(_ a: ProductViewStyleConfiguration) {  }
  init() {}
}
public enum ProductIconPhase: Sendable {
  case loading
  case unavailable
  case failure(any Error)
  public var error: (any Error)? { nil }
}
public struct AutomaticProductPlaceholderIcon: @unchecked Sendable {
  init() {}
}
public struct StoreView: @unchecked Sendable {
  public init(ids: some Collection<String>, prefersPromotionalIcon: Bool) {  }
  public init(products: some Collection<Product>, prefersPromotionalIcon: Bool) {  }
  init() {}
}
public struct SubscriptionStoreView: @unchecked Sendable {
  public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship) {  }
  public init(productIDs: some Collection<String>) {  }
  public init(subscriptions: some Collection<Product>) {  }
  public init<C>(groupID: String, visibleRelationships: Product.SubscriptionRelationship, content: @escaping () -> C) {  }
  public init<C>(productIDs: some Collection<String>, content: @escaping () -> C) {  }
  public init<C>(subscriptions: some Collection<Product>, content: @escaping () -> C) {  }
  init() {}
}
public struct AutomaticSubscriptionStoreMarketingContent: @unchecked Sendable {
  init() {}
}
public struct SubscriptionStoreContentView: @unchecked Sendable {
  init() {}
}
public struct SubscriptionOfferView: @unchecked Sendable {
  public init(_ a: SubscriptionOfferViewStyleConfiguration) {  }
  public init(groupID: String, visibleRelationship: Product.SubscriptionRelationship) {  }
  public init(groupID: String, visibleRelationship: Product.SubscriptionRelationship, useAppIcon: Bool) {  }
  public init(_ a: Product, prefersPromotionalIcon: Bool) {  }
  init() {}
}
public protocol ProductViewStyle {
  static var automatic: AutomaticProductViewStyle { get }
  static var compact: CompactProductViewStyle { get }
  static var large: LargeProductViewStyle { get }
  static var regular: RegularProductViewStyle { get }
  associatedtype Body
}
public struct AutomaticProductViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct CompactProductViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct RegularProductViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct LargeProductViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct ProductViewStyleConfiguration: @unchecked Sendable {
  public var product: Product? = nil
  public var state: Product.TaskState = .unavailable
  public var hasCurrentEntitlement: Bool = false
  private var _icon: ProductViewStyleConfiguration.Icon?; public var icon: ProductViewStyleConfiguration.Icon { get { _icon ?? ProductViewStyleConfiguration.Icon() } set { _icon = newValue } }
  init() {}
  public func purchase() { _idle() }
}
extension ProductViewStyleConfiguration { public struct Icon: @unchecked Sendable {
  init() {}
} }
public protocol SubscriptionStoreControlStyle {
  static var automatic: AutomaticSubscriptionStoreControlStyle { get }
  static var buttons: ButtonsSubscriptionStoreControlStyle { get }
  static var picker: PickerSubscriptionStoreControlStyle { get }
  static var prominentPicker: ProminentPickerSubscriptionStoreControlStyle { get }
  static var pagedPicker: PagedPickerSubscriptionStoreControlStyle { get }
  static var pagedProminentPicker: PagedProminentPickerSubscriptionStoreControlStyle { get }
  static var compactPicker: CompactPickerSubscriptionStoreControlStyle { get }
  associatedtype Placement
  associatedtype Body
}
public struct SubscriptionStoreControlPlacementKey: @unchecked Sendable {
  private var _which = ""
  public static var bottom: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "bottom"; return it }
  public static var leading: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "leading"; return it }
  public static var scrollView: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "scrollView"; return it }
  public static var trailing: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "trailing"; return it }
  public static var bottomBar: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "bottomBar"; return it }
  public static var buttonsInBottomBar: SubscriptionStoreControlPlacementKey { var it = SubscriptionStoreControlPlacementKey(); it._which = "buttonsInBottomBar"; return it }
  init() {}
}
public struct AutomaticSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
public struct ButtonsSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
public struct PickerSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
public struct ProminentPickerSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
public struct CompactPickerSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
extension CompactPickerSubscriptionStoreControlStyle { public struct Placement: @unchecked Sendable {
  private var _which = ""
  public static var automatic: CompactPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "automatic"; return it }
  public static var bottomBar: CompactPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "bottomBar"; return it }
  public static var buttonsInBottomBar: CompactPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "buttonsInBottomBar"; return it }
  public static var scrollView: CompactPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "scrollView"; return it }
  init() {}
} }
public struct PagedPickerSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
extension PagedPickerSubscriptionStoreControlStyle { public struct Placement: @unchecked Sendable {
  private var _which = ""
  public static var automatic: PagedPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "automatic"; return it }
  public static var bottomBar: PagedPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "bottomBar"; return it }
  public static var buttonsInBottomBar: PagedPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "buttonsInBottomBar"; return it }
  public static var scrollView: PagedPickerSubscriptionStoreControlStyle.Placement { var it = Placement(); it._which = "scrollView"; return it }
  init() {}
} }
public struct PagedProminentPickerSubscriptionStoreControlStyle: @unchecked Sendable {
  public init() {  }
}
public struct AutomaticSubscriptionStoreControlPlacement: @unchecked Sendable {
  private var _which = ""
  public static var automatic: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "automatic"; return it }
  public static var bottomBar: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "bottomBar"; return it }
  public static var buttonsInBottomBar: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "buttonsInBottomBar"; return it }
  public static var scrollView: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "scrollView"; return it }
  public static var bottom: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "bottom"; return it }
  public static var leading: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "leading"; return it }
  public static var trailing: AutomaticSubscriptionStoreControlPlacement { var it = AutomaticSubscriptionStoreControlPlacement(); it._which = "trailing"; return it }
  init() {}
}
public struct SubscriptionStoreControlStyleConfiguration: @unchecked Sendable {
  public var options: [SubscriptionStoreControlStyleConfiguration.Option] = []
  public var sections: [SubscriptionStoreControlStyleConfiguration.Section] = []
  public var groupDisplayName: String = ""
  public var autoRenewPreference: Product? = nil
  public var allOptions: [Product] = []
  init() {}
}
extension SubscriptionStoreControlStyleConfiguration { public struct Option: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var activeOffer: Product.SubscriptionOffer? = nil
  public var preferredPricingTerms: SubscriptionInfo.PricingTerms? = nil
  public var icon: SubscriptionStoreControlStyleConfiguration.Icon? = nil
  init() {}
  public func subscribe() { _idle() }
} }
extension SubscriptionStoreControlStyleConfiguration { public struct PickerOption: Identifiable, @unchecked Sendable {
  public var activeOffer: Product.SubscriptionOffer? = nil
  public var preferredPricingTerms: SubscriptionInfo.PricingTerms? = nil
  public var isSelected: Bool = false
  public var icon: SubscriptionStoreControlStyleConfiguration.Icon? = nil
  public var id: UUID = UUID()
  init() {}
} }
extension SubscriptionStoreControlStyleConfiguration { public struct Section: @unchecked Sendable {
  public var options: [SubscriptionStoreControlStyleConfiguration.Option] = []
  public var header: SubscriptionStoreControlStyleConfiguration.Section.Header? = nil
  public var footer: SubscriptionStoreControlStyleConfiguration.Section.Footer? = nil
  init() {}
} }
extension SubscriptionStoreControlStyleConfiguration.Section { public struct Header: @unchecked Sendable {
  init() {}
} }
extension SubscriptionStoreControlStyleConfiguration.Section { public struct Footer: @unchecked Sendable {
  init() {}
} }
extension SubscriptionStoreControlStyleConfiguration.Section { public struct ID: @unchecked Sendable {
  init() {}
} }
extension SubscriptionStoreControlStyleConfiguration { public struct Icon: @unchecked Sendable {
  init() {}
} }
public protocol SubscriptionStoreControlPlacement {
  static var automatic: Self { get }
}
public struct AutomaticSubscriptionOfferViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct CompactSubscriptionOfferViewStyle: @unchecked Sendable {
  public init() {  }
}
public struct SubscriptionOfferViewStyleConfiguration: @unchecked Sendable {
  public var activeOffer: Product.SubscriptionOffer? = nil
  private var _icon: SubscriptionOfferViewStyleConfiguration.Icon?; public var icon: SubscriptionOfferViewStyleConfiguration.Icon { get { _icon ?? SubscriptionOfferViewStyleConfiguration.Icon() } set { _icon = newValue } }
  public var state: Product.CollectionTaskState = .loading
  public var subscriptionGroupDisplayName: String = ""
  public var subscriptionStatus: [Product.SubscriptionInfo.Status] = []
  public var subscriptions: [Product]? = nil
  public var visibleSubscription: Product? = nil
  init() {}
  public func displayDetails() { _idle() }
  public func subscribe() { _idle() }
}
extension SubscriptionOfferViewStyleConfiguration { public struct Icon: @unchecked Sendable {
  init() {}
} }
public protocol SubscriptionOfferViewStyle {
  associatedtype Body
  static var automatic: AutomaticSubscriptionOfferViewStyle { get }
  static var compact: CompactSubscriptionOfferViewStyle { get }
}
public struct SubscriptionStoreButtonLabel: @unchecked Sendable {
  private var _which = ""
  public static var action: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "action"; return it }
  public static var automatic: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "automatic"; return it }
  public static var displayName: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "displayName"; return it }
  public static var multiline: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "multiline"; return it }
  public static var price: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "price"; return it }
  public static var singleLine: SubscriptionStoreButtonLabel { var it = SubscriptionStoreButtonLabel(); it._which = "singleLine"; return it }
  init() {}
}
public struct SubscriptionStoreButton: @unchecked Sendable {
  public init(_ a: SubscriptionStoreControlStyleConfiguration.Option) {  }
  init() {}
}
public struct SubscriptionStorePicker: @unchecked Sendable {
  init() {}
}
public struct SubscriptionStorePickerOption: @unchecked Sendable {
  public init(_ a: SubscriptionStoreControlStyleConfiguration.Option) {  }
  public init(_ a: SubscriptionStoreControlStyleConfiguration.PickerOption) {  }
  init() {}
}
public struct AutomaticSubscriptionStorePickerOptionLabel: @unchecked Sendable {
  init() {}
}
public struct SubscriptionOptionGroup: @unchecked Sendable {
  public init(_ a: some StringProtocol, isIncluded: @escaping (Product) -> Bool) {  }
  public init(isIncluded: @escaping (Product) -> Bool) {  }
  init() {}
}
public struct AutomaticSubscriptionOptionGroupLabel: @unchecked Sendable {
  init() {}
}
public struct SubscriptionOptionGroupSet: @unchecked Sendable {
  init() {}
}
public struct SubscriptionPeriodGroupSet: @unchecked Sendable {
  public init() {  }
}
public struct SubscriptionPricingModelGroupSet: @unchecked Sendable {
  public init() {  }
}
public struct SubscriptionBillingPlanTypeGroupSet: @unchecked Sendable {
  public init() {  }
}
public struct SubscriptionOptionSection: @unchecked Sendable {
  init() {}
}
public protocol StoreContent {
  var body: Self.Body { get }
  associatedtype Body
}
public struct IdentifiedStoreContent: @unchecked Sendable {
  init() {}
}
public struct StoreContentBuilder: @unchecked Sendable {
  init() {}
  public static func buildIf<Content>(_ a: Content?) -> Content? { _idle(); return nil }
}
public struct TupleStoreContent: @unchecked Sendable {
  init() {}
}
public protocol SubscriptionOptionGroupStyle {
  static var automatic: AutomaticSubscriptionOptionGroupStyle { get }
  static var links: LinksSubscriptionOptionGroupStyle { get }
  static var tabs: TabsSubscriptionOptionGroupStyle { get }
}
public struct AutomaticSubscriptionOptionGroupStyle: @unchecked Sendable {
  public init() {  }
}
public struct LinksSubscriptionOptionGroupStyle: @unchecked Sendable {
  public init() {  }
}
public struct TabsSubscriptionOptionGroupStyle: @unchecked Sendable {
  public init() {  }
}
public struct SubscriptionOptionGroupStyleOutput: @unchecked Sendable {
  init() {}
}
public struct SubscriptionStoreControlBackground: @unchecked Sendable {
  private var _which = ""
  public static var automatic: SubscriptionStoreControlBackground { var it = SubscriptionStoreControlBackground(); it._which = "automatic"; return it }
  public static var gradientMaterial: SubscriptionStoreControlBackground { var it = SubscriptionStoreControlBackground(); it._which = "gradientMaterial"; return it }
  public static var gradientMaterialOnScroll: SubscriptionStoreControlBackground { var it = SubscriptionStoreControlBackground(); it._which = "gradientMaterialOnScroll"; return it }
  init() {}
}
public struct StoreButtonKind: @unchecked Sendable {
  private var _which = ""
  public static var cancellation: StoreButtonKind { var it = StoreButtonKind(); it._which = "cancellation"; return it }
  public static var restorePurchases: StoreButtonKind { var it = StoreButtonKind(); it._which = "restorePurchases"; return it }
  public static var signIn: StoreButtonKind { var it = StoreButtonKind(); it._which = "signIn"; return it }
  public static var redeemCode: StoreButtonKind { var it = StoreButtonKind(); it._which = "redeemCode"; return it }
  public static var policies: StoreButtonKind { var it = StoreButtonKind(); it._which = "policies"; return it }
  init() {}
}
public struct SubscriptionOfferViewButtonKind: @unchecked Sendable {
  private var _which = ""
  public static var detailLink: SubscriptionOfferViewButtonKind { var it = SubscriptionOfferViewButtonKind(); it._which = "detailLink"; return it }
  init() {}
}
public struct SubscriptionStorePolicyKind: @unchecked Sendable {
  private var _which = ""
  public static var privacyPolicy: SubscriptionStorePolicyKind { var it = SubscriptionStorePolicyKind(); it._which = "privacyPolicy"; return it }
  public static var termsOfService: SubscriptionStorePolicyKind { var it = SubscriptionStorePolicyKind(); it._which = "termsOfService"; return it }
  init() {}
}
public struct MultiSeatInvitationBehavior: @unchecked Sendable {
  private var _which = ""
  public static var automatic: MultiSeatInvitationBehavior { var it = MultiSeatInvitationBehavior(); it._which = "automatic"; return it }
  public static var manual: MultiSeatInvitationBehavior { var it = MultiSeatInvitationBehavior(); it._which = "manual"; return it }
  init() {}
}
extension Product { public enum CollectionTaskState: Sendable {
  case loading
  case failure(any Error)
  public var products: [Product]? { nil }
} }
extension Product { public enum TaskState: Sendable {
  case loading
  case success(Product)
  case unavailable
  case failure(any Error)
  public var product: Product? { nil }
} }
public enum EntitlementTaskState: Sendable {
  case loading
  case failure(any Error)
}
extension Product {
  public static func products<Identifiers>(for a: Identifiers) async throws -> [Product] { throw _unavailable() }
}
extension Product.PurchaseOption {
}
extension Product.PurchaseOption { public enum SubscriptionRenewalBehavior: Sendable {
  case cancelImmediately
  case renewUntilNow
} }
extension Product.SubscriptionInfo {
  public static func multiSeatDataSharingConsentEligibility(originalTransactionID: UInt64) async throws -> Product.SubscriptionInfo.MultiSeatDataSharingConsentEligibility { throw _unavailable() }
}
extension Product.SubscriptionInfo.Status {
}
extension Product.SubscriptionInfo.Status { public struct Statuses: @unchecked Sendable {
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo.ExpirationReason {
}
extension Transaction.OfferType {
}
extension Transaction.Offer.PaymentMode {
}
extension Product.SubscriptionInfo.RenewalInfo { public struct MultiSeatInfo: @unchecked Sendable {
  public var renewalPriceTiers: [Transaction.MultiSeatInfo.PriceTier] = []
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo { public struct AdvancedCommerceInfo: @unchecked Sendable {
  public var consistencyToken: String = ""
  public var description: String = ""
  public var displayName: String = ""
  public var items: [Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item] = []
  public var requestReferenceID: String = ""
  public var taxCode: String = ""
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo { public struct Item: @unchecked Sendable {
  public var priceIncreaseInfo: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo? = nil
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item { public struct PriceIncreaseInfo: @unchecked Sendable {
  public var dependentSKUs: [String] = []
  public var price: Decimal = 0
  private var _status: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status?; public var status: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status { get { _status ?? Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status() } set { _status = newValue } }
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo { public struct Status: @unchecked Sendable {
  private var _which = ""
  public static var pending: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status { var it = Status(); it._which = "pending"; return it }
  public static var accepted: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status { var it = Status(); it._which = "accepted"; return it }
  public static var scheduled: Product.SubscriptionInfo.RenewalInfo.AdvancedCommerceInfo.Item.PriceIncreaseInfo.Status { var it = Status(); it._which = "scheduled"; return it }
  init() {}
} }
extension Product.SubscriptionInfo.RenewalInfo { public struct CommitmentInfo: @unchecked Sendable {
  public var autoRenewPreference: String = ""
  public var renewalDate: Date = Date(timeIntervalSince1970: 0)
  public var renewalPrice: Decimal = 0
  public var willAutoRenew: Bool = false
  init() {}
} }
extension Product.SubscriptionInfo.RenewalState {
}
extension Product.SubscriptionPeriod {
  public func dateRange(referenceDate: Date) -> Range<Date> { _missing("dateRange") }
}
extension Product.SubscriptionPeriod.Unit.FormatStyle {
}
extension Product.SubscriptionInfo { public struct BundledSubscription: @unchecked Sendable {
  public var id: UUID = UUID()
  public var displayName: String = ""
  public var description: String = ""
  public var price: Decimal = 0
  public var displayPrice: String = ""
  public var subscriptionGroupID: String = ""
  public var subscriptionGroupDisplayName: String = ""
  public var subscriptionGroupLevel: Int = 0
  public var isFamilyShareable: Bool = false
  init() {}
} }
extension Product.SubscriptionInfo.PricingTerms { public enum PricingModel: Sendable {
  case singlePrice(Product.SubscriptionInfo.PricingTerms.SinglePrice)
  case seatBased(Product.SubscriptionInfo.PricingTerms.SeatBasedPricing)
} }
extension Product.SubscriptionInfo.PricingTerms { public struct SinglePrice: @unchecked Sendable {
  private var _billingInfo: Product.SubscriptionInfo.BillingInfo?; public var billingInfo: Product.SubscriptionInfo.BillingInfo { get { _billingInfo ?? Product.SubscriptionInfo.BillingInfo() } set { _billingInfo = newValue } }
  private var _commitmentInfo: Product.SubscriptionInfo.CommitmentInfo?; public var commitmentInfo: Product.SubscriptionInfo.CommitmentInfo { get { _commitmentInfo ?? Product.SubscriptionInfo.CommitmentInfo() } set { _commitmentInfo = newValue } }
  init() {}
} }
extension Product.SubscriptionInfo.PricingTerms { public struct SeatBasedPricing: @unchecked Sendable {
  public var priceTiers: [Product.SubscriptionInfo.PricingTerms.SeatBasedPricing.PriceTier] = []
  init() {}
} }
extension Product.SubscriptionInfo.PricingTerms.SeatBasedPricing { public struct PriceTier: @unchecked Sendable {
  public var minimumSeats: Int = 0
  public var maximumSeats: Int? = nil
  private var _billingInfo: Product.SubscriptionInfo.BillingInfo?; public var billingInfo: Product.SubscriptionInfo.BillingInfo { get { _billingInfo ?? Product.SubscriptionInfo.BillingInfo() } set { _billingInfo = newValue } }
  init() {}
} }
extension Product.SubscriptionInfo.BillingPlanType {
}
extension Product.SubscriptionInfo { public struct BillingInfo: @unchecked Sendable {
  public var price: Decimal = 0
  public var displayPrice: String = ""
  init() {}
} }
extension Product.SubscriptionInfo { public struct CommitmentInfo: @unchecked Sendable {
  public var displayPrice: String = ""
  public var price: Decimal = 0
  init() {}
} }
extension Product.SubscriptionOffer.OfferType {
}
extension Product.SubscriptionOffer.PaymentMode {
}
extension Product.SubscriptionOffer { public struct Signature: @unchecked Sendable {
  public var keyID: String = ""
  public var nonce: UUID = UUID()
  public var signature: Data = Data()
  public var timestamp: Int = 0
  public init(keyID: String, nonce: UUID, timestamp: Int, signature: Data) { self.keyID = keyID; self.nonce = nonce; self.timestamp = timestamp; self.signature = signature }
  init() {}
} }
extension Product.SubscriptionInfo { public enum MultiSeatDataSharingConsentEligibility: Sendable {
  case eligible
  case ineligible(Product.SubscriptionInfo.MultiSeatDataSharingConsentEligibility.IneligibilityReason)
} }
extension Product.SubscriptionInfo.MultiSeatDataSharingConsentEligibility { public struct IneligibilityReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let alreadyConsented = IneligibilityReason(rawValue: "alreadyConsented")
  public static let noOwnedActiveSubscription = IneligibilityReason(rawValue: "noOwnedActiveSubscription")
  public static let notAppleManaged = IneligibilityReason(rawValue: "notAppleManaged")
} }
extension Product.ProductType {
}
extension Product { public struct PromotionInfo: @unchecked Sendable {
  public static var currentOrder: [Product.PromotionInfo] { [] }
  public var visibility: Product.PromotionInfo.Visibility = .appStoreConnectDefault
  init() {}
  public static func updateProductOrder(byID: some Collection<String>) async throws { throw _unavailable() }
  public func update() async throws { throw _unavailable() }
  public static func updateAll(_ a: some Collection<Product.PromotionInfo>) async throws { throw _unavailable() }
} }
extension Product.PromotionInfo { public enum Visibility: Sendable {
  case appStoreConnectDefault
  case hidden
  case visible
} }
extension Product { public struct SubscriptionRelationship: @unchecked Sendable {
  private var _which = ""
  public static var all: Product.SubscriptionRelationship { var it = SubscriptionRelationship(); it._which = "all"; return it }
  public static var crossgrade: Product.SubscriptionRelationship { var it = SubscriptionRelationship(); it._which = "crossgrade"; return it }
  public static var current: Product.SubscriptionRelationship { var it = SubscriptionRelationship(); it._which = "current"; return it }
  public static var downgrade: Product.SubscriptionRelationship { var it = SubscriptionRelationship(); it._which = "downgrade"; return it }
  public static var upgrade: Product.SubscriptionRelationship { var it = SubscriptionRelationship(); it._which = "upgrade"; return it }
  init() {}
} }
public typealias SubscriptionInfo = Product.SubscriptionInfo
public struct PurchaseAction: @unchecked Sendable {
  init() {}
  public func callAsFunction(_ a: Product, options: Set<Product.PurchaseOption> = []) async throws -> Product.PurchaseResult { throw _unavailable() }
}
extension Transaction {
}
extension Transaction.OwnershipType {
}
extension Transaction { public struct MultiSeatInfo: @unchecked Sendable {
  public var invitationManagement: Transaction.MultiSeatInfo.InvitationManagement? = nil
  public var priceTiers: [Transaction.MultiSeatInfo.PriceTier] = []
  public var revokedSeatQuantity: Int? = nil
  init() {}
} }
extension Transaction.MultiSeatInfo { public struct InvitationManagement: @unchecked Sendable {
  private var _which = ""
  public static var apple: Transaction.MultiSeatInfo.InvitationManagement { var it = InvitationManagement(); it._which = "apple"; return it }
  public static var developer: Transaction.MultiSeatInfo.InvitationManagement { var it = InvitationManagement(); it._which = "developer"; return it }
  init() {}
} }
extension Transaction.MultiSeatInfo { public struct PriceTier: @unchecked Sendable {
  public var price: Decimal = 0
  public var quantity: Int = 0
  init() {}
} }
extension Transaction { public struct AdditionalTransactionReason: @unchecked Sendable {
  private var _which = ""
  public static var seatAddition: Transaction.AdditionalTransactionReason { var it = AdditionalTransactionReason(); it._which = "seatAddition"; return it }
  init() {}
} }
extension Transaction.Reason {
}
extension Transaction.RevocationReason {
}
extension Transaction { public struct RevocationType: @unchecked Sendable {
  private var _which = ""
  public static var fullRefund: Transaction.RevocationType { var it = RevocationType(); it._which = "fullRefund"; return it }
  public static var proratedRefund: Transaction.RevocationType { var it = RevocationType(); it._which = "proratedRefund"; return it }
  public static var familyRevocation: Transaction.RevocationType { var it = RevocationType(); it._which = "familyRevocation"; return it }
  public static var assignmentRevocation: Transaction.RevocationType { var it = RevocationType(); it._which = "assignmentRevocation"; return it }
  init() {}
} }
extension Transaction { public struct AdvancedCommerceInfo: @unchecked Sendable {
  public var description: String? = nil
  public var displayName: String? = nil
  public var estimatedTax: Decimal = 0
  public var items: [Transaction.AdvancedCommerceInfo.Item] = []
  public var period: SubscriptionPeriod? = nil
  public var requestReferenceID: String = ""
  public var taxCode: String = ""
  public var taxExclusivePrice: Decimal = 0
  public var taxRate: Decimal = 0
  init() {}
} }
extension Transaction.AdvancedCommerceInfo { public struct Item: @unchecked Sendable {
  private var _details: Transaction.AdvancedCommerceInfo.Item.Details?; public var details: Transaction.AdvancedCommerceInfo.Item.Details { get { _details ?? Transaction.AdvancedCommerceInfo.Item.Details() } set { _details = newValue } }
  public var refunds: [Transaction.AdvancedCommerceInfo.Refund]? = nil
  public var revocationDate: Date? = nil
  init() {}
} }
extension Transaction.AdvancedCommerceInfo.Item { public struct Details: @unchecked Sendable {
  public var description: String = ""
  public var displayName: String = ""
  public var offer: Transaction.AdvancedCommerceInfo.Offer? = nil
  public var price: Decimal = 0
  public var seatPriceTiers: [Transaction.AdvancedCommerceInfo.SeatPriceTier] = []
  public var sku: String = ""
  public var partners: [Transaction.AdvancedCommerceInfo.Partner] = []
  init() {}
} }
extension Transaction.AdvancedCommerceInfo { public struct Offer: @unchecked Sendable {
  private var _period: SubscriptionPeriod?; public var period: SubscriptionPeriod { get { _period ?? _missing() } set { _period = newValue } }
  public var periodCount: Int = 0
  public var price: Decimal = 0
  private var _reason: Transaction.AdvancedCommerceInfo.Offer.Reason?; public var reason: Transaction.AdvancedCommerceInfo.Offer.Reason { get { _reason ?? Transaction.AdvancedCommerceInfo.Offer.Reason() } set { _reason = newValue } }
  init() {}
} }
extension Transaction.AdvancedCommerceInfo.Offer { public struct Reason: @unchecked Sendable {
  private var _which = ""
  public static var acquisition: Transaction.AdvancedCommerceInfo.Offer.Reason { var it = Reason(); it._which = "acquisition"; return it }
  public static var retention: Transaction.AdvancedCommerceInfo.Offer.Reason { var it = Reason(); it._which = "retention"; return it }
  public static var winBack: Transaction.AdvancedCommerceInfo.Offer.Reason { var it = Reason(); it._which = "winBack"; return it }
  init() {}
} }
extension Transaction.AdvancedCommerceInfo { public struct Refund: @unchecked Sendable {
  public var amount: Decimal = 0
  public var date: Date = Date(timeIntervalSince1970: 0)
  private var _reason: Transaction.AdvancedCommerceInfo.Refund.Reason?; public var reason: Transaction.AdvancedCommerceInfo.Refund.Reason { get { _reason ?? Transaction.AdvancedCommerceInfo.Refund.Reason() } set { _reason = newValue } }
  public var revokedSeatQuantity: Int? = nil
  private var _type: Transaction.AdvancedCommerceInfo.Refund.RefundType?; public var type: Transaction.AdvancedCommerceInfo.Refund.RefundType { get { _type ?? Transaction.AdvancedCommerceInfo.Refund.RefundType() } set { _type = newValue } }
  init() {}
} }
extension Transaction.AdvancedCommerceInfo.Refund { public struct Reason: @unchecked Sendable {
  private var _which = ""
  public static var legal: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "legal"; return it }
  public static var modifyItems: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "modifyItems"; return it }
  public static var other: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "other"; return it }
  public static var unfulfilled: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "unfulfilled"; return it }
  public static var unintended: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "unintended"; return it }
  public static var unsatisfied: Transaction.AdvancedCommerceInfo.Refund.Reason { var it = Reason(); it._which = "unsatisfied"; return it }
  init() {}
} }
extension Transaction.AdvancedCommerceInfo.Refund { public struct RefundType: @unchecked Sendable {
  private var _which = ""
  public static var custom: Transaction.AdvancedCommerceInfo.Refund.RefundType { var it = RefundType(); it._which = "custom"; return it }
  public static var full: Transaction.AdvancedCommerceInfo.Refund.RefundType { var it = RefundType(); it._which = "full"; return it }
  public static var proRated: Transaction.AdvancedCommerceInfo.Refund.RefundType { var it = RefundType(); it._which = "proRated"; return it }
  init() {}
} }
extension Transaction.AdvancedCommerceInfo { public struct SeatPriceTier: @unchecked Sendable {
  public var price: Decimal = 0
  public var maximumSeatQuantity: Int? = nil
  init() {}
} }
extension Transaction.AdvancedCommerceInfo { public struct Partner: @unchecked Sendable {
  public var id: String = ""
  public var name: String? = nil
  init() {}
} }
extension Transaction { public struct CommitmentInfo: @unchecked Sendable {
  public var billingPeriodNumber: UInt64 = 0
  public var expirationDate: Date = Date(timeIntervalSince1970: 0)
  public var price: Decimal = 0
  public var totalBillingPeriods: UInt64 = 0
  init() {}
} }
public typealias SubscriptionPeriod = Product.SubscriptionPeriod
extension PurchaseIntent {
}
extension PurchaseIntent { public struct PurchaseIntents: @unchecked Sendable {
  init() {}
} }
extension AppStore.Environment {
}
extension AppStore { public struct Platform: @unchecked Sendable {
  private var _which = ""
  public static var iOS: AppStore.Platform { var it = Platform(); it._which = "iOS"; return it }
  public static var macOS: AppStore.Platform { var it = Platform(); it._which = "macOS"; return it }
  public static var tvOS: AppStore.Platform { var it = Platform(); it._which = "tvOS"; return it }
  public static var visionOS: AppStore.Platform { var it = Platform(); it._which = "visionOS"; return it }
  public static var managed: AppStore.Platform { var it = Platform(); it._which = "managed"; return it }
  init() {}
} }
public struct RequestReviewAction: @unchecked Sendable {
  init() {}
  public func callAsFunction() { _idle() }
}
public struct AppStoreMerchandisingKind: @unchecked Sendable {
  init() {}
  public static func subscriptionBundle(_ a: String) -> AppStoreMerchandisingKind { _idle(); return AppStoreMerchandisingKind() }
}
extension AppStoreMerchandisingKind { public enum PresentationResult: Sendable {
  case dismissed
  case purchaseCompleted(Product.PurchaseResult)
} }
extension AppTransaction {
  public static var all: AppTransaction.AppTransactions { AppTransaction.AppTransactions() }
}
extension AppTransaction { public struct StoreType: @unchecked Sendable {
  private var _which = ""
  public static var consumer: AppTransaction.StoreType { var it = StoreType(); it._which = "consumer"; return it }
  public static var enterprise: AppTransaction.StoreType { var it = StoreType(); it._which = "enterprise"; return it }
  public static var education: AppTransaction.StoreType { var it = StoreType(); it._which = "education"; return it }
  init() {}
} }
extension AppTransaction { public struct AppTransactions: @unchecked Sendable {
  init() {}
} }
extension Storefront {
}
extension Storefront { public struct Storefronts: @unchecked Sendable {
  init() {}
} }
public struct AdvancedCommerceProduct: @unchecked Sendable {
  public var id: UUID = UUID()
  public var supportsMultiSeatPurchase: Bool = false
  init() {}
}
extension AdvancedCommerceProduct { public struct PurchaseOption: Hashable, @unchecked Sendable {
  init() {}
  @discardableResult public static func onStorefrontChange(shouldContinuePurchase: @escaping (Storefront) -> Bool) -> AdvancedCommerceProduct.PurchaseOption { _idle(); return AdvancedCommerceProduct.PurchaseOption() }
} }
public struct InvalidRequestError: Swift.Error, @unchecked Sendable {
  public var code: Int64 = 0
  public var message: String = ""
  init() {}
}
extension SKPaymentQueue {
  public static func `default`() -> Self { _missing("`default`") }
  public func restoreCompletedTransactions(withApplicationUsername: String? = nil) { _idle() }
  public func start(_ a: [SKDownload]) { _idle() }
  public func cancel(_ a: [SKDownload]) { _idle() }
  public func pause(_ a: [SKDownload]) { _idle() }
  public func resume(_ a: [SKDownload]) { _idle() }
}
extension SKPaymentTransactionObserver {
  public func paymentQueue(_ a: SKPaymentQueue, updatedTransactions: [SKPaymentTransaction]) {  }
  public func paymentQueue(_ a: SKPaymentQueue, updatedDownloads: [SKDownload]) {  }
}
extension SKPaymentQueueDelegate {
}
extension SKRequest {
}
extension SKRequestDelegate {
}
extension SKProductsRequest {
}
extension SKProductsRequestDelegate {
  public func productsRequest(_ a: SKProductsRequest, didReceive: SKProductsResponse) {  }
}
extension SKPayment {
}
extension SKPaymentDiscount {
}
extension SKReceiptRefreshRequest {
}
open class SKDownload: NSObject, @unchecked Sendable {
  open var expectedContentLength: Int64 = 0
  open var contentIdentifier: String = ""
  open var contentVersion: String = ""
  open var contentLength: Int64 = 0
  open var state: SKDownloadState = .waiting
  open var progress: Float = 0
  open var timeRemaining: TimeInterval = 0
  open var downloadState: SKDownloadState = .waiting
  open var error: (any Error)? = nil
  open var contentURL: URL? = nil
  public static func contentURL(forProductID: String) -> URL? { _idle(); return nil }
  public static func deleteContent(forProductID: String) { _idle() }
}
public enum SKDownloadState: Int, Sendable {
  case waiting
  case active
  case paused
  case finished
  case failed
  case cancelled
}
open class SKProductStorePromotionController: NSObject, @unchecked Sendable {
  public static func `default`() -> Self { _missing("`default`") }
}
public enum SKProductStorePromotionVisibility: Int, Sendable {
  case `default`
  case hide
  case show
}
extension SKError {
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var paymentMethodBindingConfigurationRequired: SKError.Code { .paymentMethodBindingConfigurationRequired }
}
extension Message {
}
extension Message { public struct Messages: @unchecked Sendable {
  init() {}
} }
extension Message.Reason {
}
public struct DisplayMessageAction: @unchecked Sendable {
  init() {}
  public func callAsFunction(_ a: Message) throws { throw _unavailable() }
}
extension SKStoreReviewController {
}
public protocol SKStoreProductViewControllerDelegate: NSObjectProtocol {
}
extension SKStoreProductViewControllerDelegate {
}
open class SKOverlay: NSObject, @unchecked Sendable {
  private var _configuration: SKOverlay.Configuration?; open var configuration: SKOverlay.Configuration { get { if let it = _configuration { return it }; let it: SKOverlay.Configuration = SKOverlay.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open weak var delegate: (any SKOverlayDelegate)? = nil
  public convenience init(configuration: SKOverlay.Configuration) { self.init(); self.configuration = configuration }
}
extension SKOverlay { open class AppConfiguration: NSObject, @unchecked Sendable {
  open var appIdentifier: String = ""
  open var position: SKOverlay.Position = .bottom
  open var userDismissible: Bool = false
  open var campaignToken: String? = nil
  open var providerToken: String? = nil
  open var latestReleaseID: String? = nil
  open var customProductPageIdentifier: String? = nil
  open var adAttributionReengagementURL: URL? = nil
  public convenience init(appIdentifier: String, position: SKOverlay.Position) { self.init(); self.appIdentifier = appIdentifier; self.position = position }
  open func setAdditionalValue(_ a: Any?, forKey: String) { _idle() }
  open func additionalValue(forKey: String) -> Any? { _idle(); return nil }
  open func setAdImpression(_ a: SKAdImpression) { _idle() }
} }
extension SKOverlay { public enum Position: Int, Sendable {
  case bottom
  case bottomRaised
} }
extension SKOverlay { open class AppClipConfiguration: NSObject, @unchecked Sendable {
  open var position: SKOverlay.Position = .bottom
  open var campaignToken: String? = nil
  open var providerToken: String? = nil
  open var latestReleaseID: String? = nil
  open var customProductPageIdentifier: String? = nil
  public convenience init(position: SKOverlay.Position) { self.init(); self.position = position }
  open func setAdditionalValue(_ a: Any?, forKey: String) { _idle() }
  open func additionalValue(forKey: String) -> Any? { _idle(); return nil }
} }
extension SKOverlay { open class Configuration: NSObject, @unchecked Sendable {
} }
public protocol SKOverlayDelegate: NSObjectProtocol {
  func storeOverlayWillStartPresentation(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext)
  func storeOverlayDidFinishPresentation(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext)
  func storeOverlayWillStartDismissal(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext)
  func storeOverlayDidFinishDismissal(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext)
  func storeOverlayDidFailToLoad(_ a: SKOverlay, error: any Error)
}
extension SKOverlayDelegate {
  public func storeOverlayWillStartPresentation(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext) {  }
  public func storeOverlayDidFinishPresentation(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext) {  }
  public func storeOverlayWillStartDismissal(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext) {  }
  public func storeOverlayDidFinishDismissal(_ a: SKOverlay, transitionContext: SKOverlay.TransitionContext) {  }
  public func storeOverlayDidFailToLoad(_ a: SKOverlay, error: any Error) {  }
}
extension SKOverlay { open class TransitionContext: NSObject, @unchecked Sendable {
  open var startFrame: CGRect = .zero
  open var endFrame: CGRect = .zero
  open func addAnimation(_ a: @escaping () -> Void) { _idle(); return a() }
} }
public protocol StoreDownloaderExtension {
}
public struct PaymentMethodBinding: @unchecked Sendable {
  public var id: String = ""
  public init(id: String) async throws { self.id = id }
  init() {}
  public func bind() async throws { throw _unavailable() }
}
extension PaymentMethodBinding { public enum PaymentMethodBindingError: Swift.Error, Sendable {
  case failed
  case invalidPinningID
  case notEligible
} }
extension SKAdNetwork {
}
open class SKAdImpression: NSObject, @unchecked Sendable {
  open var signature: String = ""
  open var version: String = ""
  open var adNetworkIdentifier: String = ""
  open var sourceIdentifier: NSNumber = 0
  open var adCampaignIdentifier: NSNumber = 0
  open var advertisedAppStoreItemIdentifier: NSNumber = 0
  open var adImpressionIdentifier: String = ""
  open var sourceAppStoreItemIdentifier: NSNumber = 0
  open var timestamp: NSNumber = 0
  open var adType: String? = nil
  open var adDescription: String? = nil
  open var adPurchaserName: String? = nil
  public convenience init(sourceAppStoreItemIdentifier: NSNumber, advertisedAppStoreItemIdentifier: NSNumber, adNetworkIdentifier: String, adCampaignIdentifier: NSNumber, adImpressionIdentifier: String, timestamp: NSNumber, signature: String, version: String) { self.init(); self.sourceAppStoreItemIdentifier = sourceAppStoreItemIdentifier; self.advertisedAppStoreItemIdentifier = advertisedAppStoreItemIdentifier; self.adNetworkIdentifier = adNetworkIdentifier; self.adCampaignIdentifier = adCampaignIdentifier; self.adImpressionIdentifier = adImpressionIdentifier; self.timestamp = timestamp; self.signature = signature; self.version = version }
}
extension SKAdNetwork.CoarseConversionValue {
}
public struct SKANError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SKANErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var adNetworkIdMissing: SKANError.Code { .adNetworkIdMissing }
  public static var impressionMissingRequiredValue: SKANError.Code { .impressionMissingRequiredValue }
  public static var impressionNotFound: SKANError.Code { .impressionNotFound }
  public static var impressionTooShort: SKANError.Code { .impressionTooShort }
  public static var invalidAdvertisedAppId: SKANError.Code { .invalidAdvertisedAppId }
  public static var invalidCampaignId: SKANError.Code { .invalidCampaignId }
  public static var invalidConversionValue: SKANError.Code { .invalidConversionValue }
  public static var invalidSourceAppId: SKANError.Code { .invalidSourceAppId }
  public static var invalidVersion: SKANError.Code { .invalidVersion }
  public static var mismatchedSourceAppId: SKANError.Code { .mismatchedSourceAppId }
  public static var unknown: SKANError.Code { .unknown }
  public static var unsupported: SKANError.Code { .unsupported }
}
extension SKANError { public enum Code: Int, Sendable {
  case adNetworkIdMissing
  case impressionMissingRequiredValue
  case impressionNotFound
  case impressionTooShort
  case invalidAdvertisedAppId
  case invalidCampaignId
  case invalidConversionValue
  case invalidSourceAppId
  case invalidVersion
  case mismatchedSourceAppId
  case unknown
  case unsupported
} }
extension ExternalPurchaseCustomLink { public struct TokenType: @unchecked Sendable {
  private var _which = ""
  public static var withinApp: ExternalPurchaseCustomLink.TokenType { var it = TokenType(); it._which = "withinApp"; return it }
  public static var outOfApp: ExternalPurchaseCustomLink.TokenType { var it = TokenType(); it._which = "outOfApp"; return it }
  init() {}
} }
extension ExternalPurchaseCustomLink { public enum ExternalPurchaseType: Sendable {
  case outOfApp(destinationURL: URL?)
  case withinApp
} }
public enum ExternalPurchaseLink: Sendable {
  public static var eligibleURLs: [URL]? { nil }
  public static var canOpen: Bool { false }
  public static func open(url: URL) async throws { throw _unavailable() }
  public static func open() async throws { throw _unavailable() }
}
public enum ExternalLinkAccount: Sendable {
  public static var canOpen: Bool { false }
  public static func open() async throws { throw _unavailable() }
}
public protocol SKCloudServiceSetupViewControllerDelegate: NSObjectProtocol {
}
extension SKCloudServiceSetupViewControllerDelegate {
}
public struct SKCloudServiceSetupOptionsKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let action = SKCloudServiceSetupOptionsKey(rawValue: "action")
  public static let iTunesItemIdentifier = SKCloudServiceSetupOptionsKey(rawValue: "iTunesItemIdentifier")
  public static let affiliateToken = SKCloudServiceSetupOptionsKey(rawValue: "affiliateToken")
  public static let campaignToken = SKCloudServiceSetupOptionsKey(rawValue: "campaignToken")
  public static let messageIdentifier = SKCloudServiceSetupOptionsKey(rawValue: "messageIdentifier")
}
public struct SKCloudServiceSetupAction: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let subscribe = SKCloudServiceSetupAction(rawValue: "subscribe")
}
public struct SKCloudServiceSetupMessageIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let addMusic = SKCloudServiceSetupMessageIdentifier(rawValue: "addMusic")
  public static let connect = SKCloudServiceSetupMessageIdentifier(rawValue: "connect")
  public static let join = SKCloudServiceSetupMessageIdentifier(rawValue: "join")
  public static let playMusic = SKCloudServiceSetupMessageIdentifier(rawValue: "playMusic")
}
open class SKArcadeService: NSObject, @unchecked Sendable {
  public static func arcadeSubscriptionStatus(withNonce: UInt64, resultHandler: @escaping (Data?, UInt32, Data?, UInt32, (any Error)?) -> Void) { _idle(); return resultHandler(nil, 0, nil, 0, _unavailable()) }
  public static func registerArcadeAppWithRandom(fromLib: Data, randomFromLibLength: UInt32, resultHandler: @escaping (Data?, UInt32, Data?, UInt32, (any Error)?) -> Void) { _idle(); return resultHandler(nil, 0, nil, 0, _unavailable()) }
  public static func repairArcadeApp() { _idle() }
  public static func arcadeSubscriptionStatus(withNonce: UInt64) async throws -> (Data, UInt32, Data, UInt32) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(Data, UInt32, Data, UInt32), any Error>) in arcadeSubscriptionStatus(withNonce: withNonce, resultHandler: { x, y, z, w, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x!, y, z!, w)) } }) } }
  public static func registerArcadeAppWithRandom(fromLib: Data, randomFromLibLength: UInt32) async throws -> (Data, UInt32, Data, UInt32) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(Data, UInt32, Data, UInt32), any Error>) in registerArcadeAppWithRandom(fromLib: fromLib, randomFromLibLength: randomFromLibLength, resultHandler: { x, y, z, w, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x!, y, z!, w)) } }) } }
}
open class SKCloudServiceController: NSObject, @unchecked Sendable {
  public static func authorizationStatus() -> SKCloudServiceAuthorizationStatus { _idle(); return .notDetermined }
  public static func requestAuthorization(_ a: @escaping (SKCloudServiceAuthorizationStatus) -> Void) { _idle(); return a(.notDetermined) }
  open func requestUserToken(forDeveloperToken: String, completionHandler: @escaping (String?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func requestStorefrontCountryCode(completionHandler: @escaping (String?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func requestCapabilities(completionHandler: @escaping (SKCloudServiceCapability, (any Error)?) -> Void) { _idle(); return completionHandler([], _unavailable()) }
  open func requestStorefrontIdentifier(completionHandler: @escaping (String?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func requestPersonalizationToken(forClientToken: String, withCompletionHandler: @escaping (String?, (any Error)?) -> Void) { _idle(); return withCompletionHandler(nil, _unavailable()) }
  open func requestUserToken(forDeveloperToken: String) async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in requestUserToken(forDeveloperToken: forDeveloperToken, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func requestStorefrontCountryCode() async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in requestStorefrontCountryCode(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func requestCapabilities() async throws -> SKCloudServiceCapability { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SKCloudServiceCapability, any Error>) in requestCapabilities(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  open func requestStorefrontIdentifier() async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in requestStorefrontIdentifier(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func requestPersonalizationToken(forClientToken: String) async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in requestPersonalizationToken(forClientToken: forClientToken, withCompletionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public enum SKCloudServiceAuthorizationStatus: Int, Sendable {
  case notDetermined
  case denied
  case restricted
  case authorized
}
public struct SKCloudServiceCapability: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let musicCatalogPlayback = SKCloudServiceCapability(rawValue: 1 << 0)
  public static let musicCatalogSubscriptionEligible = SKCloudServiceCapability(rawValue: 1 << 1)
  public static let addToCloudMusicLibrary = SKCloudServiceCapability(rawValue: 1 << 2)
}
public struct RedeemOption: Hashable, @unchecked Sendable {
  init() {}
}
public let SKReceiptPropertyIsExpired: String = "SKReceiptPropertyIsExpired"
public let SKReceiptPropertyIsRevoked: String = "SKReceiptPropertyIsRevoked"
public let SKReceiptPropertyIsVolumePurchase: String = "SKReceiptPropertyIsVolumePurchase"
public let SKDownloadTimeRemainingUnknown: TimeInterval = 0
public func SKTerminateForInvalidReceipt() { _idle() }
public let SKStoreProductParameterAdvertisingPartnerToken: String = "SKStoreProductParameterAdvertisingPartnerToken"
public let SKStoreProductParameterProviderToken: String = "SKStoreProductParameterProviderToken"
public let SKStoreProductParameterCustomProductPageIdentifier: String = "SKStoreProductParameterCustomProductPageIdentifier"
public let SKStoreProductParameterAdNetworkSourceIdentifier: String = "SKStoreProductParameterAdNetworkSourceIdentifier"
public let SKStoreProductParameterAdNetworkVersion: String = "SKStoreProductParameterAdNetworkVersion"
public let SKStoreProductParameterAdNetworkSourceAppStoreIdentifier: String = "SKStoreProductParameterAdNetworkSourceAppStoreIdentifier"
public let SKStoreProductParameterAdNetworkIdentifier: String = "SKStoreProductParameterAdNetworkIdentifier"
public let SKStoreProductParameterAdNetworkCampaignIdentifier: String = "SKStoreProductParameterAdNetworkCampaignIdentifier"
public let SKStoreProductParameterAdNetworkTimestamp: String = "SKStoreProductParameterAdNetworkTimestamp"
public let SKStoreProductParameterAdNetworkNonce: String = "SKStoreProductParameterAdNetworkNonce"
public let SKStoreProductParameterAdNetworkAttributionSignature: String = "SKStoreProductParameterAdNetworkAttributionSignature"
public let SKANErrorDomain: String = "SKANErrorDomain"
