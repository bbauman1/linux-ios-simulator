import CoreGraphics
import Foundation
import ImageIO

func context(_ w: Int, _ h: Int, _ info: UInt32 = CGImageAlphaInfo.premultipliedLast.rawValue, space: CGColorSpace = CGColorSpaceCreateDeviceRGB(), data: UnsafeMutableRawPointer? = nil, row: Int = 0) -> CGContext {
    CGContext(data: data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: row, space: space, bitmapInfo: info)!
}
extension CGContext {
    /// The bytes of a pixel, with y counted from the top as in memory.
    func pixel(_ x: Int, _ y: Int) -> [UInt8] {
        let n = bitsPerPixel / 8
        return (0..<n).map { data!.load(fromByteOffset: y * bytesPerRow + x * n + $0, as: UInt8.self) }
    }
}

@main struct Main {
    nonisolated(unsafe) static var released = 0  // The callbacks are C functions on Apple's systems, and can't keep variables.
    static func main() {
        let t = CGAffineTransform(translationX: 10, y: 20).scaledBy(x: 2, y: 3).rotated(by: 0.5)
        let p = CGPoint(x: 3, y: 4).applying(t).applying(t.inverted())
        check(abs(p.x - 3) < 1e-9 && abs(p.y - 4) < 1e-9, "inverse")
        same(CGPoint(x: 1, y: 1).applying(CGAffineTransform(translationX: 10, y: 0).scaledBy(x: 2, y: 2)), CGPoint(x: 12, y: 2), "order")

        let red = CGColor(red: 1, green: 0, blue: 0, alpha: 1), blue = CGColor(red: 0, green: 0, blue: 1, alpha: 1)
        // The origin is at the bottom left, and memory starts at the top.
        let c = context(4, 4)
        c.setFillColor(red); c.fill(CGRect(x: 0, y: 0, width: 4, height: 1))
        same(c.pixel(0, 3), [255, 0, 0, 255], "bottom row"); same(c.pixel(0, 0), [0, 0, 0, 0], "top row")
        same(c.ctm, .identity, "CTM")
        let little = context(1, 1, CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        little.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 0.5)); little.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        same(little.pixel(0, 0), [0, 0, 128, 128], "BGRA")
        let gray = context(1, 1, CGImageAlphaInfo.none.rawValue, space: CGColorSpaceCreateDeviceGray())
        gray.setFillColor(gray: 0.5, alpha: 1); gray.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        same(gray.pixel(0, 0), [128], "gray")
        check(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.last.rawValue) == nil, "a format iOS refuses")

        // An image keeps its orientation when it is drawn, cropped and read back.
        let image = c.makeImage()!
        let copy = context(4, 4)
        copy.interpolationQuality = .none
        copy.draw(image, in: CGRect(x: 0, y: 0, width: 4, height: 4))
        same(copy.pixel(0, 3), [255, 0, 0, 255], "drawn image, bottom"); same(copy.pixel(0, 0), [0, 0, 0, 0], "drawn image, top")
        let bottom = image.cropping(to: CGRect(x: 0, y: 3, width: 2, height: 1))!
        same([UInt8]((bottom.dataProvider!.data! as Data).prefix(4)), [255, 0, 0, 255], "cropped from the top left"); same(bottom.width, 2, "cropped width")
        let alpha = context(4, 4, CGImageAlphaInfo.alphaOnly.rawValue, space: CGColorSpaceCreateDeviceGray())
        alpha.draw(image, in: CGRect(x: 0, y: 0, width: 4, height: 4))
        same([alpha.pixel(0, 3), alpha.pixel(0, 0)], [[255], [0]], "alpha only")

        // The app's own memory: what it writes is used, and drawing shows up there at once.
        var memory = [UInt8](repeating: 0, count: 16)
        memory.withUnsafeMutableBytes { bytes in
            bytes[0] = 255; bytes[3] = 255
            let own = context(2, 2, data: bytes.baseAddress, row: 8)
            own.setFillColor(blue); own.fill(CGRect(x: 1, y: 0, width: 1, height: 1))
            same(Array(bytes), [255, 0, 0, 255, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255], "shared memory")
            bytes[5] = 255; bytes[7] = 255
            let data = own.makeImage()!.dataProvider!.data! as Data
            same(Array(data[4..<8]), [0, 255, 0, 255], "a pixel written later")
        }

        let path = CGMutablePath()
        path.addArc(center: .zero, radius: 10, startAngle: 0, endAngle: .pi / 2, clockwise: false)
        let box = path.boundingBoxOfPath
        check(abs(box.minX) < 0.01 && abs(box.minY) < 0.01 && abs(box.maxX - 10) < 0.01 && abs(box.maxY - 10) < 0.01, "a quarter circle, counterclockwise: \(box)")
        var types: [CGPathElementType] = []
        CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil).applyWithBlock { types.append($0.pointee.type) }
        same(types, [.moveToPoint, .addLineToPoint, .addLineToPoint, .addLineToPoint, .closeSubpath], "elements of a rectangle")
        check(CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil).contains(CGPoint(x: 5, y: 5)), "contains")

        // A path keeps its place when the CTM changes before it is drawn.
        let moved = context(4, 4)
        moved.setFillColor(red); moved.addRect(CGRect(x: 0, y: 0, width: 1, height: 1)); moved.translateBy(x: 3, y: 3); moved.fillPath()
        same([moved.pixel(0, 3), moved.pixel(3, 0)], [[255, 0, 0, 255], [0, 0, 0, 0]], "path and CTM")

        let shaded = context(100, 1), gradient = CGGradient(colorsSpace: nil, colors: [red, blue] as CFArray, locations: nil)!
        shaded.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 100, y: 0), options: [])
        check(shaded.pixel(2, 0)[0] > 240 && shaded.pixel(97, 0)[2] > 240, "gradient")

        // ImageIO
        let picture = context(40, 20, CGImageAlphaInfo.noneSkipLast.rawValue)
        picture.setFillColor(red); picture.fill(CGRect(x: 0, y: 10, width: 40, height: 10)); picture.setFillColor(blue); picture.fill(CGRect(x: 0, y: 0, width: 40, height: 10))
        func encode(_ type: String) -> Data {
            let out = CFDataCreateMutable(nil, 0)!, destination = CGImageDestinationCreateWithData(out, type as CFString, 1, nil)!
            CGImageDestinationAddImage(destination, picture.makeImage()!, nil)
            check(CGImageDestinationFinalize(destination), "write \(type)")
            return out as Data
        }
        for type in ["public.png", "public.jpeg"] {
            let source = CGImageSourceCreateWithData(encode(type) as CFData, nil)!
            same(CGImageSourceGetType(source) as String?, type, "type"); same(CGImageSourceGetCount(source), 1, "count")
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as NSDictionary?
            same(properties?[kCGImagePropertyPixelWidth] as? Int, 40, "width of \(type)")
        }
        // The same JPEG with an Exif block that says 6: the top of the scene is on the right of the stored picture.
        var jpeg = encode("public.jpeg")
        let exif: [UInt8] = [0xff, 0xe1, 0, 34, 0x45, 0x78, 0x69, 0x66, 0, 0, 0x4d, 0x4d, 0, 42, 0, 0, 0, 8, 0, 1, 1, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0]
        jpeg.insert(contentsOf: exif, at: 2)
        let source = CGImageSourceCreateWithData(jpeg as CFData, nil)!
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: CGFloat(20)]
        same((CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as NSDictionary?)?[kCGImagePropertyOrientation] as? UInt32, 6, "orientation")
        let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)!
        same([thumbnail.width, thumbnail.height], [10, 20], "turned and scaled")
        let row = thumbnail.dataProvider!.data! as Data
        check(row[1 * 4 + 2] > 200 && row[8 * 4] > 200, "the stored top, in red, is now on the right")
        // An animated GIF, there and back, all at once and while it loads.
        let film = NSMutableData(), writer = CGImageDestinationCreateWithData(film, "com.compuserve.gif" as CFString, 3, nil)!
        CGImageDestinationSetProperties(writer, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for (i, color) in [red, blue, red].enumerated() {
            let c = context(8, 8); c.setFillColor(color); c.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
            CGImageDestinationAddImage(writer, c.makeImage()!, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: Double(i) * 0.2]] as CFDictionary)
        }
        check(CGImageDestinationFinalize(writer), "write a GIF")
        let gif = CGImageSourceCreateWithData(film, nil)!
        same(CGImageSourceGetType(gif) as String?, "com.compuserve.gif", "GIF"); same(CGImageSourceGetCount(gif), 3, "GIF frames")
        same(((CGImageSourceCopyProperties(gif, nil)! as NSDictionary)[kCGImagePropertyGIFDictionary] as? [String: Any])?["LoopCount"] as? Int, 0, "loops for ever")
        let delays = (0..<3).map { ((CGImageSourceCopyPropertiesAtIndex(gif, $0, nil)! as NSDictionary)[kCGImagePropertyGIFDictionary] as! [String: Any])[kCGImagePropertyGIFDelayTime as String] as! Double }
        same(delays, [0.1, 0.2, 0.4], "delays; none at all counts as 0.1")
        let second = context(1, 1); second.draw(CGImageSourceCreateImageAtIndex(gif, 1, nil)!, in: CGRect(x: 0, y: 0, width: 1, height: 1)); same(second.pixel(0, 0), [0, 0, 255, 255], "second frame")
        // The same frames as an animated PNG and as the pages of a TIFF
        for type in ["public.png", "public.tiff"] {
            let out = NSMutableData(), other = CGImageDestinationCreateWithData(out, type as CFString, 3, nil)!
            CGImageDestinationSetProperties(other, [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGLoopCount: 2]] as CFDictionary)
            for i in 0..<3 { CGImageDestinationAddImage(other, CGImageSourceCreateImageAtIndex(gif, i, nil)!, [kCGImagePropertyPNGDictionary: [kCGImagePropertyAPNGDelayTime: 0.5]] as CFDictionary) }
            check(CGImageDestinationFinalize(other), "write \(type)")
            let back = CGImageSourceCreateWithData(out, nil)!
            same(CGImageSourceGetType(back) as String?, type, "type"); same(CGImageSourceGetCount(back), 3, "count in \(type)")
            let two = context(1, 1); two.draw(CGImageSourceCreateImageAtIndex(back, 1, nil)!, in: CGRect(x: 0, y: 0, width: 1, height: 1)); same(two.pixel(0, 0), [0, 0, 255, 255], "second in \(type)")
            let png = (CGImageSourceCopyPropertiesAtIndex(back, 1, nil)! as NSDictionary)[kCGImagePropertyPNGDictionary] as? [String: Any]
            same(png?[kCGImagePropertyAPNGDelayTime as String] as? Double, type == "public.png" ? 0.5 : nil, "delay in \(type)")
            same(((CGImageSourceCopyProperties(back, nil)! as NSDictionary)[kCGImagePropertyPNGDictionary] as? [String: Any])?["LoopCount"] as? Int, type == "public.png" ? 2 : nil, "loops in \(type)")
        }
        let loading = CGImageSourceCreateIncremental(nil)
        same(CGImageSourceGetStatus(loading), .statusReadingHeader, "nothing yet")
        CGImageSourceUpdateData(loading, film.subdata(with: NSRange(location: 0, length: film.length - 20)) as CFData, false); same(CGImageSourceGetStatus(loading), .statusIncomplete, "half")
        CGImageSourceUpdateData(loading, film, true); same(CGImageSourceGetStatus(loading), .statusComplete, "whole"); same(CGImageSourceGetCount(loading), 3, "whole count")
        same(CGImageSourceGetCount(CGImageSourceCreateWithData(Data([1, 2, 3]) as CFData, nil)!), 0, "not an image")
        same("\(CGSize(width: 1, height: 2.5)) \(CGRect(x: 1, y: 2, width: 3, height: 4))", "(1.0, 2.5) (1.0, 2.0, 3.0, 4.0)", "printed like iOS")
        // A Windows bitmap, 2 by 2 with 24 bits: the bottom row comes first and each row is padded to 4 bytes.
        func bytes(_ n: Int, _ size: Int = 4) -> [UInt8] { (0..<size).map { UInt8(truncatingIfNeeded: n >> (8 * $0)) } }
        let zeros = [UInt8](repeating: 0, count: 24), info = Array([bytes(40), bytes(2), bytes(2), bytes(1, 2), bytes(24, 2), zeros].joined())
        let rows: [UInt8] = [255, 0, 0, 255, 255, 255, 0, 0, 0, 0, 255, 0, 255, 0, 0, 0]
        let bitmap = CGImageSourceCreateWithData(Data([[0x42, 0x4d], bytes(70), bytes(0), bytes(54), info, rows].joined()) as CFData, nil)!
        same(CGImageSourceGetType(bitmap) as String?, "com.microsoft.bmp", "bitmap type")
        let four = context(2, 2); four.draw(CGImageSourceCreateImageAtIndex(bitmap, 0, nil)!, in: CGRect(x: 0, y: 0, width: 2, height: 2))
        same([four.pixel(0, 0), four.pixel(1, 0), four.pixel(0, 1), four.pixel(1, 1)], [[255, 0, 0, 255], [0, 255, 0, 255], [0, 0, 255, 255], [255, 255, 255, 255]], "bitmap pixels")
        // The same as an icon, whose second picture hides the top left pixel
        let part = Array([bytes(40), bytes(2), bytes(4), bytes(1, 2), bytes(24, 2), zeros, rows, [0, 0, 0, 0, 0x80, 0, 0, 0]].joined())
        let icon = CGImageSourceCreateWithData(Data([[0, 0, 1, 0, 1, 0, 2, 2, 0, 0, 1, 0, 24, 0], bytes(part.count), bytes(22), part].joined()) as CFData, nil)!
        let small = context(2, 2); small.draw(CGImageSourceCreateImageAtIndex(icon, 0, nil)!, in: CGRect(x: 0, y: 0, width: 2, height: 2))
        same([small.pixel(0, 0), small.pixel(1, 0)], [[0, 0, 0, 0], [0, 255, 0, 255]], "icon with a mask")
        // Patterns: a red square in the lower left quarter of each 4 by 4 cell
        do {
            var callbacks = CGPatternCallbacks(version: 0, drawPattern: { _, c in c.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }, releaseInfo: { _ in Main.released += 1 })
            let pattern = CGPattern(info: nil, bounds: CGRect(x: 0, y: 0, width: 4, height: 4), matrix: CGAffineTransform(translationX: 1, y: 0), xStep: 4, yStep: 4, tiling: .constantSpacing, isColored: true, callbacks: &callbacks)!
            let tiled = context(12, 12); var half: CGFloat = 0.5
            tiled.translateBy(x: 1, y: 1)  // which doesn't move the pattern
            tiled.setFillColorSpace(CGColorSpace(patternBaseSpace: nil)!); tiled.setFillPattern(pattern, colorComponents: &half)
            tiled.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
            same([tiled.pixel(1, 10), tiled.pixel(2, 9), tiled.pixel(5, 6), tiled.pixel(3, 10), tiled.pixel(0, 10), tiled.pixel(9, 10)], [[128, 0, 0, 128], [0, 0, 0, 0], [128, 0, 0, 128], [0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], "pattern")
            tiled.setFillColor(.black); tiled.fill(CGRect(x: 0, y: 0, width: 1, height: 1)); same(tiled.pixel(1, 10), [0, 0, 0, 255], "a color again")
        }
        same(released, 1, "pattern released")
        let ring = context(10, 10)
        ring.setLineWidth(2); ring.addRect(CGRect(x: 2, y: 2, width: 6, height: 6)); ring.replacePathWithStrokedPath(); ring.setFillColor(.black); ring.fillPath()
        same([ring.pixel(1, 5)[3], ring.pixel(2, 5)[3], ring.pixel(5, 5)[3]], [255, 255, 0], "outline of a stroke")
        // The left half of a mask lets through.
        let shade = CGContext(data: nil, width: 2, height: 1, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        shade.setFillColor(.white); shade.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        let hidden = context(4, 4); hidden.interpolationQuality = .none; hidden.clip(to: CGRect(x: 0, y: 0, width: 4, height: 4), mask: shade.makeImage()!); hidden.setFillColor(.black); hidden.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        same([hidden.pixel(0, 1)[3], hidden.pixel(3, 1)[3]], [255, 0], "clipped by an image")
        // Pixels go in and come out in the order that they were in, and an image keeps what it once handed out.
        let order: [(CGImageAlphaInfo, UInt32, [UInt8])] = [(.premultipliedLast, 0, [10, 20, 30, 40]), (.noneSkipLast, 0, [10, 20, 30, 255]), (.premultipliedFirst, 0x2000, [10, 20, 30, 40]), (.noneSkipFirst, 0x2000, [10, 20, 30, 255]), (.premultipliedFirst, 0, [40, 20, 30, 35])]
        for (alpha, byteOrder, want) in order {
            var given = [UInt8](repeating: 0, count: 2 * 20); for i in [0, 4, 8, 20, 24, 28] { given.replaceSubrange(i..<i + 4, with: want == [40, 20, 30, 35] ? want : [10, 20, 30, 40]) }
            let image = CGImage(width: 3, height: 2, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 20, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: alpha.rawValue | byteOrder),
                                provider: CGDataProvider(data: Data(given) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
            let out = image.dataProvider!.data! as Data
            same(out.count, 40, "size of \(alpha)"); // What is skipped can be anything: what was given, or full
            let skipped = alpha == .noneSkipLast || alpha == .noneSkipFirst
            same([out[0..<4], out[8..<12], out[28..<32]].map { skipped ? $0.prefix(3) + [255] : [UInt8]($0) }, [want, want, want], "pixels of \(alpha)")
            same(image.dataProvider === image.dataProvider, true, "the same provider")
        }
        // An app that writes into a context's own memory, with and without alpha
        for alpha in [CGImageAlphaInfo.premultipliedLast, .noneSkipLast, .noneSkipFirst, .premultipliedFirst] {
            let sheet = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: alpha.rawValue | ([.noneSkipFirst, .premultipliedFirst].contains(alpha) ? 0x2000 : 0))!
            let images = [9, 7, 30].map { memset(sheet.data!, Int32($0), 64); return sheet.makeImage()! }
            same(images.map { ($0.dataProvider!.data! as Data)[0] }, [9, 7, 30], "what was written each time, \(alpha)")
        }
        final class Ended: @unchecked Sendable { var count = 0 }
        let ended = Ended(), own = UnsafeMutableRawPointer.allocate(byteCount: 4, alignment: 4); own.storeBytes(of: 0xff00_00ff, as: UInt32.self)
        do {
            let provider = CGDataProvider(dataInfo: Unmanaged.passUnretained(ended).toOpaque(), data: own, size: 4, releaseData: { info, data, _ in Unmanaged<Ended>.fromOpaque(info!).takeUnretainedValue().count += 1; data.deallocate() })!
            same(ended.count, 0, "kept until the provider goes")
            let image = CGImage(width: 1, height: 1, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
            same([UInt8](image.dataProvider!.data! as Data), [255, 0, 0, 255], "the app's own pixel")
        }
        same(ended.count, 1, "released once")
        let stencil = CGImage(maskWidth: 2, height: 1, bitsPerComponent: 1, bitsPerPixel: 1, bytesPerRow: 1, provider: CGDataProvider(data: Data([0b0100_0000]) as CFData)!, decode: nil, shouldInterpolate: false)!
        let stamp = context(2, 1); stamp.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1)); stamp.draw(stencil, in: CGRect(x: 0, y: 0, width: 2, height: 1))
        same([stamp.pixel(0, 0), stamp.pixel(1, 0)], [[0, 0, 255, 255], [0, 0, 0, 0]], "image mask")
        let cut = context(2, 1); cut.draw(stamp.makeImage()!.masking(stencil)!, in: CGRect(x: 0, y: 0, width: 2, height: 1)); same(cut.pixel(0, 0), [0, 0, 255, 255], "masked image")
        let sheet = context(4, 4), layer = CGLayer(sheet, size: CGSize(width: 2, height: 2), auxiliaryInfo: nil)!
        layer.context!.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1)); layer.context!.fill(CGRect(x: 0, y: 0, width: 1, height: 1)); sheet.draw(layer, at: CGPoint(x: 2, y: 2))
        same([sheet.pixel(2, 1), sheet.pixel(3, 1), sheet.pixel(0, 3)], [[255, 0, 0, 255], [0, 0, 0, 0], [0, 0, 0, 0]], "CGLayer")
        same("\(cut)".contains("(kCGContextTypeBitmap)"), true, "description")
    var kinds: [CGPathElementType] = []; withUnsafeMutablePointer(to: &kinds) { CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil).apply(info: $0) { $0!.assumingMemoryBound(to: [CGPathElementType].self).pointee.append($1.pointee.type) } }
    same(kinds, [.moveToPoint, .addLineToPoint, .addLineToPoint, .addLineToPoint, .closeSubpath], "with a C function")
        // The older functions
        same(CGRectMake(1, 2, 3, 4), CGRect(x: 1, y: 2, width: 3, height: 4), "a rectangle by function"); same(CFGetTypeID(CGColorSpaceCreateDeviceRGB()), CGColorSpace.typeID, "type numbers"); check(CGImage.typeID != CGPath.typeID, "that differ")
        let format = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue); check(format.alpha == .premultipliedFirst && format.byteOrder == .order32Little && format.contains(.byteOrder32Little), "the parts of a format")
        check(CGColorSpace(name: CGColorSpace.itur_2100_PQ)!.isPQBased() && !CGColorSpace(name: CGColorSpace.sRGB)!.isHDR(), "wide brightness")
        var found = CGRect.zero; check(CGPath(rect: CGRect(x: 1, y: 2, width: 3, height: 4), transform: nil).isRect(&found) && found == CGRect(x: 1, y: 2, width: 3, height: 4), "a path that is a rectangle"); check(!CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 3, height: 4), transform: nil).isRect(nil), "one that isn't")
        func board() -> CGContext { CGContext(data: nil, width: 20, height: 4, bitsPerComponent: 8, bytesPerRow: 80, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! }
        func at(_ c: CGContext, _ x: Int) -> [UInt8] { let p = c.data!.assumingMemoryBound(to: UInt8.self) + 80 + x * 4; return (0..<4).map { p[$0] } }
        var gone = 0; do {
            var calls = CGFunctionCallbacks(version: 0, evaluate: { _, x, out in out[0] = x[0]; out[1] = 0; out[2] = 1 - x[0]; out[3] = 1 }, releaseInfo: { $0!.assumingMemoryBound(to: Int.self).pointee += 1 })
            let function = CGFunction(info: &gone, domainDimension: 1, domain: [0, 1], rangeDimension: 4, range: nil, callbacks: &calls)!
            let shading = CGShading(axialSpace: CGColorSpaceCreateDeviceRGB(), start: CGPoint(x: 5, y: 0), end: CGPoint(x: 15, y: 0), function: function, extendStart: true, extendEnd: false)!, c = board()
            c.drawShading(shading); same(at(c, 1), [0, 0, 255, 255], "a shading goes on before its start"); same(at(c, 18), [0, 0, 0, 0], "and ends at its end"); let middle = at(c, 10); check(abs(Int(middle[0]) - 140) < 6 && abs(Int(middle[2]) - 115) < 6, "its middle \(middle)")
            check(CGShading(axialSpace: CGColorSpaceCreateDeviceGray(), start: .zero, end: .zero, function: function, extendStart: true, extendEnd: true) == nil, "a function with the wrong number of colors")
        }
        same(gone, 1, "the function lets go of its data")
        let green = CGContext(data: nil, width: 20, height: 4, bitsPerComponent: 8, bytesPerRow: 80, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        green.setFillColor(red: 0, green: 1, blue: 0, alpha: 1); green.fill(CGRect(x: 0, y: 0, width: 10, height: 4)); green.setFillColor(red: 1, green: 0, blue: 0, alpha: 1); green.fill(CGRect(x: 10, y: 0, width: 10, height: 4))
        let holed = board(); holed.draw(green.makeImage()!.copy(maskingColorComponents: [0, 40, 200, 255, 0, 40])!, in: CGRect(x: 0, y: 0, width: 20, height: 4)); check(at(holed, 3)[3] == 0 && at(holed, 15) == [255, 0, 0, 255], "a color taken out of a picture")
        // Gradients stretch, turn and slant with the transform. Each pixel is compared with its own place in the gradient.
        let ramp = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [CGColor(red: 0, green: 0, blue: 0, alpha: 1), CGColor(red: 1, green: 1, blue: 1, alpha: 1)] as CFArray, locations: [0, 1])!
        for (name, m) in [("uneven", CGAffineTransform(scaleX: 1.5, y: 0.7)), ("turned", CGAffineTransform(rotationAngle: 0.5).scaledBy(x: 1.6, y: 0.6)), ("slanted", CGAffineTransform(scaleX: 1.5, y: 0.8).rotated(by: 0.6)), ("mirrored", CGAffineTransform(scaleX: -1.3, y: 0.8))] {
            let back = m.inverted(), boards = (0..<3).map { _ in context(100, 100, space: CGColorSpace(name: CGColorSpace.sRGB)!) }
            for c in boards { c.translateBy(x: 50, y: 50); c.concatenate(m) }
            boards[0].drawLinearGradient(ramp, start: CGPoint(x: -20, y: -10), end: CGPoint(x: 20, y: 10), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            boards[1].drawRadialGradient(ramp, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 30, options: .drawsAfterEndLocation)
            CGContextDrawConicGradient(boards[2], ramp, .zero, 0.3)
            var most = [0.0, 0, 0]
            for y in stride(from: 1, to: 100, by: 7) { for x in stride(from: 1, to: 100, by: 7) {
                let p = CGPoint(x: Double(x) - 49.5, y: 49.5 - Double(y)).applying(back), far = Double(hypot(p.x, p.y)), angle = (atan2(Double(p.y), Double(p.x)) - 0.3) / (2 * .pi), turn = angle - angle.rounded(.down)
                let along = Double((p.x + 20) * 40 + (p.y + 10) * 20) / 2000
                for (i, t) in [along, far / 30, turn].enumerated() where i < 2 || far > 8 && t > 0.03 && t < 0.97 { most[i] = max(most[i], abs(min(max(t, 0), 1) * 255 - Double(boards[i].pixel(x, y)[0]))) }
            } }
            check(most.allSatisfy { $0 < 1.5 }, "gradients under a transform, \(name): \(most)")
        }
        // Data that the app hands over when asked
        final class Source { let bytes = Data((0..<200_000).map { UInt8(truncatingIfNeeded: $0 * 7) }); var at = 0 }
        let bytes = Source(), pointer = Unmanaged.passRetained(bytes).toOpaque()
        var direct = CGDataProviderDirectCallbacks(version: 0, getBytePointer: nil, releaseBytePointer: nil, getBytesAtPosition: { info, to, offset, count in
            let bytes = Unmanaged<Source>.fromOpaque(info!).takeUnretainedValue().bytes, part = bytes.dropFirst(Int(offset)).prefix(min(count, 70_000))
            part.copyBytes(to: to.assumingMemoryBound(to: UInt8.self), count: part.count); return part.count
        }, releaseInfo: { Unmanaged<Source>.fromOpaque($0!).takeUnretainedValue().at = -1 })
        let whole = CGDataProvider(directInfo: pointer, size: 200_000, callbacks: &direct)
        check(whole?.data.map { $0 as Data } == bytes.bytes && bytes.at == -1, "a provider that is asked for places")
        bytes.at = 0
        var inTurn = CGDataProviderSequentialCallbacks(version: 0, getBytes: { info, to, count in
            let source = Unmanaged<Source>.fromOpaque(info!).takeUnretainedValue(), part = source.bytes.dropFirst(source.at).prefix(count)
            part.copyBytes(to: to.assumingMemoryBound(to: UInt8.self), count: part.count); source.at += part.count; return part.count
        }, skipForward: nil, rewind: nil, releaseInfo: nil)
        check(CGDataProvider(sequentialInfo: pointer, callbacks: &inTurn)?.data.map { $0 as Data } == bytes.bytes, "a provider that is read in turn")
        // Two squares drawn the same way round: a hole by the even-odd rule, and none by the other. Also in a unit square.
        for size in [CGFloat(1), 100] {
            let both = CGMutablePath()
            for inset in [CGFloat(0), 0.3] { both.addRect(CGRect(x: inset * size, y: inset * size, width: (1 - 2 * inset) * size, height: (1 - 2 * inset) * size)) }
            let middle = CGPoint(x: size / 2, y: size / 2), side = CGPoint(x: size * 0.1, y: size / 2)
            let ring = both.normalized(using: .evenOdd), full = both.normalized()
            check(!ring.contains(middle) && ring.contains(side) && full.contains(middle) && full.contains(side), "normalized, \(size)")
        }
        // Memory of the app's own is given back once the context is gone.
        let memory = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 4), freed = UnsafeMutablePointer<Int>.allocate(capacity: 1); freed.pointee = 0
        memory.initializeMemory(as: UInt8.self, repeating: 0, count: 16)
        autoreleasepool {
            let own = CGContext(data: memory, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
                                releaseCallback: { $0?.assumingMemoryBound(to: Int.self).pointee += 1; $1?.deallocate() }, releaseInfo: freed)
            check(own != nil && freed.pointee == 0, "a context with a callback for its memory"); own?.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        check(freed.pointee == 1, "the memory is given back once")
        finish("CoreGraphics, ImageIO")
    }
}
