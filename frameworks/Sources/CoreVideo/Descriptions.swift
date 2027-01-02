import CoreGraphics
import Foundation
import Synchronization

// What a pixel format is made of, for apps that ask or that add formats of their own (iOS 26, and dictionaries since iOS 4).

public struct CVPixelFormatType: RawRepresentable, Hashable, Sendable {
  public let rawValue: OSType
  public init(rawValue: OSType) { self.rawValue = rawValue }
  public var isCompressionAvailable: Bool { CVIsCompressedPixelFormatAvailable(rawValue) }
}
public struct CVImageSize: Hashable, Sendable, BitwiseCopyable {
  public var width: Int, height: Int
  public init(width: Int, height: Int) { self.width = width; self.height = height }
  public init(_ size: CGSize, rounded rule: FloatingPointRoundingRule = .down) { width = Int(size.width.rounded(rule)); height = Int(size.height.rounded(rule)) }
  public static let zero = CVImageSize(width: 0, height: 0)
}

public struct CVPixelFormatDescription: Sendable {
  public struct Compatibility: OptionSet, Hashable, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let cgBitmapContext = Self(rawValue: 1), cgImage = Self(rawValue: 2), ioSurfaceCoreAnimation = Self(rawValue: 4), metalTexture = Self(rawValue: 8)
    static var keys: [(Self, CFString)] { [(.cgBitmapContext, kCVPixelBufferCGBitmapContextCompatibilityKey), (.cgImage, kCVPixelBufferCGImageCompatibilityKey), (.ioSurfaceCoreAnimation, kCVPixelBufferIOSurfaceCoreAnimationCompatibilityKey), (.metalTexture, kCVPixelBufferMetalCompatibilityKey)] }
  }
  public struct Components: OptionSet, Hashable, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let alpha = Self(rawValue: 1), rgb = Self(rawValue: 2), yCbCr = Self(rawValue: 4), grayscale = Self(rawValue: 8), senselArray = Self(rawValue: 16)
    static var keys: [(Self, CFString)] { [(.alpha, kCVPixelFormatContainsAlpha), (.rgb, kCVPixelFormatContainsRGB), (.yCbCr, kCVPixelFormatContainsYCbCr), (.grayscale, kCVPixelFormatContainsGrayscale), (.senselArray, kCVPixelFormatContainsSenselArray)] }
  }
  public enum ComponentRange: Hashable, Sendable {
    case video, full, wide
    static var names: [(Self, CFString)] { [(.video, kCVPixelFormatComponentRange_VideoRange), (.full, kCVPixelFormatComponentRange_FullRange), (.wide, kCVPixelFormatComponentRange_WideRange)] }
  }
  public struct Dimensions: Hashable, Sendable { public var horizontal: Int, vertical: Int; public init(horizontal: Int, vertical: Int) { self.horizontal = horizontal; self.vertical = vertical } }
  public struct PixelLayout: Sendable {
    public var blockSize: CVImageSize, bitsPerBlock: Int, bitsPerComponent: Int?, blockAlignment: Dimensions, subsampling: Dimensions, blackBlock: Data?
    public var fillExtendedPixels: (@Sendable (inout CVMutablePixelBuffer) -> Void)?, cgBitmapInfo: CGBitmapInfo?
    @preconcurrency public init(blockSize: CVImageSize = .init(width: 1, height: 1), bitsPerBlock: Int, bitsPerComponent: Int? = nil, blockAlignment: Dimensions = .init(horizontal: 1, vertical: 1), subsampling: Dimensions = .init(horizontal: 1, vertical: 1), blackBlock: Data? = nil, fillExtendedPixels: (@Sendable (inout CVMutablePixelBuffer) -> Void)? = nil, cgBitmapInfo: CGBitmapInfo? = nil) {
      (self.blockSize, self.bitsPerBlock, self.bitsPerComponent, self.blockAlignment, self.subsampling, self.blackBlock, self.fillExtendedPixels, self.cgBitmapInfo) = (blockSize, bitsPerBlock, bitsPerComponent, blockAlignment, subsampling, blackBlock, fillExtendedPixels, cgBitmapInfo)
    }
  }
  public enum PlaneConfiguration: Sendable { case nonPlanar(PixelLayout), planar([PixelLayout]) }
  public var pixelFormatType: CVPixelFormatType, name: String, components: Components, componentRange: ComponentRange?, planeConfiguration: PlaneConfiguration
  public init(pixelFormatType: CVPixelFormatType, name: String, components: Components, componentRange: ComponentRange? = nil, planeConfiguration: PlaneConfiguration) { (self.pixelFormatType, self.name, self.components, self.componentRange, self.planeConfiguration) = (pixelFormatType, name, components, componentRange, planeConfiguration) }

  public final class Registry: Sendable {
    public static let shared = Registry()
    private let own = Mutex<[OSType: CVPixelFormatDescription]>([:])
    public var formatDescriptions: [CVPixelFormatDescription] { let own = own.withLock { $0 }; return knownFormats.keys.filter { own[$0] == nil }.sorted().compactMap { CVPixelFormatDescription.known($0) } + own.values.sorted { $0.pixelFormatType.rawValue < $1.pixelFormatType.rawValue } }
    func own(_ f: OSType) -> [Layout]? { own.withLock { $0[f] }?.memory }
    public func register(_ formatDescription: CVPixelFormatDescription) { own.withLock { $0[formatDescription.pixelFormatType.rawValue] = formatDescription } }
    public subscript(pixelFormatType: CVPixelFormatType) -> CVPixelFormatDescription? { own.withLock { $0[pixelFormatType.rawValue] } ?? .known(pixelFormatType.rawValue) }
  }
  /// The layout of memory that a description of the app's own asks for
  var memory: [Layout]? {
    let all: [PixelLayout]; switch planeConfiguration { case .nonPlanar(let p): all = [p]; case .planar(let p): all = p }
    guard !all.isEmpty, all.allSatisfy({ $0.bitsPerBlock > 0 && $0.bitsPerBlock % 8 == 0 && $0.blockSize.height == 1 && $0.blockSize.width > 0 && $0.subsampling.horizontal > 0 && $0.subsampling.vertical > 0 }) else { return nil }
    return all.map { Layout(across: $0.subsampling.horizontal, down: $0.subsampling.vertical, bytes: $0.bitsPerBlock / 8, block: $0.blockSize.width) }
  }
  static func known(_ f: OSType) -> CVPixelFormatDescription? {
    guard let k = known_(f), let l = Layout.of(f) else { return nil }; let info: CGBitmapInfo? = switch f {
    case kCVPixelFormatType_32BGRA: .init(alpha: .premultipliedFirst, byteOrder: .order32Little)
    case kCVPixelFormatType_32ARGB: .init(alpha: .premultipliedFirst, byteOrder: .order32Big)
    case kCVPixelFormatType_32RGBA: .init(alpha: .premultipliedLast, byteOrder: .order32Big)
    case kCVPixelFormatType_32ABGR: .init(alpha: .premultipliedLast, byteOrder: .order32Little)
    case kCVPixelFormatType_24RGB, kCVPixelFormatType_OneComponent8: .init(alpha: .none)
    default: nil
    }
    let planes = l.map { PixelLayout(blockSize: .init(width: $0.block, height: 1), bitsPerBlock: $0.bytes * 8, bitsPerComponent: k.bits, subsampling: .init(horizontal: $0.across, vertical: $0.down), cgBitmapInfo: info) }
    return .init(pixelFormatType: .init(rawValue: f), name: k.name, components: k.parts, componentRange: k.range, planeConfiguration: planes.count == 1 ? .nonPlanar(planes[0]) : .planar(planes))
  }

  // MARK: As dictionaries

  var dictionary: NSDictionary {
    let d = NSMutableDictionary(); d[kCVPixelFormatConstant] = NSNumber(value: pixelFormatType.rawValue); d[kCVPixelFormatName] = name as NSString; d[kCVPixelFormatFourCC] = NSNumber(value: pixelFormatType.rawValue)
    for (c, k) in Components.keys { d[k] = NSNumber(value: components.contains(c)) }; if let r = componentRange { d[kCVPixelFormatComponentRange] = ComponentRange.names.first { $0.0 == r }!.1 }
    func write(_ p: PixelLayout, _ d: NSMutableDictionary) {
      for (k, v) in [(kCVPixelFormatBlockWidth, p.blockSize.width), (kCVPixelFormatBlockHeight, p.blockSize.height), (kCVPixelFormatBitsPerBlock, p.bitsPerBlock), (kCVPixelFormatBlockHorizontalAlignment, p.blockAlignment.horizontal), (kCVPixelFormatBlockVerticalAlignment, p.blockAlignment.vertical), (kCVPixelFormatHorizontalSubsampling, p.subsampling.horizontal), (kCVPixelFormatVerticalSubsampling, p.subsampling.vertical)] { d[k] = NSNumber(value: v) }
      if let b = p.bitsPerComponent { d[kCVPixelFormatBitsPerComponent] = NSNumber(value: b) }; if let b = p.blackBlock { d[kCVPixelFormatBlackBlock] = b as NSData }
      if let i = p.cgBitmapInfo { d[kCVPixelFormatCGBitmapInfo] = NSNumber(value: i.rawValue); d[kCVPixelFormatCGBitmapContextCompatibility] = NSNumber(value: true); d[kCVPixelFormatCGImageCompatibility] = NSNumber(value: true) }
    }
    switch planeConfiguration { case .nonPlanar(let p): write(p, d); case .planar(let all): d[kCVPixelFormatPlanes] = all.map { let one = NSMutableDictionary(); write($0, one); return one } as NSArray }
    return d
  }
  init?(_ d: NSDictionary, _ f: OSType) {
    func layout(_ d: NSDictionary) -> PixelLayout? {
      func n(_ k: CFString) -> Int? { (d[k] as? NSNumber)?.intValue ?? d[k] as? Int }; guard let bits = n(kCVPixelFormatBitsPerBlock) else { return nil }
      return .init(blockSize: .init(width: n(kCVPixelFormatBlockWidth) ?? 1, height: n(kCVPixelFormatBlockHeight) ?? 1), bitsPerBlock: bits, bitsPerComponent: n(kCVPixelFormatBitsPerComponent), blockAlignment: .init(horizontal: n(kCVPixelFormatBlockHorizontalAlignment) ?? 1, vertical: n(kCVPixelFormatBlockVerticalAlignment) ?? 1), subsampling: .init(horizontal: n(kCVPixelFormatHorizontalSubsampling) ?? 1, vertical: n(kCVPixelFormatVerticalSubsampling) ?? 1), blackBlock: d[kCVPixelFormatBlackBlock] as? Data, cgBitmapInfo: n(kCVPixelFormatCGBitmapInfo).map { .init(rawValue: UInt32(truncatingIfNeeded: $0)) })
    }
    let planes = (d[kCVPixelFormatPlanes] as? NSArray).map { $0.compactMap { ($0 as? NSDictionary).flatMap(layout) } }; guard let all = planes.map(PlaneConfiguration.planar) ?? layout(d).map(PlaneConfiguration.nonPlanar) else { return nil }
    var parts: Components = []; for (c, k) in Components.keys where (d[k] as? NSNumber)?.boolValue ?? (d[k] as? Bool) ?? false { parts.insert(c) }
    self.init(pixelFormatType: .init(rawValue: f), name: (d[kCVPixelFormatName] as? NSString).map { $0 as String } ?? CVPixelFormatTypeCopyFourCharCodeString(f) as String, components: parts, componentRange: (d[kCVPixelFormatComponentRange] as? NSString).flatMap { s in ComponentRange.names.first { $0.1 == s }?.0 }, planeConfiguration: all)
  }
}
public func CVPixelFormatDescriptionCreateWithPixelFormatType(_ allocator: CFAllocator?, _ pixelFormat: OSType) -> CFDictionary? { CVPixelFormatDescription.Registry.shared[.init(rawValue: pixelFormat)]?.dictionary }
public func CVPixelFormatDescriptionArrayCreateWithAllPixelFormatTypes(_ allocator: CFAllocator?) -> CFArray? { CVPixelFormatDescription.Registry.shared.formatDescriptions.map { NSNumber(value: $0.pixelFormatType.rawValue) } as NSArray }
public func CVPixelFormatDescriptionRegisterDescriptionWithPixelFormatType(_ description: CFDictionary, _ pixelFormat: OSType) { if let d = CVPixelFormatDescription(description, pixelFormat) { CVPixelFormatDescription.Registry.shared.register(d) } }

private struct Known: Sendable { var name: String, parts: CVPixelFormatDescription.Components, range: CVPixelFormatDescription.ComponentRange?, bits: Int }
private func known_(_ f: OSType) -> Known? { knownFormats[f] }
private let knownFormats: [OSType: Known] = {
  var all: [OSType: Known] = [:]
  func add(_ parts: CVPixelFormatDescription.Components, _ range: CVPixelFormatDescription.ComponentRange?, _ bits: Int, _ list: [(OSType, String)]) { for (f, n) in list { all[f] = Known(name: n, parts: parts, range: range, bits: bits) } }
  add([.rgb, .alpha], .full, 8, [(kCVPixelFormatType_32ARGB, "32ARGB"), (kCVPixelFormatType_32BGRA, "32BGRA"), (kCVPixelFormatType_32RGBA, "32RGBA"), (kCVPixelFormatType_32ABGR, "32ABGR")])
  add([.rgb], .full, 8, [(kCVPixelFormatType_24RGB, "24RGB"), (kCVPixelFormatType_8Indexed, "8Indexed"), (kCVPixelFormatType_24BGR, "24BGR")])
  add([.rgb], .full, 5, [(kCVPixelFormatType_16BE555, "16BE555"), (kCVPixelFormatType_16LE565, "16LE565"), (kCVPixelFormatType_16LE555, "16LE555"), (kCVPixelFormatType_16LE5551, "16LE5551"), (kCVPixelFormatType_16BE565, "16BE565")])
  add([.grayscale], .full, 1, [(kCVPixelFormatType_1Monochrome, "1Monochrome"), (kCVPixelFormatType_1IndexedGray_WhiteIsZero, "1IndexedGray_WhiteIsZero")])
  add([.rgb, .alpha], .full, 16, [(kCVPixelFormatType_64ARGB, "64ARGB"), (kCVPixelFormatType_64RGBALE, "64RGBALE"), (kCVPixelFormatType_64RGBAHalf, "64RGBAHalf")])
  add([.rgb], .full, 16, [(kCVPixelFormatType_48RGB, "48RGB")])
  add([.rgb], .full, 10, [(kCVPixelFormatType_30RGB, "30RGB"), (kCVPixelFormatType_30RGB_r210, "30RGB_r210")])
  add([.rgb, .alpha], .full, 10, [(kCVPixelFormatType_ARGB2101010LEPacked, "ARGB2101010LEPacked"), (kCVPixelFormatType_30RGBLE_8A_BiPlanar, "30RGBLE_8A_BiPlanar")])
  add([.grayscale, .alpha], .full, 16, [(kCVPixelFormatType_32AlphaGray, "32AlphaGray")])
  add([.grayscale], .full, 16, [(kCVPixelFormatType_16Gray, "16Gray"), (kCVPixelFormatType_OneComponent16, "OneComponent16"), (kCVPixelFormatType_OneComponent16Half, "OneComponent16Half"), (kCVPixelFormatType_DisparityFloat16, "DisparityFloat16"), (kCVPixelFormatType_DepthFloat16, "DepthFloat16")])
  add([.grayscale], .full, 8, [(kCVPixelFormatType_OneComponent8, "OneComponent8"), (kCVPixelFormatType_8IndexedGray_WhiteIsZero, "8IndexedGray_WhiteIsZero")])
  add([.grayscale], .full, 32, [(kCVPixelFormatType_OneComponent32Float, "OneComponent32Float"), (kCVPixelFormatType_DisparityFloat32, "DisparityFloat32"), (kCVPixelFormatType_DepthFloat32, "DepthFloat32")])
  add([.grayscale], .full, 10, [(kCVPixelFormatType_OneComponent10, "OneComponent10")])
  add([], .full, 8, [(kCVPixelFormatType_TwoComponent8, "TwoComponent8")])
  add([], .full, 16, [(kCVPixelFormatType_TwoComponent16, "TwoComponent16"), (kCVPixelFormatType_TwoComponent16Half, "TwoComponent16Half")])
  add([], .full, 32, [(kCVPixelFormatType_TwoComponent32Float, "TwoComponent32Float")])
  add([.rgb, .alpha], .full, 32, [(kCVPixelFormatType_128RGBAFloat, "128RGBAFloat")])
  add([.yCbCr], .video, 8, [(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, "420YpCbCr8BiPlanarVideoRange"), (kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange, "422YpCbCr8BiPlanarVideoRange"), (kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, "444YpCbCr8BiPlanarVideoRange"), (kCVPixelFormatType_420YpCbCr8Planar, "420YpCbCr8Planar"), (kCVPixelFormatType_422YpCbCr8, "422YpCbCr8"), (kCVPixelFormatType_422YpCbCr8_yuvs, "422YpCbCr8_yuvs"), (kCVPixelFormatType_444YpCbCr8, "444YpCbCr8")])
  add([.yCbCr], .full, 8, [(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, "420YpCbCr8BiPlanarFullRange"), (kCVPixelFormatType_422YpCbCr8BiPlanarFullRange, "422YpCbCr8BiPlanarFullRange"), (kCVPixelFormatType_444YpCbCr8BiPlanarFullRange, "444YpCbCr8BiPlanarFullRange"), (kCVPixelFormatType_420YpCbCr8PlanarFullRange, "420YpCbCr8PlanarFullRange"), (kCVPixelFormatType_422YpCbCr8FullRange, "422YpCbCr8FullRange")])
  add([.yCbCr], .video, 10, [(kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, "420YpCbCr10BiPlanarVideoRange"), (kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange, "422YpCbCr10BiPlanarVideoRange"), (kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange, "444YpCbCr10BiPlanarVideoRange"), (kCVPixelFormatType_422YpCbCr10, "422YpCbCr10"), (kCVPixelFormatType_444YpCbCr10, "444YpCbCr10")])
  add([.yCbCr], .full, 10, [(kCVPixelFormatType_420YpCbCr10BiPlanarFullRange, "420YpCbCr10BiPlanarFullRange"), (kCVPixelFormatType_422YpCbCr10BiPlanarFullRange, "422YpCbCr10BiPlanarFullRange"), (kCVPixelFormatType_444YpCbCr10BiPlanarFullRange, "444YpCbCr10BiPlanarFullRange")])
  add([.yCbCr, .alpha], .video, 8, [(kCVPixelFormatType_4444YpCbCrA8, "4444YpCbCrA8"), (kCVPixelFormatType_4444AYpCbCr8, "4444AYpCbCr8"), (kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar, "420YpCbCr8VideoRange_8A_TriPlanar"), (kCVPixelFormatType_422YpCbCr_4A_8BiPlanar, "422YpCbCr_4A_8BiPlanar")])
  add([.rgb], .full, 2, [(kCVPixelFormatType_2Indexed, "2Indexed")])
  add([.rgb], .full, 4, [(kCVPixelFormatType_4Indexed, "4Indexed")])
  add([.grayscale], .full, 2, [(kCVPixelFormatType_2IndexedGray_WhiteIsZero, "2IndexedGray_WhiteIsZero")])
  add([.grayscale], .full, 4, [(kCVPixelFormatType_4IndexedGray_WhiteIsZero, "4IndexedGray_WhiteIsZero")])
  add([.senselArray], .full, 14, [(kCVPixelFormatType_14Bayer_GRBG, "14Bayer_GRBG"), (kCVPixelFormatType_14Bayer_RGGB, "14Bayer_RGGB"), (kCVPixelFormatType_14Bayer_BGGR, "14Bayer_BGGR"), (kCVPixelFormatType_14Bayer_GBRG, "14Bayer_GBRG")])
  add([.senselArray], .full, 16, [(kCVPixelFormatType_16VersatileBayer, "16VersatileBayer"), (kCVPixelFormatType_64RGBA_DownscaledProResRAW, "64RGBA_DownscaledProResRAW")])
  add([.senselArray], .full, 12, [(kCVPixelFormatType_96VersatileBayerPacked12, "96VersatileBayerPacked12")])
  add([.rgb], .wide, 10, [(kCVPixelFormatType_30RGBLEPackedWideGamut, "30RGBLEPackedWideGamut")])
  add([.rgb, .alpha], .wide, 10, [(kCVPixelFormatType_40ARGBLEWideGamut, "40ARGBLEWideGamut"), (kCVPixelFormatType_40ARGBLEWideGamutPremultiplied, "40ARGBLEWideGamutPremultiplied")])
  add([.yCbCr], .video, 16, [(kCVPixelFormatType_422YpCbCr16, "422YpCbCr16"), (kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange, "422YpCbCr16BiPlanarVideoRange"), (kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange, "444YpCbCr16BiPlanarVideoRange")])
  add([.yCbCr, .alpha], .video, 16, [(kCVPixelFormatType_4444AYpCbCr16, "4444AYpCbCr16"), (kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar, "444YpCbCr16VideoRange_16A_TriPlanar")])
  add([.yCbCr, .alpha], .full, 32, [(kCVPixelFormatType_4444AYpCbCrFloat, "4444AYpCbCrFloat")])
  add([.yCbCr, .alpha], .full, 8, [(kCVPixelFormatType_4444YpCbCrA8R, "4444YpCbCrA8R")])
  add([.grayscale], .full, 12, [(kCVPixelFormatType_OneComponent12, "OneComponent12")])
  return all
}()
