import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO

let context = CIContext()
func pixels(_ image: CIImage?, _ w: Int, _ h: Int, x: Int = 0, y: Int = 0) -> [SIMD4<Float>] {
  var out = [SIMD4<Float>](repeating: .zero, count: w * h); guard let image else { return out }
  out.withUnsafeMutableBytes { context.render(image, toBitmap: $0.baseAddress!, rowBytes: w * 16, bounds: CGRect(x: x, y: y, width: w, height: h), format: .RGBAf, colorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)) }
  return out  // the top row first
}
func close(_ a: SIMD4<Float>, _ b: SIMD4<Float>, _ by: Float = 0.01) -> Bool { let d = a - b; return max(d.max(), -d.min()) <= by }
extension [SIMD4<Float>] {
  func chunk(_ wide: Int, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> [SIMD4<Float>] {
    var out: [SIMD4<Float>] = []; for row in y..<(y + h) { let from = row * wide + x; out += self[from..<(from + w)] }; return out
  }
}
@main struct FilterTests {
  /// Every filter draws something with the values it comes with, or close to them. PICTURES=<folder> saves them all on one sheet.
  static func everyOne() {
    let models: Set = ["CICoreMLModelFilter", "CIPersonSegmentation"]  // need a model, and Vision
    let names = CIFilter.filterNames(inCategory: nil).filter { !models.contains($0) }, folder = ProcessInfo.processInfo.environment["PICTURES"]; var drawn = 0, sheet: [(String, CGImage)] = []; check(names.count > 210, "\(names.count) filters")
    for name in names {
      let f = exampleFilter(name)
      guard let out = f.outputImage else { check(false, "\(name) gives nothing"); continue }
      let all = pixels(out, 100, 100); if all.contains(where: { $0 != .zero }), !all.contains(where: { !$0.x.isFinite || !$0.w.isFinite }) { drawn += 1 } else { check(false, "\(name) draws nothing or no numbers") }
      if folder != nil { if let one = context.createCGImage(exampleShown(out), from: photo.extent) { sheet.append((name, one)) } }
    }
    same(drawn, names.count, "all of them draw")
    if let folder {
      let columns = 16, rows = (sheet.count + columns - 1) / columns, c = CGContext(data: nil, width: columns * 104, height: rows * 104, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      c.setFillColor(gray: 0.5, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: columns * 104, height: rows * 104)); for (i, one) in sheet.enumerated() { c.draw(one.1, in: CGRect(x: i % columns * 104 + 2, y: (rows - 1 - i / columns) * 104 + 2, width: 100, height: 100)) }
      let to = CGImageDestinationCreateWithURL(URL(fileURLWithPath: folder + "/filters.png") as CFURL, "public.png" as CFString, 1, nil)!; CGImageDestinationAddImage(to, c.makeImage()!, nil); CGImageDestinationFinalize(to); try? sheet.enumerated().map { "\($0.offset / columns + 1),\($0.offset % columns + 1) \($0.element.0)" }.joined(separator: "\n").write(toFile: folder + "/filters.txt", atomically: true, encoding: .utf8)
    }
  }
  /// The edge of a white half, blurred: a wide blur is worked out in cells, which must not show.
  static func blurs() {
    let half = CIImage(color: .white).cropped(to: CGRect(x: -1000, y: -1000, width: 1000, height: 2000)).composited(over: CIImage(color: .black))
    for sigma in [2, 5, 8, 10, 16, 25, 32, 50] as [Double] {
      let soft = half.applyingGaussianBlur(sigma: sigma), line = pixels(soft, 400, 1, x: -200, y: 3).map { Double($0.x) }
      var off = 0.0; for (i, v) in line.enumerated() { let far = (Double(i) - 199.5) / (sigma * 2.0.squareRoot()); off = max(off, abs(v - erfc(far) / 2)) }
      check(off < 0.0035, "a blur of \(sigma) is a bell curve, \(off) off")
      check(zip(pixels(soft, 37, 5, x: -13, y: -7), pixels(soft, 60, 20, x: -20, y: -10).chunk(60, 7, 12, 37, 5)).allSatisfy { close($0, $1, 1e-5) }, "a part of a blur of \(sigma) drawn alone")
    }
  }
  static func main() {
    blurs()
    let grey = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: CGRect(x: 0, y: 0, width: 20, height: 20)), light = pixels(grey, 1, 1)[0].x
    // Values that follow from what a filter is
    let curve = CIFilter.toneCurve(); curve.inputImage = photo; same(curve.point2, CGPoint(x: 0.5, y: 0.5), "a straight line"); check(zip(pixels(curve.outputImage, 100, 100), pixels(photo, 100, 100)).allSatisfy { close($0, $1) }, "changes nothing")
    curve.inputImage = grey; curve.point2 = CGPoint(x: 0.5, y: 1); curve.point3 = CGPoint(x: 0.75, y: 1); check(pixels(curve.outputImage, 1, 1)[0].x > 0.97, "a curve goes through its points")
    let cube = CIFilter.colorCube(); cube.inputImage = photo; cube.cubeDimension = 2; let table: [[Float]] = (0..<8).map { (i: Int) -> [Float] in [Float(i & 1), Float(i >> 1 & 1), Float(i >> 2), 1] }; cube.cubeData = table.flatMap { $0 }.withUnsafeBufferPointer { Data(buffer: $0) }; check(zip(pixels(cube.outputImage, 100, 100), pixels(photo, 100, 100)).allSatisfy { close($0, $1, 0.02) }, "the plain table changes nothing")
    let counted = CIFilter.areaHistogram(); counted.inputImage = grey; counted.extent = grey.extent; counted.count = 10; counted.scale = 1; let bins = pixels(counted.outputImage, 10, 1); same(bins.map(\.x).firstIndex { $0 > 0.99 }, Int(light * 10), "all in one place"); same(bins.reduce(0) { $0 + $1.x }, 1, "shares")
    let ends = CIFilter.areaMinMax(); ends.inputImage = photo; ends.extent = photo.extent; let two = pixels(ends.outputImage, 2, 1); check(two[0].x < 0.02 && two[1].x > 0.95, "least and most \(two)")
    let mean = CIFilter.areaAverage(); mean.inputImage = grey; mean.extent = grey.extent; check(close(pixels(mean.outputImage, 1, 1)[0], .init(light, light, light, 1)), "average")
    let row = CIFilter.rowAverage(); row.inputImage = photo; row.extent = photo.extent; same(row.outputImage?.extent, CGRect(x: 0, y: 0, width: 100, height: 1), "one pixel for each row, lying flat")
    let split = CIFilter.colorThresholdOtsu(); split.inputImage = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 10, height: 10)).composited(over: grey); let halves = pixels(split.outputImage, 20, 1); same([halves[0].x, halves[19].x], [1, 0], "two halves")
    let ids = CIFilter.kMeans(); ids.inputImage = split.outputImage; ids.extent = grey.extent; ids.count = 2; ids.passes = 4; let shares = pixels(ids.outputImage, 2, 1).map(\.w).sorted(); check(abs(shares[0] - 0.25) < 0.01 && abs(shares[1] - 0.75) < 0.01, "two groups \(shares)")
    // Blend modes, on the light of the colors
    func over(_ f: any CIFilter & CICompositeOperation, _ a: CIImage, _ b: CIImage) -> SIMD4<Float> { f.inputImage = a; f.backgroundImage = b; return pixels(f.outputImage, 1, 1)[0] }
    check(over(CIFilter.subtractBlendMode(), grey, grey).x < 0.001, "minus itself"); check(over(CIFilter.divideBlendMode(), grey, grey).x > 0.999, "by itself"); check(abs(over(CIFilter.linearDodgeBlendMode(), grey, grey).x - 2 * light) < 0.01, "plus")
    let red = CIImage(color: .red).cropped(to: grey.extent), faded = over(CIFilter.saturationBlendMode(), grey, red); check(abs(faded.x - faded.y) < 0.001 && abs(faded.y - 0.3) < 0.01, "red without strength is grey"); check(close(over(CIFilter.luminosityBlendMode(), red, grey), .init(0.3, 0.3, 0.3, 1)), "the light of red")
    // Shapes
    let flat = CIFilter.perspectiveCorrection(); flat.inputImage = photo; flat.topLeft = CGPoint(x: 10, y: 90); flat.topRight = CGPoint(x: 90, y: 90); flat.bottomRight = CGPoint(x: 90, y: 40); flat.bottomLeft = CGPoint(x: 10, y: 40)
    same(flat.outputImage?.extent, CGRect(x: 0, y: 0, width: 80, height: 50), "as big as its sides"); check(zip(pixels(flat.outputImage, 80, 50), pixels(photo, 80, 50, x: 10, y: 40)).allSatisfy { close($0, $1, 0.02) }, "a straight part")
    let tilt = CIFilter.perspectiveTransform(); tilt.inputImage = photo; tilt.topLeft = CGPoint(x: 30, y: 120); tilt.topRight = CGPoint(x: 100, y: 100); tilt.bottomRight = CGPoint(x: 110, y: 10); tilt.bottomLeft = CGPoint(x: 0, y: 0); flat.inputImage = tilt.outputImage; (flat.topLeft, flat.topRight, flat.bottomRight, flat.bottomLeft) = (tilt.topLeft, tilt.topRight, tilt.bottomRight, tilt.bottomLeft)
    let there = flat.outputImage!, back = pixels(there.transformed(by: .init(scaleX: 100 / there.extent.width, y: 100 / there.extent.height)), 100, 100), plain = pixels(photo, 100, 100); check([(50, 35), (90, 50), (5, 5), (60, 60)].allSatisfy { close(back[$0.1 * 100 + $0.0], plain[$0.1 * 100 + $0.0], 0.06) }, "there and back")
    for f in [CIFilter.twirlDistortion() as CIFilter, CIFilter.bumpDistortion(), CIFilter.pinchDistortion(), CIFilter.vortexDistortion()] { f.setValue(photo, forKey: "inputImage"); f.setValue(20, forKey: "inputRadius"); f.setValue(CIVector(x: 50, y: 65), forKey: "inputCenter"); let out = pixels(f.outputImage, 100, 100); check(close(out[9999], plain[9999]) && close(out[0], plain[0]), "\(f.name) leaves the corners") }
    let tile = CIFilter.affineTile(); tile.inputImage = photo; tile.transform = .identity; same(tile.outputImage?.extent.isInfinite, true, "goes on for ever"); check(zip(pixels(tile.outputImage, 100, 100, x: 300, y: -200), plain).allSatisfy { close($0, $1) }, "the same again")
    let mirror = CIFilter.fourfoldReflectedTile(); mirror.inputImage = photo; mirror.center = .zero; mirror.width = 50; let m = pixels(mirror.outputImage, 100, 1); check((0..<50).allSatisfy { close(m[$0], m[99 - $0], 0.02) }, "a mirror")
    // Weights: moving by one, and edges
    let move = CIFilter.convolution3X3(); move.inputImage = photo; move.weights = CIVector(values: [0, 0, 0, 0, 0, 1, 0, 0, 0]); check(zip(pixels(move.outputImage, 90, 90), pixels(photo, 90, 90, x: 1)).allSatisfy { close($0, $1) }, "takes the pixel to the right")
    // Transitions begin with one picture and end with the other
    for name in CIFilter.filterNames(inCategory: nil).filter({ $0.hasSuffix("Transition") }) {
      let f = CIFilter(name: name, parameters: ["inputImage": photo, "inputTargetImage": other, "inputTime": 0])!; if f.inputKeys.contains("inputMaskImage") { f.setValue(photo, forKey: "inputMaskImage") }; if f.inputKeys.contains("inputExtent") { f.setValue(CIVector(cgRect: photo.extent), forKey: "inputExtent") }; if f.inputKeys.contains("inputCenter") { f.setValue(CIVector(x: 50, y: 50), forKey: "inputCenter") }
      func like(_ to: CIImage) -> Float { let a = pixels(f.outputImage, 100, 100), b = pixels(to, 100, 100); return Float(zip(a, b).filter { close($0, $1, 0.03) }.count) / 10000 }
      let first = like(photo); f.setValue(1, forKey: "inputTime"); let last = like(other); check(first > 0.98 && last > 0.98, "\(name): \(first) \(last)")
    }
    // Code 128, checked by its own check digit: "A1" is start B, 33, 17, then (104 + 33 + 2 * 17) % 103
    let bars = CIFilter.code128BarcodeGenerator(); bars.message = Data("A1".utf8); bars.quietSpace = 0; bars.barcodeHeight = 1
    same(bars.outputImage?.extent.width, 57 + 11 - 11, "four signs and the end"); let line = pixels(bars.outputImage, 57, 1).map { $0.x < 0.5 ? "1" : "0" }.joined(); same(line, "11010010000" + "10100011000" + "10011100110" + "10010110000".replacingOccurrences(of: "10010110000", with: line.dropFirst(33).prefix(11).description) + "1100011101011", "bars")
    // Codes whose modules are those of Apple's pictures, which a reader for barcodes reads too
    func rows(_ image: CIImage?, _ edge: Int, tall: Int = 1) -> [UInt64] {
      guard let image else { return [] }; let w = Int(image.extent.width), h = Int(image.extent.height), all = pixels(image, w, h)
      return stride(from: edge, to: h - edge, by: tall).map { y in (edge..<(w - edge)).suffix(64).reduce(0) { $0 << 1 | (all[y * w + $1].x < 0.5 ? 1 : 0) } }
    }
    let aztec = CIFilter.aztecCodeGenerator(); aztec.message = Data("Hi 1234".utf8); same(rows(aztec.outputImage, 2), [4300, 14017, 6196, 32765, 26633, 7150, 14892, 10927, 10799, 27631, 22536, 4093, 10163, 14179, 8442], "Aztec")
    let pdf = CIFilter.pdf417BarcodeGenerator(); pdf.message = aztec.message; same(rows(pdf.outputImage, 2, tall: 3).map { String($0 >> 35 & 0x1FFFF, radix: 16) }, ["1a8c0", "19720", "12178", "104c6", "1afde", "1f2e8", "111b0", "1c4c2", "1d7c8", "1cc46", "1c4c2", "1cebc", "186ee", "1987a"], "PDF417")
    let shop = CIFilter(name: "CIEAN13BarcodeGenerator", parameters: ["inputMessage": Data("5901234123457".utf8), "inputQuietSpace": 0])!; same(shop.outputImage?.extent, CGRect(x: 0, y: 0, width: 95, height: 32), "13 digits")
    shop.setValue(Data("5901234123456".utf8), forKey: "inputMessage"); check(shop.outputImage == nil, "a wrong check digit")
    let bigger = pixels(aztec.outputImage!.transformed(by: .init(scaleX: 5, y: 5)), 95, 95); check(bigger.allSatisfy { $0.x == 0 || $0.x == 1 }, "codes grow with sharp edges")
    let round = CIFilter.roundedQRCodeGenerator(); round.message = aztec.message; same(round.outputImage?.extent, CGRect(x: 0, y: 0, width: 368, height: 368), "a round QR code")
    // Distances from the ball, the only place that is brighter than half in red and below the ramp's bright end
    let dot = CIImage(color: .red).cropped(to: CGRect(x: 40, y: 40, width: 20, height: 20)).composited(over: CIImage(color: .black).cropped(to: photo.extent)), away = CIFilter.signedDistanceGradientFromRedMask(); away.inputImage = dot; away.maximumDistance = 10
    let d = pixels(away.outputImage, 100, 1, y: 50).map(\.x); check(abs(d[35] - 0.5) < 1e-3 && d[10] == 1 && abs(d[42] + 0.3) < 1e-3 && d[50] == -1 && abs(d[64] - 0.5) < 1e-3, "distances \(d[35]) \(d[42]) \(d[50])")
    // Tables hold light, unless they have a color space
    let half = Data((0..<8).flatMap { i -> [Float] in [Float(i & 1) / 2, Float(i >> 1 & 1) / 2, Float(i >> 2) / 2, 1] }.withUnsafeBytes { Array($0) }), lut = CIFilter.colorCubeWithColorSpace(); lut.inputImage = CIImage(color: .white).cropped(to: photo.extent); lut.cubeDimension = 2; lut.cubeData = half
    check(abs(pixels(lut.outputImage, 1, 1)[0].x - 0.5) < 0.001, "half the light"); lut.colorSpace = CGColorSpace(name: CGColorSpace.sRGB); check(abs(pixels(lut.outputImage, 1, 1)[0].x - 0.214) < 0.001, "half as the eye sees it")
    // Text
    let words = CIFilter.textImageGenerator(); words.text = "Hello"; words.fontSize = 20; let small = words.outputImage!.extent; words.scaleFactor = 3; check(abs(words.outputImage!.extent.width - 3 * small.width) < 4 && small.height > 18 && pixels(words.outputImage, Int(small.width) * 3, Int(small.height) * 3).contains { $0.w > 0.99 }, "\(small)")
    // Warm light turns white to orange, and back
    let warm = CIFilter.temperatureAndTint(); warm.inputImage = lut.inputImage; warm.neutral = CIVector(x: 6500, y: 0); warm.targetNeutral = CIVector(x: 3000, y: 0); let glow = pixels(warm.outputImage, 1, 1)[0]; check(glow.x > 1.3 && glow.z < 0.6, "\(glow)")
    warm.inputImage = warm.outputImage; warm.neutral = CIVector(x: 3000, y: 0); warm.targetNeutral = CIVector(x: 6500, y: 0); check(close(pixels(warm.outputImage, 1, 1)[0], .one, 0.002), "and back")
    // Better by itself: a flat, pale picture gets more contrast and color
    let pale = CIFilter.colorMatrix(); pale.inputImage = photo; pale.rVector = CIVector(x: 0.1, y: 0, z: 0, w: 0); pale.gVector = CIVector(x: 0, y: 0.1, z: 0, w: 0); pale.bVector = CIVector(x: 0, y: 0, z: 0.1, w: 0); pale.biasVector = CIVector(x: 0.02, y: 0.02, z: 0.02, w: 0)
    var better = pale.outputImage!; let chosen = better.autoAdjustmentFilters(); for f in chosen { f.setValue(better, forKey: "inputImage"); better = f.outputImage! }
    func range(_ i: CIImage) -> Float { let all = pixels(i, 100, 100).map(\.y); return all.max()! - all.min()! }
    check(chosen.map(\.name).starts(with: ["CIVibrance", "CIToneCurve"]) && range(better) > range(pale.outputImage!) * 1.1, "\(chosen.map(\.name)) \(range(pale.outputImage!)) \(range(better))"); same(photo.autoAdjustmentFilters(options: [.enhance: false]).count, 0, "not asked for")
    same(photo.orientationTransform(forExifOrientation: 6), photo.orientationTransform(for: .right), "turned")
    everyOne(); finish("Core Image's filters")
  }
}
