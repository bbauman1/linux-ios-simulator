import CoreGraphics
import Foundation
import MetalKit
import UIKit

// Texture sets of an asset catalog, in the form that simbuild gives them

@main struct Main {
  static func main() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("textures-\(getpid()).bundle"), files = root.appendingPathComponent("Assets.simassets/files")
    try FileManager.default.createDirectory(at: files, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: root) }
    /// The upper half in one color, the lower in another
    func picture(_ name: String, _ side: Int, _ up: [CGFloat], _ down: [CGFloat]) throws {
      let c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      for (color, y) in [(down, 0), (up, side / 2)] { c.setFillColor(red: color[0], green: color[1], blue: color[2], alpha: 1); c.fill(CGRect(x: 0, y: y, width: side, height: max(1, side / 2))) }
      try UIImage(cgImage: c.makeImage()!).pngData()!.write(to: files.appendingPathComponent(name))
    }
    try picture("a.png", 8, [1, 0, 0], [0, 0, 1]); try picture("b.png", 4, [0, 1, 0], [0, 1, 0]); try picture("c.png", 2, [1, 1, 1], [1, 1, 1])
    func one(_ files: String, _ more: String = "") -> String { "{\"levels\": [\(files)], \"traits\": {}\(more)}" }
    let a = #"{"file": "files/a.png", "level": 0}"#, b = #"{"file": "files/b.png", "level": 1}"#, small = #"{"file": "files/c.png", "level": 0}"#
    let cube = ["z-", "x-", "y+", "y-", "z+", "x+"].map { one($0 == "x+" ? #"{"file": "files/b.png", "level": 0}"# : $0 == "z-" ? #"{"file": "files/d.png", "level": 0}"# : #"{"file": "files/e.png", "level": 0}"#, ", \"face\": \"\($0)\"") }.joined(separator: ",")
    try picture("d.png", 4, [1, 0, 0], [1, 0, 0]); try picture("e.png", 4, [0, 0, 0], [0, 0, 0])
    try """
    {"version": 1, "textures": {"plain": [\(one(a))], "fixed": [\(one(a + "," + b, ", \"mipmaps\": \"fixed\", \"interpretation\": \"data\""))], "none": [\(one(a, ", \"mipmaps\": \"none\", \"origin\": \"bottom-left\", \"format\": \"rg-8-unorm\""))],
      "half": [\(one(a, ", \"format\": \"r-16-float\""))], "sizes": [\(one(a, ", \"scale\": 1")), \(one(small, ", \"scale\": 3"))], "cube": [\(cube)], "lost": [\(one(#"{"file": "files/x.png", "level": 0}"#))]}}
    """.write(to: root.appendingPathComponent("Assets.simassets/index.json"), atomically: true, encoding: .utf8)

    let bundle = Bundle(url: root)!, loader = MTKTextureLoader(device: MTLCreateSystemDefaultDevice()!)
    func load(_ n: String, _ s: CGFloat = 1, _ o: [MTKTextureLoader.Option: Any] = [:]) throws -> any MTLTexture { try loader.newTexture(name: n, scaleFactor: s, bundle: bundle, options: o) }
    func pixel(_ t: any MTLTexture, _ y: Int, level: Int = 0, slice: Int = 0) -> [UInt8] { var p = [UInt8](repeating: 0, count: 4); t.getBytes(&p, bytesPerRow: 64, bytesPerImage: 0, from: MTLRegionMake2D(0, y, 1, 1), mipmapLevel: level, slice: slice); return p }

    let plain = try load("plain", 1, [.SRGB: false, .generateMipmaps: false, .textureUsage: NSNumber(value: MTLTextureUsage([.shaderRead, .shaderWrite]).rawValue)])
    check(plain.pixelFormat == .rgba8Unorm_srgb && plain.mipmapLevelCount == 4 && plain.label == "plain" && plain.usage == [.shaderRead, .shaderWrite], "the catalog decides on sRGB and levels, the options on the rest")
    check(pixel(plain, 0) == [255, 0, 0, 255] && pixel(plain, 7) == [0, 0, 255, 255] && pixel(plain, 0, level: 1) == [255, 0, 0, 255], "its pixels")
    let fixed = try load("fixed"); check(fixed.pixelFormat == .rgba8Unorm && fixed.mipmapLevelCount == 2 && pixel(fixed, 0, level: 1) == [0, 255, 0, 255], "a smaller level of its own")
    let none = try load("none"); check(none.pixelFormat == .rg8Unorm && none.mipmapLevelCount == 1 && Array(pixel(none, 0)[0..<2]) == [0, 0] && Array(pixel(none, 7)[0..<2]) == [255, 0], "from the bottom, two channels")
    let half = try load("half"); check(half.pixelFormat == .r16Float && Array(pixel(half, 0)[0..<2]) == [0, 0x3C], "half floats")
    check(try load("sizes", 3).width == 2 && load("sizes", 1).width == 8, "the scale")
    let sky = try load("cube"); check(sky.textureType == .typeCube && sky.width == 4 && pixel(sky, 0, slice: 0) == [0, 255, 0, 255] && pixel(sky, 0, slice: 5) == [255, 0, 0, 255] && pixel(sky, 0, slice: 2) == [0, 0, 0, 255], "a cube's sides in Metal's order")
    for n in ["lost", "nothing"] { do { _ = try load(n); check(false, n) } catch { check((error as NSError).domain == MTKTextureLoader.Error.domain.rawValue, "\(error)") } }
    finish("Texture assets")
  }
}
