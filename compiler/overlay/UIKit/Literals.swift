// The types of #colorLiteral and #imageLiteral, and corners with a number for their radius
import Foundation
public typealias _ColorLiteralType = UIColor
public typealias _ImageLiteralType = UIImage
extension UIColor: @retroactive _ExpressibleByColorLiteral {
  @nonobjc public required convenience init(_colorLiteralRed red: Float, green: Float, blue: Float, alpha: Float) {
    self.init(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha))
  }
}
extension UIImage: @retroactive _ExpressibleByImageLiteral {
  private convenience init!(literal name: String) { self.init(named: name) }
  public required convenience init(imageLiteralResourceName name: String) { self.init(literal: name) }
}
extension UICornerRadius: @retroactive ExpressibleByFloatLiteral, @retroactive ExpressibleByIntegerLiteral {
  @nonobjc public required convenience init(floatLiteral value: Double) { self.init(fixedRadius: value) }
  @nonobjc public required convenience init(integerLiteral value: Int) { self.init(fixedRadius: CGFloat(value)) }
}
