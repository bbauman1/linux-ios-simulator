import Foundation
// The types of #colorLiteral and #imageLiteral
public typealias _ColorLiteralType = UIColor
public typealias _ImageLiteralType = UIImage
extension UIColor: _ExpressibleByColorLiteral {}
extension UICornerRadius: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {}
extension UIImage: _ExpressibleByImageLiteral {}

// The names Xcode makes for the images and colors of asset catalogs, as in UIImage(resource: .logo).
#if canImport(DeveloperToolsSupport)
@_exported @_spi(Host) import DeveloperToolsSupport

extension UIImage {
    public convenience init(resource: ImageResource) { self.init(named: resource.name, in: resource.bundle, compatibleWith: nil)! }
}
extension UIColor {
    public convenience init(resource: ColorResource) { self.init(named: resource.name, in: resource.bundle, compatibleWith: nil)! }
}
#endif
