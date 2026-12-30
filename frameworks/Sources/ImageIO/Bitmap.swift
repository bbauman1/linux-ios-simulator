import CoreGraphics
import Foundation

/// A .bmp file.
func pngOfBitmapFile(_ b: [UInt8]) -> Data? {
    guard b.count > 54 else { return nil }
    let start = (0..<4).reduce(0) { $0 | Int(b[10 + $1]) << (8 * $1) }
    return pngOfBitmap(Array(b[14...]), pixels: start - 14, isIcon: false)
}

/// A Windows bitmap from its header on, uncompressed. In an icon, a second picture with one bit per pixel says what is see-through.
func pngOfBitmap(_ b: [UInt8], pixels given: Int? = nil, isIcon: Bool) -> Data? {
    func number(_ at: Int, _ count: Int = 4) -> Int { at >= 0 && at + count <= b.count ? (0..<count).reduce(0) { $0 | Int(b[at + $1]) << (8 * $1) } : 0 }
    let header = number(0), width = number(4), signed = Int(Int32(truncatingIfNeeded: number(8))), depth = number(14, 2), packing = number(16)
    let height = abs(signed) / (isIcon ? 2 : 1)
    guard header >= 40, (1...20000).contains(width), (1...20000).contains(height), [1, 4, 8, 16, 24, 32].contains(depth), packing == 0 || packing == 3 && depth >= 16 else { return nil }
    let colors = depth <= 8 ? (number(32) == 0 ? 1 << depth : min(number(32), 256)) : 0
    let masksInside = packing == 3 && header == 40 ? 12 : 0
    let palette = header + masksInside, start = given ?? palette + colors * 4
    let row = (width * depth + 31) / 32 * 4, maskRow = (width + 31) / 32 * 4, mask = start + row * height
    guard start >= 0, mask <= b.count else { return nil }
    // Where red, green, blue and alpha are in a pixel
    var masks = depth == 16 ? [0x7c00, 0x3e0, 0x1f, 0] : [0xff0000, 0xff00, 0xff, isIcon ? 0xff00_0000 : 0]
    if packing == 3 { masks = [number(40), number(44), number(48), header >= 56 ? number(52) : masks[3]] }
    func channel(_ value: Int, _ mask: Int) -> UInt8 {
        guard mask != 0 else { return 255 }
        return UInt8(((value & mask) >> mask.trailingZeroBitCount) * 255 / (mask >> mask.trailingZeroBitCount))
    }
    var out = [UInt8](repeating: 255, count: width * height * 4), seen = false
    for y in 0..<height {
        let line = start + (signed < 0 ? y : height - 1 - y) * row
        for x in 0..<width {
            let to = (y * width + x) * 4
            if depth <= 8 {
                let byte = Int(b[line + x * depth / 8]), index = byte >> (8 - depth - x * depth % 8) & (1 << depth - 1), color = palette + index * 4
                guard index < colors, color + 2 < b.count else { continue }
                out[to] = b[color + 2]; out[to + 1] = b[color + 1]; out[to + 2] = b[color]
            } else if depth == 24 {
                let at = line + x * 3
                out[to] = b[at + 2]; out[to + 1] = b[at + 1]; out[to + 2] = b[at]
            } else {
                let value = number(line + x * depth / 8, depth / 8)
                for i in 0..<4 { out[to + i] = channel(value, masks[i]) }
                if out[to + 3] != 0 { seen = true }
            }
        }
    }
    // Older files with 32 bits leave the alpha empty.
    let hasAlpha = depth == 32 && masks[3] != 0 && seen
    if !hasAlpha {
        for y in 0..<height { for x in 0..<width {
            let at = mask + (height - 1 - y) * maskRow + x / 8
            out[(y * width + x) * 4 + 3] = isIcon && at < b.count && b[at] >> (7 - x % 8) & 1 == 1 ? 0 : 255
        } }
    }
    let info = CGBitmapInfo(rawValue: (hasAlpha || isIcon ? CGImageAlphaInfo.last : .noneSkipLast).rawValue)
    guard let provider = CGDataProvider(data: Data(out) as CFData),
          let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info, provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
    return image.encoded(jpegQuality: nil)
}
