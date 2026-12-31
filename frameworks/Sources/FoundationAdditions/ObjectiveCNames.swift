@_exported import struct CoreFoundation.AutoreleasingUnsafeMutablePointer
import Foundation

// Names that Apple's Foundation takes from C and Objective-C.
public typealias NSInteger = Int
public typealias NSUInteger = UInt
public let HUGE_VAL = Double.infinity

/// Something whose memory can be given back while nobody uses it. Our NSCache keeps it like any other object.
public protocol NSDiscardableContent: AnyObject {
  func beginContentAccess() -> Bool
  func endContentAccess()
  func discardContentIfPossible()
  func isContentDiscarded() -> Bool
}

extension Progress {
  /// An extension can't add init(), but this answers to the same call.
  public convenience init(_simulator: Void = ()) { self.init(parent: nil, userInfo: nil) }
}

extension URLError.Code {
  /// Every number makes a code on Apple's systems. Foundation for Linux knows only some, and gives nil for others.
  public init(rawValue: Int) { self = URLError.Code(rawValue: rawValue) as URLError.Code? ?? .unknown }
  /// simbuild writes this where an app names the type, because the compiler can't choose between the two there.
  public init(_number: Int) { self = URLError.Code(rawValue: _number) as URLError.Code? ?? .unknown }
}
extension URLError {
  public enum NetworkUnavailableReason: Int, Sendable { case cellular, expensive, constrained }
  /// The simulator's network has no limits, so no request fails for this reason.
  public var networkUnavailableReason: NetworkUnavailableReason? { nil }
}

extension Scanner {
  /// Swift for Linux has this only for a String.
  @available(*, deprecated, renamed: "scanUpToString(_:)")
  @_disfavoredOverload  // for `into: nil`, which fits both
  @discardableResult
  public func scanUpTo(_ string: String, into result: UnsafeMutablePointer<NSString?>?) -> Bool {
    guard let text = scanUpToString(string) else { return false }
    result?.pointee = NSString(string: text)
    return true
  }
  @available(*, deprecated, renamed: "scanString(_:)")
  @_disfavoredOverload  // for `into: nil`, which fits both
  @discardableResult
  public func scanString(_ string: String, into result: UnsafeMutablePointer<NSString?>?) -> Bool {
    guard let text = scanString(string) else { return false }
    result?.pointee = NSString(string: text)
    return true
  }
}

extension CGFloat {
  // Foundation for Linux has only a static one, which hides the free function in an app's extension of CGFloat.
  public func abs(_ x: CGFloat) -> CGFloat { Swift.abs(x) }
}

/// A formatter of the app that reads text its own way. Foundation for Linux has no getObjectValue(_:for:…) to override, so
/// simrewrite turns that override into this.
public protocol _TextReading: Formatter { func _read(_ text: String) -> Any? }
extension Formatter {
  /// What `super.getObjectValue(…)` does in such an override.
  @discardableResult
  public func _readAsSuper(_ object: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for text: String, errorDescription: AutoreleasingUnsafeMutablePointer<NSString?>?) -> Bool {
    let value: AnyObject? = (self as? NumberFormatter)?.number(from: text) ?? (self as? DateFormatter)?.date(from: text).map { $0 as NSDate }
    guard let value else { errorDescription?.pointee = "The value is invalid."; return false }
    object?.pointee = value; return true
  }
  public func _readAsSuper(_ object: AutoreleasingUnsafeMutablePointer<AnyObject?>?, for text: String, range: UnsafeMutablePointer<NSRange>?) throws {
    guard _readAsSuper(object, for: text, errorDescription: nil) else { throw CocoaError(.formatting) }
    range?.pointee = NSRange(location: 0, length: text.utf16.count)
  }
}
extension NumberFormatter {
  /// Reads the number that a text starts with, and tells how far it goes.
  public func getObjectValue(_ object: UnsafeMutablePointer<AnyObject?>?, for text: String, range: UnsafeMutablePointer<NSRange>?) throws {
    let text = range.flatMap { Range($0.pointee, in: text).map { String(text[$0]) } } ?? text
    guard let number = number(from: text) else { throw CocoaError(.formatting) }
    object?.pointee = number
    // Foundation for Linux reads such a start too, but doesn't tell where it ended.
    let point = decimalSeparator ?? ".", signs = [point, groupingSeparator, minusSign, plusSign, exponentSymbol, currencySymbol, percentSymbol, positivePrefix, positiveSuffix, negativePrefix, negativeSuffix].compactMap { $0 }.joined() + " \u{a0}\u{202f}"
    var end = text.startIndex, points = 0
    while end < text.endIndex, text[end].isNumber || signs.contains(text[end]) {
      if String(text[end]) == point { points += 1; if points > 1 { break } }
      end = text.index(after: end)
    }
    range?.pointee.length = text[..<end].utf16.count
  }
}

/// Linux Foundation doesn't know what kind of file one is. UniformTypeIdentifiers tells it from the name, so that is read too.
public func simulatorResourceValues(_ url: URL, _ keys: Set<URLResourceKey>) throws -> URLResourceValues {
  var keys = keys
  if keys.remove(URLResourceKey(rawValue: "NSURLContentTypeKey")) != nil { keys.formUnion([.nameKey, .isDirectoryKey]) }
  return try url.resourceValues(forKeys: keys)
}

extension StringProtocol {
  @_disfavoredOverload public func applyingTransform(_ transform: StringTransform, reverse: Bool) -> String? { NSString(string: String(self)).applyingTransform(transform, reverse: reverse) }
}
extension DispatchWorkItemFlags: @retroactive @unchecked Sendable {}

/// Stands for System's FilePath in `URL(filePath: "…")`, which can fail.
public struct _FilePathText: ExpressibleByStringLiteral { let text: String; public init(stringLiteral text: String) { self.text = text } }
extension URL { @_disfavoredOverload public init?(filePath path: _FilePathText, directoryHint: DirectoryHint = .inferFromPath) { self.init(filePath: path.text, directoryHint: directoryHint) } }
