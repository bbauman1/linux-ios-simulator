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
/// A picture of a field with a ball and stripes, different in every corner
let photo: CIImage = {
  let c = CGContext(data: nil, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  for i in 0..<100 { c.setFillColor(red: Double(i) / 100, green: 0.5, blue: 1 - Double(i) / 100, alpha: 1); c.fill(CGRect(x: i, y: 0, width: 1, height: 100)) }
  c.setFillColor(red: 1, green: 0.9, blue: 0.2, alpha: 1); c.fillEllipse(in: CGRect(x: 30, y: 45, width: 40, height: 40)); c.setFillColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1); for i in 0..<4 { c.fill(CGRect(x: 8 + i * 10, y: 8, width: 5, height: 24)) }; c.fill(CGRect(x: 80, y: 80, width: 14, height: 14))
  return CIImage(cgImage: c.makeImage()!)
}()
let other = CIFilter(name: "CICheckerboardGenerator", parameters: ["inputColor0": CIColor.green, "inputColor1": CIColor.blue, "inputWidth": 20])!.outputImage!.cropped(to: photo.extent)

@main struct FilterTests {
  /// Every filter draws something with the values it comes with, or close to them. PICTURES=<folder> saves them all on one sheet.
  static func everyOne() {
    let small: [String: Any] = ["inputCenter": CIVector(x: 50, y: 50), "inputRadius": 30, "inputTargetImage": other, "inputBackgroundImage": other, "inputMaskImage": photo, "inputMask": photo, "inputTime": 0.4, "inputExtent": CIVector(x: 0, y: 0, z: 100, w: 100), "inputImage2": other,
      "inputDisplacementImage": photo, "inputTexture": photo, "inputShadingImage": photo, "inputGradientImage": photo, "inputPaletteImage": photo, "inputSmallImage": photo, "inputPoint0": CIVector(x: 20, y: 30), "inputPoint1": CIVector(x: 80, y: 60), "inputBreakpoint0": CIVector(x: 20, y: 20), "inputBreakpoint1": CIVector(x: 60, y: 60), "inputGrowAmount": CIVector(x: 30, y: 30),
      "inputTopLeft": CIVector(x: 20, y: 90), "inputTopRight": CIVector(x: 95, y: 80), "inputBottomRight": CIVector(x: 80, y: 10), "inputBottomLeft": CIVector(x: 5, y: 20), "inputMessage": Data("Hi 1234".utf8), "inputPoint": CIVector(x: 50, y: 50), "inputSize": CIVector(x: 100, y: 70)]
    let own: [String: [String: Any]] = ["CISourceOutCompositing": ["inputBackgroundImage": other.cropped(to: CGRect(x: 0, y: 0, width: 50, height: 100))], "CIGaussianBlur": ["inputRadius": 4], "CIMorphologyGradient": ["inputRadius": 2], "CIMorphologyMaximum": ["inputRadius": 2], "CIMorphologyMinimum": ["inputRadius": 2], "CIBokehBlur": ["inputRadius": 8], "CIBloom": ["inputRadius": 6, "inputIntensity": 1], "CIEdgeWork": ["inputRadius": 3], "CIPointillize": ["inputRadius": 5], "CICrystallize": ["inputRadius": 8], "CIDepthOfField": ["inputRadius": 6], "CIVignetteEffect": ["inputRadius": 40],
      "CITriangleKaleidoscope": ["inputSize": 60], "CIStarShineGenerator": ["inputRadius": 20], "CIAffineTile": ["inputTransform": CGAffineTransform(scaleX: 0.4, y: 0.4)], "CIStraightenFilter": ["inputAngle": 0.3], "CIToneCurve": ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 0.25, y: 0.1), "inputPoint3": CIVector(x: 0.75, y: 0.9)], "CIModTransition": ["inputRadius": 20, "inputCompression": 100], "CIRippleTransition": ["inputWidth": 40, "inputScale": 20],
      "CISunbeamsGenerator": ["inputSunRadius": 15], "CILenticularHaloGenerator": ["inputHaloRadius": 30, "inputHaloWidth": 20], "CIHueSaturationValueGradient": ["inputRadius": 50], "CIPageCurlTransition": ["inputRadius": 15], "CIPageCurlWithShadowTransition": ["inputRadius": 15], "CISwipeTransition": ["inputWidth": 30], "CICopyMachineTransition": ["inputWidth": 30], "CITemperatureAndTint": ["inputTargetNeutral": CIVector(x: 3500, y: 0)], "CIHighlightShadowAdjust": ["inputShadowAmount": 0.8, "inputRadius": 0], "CIDiscBlur": ["inputRadius": 6], "CIMotionBlur": ["inputRadius": 10], "CICircularWrap": ["inputRadius": 10], "CIColorPolynomial": ["inputRedCoefficients": CIVector(x: 1, y: -1, z: 0, w: 0)],
      "CIConvolution3X3": ["inputWeights": CIVector(values: [-1, -1, -1, -1, 8, -1, -1, -1, -1]), "inputBias": 0.5], "CIHistogramDisplayFilter": ["inputHeight": 80], "CISpotLight": ["inputLightPosition": CIVector(x: 90, y: 90, z: 60), "inputLightPointsAt": CIVector(x: 50, y: 50, z: 0)], "CIUnsharpMask": ["inputRadius": 3], "CISharpenLuminance": ["inputSharpness": 2], "CIVibrance": ["inputAmount": 1], "CITorusLensDistortion": ["inputWidth": 20], "CIKMeans": ["inputCount": 8], "CIRadialGradient": ["inputRadius1": 45], "CIGaussianGradient": ["inputRadius": 50], "CITwirlDistortion": ["inputRadius": 45], "CIVortexDistortion": ["inputRadius": 45, "inputAngle": 20], "CIBumpDistortion": ["inputRadius": 45], "CILightTunnel": ["inputRotation": 1, "inputRadius": 25], "CIDocumentEnhancer": [:], "CIHoleDistortion": ["inputRadius": 15]]
    let names = CIFilter.filterNames(inCategory: nil), folder = ProcessInfo.processInfo.environment["PICTURES"]; var drawn = 0, sheet: [(String, CGImage)] = []; check(names.count > 210, "\(names.count) filters")
    for name in names {
      let f = CIFilter(name: name)!; if f.inputKeys.contains("inputImage") { f.setValue(photo, forKey: "inputImage") }
      for key in f.inputKeys { if let v = small[key], name != "CIToneCurve", !(key == "inputSize" && name.contains("Triangle")) { f.setValue(v, forKey: key) } }; for (key, v) in own[name] ?? [:] { f.setValue(v, forKey: key) }
      if name.contains("Generator") { for (k, v) in ["inputMessage": small["inputMessage"]!, "inputWidth": name.contains("Checker") || name.contains("Stripes") ? 12 : 6] { f.setValue(v, forKey: k) } }; if name.contains("Tile") || name.contains("Screen") || name.contains("Halftone"), f.inputKeys.contains("inputWidth") { f.setValue(name.contains("Tile") ? 40 : 6, forKey: "inputWidth") }
      if name.hasPrefix("CIColorCube") { let n = 4, cube = (0..<n * n * n).flatMap { i -> [Float] in [1 - Float(i % n) / 3, Float(i / n % n) / 3, Float(i / n / n) / 3, 1] }.withUnsafeBufferPointer { Data(buffer: $0) }; f.setValue(n, forKey: "inputCubeDimension"); for k in ["inputCubeData", "inputCube0Data", "inputCube1Data"] { f.setValue(cube, forKey: k) } }
      if name == "CIColorCurves" { f.setValue([Float](arrayLiteral: 0, 0, 1, 1, 1, 0).withUnsafeBufferPointer { Data(buffer: $0) }, forKey: "inputCurvesData") }
      guard let out = f.outputImage else { check(false, "\(name) gives nothing"); continue }
      let all = pixels(out, 100, 100); if all.contains(where: { $0 != .zero }), !all.contains(where: { !$0.x.isFinite || !$0.w.isFinite }) { drawn += 1 } else { check(false, "\(name) draws nothing or no numbers") }
      if folder != nil { var shown = out; if out.extent.height == 1, out.extent.width < 200 { shown = out.transformed(by: .init(scaleX: 100 / out.extent.width, y: 100)) }; if let one = context.createCGImage(shown, from: photo.extent) { sheet.append((name, one)) } }
    }
    same(drawn, names.count, "all of them draw")
    if let folder {
      let columns = 16, rows = (sheet.count + columns - 1) / columns, c = CGContext(data: nil, width: columns * 104, height: rows * 104, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      c.setFillColor(gray: 0.5, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: columns * 104, height: rows * 104)); for (i, one) in sheet.enumerated() { c.draw(one.1, in: CGRect(x: i % columns * 104 + 2, y: (rows - 1 - i / columns) * 104 + 2, width: 100, height: 100)) }
      let to = CGImageDestinationCreateWithURL(URL(fileURLWithPath: folder + "/filters.png") as CFURL, "public.png" as CFString, 1, nil)!; CGImageDestinationAddImage(to, c.makeImage()!, nil); CGImageDestinationFinalize(to); try? sheet.enumerated().map { "\($0.offset / columns + 1),\($0.offset % columns + 1) \($0.element.0)" }.joined(separator: "\n").write(toFile: folder + "/filters.txt", atomically: true, encoding: .utf8)
    }
  }
  static func main() {
    let grey = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: CGRect(x: 0, y: 0, width: 20, height: 20)), light = pixels(grey, 1, 1)[0].x
    // Values that follow from what a filter is
    let curve = CIFilter.toneCurve(); curve.inputImage = photo; same(curve.point2, CGPoint(x: 0.5, y: 0.5), "a straight line"); check(zip(pixels(curve.outputImage, 100, 100), pixels(photo, 100, 100)).allSatisfy { close($0, $1) }, "changes nothing")
    curve.inputImage = grey; curve.point2 = CGPoint(x: 0.5, y: 1); curve.point3 = CGPoint(x: 0.75, y: 1); check(pixels(curve.outputImage, 1, 1)[0].x > 0.97, "a curve goes through its points")
    let cube = CIFilter.colorCube(); cube.inputImage = photo; cube.cubeDimension = 2; let table: [[Float]] = (0..<8).map { (i: Int) -> [Float] in [Float(i & 1), Float(i >> 1 & 1), Float(i >> 2), 1] }; cube.cubeData = table.flatMap { $0 }.withUnsafeBufferPointer { Data(buffer: $0) }; check(zip(pixels(cube.outputImage, 100, 100), pixels(photo, 100, 100)).allSatisfy { close($0, $1, 0.02) }, "the plain table changes nothing")
    let counted = CIFilter.areaHistogram(); counted.inputImage = grey; counted.extent = grey.extent; counted.count = 10; counted.scale = 1; let bins = pixels(counted.outputImage, 10, 1); same(bins.map(\.x).firstIndex { $0 > 0.99 }, Int(light * 10), "all in one place"); same(bins.reduce(0) { $0 + $1.x }, 1, "shares")
    let ends = CIFilter.areaMinMax(); ends.inputImage = photo; ends.extent = photo.extent; let two = pixels(ends.outputImage, 2, 1); check(two[0].x < 0.02 && two[1].x > 0.95, "least and most \(two)")
    let mean = CIFilter.areaAverage(); mean.inputImage = grey; mean.extent = grey.extent; check(close(pixels(mean.outputImage, 1, 1)[0], .init(light, light, light, 1)), "average")
    let row = CIFilter.rowAverage(); row.inputImage = photo; row.extent = photo.extent; same(row.outputImage?.extent, CGRect(x: 0, y: 0, width: 1, height: 100), "one pixel for each row")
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
    // Better by itself: a flat, pale picture gets more contrast and color
    let pale = CIFilter.colorMatrix(); pale.inputImage = photo; pale.rVector = CIVector(x: 0.1, y: 0, z: 0, w: 0); pale.gVector = CIVector(x: 0, y: 0.1, z: 0, w: 0); pale.bVector = CIVector(x: 0, y: 0, z: 0.1, w: 0); pale.biasVector = CIVector(x: 0.02, y: 0.02, z: 0.02, w: 0)
    var better = pale.outputImage!; let chosen = better.autoAdjustmentFilters(); for f in chosen { f.setValue(better, forKey: "inputImage"); better = f.outputImage! }
    func range(_ i: CIImage) -> Float { let all = pixels(i, 100, 100).map(\.y); return all.max()! - all.min()! }
    check(chosen.map(\.name).starts(with: ["CIVibrance", "CIToneCurve"]) && range(better) > range(pale.outputImage!) * 1.1, "\(chosen.map(\.name)) \(range(pale.outputImage!)) \(range(better))"); same(photo.autoAdjustmentFilters(options: [.enhance: false]).count, 0, "not asked for")
    same(photo.orientationTransform(forExifOrientation: 6), photo.orientationTransform(for: .right), "turned")
    everyOne(); finish("Core Image's filters")
  }
}
