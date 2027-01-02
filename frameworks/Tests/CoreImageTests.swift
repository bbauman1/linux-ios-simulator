import CoreImage
import Vision
import CoreImage.CIFilterBuiltins
import CoreImage.CIKernel
import Accelerate.vImage
import MetalPerformanceShaders
import Foundation

/// Counts how often its pixels are worked out
final class Counting: CIImageProcessorKernel {
  nonisolated(unsafe) static var tell: () -> Void = {}
  override class var outputFormat: CIFormat { .RGBA8 }
  override class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws { tell() }
}
final class Halve: CIImageProcessorKernel {
  override class var outputFormat: CIFormat { .RGBAf }
  override class func formatForInput(at input: Int32) -> CIFormat { .RGBAf }
  override class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws {
    guard let input = inputs?.first, let by = arguments?["by"] as? Float else { return }
    for y in 0..<Int(output.region.height) { for x in 0..<Int(output.region.width) {
      output.baseAddress.storeBytes(of: input.baseAddress.load(fromByteOffset: y * input.bytesPerRow + x * 16, as: SIMD4<Float>.self) * by, toByteOffset: y * output.bytesPerRow + x * 16, as: SIMD4<Float>.self)
    } }
  }
}

/// A kernel that runs a Metal filter
final class Threshold: CIImageProcessorKernel {
  override class var outputFormat: CIFormat { .RGBAf }
  override class func formatForInput(at input: Int32) -> CIFormat { .RGBAf }
  override class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws {
    guard let from = inputs?.first?.metalTexture, let to = output.metalTexture, let commands = output.metalCommandBuffer else { return }
    MPSImageThresholdBinary(device: commands.device, thresholdValue: 0.5, maximumValue: 0.75, linearGrayColorTransform: nil).encode(commandBuffer: commands, sourceTexture: from, destinationTexture: to)
  }
}

/// Four pixels in a row, or any small picture, from 8-bit colors with row 0 on top
func picture(_ width: Int, _ height: Int, _ color: (Int, Int) -> [UInt8]) -> CGImage {
  var bytes: [UInt8] = []; for y in 0..<height { for x in 0..<width { bytes += color(x, y) } }
  return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: CGDataProvider(data: Data(bytes) as NSData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
}
func bytes(_ image: CIImage, _ rect: CGRect) -> [[UInt8]] {
  let w = Int(rect.width), h = Int(rect.height); var all = [UInt8](repeating: 0, count: w * h * 4)
  CIContext().render(image, toBitmap: &all, rowBytes: w * 4, bounds: rect, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
  return stride(from: 0, to: all.count, by: 4).map { Array(all[$0..<($0 + 4)]) }
}
func near(_ a: [UInt8], _ b: [UInt8], _ by: Int = 1) -> Bool { zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= by } }

@main struct CoreImageTests {
  static func main() {
    let red: [UInt8] = [255, 0, 0, 255], blue: [UInt8] = [0, 0, 255, 255], grey: [UInt8] = [128, 128, 128, 255]
    // Top row red, bottom row blue, one half clear pixel at the top right
    let small = picture(3, 2) { x, y in x == 2 && y == 0 ? [64, 32, 0, 128] : y == 0 ? red : blue }
    let image = CIImage(cgImage: small), context = CIContext(options: [.priorityRequestLow: true]), all = CGRect(x: 0, y: 0, width: 3, height: 2)
    check(image.extent == all, "extent")
    check(bytes(image, all)[0] == red && bytes(image, all)[3] == blue, "the top row stays on top")
    check(near(bytes(image, all)[2], [64, 32, 0, 128]), "half clear \(bytes(image, all)[2])")
    check(bytes(image, CGRect(x: 0, y: 0, width: 1, height: 1)) == [blue], "y grows upwards")
    let made = context.createCGImage(image, from: image.extent)
    check(made?.width == 3 && made?.height == 2 && bytes(CIImage(cgImage: made!), all) == bytes(image, all), "there and back")
    check(context.createCGImage(image, from: .zero) == nil, "nothing to draw")

    // Orientation, against what ImageIO's numbers mean: .right is turned a quarter clockwise to be upright.
    let turned = image.oriented(.right)
    check(turned.extent == CGRect(x: 0, y: 0, width: 2, height: 3), "turned extent \(turned.extent)")
    check(bytes(turned, turned.extent)[0] == blue && bytes(turned, turned.extent)[1] == red, "clockwise: the left column goes on top, its bottom end first")
    let flipped = bytes(image.oriented(.down), all); check(flipped[5] == red && flipped[2] == blue, "upside down")
    for value in 1...8 { let o = CGImagePropertyOrientation(rawValue: UInt32(value))!; check(image.oriented(o).extent.origin == .zero, "orientation \(value) stays at the corner") }
    for value in 1...8 {  // A picture that is only turned takes a shorter way. Both have to give the same.
      let o = CGImagePropertyOrientation(rawValue: UInt32(value))!, short = image.oriented(o), long = image.transformed(by: image.orientationTransform(for: o))
      let a = context.createCGImage(short, from: short.extent)!, b = context.createCGImage(long, from: long.extent)!, size = CGRect(x: 0, y: 0, width: b.width, height: b.height)
      check(a.width == b.width && zip(bytes(CIImage(cgImage: a), size), bytes(CIImage(cgImage: b), size)).allSatisfy { near($0, $1, 2) }, "orientation \(value) drawn directly")
    }

    // Blur keeps the sum, spreads it by the radius and grows the picture.
    let dot = CIImage(cgImage: picture(41, 41) { x, y in x == 20 && y == 20 ? [255, 255, 255, 255] : [0, 0, 0, 255] })
    let blur = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputRadiusKey: 2.0])!; blur.setValue(dot, forKey: kCIInputImageKey)
    var floats = [SIMD4<Float>](repeating: .zero, count: 41 * 41)
    let light = CIContext(options: [.outputColorSpace: NSNull()])
    floats.withUnsafeMutableBytes { light.render(blur.outputImage!, toBitmap: $0.baseAddress!, rowBytes: 41 * 16, bounds: dot.extent, format: .RGBAf, colorSpace: nil) }
    check(abs(floats.reduce(0) { $0 + $1.x } - 1) < 0.001, "a blur keeps the light")
    check(abs(floats[20 * 41 + 20].x - 1 / (2 * .pi * 4)) < 0.001, "the middle of a Gauss curve \(floats[20 * 41 + 20].x)")
    var spread: Float = 0; for y in 0..<41 { for x in 0..<41 { spread += Float((x - 20) * (x - 20)) * floats[y * 41 + x].x } }
    check(abs(spread.squareRoot() - 2) < 0.05, "spread \(spread.squareRoot())")
    check(blur.outputImage!.extent.contains(dot.extent.insetBy(dx: -5, dy: -5)), "grows")
    let copy = blur.copy() as! CIFilter; copy.setValue(nil, forKey: kCIInputImageKey); check(copy.outputImage == nil && blur.outputImage != nil && copy.name == "CIGaussianBlur", "copies are apart")
    check(CIFilter(name: "CINoSuchFilter") == nil, "wrong name")
    let flat = CIImage(cgImage: picture(8, 8) { _, _ in grey })
    check(near(bytes(flat.clampedToExtent().applyingGaussianBlur(sigma: 3).cropped(to: flat.extent), flat.extent)[0], grey), "clamped edges don't fade")

    // Color
    func one(_ image: CIImage?) -> [UInt8] { image.map { bytes($0, CGRect(x: 0, y: 0, width: 1, height: 1))[0] } ?? [] }
    let tone = CIImage(cgImage: picture(1, 1) { _, _ in [200, 100, 50, 255] })
    check(near(one(tone.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1])), [200, 100, 50, 255]), "nothing changed")
    let mono = one(tone.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])); check(mono[0] == mono[1] && mono[1] == mono[2], "no saturation \(mono)")
    check(near(one(tone.applyingFilter("CIColorInvert")), [174, 240, 251, 255]), "inverted, in linear light as Apple does")
    check(near(one(tone.applyingFilter("CIExposureAdjust", parameters: [kCIInputEVKey: 0])), [200, 100, 50, 255]), "no exposure")
    check(near(one(tone.applyingFilter("CIHueAdjust", parameters: [kCIInputAngleKey: 2 * Double.pi])), [200, 100, 50, 255]), "all the way round")
    let sepia = CIFilter.sepiaTone(); sepia.inputImage = CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 1, height: 1)); sepia.intensity = 1
    check(one(sepia.outputImage)[2] < 250 && one(sepia.outputImage)[0] == 255, "sepia \(one(sepia.outputImage))")

    // Two pictures
    let over = CIImage(color: CIColor(red: 1, green: 0, blue: 0, alpha: 0.5)).cropped(to: CGRect(x: 0, y: 0, width: 1, height: 1)).composited(over: flat)
    check(over.extent == flat.extent && one(over)[0] > 180 && one(over)[1] < 128 && one(over)[3] == 255, "over \(one(over))")
    let multiply = CIFilter.multiplyBlendMode(); multiply.inputImage = tone; multiply.backgroundImage = CIImage(color: .white).cropped(to: tone.extent)
    check(near(one(multiply.outputImage), [200, 100, 50, 255]), "times white")

    // Shape
    let halves = CIFilter.edges(); halves.inputImage = CIImage(cgImage: picture(8, 4) { x, _ in x < 4 ? [0, 0, 0, 255] : [255, 255, 255, 255] })
    let edge = bytes(halves.outputImage!, CGRect(x: 0, y: 1, width: 8, height: 1)); check(edge[1] == [0, 0, 0, 255] && edge[6] == [0, 0, 0, 255] && edge[3] == [255, 255, 255, 255], "edges \(edge)")
    let half = CIFilter.lanczosScaleTransform(); half.inputImage = flat; half.scale = 0.5
    check(half.outputImage?.extent == CGRect(x: 0, y: 0, width: 4, height: 4) && near(bytes(half.outputImage!, CGRect(x: 1, y: 1, width: 1, height: 1))[0], grey), "half the size")
    let gradient = CIFilter.linearGradient(); gradient.point0 = .zero; gradient.point1 = CGPoint(x: 100, y: 0); gradient.color0 = .black; gradient.color1 = .white
    let line = bytes(gradient.outputImage!, CGRect(x: 0, y: 0, width: 100, height: 1)); check(line[0][0] < 30 && line[99][0] > 250 && zip(line, line.dropFirst()).allSatisfy { $0[0] <= $1[0] }, "gradient")

    // QR codes. QR_FOLDER keeps them, for a reader that isn't ours.
    for (index, (text, level)) in [("https://example.com", "M"), ("A", "L"), (String(repeating: "Quite a long text, 1234. ", count: 12), "Q"), ("Grüße 👋", "H"), (String(repeating: "x", count: 2000), "L")].enumerated() {
      let qr = CIFilter.qrCodeGenerator(); qr.message = Data(text.utf8); qr.correctionLevel = level
      let code = qr.outputImage
      if let code {
        let reader = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])!
        let white = CIImage.white.cropped(to: CGRect(x: -200, y: -200, width: 1400, height: 1400))
        for (name, change) in [("small", CGAffineTransform(scaleX: 2, y: 2)), ("large", .init(scaleX: 6.3, y: 6.3)), ("turned", .init(rotationAngle: 0.5).scaledBy(x: 4, y: 4)), ("upside down", .init(rotationAngle: .pi).scaledBy(x: 5, y: 5)), ("mirrored", .init(scaleX: -5, y: 5))] {
          let shown = code.transformed(by: change), moved = shown.transformed(by: .init(translationX: 40 - shown.extent.minX, y: 60 - shown.extent.minY))
          let found = reader.features(in: moved.composited(over: white)).compactMap { $0 as? CIQRCodeFeature }
          check(found.count == 1 && found[0].messageString == text && moved.extent.integral.insetBy(dx: -4, dy: -4).contains(found[0].bounds), "code \(index) read when \(name): \(found.count) \(found.first?.messageString?.prefix(20) ?? "nothing")")
        }
        // A tenth of a small code covered: the check bytes make up for it
        if level == "H" { let big = code.transformed(by: .init(scaleX: 8, y: 8)), spot = CIImage.black.cropped(to: CGRect(x: big.extent.midX, y: big.extent.midY, width: 40, height: 40))
          check((reader.features(in: spot.composited(over: big)).first as? CIQRCodeFeature)?.messageString == text, "a dirty code") }
      }
      check(code != nil && Int(code!.extent.width - 2 - 17) % 4 == 0, "code \(index)")
      if let folder = ProcessInfo.processInfo.environment["QR_FOLDER"], let code, let png = context.pngRepresentation(of: code.transformed(by: .init(scaleX: 8, y: 8)), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!) { try? png.write(to: URL(fileURLWithPath: "\(folder)/\(index).png")); try? text.write(toFile: "\(folder)/\(index).txt", atomically: true, encoding: .utf8) }
    }
    let first = CIFilter(name: "CIQRCodeGenerator")!; first.setValue("https://example.com".data(using: .ascii), forKey: "inputMessage"); check(first.outputImage?.extent.width == 27, "version 2 and a white edge \(first.outputImage?.extent.width ?? 0)")
    let shown = first.outputImage!.transformed(by: .init(scaleX: 10, y: 10)), barcodes = VNDetectBarcodesRequest()
    try? VNImageRequestHandler(ciImage: shown).perform([barcodes])
    let code = barcodes.results?.first
    check(barcodes.results?.count == 1 && code?.payloadStringValue == "https://example.com" && code?.symbology == .qr, "Vision reads it: \(code?.payloadStringValue ?? "nothing")")
    check(code.map { abs($0.boundingBox.minX - 1 / 27) < 0.01 && abs($0.boundingBox.width - 25 / 27) < 0.02 && $0.topLeft.y > 0.9 && $0.bottomRight.x > 0.9 } ?? false, "its place, from 0 to 1: \(code?.boundingBox ?? .zero)")
    barcodes.regionOfInterest = CGRect(x: 0, y: 0, width: 0.5, height: 0.5); try? VNImageRequestHandler(ciImage: shown).perform([barcodes])
    check(barcodes.results?.isEmpty == true, "only looks in the region of interest")
    let wide = shown.composited(over: CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: 540, height: 270))); barcodes.regionOfInterest = CGRect(x: 0, y: 0, width: 0.5, height: 1)
    try? VNImageRequestHandler(ciImage: wide).perform([barcodes])
    let place = barcodes.results?.first?.boundingBox ?? CGRect.zero, placeLeft = 0.5 / 27, placeWidth = 12.5 / 27
    check(abs(place.minX - placeLeft) < 0.01 && abs(place.width - placeWidth) < 0.02, "a place in the whole picture: \(place)")
    let faces = VNDetectFaceRectanglesRequest(); try? VNImageRequestHandler(ciImage: shown).perform([faces]); check(faces.results?.isEmpty == true, "no faces")
    let pattern = picture(300, 300) { x, y in let v = UInt8(x * y & 255); return [v, v, v, 255] }
    check(CIDetector(ofType: CIDetectorTypeQRCode, context: nil)!.features(in: CIImage(cgImage: pattern)).isEmpty, "no code in a pattern")
    let long = CIFilter.qrCodeGenerator(); long.message = Data(count: 3000); check(long.outputImage == nil, "too long")
    // The usual way to find a picture's average color: numbers stay as they are
    let duo = CIImage(cgImage: picture(2, 1) { x, _ in x == 0 ? [200, 100, 0, 255] : [100, 100, 50, 255] }), mean = duo.applyingFilter("CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: duo.extent)])
    func corner(_ options: [CIContextOption: Any], _ image: CIImage) -> [UInt8] { var p = [UInt8](repeating: 0, count: 4); CIContext(options: options).render(image, toBitmap: &p, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil); return p }
    check(corner([.workingColorSpace: NSNull()], mean) == [150, 100, 25, 255], "an average without color spaces: \(corner([.workingColorSpace: NSNull()], mean))")
    check(corner([:], duo) == [200, 100, 0, 255], "a bitmap without a color space takes the context's: \(corner([:], duo))")
    check(corner([.workingColorSpace: NSNull()], CIImage(color: CIColor(red: 0.2, green: 0.4, blue: 0.6))) == [51, 102, 153, 255], "a color without a working space")
    // Comparing pictures, as swift-snapshot-testing does
    let raw = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
    func value(_ image: CIImage) -> Float {
      var small = try! vImage_Buffer(width: 1, height: 1, bitsPerPixel: 16), out = try! vImage_Buffer(width: 1, height: 1, bitsPerPixel: 32); defer { small.free(); out.free() }
      raw.render(image, toBitmap: small.data, rowBytes: small.rowBytes, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .Rh, colorSpace: nil)
      return vImageConvert_Planar16FtoPlanarF(&small, &out, 0) == kvImageNoError ? out.data.load(as: Float.self) : -1
    }
    let one = CIImage(cgImage: picture(4, 1) { x, _ in x == 0 ? [255, 255, 255, 255] : red }), two = CIImage(cgImage: picture(4, 1) { x, _ in x == 0 ? [0, 0, 0, 255] : red })
    let delta = one.applyingFilter("CILabDeltaE", parameters: ["inputImage2": two]), whole = [kCIInputExtentKey: delta.extent]
    check(abs(value(delta.applyingFilter("CIAreaMaximum", parameters: whole)) - 100) < 0.1, "white and black are 100 apart: \(value(delta))")
    check(abs(value(delta.applyingFilter("CIAreaAverage", parameters: whole)) - 25) < 0.1 && value(delta.applyingFilter("CIAreaMinimum", parameters: whole)) == 0, "mean and least")
    let near1 = CIImage(cgImage: picture(1, 1) { _, _ in [200, 100, 50, 255] }), near2 = CIImage(cgImage: picture(1, 1) { _, _ in [202, 101, 50, 255] }), little = value(near1.applyingFilter("CILabDeltaE", parameters: ["inputImage2": near2]))
    check(little > 0.2 && little < 1, "hardly seen: \(little)")
    let halved = try! Halve.apply(withExtent: one.extent, inputs: [one], arguments: ["by": Float(0.5)]); check(abs(value(halved) - 0.5) < 0.001, "a kernel of its own")
    let cut = try! Threshold.apply(withExtent: one.extent, inputs: [one], arguments: nil); check(abs(value(cut) - 0.75) < 0.001, "a kernel that runs Metal: \(value(cut))")
    let start = Date(); let big = CIImage(cgImage: picture(1000, 1000) { x, y in [UInt8(x & 255), UInt8(y & 255), 0, 255] }).applyingGaussianBlur(sigma: 8); _ = context.createCGImage(big, from: CGRect(x: 0, y: 0, width: 1000, height: 1000))
    print("1000 x 1000 blurred by 8 in \(Int(Date().timeIntervalSince(start) * 1000)) ms with the picture's own making")
    // From memory, and into a destination
    let spots = Data([255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 255, 255, 255, 255]), four = CIImage(bitmapData: spots, bytesPerRow: 8, size: CGSize(width: 2, height: 2), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
    var memory = [UInt8](repeating: 9, count: 4 * 4 * 4); func pixel(_ x: Int, _ y: Int) -> [UInt8] { Array(memory[(y * 4 + x) * 4..<(y * 4 + x) * 4 + 4]) }
    let plain = CIContext(options: [.workingColorSpace: NSNull()])
    try! memory.withUnsafeMutableBytes { bytes in
      let place = CIRenderDestination(bitmapData: bytes.baseAddress!, width: 4, height: 4, bytesPerRow: 16, format: .RGBA8)
      try plain.startTask(toClear: place).waitUntilCompleted(); let info = try plain.startTask(toRender: four, from: four.extent, to: place, at: CGPoint(x: 1, y: 2)).waitUntilCompleted(); same(info.pixelsProcessed, 4, "four pixels are drawn")
    }
    same(pixel(1, 0), [255, 0, 0, 255], "the first row of memory is the top"); same(pixel(2, 1), [255, 255, 255, 255], "the last"); same(pixel(0, 0), [0, 0, 0, 0], "cleared around it")
    try! memory.withUnsafeMutableBytes { bytes in
      let place = CIRenderDestination(bitmapData: bytes.baseAddress!, width: 4, height: 4, bytesPerRow: 16, format: .RGBA8); place.isFlipped = true
      try plain.startTask(toRender: four, from: CGRect(x: 0, y: 0, width: 1, height: 1), to: place, at: .zero)
    }
    same(pixel(0, 0), [0, 0, 255, 255], "flipped, the origin is on top"); same(pixel(1, 0), [255, 0, 0, 255], "the rest stays as it was")
    // Colors and vectors as texts
    same(CIColor(red: 0.2, green: 0.4, blue: 0.6).stringRepresentation, "0.2 0.4 0.6 1", "a color's text"); same(CIColor(string: "0.5 0.7 0.3"), CIColor(red: 0.5, green: 0.7, blue: 0.3), "a color from a text without alpha")
    same(CIColor(string: "none").alpha, 0, "a text without numbers is clear"); same(CIVector(x: 1, y: 0.5, z: 0.3).stringRepresentation, "[1 0.5 0.3]", "a vector's text")
    same(CIVector(string: "[1 0.5 -3]").z, -3, "a vector from a text"); let turn = CGAffineTransform(a: 1, b: 2, c: 3, d: 4, tx: 5, ty: 6); same(CIVector(cgAffineTransform: turn).cgAffineTransformValue, turn, "a vector as a transform")
    // Surfaces, other properties, pixels that are worked out once, and colors by lightness
    let surface = IOSurface(properties: [.width: 4, .height: 2, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA])!, onto = CIRenderDestination(ioSurface: surface)
    same([onto.width, onto.height], [4, 2], "a surface to draw into")
    plain.render(CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 2)), to: surface, bounds: CGRect(x: 0, y: 0, width: 4, height: 2), colorSpace: nil)
    let painted = CIImage(ioSurface: surface); same(painted.extent.size, CGSize(width: 4, height: 2), "a picture of a surface")
    func firstPixel(_ i: CIImage) -> [UInt8] { var b = [UInt8](repeating: 0, count: 4); plain.render(i, toBitmap: &b, rowBytes: 4, bounds: CGRect(x: 1, y: 1, width: 1, height: 1), format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)); return b }
    same(firstPixel(painted), [255, 0, 0, 255], "its color"); let told = painted.settingProperties(["Author": "me"]).settingContentHeadroom(2)
    same(told.properties["Author"] as? String, "me", "other properties"); same(told.contentHeadroom, 2, "its headroom"); same(firstPixel(told), [255, 0, 0, 255], "the same pixels"); check(painted.properties["Author"] == nil, "the first one is as it was")
    var times = 0; Counting.tell = { times += 1 }; let counted = try! Counting.apply(withExtent: CGRect(x: 0, y: 0, width: 4, height: 4), inputs: nil, arguments: nil).insertingIntermediate(); _ = firstPixel(counted); _ = firstPixel(counted); same(times, 1, "kept pixels")
    let back = firstPixel(painted.convertingWorkingSpaceToLab().convertingLabToWorkingSpace()); check(back[0] >= 254 && back[1] <= 1 && back[2] <= 1, "there and back by lightness: \(back)")
    let sign = CIFilter(name: "CIQRCodeGenerator")!; sign.setValue(Data("tap".utf8), forKey: "inputMessage"); sign.setValue("H", forKey: "inputCorrectionLevel")
    let seen = CIDetector(ofType: CIDetectorTypeQRCode, context: nil)!.features(in: sign.outputImage!.transformed(by: CGAffineTransform(scaleX: 8, y: 8))).first as? CIQRCodeFeature
    same(seen?.symbolDescriptor?.errorCorrectionLevel, .levelH, "what a code is made of"); check(CIFilter(name: "CIBloom")!.isEnabled, "filters are on")
    finish("CoreImage")
  }
}
