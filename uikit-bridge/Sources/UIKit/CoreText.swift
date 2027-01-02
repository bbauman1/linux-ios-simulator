// UIKit's fonts, colors and paragraph styles as CoreText takes them.
import CoreGraphics
import CoreText
import Foundation

extension UIFont: _CTFontConvertible {
    public var _ctFont: CTFont { CTFont._sim(retaining: _simRef) }
    /// What the rewriter puts in place of `as UIFont`.
    public var _uiFont: UIFont { self }
}
extension CTFont {
    public var _uiFont: UIFont { UIFont._sim(_simRef) }
    /// A UIFontDescriptor and a CTFontDescriptor are one class at Apple.
    public convenience init(_ descriptor: UIFontDescriptor, size: CGFloat) { self.init(_same: UIFont(descriptor: descriptor, size: size)._ctFont) }
}
extension ScopedAttributeContainer where S == AttributeScopes.UIKitAttributes {
    /// `attributes.uiKit.font = font` takes a CTFont as well.
    @_disfavoredOverload public subscript(dynamicMember path: KeyPath<S, S.FontAttribute>) -> CTFont? {
        get { let font: UIFont? = self[dynamicMember: path]; return font?._ctFont }
        set { let font: UIFont? = newValue?._uiFont; self[dynamicMember: path] = font }
    }
}
/// What the rewriter puts in place of `as? UIFont`.
public func _readFont(_ value: Any?) -> UIFont? { value as? UIFont ?? (value as? CTFont)?._uiFont }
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

// A new CTFont goes where a UIFont is expected, as on iOS.
@_disfavoredOverload public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> UIFont { (CTFontCreateWithName(name, size, matrix) as CTFont)._uiFont }
@_disfavoredOverload public func CTFontCreateWithFontDescriptor(_ descriptor: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> UIFont { (CTFontCreateWithFontDescriptor(descriptor, size, matrix) as CTFont)._uiFont }
@_disfavoredOverload public func CTFontCreateWithGraphicsFont(_ font: CGFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ attributes: CTFontDescriptor?) -> UIFont { (CTFontCreateWithGraphicsFont(font, size, matrix, attributes) as CTFont)._uiFont }
// A UIFont goes where a CTFont is expected, as on iOS.
public func CTFontGetAscent(_ font: UIFont) -> CGFloat { CTFontGetAscent(font._ctFont) }
public func CTFontGetDescent(_ font: UIFont) -> CGFloat { CTFontGetDescent(font._ctFont) }
public func CTFontGetLeading(_ font: UIFont) -> CGFloat { CTFontGetLeading(font._ctFont) }
public func CTFontGetSize(_ font: UIFont) -> CGFloat { CTFontGetSize(font._ctFont) }
public func CTFontGetSymbolicTraits(_ font: UIFont) -> CTFontSymbolicTraits { CTFontGetSymbolicTraits(font._ctFont) }
public func CTFontGetGlyphsForCharacters(_ font: UIFont, _ characters: UnsafePointer<UniChar>, _ glyphs: UnsafeMutablePointer<CGGlyph>, _ count: CFIndex) -> Bool { CTFontGetGlyphsForCharacters(font._ctFont, characters, glyphs, count) }
@discardableResult public func CTFontGetAdvancesForGlyphs(_ font: UIFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ advances: UnsafeMutablePointer<CGSize>?, _ count: CFIndex) -> Double { CTFontGetAdvancesForGlyphs(font._ctFont, orientation, glyphs, advances, count) }
@discardableResult public func CTFontGetBoundingRectsForGlyphs(_ font: UIFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ rects: UnsafeMutablePointer<CGRect>?, _ count: CFIndex) -> CGRect { CTFontGetBoundingRectsForGlyphs(font._ctFont, orientation, glyphs, rects, count) }
public func CTFontCreatePathForGlyph(_ font: UIFont, _ glyph: CGGlyph, _ matrix: UnsafePointer<CGAffineTransform>?) -> CGPath? { CTFontCreatePathForGlyph(font._ctFont, glyph, matrix) }
public func CTFontDrawGlyphs(_ font: UIFont, _ glyphs: UnsafePointer<CGGlyph>, _ positions: UnsafePointer<CGPoint>, _ count: Int, _ context: CGContext) { CTFontDrawGlyphs(font._ctFont, glyphs, positions, count, context) }
