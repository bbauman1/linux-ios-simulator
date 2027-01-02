import UIKit
import CoreImage

extension UIImage {
  // UIKit has the forms without async.
  public func byPreparingForDisplay() async -> UIImage? { self }
  public func byPreparingThumbnail(ofSize size: CGSize) async -> UIImage? { preparingThumbnail(of: size) }
  /// Drawn right away. `ciImage` is always nil, as for images that have a cgImage on iOS.
  public convenience init(ciImage: CIImage, scale: CGFloat = 1, orientation: UIImage.Orientation = .up) {
    let area = ciImage.extent.isInfinite ? CGRect(x: 0, y: 0, width: 1, height: 1) : ciImage.extent
    let empty = { UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }.cgImage! }
    self.init(cgImage: CIContext().createCGImage(ciImage, from: area) ?? empty(), scale: scale, orientation: orientation)
  }
  public var ciImage: CIImage? { nil }
}
extension CIImage {
  public convenience init?(image: UIImage, options: [CIImageOption: Any]? = nil) {
    guard let picture = image.cgImage else { return nil }
    self.init(cgImage: picture, options: options)
  }
}
extension CIColor { public convenience init(color: UIColor) { self.init(cgColor: color.cgColor) } }
extension UIColor {
  public convenience init(ciColor: CIColor) { self.init(red: ciColor.red, green: ciColor.green, blue: ciColor.blue, alpha: ciColor.alpha) }
  public var ciColor: CIColor { CIColor(color: self) }
}
