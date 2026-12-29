@_exported import CoreGraphics
import Foundation

private func text(_ s: String) -> CFString { s as NSString }
nonisolated(unsafe) public let kCGImageSourceTypeIdentifierHint = text("kCGImageSourceTypeIdentifierHint")
nonisolated(unsafe) public let kCGImageSourceShouldCache = text("kCGImageSourceShouldCache")
nonisolated(unsafe) public let kCGImageSourceShouldCacheImmediately = text("kCGImageSourceShouldCacheImmediately")
nonisolated(unsafe) public let kCGImageSourceShouldAllowFloat = text("kCGImageSourceShouldAllowFloat")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailFromImageIfAbsent = text("kCGImageSourceCreateThumbnailFromImageIfAbsent")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailFromImageAlways = text("kCGImageSourceCreateThumbnailFromImageAlways")
nonisolated(unsafe) public let kCGImageSourceThumbnailMaxPixelSize = text("kCGImageSourceThumbnailMaxPixelSize")
nonisolated(unsafe) public let kCGImageSourceCreateThumbnailWithTransform = text("kCGImageSourceCreateThumbnailWithTransform")
nonisolated(unsafe) public let kCGImageSourceSubsampleFactor = text("kCGImageSourceSubsampleFactor")
nonisolated(unsafe) public let kCGImagePropertyPixelWidth = text("PixelWidth")
nonisolated(unsafe) public let kCGImagePropertyPixelHeight = text("PixelHeight")
nonisolated(unsafe) public let kCGImagePropertyOrientation = text("Orientation")
nonisolated(unsafe) public let kCGImagePropertyHasAlpha = text("HasAlpha")
nonisolated(unsafe) public let kCGImagePropertyDepth = text("Depth")
nonisolated(unsafe) public let kCGImagePropertyColorModel = text("ColorModel")
nonisolated(unsafe) public let kCGImagePropertyColorModelRGB = text("RGB")
nonisolated(unsafe) public let kCGImagePropertyColorModelGray = text("Gray")
nonisolated(unsafe) public let kCGImagePropertyTIFFDictionary = text("{TIFF}")
nonisolated(unsafe) public let kCGImagePropertyTIFFOrientation = text("Orientation")
nonisolated(unsafe) public let kCGImagePropertyExifDictionary = text("{Exif}")
nonisolated(unsafe) public let kCGImageDestinationLossyCompressionQuality = text("kCGImageDestinationLossyCompressionQuality")
nonisolated(unsafe) public let kCGImageDestinationImageMaxPixelSize = text("kCGImageDestinationImageMaxPixelSize")

public enum CGImagePropertyOrientation: UInt32, Sendable {
    case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left
}
public enum CGImageSourceStatus: Int32, Sendable {
    case statusUnexpectedEOF = -5, statusInvalidData, statusUnknownType, statusReadingHeader, statusIncomplete, statusComplete
}

/// PNG, JPEG and WebP, and icon files whose frames are PNG. An animated image shows its first frame only.
public final class CGImageSource: @unchecked Sendable {
    let type: String?
    fileprivate let frames: [Frame]

    fileprivate struct Frame {
        let data: Data
        let alpha: CGImageAlphaInfo
        let orientation: UInt32
        let image: CGImage

        init?(_ data: Data) {
            self.data = data
            let bytes = [UInt8](data.prefix(26))
            var orientation: UInt32 = 1
            switch CGImageSource.kind(bytes) {
            case "public.png":
                guard bytes.count == 26 else { return nil }
                alpha = [4, 6].contains(bytes[25]) || bytes[25] == 3 ? .last : .noneSkipLast
            case "public.jpeg": alpha = .noneSkipLast; orientation = CGImage.jpegOrientation([UInt8](data))?.value ?? 1
            default: alpha = .last
            }
            self.orientation = orientation
            guard let image = CGImage(encoded: data, alpha: alpha) else { return nil }
            self.image = image
        }
    }

    fileprivate static func kind(_ b: [UInt8]) -> String? {
        if b.starts(with: [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]) { return "public.png" }
        if b.starts(with: [0xff, 0xd8, 0xff]) { return "public.jpeg" }
        if b.count >= 12, b.starts(with: Array("RIFF".utf8)), b[8..<12].elementsEqual("WEBP".utf8) { return "org.webmproject.webp" }
        if b.starts(with: Array("GIF8".utf8)) { return "com.compuserve.gif" }
        if b.starts(with: [0, 0, 1, 0]) { return "com.microsoft.ico" }
        return nil
    }

    init(data: Data) {
        type = Self.kind([UInt8](data.prefix(26)))
        guard type == "com.microsoft.ico" else { frames = Frame(data).map { [$0] } ?? []; return }
        let b = [UInt8](data)
        func number(_ at: Int, _ count: Int) -> Int { (0..<count).reduce(0) { $0 | Int(b[at + $1]) << (8 * $1) } }
        let count = b.count >= 6 ? number(4, 2) : 0
        frames = (0..<count).compactMap { i in
            let entry = 6 + i * 16
            guard entry + 16 <= b.count else { return nil }
            let size = number(entry + 8, 4), start = number(entry + 12, 4)
            guard start + size <= b.count else { return nil }
            return Frame(Data(b[start..<(start + size)]))
        }
    }
}

public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { CGImageSource(data: data as Data) }
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? {
    (try? Data(contentsOf: url as URL)).map(CGImageSource.init(data:))
}
public func CGImageSourceCreateWithDataProvider(_ provider: CGDataProvider, _ options: CFDictionary?) -> CGImageSource? {
    provider.data.map { CGImageSource(data: $0 as Data) }
}
public func CGImageSourceGetType(_ source: CGImageSource) -> CFString? { source.type.map(text) }
public func CGImageSourceGetCount(_ source: CGImageSource) -> Int { source.frames.count }
public func CGImageSourceGetPrimaryImageIndex(_ source: CGImageSource) -> Int { 0 }
public func CGImageSourceGetStatus(_ source: CGImageSource) -> CGImageSourceStatus {
    !source.frames.isEmpty ? .statusComplete : source.type == nil ? .statusUnknownType : .statusInvalidData
}
public func CGImageSourceCopyTypeIdentifiers() -> CFArray { ["public.png", "public.jpeg", "org.webmproject.webp", "com.microsoft.ico"] as NSArray }
public func CGImageSourceCreateImageAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? {
    source.frames.indices.contains(index) ? source.frames[index].image : nil
}
public func CGImageSourceCopyPropertiesAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CFDictionary? {
    guard source.frames.indices.contains(index) else { return nil }
    let frame = source.frames[index]
    var out: [String: Any] = [
        "PixelWidth": frame.image.width, "PixelHeight": frame.image.height, "Depth": 8, "ColorModel": "RGB", "HasAlpha": frame.alpha == .last]
    if source.type == "public.jpeg" {
        out["Orientation"] = frame.orientation
        out["{TIFF}"] = ["Orientation": frame.orientation]
    }
    return out as NSDictionary
}

/// Never larger than the image. kCGImageSourceCreateThumbnailWithTransform turns it the way the orientation says.
public func CGImageSourceCreateThumbnailAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? {
    let options = options as? [String: Any] ?? [:]
    func isOn(_ key: CFString) -> Bool { options[key as String] as? Bool == true }
    guard source.frames.indices.contains(index),
          isOn(kCGImageSourceCreateThumbnailFromImageAlways) || isOn(kCGImageSourceCreateThumbnailFromImageIfAbsent) else { return nil }
    let frame = source.frames[index], image = frame.image
    let limit = (options[kCGImageSourceThumbnailMaxPixelSize as String] as? NSNumber)?.doubleValue ?? .infinity
    return image.redrawn(maxPixelSize: limit, orientation: isOn(kCGImageSourceCreateThumbnailWithTransform) ? frame.orientation : 1)
}

extension CGImage {
    fileprivate func redrawn(maxPixelSize: Double, orientation: UInt32) -> CGImage? {
        let scale = min(maxPixelSize / Double(max(width, height)), 1)
        let w = max(Int((Double(width) * scale).rounded()), 1), h = max(Int((Double(height) * scale).rounded()), 1)
        let turned = orientation >= 5, opaque = [.none, .noneSkipFirst, .noneSkipLast].contains(alphaInfo)
        let info = opaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
        guard let context = CGContext(data: nil, width: turned ? h : w, height: turned ? w : h, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue) else { return nil }
        let W = CGFloat(w), H = CGFloat(h)
        // Where the stored picture's lower left corner and axes end up, with y pointing up.
        let transforms: [CGAffineTransform] = [
            .identity, CGAffineTransform(-1, 0, 0, 1, W, 0), CGAffineTransform(-1, 0, 0, -1, W, H), CGAffineTransform(1, 0, 0, -1, 0, H),
            CGAffineTransform(0, -1, -1, 0, H, W), CGAffineTransform(0, -1, 1, 0, 0, W), CGAffineTransform(0, 1, 1, 0, 0, 0), CGAffineTransform(0, 1, -1, 0, H, 0)]
        context.concatenate(transforms[Int(orientation) - 1])
        context.interpolationQuality = .high
        context.draw(self, in: CGRect(x: 0, y: 0, width: w, height: h))
        return context.makeImage()
    }
}

/// Writes one PNG or JPEG image. Metadata, such as an orientation passed in the properties, is not written.
public final class CGImageDestination {
    fileprivate let type: String
    fileprivate let write: (Data) -> Bool
    fileprivate var pending: (image: CGImage, properties: [String: Any])?
    fileprivate var properties: [String: Any] = [:]
    fileprivate init?(_ type: CFString, _ count: Int, _ write: @escaping (Data) -> Bool) {
        guard count == 1, ["public.png", "public.jpeg"].contains(type as String) else { return nil }
        self.type = type as String; self.write = write
    }
}
public func CGImageDestinationCopyTypeIdentifiers() -> CFArray { ["public.png", "public.jpeg"] as NSArray }
public func CGImageDestinationCreateWithData(_ data: CFMutableData, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? {
    CGImageDestination(type, count) { data.append($0); return true }
}
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? {
    CGImageDestination(type, count) { (try? $0.write(to: url as URL, options: .atomic)) != nil }
}
public func CGImageDestinationSetProperties(_ destination: CGImageDestination, _ properties: CFDictionary?) { destination.properties = properties as? [String: Any] ?? [:] }
public func CGImageDestinationAddImage(_ destination: CGImageDestination, _ image: CGImage, _ properties: CFDictionary?) {
    destination.pending = (image, properties as? [String: Any] ?? [:])
}
public func CGImageDestinationAddImageFromSource(_ destination: CGImageDestination, _ source: CGImageSource, _ index: Int, _ properties: CFDictionary?) {
    if let image = CGImageSourceCreateImageAtIndex(source, index, nil) { CGImageDestinationAddImage(destination, image, properties) }
}
public func CGImageDestinationFinalize(_ destination: CGImageDestination) -> Bool {
    guard var (image, properties) = destination.pending else { return false }
    destination.pending = nil
    properties.merge(destination.properties) { mine, _ in mine }
    if let limit = (properties[kCGImageDestinationImageMaxPixelSize as String] as? NSNumber)?.doubleValue {
        guard let smaller = image.redrawn(maxPixelSize: limit, orientation: 1) else { return false }
        image = smaller
    }
    let quality = (properties[kCGImageDestinationLossyCompressionQuality as String] as? NSNumber)?.doubleValue ?? 0.8
    return image.encoded(jpegQuality: destination.type == "public.jpeg" ? min(max(quality, 0), 1) : nil).map(destination.write) ?? false
}
