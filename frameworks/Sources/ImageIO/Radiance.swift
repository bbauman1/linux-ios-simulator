import CoreGraphics
import Foundation

/// A Radiance picture (.hdr): a text header, and then four bytes for each pixel, red, green and blue with a power of two that
/// they share. The format is described in Greg Ward's "Real Pixels" and in Radiance's documentation of its file formats.
struct Radiance: @unchecked Sendable {
    let width: Int, height: Int
    private let data: Data, start: Int, turnsX: Bool, turnsY: Bool

    init?(_ data: Data) {
        guard data.starts(with: Array("#?".utf8)), data.dropFirst(2).starts(with: Array("RADIANCE".utf8)) || data.dropFirst(2).starts(with: Array("RGBE".utf8)) else { return nil }
        // Lines up to an empty one, and then the size, such as "-Y 1024 +X 2048".
        let b = [UInt8](data.prefix(65536)); var at = 0, isLast = false
        while at < b.count {
            guard let end = b[at...].firstIndex(of: 10) else { return nil }
            let line = String(decoding: b[at..<end], as: UTF8.self).trimmingCharacters(in: .whitespaces); at = end + 1
            if isLast {
                let words = line.split(separator: " ")
                guard words.count == 4, words[0].hasSuffix("Y"), words[2].hasSuffix("X"), let h = Int(words[1]), let w = Int(words[3]), (1...32767).contains(w), (1...32767).contains(h) else { return nil }
                self.data = data; start = data.startIndex + at; width = w; height = h; turnsY = words[0] == "+Y"; turnsX = words[2] == "-X"
                return
            }
            if line.isEmpty { isLast = true }
            // XYZ instead of RGB isn't read.
            if line.hasPrefix("FORMAT=") && line != "FORMAT=32-bit_rle_rgbe" { return nil }
        }
        return nil
    }

    var isComplete: Bool { pixels { _, _ in } == height }

    /// Unpacks row by row, with all reds first, then the greens, blues and powers. Returns how many rows the file has.
    private func pixels(_ body: (Int, UnsafeMutablePointer<UInt8>) -> Void) -> Int {
        var row = [UInt8](repeating: 0, count: width * 4); let width = width
        return data.withUnsafeBytes { all in
            let b = UnsafeRawBufferPointer(rebasing: all[(start - data.startIndex)...]); var at = 0
            for y in 0..<height {
                guard at + 4 <= b.count else { return y }
                if width >= 8, width < 32768, b[at] == 2, b[at + 1] == 2, Int(b[at + 2]) << 8 | Int(b[at + 3]) == width {
                    at += 4
                    for part in 0..<4 {
                        var x = part * width; let end = x + width
                        while x < end {
                            guard at + 1 < b.count else { return y }
                            let n = Int(b[at])
                            if n > 128 {
                                guard x + n - 128 <= end else { return y }
                                for i in 0..<(n - 128) { row[x + i] = b[at + 1] }
                                x += n - 128; at += 2
                            } else {
                                guard n > 0, x + n <= end, at + 1 + n <= b.count else { return y }
                                for i in 0..<n { row[x + i] = b[at + 1 + i] }
                                x += n; at += 1 + n
                            }
                        }
                    }
                } else {
                    // The older way: plain pixels, where 1, 1, 1 repeats the last one.
                    var x = 0, shift = 0
                    while x < width {
                        guard at + 4 <= b.count else { return y }
                        if b[at] == 1, b[at + 1] == 1, b[at + 2] == 1, x > 0 {
                            let n = Int(b[at + 3]) << shift
                            guard x + n <= width else { return y }
                            for i in 0..<n { for part in 0..<4 { row[part * width + x + i] = row[part * width + x - 1] } }
                            x += n; shift = min(shift + 8, 24)
                        } else {
                            for part in 0..<4 { row[part * width + x] = b[at + part] }
                            x += 1; shift = 0
                        }
                        at += 4
                    }
                }
                row.withUnsafeMutableBufferPointer { body(y, $0.baseAddress!) }
            }
            return height
        }
    }

    /// Numbers with 16 bits, in linear light. Rows that are missing stay black.
    func image() -> CGImage? {
        let width = width, height = height; var out = Data(count: width * height * 8)
        out.withUnsafeMutableBytes { raw in
            let to = raw.bindMemory(to: UInt16.self).baseAddress!
            _ = pixels { y, row in
                let line = to + (turnsY ? height - 1 - y : y) * width * 4
                for x in 0..<width {
                    let at = (turnsX ? width - 1 - x : x) * 4, power = Int(row[3 * width + x])
                    for part in 0..<3 { line[at + part] = Self.half(Int(row[part * width + x]), power).littleEndian }
                    line[at + 3] = (0x3c00 as UInt16).littleEndian
                }
            }
        }
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)
        guard let provider = CGDataProvider(data: out as NSData), let space = CGColorSpace(name: CGColorSpace.extendedLinearSRGB) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 16, bitsPerPixel: 64, bytesPerRow: width * 8, space: space, bitmapInfo: info, provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    /// `value` times two to the power of `power` - 136, as a floating point number with 16 bits. The 8 bits always fit, unless the number is tiny.
    private static func half(_ value: Int, _ power: Int) -> UInt16 {
        guard value > 0, power > 0 else { return 0 }
        let top = Int.bitWidth - 1 - value.leadingZeroBitCount, exponent = top + power - 136 + 15
        if exponent >= 31 { return 0x7bff }
        if exponent > 0 { return UInt16(exponent << 10 | (value << (10 - top)) & 1023) }
        let shift = power - 136 + 24
        return shift >= 0 ? UInt16(value << shift) : shift > -9 ? UInt16((value + (1 << (-shift - 1))) >> -shift) : 0
    }
}
extension CGImage {
    /// A smaller copy that keeps its kind of numbers
    func reduced(maxPixelSize: Double) -> CGImage? {
        let scale = min(maxPixelSize / Double(max(width, height)), 1), w = max(Int((Double(width) * scale).rounded()), 1), h = max(Int((Double(height) * scale).rounded()), 1)
        guard let space = colorSpace, let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: bitsPerComponent, bytesPerRow: 0, space: space, bitmapInfo: bitmapInfo.rawValue) else { return nil }
        context.draw(self, in: CGRect(x: 0, y: 0, width: w, height: h))
        return context.makeImage()
    }
}
