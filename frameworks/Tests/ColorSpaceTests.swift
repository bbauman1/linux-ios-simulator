import CoreGraphics
import Foundation

@main struct ColorSpaceTests {
  static func space(_ name: CFString) -> CGColorSpace { CGColorSpace(name: name)! }
  static func color(_ s: CGColorSpace, _ v: [CGFloat]) -> CGColor { CGColor(colorSpace: s, components: v)! }
  static func to(_ c: CGColor, _ s: CGColorSpace) -> [Double] { (c.converted(to: s, intent: .defaultIntent, options: nil)?.components ?? []).map { (Double($0) * 1000).rounded() / 1000 } }
  static func near(_ a: [Double], _ b: [Double], _ by: Double, _ what: String) { check(a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by }, "\(what): \(a) isn't near \(b)") }

  static func near(_ a: [Double], _ b: [Double], _ what: String) { near(a, b, 0.003, what) }

  static func main() {
    let srgb = space(CGColorSpace.sRGB), red = color(srgb, [1, 0, 0, 1]), p3 = space(CGColorSpace.displayP3)
    let literals: [CGColor] = [#colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)]
    check(literals[0].components ?? [] == [1, 0, 0, 1], "a color literal")
    // Known values, from the standards and from published tables
    near(to(red, p3), [0.9175, 0.2003, 0.1386, 1], "sRGB's red in P3")
    near(to(red, space(CGColorSpace.adobeRGB1998)), [0.8586, 0, 0, 1], "in Adobe RGB")
    near(to(red, space(CGColorSpace.itur_2020)), [0.792, 0.231, 0.074, 1], 0.01, "in Rec. 2020")
    near(to(red, space(CGColorSpace.genericXYZ)), [0.4361, 0.2225, 0.0139, 1], 0.001, "in XYZ under D50")
    near(to(red, space(CGColorSpace.genericLab)), [54.29, 80.81, 69.89, 1], 0.1, "in Lab")
    near(to(color(srgb, [1, 1, 1, 0.5]), space(CGColorSpace.genericLab)), [100, 0, 0, 0.5], 0.05, "white in Lab")
    near(to(color(srgb, [0.5, 0.5, 0.5, 1]), space(CGColorSpace.linearSRGB)), [0.214, 0.214, 0.214, 1], "linear")
    near(to(color(srgb, [0.5, 0.5, 0.5, 1]), space(CGColorSpace.linearGray)), [0.214, 1], "linear gray")
    near(to(color(srgb, [1, 1, 1, 1]), space(CGColorSpace.itur_2100_PQ)), [0.581, 0.581, 0.581, 1], "ordinary white in PQ")
    near(to(color(srgb, [1, 1, 1, 1]), space(CGColorSpace.itur_2100_HLG)), [0.75, 0.75, 0.75, 1], 0.005, "and in HLG")
    // Beyond sRGB
    let vivid = color(p3, [0, 1, 0, 1])
    near(to(vivid, srgb), [0, 1, 0, 1], 0.02, "clipped"); near(to(vivid, space(CGColorSpace.extendedSRGB)), [-0.511, 1.018, -0.311, 1], "not clipped")
    let bright = to(vivid, space(CGColorSpace.extendedLinearSRGB)); check(bright[0] < -0.2 && bright[1] > 1.04, "linear and not clipped")

    // Every space: there and back
    for name in [CGColorSpace.displayP3, CGColorSpace.adobeRGB1998, CGColorSpace.itur_2020, CGColorSpace.itur_709, CGColorSpace.rommrgb, CGColorSpace.acescgLinear, CGColorSpace.dcip3, CGColorSpace.genericRGBLinear, CGColorSpace.genericXYZ,
                 CGColorSpace.genericLab, CGColorSpace.itur_2100_PQ, CGColorSpace.itur_2100_HLG, CGColorSpace.displayP3_PQ, CGColorSpace.extendedLinearITUR_2020, CGColorSpace.linearDisplayP3, CGColorSpace.coreMedia709] {
      let mine: [Double] = [0.25, 0.6, 0.4, 0.75], there = color(srgb, mine.map { CGFloat($0) }).converted(to: space(name), intent: .defaultIntent, options: nil)!
      near(to(there, srgb), mine, "\(name)")
    }
    let cmyk = color(srgb, [0.2, 0.4, 0.1, 1]).converted(to: space(CGColorSpace.genericCMYK), intent: .defaultIntent, options: nil)!
    same(cmyk.numberOfComponents, 5, "CMYK"); near(to(cmyk, srgb), [0.2, 0.4, 0.1, 1], "CMYK and back"); check(red.converted(to: CGColorSpace(patternBaseSpace: nil)!, intent: .defaultIntent, options: nil) == nil, "patterns have no colors")

    // Spaces from numbers
    let white: [CGFloat] = [0.9505, 1, 1.089], gamma: [CGFloat] = [2.2, 2.2, 2.2], matrix: [CGFloat] = [0.4124, 0.2126, 0.0193, 0.3576, 0.7152, 0.1192, 0.1805, 0.0722, 0.9505]
    let own = CGColorSpace(calibratedRGBWhitePoint: white, blackPoint: nil, gamma: gamma, matrix: matrix)!
    same(own.name as String?, nil, "no name"); same(own.model, .rgb, "model"); near(to(color(own, [1, 0.5, 0, 1]), srgb), [1, 0.504, 0, 1], 0.004, "calibrated RGB")
    let gray = CGColorSpace(calibratedGrayWhitePoint: white, blackPoint: nil, gamma: 1)!; same(gray.numberOfComponents, 1, "gray"); near(to(color(gray, [0.214, 1]), srgb), [0.5, 0.5, 0.5, 1], "calibrated gray")
    let lab = CGColorSpace(labWhitePoint: white, blackPoint: nil, range: nil)!; same(lab.model, .lab, "Lab"); near(to(color(lab, [50, 0, 0, 1]), srgb), [0.466, 0.466, 0.466, 1], "gray in Lab")

    // Profiles
    let data = srgb.copyICCData()! as Data
    same(data.count, Int(data[0]) << 24 | Int(data[1]) << 16 | Int(data[2]) << 8 | Int(data[3]), "size in the header"); same(String(decoding: data[36..<40], as: UTF8.self), "acsp", "signature")
    try? data.write(to: URL(fileURLWithPath: NSTemporaryDirectory() + "srgb.icc"))
    for name in [CGColorSpace.sRGB, CGColorSpace.displayP3, CGColorSpace.adobeRGB1998, CGColorSpace.itur_2020, CGColorSpace.rommrgb, CGColorSpace.linearSRGB, CGColorSpace.genericRGBLinear] {
      let first = space(name), profile = first.copyICCData()!, read = CGColorSpace(iccData: profile)
      check(read != nil, "\(name) reads"); guard let read else { continue }
      near(to(color(read, [0.2, 0.7, 0.4, 1]), srgb), to(color(first, [0.2, 0.7, 0.4, 1]), srgb), 0.002, "\(name) means the same"); same(read.copyICCData()! as Data, profile as Data, "keeps its bytes")
    }
    for name in [CGColorSpace.genericGrayGamma2_2, CGColorSpace.linearGray] { same(CGColorSpace(iccData: space(name).copyICCData()!)?.model, .monochrome, "gray profile") }
    check(lab.copyICCData() == nil && CGColorSpace(iccData: Data([1, 2, 3]) as NSData) == nil && CGColorSpace(iccData: Data(count: 300) as NSData) == nil && CGColorSpace(iccData: data.prefix(200) as NSData) == nil, "no profile, or a broken one")
    same(CGColorSpace(propertyListPlist: p3.copyPropertyList()!), p3, "by name"); same(CGColorSpace(iccData: data as NSData), CGColorSpace(iccData: data as NSData), "equal profiles")
    // Relatives of a space, and data that comes in pieces
    same([CGColorSpaceCreateLinearized(p3), CGColorSpaceCreateExtended(p3), CGColorSpaceCreateExtendedLinearized(space(CGColorSpace.sRGB))].map { $0?.name as String? }, ["kCGColorSpaceLinearDisplayP3", "kCGColorSpaceExtendedDisplayP3", "kCGColorSpaceExtendedLinearSRGB"], "relatives")
    same(CGColorSpaceCreateCopyWithStandardRange(space(CGColorSpace.extendedLinearSRGB)).name as String?, "kCGColorSpaceLinearSRGB", "the usual range")
    final class Source { var at = 0, released = 0 }
    let source = Source(), info = Unmanaged.passUnretained(source).toOpaque()
    var pieces = CGDataProviderSequentialCallbacks(version: 0, getBytes: { info, to, n in
      let s = Unmanaged<Source>.fromOpaque(info!).takeUnretainedValue(), n = min(n, 3, 7 - s.at); for i in 0..<n { to.storeBytes(of: UInt8(s.at + i), toByteOffset: i, as: UInt8.self) }; s.at += n; return n
    }, skipForward: nil, rewind: nil, releaseInfo: { Unmanaged<Source>.fromOpaque($0!).takeUnretainedValue().released += 1 })
    same(CGDataProvider(sequentialInfo: info, callbacks: &pieces)?.data as Data?, Data([0, 1, 2, 3, 4, 5, 6]), "data in pieces"); same(source.released, 1, "let go")
    var places = CGDataProviderDirectCallbacks(version: 0, getBytePointer: nil, releaseBytePointer: nil, getBytesAtPosition: { _, to, at, n in to.storeBytes(of: UInt8(at * 2), as: UInt8.self); return 1 }, releaseInfo: nil)
    same(CGDataProvider(directInfo: nil, size: 4, callbacks: &places)?.data as Data?, Data([0, 2, 4, 6]), "data by its place")
    finish("Color spaces")
  }
}
