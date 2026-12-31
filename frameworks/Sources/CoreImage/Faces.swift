import CoreGraphics
import Foundation

/// A face in a picture, for Core Image's detector, for Vision and for the camera. Places are in the picture's own points, y growing upwards.
/// Left and right are those of the picture, as in Apple's frameworks, not those of the person.
public struct _Face: Sendable {
  public let bounds: CGRect, confidence: Float
  public let leftEye: CGPoint, rightEye: CGPoint, nose: CGPoint, leftMouth: CGPoint, rightMouth: CGPoint
  /// Radians, counterclockwise: how far the head leans to a shoulder
  public var roll: Double { atan2(Double(rightEye.y - leftEye.y), Double(rightEye.x - leftEye.x)) }
  /// Where the nose is between the eyes: 0 in the middle, grows to the right; and between eyes and mouth: 0 at the eyes, 1 at the mouth
  private var middle: (across: Double, down: Double) {
    let eyes = CGPoint(x: (leftEye.x + rightEye.x) / 2, y: (leftEye.y + rightEye.y) / 2), mouth = CGPoint(x: (leftMouth.x + rightMouth.x) / 2, y: (leftMouth.y + rightMouth.y) / 2)
    let c = cos(-roll), s = sin(-roll)
    func turned(_ p: CGPoint) -> (Double, Double) { let x = Double(p.x - eyes.x), y = Double(p.y - eyes.y); return (x * c - y * s, x * s + y * c) }
    let n = turned(nose), m = turned(mouth), wide = max(1e-6, hypot(Double(rightEye.x - leftEye.x), Double(rightEye.y - leftEye.y))), high = max(1e-6, -m.1)
    return ((n.0 - m.0 / 2) / wide, -n.1 / high)
  }
  /// Radians, only a guess from where the nose is: to the right, and down, are positive
  public var yaw: Double { asin(max(-1, min(1, middle.across * 1.6))) }
  public var pitch: Double { asin(max(-1, min(1, (middle.down - 0.55) * 1.6))) }
}

private let search: (@convention(c) (UnsafeMutablePointer<UInt8>, Int32, Int32, UnsafeMutablePointer<Int16>, Int32) -> Int32)? = {
  guard let library = dlopen("libTapsimFaces.so", RTLD_NOW | RTLD_LOCAL), let f = dlsym(library, "tapsim_faces") else { return nil }
  return unsafeBitCast(f, to: (@convention(c) (UnsafeMutablePointer<UInt8>, Int32, Int32, UnsafeMutablePointer<Int16>, Int32) -> Int32).self)
}()

/// The faces, the largest first. Nil if the library for it is missing.
public func _faces(in image: CIImage, longest: Int = 800) -> [_Face]? {
  guard let search else { return nil }
  let all = image.extent
  guard !all.isInfinite, all.width >= 8, all.height >= 8, let picture = CIContext().createCGImage(image, from: all) else { return [] }
  let scale = min(1, CGFloat(longest) / max(all.width, all.height)), w = max(1, Int((all.width * scale).rounded())), h = max(1, Int((all.height * scale).rounded()))
  var bytes = [UInt8](repeating: 255, count: w * h * 4)
  bytes.withUnsafeMutableBytes { b in
    guard let c = CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    c.interpolationQuality = .high; c.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h))
  }
  var pixels = [UInt8](repeating: 0, count: w * h * 3), found = [Int16](repeating: 0, count: 15 * 256)
  for i in 0..<w * h { pixels[3 * i] = bytes[4 * i + 2]; pixels[3 * i + 1] = bytes[4 * i + 1]; pixels[3 * i + 2] = bytes[4 * i] }
  let count = Int(search(&pixels, Int32(w), Int32(h), &found, 256)), sx = all.width / CGFloat(w), sy = all.height / CGFloat(h)
  let faces: [_Face] = (0..<count).compactMap { i in
    let f = found[15 * i..<15 * i + 15].map { CGFloat($0) }
    guard f[0] >= 60, f[3] > 0, f[4] > 0 else { return nil }  // below that it often is something else
    func at(_ k: Int) -> CGPoint { CGPoint(x: all.minX + f[k] * sx, y: all.maxY - f[k + 1] * sy) }
    let box = CGRect(x: all.minX + f[1] * sx, y: all.maxY - (f[2] + f[4]) * sy, width: f[3] * sx, height: f[4] * sy).intersection(all)
    return box.isNull ? nil : _Face(bounds: box, confidence: Float(f[0]) / 100, leftEye: at(5), rightEye: at(7), nose: at(9), leftMouth: at(11), rightMouth: at(13))
  }
  return faces.sorted { $0.bounds.width * $0.bounds.height > $1.bounds.width * $1.bounds.height }
}
