import Foundation

// JSONSerialization here reads only strict JSON. With these options, text is first put into that form. In apps without Objective-C the options
// only exist, and such text is refused: nothing there can take the method's place without getting in the way of an app's own extensions.
extension JSONSerialization.ReadingOptions {
  /// Lets comments, names without quotes, single quotes, trailing commas and hexadecimal numbers through.
  public static var json5Allowed: Self { prepare(); return Self(rawValue: 1 << 3) }
  /// Lets the braces around the whole text be missing.
  public static var topLevelDictionaryAssumed: Self { prepare(); return Self(rawValue: 1 << 4) }
  #if _runtime(_ObjC)
  /// The method is Objective-C's, so it is replaced, once anything names one of these options.
  private static func prepare() { _ = replaced }
  private static let replaced: Void = {
    typealias Read = @convention(c) (AnyClass, Selector, NSData, UInt, UnsafeMutableRawPointer?) -> Unmanaged<AnyObject>?
    let selector = NSSelectorFromString("JSONObjectWithData:options:error:")
    guard let method = class_getClassMethod(JSONSerialization.self, selector) else { return }
    let old = unsafeBitCast(method_getImplementation(method), to: Read.self)
    let new: @convention(block) (AnyClass, NSData, UInt, UnsafeMutableRawPointer?) -> Unmanaged<AnyObject>? = { type, data, options, error in
      old(type, selector, strictJSON(data as Data, options) as NSData, options & 7, error)
    }
    method_setImplementation(method, imp_implementationWithBlock(unsafeBitCast(new, to: AnyObject.self)))
  }()
  #else
  private static func prepare() {}
  #endif
}

private func strictJSON(_ data: Data, _ options: UInt) -> Data {
  guard options & 24 != 0, String(data: data, encoding: .utf8) != nil else { return data }
  var text = [UInt8](data)
  if text.starts(with: [0xef, 0xbb, 0xbf]) { text.removeFirst(3) }
  if options & 8 != 0 { var reader = JSON5(text: text); guard let found = reader.strict() else { return data }; text = found }
  if options & 16 != 0, text.first(where: { $0 > 32 }) != UInt8(ascii: "{") { text = Array("{".utf8) + text + Array("}".utf8) }
  return Data(text)
}

private struct JSON5 {
  let text: [UInt8]
  var at = 0, out: [UInt8] = []
  init(text: [UInt8]) { self.text = text }
  private var next: UInt8 { at < text.count ? text[at] : 0 }
  private func peek(_ n: Int) -> UInt8 { at + n < text.count ? text[at + n] : 0 }

  /// The same as strict JSON, or nil for what can't be that: then the reader of strict JSON says what is wrong.
  mutating func strict() -> [UInt8]? {
    while true {
      guard skip() else { return nil }
      guard at < text.count else { return out }
      switch next {
      case UInt8(ascii: "\""), UInt8(ascii: "'"): guard string() else { return nil }
      case UInt8(ascii: ","):
        at += 1; guard skip() else { return nil }
        if next != UInt8(ascii: "}"), next != UInt8(ascii: "]"), at < text.count { out.append(UInt8(ascii: ",")) }
      case UInt8(ascii: "+"), UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: "0")...UInt8(ascii: "9"): guard number() else { return nil }
      case let letter where Self.isName(letter): guard name() else { return nil }
      default: out.append(next); at += 1
      }
    }
  }

  private static func isName(_ c: UInt8) -> Bool { c >= 0x80 || c == UInt8(ascii: "_") || c == UInt8(ascii: "$") || (c | 32 >= UInt8(ascii: "a") && c | 32 <= UInt8(ascii: "z")) }
  private static func isDigit(_ c: UInt8) -> Bool { c >= UInt8(ascii: "0") && c <= UInt8(ascii: "9") }

  /// Goes past spaces and comments. False if a comment doesn't end.
  private mutating func skip() -> Bool {
    while at < text.count {
      if next == 32 || (9...13).contains(next) { at += 1 }
      else if next == 0xc2, peek(1) == 0xa0 { at += 2 }
      else if next == 0xe2, peek(1) == 0x80, peek(2) == 0xa8 || peek(2) == 0xa9 { at += 3 }
      else if next == UInt8(ascii: "/"), peek(1) == UInt8(ascii: "/") { while at < text.count, next != 10, next != 13 { at += 1 } }
      else if next == UInt8(ascii: "/"), peek(1) == UInt8(ascii: "*") {
        at += 2; while at < text.count, !(next == UInt8(ascii: "*") && peek(1) == UInt8(ascii: "/")) { at += 1 }
        guard at < text.count else { return false }; at += 2
      } else { return true }
    }
    return true
  }

  private mutating func name() -> Bool {
    let start = at
    while at < text.count, Self.isName(next) || Self.isDigit(next) { at += 1 }
    let word = text[start..<at]
    guard skip() else { return false }
    if next == UInt8(ascii: ":") { out.append(UInt8(ascii: "\"")); out += word; out.append(UInt8(ascii: "\"")); return true }
    guard [Array("true".utf8), Array("false".utf8), Array("null".utf8)].contains(Array(word)) else { return false }
    out += word; return true
  }

  private mutating func number() -> Bool {
    if next == UInt8(ascii: "+") { at += 1 } else if next == UInt8(ascii: "-") { out.append(next); at += 1 }
    if next == UInt8(ascii: "0"), peek(1) | 32 == UInt8(ascii: "x") {
      at += 2; let start = at
      while at < text.count, Self.isDigit(next) || Self.isName(next) { at += 1 }
      guard let value = UInt64(String(decoding: text[start..<at], as: UTF8.self), radix: 16) else { return false }
      out += Array(String(value).utf8); return true
    }
    if next == UInt8(ascii: ".") { out.append(UInt8(ascii: "0")) } else if !Self.isDigit(next) { return false }
    while at < text.count, Self.isDigit(next) { out.append(next); at += 1 }
    if next == UInt8(ascii: ".") {
      out.append(next); at += 1
      if !Self.isDigit(next) { out.append(UInt8(ascii: "0")) }
      while at < text.count, Self.isDigit(next) { out.append(next); at += 1 }
    }
    if next | 32 == UInt8(ascii: "e") {
      out.append(next); at += 1
      if next == UInt8(ascii: "+") || next == UInt8(ascii: "-") { out.append(next); at += 1 }
      while at < text.count, Self.isDigit(next) { out.append(next); at += 1 }
    }
    return true
  }

  private mutating func string() -> Bool {
    let quote = next; at += 1; out.append(UInt8(ascii: "\""))
    while at < text.count {
      let c = next; at += 1
      if c == quote { out.append(UInt8(ascii: "\"")); return true }
      if c == UInt8(ascii: "\"") { out += [UInt8(ascii: "\\"), c]; continue }
      guard c == UInt8(ascii: "\\") else { out.append(c); continue }
      let escaped = next; at += 1
      switch escaped {
      case UInt8(ascii: "\""), UInt8(ascii: "\\"), UInt8(ascii: "/"), UInt8(ascii: "b"), UInt8(ascii: "f"), UInt8(ascii: "n"), UInt8(ascii: "r"), UInt8(ascii: "t"), UInt8(ascii: "u"):
        out += [UInt8(ascii: "\\"), escaped]
      case UInt8(ascii: "x"): out += Array("\\u00".utf8) + [next, peek(1)]; at += 2
      case UInt8(ascii: "v"): out += Array("\\u000b".utf8)
      case UInt8(ascii: "0"): out += Array("\\u0000".utf8)
      case 13: if next == 10 { at += 1 }   // The line goes on.
      case 10: break
      default: out.append(escaped)
      }
    }
    return false
  }
}
