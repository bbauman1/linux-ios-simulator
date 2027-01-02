import Foundation
@_spi(Simulator) import StoreKit
import SwiftUI

// The App Store's own sheets, for the products of the .storekit file. What they do is real for the app: a cancelled subscription ends, a refund
// takes the purchase back, and a code starts a subscription. Their look is plain, because Apple's have no public measures.

extension View {
  /// There is no App Store whose app it could show.
  public func appStoreOverlay(isPresented: Binding<Bool>, configuration: @escaping () -> SKOverlay.Configuration) -> some View { _closesAtOnce(isPresented, "appStoreOverlay: there is no App Store") }
  public func manageSubscriptionsSheet(isPresented: Binding<Bool>) -> some View { sheet(isPresented: isPresented) { SubscriptionsSheet(group: nil) } }
  public func manageSubscriptionsSheet(isPresented: Binding<Bool>, subscriptionGroupID: String) -> some View { sheet(isPresented: isPresented) { SubscriptionsSheet(group: subscriptionGroupID) } }
  public func offerCodeRedemption(isPresented: Binding<Bool>, onCompletion: @escaping @MainActor (Result<Void, any Error>) -> Void = { _ in }) -> some View {
    sheet(isPresented: isPresented, onDismiss: { onCompletion(.success(())) }) { CodeSheet { _ in } }
  }
  public func refundRequestSheet(for transactionID: UInt64, isPresented: Binding<Bool>, onDismiss: (@MainActor (Result<StoreKit.Transaction.RefundRequestStatus, StoreKit.Transaction.RefundRequestError>) -> Void)? = nil) -> some View {
    modifier(RefundModifier(transaction: transactionID, isPresented: isPresented, done: onDismiss))
  }
}

private struct ProductLine: View {
  let product: Product, detail: String
  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: "app.fill").font(.system(size: 44)).foregroundStyle(.tint)
      VStack(alignment: .leading, spacing: 2) {
        Text(product.displayName).font(.headline)
        Text(detail).font(.subheadline).foregroundStyle(Color.secondary)
      }
    }
    .accessibilityElement(children: .combine)
  }
}
extension Product {
  /// "$4.99 per month"
  fileprivate var priceText: String {
    guard let period = subscription?.subscriptionPeriod else { return displayPrice }
    let unit = switch period.unit { case .day: "day"; case .week: "week"; case .month: "month"; case .year: "year" }
    return "\(displayPrice) per \(period.value == 1 ? unit : "\(period.value) \(unit)s")"
  }
}

private struct SubscriptionsSheet: View {
  let group: String?
  @State private var items: [SimulatorSubscription] = []
  @State private var cancelling: SimulatorSubscription?
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      Form {
        if items.isEmpty { Text("You have no subscriptions.").foregroundStyle(Color.secondary) }
        ForEach(items) { item in
          Section { ProductLine(product: item.product, detail: item.summary) }
          Section("Options") {
            ForEach(item.plans) { plan in
              Button { item.choose(plan); load() } label: {
                HStack {
                  VStack(alignment: .leading, spacing: 2) { Text(plan.displayName).foregroundStyle(Color.primary); Text(plan.priceText).font(.subheadline).foregroundStyle(Color.secondary) }
                  Spacer()
                  if item.renews, plan.id == (item.next ?? item.product).id { Image(systemName: "checkmark").foregroundStyle(.tint) }
                }
              }
              .accessibilityAddTraits(item.renews && plan.id == (item.next ?? item.product).id ? .isSelected : [])
            }
          }
          if item.renews { Section { Button("Cancel Subscription", role: .destructive) { cancelling = item }.frame(maxWidth: .infinity) } }
        }
      }
      .navigationTitle(items.count > 1 ? "Subscriptions" : "Edit Subscription").navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
      .alert("Confirm Cancellation", isPresented: Binding(get: { cancelling != nil }, set: { if !$0 { cancelling = nil } }), presenting: cancelling) { item in
        Button("Not Now", role: .cancel) {}
        Button("Confirm") { item.set(renews: false); load() }
      } message: { item in Text("You will still have access to \(item.product.displayName) until \((item.expires ?? .now).formatted(date: .long, time: .omitted)).") }
    }
    .onAppear { load() }
  }
  private func load() { items = SimulatorAppStore.subscriptions(group: group) }
}

private struct RefundModifier: ViewModifier {
  let transaction: UInt64, isPresented: Binding<Bool>, done: (@MainActor (Result<StoreKit.Transaction.RefundRequestStatus, StoreKit.Transaction.RefundRequestError>) -> Void)?
  @State private var result: Result<StoreKit.Transaction.RefundRequestStatus, StoreKit.Transaction.RefundRequestError> = .success(.userCancelled)
  func body(content: Content) -> some View {
    content.sheet(isPresented: isPresented, onDismiss: { let end = result; result = .success(.userCancelled); done?(end) }) { RefundSheet(transaction: transaction, result: $result) }
  }
}
private struct RefundSheet: View {
  let transaction: UInt64
  @Binding var result: Result<StoreKit.Transaction.RefundRequestStatus, StoreKit.Transaction.RefundRequestError>
  @State private var reason: String?
  @Environment(\.dismiss) private var dismiss
  private static let reasons = ["I didn’t mean to buy this", "A child or minor made the purchase without permission", "I didn’t mean to sign up for a subscription", "My purchase doesn’t work as expected", "Other"]
  var body: some View {
    NavigationStack {
      Form {
        if let product = SimulatorAppStore.product(of: transaction) {
          Section { ProductLine(product: product, detail: "\(product.displayPrice), \((SimulatorAppStore.date(of: transaction) ?? .now).formatted(date: .long, time: .omitted))") }
          Section("What’s the issue?") {
            ForEach(Self.reasons, id: \.self) { item in
              Button { reason = item } label: { HStack { Text(item).foregroundStyle(Color.primary); Spacer(); if reason == item { Image(systemName: "checkmark").foregroundStyle(.tint) } } }
                .accessibilityAddTraits(reason == item ? .isSelected : [])
            }
          }
          Section { Button("Request Refund") { ask() }.frame(maxWidth: .infinity).disabled(reason == nil) }
        } else {
          Text("This purchase can’t be found.").foregroundStyle(Color.secondary).onAppear { result = .failure(.failed) }
        }
      }
      .navigationTitle("Request a Refund").navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
    }
  }
  private func ask() {
    do { try SimulatorAppStore.refund(transaction); result = .success(.success) } catch { result = .failure(error as? StoreKit.Transaction.RefundRequestError ?? .failed) }
    dismiss()
  }
}

/// Tells what the code bought, or that nobody entered one.
struct CodeModifier: ViewModifier {
  let isPresented: Binding<Bool>, done: @MainActor (Result<VerificationResult<StoreKit.Transaction>, any Error>) -> Void
  @State private var bought: VerificationResult<StoreKit.Transaction>?
  func body(content: Content) -> some View {
    content.sheet(isPresented: isPresented, onDismiss: { let end = bought; bought = nil; done(end.map { .success($0) } ?? .failure(StoreKitError.userCancelled)) }) { CodeSheet { bought = $0 } }
  }
}
private struct CodeSheet: View {
  let bought: @MainActor (VerificationResult<StoreKit.Transaction>) -> Void
  @State private var typed = ""
  @State private var isWrong = false
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Code", text: $typed).textInputAutocapitalization(.characters).autocorrectionDisabled().onSubmit { enter() }
        } footer: { if isWrong { Text("This code isn’t valid.").foregroundStyle(.red) } }
        if !SimulatorAppStore.codes.isEmpty {
          Section("Codes in the StoreKit file") {
            ForEach(SimulatorAppStore.codes) { code in
              Button { use(code) } label: { VStack(alignment: .leading, spacing: 2) { Text(code.name); Text(code.product.displayName).font(.subheadline).foregroundStyle(Color.secondary) } }
            }
          }
        }
      }
      .navigationTitle("Redeem Code").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) { Button("Redeem") { enter() }.disabled(typed.isEmpty) }
      }
    }
  }
  private func enter() {
    if let code = SimulatorAppStore.codes.first(where: { $0.name.caseInsensitiveCompare(typed.trimmingCharacters(in: .whitespaces)) == .orderedSame }) { use(code) } else { isWrong = true }
  }
  private func use(_ code: SimulatorCode) { bought(SimulatorAppStore.redeem(code)); dismiss() }
}
