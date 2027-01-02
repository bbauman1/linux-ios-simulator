// Core Foundation's functions take raw pointers where they want bytes, as functions imported from C do. Apple's swift-http-types counts on it.
import CoreFoundation
import Foundation

@main struct Tests {
  static func main() {
    let address = Array("https://example.com/a?b=1".utf8)
    let url = address.withUnsafeBytes { CFURLCreateAbsoluteURLWithBytes(kCFAllocatorDefault, $0.baseAddress, $0.count, CFStringBuiltInEncodings.ASCII.rawValue, nil, false) }
    check(url.map { unsafeBitCast($0, to: NSURL.self) as URL }?.absoluteString == "https://example.com/a?b=1", "a URL from raw bytes")
    let text = address.withUnsafeBytes { CFStringCreateWithBytes(nil, $0.baseAddress, 5, CFStringBuiltInEncodings.UTF8.rawValue, false) }
    check(text.map { CFStringGetLength($0) } == 5, "a string from raw bytes")
    var copy = [UInt8](repeating: 0, count: 5)
    copy.withUnsafeMutableBytes { CFDataGetBytes(CFDataCreate(nil, address, address.count), CFRange(location: 0, length: 5), $0.baseAddress) }
    check(copy == Array("https".utf8), "data into raw bytes")
    check(CFStringCreateWithCString(nil, "typed", CFStringBuiltInEncodings.UTF8.rawValue) != nil, "typed calls stay as they are")
    check(CFDataCreate(nil, nil, 0) != nil, "nil is still clear")
    exit(failures == 0 ? 0 : 1)
  }
  nonisolated(unsafe) static var failures = 0
  static func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("WRONG: \(what)") } }
}
