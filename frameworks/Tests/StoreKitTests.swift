import Foundation
@_spi(Simulator) import StoreKit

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
     "settings":{"_locale":"en_US"},"subscriptionGroups":[{"id":"G","name":"Club","subscriptions":[{"adHocOffers":[{"displayPrice":"4.99","numberOfPeriods":2,"offerID":"half","paymentMode":"payAsYouGo","subscriptionPeriod":"P1M"}],"codeOffers":[{"displayPrice":"0.00","numberOfPeriods":1,"paymentMode":"free","referenceName":"Friends","subscriptionPeriod":"P1M"}],"displayPrice":"9.99","groupNumber":1,"localizations":[],
      "introductoryOffer":{"displayPrice":"0.00","numberOfPeriods":1,"paymentMode":"free","subscriptionPeriod":"P1W"},"productID":"club","recurringSubscriptionPeriod":"P1M","referenceName":"Club","type":"RecurringSubscription"}]}],"version":{"major":4,"minor":0}}
    """#.utf8).write(to: file)
    setenv("SIMULATOR_STOREKIT_CONFIG", file.path, 1); defer { try? FileManager.default.removeItem(at: file) }

    let found = try await Product.products(for: ["coin", "pro", "club", "none"]); same(found.map(\.id), ["coin", "pro", "club"], "products")
    let coin = found[0], pro = found[1], club = found[2]
    same(coin.displayPrice, "$0.99", "price"); same(coin.displayName, "Coin", "name"); same(pro.type, .nonConsumable, "type"); same(club.subscription?.subscriptionPeriod, .monthly, "period")
    typealias Period = Product.SubscriptionPeriod
    let written = [Period.weekly, .monthly, .yearly, .everyThreeDays, .everyTwoWeeks, .everySixMonths].map { $0.formatted(club.subscriptionPeriodFormatStyle) }
    same(written, ["1 week", "1 month", "1 year", "3 days", "2 weeks", "6 months"], "periods as text")
    same(Period.everyThreeDays.formatted(.units(allowed: [.hours], width: .wide)), "72 hours", "as a duration")
    same(club.subscription?.introductoryOffer?.paymentMode, .freeTrial, "offer"); let isNew = await club.subscription!.isEligibleForIntroOffer; check(isNew, "new customer")
    same(club.subscription?.pricingTerms.first?.billingDisplayPrice, "$9.99", "pricing terms"); same(club.subscription?.pricingTerms.first?.subscriptionOffers.count, 2, "offers")
    let updates = Task { () -> UInt64? in for await update in Transaction.updates { return update.unsafePayloadValue.id }; return nil }
    guard case .success(.verified(let bought)) = try await pro.purchase() else { fatalError("not bought") }
    same(bought.productID, "pro", "bought"); let ownsPro = await Transaction.currentEntitlement(for: "pro"); check(ownsPro != nil, "owned")
    var unfinished = 0; for await _ in Transaction.unfinished { unfinished += 1 }; same(unfinished, 1, "unfinished"); await bought.finish()
    guard case .success(let again) = try await pro.purchase() else { fatalError() }; same(again.unsafePayloadValue.id, bought.id, "bought once")
    _ = try await coin.purchase(options: [.quantity(3)]); same(await coin.latestTransaction?.unsafePayloadValue.purchasedQuantity, 3, "quantity"); let coinLeft = await coin.currentEntitlement; check(coinLeft == nil, "used up")
    _ = try await club.purchase(); let joined = await club.latestTransaction?.unsafePayloadValue
    same(joined?.offerType, .introductory, "offer"); same(joined?.offerPaymentModeStringRepresentation, "FREE_TRIAL", "offer payment"); same(joined?.price, 0, "trial price"); same(bought.price, pro.price, "price"); same(bought.currencyCode, "USD", "currency"); same(bought.storefrontCountryCode, "USA", "storefront")
    same(try await club.subscription!.status.first?.state, .subscribed, "subscribed"); let secondTrial = await club.subscription!.isEligibleForIntroOffer; check(!secondTrial, "no second trial")
    var groups: [String] = []; for await (group, statuses) in Product.SubscriptionInfo.Status.all { groups.append("\(group) \(statuses.count)") }; same(groups, ["G 1"], "all statuses")
    let app = try await AppTransaction.shared; same(app.unsafePayloadValue.environment, .xcode, "the app's own"); same(app.jwsRepresentation.split(separator: ".", omittingEmptySubsequences: false).count, 3, "signed form")
    var owned: [String] = []; for await item in Transaction.currentEntitlements { owned.append(item.unsafePayloadValue.productID) }; same(owned, ["club", "pro"], "entitlements")
    let renewal = try await club.subscription!.status.first?.renewalInfo.unsafePayloadValue; check(renewal?.willAutoRenew == true && renewal?.renewalPrice == club.price && renewal?.currency == .init("USD"), "renews until it is cancelled")
    let changes = Task { () -> Bool? in for await now in Product.SubscriptionInfo.Status.updates { return now.renewalInfo.unsafePayloadValue.willAutoRenew }; return nil }
    try await Task.sleep(for: .milliseconds(50)); let member = SimulatorAppStore.subscriptions(); same(member.count, 1, "subscriptions"); same(member.first?.plans.map(\.id), ["club"], "plans")
    member.first?.set(renews: false); same(await changes.value, false, "cancelling is a change"); same(try await club.subscription!.status.first?.state, .subscribed, "still there after cancelling"); same(SimulatorAppStore.subscriptions().first?.renews, false, "cancelled")
    var one: [String] = []; for await item in Transaction.currentEntitlements(for: "club") { one.append(item.unsafePayloadValue.productID) }; same(one, ["club"], "one product's entitlements")
    same(club.subscription?.pricingTerms.first?[offers: .introductory].count, 1, "introductory offers of a plan")
    let mine = SKProductSubscriptionPeriod(); mine.setValue(3, forKey: "numberOfUnits"); mine.setValue(SKProduct.PeriodUnit.week.rawValue, forKey: "unit"); check(mine.numberOfUnits == 3 && mine.unit == .week && SKProduct().productIdentifier == "", "objects that an app makes itself")
    try await Task.sleep(for: .milliseconds(50)); _ = try await bought.beginRefundRequest(in: NSObject()); same(await updates.value, bought.id, "a refund is an update"); let proLeft = await pro.currentEntitlement; check(proLeft == nil, "refunded")
    do { _ = try await coin.purchase(options: [.quantity(0)]); check(false, "quantity 0") } catch { check(error is Product.PurchaseError, "quantity 0") }
    setenv("SIM_STOREKIT_PURCHASE", "cancel", 1)

    let shop = Shop(), request = SKProductsRequest(productIdentifiers: ["coin", "x"]); request.delegate = shop; request.start(); SKPaymentQueue.default().add(shop)
    try await Task.sleep(for: .milliseconds(100)); same(shop.products.first?.price, NSDecimalNumber(string: "0.99"), "old price"); same(shop.invalid, ["x"], "unknown product")
    let old = SKProductsRequest(productIdentifiers: ["club"]); old.delegate = shop; let before = shop.products; old.start(); try await Task.sleep(for: .milliseconds(100))
    same(shop.products.first?.discounts.first?.identifier, "half", "discount"); same(shop.products.first?.discounts.first?.paymentMode, .payAsYouGo, "discount's payment"); same(shop.products.first?.introductoryPrice?.price, 0, "introductory price"); shop.products = before
    same((SKError(.unknown, userInfo: [NSUnderlyingErrorKey: 1]) as NSError).userInfo[NSUnderlyingErrorKey] as? Int, 1, "user info"); same(SKError.Code.overlayPresentedInBackgroundScene.rawValue, 20, "newer codes")
    SKPaymentQueue.default().restoreCompletedTransactions(); try await Task.sleep(for: .milliseconds(100)); check(shop.restored && shop.states == [.restored], "restored \(shop.states)")
    SKPaymentQueue.default().transactions.forEach { SKPaymentQueue.default().finishTransaction($0) }; shop.states = []
    SKPaymentQueue.default().add(SKPayment(product: shop.products[0])); try await Task.sleep(for: .milliseconds(100)); same(shop.errors, [.paymentCancelled], "cancelled")
    same(SimulatorAppStore.codes.map(\.name), ["Friends"], "codes"); SimulatorAppStore.redeem(SimulatorAppStore.codes[0]); let redeemed = await club.latestTransaction?.unsafePayloadValue
    same(redeemed?.offerType, .code, "a code's offer"); same(redeemed?.offerID, "Friends", "a code's name"); same(redeemed?.price, 0, "a code's price")
    AppStore.requestReview(in: NSObject()); finish("StoreKit")
  }
}
