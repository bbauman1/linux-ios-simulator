// What uikit-bridge/Sources/UIKit/CoreText.swift needs to know of a UIFont.
#if canImport(CoreText)
import ObjectiveC

extension UIFont {
  /// A font with the renderer's font, which it keeps.
  static func _sim(_ font: UnsafeMutableRawPointer) -> UIFont {
    let s = Selector("simFontWithRenderer:")
    let make = unsafeBitCast(class_getMethodImplementation(object_getClass(UIFont.self), s), to: (@convention(c) (AnyClass, Selector, UnsafeMutableRawPointer) -> Unmanaged<UIFont>).self)
    return make(UIFont.self, s, font).takeUnretainedValue()
  }
  /// The renderer's font.
  public var _simRef: UnsafeMutableRawPointer { perform(Selector("srFont"))!.toOpaque() }
}
#endif
