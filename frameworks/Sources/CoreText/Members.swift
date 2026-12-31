// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreGraphics
import Foundation
import CoreFoundation
import FoundationAdditions

extension CTFontUIFontType {
}
extension CTFontTableOptions {
  public static let excludeSynthetic = CTFontTableOptions(rawValue: 1 << 0)
}
extension CTFontOrientation {
  public static var kCTFontDefaultOrientation: CTFontOrientation { .`default` }
  public static var kCTFontHorizontalOrientation: CTFontOrientation { .`default` }
  public static var kCTFontVerticalOrientation: CTFontOrientation { .`default` }
}
extension CTFontSymbolicTraits {
  public static let traitComposite = CTFontSymbolicTraits(rawValue: 1 << 8)
  public static let traitClassMask = CTFontSymbolicTraits(rawValue: 1 << 9)
  public static let expandedTrait = CTFontSymbolicTraits(rawValue: 1 << 12)
  public static let condensedTrait = CTFontSymbolicTraits(rawValue: 1 << 13)
  public static let verticalTrait = CTFontSymbolicTraits(rawValue: 1 << 15)
  public static let uiOptimizedTrait = CTFontSymbolicTraits(rawValue: 1 << 16)
  public static let compositeTrait = CTFontSymbolicTraits(rawValue: 1 << 18)
  public static let classMaskTrait = CTFontSymbolicTraits(rawValue: 1 << 19)
}
extension CTTextAlignment {
  public static var kCTLeftTextAlignment: CTTextAlignment { .left }
  public static var kCTRightTextAlignment: CTTextAlignment { .left }
  public static var kCTCenterTextAlignment: CTTextAlignment { .left }
  public static var kCTJustifiedTextAlignment: CTTextAlignment { .left }
  public static var kCTNaturalTextAlignment: CTTextAlignment { .left }
}
extension CTUnderlineStyleModifiers {
  public static let patternSolid = CTUnderlineStyleModifiers(rawValue: 1 << 0)
}
extension JustPCAction {
}
extension JustWidthDeltaGroup {
}
extension KernVersion0SubtableHeader {
}
extension MorxChain {
}
extension MorxSpecificSubtable {
}
