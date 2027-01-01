// Objective-C code makes payments with class methods, which Swift has as initializers.
import Foundation

extension SKPayment {
  @objc(paymentWithProduct:) public class func _payment(_ product: SKProduct) -> Self {
    unsafeDowncast(self is SKMutablePayment.Type ? SKMutablePayment(product: product) : SKPayment(product: product), to: self)
  }
  /// Apple deprecated this in iOS 5, because it can't ask the shop about the product.
  @objc(paymentWithProductIdentifier:) public class func _payment(named identifier: String) -> Self {
    let product = SKProduct(); product.setValue(identifier, forKey: "productIdentifier"); return _payment(product)
  }
}
extension SKStoreReviewController { @objc(requestReviewInScene:) public class func _review(in scene: AnyObject) { requestReview(in: scene) } }
