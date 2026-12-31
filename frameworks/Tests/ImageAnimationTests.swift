import CoreGraphics
import Foundation
import ImageIO

// CGAnimateImageDataWithBlock: frames of an animated GIF when they are due
final class Seen: @unchecked Sendable { var frames: [Int] = [], times: [Double] = [], colors: [UInt8] = [] }
@main struct ImageAnimationTests {
  static func main() {
    let data = NSMutableData(), to = CGImageDestinationCreateWithData(data, "com.compuserve.gif" as CFString, 3, nil)!
    for i in 0..<3 {
      let c = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      c.setFillColor(CGColor(red: i == 0 ? 1 : 0, green: i == 1 ? 1 : 0, blue: i == 2 ? 1 : 0, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
      CGImageDestinationAddImage(to, c.makeImage()!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.1]] as CFDictionary)
    }
    check(CGImageDestinationFinalize(to), "a GIF")
    func play(_ options: [CFString: Any]?, stopAfter: Int = 100, for seconds: Double) -> Seen {
      let seen = Seen(), start = Date()
      same(CGAnimateImageDataWithBlock(data as CFData, options as CFDictionary?) { index, image, stop in
        seen.frames.append(index); seen.times.append(Date().timeIntervalSince(start)); same(image.width, 4, "size"); if seen.frames.count == stopAfter { stop.pointee = true }
      }, 0, "starts")
      RunLoop.main.run(until: Date().addingTimeInterval(seconds)); return seen
    }
    let twice = play([kCGImageAnimationLoopCount: 2], for: 0.9); same(twice.frames, [0, 1, 2, 0, 1, 2], "two rounds"); check(abs((twice.times.last ?? 0) - 0.5) < 0.08, "at its own speed: \(twice.times)")
    same(play([kCGImageAnimationStartIndex: 1, kCGImageAnimationDelayTime: 0.02], stopAfter: 4, for: 0.3).frames, [1, 2, 0, 1], "from the second one, until told to stop")
    check(CGAnimateImageDataWithBlock(Data([1, 2, 3]) as CFData, nil) { _, _, _ in } != 0, "not a picture")
    finish("Animated pictures")
  }
}
