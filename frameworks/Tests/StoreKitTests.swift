import Foundation
import StoreKit

final class Shop: NSObject, SKProductsRequestDelegate, SKPaymentTransactionObserver, @unchecked Sendable {
  var products: [SKProduct] = [], invalid: [String] = [], states: [SKPaymentTransactionState] = [], errors: [SKError.Code] = [], restored = false
  func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) { products = response.products; invalid = response.invalidProductIdentifiers }
  func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
    for item in transactions { states.append(item.transactionState); if let error = item.error as? SKError { errors.append(error.code) }; if item.transactionState == .purchased { queue.finishTransaction(item) } }
  }
  func paymentQueueRestoreCompletedTransactionsFinished(_ queue: SKPaymentQueue) { restored = true }
}

@main struct Main {
  @MainActor static func main() async throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("s-\(getpid()).storekit")
    try Data(#"""
    {"products":[{"displayPrice":"0.99","familyShareable":false,"localizations":[{"description":"A coin","displayName":"Coin","locale":"en_US"}],"productID":"coin","type":"Consumable"},
      {"displayPrice":"4.99","familyShareable":true,"localizations":[],"productID":"pro","referenceName":"Pro","type":"NonConsumable"}],
     "settings":{"_locale":"en_US"},"subscriptionGroups":[{"id":"G","name":"Club","subscriptions":[{"adHocOffers":[],"displayPrice":"9.99","groupNumber":1,"localizations":[],
      "introductoryOffer":{"displayPrice":"0.00","numberOfPeriods":1,"paymentMode":"free","subscriptionPeriod":"P1W"},"productID":"club","recurringSubscriptionPeriod":"P1M","referenceName":"Club","type":"RecurringSubscription"}]}],"version":{"major":4,"minor":0}}
    """#.utf8).write(to: file)
    setenv("SIMULATOR_STOREKIT_CONFIG", file.path, 1); defer { try? FileManager.default.removeItem(at: file) }

    let found = try await Product.products(for: ["coin", "pro", "club", "none"]); same(found.map(\.id), ["coin", "pro", "club"], "products")
    let coin = found[0], pro = found[1], club = found[2]
    same(coin.displayPrice, "$0.99", "price"); same(coin.displayName, "Coin", "name"); same(pro.type, .nonConsumable, "type"); same(club.subscription?.subscriptionPeriod, .monthly, "period")
    same(club.subscription?.introductoryOffer?.paymentMode, .freeTrial, "offer"); let isNew = await club.subscription!.isEligibleForIntroOffer; check(isNew, "new customer")
    let updates = Task { () -> UInt64? in for await update in Transaction.updates { return update.unsafePayloadValue.id }; return nil }
    guard case .success(.verified(let bought)) = try await pro.purchase() else { fatalError("not bought") }
    same(bought.productID, "pro", "bought"); let ownsPro = await Transaction.currentEntitlement(for: "pro"); check(ownsPro != nil, "owned")
    var unfinished = 0; for await _ in Transaction.unfinished { unfinished += 1 }; same(unfinished, 1, "unfinished"); await bought.finish()
    guard case .success(let again) = try await pro.purchase() else { fatalError() }; same(again.unsafePayloadValue.id, bought.id, "bought once")
    _ = try await coin.purchase(options: [.quantity(3)]); same(await coin.latestTransaction?.unsafePayloadValue.purchasedQuantity, 3, "quantity"); let coinLeft = await coin.currentEntitlement; check(coinLeft == nil, "used up")
    _ = try await club.purchase(); let joined = await club.latestTransaction?.unsafePayloadValue
    same(joined?.offerType, .introductory, "offer"); same(joined?.offerPaymentModeStringRepresentation, "FREE_TRIAL", "offer payment"); same(joined?.price, 0, "trial price"); same(bought.price, pro.price, "price"); same(bought.currencyCode, "USD", "currency"); same(bought.storefrontCountryCode, "USA", "storefront")
    same(try await club.subscription!.status.first?.state, .subscribed, "subscribed"); let secondTrial = await club.subscription!.isEligibleForIntroOffer; check(!secondTrial, "no second trial")
    var owned: [String] = []; for await item in Transaction.currentEntitlements { owned.append(item.unsafePayloadValue.productID) }; same(owned, ["club", "pro"], "entitlements")
    try await Task.sleep(for: .milliseconds(50)); _ = try await bought.beginRefundRequest(in: NSObject()); same(await updates.value, bought.id, "a refund is an update"); let proLeft = await pro.currentEntitlement; check(proLeft == nil, "refunded")
    do { _ = try await coin.purchase(options: [.quantity(0)]); check(false, "quantity 0") } catch { check(error is Product.PurchaseError, "quantity 0") }
    setenv("SIM_STOREKIT_PURCHASE", "cancel", 1)

    let shop = Shop(), request = SKProductsRequest(productIdentifiers: ["coin", "x"]); request.delegate = shop; request.start(); SKPaymentQueue.default().add(shop)
    try await Task.sleep(for: .milliseconds(100)); same(shop.products.first?.price, NSDecimalNumber(string: "0.99"), "old price"); same(shop.invalid, ["x"], "unknown product")
    SKPaymentQueue.default().restoreCompletedTransactions(); try await Task.sleep(for: .milliseconds(100)); check(shop.restored && shop.states == [.restored], "restored \(shop.states)")
    SKPaymentQueue.default().transactions.forEach { SKPaymentQueue.default().finishTransaction($0) }; shop.states = []
    SKPaymentQueue.default().add(SKPayment(product: shop.products[0])); try await Task.sleep(for: .milliseconds(100)); same(shop.errors, [.paymentCancelled], "cancelled")
    AppStore.requestReview(in: NSObject()); finish("StoreKit")
  }
}
