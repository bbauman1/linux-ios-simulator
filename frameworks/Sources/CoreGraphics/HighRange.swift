// Names for images brighter than white (HDR). Everything here is drawn with 8 bits for each component, so they say no.
public enum CGImagePixelFormatInfo: UInt32, Sendable, CaseIterable { case packed = 0, RGB555 = 0x10000, RGB565 = 0x20000, RGB101010 = 0x30000, RGBCIF10 = 0x40000; public static let mask: UInt32 = 0xF0000 }
public func CGColorSpaceUsesITUR_2100TF(_ space: CGColorSpace) -> Bool { false }
public func CGColorSpaceUsesExtendedRange(_ space: CGColorSpace) -> Bool { false }
extension CGContext {
    @discardableResult public func setEDRTargetHeadroom(_ headroom: Float) -> Bool { false }
}
