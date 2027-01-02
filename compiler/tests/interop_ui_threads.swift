// What apps do off the main thread with UIKit: image loaders decode and scale, lists measure their texts.
import UIKit
func run(_ name: String, _ rounds: Int, _ body: @escaping @Sendable (Int) -> Bool) {
  let l = NSLock(); nonisolated(unsafe) var failures = 0
  DispatchQueue.concurrentPerform(iterations: rounds) { i in autoreleasepool { if !body(i) { l.withLock { failures += 1 } } } }
  print(failures == 0 ? "ok  " : "FAIL", name, failures)
}
func pixel(_ i: UIImage, _ x: Int, _ y: Int) -> [UInt8] {
  var p = [UInt8](repeating: 0, count: 4)
  let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(i.cgImage!, in: CGRect(x: -x, y: y - i.cgImage!.height + 1, width: i.cgImage!.width, height: i.cgImage!.height)); return p
}
let format = UIGraphicsImageRendererFormat(); format.scale = 1
run("first drawing", 32) { i in UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20), format: format).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 20, height: 20)) }.size.width == 20 }
func made(_ i: Int) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64), format: format).image { c in UIColor(red: CGFloat(i % 5) / 4, green: 0.5, blue: 0, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 64, height: 64)) } }
let pngs = (0..<5).map { made($0).pngData()! }, jpgs = (0..<5).map { made($0).jpegData(compressionQuality: 0.9)! }
run("decoding, scaling and encoding", 1500) { i in
  guard let a = UIImage(data: i % 2 == 0 ? pngs[i % 5] : jpgs[i % 5]) else { return false }
  let b = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 30), format: format).image { _ in UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: 30, height: 30), cornerRadius: 8).addClip(); a.draw(in: CGRect(x: 0, y: 0, width: 30, height: 30)) }
  let p = pixel(b, 15, 15), c = pixel(b, 0, 0); return abs(Int(p[0]) - (i % 5) * 255 / 4) < 6 && abs(Int(p[1]) - 128) < 6 && c[3] < 20 && (b.pngData()?.count ?? 0) > 50
}
run("preparing for display", 300) { i in UIImage(data: jpgs[i % 5])?.preparingForDisplay()?.size.width == 64 && UIImage(data: pngs[i % 5])?.preparingThumbnail(of: CGSize(width: 10, height: 10)) != nil }
let wide = ("Hello there 12345 — grüße 日本 🎉" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width
run("measuring texts", 3000) { i in
  let s = NSAttributedString(string: "Hello there 12345 — grüße 日本 🎉", attributes: [.font: UIFont.systemFont(ofSize: 17), .foregroundColor: UIColor.label, .kern: 0])
  let r = s.boundingRect(with: CGSize(width: 90, height: 1000), options: [.usesLineFragmentOrigin], context: nil); let t = ("n \(i)" as NSString).size(withAttributes: [.font: UIFont.boldSystemFont(ofSize: CGFloat(10 + i % 20))])
  return r.height > 40 && r.width <= 91 && t.width > 5 && abs(("Hello there 12345 — grüße 日本 🎉" as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 17)]).width - wide) < 0.01
}
run("drawing texts and symbols", 500) { i in
  let m = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 30), format: format).image { _ in ("Row \(i)" as NSString).draw(at: .zero, withAttributes: [.font: UIFont.preferredFont(forTextStyle: .body)]); UIImage(systemName: ["star", "heart.fill", "gear"][i % 3])?.withTintColor(.blue).draw(at: CGPoint(x: 50, y: 0)) }
  return m.size.width == 80
}
run("colors, paths and gradients", 1500) { i in
  let c = UIColor { $0.userInterfaceStyle == .dark ? .black : .white }.resolvedColor(with: UITraitCollection(userInterfaceStyle: i % 2 == 0 ? .dark : .light)); var w: CGFloat = 0; c.getWhite(&w, alpha: nil)
  let p = CGMutablePath(); p.addEllipse(in: CGRect(x: 0, y: 0, width: 10 + i % 9, height: 10)); return w == (i % 2 == 0 ? 0 : 1) && p.contains(CGPoint(x: 5, y: 5)) && UIColor.systemBlue.withAlphaComponent(0.5).cgColor.alpha == 0.5
}
do {
  let made = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 20), format: format).image { c in
    UIColor.green.setFill(); c.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
    UIColor(patternImage: pngs.first.flatMap { UIImage(data: $0) }!).setFill(); UIRectFillUsingBlendMode(CGRect(x: 0, y: 0, width: 10, height: 20), .copy)
  }
  print(pixel(made, 15, 10) == [0, 255, 0, 255] && pixel(made, 5, 10) != [0, 255, 0, 255] ? "ok  " : "FAIL", "a copied pattern stays in its area", pixel(made, 15, 10), pixel(made, 5, 10))
}
final class Stand: UIView, _SIMAccessibilityRole { var _role = "button", _activation: CGPoint?, _testDetails: String? }
do {
  // UIView answers the same question, so the class has to get an answer of its own.
  let stand = Stand(); MainActor.assumeIsolated { _simUseRole(stand) }
  let role = stand.perform(Selector(("simAccessibilityRole")))?.takeUnretainedValue() as? String
  print(role == "button" ? "ok  " : "FAIL", "views that stand for elements say their role", role ?? "none")
}
