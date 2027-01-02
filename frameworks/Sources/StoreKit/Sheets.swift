import Foundation
import FoundationAdditions

// What stands behind the App Store's own sheets: changing a subscription, a refund, a code and the rating card. The views are in _StoreKit_SwiftUI.

@_spi(Simulator) public struct SimulatorSubscription: Identifiable, Sendable {
  public let id: UInt64, product: Product, expires: Date?, renews: Bool
  /// The plan from the next period on
  public let next: Product?
  /// All plans of the group, the highest level first
  public let plans: [Product]
  public var summary: String {
    let day = expires?.formatted(date: .long, time: .omitted) ?? ""
    guard renews else { return "Expires on \(day)" }
    return "Renews on \(day) for \((next ?? product).displayPrice)"
  }
  public func set(renews: Bool) { Store.shared.plan(id, renews: renews, next: nil) }
  /// A higher level begins at once, any other plan with the next period, as in the App Store.
  public func choose(_ plan: Product) {
    guard let level = plan.subscription?.groupLevel, let now = product.subscription?.groupLevel else { return }
    if plan.id == product.id { set(renews: true) } else if level < now { Store.shared.announce(Store.shared.buy(plan, quantity: 1, token: nil)) } else { Store.shared.plan(id, renews: true, next: plan.id) }
  }
}
@_spi(Simulator) public struct SimulatorCode: Identifiable, Sendable {
  let code: Store.CodeOffer
  public var id: String { code.name }
  public var name: String { code.name }
  public var product: Product { code.product }
  public var offer: Product.SubscriptionOffer { code.offer }
}
@_spi(Simulator) public enum SimulatorAppStore {
  /// Tests go on without an answer.
  static var canAsk: Bool { simulatorCanAsk && !Store.shared.rules.active }
  /// The running subscriptions, of one group or of all.
  public static func subscriptions(group: String? = nil) -> [SimulatorSubscription] {
    var seen: Set<String> = []
    return Store.shared.all().reversed().compactMap { item in
      guard let product = Store.shared.product(item.productID), let info = product.subscription, group == nil || info.subscriptionGroupID == group, seen.insert(info.subscriptionGroupID).inserted,
            item.revoked == nil, (item.expires ?? .distantFuture) > Date() else { return nil }
      let plans = Store.shared.products.filter { $0.subscription?.subscriptionGroupID == info.subscriptionGroupID }.sorted { $0.subscription!.groupLevel < $1.subscription!.groupLevel }
      return SimulatorSubscription(id: item.id, product: product, expires: item.expires, renews: item.renews == true, next: item.next.flatMap { Store.shared.product($0) }, plans: plans)
    }
  }
  public static func product(of transaction: UInt64) -> Product? { Store.shared.all().first { $0.id == transaction }.flatMap { Store.shared.product($0.productID) } }
  public static func date(of transaction: UInt64) -> Date? { Store.shared.all().first { $0.id == transaction }?.date }
  public static func refund(_ transaction: UInt64) throws {
    if let error = Store.shared.rules.errors["refundRequest"] { throw error }
    guard let item = Store.shared.all().first(where: { $0.id == transaction }) else { throw Transaction.RefundRequestError.failed }
    guard item.revoked == nil else { throw Transaction.RefundRequestError.duplicateRequest }
    Store.shared.refund(transaction)
  }
  /// The products that the customer got, lost or has other plans for, with the group of a subscription
  public static var changes: AsyncStream<(productID: String, group: String?)> {
    AsyncStream { out in
      let task = Task { for await change in Store.shared.changes() { out.yield((change.productID, change.group)) }; out.finish() }
      out.onTermination = { _ in task.cancel() }
    }
  }
  /// The codes that the .storekit file describes
  public static var codes: [SimulatorCode] { Store.shared.codes.map(SimulatorCode.init) }
  @discardableResult public static func redeem(_ code: SimulatorCode) -> VerificationResult<Transaction> {
    let purchase = Store.shared.purchase(code.product, quantity: 1, token: nil, code: code.code)
    Store.shared.appear(purchase)
    return seen(Transaction(purchase))
  }
}

func ask(_ identifier: String, _ title: String, _ message: String, _ refuse: String, _ allow: String) async -> Bool {
  await withCheckedContinuation { next in simulatorAsk(identifier: identifier, title: title, message: message, refuse: refuse, allow: allow) { next.resume(returning: $0) } }
}

// MARK: The rating card

enum ReviewLog {
  nonisolated(unsafe) static var show: (@convention(c) () -> Void)?
  /// iOS shows the card each time during development. SIM_REVIEW=off is for those whom it disturbs.
  static func note() {
    NotificationCenter.default.post(name: .init("SimulatorReviewRequested"), object: nil)
    guard ProcessInfo.processInfo.environment["SIM_REVIEW"] != "off" else { return }
    DispatchQueue.main.async { show?() }
  }
}
/// Who shows the card. Called on the main thread.
@_cdecl("tapsim_on_review") public func onReview(_ handler: (@convention(c) () -> Void)?) { ReviewLog.show = handler }
/// 0 when the user doesn't want to rate.
@_cdecl("tapsim_answer_review") public func answerReview(_ stars: Int32) {
  NotificationCenter.default.post(name: .init("SimulatorReviewAnswered"), object: nil, userInfo: ["stars": Int(stars)])
}
