// The names of Apple's FinanceKitUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FinanceKit
@_exported import SwiftUI

func _missing<T>(_ what: String = #function) -> T { fatalError("FinanceKitUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AddOrderToWalletButton: @unchecked Sendable {
  init() {}
}
public struct AddOrderToWalletButtonStyle: @unchecked Sendable {
  private var _which = ""
  public static var black: AddOrderToWalletButtonStyle { var it = AddOrderToWalletButtonStyle(); it._which = "black"; return it }
  public static var blackOutline: AddOrderToWalletButtonStyle { var it = AddOrderToWalletButtonStyle(); it._which = "blackOutline"; return it }
  init() {}
}
public protocol FinancialConnectionUIExtension {
  associatedtype Body
  var body: Self.Body { get }
}
public protocol FinancialConnectionUIExtensionProviding {
  func authorize(_ a: FinancialConnectionExtensionAuthorizationRequest)
}
extension FinancialConnectionUIExtensionProviding {
  public func authorize(_ a: FinancialConnectionExtensionAuthorizationRequest) {  }
}
public protocol FinancialConnectionUIExtensionScene {
}
public struct FinancialConnectionExtensionAuthorizationRequest: @unchecked Sendable {
  init() {}
  public func complete(authorizationResult: FinancialConnectionExtensionAuthorizationResult) {  }
  public func complete(error: any Error) {  }
}
public struct FinancialConnectionExtensionAuthorizationResult: @unchecked Sendable, Codable {
  init() {}
}
public struct FinancialConnectionUIExtensionAuthorizationScene: @unchecked Sendable {
  init() {}
}
/// The button that opens Apple's list of transactions. There are none here, so it does nothing.
public struct TransactionPicker<Label: View>: View {
  let label: Label
  public init(selection: Binding<[FinanceKit.Transaction]>, @ViewBuilder label: () -> Label) { self.label = label() }
  public var body: some View { Button {} label: { label } }
}
extension View {
  @MainActor @preconcurrency public func transactionPicker(isPresented: Binding<Bool>, selection: Binding<[FinanceKit.Transaction]>) -> some View { _closesAtOnce(isPresented, "transactionPicker: there are no transactions") }
  @MainActor @preconcurrency public func addOrderToWalletButtonStyle(_ style: AddOrderToWalletButtonStyle) -> some View { self }
}
// typealias FinancialConnectionExtensionAuthorizationParams
