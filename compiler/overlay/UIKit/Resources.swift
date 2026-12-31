// The names Xcode makes for the images and colors of asset catalogs, as in UIImage(resource: .logo).
@_exported @_spi(Host) import DeveloperToolsSupport

extension UIImage {
  public convenience init(resource: ImageResource) { self.init(named: resource.name, in: resource.bundle, compatibleWith: nil)! }
}
extension UIColor {
  public convenience init(resource: ColorResource) { self.init(named: resource.name, in: resource.bundle, compatibleWith: nil)! }
}
