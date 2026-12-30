import MetalKit
import UIKit

// MTKTextureLoader with files that hold compressed blocks
@main struct Test {
  static func main() throws {
    let device = MTLCreateSystemDefaultDevice()!, loader = MTKTextureLoader(device: device)
    func u32(_ v: [UInt32]) -> [UInt8] { v.flatMap { v in (0..<4).map { UInt8(truncatingIfNeeded: v >> ($0 * 8)) } } }
    // One block of BC1: rows of red, blue and two colors between them
    let block: [UInt8] = [0x00, 0xF8, 0x1F, 0x00, 0x00, 0x55, 0xAA, 0xFF]
    let file: [UInt8] = [0xAB, 0x4B, 0x54, 0x58, 0x20, 0x31, 0x31, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A] + u32([0x0403_0201, 0, 1, 0, 0x83F0, 0x1907, 4, 4, 0, 0, 1, 1, 0, 8]) + block
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("test.ktx"); try Data(file).write(to: url)
    let plain = try loader.newTexture(URL: url, options: nil), srgb = try loader.newTexture(data: Data(file), options: [.SRGB: true])
    precondition(plain.pixelFormat == .bc1_rgba && srgb.pixelFormat == .bc1_rgba_srgb && plain.width == 4, "\(plain.pixelFormat) \(srgb.pixelFormat)")
    var row = [SIMD4<Float>](repeating: .zero, count: 4); _simRow(plain, level: 0, x: 0, y: 1, &row, 4, write: false)
    precondition(row[3] == SIMD4(0, 0, 1, 1), "\(row)")
    do { _ = try loader.newTexture(data: Data(file.dropLast(4)), options: nil); preconditionFailure("a damaged file") } catch { precondition("\(error)".contains("damaged"), "\(error)") }
    if let path = ProcessInfo.processInfo.environment["KTX"] { let t = try loader.newTexture(URL: URL(fileURLWithPath: path), options: nil); _simRow(t, level: 0, x: 40, y: 50, &row, 4, write: false); print(t.width, t.height, t.pixelFormat, row[0] * 255) }
    print("metalloader: all passed")
  }
}
