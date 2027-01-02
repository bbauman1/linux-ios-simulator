import Dispatch
import Foundation
@_implementationOnly import CMetal

// Compressed textures are unpacked when they are filled. Shaders then see ordinary pixels.

struct Blocks {
  let width, height, bytes: Int, unpacked: MTLPixelFormat
  /// PVRTC: blocks depend on their neighbors, a level has at least two each way, and only whole levels can be filled.
  let whole: Bool
  init?(_ f: MTLPixelFormat) {
    var w: UInt32 = 0, h: UInt32 = 0, n: UInt32 = 0, to: UInt32 = 0
    guard tm_block_format(UInt32(f.rawValue), &w, &h, &n, &to) != 0 else { return nil }
    width = Int(w); height = Int(h); bytes = Int(n); unpacked = MTLPixelFormat(rawValue: UInt(to))!; whole = 160...167 ~= f.rawValue
  }
  func rowBytes(_ width: Int) -> Int { max(whole ? 2 : 1, (width + self.width - 1) / self.width) * bytes }
  func rows(_ height: Int) -> Int { max(whole ? 2 : 1, (height + self.height - 1) / self.height) }
}
extension MTLPixelFormat {
  /// How the pixels lie in memory here
  var stored: MTLPixelFormat { Blocks(self)?.unpacked ?? self }
}
extension Texture {
  /// Pixels or blocks from an app's memory
  func fill(_ from: UnsafeRawPointer, stride: Int, image: Int, _ o: MTLOrigin, _ n: MTLSize, level: Int, slice: Int) {
    guard let blocks else { return move(UnsafeMutableRawPointer(mutating: from), stride: stride, image: image, o, n, level: level, slice: slice, in: true) }
    guard holds(o, n, level: level, slice: slice), n.width > 0, n.height > 0 else { return NSLog("tapsim: Metal copy outside a texture of %ld x %ld", width, height) }
    if blocks.whole {
      let w = max(1, width >> level), h = max(1, height >> level), size = blocks.rowBytes(w) * blocks.rows(h)
      guard o.x == 0, o.y == 0, n.width == w, n.height == h else { return NSLog("tapsim: a PVRTC texture can only be filled a whole level at a time") }
      let format = UInt32(pixelFormat.rawValue), own = cm_stride(shared, UInt32(level)), plane = own * Int(cm_height(shared, UInt32(level))), parts = (h + 15) / 16
      nonisolated(unsafe) let from = from.assumingMemoryBound(to: UInt8.self), to = at(o, level: level, slice: slice)
      DispatchQueue.concurrentPerform(iterations: parts * n.depth) { i in
        let z = i / parts, y = i % parts * 16
        tm_unpack_pvrtc(format, from + z * (image == 0 ? size : image), Int32(w), Int32(h), Int32(y), Int32(min(h, y + 16)), to + z * plane, own)
      }
      return
    }
    guard o.x % blocks.width == 0, o.y % blocks.height == 0 else { return NSLog("tapsim: a part of a compressed texture has to start at a block") }
    let across = blocks.rowBytes(n.width) / blocks.bytes, down = blocks.rows(n.height), own = cm_stride(shared, UInt32(level))
    let stride = stride == 0 ? across * blocks.bytes : stride, image = image == 0 ? stride * down : image, format = UInt32(pixelFormat.rawValue), row = blocks.width * pixel
    nonisolated(unsafe) let from = from.assumingMemoryBound(to: UInt8.self), to = at(o, level: level, slice: slice), plane = own * Int(cm_height(shared, UInt32(level)))
    DispatchQueue.concurrentPerform(iterations: down * n.depth) { [pixel] i in
      let y = i % down, z = i / down, tall = min(blocks.height, n.height - y * blocks.height)
      withUnsafeTemporaryAllocation(byteCount: row * blocks.height, alignment: 16) { whole in
        let line = whole.baseAddress!.assumingMemoryBound(to: UInt8.self)
        for x in 0..<across {
          tm_unpack_block(format, from + z * image + y * stride + x * blocks.bytes, line, row)
          // At the right and lower edge only a part of a block is in the texture.
          let wide = min(blocks.width, n.width - x * blocks.width) * pixel
          for k in 0..<tall { memcpy(to + z * plane + (y * blocks.height + k) * own + x * row, line + k * row, wide) }
        }
      }
    }
  }
}

// Files made of textures: KTX, KTX 2 and PVR, for MTKTextureLoader

private struct Reader {
  let data: Data
  func u32(_ at: Int) throws -> Int { guard at >= 0, at + 4 <= data.count else { throw _SimTextureFileError.damaged }; return data.withUnsafeBytes { Int(UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: at, as: UInt32.self))) } }
  func u64(_ at: Int) throws -> Int { let low = try u32(at), high = try u32(at + 4); guard high < 1 << 30 else { throw _SimTextureFileError.damaged }; return low | high << 32 }
}
public enum _SimTextureFileError: Error { case damaged, format }
private let astc: [UInt] = [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14]  // what to add to 4x4's number for each block size
private func astcFormat(_ i: Int, _ srgb: Bool) -> UInt { (srgb ? 186 : 204) + astc[i] }

private func glFormat(_ f: Int) -> UInt? {
  switch f {
  case 0x93B0...0x93BD: astcFormat(f - 0x93B0, false)
  case 0x93D0...0x93DD: astcFormat(f - 0x93D0, true)
  case 0x9270: 170; case 0x9271: 172; case 0x9272: 174; case 0x9273: 176
  case 0x8D64, 0x9274: 180; case 0x9275: 181; case 0x9276: 182; case 0x9277: 183; case 0x9278: 178; case 0x9279: 179
  case 0x8C01: 160; case 0x8C00: 162; case 0x8C03: 164; case 0x8C02: 166; case 0x8A54: 161; case 0x8A55: 163; case 0x8A56: 165; case 0x8A57: 167
  case 0x83F0, 0x83F1: 130; case 0x83F2: 132; case 0x83F3: 134; case 0x8C4C, 0x8C4D: 131; case 0x8C4E: 133; case 0x8C4F: 135
  case 0x8DBB: 140; case 0x8DBC: 141; case 0x8DBD: 142; case 0x8DBE: 143
  case 0x8E8C: 152; case 0x8E8D: 153; case 0x8E8E: 150; case 0x8E8F: 151
  case 0x1908, 0x8058: 70; case 0x8C43: 71; case 0x8229: 10; case 0x822B: 30; case 0x881A: 115; case 0x8814: 125
  default: nil
  }
}
private func vulkanFormat(_ f: Int) -> UInt? {
  switch f {
  case 157...184: astcFormat((f - 157) / 2, (f - 157) % 2 == 1)
  case 131, 133: 130; case 132, 134: 131; case 135...138: UInt(132 + f - 135); case 139...142: UInt(140 + f - 139)
  case 143: 151; case 144: 150; case 145: 152; case 146: 153
  case 147...150: UInt(180 + f - 147); case 151: 178; case 152: 179; case 153: 170; case 154: 172; case 155: 174; case 156: 176
  case 1000054000: 164; case 1000054001: 166; case 1000054004: 165; case 1000054005: 167
  case 9: 10; case 16: 30; case 37: 70; case 43: 71; case 44: 80; case 50: 81; case 97: 115; case 109: 125
  default: nil
  }
}
private func pvrFormat(_ low: Int, _ high: Int, _ srgb: Bool) -> UInt? {
  if high != 0 { return low == 0x6162_6772 && high == 0x0808_0808 ? (srgb ? 71 : 70) : nil }
  let s: UInt = srgb ? 1 : 0
  switch low {
  case 0: return 160 + s; case 1: return 164 + s; case 2: return 162 + s; case 3: return 166 + s
  case 6, 22: return 180 + s
  case 7: return 130 + s; case 9: return 132 + s; case 11: return 134 + s
  case 23: return 178 + s; case 24: return 182 + s; case 25: return 170; case 26: return 174
  case 27...40: return astcFormat(low - 27, srgb)
  default: return nil
  }
}
/// Reads a KTX or PVR file. Nil if the data is something else. `change` can set the usage and the like, `srgb` overrides what the file says.
public func _simTexture(file data: Data, device: any MTLDevice, srgb: Bool?, _ change: (MTLTextureDescriptor) -> Void) throws -> (any MTLTexture)? {
  let data = Data(data), r = Reader(data: data), ktx: [UInt8] = [0xAB, 0x4B, 0x54, 0x58, 0x20]
  var format: UInt?, w = 0, h = 0, layers = 0, faces = 1, levels = 1
  /// Where each part starts: level, slice, place in the file
  var parts: [(Int, Int, Int)] = []
  func size(_ l: Int) throws -> (row: Int, all: Int) {
    guard let format, let f = MTLPixelFormat(rawValue: format) else { throw _SimTextureFileError.format }
    let w = max(1, w >> l), h = max(1, h >> l)
    if let b = Blocks(f) { return (b.rowBytes(w), b.rowBytes(w) * b.rows(h)) }
    return (w * f.bytes, w * f.bytes * h)
  }
  func check() throws { guard w > 0, h > 0, w <= 16384, h <= 16384, layers <= 2048, faces == 1 || faces == 6, levels <= 15 else { throw _SimTextureFileError.damaged }; if format == nil { throw _SimTextureFileError.format } }
  var padded = false
  if data.starts(with: ktx + [0x31, 0x31]) {
    guard try r.u32(12) == 0x0403_0201, try r.u32(44) <= 1 else { throw _SimTextureFileError.format }
    format = glFormat(try r.u32(28)); w = try r.u32(36); h = max(1, try r.u32(40)); layers = try r.u32(48); faces = try r.u32(52); levels = max(1, try r.u32(56)); try check()
    padded = Blocks(MTLPixelFormat(rawValue: format!)!) == nil
    var at = 64 + (try r.u32(60))
    for l in 0..<levels {
      at += 4; var one = try size(l).all; if padded { one = ((try size(l).row + 3) & ~3) * max(1, h >> l) }
      for s in 0..<max(1, layers) * faces { parts.append((l, s, at)); at += (one + 3) & ~3 }
    }
  } else if data.starts(with: ktx + [0x32, 0x30]) {
    guard try r.u32(44) == 0, try r.u32(28) <= 1 else { throw _SimTextureFileError.format }  // packed once more, or 3D
    format = vulkanFormat(try r.u32(12)); w = try r.u32(20); h = max(1, try r.u32(24)); layers = try r.u32(32); faces = try r.u32(36); levels = max(1, try r.u32(40)); try check()
    for l in 0..<levels { let at = try r.u64(80 + 24 * l), one = try size(l).all; for s in 0..<max(1, layers) * faces { parts.append((l, s, at + s * one)) } }
  } else if data.starts(with: [0x50, 0x56, 0x52, 0x03]) {
    guard try r.u32(32) <= 1 else { throw _SimTextureFileError.format }
    format = pvrFormat(try r.u32(8), try r.u32(12), try r.u32(16) == 1); h = try r.u32(24); w = try r.u32(28); let n = try r.u32(36); layers = n > 1 ? n : 0; faces = try r.u32(40); levels = max(1, try r.u32(44)); try check()
    var at = 52 + (try r.u32(48))
    for l in 0..<levels { let one = try size(l).all; for s in 0..<max(1, layers) * faces { parts.append((l, s, at)); at += one } }
  } else if data.count >= 52, data.starts(with: [0x34, 0, 0, 0]), data[44..<48].elementsEqual("PVR!".utf8) {
    // The second version of PVR: each side of a cube with all its levels, and the number of levels without the largest
    let flags = try r.u32(16), type = flags & 0xFF, sides = max(1, try r.u32(48)), cube = flags & 0x1000 != 0
    guard sides == (cube ? 6 : 1) else { throw _SimTextureFileError.format }
    let mask = try r.u32(40), alpha = flags & 0x8000 != 0 || mask != 0
    format = switch type { case 0x0C, 0x18: alpha ? 164 : 160; case 0x0D, 0x19: alpha ? 166 : 162; case 0x12: 70; case 0x1A: 80; default: nil }
    h = try r.u32(4); w = try r.u32(8); levels = try r.u32(12) + 1; faces = sides; try check()
    var at = 52
    for s in 0..<sides { for l in 0..<levels { parts.append((l, s, at)); at += try size(l).all } }
  } else { return nil }

  var f = MTLPixelFormat(rawValue: format!)!
  if let srgb {
    let raw = f.rawValue, other: UInt = switch raw {
    case 186...200: srgb ? raw : raw + 18
    case 204...218: srgb ? raw - 18 : raw
    case 70, 71, 80, 81, 130...135, 152, 153, 160...167, 178...183: srgb ? raw | 1 : raw & ~1
    default: raw
    }
    f = MTLPixelFormat(rawValue: other)!
  }
  let d = MTLTextureDescriptor(); d.pixelFormat = f; d.width = w; d.height = h; d.mipmapLevelCount = levels; d.arrayLength = max(1, layers)
  d.textureType = faces == 6 ? (layers > 0 ? .typeCubeArray : .typeCube) : layers > 0 ? .type2DArray : .type2D
  change(d)
  guard let t = device.makeTexture(descriptor: d) else { throw _SimTextureFileError.format }
  for (l, s, at) in parts {
    let n = try size(l), row = padded ? (n.row + 3) & ~3 : n.row, all = padded ? row * max(1, h >> l) : n.all
    guard at >= 0, at + all <= data.count else { throw _SimTextureFileError.damaged }
    data.withUnsafeBytes { t.replace(region: MTLRegionMake2D(0, 0, max(1, w >> l), max(1, h >> l)), mipmapLevel: l, slice: s, withBytes: $0.baseAddress! + at, bytesPerRow: row, bytesPerImage: all) }
  }
  return t
}
