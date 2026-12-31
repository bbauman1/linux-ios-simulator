import CoreGraphics
import Foundation
import ImageIO

/// Plays a small GIF of three pictures
@main struct AnimateImageTests {
  nonisolated(unsafe) static var failed = 0
  static func check(_ ok: Bool, _ what: String) { print(ok ? "ok   \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }
  static func gif(loops: Int) -> CFData {
    let out = NSMutableData(), all = CGImageDestinationCreateWithData(out as CFMutableData, "com.compuserve.gif" as CFString, 3, nil)!
    CGImageDestinationSetProperties(all, ["{GIF}": ["LoopCount": loops] as [String: Any]] as NSDictionary as CFDictionary)
    for i in 0..<3 {
      let context = CGContext(data: nil, width: 4 + i, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      context.setFillColor(CGColor(red: CGFloat(i) / 2, green: 0, blue: 0, alpha: 1)); context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
      CGImageDestinationAddImage(all, context.makeImage()!, ["{GIF}": ["DelayTime": 0.05] as [String: Any]] as NSDictionary as CFDictionary)
    }
    _ = CGImageDestinationFinalize(all)
    return out as CFData
  }
  static func main() {
    nonisolated(unsafe) var seen: [Int] = [], stopped: [Int] = [], late: [Int] = []
    let start = Date(); nonisolated(unsafe) var third = 0.0
    check(CGAnimateImageDataWithBlock(gif(loops: 0), nil) { i, image, stop in
      stopped.append(i); if stopped.count == 3 { third = Date().timeIntervalSince(start) }; if stopped.count == 5 { stop.pointee = true }
    } == 0, "starts")
    check(stopped.isEmpty, "the first picture comes after the call returns")
    CGAnimateImageDataWithBlock(gif(loops: 0), [kCGImageAnimationLoopCount as String: 2] as NSDictionary as CFDictionary) { i, _, _ in seen.append(i) }
    CGAnimateImageDataWithBlock(gif(loops: 0), [kCGImageAnimationLoopCount as String: 1, kCGImageAnimationStartIndex as String: 2, kCGImageAnimationDelayTime as String: 0.02] as NSDictionary as CFDictionary) { i, _, _ in late.append(i) }
    check(CGAnimateImageDataWithBlock(Data([1, 2, 3]) as NSData as CFData, nil) { _, _, _ in } != 0, "refuses what is no image")
    RunLoop.main.run(until: Date().addingTimeInterval(0.8))
    check(stopped == [0, 1, 2, 0, 1], "goes on until it is stopped: \(stopped)")
    check(third >= 0.1, "waits as long as the file says: \(third)")
    check(seen == [0, 1, 2, 0, 1, 2], "plays as often as asked: \(seen)")
    check(late == [2], "starts where asked: \(late)")
    print(failed == 0 ? "All passed" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}
