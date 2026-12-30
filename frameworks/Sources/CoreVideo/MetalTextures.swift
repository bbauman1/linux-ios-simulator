import CoreFoundation
import Foundation
import Metal

// Metal textures that share the memory of a pixel buffer, so nothing is copied either way.

public final class CVMetalTextureCache: @unchecked Sendable {
  fileprivate let device: any MTLDevice, usage: MTLTextureUsage
  fileprivate init(_ d: any MTLDevice, _ u: MTLTextureUsage) { device = d; usage = u }
}
/// Holds its pixel buffer for as long as the texture is in use.
final class MetalImage: CVBuffer, @unchecked Sendable {
  let texture: any MTLTexture
  init(_ t: any MTLTexture) { texture = t; super.init(width: t.width, height: t.height, format: 0, planes: [], isPlanar: false, size: 0) {} }
}
public typealias CVMetalTexture = CVImageBuffer

public nonisolated(unsafe) let kCVMetalTextureUsage = "MetalTextureUsage" as CFString
public nonisolated(unsafe) let kCVMetalTextureStorageMode = "MetalTextureStorageMode" as CFString
public nonisolated(unsafe) let kCVMetalTextureCacheMaximumTextureAgeKey = "CVMetalTextureCacheMaximumTextureAge" as CFString

private func usage(_ d: CFDictionary?) -> MTLTextureUsage? {
  ((d?.object(forKey: kCVMetalTextureUsage) as? NSNumber)?.uintValue ?? d?.object(forKey: kCVMetalTextureUsage) as? UInt).map { MTLTextureUsage(rawValue: numericCast($0)) }
}
public func CVMetalTextureCacheGetTypeID() -> CFTypeID { 0x4356_4d43 }
public func CVMetalTextureGetTypeID() -> CFTypeID { 0x4356_4d54 }

@discardableResult public func CVMetalTextureCacheCreate(_ allocator: CFAllocator?, _ cacheAttributes: CFDictionary?, _ metalDevice: any MTLDevice, _ textureAttributes: CFDictionary?, _ cacheOut: UnsafeMutablePointer<CVMetalTextureCache?>) -> CVReturn {
  cacheOut.pointee = CVMetalTextureCache(metalDevice, usage(textureAttributes) ?? .shaderRead); return kCVReturnSuccess
}
@discardableResult public func CVMetalTextureCacheCreateTextureFromImage(_ allocator: CFAllocator?, _ textureCache: CVMetalTextureCache, _ sourceImage: CVImageBuffer, _ textureAttributes: CFDictionary?, _ pixelFormat: MTLPixelFormat, _ width: Int, _ height: Int, _ planeIndex: Int, _ textureOut: UnsafeMutablePointer<CVMetalTexture?>) -> CVReturn {
  textureOut.pointee = nil
  guard sourceImage.planes.indices.contains(planeIndex), width > 0, height > 0 else { return kCVReturnInvalidArgument }
  let plane = sourceImage.planes[planeIndex]
  guard height <= plane.height, let buffer = textureCache.device.makeBuffer(bytesNoCopy: plane.start, length: plane.rowBytes * plane.height, options: .storageModeShared, deallocator: { _, _ in withExtendedLifetime(sourceImage) {} }) else { return kCVReturnInvalidSize }
  let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: pixelFormat, width: width, height: height, mipmapped: false)
  d.usage = usage(textureAttributes) ?? textureCache.usage; d.storageMode = .shared
  // Fails if the pixels of this format don't fit into the buffer's rows.
  guard let texture = buffer.makeTexture(descriptor: d, offset: 0, bytesPerRow: plane.rowBytes) else { return kCVReturnPixelBufferNotMetalCompatible }
  textureOut.pointee = MetalImage(texture); return kCVReturnSuccess
}
public func CVMetalTextureCacheFlush(_ textureCache: CVMetalTextureCache, _ options: CVOptionFlags) {}
public func CVMetalTextureGetTexture(_ image: CVMetalTexture) -> (any MTLTexture)? { (image as? MetalImage)?.texture }
/// Rows of a pixel buffer start at the top.
public func CVMetalTextureIsFlipped(_ image: CVMetalTexture) -> Bool { true }
public func CVMetalTextureGetCleanTexCoords(_ image: CVMetalTexture, _ lowerLeft: UnsafeMutablePointer<Float>, _ lowerRight: UnsafeMutablePointer<Float>, _ upperRight: UnsafeMutablePointer<Float>, _ upperLeft: UnsafeMutablePointer<Float>) {
  for (p, x, y) in [(lowerLeft, 0, 1), (lowerRight, 1, 1), (upperRight, 1, 0), (upperLeft, 0, 0)] as [(UnsafeMutablePointer<Float>, Float, Float)] { p[0] = x; p[1] = y }
}
