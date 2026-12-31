import Foundation
@_exported import StoreKit
// Not exported, or `StoreKit.Transaction` could also mean SwiftUI's.
import SwiftUI

// Views that sell the products of the .storekit file. They look plain: Apple's have no public measures.

// MARK: What happens around a purchase

struct PurchaseHandlers: Sendable {
  var start: (@MainActor @Sendable (Product) async -> Void)?
  var done: (@MainActor @Sendable (Product, Result<Product.PurchaseResult, any Error>) async -> Void)?
  var options: (@MainActor @Sendable (Product) async -> Set<Product.PurchaseOption>)?
}
private struct HandlersKey: EnvironmentKey { static let defaultValue = PurchaseHandlers() }
extension EnvironmentValues { var purchaseHandlers: PurchaseHandlers { get { self[HandlersKey.self] } set { self[HandlersKey.self] = newValue } } }
extension View {
  public func onInAppPurchaseStart(perform action: (@MainActor @Sendable (Product) async -> Void)?) -> some View { transformEnvironment(\.purchaseHandlers) { $0.start = action } }
  public func onInAppPurchaseCompletion(perform action: (@MainActor @Sendable (Product, Result<Product.PurchaseResult, any Error>) async -> Void)?) -> some View { transformEnvironment(\.purchaseHandlers) { $0.done = action } }
  public func inAppPurchaseOptions(_ options: (@MainActor @Sendable (Product) async -> Set<Product.PurchaseOption>)?) -> some View { transformEnvironment(\.purchaseHandlers) { $0.options = options } }
}
@MainActor func buy(_ product: Product, _ handlers: PurchaseHandlers) async {
  await handlers.start?(product)
  let result: Result<Product.PurchaseResult, any Error>
  do { result = .success(try await product.purchase(options: await handlers.options?(product) ?? [])) } catch { result = .failure(error) }
  await handlers.done?(product, result)
}

public struct PurchaseAction: Sendable {
  @MainActor @discardableResult public func callAsFunction(_ product: Product, options: Set<Product.PurchaseOption> = []) async throws -> Product.PurchaseResult { try await product.purchase(options: options) }
}
/// Shows nothing, because the App Store never has a message here
public struct DisplayMessageAction: Sendable { @MainActor public func callAsFunction(_ message: Message) throws {} }
public struct RequestReviewAction: Sendable { @MainActor public func callAsFunction() { AppStore.requestReview(in: NSObject()) } }
extension EnvironmentValues {
  public var purchase: PurchaseAction { PurchaseAction() }
  public var displayStoreKitMessage: DisplayMessageAction { DisplayMessageAction() }
  public var requestReview: RequestReviewAction { RequestReviewAction() }
}

// MARK: Sheets that are Apple's own. They close at once.

extension View {
  private func closes(_ isPresented: Binding<Bool>, _ done: @escaping @MainActor () -> Void = {}) -> some View {
    onChange(of: isPresented.wrappedValue, initial: true) { _, shown in if shown { isPresented.wrappedValue = false; done() } }
  }
  /// There is no App Store whose app it could show.
  public func appStoreOverlay(isPresented: Binding<Bool>, configuration: @escaping () -> SKOverlay.Configuration) -> some View { closes(isPresented) }
  public func manageSubscriptionsSheet(isPresented: Binding<Bool>) -> some View { closes(isPresented) }
  public func manageSubscriptionsSheet(isPresented: Binding<Bool>, subscriptionGroupID: String) -> some View { closes(isPresented) }
  public func offerCodeRedemption(isPresented: Binding<Bool>, onCompletion: @escaping @MainActor (Result<Void, any Error>) -> Void = { _ in }) -> some View { closes(isPresented) { onCompletion(.success(())) } }
  public func refundRequestSheet(for transactionID: UInt64, isPresented: Binding<Bool>, onDismiss: (@MainActor (Result<StoreKit.Transaction.RefundRequestStatus, StoreKit.Transaction.RefundRequestError>) -> Void)? = nil) -> some View {
    closes(isPresented) { onDismiss?(.success(.userCancelled)) }
  }
}

// MARK: Products that load

extension Product {
  public enum TaskState: Sendable { case loading, unavailable, success(Product), failure(any Error); public var product: Product? { if case .success(let product) = self { product } else { nil } } }
  public enum CollectionTaskState: Sendable { case loading, success([Product], unavailable: [Product.ID]), failure(any Error); public var products: [Product]? { if case .success(let products, _) = self { products } else { nil } } }
}
public enum EntitlementTaskState<Value: Sendable>: Sendable { case loading, failure(any Error), success(Value); public var value: Value? { if case .success(let value) = self { value } else { nil } } }
extension EntitlementTaskState {
  public func flatMap<New: Sendable>(_ change: (Value) throws -> EntitlementTaskState<New>) rethrows -> EntitlementTaskState<New> { switch self { case .loading: .loading; case .failure(let error): .failure(error); case .success(let value): try change(value) } }
  public func flatMap<New: Sendable>(_ change: (Value) async throws -> EntitlementTaskState<New>) async rethrows -> EntitlementTaskState<New> { switch self { case .loading: .loading; case .failure(let error): .failure(error); case .success(let value): try await change(value) } }
  public func map<New: Sendable>(_ change: (Value) throws -> New) rethrows -> EntitlementTaskState<New> { try flatMap { .success(try change($0)) } }
  public func map<New: Sendable>(_ change: (Value) async throws -> New) async rethrows -> EntitlementTaskState<New> { try await flatMap { .success(try await change($0)) } }
}
extension EntitlementTaskState where Value == VerificationResult<StoreKit.Transaction>? { public var transaction: VerificationResult<StoreKit.Transaction>? { value ?? nil } }
extension View {
  public func storeProductTask(for id: Product.ID, priority: TaskPriority = .medium, action: @escaping @MainActor @Sendable (Product.TaskState) async -> Void) -> some View {
    task(id: id, priority: priority) { await action(.loading); await action(await load(id)) }
  }
  public func storeProductsTask(for ids: some Collection<String> & Equatable & Sendable, priority: TaskPriority = .medium, action: @escaping @MainActor @Sendable (Product.CollectionTaskState) async -> Void) -> some View {
    task(id: Array(ids), priority: priority) {
      await action(.loading)
      do { let found = try await Product.products(for: ids); await action(.success(found, unavailable: ids.filter { id in !found.contains { $0.id == id } })) } catch { await action(.failure(error)) }
    }
  }
  public func currentEntitlementTask(for productID: String, priority: TaskPriority = .medium, action: @escaping @MainActor @Sendable (EntitlementTaskState<VerificationResult<StoreKit.Transaction>?>) async -> Void) -> some View {
    task(id: productID, priority: priority) {
      await action(.loading); await action(.success(await StoreKit.Transaction.currentEntitlement(for: productID)))
      for await change in StoreKit.Transaction.updates where change.unsafePayloadValue.productID == productID { await action(.success(await StoreKit.Transaction.currentEntitlement(for: productID))) }
    }
  }
  public func subscriptionStatusTask(for groupID: String, priority: TaskPriority = .medium, action: @escaping @MainActor @Sendable (EntitlementTaskState<[Product.SubscriptionInfo.Status]>) async -> Void) -> some View {
    task(id: groupID, priority: priority) {
      func tell() async { do { await action(.success(try await Product.SubscriptionInfo.status(for: groupID))) } catch { await action(.failure(error)) } }
      // Apps rely on `onAppear` of the views around this one having run before, also where tasks start at once.
      await Task.yield()
      await action(.loading); await tell()
      for await change in StoreKit.Transaction.updates where change.unsafePayloadValue.subscriptionGroupID == groupID { await tell() }
    }
  }
}
private func load(_ id: Product.ID) async -> Product.TaskState { do { return try await Product.products(for: [id]).first.map { .success($0) } ?? .unavailable } catch { return .failure(error) } }

// MARK: ProductView

@preconcurrency @MainActor public struct ProductViewStyleConfiguration {
  public let state: Product.TaskState, icon: AnyView, hasCurrentEntitlement: Bool
  let handlers: PurchaseHandlers
  public var product: Product? { state.product }
  public func purchase() { if let product { Task { await buy(product, handlers) } } }
}
@MainActor @preconcurrency public protocol ProductViewStyle {
  associatedtype Body: View
  typealias Configuration = ProductViewStyleConfiguration
  @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticProductViewStyle: ProductViewStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { ProductRow(configuration: configuration, size: .regular) } }
public struct CompactProductViewStyle: ProductViewStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { ProductRow(configuration: configuration, size: .compact) } }
public struct RegularProductViewStyle: ProductViewStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { ProductRow(configuration: configuration, size: .regular) } }
public struct LargeProductViewStyle: ProductViewStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { ProductRow(configuration: configuration, size: .large) } }
extension ProductViewStyle where Self == AutomaticProductViewStyle { public static var automatic: Self { .init() } }
extension ProductViewStyle where Self == CompactProductViewStyle { public static var compact: Self { .init() } }
extension ProductViewStyle where Self == RegularProductViewStyle { public static var regular: Self { .init() } }
extension ProductViewStyle where Self == LargeProductViewStyle { public static var large: Self { .init() } }
struct AnyProductStyle: @unchecked Sendable { let make: @MainActor (ProductViewStyleConfiguration) -> AnyView }
private struct ProductStyleKey: EnvironmentKey { static let defaultValue: AnyProductStyle? = nil }
extension EnvironmentValues { var productStyle: AnyProductStyle? { get { self[ProductStyleKey.self] } set { self[ProductStyleKey.self] = newValue } } }
extension View {
  public func productViewStyle(_ style: some ProductViewStyle) -> some View { environment(\.productStyle, AnyProductStyle { AnyView(style.makeBody(configuration: $0)) }) }
  public func productDescription(_ visibility: Visibility) -> some View { environment(\.hidesProductDescription, visibility == .hidden) }
}
private struct HidesDescriptionKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var hidesProductDescription: Bool { get { self[HidesDescriptionKey.self] } set { self[HidesDescriptionKey.self] = newValue } } }

private struct ProductRow: View {
  enum Size { case compact, regular, large }
  let configuration: ProductViewStyleConfiguration, size: Size
  @Environment(\.hidesProductDescription) private var hidesDescription
  var body: some View {
    switch configuration.state {
    case .loading: ProgressView()
    case .unavailable, .failure: Text("Unavailable").foregroundStyle(.secondary)
    case .success(let product):
      if size == .large {
        VStack(spacing: 12) { configuration.icon; VStack(spacing: 4) { texts(product, .center) }; button(product) }
      } else {
        HStack(spacing: 12) { configuration.icon; VStack(alignment: .leading, spacing: 2) { texts(product, .leading) }; Spacer(minLength: 8); button(product) }
      }
    }
  }
  @ViewBuilder private func texts(_ product: Product, _ alignment: TextAlignment) -> some View {
    Text(product.displayName).font(size == .large ? .title2.bold() : .headline).multilineTextAlignment(alignment)
    if size != .compact, !hidesDescription { Text(product.description).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(alignment) }
  }
  private func button(_ product: Product) -> some View {
    Button { configuration.purchase() } label: { Text(product.displayPrice).fontWeight(.semibold) }.buttonStyle(.bordered).buttonBorderShape(.capsule)
  }
}

public struct ProductView<Icon: View, PlaceholderIcon: View>: View {
  private enum Source { case id(Product.ID), product(Product), configuration(ProductViewStyleConfiguration) }
  private let source: Source, icon: () -> AnyView, placeholder: AnyView
  @State private var loaded = Product.TaskState.loading
  @Environment(\.purchaseHandlers) private var handlers
  @Environment(\.productStyle) private var style
  private init(_ source: Source, _ icon: @escaping () -> AnyView, _ placeholder: AnyView) { self.source = source; self.icon = icon; self.placeholder = placeholder }
  public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping () -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(.id(id), { AnyView(icon()) }, AnyView(placeholderIcon())) }
  public var body: some View {
    switch source {
    case .configuration(let configuration): ProductRow(configuration: configuration, size: .regular)
    case .product(let product): styled(.success(product))
    case .id(let id): styled(loaded).task(id: id) { loaded = await load(id) }
    }
  }
  private func styled(_ state: Product.TaskState) -> AnyView {
    let configuration = ProductViewStyleConfiguration(state: state, icon: state.product == nil ? placeholder : icon(), hasCurrentEntitlement: false, handlers: handlers)
    return style?.make(configuration) ?? AnyView(ProductRow(configuration: configuration, size: .regular))
  }
}
extension ProductView where PlaceholderIcon == EmptyView {
  public init(_ product: Product, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping () -> Icon) { self.init(.product(product), { AnyView(icon()) }, AnyView(EmptyView())) }
  public init(id: Product.ID, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping () -> Icon) { self.init(.id(id), { AnyView(icon()) }, AnyView(EmptyView())) }
}
extension ProductView where Icon == EmptyView, PlaceholderIcon == EmptyView {
  public init(_ product: Product, prefersPromotionalIcon: Bool = false) { self.init(.product(product), { AnyView(EmptyView()) }, AnyView(EmptyView())) }
  public init(id: Product.ID, prefersPromotionalIcon: Bool = false) { self.init(.id(id), { AnyView(EmptyView()) }, AnyView(EmptyView())) }
  /// The normal look, for a style that only changes some of the states.
  public init(_ configuration: ProductViewStyleConfiguration) { self.init(.configuration(configuration), { AnyView(EmptyView()) }, AnyView(EmptyView())) }
}

// MARK: StoreView

public struct StoreView<Icon: View, PlaceholderIcon: View>: View {
  private let ids: [Product.ID], icon: (Product) -> Icon, placeholder: PlaceholderIcon
  @State private var products: [Product]?
  public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.ids = Array(ids); self.icon = icon; placeholder = placeholderIcon() }
  public init(products: some Collection<Product>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon, @ViewBuilder placeholderIcon: () -> PlaceholderIcon) { self.init(ids: products.map(\.id), icon: icon, placeholderIcon: placeholderIcon); _products = State(initialValue: Array(products)) }
  public var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        if let products {
          if products.isEmpty { Text("Store Unavailable").font(.title2.bold()); Text("No in-app purchases are available.").foregroundStyle(.secondary) }
          ForEach(products) { product in ProductView(product) { icon(product) } }
        } else { ProgressView() }
      }
      .padding()
    }
    .task(id: ids) { if products == nil { let found = (try? await Product.products(for: ids)) ?? []; products = ids.compactMap { id in found.first { $0.id == id } } } }
  }
}
extension StoreView where PlaceholderIcon == EmptyView {
  public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false, @ViewBuilder icon: @escaping (Product) -> Icon) { self.init(ids: ids, icon: icon) { EmptyView() } }
}
extension StoreView where Icon == EmptyView, PlaceholderIcon == EmptyView {
  public init(ids: some Collection<Product.ID>, prefersPromotionalIcon: Bool = false) { self.init(ids: ids, icon: { _ in EmptyView() }) { EmptyView() } }
  public init(products: some Collection<Product>, prefersPromotionalIcon: Bool = false) { self.init(products: products, icon: { _ in EmptyView() }) { EmptyView() } }
}

// MARK: SubscriptionStoreView

public struct AutomaticSubscriptionStoreMarketingContent: View {
  public init() {}
  public var body: some View { Text(Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "").font(.title.bold()) }
}
@MainActor @preconcurrency public protocol StoreContent { associatedtype Body: View; @ViewBuilder var body: Body { get } }
@resultBuilder public enum StoreContentBuilder {
  public static func buildExpression<Content: StoreContent>(_ content: Content) -> Content { content }
  public static func buildBlock<Content: StoreContent>(_ content: Content) -> Content { content }
  public static func buildPartialBlock<Content: StoreContent>(first: Content) -> Content { first }
  public static func buildPartialBlock<A: StoreContent, B: StoreContent>(accumulated: A, next: B) -> StoreContentPair<A, B> { .init(a: accumulated, b: next) }
}
public struct StoreContentPair<A: StoreContent, B: StoreContent>: StoreContent { let a: A, b: B; public var body: some View { a.body; b.body } }
public struct SubscriptionStoreContentView<Content: StoreContent>: View { let content: Content; public var body: some View { VStack(spacing: 16) { content.body } } }
public struct SubscriptionOptionGroup<Label: View, MarketingContent: View>: StoreContent {
  let label: Label, marketing: MarketingContent
  public init(isIncluded: @escaping (Product) -> Bool = { _ in true }, @ViewBuilder label: () -> Label, @ViewBuilder marketingContent: () -> MarketingContent) { self.label = label(); marketing = marketingContent() }
  public var body: some View { label; marketing }
}

public struct SubscriptionStoreView<Content: View>: View {
  private enum Source: Hashable { case ids([Product.ID]), group(String) }
  private let source: Source, content: Content
  @State private var products: [Product]?
  @State private var chosen: Product.ID?
  @Environment(\.purchaseHandlers) private var handlers
  @Environment(\.subscriptionStoreLook) private var look
  private init(_ source: Source, _ products: [Product]?, _ content: Content) { self.source = source; self.content = content; _products = State(initialValue: products) }
  public init(productIDs: some Collection<Product.ID>, @ViewBuilder marketingContent: () -> Content) { self.init(.ids(Array(productIDs)), nil, marketingContent()) }
  public init(subscriptions: some Collection<Product>, @ViewBuilder marketingContent: () -> Content) { self.init(.ids(subscriptions.map(\.id)), Array(subscriptions), marketingContent()) }
  public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all, @ViewBuilder marketingContent: () -> Content) { self.init(.group(groupID), nil, marketingContent()) }
  public init<C: StoreContent>(productIDs: some Collection<Product.ID>, @StoreContentBuilder content: () -> C) where Content == SubscriptionStoreContentView<C> { self.init(.ids(Array(productIDs)), nil, .init(content: content())) }
  public init<C: StoreContent>(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all, @StoreContentBuilder content: () -> C) where Content == SubscriptionStoreContentView<C> { self.init(.group(groupID), nil, .init(content: content())) }

  public var body: some View {
    VStack(spacing: 0) {
      ScrollView { content.frame(maxWidth: .infinity).padding() }
        ._showsContainerBackgrounds(for: [.subscriptionStoreHeader, .subscriptionStore])
      VStack(spacing: 12) {
        if let products {
          if products.isEmpty { Text("Subscription Unavailable").font(.headline); Text("The subscription is unavailable in the current storefront.").font(.subheadline).foregroundStyle(.secondary) }
          ForEach(products) { product in
            Button { chosen = product.id } label: {
              HStack {
                if let icon = look.icon, let info = product.subscription { icon(product, info) }
                VStack(alignment: .leading, spacing: 2) { Text(product.displayName).font(.headline); Text(price(product)).font(.subheadline).foregroundStyle(.secondary) }
                Spacer(); Image(systemName: product.id == chosen ? "checkmark.circle.fill" : "circle").foregroundStyle(product.id == chosen ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
              }
              .padding().background { look.item ?? AnyView(RoundedRectangle(cornerRadius: 12).fill(Color(white: 0.5, opacity: 0.12))) }
            }
            .buttonStyle(.plain)
          }
          if let product = products.first(where: { $0.id == chosen }) {
            Button { Task { await buy(product, handlers) } } label: { label(product).frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.borderedProminent)
          }
        } else { ProgressView() }
      }
      .padding()
    }
    ._showsContainerBackgrounds(for: [.subscriptionStoreFullHeight])
    .task(id: source) {
      if products == nil {
        switch source {
        case .ids(let ids): products = ((try? await Product.products(for: ids)) ?? []).filter { $0.subscription != nil }
        case .group(let id): products = Product.simulatorSubscriptions(in: id)
        }
      }
      if chosen == nil { chosen = products?.first?.id }
    }
  }
  @ViewBuilder private func label(_ product: Product) -> some View {
    let main = Text(look.label.shows == "displayName" ? product.displayName : look.label.shows == "price" ? price(product) : "Subscribe").fontWeight(.semibold)
    if look.label.lines == 2 { VStack(spacing: 2) { main; Text(look.label.shows == "price" ? product.displayName : price(product)).font(.caption) } } else { main }
  }
  private func price(_ product: Product) -> String {
    guard let period = product.subscription?.subscriptionPeriod else { return product.displayPrice }
    let unit = switch period.unit { case .day: "day"; case .week: "week"; case .month: "month"; case .year: "year" }
    return period.value == 1 ? "\(product.displayPrice)/\(unit)" : "\(product.displayPrice) every \(period.value) \(unit)s"
  }
}
extension SubscriptionStoreView where Content == AutomaticSubscriptionStoreMarketingContent {
  public init(productIDs: some Collection<Product.ID>) { self.init(productIDs: productIDs) { AutomaticSubscriptionStoreMarketingContent() } }
  public init(subscriptions: some Collection<Product>) { self.init(subscriptions: subscriptions) { AutomaticSubscriptionStoreMarketingContent() } }
  public init(groupID: String, visibleRelationships: Product.SubscriptionRelationship = .all) { self.init(groupID: groupID) { AutomaticSubscriptionStoreMarketingContent() } }
}
extension Product { public struct SubscriptionRelationship: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
  public static let upgrade = Self(rawValue: 1), crossgrade = Self(rawValue: 2), downgrade = Self(rawValue: 4), current = Self(rawValue: 8), all = Self(rawValue: 15) } }

// Changes of Apple's look, which these views don't follow
public struct StoreButtonKind: Hashable, Sendable { let name: String; public static let cancellation = Self(name: "cancellation"), restorePurchases = Self(name: "restore"), policies = Self(name: "policies"), redeemCode = Self(name: "redeem"), signIn = Self(name: "signIn") }
public struct SubscriptionStoreControlStyleKind: Hashable, Sendable { let name: String
  public static let automatic = Self(name: "automatic"), buttons = Self(name: "buttons"), picker = Self(name: "picker"), prominentPicker = Self(name: "prominentPicker"), compactPicker = Self(name: "compactPicker"), pagedPicker = Self(name: "pagedPicker"), pagedProminentPicker = Self(name: "pagedProminentPicker") }
public struct SubscriptionStoreButtonLabel: Hashable, Sendable {
  var shows = "action", lines = 1
  public static let automatic = Self(), action = Self(), displayName = Self(shows: "displayName"), price = Self(shows: "price"), singleLine = Self(), multiline = Self(lines: 2)
  public var multiline: Self { Self(shows: shows, lines: 2) }
  public var singleLine: Self { Self(shows: shows) }
  public var displayName: Self { Self(shows: "displayName", lines: lines) }
  public var price: Self { Self(shows: "price", lines: lines) }
  public var action: Self { Self(shows: "action", lines: lines) }
}
struct SubscriptionStoreLook {
  var label = SubscriptionStoreButtonLabel.automatic, icon: ((Product, Product.SubscriptionInfo) -> AnyView)?, item: AnyView?
  struct Key: EnvironmentKey { nonisolated(unsafe) static let defaultValue = SubscriptionStoreLook() }
}
extension EnvironmentValues { var subscriptionStoreLook: SubscriptionStoreLook { get { self[SubscriptionStoreLook.Key.self] } set { self[SubscriptionStoreLook.Key.self] = newValue } } }
public enum SubscriptionStorePolicyKind: Hashable, Sendable { case privacyPolicy, termsOfService }
extension View {
  public func storeButton(_ visibility: Visibility, for buttons: StoreButtonKind...) -> some View { self }
  public func subscriptionStoreControlStyle(_ style: SubscriptionStoreControlStyleKind) -> some View { self }
  public func subscriptionStoreButtonLabel(_ label: SubscriptionStoreButtonLabel) -> some View { transformEnvironment(\.subscriptionStoreLook) { $0.label = label } }
  public func subscriptionStoreControlIcon(@ViewBuilder icon: @escaping (Product, Product.SubscriptionInfo) -> some View) -> some View { transformEnvironment(\.subscriptionStoreLook) { $0.icon = { AnyView(icon($0, $1)) } } }
  public func subscriptionStoreControlBackground(_ style: some ShapeStyle) -> some View { self }
  public func subscriptionStorePickerItemBackground(_ style: some ShapeStyle) -> some View { subscriptionStorePickerItemBackground(style, in: RoundedRectangle(cornerRadius: 12)) }
  public func subscriptionStorePickerItemBackground(_ style: some ShapeStyle, in shape: some Shape) -> some View { let item = AnyView(shape.fill(style)); return transformEnvironment(\.subscriptionStoreLook) { $0.item = item } }
  public func subscriptionStorePolicyDestination(url: URL, for button: SubscriptionStorePolicyKind) -> some View { self }
  public func subscriptionStorePolicyForegroundStyle(_ style: some ShapeStyle) -> some View { self }
  public func subscriptionStoreSignInAction(_ action: (() -> Void)?) -> some View { self }
}
