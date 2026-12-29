import CoreFoundation
import CoreGraphics
import Foundation

public enum CTTextAlignment: UInt8, Sendable { case left, right, center, justified, natural }
public enum CTLineBreakMode: UInt8, Sendable { case byWordWrapping, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle }
public enum CTWritingDirection: Int8, Sendable { case natural = -1, leftToRight, rightToLeft }
public enum CTParagraphStyleSpecifier: UInt32, Sendable {
    case alignment, firstLineHeadIndent, headIndent, tailIndent, tabStops, defaultTabInterval, lineBreakMode, lineHeightMultiple, maximumLineHeight, minimumLineHeight
    case lineSpacing, paragraphSpacing, paragraphSpacingBefore, baseWritingDirection, maximumLineSpacing, minimumLineSpacing, lineSpacingAdjustment, lineBoundsOptions, count
}
public struct CTParagraphStyleSetting {
    public var spec: CTParagraphStyleSpecifier
    public var valueSize: Int
    public var value: UnsafeRawPointer
    public init(spec: CTParagraphStyleSpecifier, valueSize: Int, value: UnsafeRawPointer) { self.spec = spec; self.valueSize = valueSize; self.value = value }
}
/// For the paragraph styles of UIKit.
public protocol _CTParagraphStyleConvertible { var _ctParagraphStyle: CTParagraphStyle { get } }

public final class CTTextTab: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1003 }
    let alignment: CTTextAlignment, location: Double, options: CFDictionary?
    init(_ alignment: CTTextAlignment, _ location: Double, _ options: CFDictionary?) { self.alignment = alignment; self.location = location; self.options = options }
}
public func CTTextTabGetTypeID() -> CFTypeID { CTTextTab._cfTypeID }
public func CTTextTabCreate(_ alignment: CTTextAlignment, _ location: Double, _ options: CFDictionary?) -> CTTextTab { CTTextTab(alignment, location, options) }
public func CTTextTabGetAlignment(_ tab: CTTextTab) -> CTTextAlignment { tab.alignment }
public func CTTextTabGetLocation(_ tab: CTTextTab) -> Double { tab.location }
public func CTTextTabGetOptions(_ tab: CTTextTab) -> CFDictionary? { tab.options }

public final class CTParagraphStyle: NSObject, _CFTyped, _CTParagraphStyleConvertible, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1004 }
    public struct _Values {
        public var alignment = CTTextAlignment.natural, lineBreakMode = CTLineBreakMode.byWordWrapping, direction = CTWritingDirection.natural
        public var tabStops: [(alignment: CTTextAlignment, location: Double)] = (1...12).map { (.left, Double($0) * 28) }
        public var lengths: [CTParagraphStyleSpecifier: CGFloat] = [:]  // the rest, 0 if missing
        public init() {}
        subscript(_ spec: CTParagraphStyleSpecifier) -> CGFloat { lengths[spec] ?? 0 }
    }
    let values: _Values
    public init(_ values: _Values) { self.values = values }
    public var _ctParagraphStyle: CTParagraphStyle { self }
    static let standard = CTParagraphStyle(_Values())
    static let lengths: Set<CTParagraphStyleSpecifier> = [.firstLineHeadIndent, .headIndent, .tailIndent, .defaultTabInterval, .lineHeightMultiple, .maximumLineHeight, .minimumLineHeight,
                                                         .lineSpacing, .paragraphSpacing, .paragraphSpacingBefore, .maximumLineSpacing, .minimumLineSpacing, .lineSpacingAdjustment]
    /// The three names for the space between lines.
    var lineSpacing: CGFloat {
        let wanted = values[.lineSpacing] + values[.lineSpacingAdjustment], most = values[.maximumLineSpacing]
        return max(most > 0 ? min(wanted, most) : wanted, values[.minimumLineSpacing])
    }
}
public func CTParagraphStyleGetTypeID() -> CFTypeID { CTParagraphStyle._cfTypeID }
public func CTParagraphStyleCreate(_ settings: UnsafePointer<CTParagraphStyleSetting>?, _ count: Int) -> CTParagraphStyle {
    var values = CTParagraphStyle._Values()
    for setting in UnsafeBufferPointer(start: settings, count: settings == nil ? 0 : count) {
        switch setting.spec {
        case .alignment: values.alignment = setting.value.load(as: CTTextAlignment.self)
        case .lineBreakMode: values.lineBreakMode = setting.value.load(as: CTLineBreakMode.self)
        case .baseWritingDirection: values.direction = setting.value.load(as: CTWritingDirection.self)
        case .tabStops: values.tabStops = setting.value.load(as: CFArray.self).compactMap { $0 as? CTTextTab }.map { ($0.alignment, $0.location) }
        case let spec where CTParagraphStyle.lengths.contains(spec): values.lengths[spec] = setting.value.load(as: CGFloat.self)
        default: break
        }
    }
    return CTParagraphStyle(values)
}
public func CTParagraphStyleCreateCopy(_ style: CTParagraphStyle) -> CTParagraphStyle { style }
/// Tab stops can't be read this way: the array would belong to nobody.
@discardableResult public func CTParagraphStyleGetValueForSpecifier(_ style: CTParagraphStyle, _ spec: CTParagraphStyleSpecifier, _ size: Int, _ out: UnsafeMutableRawPointer) -> Bool {
    func put<T>(_ value: T) -> Bool {
        guard size >= MemoryLayout<T>.size else { return false }
        out.storeBytes(of: value, as: T.self); return true
    }
    switch spec {
    case .alignment: return put(style.values.alignment)
    case .lineBreakMode: return put(style.values.lineBreakMode)
    case .baseWritingDirection: return put(style.values.direction)
    default: return CTParagraphStyle.lengths.contains(spec) && put(style.values[spec])
    }
}
