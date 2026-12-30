@_exported import StoreKit
@_exported import UIKit

// An app's page in the App Store. There is no store here, so it never loads, as in Apple's simulator, and says so if it is shown anyway.

public let SKStoreProductParameterITunesItemIdentifier = "id", SKStoreProductParameterProductIdentifier = "productIdentifier"
public let SKStoreProductParameterAffiliateToken = "at", SKStoreProductParameterCampaignToken = "ct", SKStoreProductParameterProviderToken = "pt"
public let SKStoreProductParameterAdvertisingPartnerToken = "advp", SKStoreProductParameterCustomProductPageIdentifier = "ppid"

@MainActor @preconcurrency public protocol SKStoreProductViewControllerDelegate: NSObjectProtocol {
  func productViewControllerDidFinish(_ viewController: SKStoreProductViewController)
}
extension SKStoreProductViewControllerDelegate { public func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {} }

@preconcurrency @MainActor open class SKStoreProductViewController: UIViewController {
  open weak var delegate: (any SKStoreProductViewControllerDelegate)?
  open func loadProduct(withParameters parameters: [String: Any], completionBlock block: ((Bool, (any Error)?) -> Void)? = nil) {
    DispatchQueue.main.async { MainActor.assumeIsolated { block?(false, SKError(.unknown)) } }
  }
  open func loadProduct(withParameters parameters: [String: Any]) async throws { throw SKError(.unknown) }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    let done = UIButton(type: .system), text = UILabel()
    done.setTitle("Done", for: .normal)
    done.addAction(UIAction { [weak self] _ in
      guard let self else { return }
      if let delegate { delegate.productViewControllerDidFinish(self) } else { dismiss(animated: true) }
    }, for: .touchUpInside)
    text.text = "Cannot Connect to App Store"; text.textColor = .secondaryLabel; text.font = .preferredFont(forTextStyle: .title3)
    for v in [done, text] { v.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(v) }
    NSLayoutConstraint.activate([
      done.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12), done.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
      text.centerXAnchor.constraint(equalTo: view.centerXAnchor), text.centerYAnchor.constraint(equalTo: view.centerYAnchor),
    ])
  }
}
