import Foundation
import StoreKitTest

final class Observer: NSObject, SKPaymentTransactionObserver, @unchecked Sendable {
  var seen: [String] = []
  func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction]) {
    for it in transactions { seen.append("\(it.payment.productIdentifier) \(it.transactionState.rawValue)\((it.error as? SKError).map { " \($0.code)" } ?? "")"); if it.transactionState == .purchased || it.transactionState == .failed { queue.finishTransaction(it) } }
  }
}
func eventually(_ seconds: Double = 3, _ test: () async -> Bool) async -> Bool { let end = Date() + seconds; while Date() < end { if await test() { return true }; try? await Task.sleep(nanoseconds: 20_000_000) }; return false }
func throwing(_ body: () async throws -> Void) async -> String { do { try await body(); return "nothing" } catch let it as SKTestError { return "\(it.code)" } catch { return "\(error)" } }

@main struct Main {
  @MainActor static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("skt-\(getpid())"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    try Data(#"""
    {"products":[{"displayPrice":"0.99","localizations":[],"productID":"coin","type":"Consumable"},{"displayPrice":"4.99","localizations":[],"productID":"pro","type":"NonConsumable"}],
     "settings":{"_locale":"en_US"},"subscriptionGroups":[{"id":"G","name":"Club","subscriptions":[{"displayPrice":"9.99","groupNumber":1,"localizations":[],"productID":"club","recurringSubscriptionPeriod":"P1M","type":"RecurringSubscription"}]}]}
    """#.utf8).write(to: folder.appendingPathComponent("Shop.storekit"))
    FileManager.default.changeCurrentDirectoryPath(folder.path)
    var code = await throwing { _ = try SKTestSession(configurationFileNamed: "None") }; same(code, "fileNotFound", "no such file")
    let session = try SKTestSession(configurationFileNamed: "Shop"); session.resetToDefaultState(); session.clearTransactions(); session.disableDialogs = true
    let all = try await Product.products(for: ["coin", "pro", "club"]); same(all.count, 3, "products"); let coin = all[0], pro = all[1], club = all[2]
    actor Updates { var ids: [String] = []; func add(_ s: String) { ids.append(s) } }
    let updates = Updates(), listener = Task { for await it in Transaction.updates { let t = it.unsafePayloadValue; await updates.add("\(t.productID) \(t.id)\(t.revocationDate == nil ? "" : " revoked")"); await t.finish() } }
    try await Task.sleep(nanoseconds: 100_000_000)

    // Plain, then taken back
    guard case .success(.verified(let first)) = try await pro.purchase() else { fatalError("not bought") }
    same(session.allTransactions().map(\.productIdentifier), ["pro"], "the session sees it"); same(session.allTransactions()[0].state, .purchased, "its state")
    try session.refundTransaction(identifier: Int(first.id)); var there = await eventually { await updates.ids.last == "pro 1 revoked" }; check(there, "the app hears of a refund"); check(session.allTransactions()[0].cancelDate != nil, "with a date")
    var owned = await Transaction.currentEntitlement(for: "pro"); check(owned == nil, "it is gone")

    // Ask to Buy
    session.askToBuyEnabled = true
    guard case .pending = try await pro.purchase() else { fatalError("not pending") }
    owned = await Transaction.currentEntitlement(for: "pro"); check(owned == nil, "nothing before a parent says yes"); let asked = session.allTransactions().last!; check(asked.pendingAskToBuyConfirmation && asked.state == .deferred, "it waits")
    code = await throwing { try session.approveAskToBuyTransaction(identifier: 99) }; same(code, "noTransactionFound", "an unknown number"); code = await throwing { try session.approveAskToBuyTransaction(identifier: 1) }; same(code, "invalidAction", "one that doesn't wait")
    try session.approveAskToBuyTransaction(identifier: asked.identifier); there = await eventually { await Transaction.currentEntitlement(for: "pro") != nil }; check(there, "approved"); there = await eventually { await updates.ids.last == "pro \(asked.identifier)" }; check(there, "the app hears of it")
    guard case .pending = try await coin.purchase() else { fatalError("not pending") }
    try session.declineAskToBuyTransaction(identifier: session.allTransactions().last!.identifier); same(session.allTransactions().count, 2, "declined")
    session.askToBuyEnabled = false

    // Interrupted
    session.interruptedPurchasesEnabled = true
    guard case .userCancelled = try await coin.purchase() else { fatalError("not interrupted") }
    let stuck = session.allTransactions().last!; check(stuck.hasPurchaseIssue, "it has an issue"); session.interruptedPurchasesEnabled = false; try session.resolveIssueForTransaction(identifier: stuck.identifier)
    there = await eventually { await updates.ids.last == "coin \(stuck.identifier)" }; check(there, "solved, it arrives")

    // Failing
    session.failTransactionsEnabled = true; code = await throwing { try await coin.purchase() }; same(code, "unknown", "purchases fail"); session.failTransactionsEnabled = false
    try await session.setSimulatedError(.generic(.notEntitled), forAPI: .loadProducts); code = await throwing { _ = try await Product.products(for: ["coin"]) }; same(code, "notEntitled", "loading fails")
    let set = await session.simulatedError(forAPI: .loadProducts); check(set != nil, "it can be read back"); try await session.setSimulatedError(nil, forAPI: .loadProducts); let loaded = try await Product.products(for: ["coin"]); same(loaded.count, 1, "loading works again")
    try await session.setSimulatedError(.purchase(.purchaseNotAllowed), forAPI: .purchase); code = await throwing { try await coin.purchase() }; same(code, "purchaseNotAllowed", "a purchase error"); try await session.setSimulatedError(nil, forAPI: .purchase)
    try await session.setSimulatedError(.verification(.invalidSignature), forAPI: .verification); if case .success(.unverified(_, .invalidSignature)) = try await coin.purchase() { check(true, "") } else { check(false, "an unverified purchase") }; try await session.setSimulatedError(nil, forAPI: .verification)

    // A subscription renews by itself
    session.timeRate = .monthlyRenewalEveryThirtySeconds; let start = Date(); let bought = try await session.buyProduct(identifier: "club"); check(abs(bought.expirationDate!.timeIntervalSince(start) - 30) < 1, "a month takes 30 seconds")
    var status = try await club.subscription!.status[0]; check(status.state == .subscribed && status.renewalInfo.unsafePayloadValue.willAutoRenew, "subscribed"); same(status.renewalInfo.unsafePayloadValue.renewalPrice, club.price, "the next period's price"); same(status.renewalInfo.unsafePayloadValue.currencyCode, "USD", "its currency")
    try session.forceRenewalOfSubscription(productIdentifier: "club"); there = await eventually { await updates.ids.last == "club \(bought.id + 1)" }; check(there, "renewed")
    let renewed = session.allTransactions().last!; same(renewed.originalTransactionIdentifier, Int(bought.id), "the first one's number"); check(renewed.autoRenewingEnabled, "goes on")
    let latest = await Transaction.latest(for: "club"); same(latest?.unsafePayloadValue.reason, .renewal, "as a renewal")
    try session.disableAutoRenewForTransaction(identifier: renewed.identifier); status = try await club.subscription!.status[0]; check(status.state == .subscribed && !status.renewalInfo.unsafePayloadValue.willAutoRenew, "turned off")
    code = await throwing { try session.forceRenewalOfSubscription(productIdentifier: "club") }; same(code, "invalidAction", "then it can't renew"); try session.enableAutoRenewForTransaction(identifier: renewed.identifier)
    try session.requestPriceIncreaseConsentForTransaction(identifier: renewed.identifier); status = try await club.subscription!.status[0]; same(status.renewalInfo.unsafePayloadValue.priceIncreaseStatus, .pending, "a higher price"); check(session.allTransactions().last!.isPendingPriceIncreaseConsent, "asked")
    try session.consentToPriceIncreaseForTransaction(identifier: renewed.identifier); status = try await club.subscription!.status[0]; same(status.renewalInfo.unsafePayloadValue.priceIncreaseStatus, .agreed, "agreed")
    try session.expireSubscription(productIdentifier: "club"); status = try await club.subscription!.status[0]; same(status.state, .expired, "expired"); owned = await Transaction.currentEntitlement(for: "club"); check(owned == nil, "no longer owned")
    code = await throwing { try session.expireSubscription(productIdentifier: "coin") }; same(code, "invalidProductType", "not a subscription"); code = await throwing { try session.buyProduct(productIdentifier: "x") }; same(code, "invalidProductIdentifier", "no such product")

    // By the clock, and when the card fails
    session.clearTransactions(); session.timeRate = .oneRenewalEveryTwoSeconds; _ = try await club.purchase(); there = await eventually(5) { session.allTransactions().count == 3 }; check(there, "two renewals within five seconds")
    session.shouldEnterBillingRetryOnRenewal = true; there = await eventually(4) { (try? await club.subscription!.status[0].state) == .inBillingRetryPeriod }; check(there, "the card fails"); owned = await Transaction.currentEntitlement(for: "club"); check(owned == nil, "nothing is owned")
    session.billingGracePeriodIsEnabled = true; status = try await club.subscription!.status[0]; same(status.state, .inGracePeriod, "a grace period"); owned = await Transaction.currentEntitlement(for: "club"); check(owned != nil, "still owned")
    session.shouldEnterBillingRetryOnRenewal = false; try session.resolveIssueForTransaction(identifier: session.allTransactions().last!.identifier); status = try await club.subscription!.status[0]; same(status.state, .subscribed, "paid again")

    // The older API
    session.resetToDefaultState(); session.clearTransactions(); let observer = Observer(), queue = SKPaymentQueue.default(); queue.add(observer)
    func pay(_ id: String) { let it = SKMutablePayment(); it.productIdentifier = id; queue.add(it) }
    session.failTransactionsEnabled = true; session.failureError = .cloudServiceNetworkConnectionFailed; pay("coin"); there = await eventually { observer.seen.last == "coin 2 cloudServiceNetworkConnectionFailed" }; check(there, "fails with this error \(observer.seen)")
    session.failTransactionsEnabled = false; session.askToBuyEnabled = true; pay("pro"); there = await eventually { observer.seen.last == "pro 4" }; check(there, "deferred"); try session.approveAskToBuyTransaction(identifier: session.allTransactions().last!.identifier); there = await eventually { observer.seen.last == "pro 1" }; check(there, "approved")
    session.askToBuyEnabled = false; try session.buyProduct(productIdentifier: "coin"); there = await eventually { observer.seen.last == "coin 1" }; check(there, "bought elsewhere")
    session.storefront = "DEU"; let front = await Storefront.current; same(front?.countryCode, "DEU", "another country")
    listener.cancel(); finish("StoreKitTest")
  }
}
