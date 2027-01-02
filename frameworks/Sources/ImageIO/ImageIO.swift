@_exported import CoreGraphics
import Foundation
@_implementationOnly import SimRender

func text(_ s: String) -> CFString { s as NSString }
/// A number out of a dictionary of options. On Linux a CGFloat in there doesn't turn into an NSNumber by itself.
private func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue ?? value as? Double ?? (value as? CGFloat).map { Double($0) } ?? (value as? Int).map { Double($0) } ?? (value as? Float).map { Double($0) } }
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
nonisolated(unsafe) public let kCGImagePropertyFileSize = text("FileSize")
nonisolated(unsafe) public let kCGImagePropertyGIFDictionary = text("{GIF}")
nonisolated(unsafe) public let kCGImagePropertyPNGDictionary = text("{PNG}")
nonisolated(unsafe) public let kCGImagePropertyWebPDictionary = text("{WebP}")
nonisolated(unsafe) public let kCGImagePropertyJFIFIsProgressive = text("IsProgressive")
nonisolated(unsafe) public let kCGImagePropertyJFIFDictionary = text("{JFIF}")
nonisolated(unsafe) public let kCGImagePropertyGPSDictionary = text("{GPS}")
nonisolated(unsafe) public let kCGImagePropertyIPTCDictionary = text("{IPTC}")
nonisolated(unsafe) public let kCGImagePropertyProfileName = text("ProfileName")
nonisolated(unsafe) public let kCGImagePropertyDPIWidth = text("DPIWidth")
nonisolated(unsafe) public let kCGImagePropertyDPIHeight = text("DPIHeight")
nonisolated(unsafe) public let kCGImagePropertyGIFHasGlobalColorMap = text("HasGlobalColorMap")
nonisolated(unsafe) public let kCGImagePropertyAPNGFrameInfoArray = text("FrameInfo")
nonisolated(unsafe) public let kCGImagePropertyGIFFrameInfoArray = text("FrameInfo")
nonisolated(unsafe) public let kCGImagePropertyWebPFrameInfoArray = text("FrameInfo")
nonisolated(unsafe) public let kCGImagePropertyIPTCImageOrientation = text("ImageOrientation")
nonisolated(unsafe) public let kCGImagePropertyGIFLoopCount = text("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyGIFDelayTime = text("DelayTime")
nonisolated(unsafe) public let kCGImagePropertyGIFUnclampedDelayTime = text("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyAPNGLoopCount = text("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyAPNGDelayTime = text("DelayTime")
nonisolated(unsafe) public let kCGImagePropertyAPNGUnclampedDelayTime = text("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyWebPLoopCount = text("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyWebPDelayTime = text("DelayTime")
nonisolated(unsafe) public let kCGImagePropertyWebPUnclampedDelayTime = text("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyHEICSDictionary = text("{HEICS}")
nonisolated(unsafe) public let kCGImagePropertyHEICSLoopCount = text("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyHEICSDelayTime = text("DelayTime")
nonisolated(unsafe) public let kCGImagePropertyHEICSUnclampedDelayTime = text("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImagePropertyAVISDictionary = text("{AVIS}")
nonisolated(unsafe) public let kCGImagePropertyAVISLoopCount = text("LoopCount")
nonisolated(unsafe) public let kCGImagePropertyAVISDelayTime = text("DelayTime")
nonisolated(unsafe) public let kCGImagePropertyAVISUnclampedDelayTime = text("UnclampedDelayTime")
nonisolated(unsafe) public let kCGImageDestinationBackgroundColor = text("kCGImageDestinationBackgroundColor")
nonisolated(unsafe) public let kCGImageDestinationMergeMetadata = text("kCGImageDestinationMergeMetadata")
nonisolated(unsafe) public let kCGImageDestinationMetadata = text("kCGImageDestinationMetadata")
nonisolated(unsafe) public let kCGImageDestinationEmbedThumbnail = text("kCGImageDestinationEmbedThumbnail")
nonisolated(unsafe) public let kCGImageDestinationLossyCompressionQuality = text("kCGImageDestinationLossyCompressionQuality")
// HDR. Sources have no gain maps, and what is written has none.
nonisolated(unsafe) public let kCGImageDestinationEncodeRequest = text("kCGImageDestinationEncodeRequest")
nonisolated(unsafe) public let kCGImageDestinationEncodeToSDR = text("kCGImageDestinationEncodeToSDR")
nonisolated(unsafe) public let kCGImageDestinationEncodeToISOHDR = text("kCGImageDestinationEncodeToISOHDR")
nonisolated(unsafe) public let kCGImageDestinationEncodeToISOGainmap = text("kCGImageDestinationEncodeToISOGainmap")
nonisolated(unsafe) public let kCGImageSourceDecodeRequest = text("kCGImageSourceDecodeRequest")
nonisolated(unsafe) public let kCGImageSourceDecodeToSDR = text("kCGImageSourceDecodeToSDR")
nonisolated(unsafe) public let kCGImageSourceDecodeToHDR = text("kCGImageSourceDecodeToHDR")
nonisolated(unsafe) public let kCGImageAuxiliaryDataTypeHDRGainMap = text("kCGImageAuxiliaryDataTypeHDRGainMap")
nonisolated(unsafe) public let kCGImageAuxiliaryDataTypeISOGainMap = text("kCGImageAuxiliaryDataTypeISOGainMap")
nonisolated(unsafe) public let kCGImageAuxiliaryDataTypeDepth = text("kCGImageAuxiliaryDataTypeDepth")
nonisolated(unsafe) public let kCGImageAuxiliaryDataTypeDisparity = text("kCGImageAuxiliaryDataTypeDisparity")
nonisolated(unsafe) public let kCGImageAuxiliaryDataInfoData = text("kCGImageAuxiliaryDataInfoData")
nonisolated(unsafe) public let kCGImageAuxiliaryDataInfoDataDescription = text("kCGImageAuxiliaryDataInfoDataDescription")
nonisolated(unsafe) public let kCGImageAuxiliaryDataInfoMetadata = text("kCGImageAuxiliaryDataInfoMetadata")
public func CGImageSourceCopyAuxiliaryDataInfoAtIndex(_ source: CGImageSource, _ index: Int, _ type: CFString) -> CFDictionary? { nil }
nonisolated(unsafe) public let kCGImageDestinationImageMaxPixelSize = text("kCGImageDestinationImageMaxPixelSize")

#if !SIM_OBJC_RUNTIME  // else in compiler/overlay/objc/ImageIO.h
public enum CGImagePropertyOrientation: UInt32, Sendable {
    case up = 1, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left
}
#endif
extension CGImagePropertyOrientation {
    /// For a context in which the pixels, as they are written, are to be drawn the way a person sees them
    public func _upright(_ width: Int, _ height: Int) -> CGAffineTransform {
        let w = CGFloat(width), h = CGFloat(height)
        return switch self {
        case .up: .identity
        case .upMirrored: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
        case .down: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: w, ty: h)
        case .downMirrored: CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: h)
        case .leftMirrored: CGAffineTransform(a: 0, b: -1, c: -1, d: 0, tx: h, ty: w)
        case .right: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: w)
        case .rightMirrored: CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
        case .left: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: h, ty: 0)
        #if SIM_OBJC_RUNTIME
        @unknown default: .identity
        #endif
        }
    }
}
public enum CGImageSourceStatus: Int32, Sendable {
    case statusUnexpectedEOF = -5, statusInvalidData, statusUnknownType, statusReadingHeader, statusIncomplete, statusComplete
}

/// PNG, JPEG, WebP, GIF, HEIC, AVIF, TIFF, Targa, Photoshop, Windows bitmaps and icons.
public final class CGImageSource: @unchecked Sendable {
    fileprivate static let types = [SR_IMAGE_PNG.rawValue: "public.png", SR_IMAGE_JPEG.rawValue: "public.jpeg", SR_IMAGE_WEBP.rawValue: "org.webmproject.webp", SR_IMAGE_GIF.rawValue: "com.compuserve.gif", SR_IMAGE_TIFF.rawValue: "public.tiff", SR_IMAGE_BMP.rawValue: "com.microsoft.bmp", SR_IMAGE_ICO.rawValue: "com.microsoft.ico", SR_IMAGE_TGA.rawValue: "com.truevision.tga-image", SR_IMAGE_PSD.rawValue: "com.adobe.photoshop-image", SR_IMAGE_HEIC.rawValue: "public.heic", SR_IMAGE_AVIF.rawValue: "public.avif"]
    /// An opened file, freed when nobody uses it.
    fileprivate final class File {
        let ref: OpaquePointer
        private(set) var isProgressive = false, isGray = false
        init?(_ data: Data) {
            guard let ref = data.withUnsafeBytes({ sr_image_file_open($0.baseAddress, $0.count) }) else { return nil }
            self.ref = ref
            data.withUnsafeBytes { b in
                if b.count > 25, b[0] == 0x89, b[1] == 0x50 { isGray = b[25] == 0 || b[25] == 4; return }
                guard b.count > 4, b[0] == 0xff, b[1] == 0xd8 else { return }
                // Walk a JPEG's segments up to the one that starts the frame.
                var at = 2
                while at + 9 < b.count, b[at] == 0xff {
                    let marker = b[at + 1]
                    if marker == 0xff { at += 1; continue }
                    if (0xc0...0xcf).contains(marker), ![0xc4, 0xc8, 0xcc].contains(marker) {
                        isProgressive = [0xc2, 0xc6, 0xca, 0xce].contains(marker); isGray = b[at + 9] == 1
                        return
                    }
                    if marker == 0xda { return }
                    at += 2 + Int(b[at + 2]) << 8 + Int(b[at + 3])
                }
            }
        }
        deinit { sr_release(UnsafeMutableRawPointer(ref)) }
        var format: SrImageFormat { sr_image_file_format(ref) }
        var count: Int { Int(sr_image_file_frame_count(ref)) }
        /// The key of the part of the properties that is about animation.
        var animation: CFString? { format == SR_IMAGE_GIF ? kCGImagePropertyGIFDictionary : format == SR_IMAGE_WEBP ? kCGImagePropertyWebPDictionary : format == SR_IMAGE_PNG && sr_image_file_loop_count(ref) >= 0 ? kCGImagePropertyPNGDictionary : nil }
        func image(_ frame: Int, _ size: Int, upright: Bool = false) -> CGImage? {
            guard var image = sr_image_file_copy_frame(ref, Int32(frame), Int32(clamping: size)) else { return nil }
            if upright, let turned = sr_image_copy_upright(image, sr_image_file_orientation(ref)) { sr_release(UnsafeMutableRawPointer(image)); image = turned }
            defer { sr_release(UnsafeMutableRawPointer(image)) }
            return CGImage._sim(retaining: UnsafeMutableRawPointer(image), alpha: sr_image_file_has_alpha(ref) ? .last : isGray ? .none : .noneSkipLast, gray: isGray)
        }
    }
    private let lock = NSLock()
    private var file: File?, isFinal = false, known: Facts?
    /// Set for a Radiance picture, whose numbers go beyond white.
    fileprivate private(set) var radiance: Radiance?
    fileprivate private(set) var size = 0
    fileprivate private(set) var data = Data()
    /// What the file says about the picture, read when somebody asks.
    fileprivate var facts: Facts {
        lock.lock(); defer { lock.unlock() }
        if let known { return known }
        let out = Container.read([UInt8](data)); known = out; return out
    }

    fileprivate init() {}
    fileprivate convenience init(data: Data) { self.init(); update(data, final: true) }
    fileprivate func update(_ data: Data, final: Bool) {
        lock.lock(); defer { lock.unlock() }
        size = data.count; self.data = data; known = nil; isFinal = final; radiance = Radiance(data); file = radiance == nil ? File(data) : nil
    }
    fileprivate var type: String? { lock.withLock { radiance != nil ? "public.radiance" : file.flatMap { Self.types[$0.format.rawValue] } } }
    fileprivate var count: Int { lock.withLock { radiance != nil ? 1 : file?.count ?? 0 } }
    fileprivate var first: File? { lock.withLock { file } }
    fileprivate func frame(_ index: Int) -> (file: File, index: Int)? { lock.withLock { file.flatMap { (0..<$0.count).contains(index) ? ($0, index) : nil } } }
    fileprivate var status: CGImageSourceStatus {
        lock.withLock {
            if let radiance { return radiance.isComplete ? .statusComplete : isFinal ? .statusUnexpectedEOF : .statusIncomplete }
            guard let file else { return !isFinal ? .statusReadingHeader : data.starts(with: [0, 0, 1, 0]) ? .statusInvalidData : .statusUnknownType }
            return sr_image_file_is_complete(file.ref) ? .statusComplete : isFinal ? .statusUnexpectedEOF : .statusIncomplete
        }
    }
}

public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { CGImageSource(data: data as Data) }
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? {
    (try? Data(contentsOf: url as URL)).map { CGImageSource(data: $0) }
}
public func CGImageSourceCreateWithDataProvider(_ provider: CGDataProvider, _ options: CFDictionary?) -> CGImageSource? {
    provider.data.map { CGImageSource(data: $0 as Data) }
}
/// For a file that is still loading. Give CGImageSourceUpdateData() all of the data so far each time.
public func CGImageSourceCreateIncremental(_ options: CFDictionary?) -> CGImageSource { CGImageSource() }
public func CGImageSourceUpdateData(_ source: CGImageSource, _ data: CFData, _ final: Bool) { source.update(data as Data, final: final) }
public func CGImageSourceUpdateDataProvider(_ source: CGImageSource, _ provider: CGDataProvider, _ final: Bool) { if let data = provider.data { source.update(data as Data, final: final) } }
public func CGImageSourceGetType(_ source: CGImageSource) -> CFString? { source.type.map(text) }
public func CGImageSourceGetCount(_ source: CGImageSource) -> Int { source.count }
public func CGImageSourceGetPrimaryImageIndex(_ source: CGImageSource) -> Int { 0 }
public func CGImageSourceGetStatus(_ source: CGImageSource) -> CGImageSourceStatus { source.status }
public func CGImageSourceGetStatusAtIndex(_ source: CGImageSource, _ index: Int) -> CGImageSourceStatus {
    let count = source.count, all = source.status
    if index + 1 < count { return .statusComplete }  // a later frame has begun
    return index < count || all != .statusComplete ? all : .statusInvalidData
}
public func CGImageSourceRemoveCacheAtIndex(_ source: CGImageSource, _ index: Int) {}
public func CGImageSourceCopyTypeIdentifiers() -> CFArray { ["public.png", "public.jpeg", "org.webmproject.webp", "com.compuserve.gif", "com.microsoft.bmp", "com.microsoft.ico", "com.truevision.tga-image", "com.adobe.photoshop-image", "public.tiff", "public.heic", "public.avif", "public.radiance"] as NSArray }
public func CGImageSourceCreateImageAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? {
    let factor = number((options as? [String: Any])?[kCGImageSourceSubsampleFactor as String]) ?? 1
    if let radiance = source.radiance {
        guard index == 0, let image = radiance.image() else { return nil }
        return factor > 1 ? image.reduced(maxPixelSize: (Double(max(image.width, image.height)) / factor).rounded(.up)) : image
    }
    guard let (file, frame) = source.frame(index) else { return nil }
    let longer = Double(max(sr_image_file_frame_width(file.ref, Int32(frame)), sr_image_file_frame_height(file.ref, Int32(frame))))
    return file.image(frame, factor > 1 ? Int((longer / factor).rounded(.up)) : 0)
}
/// What is true of the whole file.
public func CGImageSourceCopyProperties(_ source: CGImageSource, _ options: CFDictionary?) -> CFDictionary? {
    if source.radiance != nil { return [kCGImagePropertyFileSize as String: source.size] as NSDictionary }
    guard let file = source.first else { return nil }
    var out: [String: Any] = [kCGImagePropertyFileSize as String: source.size]
    let loops = sr_image_file_loop_count(file.ref)
    if let key = file.animation, loops >= 0 { out[key as String] = ["LoopCount": Int(loops)] as NSDictionary }
    return out as NSDictionary
}
public func CGImageSourceCopyMetadataAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CGImageMetadata? {
    guard source.frame(index) != nil else { return nil }
    let out = source.facts.metadata
    return out.tags.isEmpty ? nil : out
}
public func CGImageSourceCopyPropertiesAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CFDictionary? {
    if let radiance = source.radiance {
        return index == 0 ? ["PixelWidth": radiance.width, "PixelHeight": radiance.height, "Depth": 16, "ColorModel": "RGB", "HasAlpha": false, "IsFloat": true] as NSDictionary : nil
    }
    guard let (file, frame) = source.frame(index) else { return nil }
    var out: [String: Any] = ["PixelWidth": Int(sr_image_file_frame_width(file.ref, Int32(frame))), "PixelHeight": Int(sr_image_file_frame_height(file.ref, Int32(frame))), "Depth": 8, "ColorModel": file.isGray ? "Gray" : "RGB", "HasAlpha": sr_image_file_has_alpha(file.ref)]
    var groups = source.facts.properties
    if file.format == SR_IMAGE_JPEG { groups["{JFIF}", default: [:]]["IsProgressive"] = file.isProgressive }
    // JPEGs always say which way is up, others only if they know.
    let turned = Exif.double(groups["{TIFF}"]?["Orientation"]).flatMap { (1...8).contains($0) ? UInt32($0) : nil }
    if let orientation = turned ?? ([SR_IMAGE_JPEG, SR_IMAGE_TIFF].contains(file.format) ? UInt32(sr_image_file_orientation(file.ref)) : nil) {
        out["Orientation"] = orientation; groups["{TIFF}", default: [:]]["Orientation"] = orientation
    }
    if let x = Exif.double(groups["{TIFF}"]?["XResolution"]), let y = Exif.double(groups["{TIFF}"]?["YResolution"]) {
        let factor = Exif.double(groups["{TIFF}"]?["ResolutionUnit"]) == 3 ? 2.54 : 1
        out["DPIWidth"] = x * factor; out["DPIHeight"] = y * factor
    } else if let unit = Exif.double(groups["{JFIF}"]?["DensityUnit"]), unit > 0, let x = Exif.double(groups["{JFIF}"]?["XDensity"]), let y = Exif.double(groups["{JFIF}"]?["YDensity"]) {
        out["DPIWidth"] = unit == 2 ? x * 2.54 : x; out["DPIHeight"] = unit == 2 ? y * 2.54 : y
    } else if let x = Exif.double(groups["{PNG}"]?["XPixelsPerMeter"]), let y = Exif.double(groups["{PNG}"]?["YPixelsPerMeter"]) {
        out["DPIWidth"] = (x * 0.0254 * 1000).rounded() / 1000; out["DPIHeight"] = (y * 0.0254 * 1000).rounded() / 1000
    }
    for (name, values) in groups where !values.isEmpty { out[name] = values as NSDictionary }
    if let key = file.animation {
        // Files often ask for no delay at all, which every viewer plays at ten frames a second.
        let wait = sr_image_file_frame_duration(file.ref, Int32(frame))
        out[key as String] = (groups[key as String] ?? [:]).merging(["UnclampedDelayTime": wait, "DelayTime": wait < 0.0195 ? 0.1 : wait]) { $1 } as NSDictionary
    }
    return out as NSDictionary
}

/// Never larger than the image. kCGImageSourceCreateThumbnailWithTransform turns it the way the orientation says.
public func CGImageSourceCreateThumbnailAtIndex(_ source: CGImageSource, _ index: Int, _ options: CFDictionary?) -> CGImage? {
    let options = options as? [String: Any] ?? [:]
    func isOn(_ key: CFString) -> Bool { options[key as String] as? Bool == true }
    guard isOn(kCGImageSourceCreateThumbnailFromImageAlways) || isOn(kCGImageSourceCreateThumbnailFromImageIfAbsent) else { return nil }
    let limit = number(options[kCGImageSourceThumbnailMaxPixelSize as String]) ?? 0
    if let radiance = source.radiance {
        guard index == 0, let image = radiance.image() else { return nil }
        return limit >= 1 && limit < Double(max(image.width, image.height)) ? image.reduced(maxPixelSize: limit) : image
    }
    guard let (file, frame) = source.frame(index) else { return nil }
    return file.image(frame, limit >= 1 ? Int(limit) : 0, upright: isOn(kCGImageSourceCreateThumbnailWithTransform))
}

extension CGImage {
    fileprivate func redrawn(maxPixelSize: Double) -> CGImage? {
        let scale = min(maxPixelSize / Double(max(width, height)), 1)
        let w = max(Int((Double(width) * scale).rounded()), 1), h = max(Int((Double(height) * scale).rounded()), 1)
        let info = [.none, .noneSkipFirst, .noneSkipLast].contains(alphaInfo) ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
        guard let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue) else { return nil }
        context.interpolationQuality = .high
        context.draw(self, in: CGRect(x: 0, y: 0, width: w, height: h))
        return context.makeImage()
    }
}

/// Writes PNG, JPEG, TIFF, an animated GIF or PNG and, if libheif and its encoder are installed, HEIC and AVIF. PNG and JPEG keep what the
/// properties and tags say about a picture; animations keep their delays and loop count, the others which way is up.
public final class CGImageDestination {
    fileprivate let type: String, count: Int
    fileprivate let write: (Data) -> Bool
    fileprivate var pending: [(image: CGImage, properties: [String: Any], tags: [CGImageMetadataTag])] = []
    /// Finished data, when a file is copied without drawing it again.
    fileprivate var ready: Data?
    fileprivate var properties: [String: Any] = [:]
    fileprivate init?(_ type: CFString, _ count: Int, _ write: @escaping (Data) -> Bool) {
        guard count == 1 && ["public.jpeg", "public.heic", "public.avif"].contains(type as String) || count > 0 && ["public.png", "public.tiff", "com.compuserve.gif"].contains(type as String) else { return nil }
        self.type = type as String; self.count = count; self.write = write
    }
}
public func CGImageDestinationCopyTypeIdentifiers() -> CFArray { ["public.png", "public.jpeg", "com.compuserve.gif", "public.tiff", "public.heic", "public.avif"] as NSArray }
public func CGImageDestinationCreateWithData(_ data: CFMutableData, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? {
    CGImageDestination(type, count) { data.append($0); return true }
}
public func CGImageDestinationCreateWithDataConsumer(_ consumer: CGDataConsumer, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? {
    CGImageDestination(type, count) { consumer._put($0) }
}
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int, _ options: CFDictionary?) -> CGImageDestination? {
    CGImageDestination(type, count) { (try? $0.write(to: url as URL, options: .atomic)) != nil }
}
public func CGImageDestinationSetProperties(_ destination: CGImageDestination, _ properties: CFDictionary?) { destination.properties = properties as? [String: Any] ?? [:] }
public func CGImageDestinationAddImage(_ destination: CGImageDestination, _ image: CGImage, _ properties: CFDictionary?) {
    if destination.pending.count < destination.count { destination.pending.append((image, properties as? [String: Any] ?? [:], [])) }
}
public func CGImageDestinationAddImageAndMetadata(_ destination: CGImageDestination, _ image: CGImage, _ metadata: CGImageMetadata?, _ options: CFDictionary?) {
    if destination.pending.count < destination.count { destination.pending.append((image, options as? [String: Any] ?? [:], metadata?.tags.map { $0 } ?? [])) }
}
/// What the source says about the image comes along, unless `properties` says otherwise. NSNull there takes something away.
public func CGImageDestinationAddImageFromSource(_ destination: CGImageDestination, _ source: CGImageSource, _ index: Int, _ properties: CFDictionary?) {
    guard destination.pending.count < destination.count, let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { return }
    var all = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any] ?? [:], facts = source.facts
    all["{JFIF}"] = nil
    for (key, value) in properties as? [String: Any] ?? [:] {
        if value is NSNull {
            if key == "{GPS}" { facts.removeLocation() }
            for inner in (all[key] as? [String: Any] ?? [:]).keys { if let path = Match.path(key, inner) { facts.remove(path) } }
            all[key] = nil
        } else if key.hasPrefix("{"), var mine = all[key] as? [String: Any], let new = value as? [String: Any] {
            for (inner, value) in new {
                if value is NSNull { mine[inner] = nil; if let path = Match.path(key, inner) { facts.remove(path) } } else { mine[inner] = value }
            }
            all[key] = mine
        } else { all[key] = value }
    }
    destination.pending.append((image, all, facts.tags))
}
/// Copies a JPEG, PNG or GIF without drawing it again, with other tags. Without kCGImageDestinationMergeMetadata, the given tags replace all others.
public func CGImageDestinationCopyImageSource(_ destination: CGImageDestination, _ source: CGImageSource, _ options: CFDictionary?, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool {
    let options = options as? [String: Any] ?? [:]
    func isOn(_ key: CFString) -> Bool { (options[key as String] as? NSNumber)?.boolValue ?? options[key as String] as? Bool ?? false }
    guard destination.pending.isEmpty, destination.ready == nil, source.type == destination.type else { return false }
    var facts = source.facts
    let given = options[kCGImageDestinationMetadata as String] as? CGImageMetadata
    if let given {
        if !isOn(kCGImageDestinationMergeMetadata) { facts = Facts() }
        if let given = given as? CGMutableImageMetadata { given.removed.sorted().forEach { facts.remove($0) } }
        for tag in given.tags { facts.remove("\(tag.prefix):\(tag.name)") }
        facts = Facts(properties: facts.groups, metadata: facts.tags + given.tags)
    }
    if let orientation = Exif.double(options[kCGImageDestinationOrientation as String]) { facts.remove("tiff:Orientation"); facts.groups["{TIFF}", default: [:]]["Orientation"] = Int(orientation) }
    if let date = options[kCGImageDestinationDateTime as String] {
        let format = DateFormatter(); format.locale = Locale(identifier: "en_US_POSIX"); format.dateFormat = "yyyy:MM:dd HH:mm:ss"
        if let words = date as? String ?? (date as? Date).map(format.string) { facts.groups["{TIFF}", default: [:]]["DateTime"] = words; facts.groups["{Exif}", default: [:]].merge(["DateTimeOriginal": words, "DateTimeDigitized": words]) { $1 } }
    }
    if isOn(kCGImageMetadataShouldExcludeGPS) { facts.removeLocation() }
    if isOn(kCGImageMetadataShouldExcludeXMP) { facts.tags = [] }
    let data = destination.type == "com.compuserve.gif" ? source.data : Container.rewritten(source.data, facts)
    guard let data, destination.write(data) else { return false }
    destination.ready = data
    return true
}
public func CGImageDestinationFinalize(_ destination: CGImageDestination) -> Bool {
    if destination.ready != nil { return true }
    guard destination.pending.count == destination.count else { return false }
    let limit = number(destination.pending[0].properties[kCGImageDestinationImageMaxPixelSize as String] ?? destination.properties[kCGImageDestinationImageMaxPixelSize as String])
    let images = destination.pending.compactMap { limit.map($0.image.redrawn) ?? $0.image }, each = destination.pending.map(\.properties), tags = destination.pending[0].tags
    destination.pending = []
    guard images.count == destination.count else { return false }
    let image = images[0], properties = each[0].merging(destination.properties) { mine, _ in mine }, type = destination.type
    let turned = Int32(Exif.double(properties["Orientation"]) ?? 1), quality = min(max(number(properties[kCGImageDestinationLossyCompressionQuality as String]) ?? 0.8, 0), 1)
    let animated = type == "com.compuserve.gif" || type == "public.png" && images.count > 1
    if animated || !["public.png", "public.jpeg"].contains(type) {
        let own = type == "public.png" ? "{PNG}" : "{GIF}"
        let waits = each.map { properties in
            let animation = (properties[own] ?? properties["{GIF}"] ?? properties["{WebP}"] ?? properties["{PNG}"]) as? [String: Any]
            return number(animation?["UnclampedDelayTime"]) ?? number(animation?["DelayTime"]) ?? 0
        }
        let loops = Int32(number((destination.properties[own] as? [String: Any])?["LoopCount"]) ?? -1), refs = images.map { $0._simRetained }
        defer { refs.forEach { sr_release($0) } }
        let pictures = refs.map { OpaquePointer($0) as OpaquePointer? }, count = Int32(refs.count)
        var out = Data()
        let ok = withUnsafeMutablePointer(to: &out) { out in
            let put: SrDataWriter = { user, bytes, count in user!.assumingMemoryBound(to: Data.self).pointee.append(Data(bytes: bytes!, count: count)) }
            switch type {
            case "public.png": return sr_apng_encode(pictures, waits, count, loops, put, out)
            case "public.tiff": return sr_tiff_encode(pictures, count, turned, put, out)
            case "com.compuserve.gif": return sr_gif_encode(pictures, waits, count, loops, put, out)
            default: return sr_heif_encode(pictures[0], type == "public.avif", quality, turned, put, out)
            }
        }
        return ok && destination.write(out)
    }
    guard let data = image.encoded(jpegQuality: type == "public.jpeg" ? quality : nil) else { return false }
    var groups = properties.compactMapValues { $0 as? [String: Any] }
    if let orientation = Exif.double(properties["Orientation"]) { groups["{TIFF}", default: [:]]["Orientation"] = Int(orientation) }
    if let x = Exif.double(properties["DPIWidth"]), let y = Exif.double(properties["DPIHeight"]) {
        if destination.type == "public.png" { groups["{PNG}", default: [:]].merge(["XPixelsPerMeter": (x / 0.0254).rounded(), "YPixelsPerMeter": (y / 0.0254).rounded()]) { $1 } }
        else { groups["{TIFF}", default: [:]].merge(["XResolution": x, "YResolution": y, "ResolutionUnit": 2]) { $1 } }
    }
    if groups["{Exif}"]?["PixelXDimension"] != nil { groups["{Exif}"]?["PixelXDimension"] = image.width; groups["{Exif}"]?["PixelYDimension"] = image.height }
    var facts = Facts(properties: groups, metadata: tags)
    if (properties[kCGImageMetadataShouldExcludeGPS as String] as? NSNumber)?.boolValue ?? properties[kCGImageMetadataShouldExcludeGPS as String] as? Bool == true { facts.removeLocation() }
    if (properties[kCGImageMetadataShouldExcludeXMP as String] as? NSNumber)?.boolValue ?? properties[kCGImageMetadataShouldExcludeXMP as String] as? Bool == true { facts.tags = [] }
    return destination.write(facts.isEmpty ? data : Container.rewritten(data, facts) ?? data)
}

// MARK: Animations

/// Plays an animated picture: the block gets each frame when it is due, on the main queue, and may set `stop`.
public typealias CGImageSourceAnimationBlock = (_ index: Int, _ image: CGImage, _ stop: UnsafeMutablePointer<Bool>) -> Void
@discardableResult public func CGAnimateImageDataWithBlock(_ data: CFData, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus { animate(CGImageSource(data: data as Data), options, block) }
@discardableResult public func CGAnimateImageAtURLWithBlock(_ url: CFURL, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus {
    guard let data = try? Data(contentsOf: url as URL) else { return CGImageAnimationStatus.corruptInputImage.rawValue }
    return animate(CGImageSource(data: data), options, block)
}
private func animate(_ source: CGImageSource, _ options: CFDictionary?, _ block: @escaping CGImageSourceAnimationBlock) -> OSStatus {
    let count = CGImageSourceGetCount(source), wishes = options as? [String: Any] ?? [:]
    guard count > 0 else { return CGImageAnimationStatus.corruptInputImage.rawValue }
    func number(_ key: CFString) -> Double? { (wishes[key as String] as? NSNumber)?.doubleValue }
    let every = number(kCGImageAnimationDelayTime), kind = source.animationKeys
    var loops = number(kCGImageAnimationLoopCount) ?? .infinity
    if number(kCGImageAnimationLoopCount) == nil, let kind, let all = CGImageSourceCopyProperties(source, nil) as? [String: Any], let own = all[kind.part] as? [String: Any], let n = (own[kind.loops] as? NSNumber)?.doubleValue, n > 0 { loops = n }
    let run = Animation(source: source, block: block, count: count, loops: loops, delay: { i in
        if let every { return every }
        guard let kind, let all = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any], let own = all[kind.part] as? [String: Any], let d = (own[kind.delay] as? NSNumber)?.doubleValue, d > 0.01 else { return 0.1 }
        return d
    })
    run.index = min(count - 1, max(0, Int(number(kCGImageAnimationStartIndex) ?? 0)))
    DispatchQueue.main.async { run.show(due: DispatchTime.now()) }
    return 0
}
private final class Animation: @unchecked Sendable {
    let source: CGImageSource, block: CGImageSourceAnimationBlock, count: Int, delay: (Int) -> Double
    var loops: Double, index = 0
    init(source: CGImageSource, block: @escaping CGImageSourceAnimationBlock, count: Int, loops: Double, delay: @escaping (Int) -> Double) { self.source = source; self.block = block; self.count = count; self.loops = loops; self.delay = delay }
    func show(due: DispatchTime) {
        var stop = false
        if let image = CGImageSourceCreateImageAtIndex(source, index, nil) { block(index, image, &stop) }
        let next = max(due + delay(index), DispatchTime.now())
        index += 1
        if index == count { index = 0; loops -= 1 }
        // The last frame stays.
        guard !stop, count > 1, loops > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: next) { self.show(due: next) }
    }
}
extension CGImageSource {
    fileprivate var animationKeys: (part: String, delay: String, loops: String)? {
        switch type {
        case "com.compuserve.gif": (kCGImagePropertyGIFDictionary as String, kCGImagePropertyGIFDelayTime as String, kCGImagePropertyGIFLoopCount as String)
        case "org.webmproject.webp": (kCGImagePropertyWebPDictionary as String, kCGImagePropertyWebPDelayTime as String, kCGImagePropertyWebPLoopCount as String)
        case "public.png": (kCGImagePropertyPNGDictionary as String, kCGImagePropertyAPNGDelayTime as String, kCGImagePropertyAPNGLoopCount as String)
        default: nil
        }
    }
}
