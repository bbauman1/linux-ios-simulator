import Foundation
import Metal

private let shaders = """
#include <metal_stdlib>
using namespace metal;
constant bool twice [[function_constant(0)]];
struct Out { float4 position [[position]]; float2 uv; };
struct In { float2 place [[attribute(0)]]; float2 uv [[attribute(1)]]; };
vertex Out corner(In in [[stage_in]], constant float2 &move [[buffer(1)]]) { return { float4(in.place + move, 0, 1), in.uv }; }
fragment float4 look(Out in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]], constant float4 &tint [[buffer(0)]]) { return t.sample(s, in.uv) * tint; }
kernel void add(device float *a [[buffer(0)]], constant float &b [[buffer(1)]], uint i [[thread_position_in_grid]]) { a[i] += twice ? b * 2 : b; }
"""
private final class Box<T>: @unchecked Sendable { var value: T; init(_ v: T) { value = v } }

@main struct Metal4Tests {
  static func main() async throws {
    let device = MTLCreateSystemDefaultDevice()!, queue = device.makeMTL4CommandQueue()!, allocator = device.makeCommandAllocator()!, buffer = device.makeCommandBuffer()!
    let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor()), about = MTL4LibraryDescriptor(); about.source = shaders; about.name = "test"
    let library = try await compiler.makeLibrary(descriptor: about); check(library.label == "test" && library.functionNames.count == 3, "a library")
    func function(_ name: String) -> MTL4LibraryFunctionDescriptor { let f = MTL4LibraryFunctionDescriptor(); f.library = library; f.name = name; return f }
    func table(_ buffers: Int = 4) throws -> any MTL4ArgumentTable { let d = MTL4ArgumentTableDescriptor(); d.maxBufferBindCount = buffers; d.maxTextureBindCount = 1; d.maxSamplerStateBindCount = 1; return try device.makeArgumentTable(descriptor: d) }
    func floats(_ v: [Float]) -> any MTLBuffer { device.makeBuffer(bytes: v, length: v.count * 4, options: .storageModeShared)! }
    func read(_ b: any MTLBuffer) -> [Float] { (0..<b.length / 4).map { b.contents().load(fromByteOffset: $0 * 4, as: Float.self) } }

    // Computing, with a constant and a table that changes between two dispatches
    let special = MTL4SpecializedFunctionDescriptor(), values = MTLFunctionConstantValues(); var yes = true; values.setConstantValue(&yes, type: .bool, index: 0); special.functionDescriptor = function("add"); special.constantValues = values
    let compute = MTL4ComputePipelineDescriptor(); compute.computeFunctionDescriptor = special; let adds = try await compiler.makeComputePipelineState(descriptor: compute)
    let a = floats([1, 2, 3, 4]), b = floats([10]), c = floats([100]), copy = floats([0, 0, 0, 0]), arguments = try table(), event = device.makeSharedEvent()!
    let timing = MTL4CounterHeapDescriptor(); timing.type = .timestamp; timing.count = 2; let times = try device.makeCounterHeap(descriptor: timing), written = device.makeBuffer(length: 16)!
    allocator.reset(); buffer.beginCommandBuffer(allocator: allocator); buffer.writeTimestamp(counterHeap: times, index: 0)
    let work = buffer.makeComputeCommandEncoder()!; work.setComputePipelineState(adds); work.setArgumentTable(arguments)
    arguments.setAddress(a.gpuAddress, index: 0); arguments.setAddress(b.gpuAddress, index: 1); work.dispatchThreads(threadsPerGrid: MTLSize(width: 4, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 4, height: 1, depth: 1))
    work.barrier(afterEncoderStages: .dispatch, beforeEncoderStages: .dispatch)
    arguments.setAddress(c.gpuAddress, index: 1); work.dispatchThreadgroups(threadgroupsPerGrid: MTLSize(width: 1, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 2, height: 1, depth: 1))
    work.copy(sourceBuffer: a, sourceOffset: 0, destinationBuffer: copy, destinationOffset: 0, size: 16); check(work.stages() == [.dispatch, .blit], "the stages of an encoder"); work.endEncoding()
    buffer.writeTimestamp(counterHeap: times, index: 1); buffer.resolveCounterHeap(times, range: 0..<2, buffer: MTL4BufferRange(bufferAddress: written.gpuAddress, length: 16)); buffer.endCommandBuffer()
    let told = DispatchSemaphore(value: 0), feedback = Box(-1.0), options = MTL4CommitOptions(); options.addFeedbackHandler { feedback.value = $0.gpuEndTime - $0.gpuStartTime; told.signal() }
    queue.commit([buffer], options: options); queue.signalEvent(event, value: 7)
    check(event.wait(untilSignaledValue: 7, timeoutMS: 2000) && read(copy) == [221, 222, 23, 24], "computing with two states of one table, then copying: \(read(copy))")
    check(told.wait(timeout: .now() + 2) == .success && feedback.value >= 0, "feedback after a commit")
    let stamps = written.contents().assumingMemoryBound(to: UInt64.self); check(stamps[0] > 0 && stamps[1] >= stamps[0], "two timestamps")

    // Drawing: a square with a texture, on the left half in one color and on the right in another
    let size = 8, target = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: size, height: size, mipmapped: false); target.usage = [.renderTarget, .shaderRead]; let picture = device.makeTexture(descriptor: target)!
    let small = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 1, height: 2, mipmapped: false), stripes = device.makeTexture(descriptor: small)!
    stripes.replace(region: MTLRegionMake2D(0, 0, 1, 2), mipmapLevel: 0, withBytes: [255, 255, 255, 255, 0, 0, 0, 255] as [UInt8], bytesPerRow: 4)
    let vertices = floats([-1, 1, 0, 0, 0, 1, 1, 0, -1, -1, 0, 1, 0, -1, 1, 1]), indices = device.makeBuffer(bytes: [0, 1, 2, 2, 1, 3] as [UInt16], length: 12)!, layout = MTLVertexDescriptor()
    layout.attributes[0].format = .float2; layout.attributes[1].format = .float2; layout.attributes[1].offset = 8; layout.layouts[0].stride = 16
    let pipe = MTL4RenderPipelineDescriptor(); pipe.vertexFunctionDescriptor = function("corner"); pipe.fragmentFunctionDescriptor = function("look"); pipe.vertexDescriptor = layout; pipe.colorAttachments[0].pixelFormat = .rgba8Unorm
    let state = try await compiler.makeRenderPipelineState(descriptor: pipe), sampler = device.makeSamplerState(descriptor: MTLSamplerDescriptor())!
    let pass = MTL4RenderPassDescriptor(); pass.colorAttachments[0].texture = picture; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
    buffer.beginCommandBuffer(allocator: allocator); let draw = buffer.makeRenderCommandEncoder(descriptor: pass)!, corners = try table(), pixels = try table()
    draw.setRenderPipelineState(state); draw.setArgumentTable(corners, stages: .vertex); draw.setArgumentTable(pixels, stages: .fragment)
    corners.setAddress(vertices.gpuAddress, index: 0); pixels.setTexture(stripes.gpuResourceID, index: 0); pixels.setSamplerState(sampler.gpuResourceID, index: 0)
    let moves = floats([0, 0, 1, 0]), tints = floats([1, 0, 0, 1, 0, 0, 1, 1])
    for i in 0..<2 {
      corners.setAddress(moves.gpuAddress + UInt64(i * 8), index: 1); pixels.setAddress(tints.gpuAddress + UInt64(i * 16), index: 0)
      draw.drawIndexedPrimitives(primitiveType: .triangle, indexCount: 6, indexType: .uint16, indexBuffer: indices.gpuAddress, indexBufferLength: 12)
    }
    draw.endEncoding(); buffer.endCommandBuffer(); queue.waitForEvent(event, value: 8); queue.commit([buffer]); queue.signalEvent(event, value: 9)
    func pixel(_ x: Int, _ y: Int) -> [UInt8] { var p = [UInt8](repeating: 0, count: 4); picture.getBytes(&p, bytesPerRow: 4, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0); return p }
    check(event.signaledValue == 7 && pixel(0, 0) != [255, 0, 0, 255], "a queue waits for an event"); event.signaledValue = 8
    check(event.wait(untilSignaledValue: 9, timeoutMS: 2000) && pixel(1, 1) == [255, 0, 0, 255] && pixel(6, 1) == [0, 0, 255, 255] && pixel(1, 6) == [0, 0, 0, 255], "two draws with one table: \(pixel(1, 1)) \(pixel(6, 1)) \(pixel(1, 6))")

    let pool = MTLResourceViewPoolDescriptor(); pool.resourceViewCount = 2; let views = try device.makeTextureViewPool(descriptor: pool), id = views.setTextureView(texture: stripes, index: 1); check(id._impl == stripes.gpuResourceID._impl && id._impl != 0, "a pool of views")
    let missing = MTL4ComputePipelineDescriptor(); missing.computeFunctionDescriptor = function("nothing"); do { _ = try await compiler.makeComputePipelineState(descriptor: missing); check(false, "a function that isn't there") } catch { check(true, "a function that isn't there") }
    check(device.supportsFamily(.metal4), "the device says that it has Metal 4")
    finish("Metal 4")
  }
}
