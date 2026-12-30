import Foundation

// Names that exist only in Swift. The overlay for our own compiler uses this file too.

extension UIWindow.Level {
    public static func + (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue + b) }
    public static func - (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue - b) }
    public static func += (a: inout Self, b: CGFloat) { a = a + b }
    public static func -= (a: inout Self, b: CGFloat) { a = a - b }
}
extension NSTextAttachment {
    /// The character that stands for an attachment in text
    public static var character: Int { 0xFFFC }
}
