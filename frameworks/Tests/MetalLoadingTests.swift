import Dispatch
import Foundation
import Metal

// Loading files into buffers and textures, and what the device says about hardware it doesn't have

/// Compiles only if apps can write their scenes down
func scene(_ device: any MTLDevice, _ b: any MTLBuffer) -> MTLPrimitiveAccelerationStructureDescriptor {
  let t = MTLAccelerationStructureTriangleGeometryDescriptor(); t.vertexBuffer = b; t.vertexStride = 12; t.triangleCount = 1; t.opaque = true
  let boxes = MTLAccelerationStructureBoundingBoxGeometryDescriptor(); boxes.boundingBoxBuffer = b; boxes.boundingBoxCount = 1
  let d = MTLPrimitiveAccelerationStructureDescriptor(); d.geometryDescriptors = [t, boxes]; d.usage = [.refit, .preferFastBuild]; return d
}

@main struct Main {
  static func main() async throws {
    let device = MTLCreateSystemDefaultDevice()!, folder = FileManager.default.temporaryDirectory.appendingPathComponent("loading-\(getpid())"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let bytes = (0..<200_000).map { UInt8(truncatingIfNeeded: $0 * 7 + $0 / 251) }, plain = folder.appendingPathComponent("plain.bin"); try Data(bytes).write(to: plain)
    let d = MTLIOCommandQueueDescriptor(); d.type = .serial; d.priority = .high; let queue = try device.makeIOCommandQueue(descriptor: d); queue.label = "files"
    let buffer = device.makeBuffer(length: 1000)!, status = device.makeBuffer(length: 16)!

    // A plain file into a buffer, a texture and memory
    let file = try device.makeIOFileHandle(url: plain), t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: 40, height: 30, mipmapped: false), texture = device.makeTexture(descriptor: t)!, event = device.makeSharedEvent()!
    var here = [UInt8](repeating: 0, count: 100)
    let c = queue.makeCommandBuffer(); check(c.status == .pending, "nothing has happened yet")
    c.load(buffer, offset: 10, size: 500, sourceHandle: file, sourceHandleOffset: 1000); c.addBarrier()
    c.load(texture, slice: 0, level: 0, size: MTLSize(width: 16, height: 8, depth: 1), sourceBytesPerRow: 20, sourceBytesPerImage: 160, destinationOrigin: MTLOrigin(x: 4, y: 5, z: 0), sourceHandle: file, sourceHandleOffset: 77)
    here.withUnsafeMutableBytes { c.loadBytes($0.baseAddress!, size: 100, sourceHandle: file, sourceHandleOffset: 199_900); c.copyStatus(buffer: status, offset: 8); c.signalEvent(event, value: 3); c.commit(); c.waitUntilCompleted() }
    let p = buffer.contents().assumingMemoryBound(to: UInt8.self)
    check(c.status == .complete && c.error == nil && (0..<500).allSatisfy { p[10 + $0] == bytes[1000 + $0] } && p[9] == 0 && p[510] == 0, "a buffer")
    var pixels = [UInt8](repeating: 9, count: 1200); texture.getBytes(&pixels, bytesPerRow: 40, from: MTLRegionMake2D(0, 0, 40, 30), mipmapLevel: 0)
    var right = pixels[0] == 0; for y in 0..<8 { for x in 0..<16 where pixels[(y + 5) * 40 + x + 4] != bytes[77 + y * 20 + x] { right = false } }
    check(right, "part of a texture")
    check(here == Array(bytes[199_900...]) && event.signaledValue == 3 && status.contents().load(fromByteOffset: 8, as: Int.self) == MTLIOStatus.complete.rawValue, "memory, the event and the status")

    // Trouble
    let late = queue.makeCommandBuffer(); late.load(buffer, offset: 0, size: 500, sourceHandle: file, sourceHandleOffset: 199_900); late.signalEvent(event, value: 4); late.commit(); await late.completed()
    check(late.status == .error && (late.error as? MTLIOError)?.code == .internal && event.signaledValue == 4, "past the end, and nobody waits forever")
    let stopped = queue.makeCommandBuffer(); stopped.load(buffer, offset: 0, size: 5, sourceHandle: file, sourceHandleOffset: 0); stopped.tryCancel(); stopped.commit(); stopped.waitUntilCompleted(); check(stopped.status == .cancelled, "cancelled")
    do { _ = try device.makeIOFileHandle(url: folder.appendingPathComponent("none")); check(false, "a file that isn't there") } catch { check((error as? MTLIOError)?.code == .urlInvalid, "\(error)") }

    // Packed files
    for method in [MTLIOCompressionMethod.zlib, .lzma] {
      let url = folder.appendingPathComponent("packed-\(method.rawValue)"), k = MTLIOCreateCompressionContext(url.path, method, 4096)!
      bytes.withUnsafeBytes { MTLIOCompressionContextAppendData(k, $0.baseAddress!, 100_001); MTLIOCompressionContextAppendData(k, $0.baseAddress! + 100_001, 99_999) }
      check(MTLIOFlushAndDestroyCompressionContext(k) == .complete, "\(method) packs"); let f = try device.makeIOFileHandle(url: url, compressionMethod: method), l = queue.makeCommandBuffer()
      l.load(buffer, offset: 0, size: 1000, sourceHandle: f, sourceHandleOffset: 99_500); l.commit(); l.waitUntilCompleted(); check(l.status == .complete && (0..<1000).allSatisfy { p[$0] == bytes[99_500 + $0] }, "\(method) unpacks: \(String(describing: l.error))")
    }

    check(MTLIOCreateCompressionContext(folder.appendingPathComponent("no").path, .lzBitmap, 4096) == nil, "a method that can't be written is refused")

    // What this device doesn't have
    let s = scene(device, buffer), copy = s.copy() as! MTLPrimitiveAccelerationStructureDescriptor
    check(copy.geometryDescriptors?.count == 2 && copy.usage == s.usage && (copy.geometryDescriptors![0].copy() as! MTLAccelerationStructureTriangleGeometryDescriptor).vertexStride == 12, "copies of descriptions")
    check(!device.supportsRaytracing && device.accelerationStructureSizes(descriptor: s).accelerationStructureSize == 0 && device.makeAccelerationStructure(descriptor: s) == nil && MemoryLayout<MTLAccelerationStructureInstanceDescriptor>.size == 64, "no ray tracing")
    let mesh = MTLMeshRenderPipelineDescriptor(); mesh.colorAttachments[0].pixelFormat = .bgra8Unorm; check((mesh.copy() as! MTLMeshRenderPipelineDescriptor).colorAttachments[0].pixelFormat == .bgra8Unorm, "a mesh pipeline's copy")
    do { _ = try device.makeRenderPipelineState(descriptor: mesh, options: []); check(false, "no mesh shaders") } catch { check((error as? MTLLibraryError)?.code == .unsupported, "\(error)") }
    let node = MTLFunctionStitchingFunctionNode(name: "f", arguments: [MTLFunctionStitchingInputNode(argumentIndex: 0)], controlDependencies: []), stitched = MTLStitchedLibraryDescriptor(); stitched.functionGraphs = [MTLFunctionStitchingGraph(functionName: "g", nodes: [node], outputNode: node, attributes: [])]
    do { _ = try device.makeLibrary(stitchedDescriptor: stitched); check(false, "no stitching") } catch { check((error as? MTLLibraryError)?.code == .unsupported, "\(error)") }
    var from = MTLRegionMake2D(10, 0, 100, 64), to = MTLRegion(); device.convertSparsePixelRegions(&from, toTileRegions: &to, withTileSize: MTLSize(width: 32, height: 32, depth: 1), alignmentMode: .outward, numRegions: 1)
    check(to.origin.x == 0 && to.size.width == 4 && to.size.height == 2, "tiles around a region"); device.convertSparsePixelRegions(&from, toTileRegions: &to, withTileSize: MTLSize(width: 32, height: 32, depth: 1), alignmentMode: .inward, numRegions: 1); check(to.origin.x == 1 && to.size.width == 2, "and inside it")
    finish("Metal loading")
  }
}
