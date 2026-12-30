// Scanner's methods that return what they found. The scanner itself counts in UTF-16 units.

extension Scanner {
  public var currentIndex: String.Index {
    get { let s = string as String; return String.Index(utf16Offset: Int(scanLocation), in: s) }
    set { let s = string as String; scanLocation = numericCast(newValue.utf16Offset(in: s)) }
  }
  private func scan<T>(_ start: T, _ read: (UnsafeMutablePointer<T>) -> Bool) -> T? { var value = start; return read(&value) ? value : nil }
  private func text(_ read: (AutoreleasingUnsafeMutablePointer<NSString?>) -> Bool) -> String? { var found: NSString?; return read(&found) ? (found as String? ?? "") : nil }

  public enum NumberRepresentation: Sendable { case decimal, hexadecimal }
  public func scanInt(representation: NumberRepresentation = .decimal) -> Int? { scanInt64(representation: representation).map { Int($0) } }
  public func scanInt32(representation: NumberRepresentation = .decimal) -> Int32? {
    let start = scanLocation
    guard let value = scanInt64(representation: representation) else { return nil }
    if representation == .hexadecimal, value > Int64(UInt32.max) { scanLocation = start; return nil }
    return Int32(clamping: value)
  }
  public func scanInt64(representation: NumberRepresentation = .decimal) -> Int64? {
    representation == .decimal ? scan(Int64(0)) { scanInt64($0) } : scanUInt64(representation: .hexadecimal).map { Int64(clamping: $0) }
  }
  public func scanUInt64(representation: NumberRepresentation = .decimal) -> UInt64? {
    if representation == .hexadecimal { return scan(UInt64(0)) { scanHexInt64($0) } }
    let start = scanLocation
    guard let digits = scanCharacters(from: CharacterSet(charactersIn: "0123456789")) else { scanLocation = start; return nil }
    return UInt64(digits) ?? .max
  }
  public func scanDouble(representation: NumberRepresentation = .decimal) -> Double? { scan(0.0) { representation == .decimal ? scanDouble($0) : scanHexDouble($0) } }
  public func scanFloat(representation: NumberRepresentation = .decimal) -> Float? { scan(Float(0)) { representation == .decimal ? scanFloat($0) : scanHexFloat($0) } }

  public func scanString(_ searchString: String) -> String? { text { scanString(searchString, into: $0) } }
  public func scanUpToString(_ substring: String) -> String? { text { scanUpTo(substring, into: $0) } }
  public func scanCharacters(from set: CharacterSet) -> String? { text { scanCharacters(from: set, into: $0) } }
  public func scanUpToCharacters(from set: CharacterSet) -> String? { text { scanUpToCharacters(from: set, into: $0) } }
  public func scanCharacter() -> Character? {
    let s = string as String; var at = currentIndex
    if let skipped = charactersToBeSkipped { while at < s.endIndex, s[at].unicodeScalars.allSatisfy(skipped.contains) { at = s.index(after: at) } }
    guard at < s.endIndex else { return nil }
    defer { currentIndex = s.index(after: at) }
    return s[at]
  }
}
