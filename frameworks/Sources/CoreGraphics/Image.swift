import Foundation
@_implementationOnly import SimRender

public enum CGImageAlphaInfo: UInt32, Sendable, CaseIterable {
    case none, premultipliedLast, premultipliedFirst, last, first, noneSkipLast, noneSkipFirst, alphaOnly
}
public enum CGImageByteOrderInfo: UInt32, Sendable, CaseIterable {
    case orderMask = 0x7000, orderDefault = 0, order16Little = 0x1000, order32Little = 0x2000, order16Big = 0x3000, order32Big = 0x4000
}
public struct CGBitmapInfo: OptionSet, Hashable, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public init(alpha: CGImageAlphaInfo, byteOrder: CGImageByteOrderInfo = .orderDefault) { rawValue = alpha.rawValue | byteOrder.rawValue }
    public init(alpha: CGImageAlphaInfo, component: CGImageComponentInfo, byteOrder: CGImageByteOrderInfo = .orderDefault) { rawValue = alpha.rawValue | component.rawValue | byteOrder.rawValue }
    public static let alphaInfoMask = Self(rawValue: 0x1f)
    public static let floatInfoMask = Self(rawValue: 0xf00)
    public static let floatComponents = Self(rawValue: 0x100)
    public static let byteOrderMask = Self(rawValue: 0x7000)
    public static let byteOrderDefault = Self([])
    public static let byteOrder16Little = Self(rawValue: 0x1000)
    public static let byteOrder32Little = Self(rawValue: 0x2000)
    public static let byteOrder16Big = Self(rawValue: 0x3000)
    public static let byteOrder32Big = Self(rawValue: 0x4000)
}

/// Where the channels of a pixel are, for formats with 8 bits per component.
struct PixelFormat {
    let info: CGBitmapInfo
    let alpha: CGImageAlphaInfo
    let bytes: Int
    /// Offsets of red, green, blue and alpha. Gray has the same offset three times.
    private let offsets: (r: Int, g: Int, b: Int, a: Int?)
    private let isGray: Bool

    init?(space: CGColorSpace?, info: CGBitmapInfo, bitsPerPixel: Int?) {
        guard let alpha = CGImageAlphaInfo(rawValue: info.rawValue & 0x1f), !info.contains(.floatComponents) else { return nil }
        self.info = info; self.alpha = alpha
        let first = [.first, .premultipliedFirst, .noneSkipFirst].contains(alpha), none = alpha == .none, order = info.rawValue & 0x7000
        isGray = alpha != .alphaOnly && space?.model == .monochrome
        if alpha == .alphaOnly {
            bytes = 1; offsets = (0, 0, 0, 0)
        } else if isGray {
            bytes = none ? 1 : 2
            let color = first ? 1 : 0
            offsets = (color, color, color, none ? nil : 1 - color)
        } else {
            guard space == nil || space?.model == .rgb else { return nil }
            bytes = none ? 3 : 4
            guard order == 0 || order == 0x4000 || (order == 0x2000 && bytes == 4) else { return nil }
            let base = first ? [1, 2, 3, 0] : [0, 1, 2, 3], o = order == 0x2000 ? base.map { 3 - $0 } : base
            offsets = (o[0], o[1], o[2], none ? nil : o[3])
        }
        if let bitsPerPixel, bitsPerPixel != bytes * 8 { return nil }
    }

    /// The renderer's name for this format, if it can draw on such pixels itself.
    var direct: SrPixelFormat? {
        if alpha == .alphaOnly { return SR_PIXELS_ALPHA }
        if isGray { return alpha == .none ? SR_PIXELS_GRAY : nil }
        guard bytes == 4, isPremultiplied, offsets.g == 1, offsets.a == 3 else { return nil }
        return offsets.r == 0 ? (isOpaque ? SR_PIXELS_RGBX : SR_PIXELS_RGBA) : (isOpaque ? SR_PIXELS_BGRX : SR_PIXELS_BGRA)
    }
    var isOpaque: Bool { [.none, .noneSkipFirst, .noneSkipLast].contains(alpha) }
    private var isPremultiplied: Bool { alpha != .first && alpha != .last }

    /// Turns pixels in this format into premultiplied RGBA without padding between rows.
    func toRGBA(_ source: UnsafeRawPointer, width: Int, height: Int, bytesPerRow: Int) -> [UInt8] {
        let plain = bytes == 4 && isPremultiplied && !isOpaque && offsets.r == 0 && offsets.g == 1 && offsets.b == 2
        if plain, bytesPerRow == width * 4 { return [UInt8](UnsafeRawBufferPointer(start: source, count: width * height * 4)) }
        // Four channels that need no counting are moved a pixel at a time, which the compiler does for many at once.
        if !isGray, bytes == 4, isPremultiplied, offsets.g == 1, offsets.a == 3 {
            let swap = offsets.r == 2, opaque: UInt32 = isOpaque ? 0xff00_0000 : 0
            return [UInt8](unsafeUninitializedCapacity: width * height * 4) { out, count in
                let to = UnsafeMutableRawPointer(out.baseAddress!)
                for y in 0..<height {
                    let row = source + y * bytesPerRow, line = to + y * width * 4
                    if swap {
                        for x in 0..<width {
                            let p = row.loadUnaligned(fromByteOffset: x &* 4, as: UInt32.self)
                            line.storeBytes(of: (p & 0xff00_ff00) | ((p &>> 16) & 0xff) | ((p & 0xff) &<< 16) | opaque, toByteOffset: x &* 4, as: UInt32.self)
                        }
                    } else {
                        for x in 0..<width { line.storeBytes(of: row.loadUnaligned(fromByteOffset: x &* 4, as: UInt32.self) | opaque, toByteOffset: x &* 4, as: UInt32.self) }
                    }
                }
                count = width * height * 4
            }
        }
        var out = [UInt8](repeating: 255, count: width * height * 4)
        out.withUnsafeMutableBufferPointer { out in
            for y in 0..<height {
                let row = (source + y * bytesPerRow).assumingMemoryBound(to: UInt8.self)
                for x in 0..<width {
                    let p = row + x * bytes, q = (y * width + x) * 4
                    let a = isOpaque ? 255 : Int(p[offsets.a!])
                    func value(_ v: UInt8) -> UInt8 { isPremultiplied ? v : UInt8((Int(v) * a + 127) / 255) }
                    if alpha == .alphaOnly { out[q] = 0; out[q + 1] = 0; out[q + 2] = 0 } else {
                        out[q] = value(p[offsets.r]); out[q + 1] = value(p[offsets.g]); out[q + 2] = value(p[offsets.b])
                    }
                    out[q + 3] = UInt8(a)
                }
            }
        }
        return out
    }
    func fromRGBA(_ source: [UInt8], to target: UnsafeMutableRawPointer, width: Int, height: Int, bytesPerRow: Int) {
        source.withUnsafeBufferPointer { source in
            for y in 0..<height {
                let row = (target + y * bytesPerRow).assumingMemoryBound(to: UInt8.self)
                for x in 0..<width {
                    let p = row + x * bytes, q = (y * width + x) * 4, a = Int(source[q + 3])
                    if alpha == .alphaOnly { p[0] = UInt8(a); continue }
                    func value(_ v: UInt8) -> UInt8 { isPremultiplied || a == 0 ? v : UInt8(min((Int(v) * 255 + a / 2) / a, 255)) }
                    let r = value(source[q]), g = value(source[q + 1]), b = value(source[q + 2])
                    if isGray {
                        let sum: Int = Int(r) * 2126 + Int(g) * 7152 + Int(b) * 722
                        p[offsets.r] = UInt8((sum + 5000) / 10000)
                    } else {
                        p[offsets.r] = r; p[offsets.g] = g; p[offsets.b] = b
                    }
                    if let o = offsets.a { p[o] = isOpaque ? 255 : UInt8(a) }
                }
            }
        }
    }
}

public typealias CGDataProviderReleaseDataCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Void
public final class CGDataProvider: @unchecked Sendable {
    /// What the app keeps until it is released. An image copies it when it is made.
    private let bytes: UnsafeRawPointer?, size: Int, release: (() -> Void)?
    private let whole: CFData?
    public var data: CFData? { whole ?? bytes.map { NSData(bytes: $0, length: size) } }
    /// Data that can change is copied.
    public init?(data: CFData) { whole = data is NSMutableData ? NSData(bytes: data.bytes, length: data.length) : data; bytes = nil; size = 0; release = nil }
    public init?(dataInfo info: UnsafeMutableRawPointer?, data: UnsafeRawPointer, size: Int, releaseData: @escaping CGDataProviderReleaseDataCallback) {
        guard size >= 0 else { return nil }
        whole = nil; bytes = data; self.size = size; release = { releaseData(info, data, size) }
    }
    deinit { release?() }
    func read<T>(_ body: (UnsafeRawBufferPointer) -> T) -> T {
        if let whole { return withExtendedLifetime(whole) { body(UnsafeRawBufferPointer(start: whole.bytes, count: whole.length)) } }
        return body(UnsafeRawBufferPointer(start: bytes, count: size))
    }
    public init?(url: CFURL) {
        guard let bytes = try? Data(contentsOf: url as URL) else { return nil }
        whole = bytes as NSData; self.bytes = nil; size = 0; release = nil
    }
    public init?(filename: UnsafePointer<CChar>) {
        guard let bytes = try? Data(contentsOf: URL(fileURLWithPath: String(cString: filename))) else { return nil }
        whole = bytes as NSData; self.bytes = nil; size = 0; release = nil
    }
}

func readRGBA(_ image: OpaquePointer) -> [UInt8] {
    let width = Int(sr_image_pixel_width(image)), height = Int(sr_image_pixel_height(image))
    var out = [UInt8](repeating: 0, count: width * height * 4)
    _ = sr_image_read_rgba(image, &out, Int64(width * 4), true)
    return out
}
func makeImage(_ rgba: [UInt8], _ width: Int, _ height: Int) -> OpaquePointer? {
    sr_image_create_rgba(rgba, Int32(width), Int32(height), Int64(width * 4), true, 1)
}

public final class CGImage: Hashable, @unchecked Sendable {
    let ref: OpaquePointer
    let format: PixelFormat
    public let width, height, bytesPerRow: Int
    public let colorSpace: CGColorSpace?
    public let shouldInterpolate: Bool
    public let renderingIntent: CGColorRenderingIntent = .defaultIntent
    public let isMask: Bool
    /// The pixels of a picture with more than 8 bits for each component. `ref` is then a copy for the screen.
    let deep: DeepPixels?

    init(taking ref: OpaquePointer, format: PixelFormat, space: CGColorSpace?, bytesPerRow: Int? = nil, shouldInterpolate: Bool = true, isMask: Bool = false, deep: DeepPixels? = nil) {
        self.isMask = isMask; self.deep = deep
        self.ref = ref; self.format = format; self.colorSpace = space; self.shouldInterpolate = shouldInterpolate
        width = Int(sr_image_pixel_width(ref)); height = Int(sr_image_pixel_height(ref))
        self.bytesPerRow = deep?.bytesPerRow ?? bytesPerRow ?? width * format.bytes
    }
    deinit { release(ref) }

    convenience init?(_ deep: DeepPixels, space: CGColorSpace, shouldInterpolate: Bool = true) {
        guard let ref = makeImageRef(deep.shown(space), deep.width, deep.height) else { return nil }
        let info = CGBitmapInfo(rawValue: (deep.layout.isOpaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)
        self.init(taking: ref, format: PixelFormat(space: nil, info: info, bitsPerPixel: nil)!, space: space, shouldInterpolate: shouldInterpolate, deep: deep)
    }

    /// 8 bits per component, or 16 or 32 as described in DeepPixels.swift, in gray or RGB. Other formats return nil.
    public convenience init?(
        width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo,
        provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent
    ) {
        if bitsPerComponent > 8 {
            guard width > 0, height > 0, decode == nil, let data = provider.data, let layout = DeepLayout(space: space, info: bitmapInfo, bits: bitsPerComponent, bitsPerPixel: bitsPerPixel),
                  bytesPerRow >= width * layout.size, data.length >= bytesPerRow * (height - 1) + width * layout.size else { return nil }
            self.init(DeepPixels(layout: layout, width: width, height: height, bytesPerRow: bytesPerRow, data: data as Data), space: space, shouldInterpolate: shouldInterpolate)
            return
        }
        guard width > 0, height > 0, bitsPerComponent == 8, decode == nil, let format = PixelFormat(space: space, info: bitmapInfo, bitsPerPixel: bitsPerPixel), bytesPerRow >= width * format.bytes,
              let ref = provider.read({ data -> OpaquePointer? in
                  guard let start = data.baseAddress, data.count >= bytesPerRow * (height - 1) + width * format.bytes else { return nil }
                  // Most kinds of pixels are copied only once, by the renderer, since some apps make a picture 60 times a second.
                  if let direct = format.direct { return sr_image_create_pixels(start, Int32(width), Int32(height), Int64(bytesPerRow), direct, 1) }
                  return makeImageRef(format.toRGBA(start, width: width, height: height, bytesPerRow: bytesPerRow), width, height)
              }) else { return nil }
        self.init(taking: ref, format: format, space: space, bytesPerRow: bytesPerRow, shouldInterpolate: shouldInterpolate)
    }
    /// Triangles in space, for 3D charts. Each corner is laid out as an SrCorner: x, y and depth as Float, then a color of four from byte 16 on.
    public static func _triangles(_ corners: UnsafeRawPointer, count: Int, width: Int, height: Int) -> CGImage? {
        guard let ref = sr_image_create_triangles(corners.assumingMemoryBound(to: SrCorner.self), count, Int32(width), Int32(height), 1) else { return nil }
        return CGImage(taking: ref, format: PixelFormat(space: nil, info: CGBitmapInfo(alpha: .premultipliedLast), bitsPerPixel: nil)!, space: CGColorSpaceCreateDeviceRGB())
    }
    public convenience init?(pngDataProviderSource source: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard let data = source.data else { return nil }
        self.init(encoded: data as Data, alpha: .last)
    }
    public convenience init?(jpegDataProviderSource source: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool, intent: CGColorRenderingIntent) {
        guard let data = source.data else { return nil }
        self.init(encoded: data as Data, alpha: .noneSkipLast)
    }
    /// For ImageIO: PNG, JPEG or WebP data.
    public convenience init?(encoded data: Data, alpha: CGImageAlphaInfo) {
        var data = data
        if data.starts(with: [0xff, 0xd8]), let (value, range) = Self.jpegOrientation([UInt8](data)), value != 1 {
            // The renderer's decoder turns some images by itself and fails on others. A CGImage holds the pixels as stored.
            data = Data(data)
            data.replaceSubrange(range, with: [0, 0])
        }
        guard let ref = data.withUnsafeBytes({ sr_image_create_encoded($0.baseAddress, $0.count, 1) }) else { return nil }
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        self.init(taking: ref, format: PixelFormat(space: space, info: CGBitmapInfo(rawValue: alpha.rawValue), bitsPerPixel: nil)!, space: space)
    }

    public var bitsPerComponent: Int { deep.map { $0.layout.numberSize * 8 } ?? 8 }
    public var pixelFormatInfo: CGImagePixelFormatInfo { .packed }
    public var contentHeadroom: Float { 1 }
    public var decode: UnsafePointer<CGFloat>? { nil }
    public var bitsPerPixel: Int { (deep?.layout.size ?? format.bytes) * 8 }
    public var alphaInfo: CGImageAlphaInfo { deep?.layout.alpha ?? format.alpha }
    public var bitmapInfo: CGBitmapInfo { deep?.layout.info ?? format.info }
    public var byteOrderInfo: CGImageByteOrderInfo { CGImageByteOrderInfo(rawValue: bitmapInfo.rawValue & 0x7000) ?? .orderDefault }
    public var utType: CFString? { nil }
    /// Kept with the image, as on iOS: apps go on reading the bytes when only the image is left, and some ask again for every pixel.
    public var dataProvider: CGDataProvider? {
        Self.lock.lock(); defer { Self.lock.unlock() }
        if let pixels { return pixels }
        pixels = makeProvider()
        return pixels
    }
    private static let lock = NSLock()
    private var pixels: CGDataProvider?
    private func makeProvider() -> CGDataProvider? {
        if let deep { return CGDataProvider(data: deep.data as NSData) }
        let size = bytesPerRow * height
        guard let bytes = malloc(size) else { return nil }
        if let direct = format.direct, format.bytes == 4, sr_image_read_rgba(ref, bytes, Int64(bytesPerRow), true) {
            let swap = direct == SR_PIXELS_BGRA || direct == SR_PIXELS_BGRX, opaque: UInt32 = format.isOpaque ? 0xff00_0000 : 0, rest = bytesPerRow - width * 4
            for y in 0..<height {
                let row = bytes + y * bytesPerRow, line = row.assumingMemoryBound(to: UInt32.self)
                if swap {
                    for x in 0..<width { let p = line[x]; line[x] = (p & 0xff00_ff00) | ((p &>> 16) & 0xff) | ((p & 0xff) &<< 16) | opaque }
                } else if opaque != 0 {
                    for x in 0..<width { line[x] |= opaque }
                }
                if rest > 0 { memset(row + width * 4, 0, rest) }
            }
        } else {
            memset(bytes, 0, size)
            format.fromRGBA(readRGBA(ref), to: bytes, width: width, height: height, bytesPerRow: bytesPerRow)
        }
        return CGDataProvider(data: NSData(bytesNoCopy: bytes, length: size, freeWhenDone: true))
    }

    public func copy() -> CGImage? { self }
    public func copy(colorSpace: CGColorSpace) -> CGImage? {
        if let deep { return colorSpace.model == self.colorSpace?.model ? CGImage(deep, space: colorSpace, shouldInterpolate: shouldInterpolate) : nil }
        guard colorSpace.model == self.colorSpace?.model, let ref = makeImageRef(readRGBA(ref), width, height) else { return nil }
        return CGImage(taking: ref, format: format, space: colorSpace, bytesPerRow: bytesPerRow)
    }
    /// The part of the image inside `rect`, whose origin is at the top left.
    public func cropping(to rect: CGRect) -> CGImage? {
        let part = rect.integral.intersection(CGRect(x: 0, y: 0, width: width, height: height))
        guard !part.isNull, part.width >= 1, part.height >= 1, let ref = sr_image_create_subimage(ref, sr(part)) else { return nil }
        return CGImage(taking: ref, format: format, space: colorSpace, deep: deep?.part(Int(part.minX), Int(part.minY), Int(part.width), Int(part.height)))
    }
    // MARK: Masks

    /// An image mask, with 1 or 8 bits per pixel, where 0 paints and the highest value doesn't. `decode` [1, 0] turns that around.
    public convenience init?(maskWidth width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int, provider: CGDataProvider, decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool) {
        guard width > 0, height > 0, bitsPerComponent == bitsPerPixel, bitsPerPixel == 1 || bitsPerPixel == 8, let data = provider.data,
              bytesPerRow >= (width * bitsPerPixel + 7) / 8, data.length >= bytesPerRow * (height - 1) + (width * bitsPerPixel + 7) / 8 else { return nil }
        let bytes = data.bytes.assumingMemoryBound(to: UInt8.self), turned = decode.map { $0[0] > $0[1] } ?? false
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        for y in 0..<height { for x in 0..<width {
            let value = bitsPerPixel == 8 ? bytes[y * bytesPerRow + x] : bytes[y * bytesPerRow + x / 8] >> (7 - x % 8) & 1 == 1 ? 255 : 0
            rgba[(y * width + x) * 4 + 3] = turned ? value : 255 - value
        } }
        guard let ref = makeImageRef(rgba, width, height) else { return nil }
        self.init(taking: ref, format: PixelFormat(space: nil, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.alphaOnly.rawValue), bitsPerPixel: nil)!, space: nil, shouldInterpolate: shouldInterpolate, isMask: true)
    }
    /// The image with the alpha that it has as a mask: its own, or its brightness if it is opaque.
    func withAlphaOnly(_ body: (OpaquePointer) -> Void) {
        guard !isMask, format.isOpaque, let mask = makeImageRef(Self.brightness(readRGBA(ref)), width, height) else { return body(ref) }
        body(mask)
        release(mask)
    }
    private static func brightness(_ rgba: [UInt8]) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: rgba.count)
        for i in stride(from: 0, to: rgba.count, by: 4) { out[i + 3] = UInt8((Int(rgba[i]) * 54 + Int(rgba[i + 1]) * 183 + Int(rgba[i + 2]) * 19) >> 8) }
        return out
    }
    /// Hides what `mask` hides. The mask is stretched over the image.
    public func masking(_ mask: CGImage) -> CGImage? {
        guard !isMask else { return nil }
        var pixels = readRGBA(ref), alpha: [UInt8] = []
        mask.withAlphaOnly { alpha = readRGBA($0) }
        for y in 0..<height { for x in 0..<width {
            let a = Int(alpha[(y * mask.height / height * mask.width + x * mask.width / width) * 4 + 3]), at = (y * width + x) * 4
            for i in 0..<4 { pixels[at + i] = UInt8((Int(pixels[at + i]) * a + 127) / 255) }
        } }
        guard let ref = makeImageRef(pixels, width, height) else { return nil }
        let space = colorSpace?.model == .rgb ? colorSpace! : CGColorSpaceCreateDeviceRGB()
        return CGImage(taking: ref, format: PixelFormat(space: space, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), bitsPerPixel: nil)!, space: space, shouldInterpolate: shouldInterpolate)
    }
    public static func == (a: CGImage, b: CGImage) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
private func makeImageRef(_ rgba: [UInt8], _ width: Int, _ height: Int) -> OpaquePointer? { makeImage(rgba, width, height) }
