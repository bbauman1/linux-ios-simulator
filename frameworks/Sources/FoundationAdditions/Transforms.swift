import Foundation

/// Text in another script or form. The names are ICU's, and any other of its names works too. NSString has this on Linux, String doesn't.
extension StringProtocol {
  /// Nil if there is no such transform, or no way back from it.
  public func applyingTransform(_ transform: StringTransform, reverse: Bool) -> String? { NSString(string: String(self)).applyingTransform(transform, reverse: reverse) }
}
