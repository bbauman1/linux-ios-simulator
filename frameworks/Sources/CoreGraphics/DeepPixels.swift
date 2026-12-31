import Foundation

// Pixels with 16 or 32 bits for each component. The renderer draws with 8 bits, so pictures and contexts of this kind keep
// their own memory. A picture gets a copy with 8 bits to be shown on the screen.

/// How such pixels lie in memory.
struct DeepLayout: Hashable {
    enum Number: Hashable { case word, half, float }
    let number: Number, info: CGBitmapInfo, alpha: CGImageAlphaInfo, isGray: Bool, isSwapped: Bool
    /// Numbers for each pixel, the first of the colors, and where the alpha or its unused place is
    let count: Int, color: Int, last: Int?
    var numberSize: Int { number == .float ? 4 : 2 }
    var size: Int { count * numberSize }
    var isOpaque: Bool { [.none, .noneSkipFirst, .noneSkipLast].contains(alpha) }
    var isMultiplied: Bool { alpha != .first && alpha != .last }

    init?(space: CGColorSpace, info: CGBitmapInfo, bits: Int, bitsPerPixel: Int?) {
        let raw = info.rawValue, order = raw & 0x7000, isFloat = info.contains(.floatComponents)
        guard let alpha = CGImageAlphaInfo(rawValue: raw & 0x1f), alpha != .alphaOnly, space.model == .rgb || space.model == .monochrome else { return nil }
        switch (bits, isFloat) {
        case (16, false): number = .word
        case (16, true): number = .half
        case (32, true): number = .float
        default: return nil
        }
        guard order == 0 || (bits == 16 ? order == 0x1000 || order == 0x3000 : order == 0x2000 || order == 0x4000) else { return nil }
        let first = [.first, .premultipliedFirst, .noneSkipFirst].contains(alpha), colors = space.model == .monochrome ? 1 : 3
        self.info = info; self.alpha = alpha; isGray = colors == 1; isSwapped = order != 0x1000 && order != 0x2000
        count = colors + (alpha == .none ? 0 : 1); color = first ? 1 : 0; last = alpha == .none ? nil : first ? 0 : colors
        if let bitsPerPixel, bitsPerPixel != count * bits { return nil }
    }

    /// One row as red, green, blue and alpha, multiplied by the alpha. Gray is in all three.
    func read(_ row: UnsafeRawPointer, _ width: Int, _ out: UnsafeMutablePointer<SIMD4<Float>>) {
        let green = isGray ? color : color + 1, blue = isGray ? color : color + 2, alphaAt = isOpaque ? nil : last, multiply = !isMultiplied
        @inline(__always) func go(_ number: (Int) -> Float) {
            for x in 0..<width {
                let at = x &* count
                var p = SIMD4(number(at &+ color), number(at &+ green), number(at &+ blue), 1)
                if let alphaAt { let a = number(at &+ alphaAt); if multiply { p *= a }; p.w = a }
                out[x] = p
            }
        }
        switch number {
        case .word: go { let v = row.loadUnaligned(fromByteOffset: $0 &* 2, as: UInt16.self); return Float(isSwapped ? v.byteSwapped : v) / 65535 }
        case .half: Half.table.withUnsafeBufferPointer { t in go { let v = row.loadUnaligned(fromByteOffset: $0 &* 2, as: UInt16.self); return t[Int(isSwapped ? v.byteSwapped : v)] } }
        case .float: go { let v = row.loadUnaligned(fromByteOffset: $0 &* 4, as: UInt32.self); return Float(bitPattern: isSwapped ? v.byteSwapped : v) }
        }
    }
    func write(_ row: UnsafeMutableRawPointer, _ width: Int, _ from: UnsafePointer<SIMD4<Float>>) {
        let colors = isGray ? 1 : 3
        @inline(__always) func go(_ put: (Int, Float) -> Void) {
            for x in 0..<width {
                let at = x &* count; var p = from[x]
                if !isMultiplied, p.w > 0 { let a = p.w; p /= a; p.w = a }
                for i in 0..<colors { put(at &+ color &+ i, p[i]) }
                if let last { put(at &+ last, isOpaque ? 1 : p.w) }
            }
        }
        switch number {
        case .word: go { let v = UInt16(max(0, min($1, 1)) * 65535 + 0.5); row.storeBytes(of: isSwapped ? v.byteSwapped : v, toByteOffset: $0 &* 2, as: UInt16.self) }
        case .half: go { let v = Half.bits($1); row.storeBytes(of: isSwapped ? v.byteSwapped : v, toByteOffset: $0 &* 2, as: UInt16.self) }
        case .float: go { let v = $1.bitPattern; row.storeBytes(of: isSwapped ? v.byteSwapped : v, toByteOffset: $0 &* 4, as: UInt32.self) }
        }
    }
}

/// Floating point numbers with 16 bits
enum Half {
    static let table: [Float] = (0..<65536).map { bits in
        let sign: Float = bits & 0x8000 == 0 ? 1 : -1, power = bits >> 10 & 31, part = Float(bits & 1023)
        if power == 31 { return part == 0 ? sign * .infinity : .nan }
        return sign * (power == 0 ? part * 0x1p-24 : (1024 + part) * Float(sign: .plus, exponent: power - 25, significand: 1))
    }
    /// Rounds to the nearest, and to the even one of two that are as near.
    @inline(__always) static func bits(_ x: Float) -> UInt16 {
        let all = x.bitPattern, sign = UInt16(truncatingIfNeeded: all >> 16) & 0x8000, size = all & 0x7fff_ffff
        if size >= 0x4780_0000 { return sign | (size > 0x7f80_0000 ? 0x7e00 : 0x7c00) }
        // Adding this number makes the processor round where a small half ends.
        if size < 0x3880_0000 { return sign | UInt16(truncatingIfNeeded: (Float(bitPattern: size) + 0.5).bitPattern &- (0.5 as Float).bitPattern) }
        let odd = size >> 13 & 1
        return sign | UInt16(truncatingIfNeeded: (size &- 0x3800_0000 &+ 0xfff &+ odd) >> 13)
    }
}

/// Colors of one space in another, multiplied by their alpha.
struct DeepColors {
    private let mapping: _SimColorMapping?
    /// Spaces that aren't gray or RGB keep their numbers.
    init(_ from: CGColorSpace?, _ to: CGColorSpace?) {
        let mapping = from.flatMap { from in to.flatMap { _SimColorMapping(from, $0) } }
        self.mapping = mapping?.isIdentity == true ? nil : mapping
    }
    var isIdentity: Bool { mapping == nil }
    @inline(__always) func callAsFunction(_ p: SIMD4<Float>) -> SIMD4<Float> {
        guard let mapping, p.w > 0 else { return p }
        let a = p.w, q = mapping.map(SIMD4(a, p.x / a, p.y / a, p.z / a))
        return SIMD4(q.y * a, q.z * a, q.w * a, a)
    }
}

/// The memory of a picture.
struct DeepPixels {
    let layout: DeepLayout, width: Int, height: Int, bytesPerRow: Int, data: Data
    func row(_ y: Int, _ out: UnsafeMutablePointer<SIMD4<Float>>) { data.withUnsafeBytes { layout.read($0.baseAddress! + y * bytesPerRow, width, out) } }
    /// All pixels in another color space
    func floats(_ from: CGColorSpace?, _ to: CGColorSpace?) -> [SIMD4<Float>] {
        let colors = DeepColors(from, to)
        return [SIMD4<Float>](unsafeUninitializedCapacity: width * height) { out, count in
            for y in 0..<height {
                let line = out.baseAddress! + y * width
                row(y, line)
                if !colors.isIdentity { for x in 0..<width { line[x] = colors(line[x]) } }
            }
            count = width * height
        }
    }
    /// What the screen shows: 8 bits in sRGB, where everything brighter than white is white
    func shown(_ space: CGColorSpace?) -> [UInt8] { Self.bytes(floats(space, CGColorSpace(name: CGColorSpace.sRGB)!)) }
    static func bytes(_ from: [SIMD4<Float>]) -> [UInt8] {
        [UInt8](unsafeUninitializedCapacity: from.count * 4) { out, count in
            for i in from.indices {
                // A color that is no number is black.
                let p = from[i], a = max(0, min(p.w, 1)), limited = SIMD4(max(0, min(p.x, a)), max(0, min(p.y, a)), max(0, min(p.z, a)), a) * 255 + 0.5
                for c in 0..<4 { out[i &* 4 &+ c] = UInt8(limited[c]) }
            }
            count = from.count * 4
        }
    }
    func part(_ left: Int, _ top: Int, _ width: Int, _ height: Int) -> DeepPixels {
        let row = width * layout.size; var out = Data(count: row * height)
        out.withUnsafeMutableBytes { out in data.withUnsafeBytes { from in
            for y in 0..<height { (out.baseAddress! + y * row).copyMemory(from: from.baseAddress! + (top + y) * bytesPerRow + left * layout.size, byteCount: row) }
        } }
        return DeepPixels(layout: layout, width: width, height: height, bytesPerRow: row, data: out)
    }
}

/// Four bytes as numbers from 0 to 1
@inline(__always) private func color(_ b: [UInt8], _ at: Int) -> SIMD4<Float> { SIMD4<Float>(SIMD4<UInt8>(b[at], b[at &+ 1], b[at &+ 2], b[at &+ 3])) / 255 }

/// The memory of a context. It doesn't free it.
struct DeepCanvas {
    let layout: DeepLayout, pixels: UnsafeMutableRawPointer, width: Int, height: Int, bytesPerRow: Int, space: CGColorSpace

    /// Lays drawing of the renderer, 8 bits in sRGB, over the pixels.
    func lay(over drawn: [UInt8]) {
        let colors = DeepColors(CGColorSpace(name: CGColorSpace.sRGB)!, space)
        var line = [SIMD4<Float>](repeating: SIMD4(), count: width)
        for y in 0..<height {
            let start = y * width * 4
            guard (0..<width).contains(where: { drawn[start &+ $0 &* 4 &+ 3] != 0 }) else { continue }
            layout.read(pixels + y * bytesPerRow, width, &line)
            for x in 0..<width where drawn[start &+ x &* 4 &+ 3] != 0 {
                let p = colors(color(drawn, start &+ x &* 4))
                line[x] = p + line[x] * (1 - p.w)
            }
            layout.write(pixels + y * bytesPerRow, width, line)
        }
    }
    /// For what the renderer mixed with the pixels itself: takes over those that it changed.
    func take(_ drawn: [UInt8], was: [UInt8]) {
        let colors = DeepColors(CGColorSpace(name: CGColorSpace.sRGB)!, space)
        var line = [SIMD4<Float>](repeating: SIMD4(), count: width)
        for y in 0..<height {
            layout.read(pixels + y * bytesPerRow, width, &line); var changed = false
            for x in 0..<width {
                let at = (y * width + x) * 4
                guard drawn[at] != was[at] || drawn[at + 1] != was[at + 1] || drawn[at + 2] != was[at + 2] || drawn[at + 3] != was[at + 3] else { continue }
                changed = true; line[x] = colors(color(drawn, at))
            }
            if changed { layout.write(pixels + y * bytesPerRow, width, line) }
        }
    }
    func shown() -> [UInt8] {
        DeepPixels(layout: layout, width: width, height: height, bytesPerRow: bytesPerRow, data: Data(bytesNoCopy: pixels, count: bytesPerRow * height, deallocator: .none)).shown(space)
    }

    /// Draws a picture with all of its bits. `place` maps the picture, one wide and one high with its top at 0, to pixels from
    /// the top left. `cover` says how much of each pixel the clip lets through.
    func draw(_ image: CGImage, _ place: CGAffineTransform, alpha: Float, copies: Bool, smooth: Bool, cover: [UInt8]?) {
        let box = CGRect(x: 0, y: 0, width: 1, height: 1).applying(place)
        let left = max(Int(box.minX.rounded(.down)), 0), right = min(Int(box.maxX.rounded(.up)), width), top = max(Int(box.minY.rounded(.down)), 0), bottom = min(Int(box.maxY.rounded(.up)), height)
        guard left < right, top < bottom, abs(place.a * place.d - place.b * place.c) > 1e-9 else { return }
        let w = image.width, h = image.height, straight = place.b == 0 && place.c == 0
        let isExact = straight && place.a == CGFloat(w) && place.d == CGFloat(h) && place.tx == place.tx.rounded() && place.ty == place.ty.rounded()
        let colors = DeepColors(image.colorSpace, space)
        if isExact, let deep = image.deep, deep.layout == layout, colors.isIdentity, alpha == 1, cover == nil, copies || layout.isOpaque {
            let from = (left - Int(place.tx)) * layout.size
            deep.data.withUnsafeBytes { data in
                for y in top..<bottom { (pixels + y * bytesPerRow + left * layout.size).copyMemory(from: data.baseAddress! + (y - Int(place.ty)) * deep.bytesPerRow + from, byteCount: (right - left) * layout.size) }
            }
            // The unused fourth number may hold anything in the picture.
            return
        }
        let source = image.floats(in: space), back = place.inverted()
        // Pictures that get smaller are read at several places for each pixel.
        let across = Double(hypot(back.a * CGFloat(w), back.b * CGFloat(h))), down = Double(hypot(back.c * CGFloat(w), back.d * CGFloat(h)))
        let nx = isExact ? 1 : min(max(Int(across.rounded(.up)), 1), 64), ny = isExact ? 1 : min(max(Int(down.rounded(.up)), 1), 64)
        source.withUnsafeBufferPointer { source in
            @inline(__always) func pixel(_ x: Int, _ y: Int) -> SIMD4<Float> { source[min(max(y, 0), h - 1) &* w &+ min(max(x, 0), w - 1)] }
            var line = [SIMD4<Float>](repeating: SIMD4(), count: width)
            for y in top..<bottom {
                layout.read(pixels + y * bytesPerRow, width, &line)
                for x in left..<right {
                    var p = SIMD4<Float>()
                    if isExact { p = pixel(x - Int(place.tx), y - Int(place.ty)) } else {
                        var hits = 0
                        for j in 0..<ny { for i in 0..<nx {
                            let at = CGPoint(x: CGFloat(x) + (CGFloat(i) + 0.5) / CGFloat(nx), y: CGFloat(y) + (CGFloat(j) + 0.5) / CGFloat(ny)).applying(back)
                            // Upright pictures cover part of the pixels at their edges, which is counted below.
                            guard straight || at.x >= 0 && at.x < 1 && at.y >= 0 && at.y < 1 else { continue }
                            hits += 1; let u = Double(at.x) * Double(w), v = Double(at.y) * Double(h)
                            if smooth {
                                let fu = (u - 0.5).rounded(.down), fv = (v - 0.5).rounded(.down), a = Float(u - 0.5 - fu), b = Float(v - 0.5 - fv), x0 = Int(fu), y0 = Int(fv)
                                let upper = pixel(x0, y0) * (1 - a) + pixel(x0 + 1, y0) * a, lower = pixel(x0, y0 + 1) * (1 - a) + pixel(x0 + 1, y0 + 1) * a
                                p += upper * (1 - b) + lower * b
                            } else { p += pixel(Int(u.rounded(.down)), Int(v.rounded(.down))) }
                        } }
                        if hits == 0 { continue }
                        p /= Float(nx * ny)
                    }
                    p *= alpha
                    var part: Float = 1
                    if straight, !isExact { part = Float((min(box.maxX, CGFloat(x + 1)) - max(box.minX, CGFloat(x))) * (min(box.maxY, CGFloat(y + 1)) - max(box.minY, CGFloat(y)))) }
                    if let cover { part *= Float(cover[(y * width + x) * 4 + 3]) / 255 }
                    line[x] = copies ? line[x] + (p - line[x]) * part : p * part + line[x] * (1 - p.w * part)
                }
                layout.write(pixels + y * bytesPerRow, width, line)
            }
        }
    }
}
extension CGImage {
    /// All pixels in a color space, multiplied by their alpha
    fileprivate func floats(in space: CGColorSpace) -> [SIMD4<Float>] {
        if let deep { return deep.floats(colorSpace, space) }
        let bytes = readRGBA(ref), colors = DeepColors(colorSpace, space)
        return (0..<width * height).map { colors(color(bytes, $0 * 4)) }
    }
}
