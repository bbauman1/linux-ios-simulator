// The types of #colorLiteral and #imageLiteral, whose initializers apps also call by name

public typealias _ColorLiteralType = UIColor
public typealias _ImageLiteralType = UIImage
extension UIColor: _ExpressibleByColorLiteral {
  @nonobjc public required convenience init(_colorLiteralRed red: Float, green: Float, blue: Float, alpha: Float) {
    self.init(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha))
  }
}
extension UIImage: _ExpressibleByImageLiteral {
  private convenience init!(named name: String, orStop: Void) { self.init(named: name) }
  /// Stops the app when there is no such image.
  public required convenience init(imageLiteralResourceName name: String) { self.init(named: name, orStop: ()) }
}
