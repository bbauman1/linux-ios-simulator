// Apple Pay's and Wallet's buttons. Paying and adding passes fail, see PassKit.swift.
@_exported import PassKit
@_exported import SwiftUI

public struct PayWithApplePayButtonLabel: Hashable, Sendable {
  let before: String
  init(_ before: String) { self.before = before }
  public static let plain = Self(""), buy = Self("Buy with"), setUp = Self("Set up"), inStore = Self("Pay with"), donate = Self("Donate with"), checkout = Self("Check out with")
  public static let book = Self("Book with"), subscribe = Self("Subscribe with"), reload = Self("Reload with"), addMoney = Self("Add Money with"), topUp = Self("Top Up with")
  public static let order = Self("Order with"), rent = Self("Rent with"), support = Self("Support with"), contribute = Self("Contribute with"), tip = Self("Tip with"), `continue` = Self("Continue with")
}
public struct PayWithApplePayButtonStyle: Hashable, Sendable {
  enum Look { case automatic, black, white, whiteOutline }
  let look: Look
  public static let automatic = Self(look: .automatic), black = Self(look: .black), white = Self(look: .white), whiteOutline = Self(look: .whiteOutline)
}
public struct AddPassToWalletButtonStyle: Hashable, Sendable {
  let hasOutline: Bool
  public static let black = Self(hasOutline: false), blackOutline = Self(hasOutline: true)
}

private struct PayStyleKey: EnvironmentKey { static let defaultValue = PayWithApplePayButtonStyle.automatic }
private struct PassStyleKey: EnvironmentKey { static let defaultValue = AddPassToWalletButtonStyle.black }
extension EnvironmentValues {
  fileprivate var payStyle: PayWithApplePayButtonStyle { get { self[PayStyleKey.self] } set { self[PayStyleKey.self] = newValue } }
  fileprivate var passStyle: AddPassToWalletButtonStyle { get { self[PassStyleKey.self] } set { self[PassStyleKey.self] = newValue } }
}
extension View {
  public func payWithApplePayButtonStyle(_ style: PayWithApplePayButtonStyle) -> some View { environment(\.payStyle, style) }
  public func addPassToWalletButtonStyle(_ style: AddPassToWalletButtonStyle) -> some View { environment(\.passStyle, style) }
}

/// The shape and colors that both buttons share
private struct WalletButton<Label: View>: View {
  let isBlack: Bool, hasOutline: Bool, action: () -> Void
  @ViewBuilder let label: Label
  var body: some View {
    Button(action: action) {
      label.lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(isBlack ? Color.white : .black).padding(.horizontal, 12)
        .frame(minWidth: 100, maxWidth: .infinity, minHeight: 30, maxHeight: .infinity)
        .background(isBlack ? Color.black : .white, in: RoundedRectangle(cornerRadius: 4))
        .overlay { if hasOutline { RoundedRectangle(cornerRadius: 4).strokeBorder(isBlack ? Color.white : .black, lineWidth: 1) } }
    }
    .buttonStyle(.plain)
  }
}

public struct PayWithApplePayButton<Fallback: View>: View {
  private let label: PayWithApplePayButtonLabel, action: () -> Void
  @Environment(\.payStyle) private var style
  @Environment(\.colorScheme) private var scheme
  public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void, @ViewBuilder fallback: () -> Fallback) { self.label = label; self.action = action }
  public init(_ label: PayWithApplePayButtonLabel = .plain, action: @escaping () -> Void) where Fallback == EmptyView { self.label = label; self.action = action }
  public var body: some View {
    WalletButton(isBlack: style.look == .black || (style.look == .automatic && scheme == .light), hasOutline: style.look == .whiteOutline, action: action) {
      Text(verbatim: label.before.isEmpty ? "Pay" : label.before + " Pay").font(.system(size: 19, weight: .medium))
    }
  }
}

public struct AddPassToWalletButton<Fallback: View>: View {
  private let onCompletion: (Bool) -> Void
  @Environment(\.passStyle) private var style
  public init(_ passes: [PKPass], onCompletion: @escaping (Bool) -> Void, @ViewBuilder fallback: () -> Fallback) { self.onCompletion = onCompletion }
  public init(_ passes: [PKPass], onCompletion: @escaping (Bool) -> Void) where Fallback == EmptyView { self.onCompletion = onCompletion }
  public var body: some View {
    WalletButton(isBlack: true, hasOutline: style.hasOutline, action: { onCompletion(false) }) {
      Label { Text(verbatim: "Add to Apple Wallet") } icon: { Image(systemName: "wallet.pass.fill") }.font(.system(size: 17, weight: .medium))
    }
  }
}
