import Foundation
@_implementationOnly import SimRender

// Our own compiler uses this file as well, on top of UIKit's images (compiler/overlay/CoreGraphics).
extension CGImage {
    /// For ImageIO: the orientation in a JPEG's Exif block, and where its two bytes are.
    public static func jpegOrientation(_ b: [UInt8]) -> (value: UInt32, range: Range<Int>)? {
        var at = 2
        while at + 4 <= b.count, b[at] == 0xff, b[at + 1] != 0xda {
            let length = Int(b[at + 2]) << 8 | Int(b[at + 3]), end = at + 2 + length
            guard length >= 2, end <= b.count else { return nil }
            if b[at + 1] == 0xe1, length >= 16, b[(at + 4)..<(at + 10)].elementsEqual([0x45, 0x78, 0x69, 0x66, 0, 0]) {
                let tiff = Array(b[(at + 10)..<end]), little = tiff.first == 0x49
                func number(_ at: Int, _ count: Int) -> Int? {
                    guard at >= 0, at + count <= tiff.count else { return nil }
                    let part = tiff[at..<(at + count)]
                    return (little ? Array(part.reversed()) : Array(part)).reduce(0) { $0 << 8 | Int($1) }
                }
                guard let directory = number(4, 4), let count = number(directory, 2) else { return nil }
                for i in 0..<count where number(directory + 2 + i * 12, 2) == 0x112 {
                    let place = directory + 2 + i * 12 + 8, start = at + 10 + place
                    return number(place, 2).flatMap { (1...8).contains($0) ? (UInt32($0), start..<(start + 2)) : nil }
                }
                return nil
            }
            at = end
        }
        return nil
    }
    /// For ImageIO: PNG, or JPEG if there is a quality between 0 and 1.
    public func encoded(jpegQuality: Double?) -> Data? {
        var out: Data?
        let ok = withUnsafeMutablePointer(to: &out) { out in
            sr_image_encode(ref, jpegQuality ?? -1, { user, bytes, count in
                user!.assumingMemoryBound(to: Data?.self).pointee = Data(bytes: bytes!, count: count)
            }, out)
        }
        return ok ? out : nil
    }
}
