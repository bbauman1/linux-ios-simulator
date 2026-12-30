import Foundation

// Ranges between AttributedString and Foundation's UTF-16 offsets.

extension Range where Bound == AttributedString.Index {
  public init?<S: AttributedStringProtocol>(_ range: NSRange, in string: S) {
    guard range.location != NSNotFound, range.location >= 0, range.length >= 0 else { return nil }
    let text = string.utf16
    guard let lower = text.index(text.startIndex, offsetBy: range.location, limitedBy: text.endIndex),
      let upper = text.index(lower, offsetBy: range.length, limitedBy: text.endIndex)
    else { return nil }
    self = lower..<upper
  }
}

extension NSRange {
  public init<R: RangeExpression, S: AttributedStringProtocol>(_ range: R, in string: S) where R.Bound == AttributedString.Index {
    let text = string.utf16
    let bounds = range.relative(to: string.characters)
    self.init(
      location: text.distance(from: text.startIndex, to: bounds.lowerBound), length: text.distance(from: bounds.lowerBound, to: bounds.upperBound))
  }
}
