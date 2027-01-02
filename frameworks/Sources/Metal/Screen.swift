import Dispatch
import Foundation
@_implementationOnly import CMetal

/// For _Metal_UIKit: hands over a texture's pixels the way the screen takes them, red first in 8 bits with alpha multiplied in.
/// `linear` says that half floats hold light, not sRGB. The memory is only there during `use`.
public func _simPixels<T>(_ texture: any MTLTexture, opaque: Bool, linear: Bool, _ use: (UnsafeRawPointer, _ bytesPerRow: Int) -> T?) -> T? {
  guard let t = texture as? Texture else { return nil }
  let w = t.width, h = t.height, from = cm_bytes(t.shared, 0)!, stride = cm_stride(t.shared, 0), format = UInt32(t.pixelFormat.rawValue)
  if !opaque, t.pixelFormat == .rgba8Unorm || t.pixelFormat == .rgba8Unorm_srgb { return use(from, stride) }
  return scratch.lock.withLock {
    let size = w * h * 4
    if scratch.size < size { scratch.bytes?.deallocate(); scratch.bytes = .allocate(byteCount: size, alignment: 64); scratch.size = size }
    nonisolated(unsafe) let to = scratch.bytes!.assumingMemoryBound(to: UInt8.self), from = from
    let bands = max(1, min(h, size >> 18)), ok = cm_shows(format) != 0
    guard ok else { NSLog("tapsim: pictures in the pixel format %lu can't go on screen", t.pixelFormat.rawValue); return nil }
    DispatchQueue.concurrentPerform(iterations: bands) { b in
      for y in h * b / bands..<h * (b + 1) / bands { cm_show(format, from + y * stride, to + y * w * 4, w, opaque ? 1 : 0, linear ? 1 : 0) }
    }
    return use(to, w * 4)
  }
}
private final class Scratch: @unchecked Sendable { let lock = NSLock(); var bytes: UnsafeMutableRawPointer?, size = 0 }
private let scratch = Scratch()
/// Part of a row of a texture's first slice, as four floats for each pixel
public func _simRow(_ t: any MTLTexture, level: Int, x: Int, y: Int, _ rgba: UnsafeMutablePointer<SIMD4<Float>>, _ count: Int, write: Bool) {
  guard let t = t as? Texture, level < t.mipmapLevelCount, x >= 0, y >= 0, count > 0, x + count <= max(1, t.width >> level), y < max(1, t.height >> level) else { return }
  rgba.withMemoryRebound(to: Float.self, capacity: count * 4) { tm_row(t.shared, UInt32(level), UInt32(x), UInt32(y), $0, UInt32(count), write ? 1 : 0) }
}
/// The memory of a texture's first level: its rows, and the pictures of its slices or samples one after the other
public func _simMemory(_ t: any MTLTexture) -> (bytes: UnsafeMutableRawPointer, stride: Int, slice: Int)? {
  guard let t = t as? Texture, let bytes = cm_bytes(t.shared, 0) else { return nil }
  return (UnsafeMutableRawPointer(bytes), cm_stride(t.shared, 0), Int(t.shared.pointee.slice))
}
/// A command buffer of another framework that passes everything on to one of Metal's
public protocol _SimWrapper: MTLCommandBuffer { var _simInside: any MTLCommandBuffer { get } }
/// Runs work of another framework in its place among a command buffer's own.
/// For Performance Shaders: y[j] += the sum of a[k * aStep] * x[k * step + j] over the rows k
public func _simAddRows(_ y: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ step: Int, _ a: UnsafePointer<Float>, _ aStep: Int, _ rows: Int, _ n: Int) { cm_rows(y, x, step, a, aStep, rows, n) }
/// Adds, subtracts, multiplies or divides pairs of numbers; `one` says that the first (1) or second (2) side is a single number
public func _simPairs(_ o: UnsafeMutablePointer<Float>, _ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ what: Int, _ one: Int, _ n: Int) { cm_pairs(o, a, b, Int32(what), Int32(one), n) }
public func _simDot(_ a: UnsafePointer<Float>, _ b: UnsafePointer<Float>, _ n: Int) -> Float { cm_dot(a, b, n) }
@preconcurrency public func _simRun(_ buffer: any MTLCommandBuffer, _ work: @escaping @Sendable () -> Void) { if let b = buffer as? any _SimWrapper { _simRun(b._simInside, work) } else if let b = buffer as? CommandBuffer { b.add(work) } else { work() } }
