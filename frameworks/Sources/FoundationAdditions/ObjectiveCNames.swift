import Foundation

// Names that Apple's Foundation takes from C and Objective-C.
public typealias NSInteger = Int
public typealias NSUInteger = UInt
public let HUGE_VAL = Double.infinity

/// Where an Objective-C method leaves an object for its caller.
public struct AutoreleasingUnsafeMutablePointer<Pointee> {
  private let address: UnsafeMutablePointer<Pointee>
  public init(_ address: UnsafeMutablePointer<Pointee>) { self.address = address }
  public init?(_ address: UnsafeMutablePointer<Pointee>?) { guard let address else { return nil }; self.address = address }
  public var pointee: Pointee { get { address.pointee } nonmutating set { address.pointee = newValue } }
}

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

extension URLError {
  public enum NetworkUnavailableReason: Int, Sendable { case cellular, expensive, constrained }
  /// The simulator's network has no limits, so no request fails for this reason.
  public var networkUnavailableReason: NetworkUnavailableReason? { nil }
}

extension CGFloat {
  // Foundation for Linux has only a static one, which hides the free function in an app's extension of CGFloat.
  public func abs(_ x: CGFloat) -> CGFloat { Swift.abs(x) }
}

/// A formatter of the app that reads text its own way. Foundation for Linux has no getObjectValue(_:for:…) to override, so
/// simrewrite turns that override into this.
public protocol _TextReading: Formatter { func _read(_ text: String) -> Any? }
