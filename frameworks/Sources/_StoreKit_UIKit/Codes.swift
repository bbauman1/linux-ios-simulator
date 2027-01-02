@_spi(Simulator) import StoreKit
import UIKit

// Redeeming an offer's code, for the codes of the .storekit file

extension AppStore {
  @MainActor public static func presentOfferCodeRedeemSheet(in scene: UIWindowScene) async throws {
    guard let from = scene.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene.windows.first?.rootViewController else { throw StoreKitError.unknown }
    _ = await redeem(from)
  }
  /// Throws userCancelled if the person closes it without a code.
  @MainActor public static func presentOfferCodeRedeemSheet(from controller: UIViewController, options: Set<RedeemOption> = []) async throws -> VerificationResult<Transaction> {
    guard let result = await redeem(controller) else { throw StoreKitError.userCancelled }
    return result
  }
  @MainActor private static func redeem(_ from: UIViewController) async -> VerificationResult<Transaction>? {
    var top = from, message: String?
    while let next = top.presentedViewController { top = next }
    while true {
      enum Answer { case code(SimulatorCode), typed(String), none }
      let answer: Answer = await withCheckedContinuation { next in
        let alert = UIAlertController(title: "Redeem Code", message: message, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "Code"; $0.autocorrectionType = .no; $0.autocapitalizationType = .allCharacters }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in next.resume(returning: .none) })
        alert.addAction(UIAlertAction(title: "Redeem", style: .default) { [unowned alert] _ in next.resume(returning: .typed(alert.textFields?.first?.text ?? "")) })
        for code in SimulatorAppStore.codes { alert.addAction(UIAlertAction(title: "\(code.name), \(code.product.displayName)", style: .default) { _ in next.resume(returning: .code(code)) }) }
        top.present(alert, animated: true)
      }
      switch answer {
      case .none: return nil
      case .code(let code): return SimulatorAppStore.redeem(code)
      case .typed(let text):
        if let code = SimulatorAppStore.codes.first(where: { $0.name.caseInsensitiveCompare(text.trimmingCharacters(in: .whitespaces)) == .orderedSame }) { return SimulatorAppStore.redeem(code) }
        message = "This code isn’t valid."
      }
    }
  }
}
