import Accelerate
import Foundation

@main struct AccelerateTests {
    static func main() {
        let a: [Float] = [1, -2, 3, -4]
        var c = [Float](repeating: 0, count: 4), x: Float = 0, two: Float = 2
        vDSP_vsq(a, 1, &c, 1, 4); same(c, [1, 4, 9, 16], "vsq")
        vDSP_vsub(a, 1, [10, 10, 10, 10], 1, &c, 1, 4); same(c, [9, 12, 7, 14], "vsub takes the first from the second")
        vDSP_vsmul(a, 1, &two, &c, 1, 4); same(c, [2, -4, 6, -8], "vsmul")
        vDSP_meanv(a, 1, &x, 4); same(x, -0.5, "meanv"); vDSP_maxmgv(a, 1, &x, 4); same(x, 4, "maxmgv"); vDSP_sve(a, 2, &x, 2); same(x, 4, "stride")
        vDSP_vflt16([1, -300], 1, &c, 1, 2); same(Array(c[0..<2]), [1, -300], "vflt16")
        vDSP_desamp([1, 3, 5, 7], 2, [0.5, 0.5], &c, 2, 2); same(Array(c[0..<2]), [2, 6], "desamp")
        same(vDSP.rootMeanSquare([3.0, 4.0, 3.0, 4.0]), 12.5.squareRoot(), "rootMeanSquare"); same(vDSP.add([1.0, 2], [3, 4]), [4, 6], "vDSP.add")

        // Against the definition, for each way to treat the edges.
        var random = SystemRandomNumberGenerator()
        let w = 13, h = 9, bytes = (0..<w * h * 4).map { _ in UInt8.random(in: 0...255, using: &random) }, back: [UInt8] = [10, 20, 30, 40]
        for tent in [false, true] { for edge in [kvImageCopyInPlace, kvImageBackgroundColorFill, kvImageEdgeExtend, kvImageTruncateKernel] {
            var source = bytes, out = [UInt8](repeating: 0, count: bytes.count), good = true
            source.withUnsafeMutableBytes { s in out.withUnsafeMutableBytes { o in
                var from = vImage_Buffer(data: s.baseAddress, height: UInt(h), width: UInt(w), rowBytes: w * 4), to = vImage_Buffer(data: o.baseAddress, height: UInt(h), width: UInt(w), rowBytes: w * 4)
                same((tent ? vImageTentConvolve_ARGB8888 : vImageBoxConvolve_ARGB8888)(&from, &to, nil, 0, 0, 3, 5, back, vImage_Flags(edge)), kvImageNoError, "convolve")
            } }
            for y in 0..<h { for x in 0..<w { for c in 0..<4 {
                var sum = 0, weights = 0, outside = false
                for dy in -1...1 { for dx in -2...2 {
                    let weight = tent ? (2 - abs(dy)) * (3 - abs(dx)) : 1, inside = (0..<h).contains(y + dy) && (0..<w).contains(x + dx)
                    outside = outside || !inside
                    if !inside && edge == kvImageTruncateKernel { continue }
                    let value = !inside && edge == kvImageBackgroundColorFill ? back[c] : bytes[(min(max(y + dy, 0), h - 1) * w + min(max(x + dx, 0), w - 1)) * 4 + c]
                    sum += weight * Int(value); weights += weight
                } }
                let want = outside && edge == kvImageCopyInPlace ? Int(bytes[(y * w + x) * 4 + c]) : (sum + weights / 2) / weights
                good = good && Int(out[(y * w + x) * 4 + c]) == want
            } } }
            check(good, "\(tent ? "tent" : "box") with edge \(edge)")
        } }
        finish("Accelerate")
    }
}
