import Foundation

// What StoreKit calls its own values. English only
extension Product {
  public var currentEntitlements: Transaction.Transactions { Transaction.currentEntitlements(for: id) }
}
private func words(_ id: String) -> String { id.replacingOccurrences(of: "([a-z])([A-Z])", with: "$1 $2", options: .regularExpression) }
extension Product.ProductType { public var localizedDescription: String { rawValue } }
extension Product.SubscriptionOffer.OfferType { public var localizedDescription: String { switch self { case .introductory: "Introductory"; case .promotional: "Promotional"; case .winBack: "Win-Back"; default: rawValue } } }
extension Product.SubscriptionOffer.PaymentMode { public var localizedDescription: String { words(rawValue) } }
extension Product.SubscriptionInfo.RenewalState { public var localizedDescription: String { [1: "Subscribed", 2: "Expired", 3: "In Billing Retry Period", 4: "In Grace Period", 5: "Revoked"][rawValue] ?? "Unknown" } }
extension Product.SubscriptionInfo.RenewalInfo.ExpirationReason { public var localizedDescription: String { [1: "Auto-Renew Disabled", 2: "Billing Error", 3: "Did Not Consent to Price Increase", 4: "Product Unavailable"][rawValue] ?? "Unknown" } }
extension Product.SubscriptionInfo.RenewalInfo.PriceIncreaseStatus { public var localizedDescription: String { switch self { case .noIncreasePending: "No Increase Pending"; case .pending: "Pending"; case .agreed: "Agreed" } } }
extension Transaction.OfferType { public var localizedDescription: String { [1: "Introductory", 2: "Promotional", 3: "Code", 4: "Win-Back"][rawValue] ?? "Unknown" } }
