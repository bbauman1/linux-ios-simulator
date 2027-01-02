import CoreImage
import Foundation
import Metal

// An app's own Core Image kernels, in both languages.
private let context = CIContext(options: [.workingColorSpace: NSNull()])
private func pixels(_ image: CIImage?, _ w: Int, _ h: Int) -> [SIMD4<Float>] {
  var out = [SIMD4<Float>](repeating: .zero, count: w * h); guard let image else { return [] }
  out.withUnsafeMutableBytes { context.render(image, toBitmap: $0.baseAddress!, rowBytes: w * 16, bounds: CGRect(x: 0, y: 0, width: w, height: h), format: .RGBAf, colorSpace: nil) }
  return out  // the top row first
}
private func near(_ a: SIMD4<Float>?, _ b: SIMD4<Float>, _ what: String, line: Int = #line) { guard let a else { return check(false, "\(what): nothing", line: line) }; let d = a - b; check(max(abs(d.x), abs(d.y), abs(d.z), abs(d.w)) < 0.006, "\(what): \(a), expected \(b)", line: line) }
private final class Half: CIImageProcessorKernel {
  override class var outputFormat: CIFormat { .RGBAf }
  override class func formatForInput(at input: Int32) -> CIFormat { .RGBAf }
  override class func roiTileArray(forInput input: Int32, arguments: [String: Any]?, outputRect r: CGRect) -> [CIVector] { arguments?["tiles"] == nil ? [] : [CIVector(cgRect: r), CIVector(cgRect: r.offsetBy(dx: 1, dy: 0))] }
  override class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws {
    guard let one = inputs?.last, let to = output.pixelBuffer, let from = one.pixelBuffer else { return }
    check(one.roiTileIndex == one.roiTileCount - 1 && one.digest == one.digest && one.digest != 0, "tiles of an input")
    CVPixelBufferLockBaseAddress(to, []); defer { CVPixelBufferUnlockBaseAddress(to, []) }
    let a = CVPixelBufferGetBaseAddress(from)!, b = CVPixelBufferGetBaseAddress(to)!
    for y in 0..<CVPixelBufferGetHeight(to) { for x in 0..<(CVPixelBufferGetWidth(to) * 4) { (b + y * CVPixelBufferGetBytesPerRow(to)).storeBytes(of: (a + y * CVPixelBufferGetBytesPerRow(from)).load(fromByteOffset: x * 4, as: Float.self) / 2, toByteOffset: x * 4, as: Float.self) } }
  }
  override class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, outputs: [any CIImageProcessorOutput]) throws {
    for (i, o) in outputs.enumerated() { let n = Int(o.region.width * o.region.height) * 4; for k in 0..<n { o.baseAddress.storeBytes(of: Float(i + 1) / 4, toByteOffset: k * 4, as: Float.self) } }
  }
  override class func outputFormat(at index: Int32, arguments: [String: Any]?) -> CIFormat { .RGBAf }
}

@main struct KernelTests {
  static func main() throws {
    // Left half red, right half blue, 8 by 4
    let size = CGRect(x: 0, y: 0, width: 8, height: 4)
    let picture = CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4)).composited(over: CIImage(color: CIColor(red: 0, green: 0, blue: 1)).cropped(to: size))
    let red = SIMD4<Float>(1, 0, 0, 1), blue = SIMD4<Float>(0, 0, 1, 1)

    // The older language
    let color = CIColorKernel(source: """
      // A comment with a kernel vec4 in it
      const float HALF = 0.5;
      float some(float half, inout float other) { other = half * 2.0; return mod(half, 1.0); }
      kernel vec4 swap(__sample s, float amount, __color tint) {
        float rest; float a = some(amount, rest);
        vec3 c = mix(s.rgb, s.bgr, a);
        return vec4(c, s.a) * tint + vec4(0.0, rest - rest, 0.0, 0.0) * HALF;
      }
      """)
    same(color?.name, "swap", "its name")
    let swapped = pixels(color?.apply(extent: size, arguments: [picture, 0.25, CIColor.white]), 8, 4)
    near(swapped.first, .init(0.75, 0, 0.25, 1), "a color kernel"); near(swapped.last, .init(0.25, 0, 0.75, 1), "its other side")
    near(pixels(color?.apply(extent: size, arguments: [picture, CGFloat(0.25), CIColor(red: 1, green: 1, blue: 1, alpha: 0.5)]), 8, 4).first, .init(0.375, 0, 0.125, 0.5), "a clear color")
    check(color?.apply(extent: size, arguments: [picture]) == nil, "too few arguments")
    check(pixels(color?.apply(extent: CGRect(x: 2, y: 0, width: 2, height: 4), arguments: [picture, 0, CIColor.white]), 8, 4).prefix(8).map(\.w) == [0, 0, 1, 1, 0, 0, 0, 0], "only its extent")

    let warp = CIWarpKernel(source: "kernel vec2 mirror(float width) { vec2 p = destCoord(); return vec2(width - p.x, p.y); }")
    let mirrored = pixels(warp?.apply(extent: size, roiCallback: { _, r in CGRect(x: 8 - r.maxX, y: r.minY, width: r.width, height: r.height) }, image: picture, arguments: [8]), 8, 4)
    near(mirrored.first, blue, "a warp kernel"); near(mirrored.last, red, "its other side")

    var asked: [Int32] = []
    let general = CIKernel(source: """
      float weight(float x) { return 1.0 / x; }
      vec2 here() { return destCoord(); }
      kernel vec4 blur(sampler image, sampler other, float r) {
        vec4 sum = vec4(0.0);
        for (float x = -r; x <= r; x += 1.0) { sum += sample(image, samplerTransform(image, here() + vec2(x, 0.0))); }
        return sum * weight(2.0 * r + 1.0) + sample(other, samplerCoord(other)) * (samplerSize(other).x - 8.0);
      }
      """)
    let blurred = pixels(general?.apply(extent: size, roiCallback: { i, r in asked.append(i); return r.insetBy(dx: -1, dy: 0) }, arguments: [picture, picture, 1]), 8, 4)
    near(blurred.dropFirst(3).first, .init(2 / 3, 0, 1 / 3, 1), "a general kernel"); near(blurred.first, .init(2 / 3, 0, 0, 2 / 3), "nothing outside the picture"); same(Set(asked), [0, 1], "the samplers' places")
    same(CIKernel.makeKernels(source: "kernel vec4 a(__sample s) { return s; } kernel vec2 b() { return destCoord(); } kernel vec4 c(sampler s) { return sample(s, samplerCoord(s)); }")?.map { "\(type(of: $0)) \($0.name)" }, ["CIColorKernel a", "CIWarpKernel b", "CIKernel c"], "several kernels")
    check(CIColorKernel(source: "kernel vec4 c(sampler s) { return sample(s, samplerCoord(s)); }") == nil && CIWarpKernel(source: "kernel vec4 a(__sample s) { return s; }") == nil && CIKernel(source: "nothing") == nil, "kernels of another kind")
    near(pixels(CIFilter(name: "CIColorInvert")!.apply(CIKernel(source: "kernel vec4 c(sampler s) { return sample(s, samplerCoord(s)).bgra; }")!, arguments: [CISampler(image: picture, options: [kCISamplerWrapMode: kCISamplerWrapClamp])], options: [kCIApplyOptionExtent: CIVector(x: 0, y: 0, z: 20, w: 20)]), 20, 4).last, red, "a filter that applies a kernel, past the picture's edge")

    // Metal
    let source = """
      #include <CoreImage/CoreImage.h>
      using namespace metal;
      static float3 turned(float3 c) { return c.gbr; }
      extern "C" { namespace coreimage {
        float4 turn(sample_t s, constant float *table, int2 k) { return float4(turned(s.rgb) * table[k.y], s.a); }
        float2 up(destination dest) { return dest.coord() - float2(0, 2); }
      } }
      [[ stitchable ]] half4 general(coreimage::sampler_h src, coreimage::destination dest) { return src.sample(src.transform(dest.coord() + float2(4, 0))) * (src.extent().z == 8 ? 1.0h : 0.5h); }
      [[ stitchable ]] half4 over(coreimage::sample_h a, coreimage::sample_h b) { return coreimage::premultiply(half4(a.rgb * 0.5h + b.rgb * 0.5h, a.a)); }
      """
    let kernels = try CIKernel.kernels(withMetalString: source)
    same(kernels.map { "\(type(of: $0)) \($0.name)" }, ["CIColorKernel turn", "CIWarpKernel up", "CIKernel general", "CIColorKernel over"], "kernels in Metal")
    let table: [Float] = [0, 0.5]
    near(pixels((kernels[0] as? CIColorKernel)?.apply(extent: size, arguments: [picture, table.withUnsafeBytes { Data($0) }, CIVector(x: 0, y: 1)]), 8, 4).last, .init(0, 0.5, 0, 1), "with a table")
    let up = pixels((kernels[1] as? CIWarpKernel)?.apply(extent: size, roiCallback: { $1 }, image: picture, arguments: []), 8, 4)
    near(up.first, red, "moved up"); same(up.last, .zero, "and empty below")
    near(pixels(kernels[2].apply(extent: size, roiCallback: { $1.offsetBy(dx: 4, dy: 0) }, arguments: [picture]), 8, 4).first, blue, "a stitchable kernel")
    near(pixels((kernels[3] as? CIColorKernel)?.apply(extent: size, arguments: [picture, CIImage(color: .green)]), 8, 4).first, .init(0.5, 0.5, 0, 1), "two pictures, one without an end")
    do { _ = try CIKernel.kernels(withMetalString: "#include <CoreImage/CoreImage.h>\nextern \"C\" float4 a(coreimage::sample_t s) { return t; }"); check(false, "an error in a source") } catch { check("\(error)".contains("t") && !error.localizedDescription.isEmpty, "an error in a source") }

    // From the app's library
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("kernels-\(getpid())"); try FileManager.default.createDirectory(at: file, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: file) }
    try source.write(to: file.appendingPathComponent("a.metal"), atomically: true, encoding: .utf8)
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["python3", ProcessInfo.processInfo.environment["TAPSIM_METALC"]!, file.appendingPathComponent("a.metal").path, "-o", file.appendingPathComponent("default.metallib").path]
    try p.run(); p.waitUntilExit(); let data = try Data(contentsOf: file.appendingPathComponent("default.metallib"))
    same(Set(CIKernel.kernelNames(fromMetalLibraryData: data)), ["turn", "up", "general", "over"], "the library's kernels")
    near(pixels(try CIKernel(functionName: "general", fromMetalLibraryData: data).apply(extent: size, roiCallback: { $1.offsetBy(dx: 4, dy: 0) }, arguments: [picture]), 8, 4).first, blue, "a kernel from it")
    check((try? CIKernel(functionName: "none", fromMetalLibraryData: data)) == nil && (try? CIColorKernel(functionName: "up", fromMetalLibraryData: data)) == nil, "names that don't fit")

    // Mixing two pictures
    let half = CIImage(color: CIColor(red: 0, green: 1, blue: 0, alpha: 0.5)).cropped(to: size)
    near(pixels(CIBlendKernel.sourceOver.apply(foreground: half, background: picture), 8, 4).first, .init(0.5, 0.5, 0, 1), "source over"); near(pixels(CIBlendKernel.destinationOver.apply(foreground: half, background: picture), 8, 4).first, red, "destination over")
    near(pixels(CIBlendKernel.exclusiveOr.apply(foreground: half, background: picture), 8, 4).first, .init(0.5, 0, 0, 0.5), "exclusive or"); near(pixels(CIBlendKernel.lighterColor.apply(foreground: half, background: picture), 8, 4).first, .init(0.5, 0.5, 0, 1), "lighter color"); near(pixels(CIBlendKernel.darkerColor.apply(foreground: half, background: picture), 8, 4).first, red, "darker color")
    near(pixels(CIBlendKernel.componentAdd.apply(foreground: half, background: picture), 8, 4).first, .init(1, 0.5, 0, 1.5), "sums"); near(pixels(CIBlendKernel.componentMultiply.apply(foreground: half, background: picture), 8, 4).first, .init(0, 0, 0, 0.5), "products")
    near(pixels(CIBlendKernel(source: "kernel vec4 m(__sample f, __sample b) { return (f + b) / 2.0; }")?.apply(foreground: half, background: picture), 8, 4).first, .init(0.5, 0.25, 0, 0.75), "an app's own")

    // What stays from picture to picture
    let kept = CIImageAccumulator(extent: size, format: .RGBAf)!; kept.setImage(picture); kept.setImage(kept.image().applyingFilter("CIColorInvert"), dirtyRect: CGRect(x: 0, y: 0, width: 2, height: 4))
    near(pixels(kept.image(), 8, 4).first, .init(0, 1, 1, 1), "an accumulator's new part"); near(pixels(kept.image(), 8, 4).last, blue, "and its old one"); kept.clear(); same(pixels(kept.image(), 8, 4).first, .zero, "cleared")
    same(CIFilterShape(rect: size).insetBy(x: 1, y: 1).union(with: CGRect(x: 0, y: 0, width: 2, height: 2)).extent, CGRect(x: 0, y: 0, width: 7, height: 3), "shapes")

    // Processors with tiles and with several results
    near(pixels(try Half.apply(withExtent: size, inputs: [picture], arguments: nil), 8, 4).first, red / 2, "through pixel buffers"); near(pixels(try Half.apply(withExtent: size, inputs: [picture], arguments: ["tiles": 1]), 8, 4)[3], blue / 2, "the second tile of the input")
    let tiled = try Half.apply(tiledExtent: [CIVector(x: 0, y: 0, z: 4, w: 4), CIVector(x: 4, y: 0, z: 4, w: 4)], inputs: [picture], arguments: nil); same(tiled.extent, size, "tiles"); near(pixels(tiled, 8, 4).last, blue / 2, "the last one")
    same(try Half.apply(withExtents: [CIVector(x: 0, y: 0, z: 2, w: 2), CIVector(x: 0, y: 0, z: 4, w: 4)], inputs: nil, arguments: nil).map { pixels($0, 2, 2)[0].x }, [0.25, 0.5], "two results")
    // Contexts and colors in other spaces
    let plain = CIContext(), space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!
    same(context.workingColorSpace == nil, true, "no working space"); same(plain.workingColorSpace?.name as String?, "kCGColorSpaceLinearSRGB", "the usual one"); same(plain.workingFormat, .RGBAh, "its format"); same(CIContext(options: [.workingFormat: CIFormat.RGBAf]).workingFormat, .RGBAf, "another format")
    let bright = CIColor(red: 2, green: 0.5, blue: -0.25, alpha: 1, colorSpace: space); same(bright?.colorSpace, space, "a color's space"); check(CIColor(red: 1, green: 1, blue: 1, colorSpace: CGColorSpaceCreateDeviceGray()) == nil, "not in gray")
    var one = SIMD4<Float>.zero; plain.render(CIImage(color: bright!), toBitmap: &one, rowBytes: 16, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBAf, colorSpace: space); near(one, .init(2, 0.5, -0.25, 1), "brighter than white")
    plain.render(CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).matchedToWorkingSpace(from: CGColorSpace(name: CGColorSpace.sRGB)!)!.matchedFromWorkingSpace(to: CGColorSpace(name: CGColorSpace.sRGB)!)!, toBitmap: &one, rowBytes: 16, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBAf, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)); near(one, .init(0.5, 0.5, 0.5, 1), "there and back")
    let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    let sepia = CIFilter(name: "CISepiaTone")!; sepia.setValue(0.25, forKeyPath: "inputIntensity"); same(sepia.value(forKeyPath: "inputIntensity") as? Double, 0.25, "a value by its path")
    let stored = CGImageSourceCreateWithData(plain.pngRepresentation(of: picture, format: .RGBA8, colorSpace: srgb)! as NSData, nil)!
    same([CIImage(cgImageSource: stored, index: 0, options: [:]).extent.size, CIImage(cgImageSource: stored, index: 7).extent.size], [picture.extent.size, .zero], "a picture of an image source")
    for (data, what) in [(plain.tiffRepresentation(of: picture, format: .RGBA8, colorSpace: srgb), "TIFF"), (plain.heifRepresentation(of: picture, format: .RGBA8, colorSpace: srgb), "HEIF")] { same(data.flatMap { CIImage(data: $0) }?.extent, size, what) }
    same(plain.createCGImage(picture, from: size, format: .RGBA8, colorSpace: srgb, deferred: true)?.width, 8, "a picture for later")
    finish("Core Image kernels")
  }
}
