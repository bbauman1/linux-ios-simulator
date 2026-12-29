// UIKit's fonts, colors and paragraph styles as CoreText takes them.
import CoreGraphics
import CoreText
import Foundation

extension UIFont: _CTFontConvertible { public var _ctFont: CTFont { CTFont._sim(retaining: _simRef) } }
extension UIColor: _CGColorConvertible { public var _cgColor: CGColor { cgColor } }
extension NSParagraphStyle: _CTParagraphStyleConvertible {
    public var _ctParagraphStyle: CTParagraphStyle {
        func side(_ a: NSTextAlignment) -> CTTextAlignment { switch a { case .left: .left; case .center: .center; case .right: .right; case .justified: .justified; default: .natural } }
        var v = CTParagraphStyle._Values()
        v.alignment = side(alignment)
        v.lineBreakMode = CTLineBreakMode(rawValue: UInt8(lineBreakMode.rawValue)) ?? .byWordWrapping
        v.direction = CTWritingDirection(rawValue: Int8(baseWritingDirection.rawValue)) ?? .natural
        v.tabStops = tabStops.map { (side($0.alignment), Double($0.location)) }
        v.lengths = [.firstLineHeadIndent: firstLineHeadIndent, .headIndent: headIndent, .tailIndent: tailIndent, .defaultTabInterval: defaultTabInterval, .lineHeightMultiple: lineHeightMultiple,
                     .maximumLineHeight: maximumLineHeight, .minimumLineHeight: minimumLineHeight, .lineSpacingAdjustment: lineSpacing, .paragraphSpacing: paragraphSpacing, .paragraphSpacingBefore: paragraphSpacingBefore]
        return CTParagraphStyle(v)
    }
}
extension UIFontDescriptor.FeatureKey {
    public static var type: Self { featureIdentifier }
    public static var selector: Self { typeIdentifier }
}
