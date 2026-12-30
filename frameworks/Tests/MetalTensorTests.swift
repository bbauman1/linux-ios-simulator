import Foundation
import Metal
import MetalPerformanceShaders
import MetalPerformanceShadersGraph

// Tensors, pipelines made from others, what a function says about itself, and commands with a state of their own
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func at(_ v: Int...) -> MTLTensorExtents { MTLTensorExtents(v)! }
  static func about(_ t: MTLTensorDataType, _ d: MTLTensorExtents, _ strides: MTLTensorExtents? = nil) -> MTLTensorDescriptor { let a = MTLTensorDescriptor(); a.dataType = t; a.dimensions = d; a.strides = strides; return a }
  static func fails(_ body: () throws -> Any) -> Bool { do { _ = try body(); return false } catch { return error is MTLTensorError } }
  static func floats(_ t: any MTLTensor) -> [Float] { let n = t.dimensions.extents; var steps = [1]; for d in n.dropLast() { steps.append(steps.last! * d) }; var v = [Float](repeating: -1, count: n.reduce(1, *)); t.getBytes(&v, strides: MTLTensorExtents(steps)!, sliceOrigin: MTLTensorExtents(n.map { _ in 0 })!, sliceDimensions: t.dimensions); return v }

  static func main() throws {
    let t = try device.makeTensor(descriptor: about(.float32, at(4, 3))), v = (0..<12).map(Float.init); t.replace(sliceOrigin: at(0, 0), sliceDimensions: at(4, 3), withBytes: v, strides: at(1, 4)); check(floats(t) == v && t.strides == nil && t.buffer == nil && t.dimensions == at(4, 3), "a tensor of its own")
    var part = [Float](repeating: -1, count: 6); t.getBytes(&part, strides: at(1, 3), sliceOrigin: at(1, 1), sliceDimensions: at(2, 2)); check(part == [5, 6, -1, 9, 10, -1], "a slice of it")
    t.replace(sliceOrigin: at(3, 0), sliceDimensions: at(1, 3), withBytes: [100, 101, 102] as [Float], strides: at(1, 1)); check(floats(t) == [0, 1, 2, 100, 4, 5, 6, 101, 8, 9, 10, 102], "a column")
    // On a buffer, with gaps between the rows
    let b = device.makeBuffer(length: 256)!, on = try b.makeTensor(descriptor: about(.float32, at(2, 3), at(1, 5)), offset: 16); on.replace(sliceOrigin: at(0, 0), sliceDimensions: at(2, 3), withBytes: v, strides: at(1, 2))
    let raw = b.contents().assumingMemoryBound(to: Float.self); check(on.strides == at(1, 5) && on.buffer === b && on.bufferOffset == 16 && raw[4] == 0 && raw[5] == 1 && raw[9] == 2 && raw[15] == 5 && raw[6] == 0, "a tensor on a buffer")
    check(fails { try b.makeTensor(descriptor: about(.float32, at(2, 3), at(1, 5)), offset: 220) } && fails { try device.makeTensor(descriptor: about(.float32, at(2, 3), at(1, 5))) } && fails { try device.makeTensor(descriptor: about(.float32, at(2, 0))) } && fails { try device.makeTensor(descriptor: about(.float32, at())) }, "what can't be a tensor")
    // Small numbers, not starting at a byte
    let small = try device.makeTensor(descriptor: about(.uint4, at(3, 2))); small.replace(sliceOrigin: at(0, 0), sliceDimensions: at(3, 2), withBytes: [0x21, 0x03, 0x54, 0x06] as [UInt8], strides: at(1, 4)); var bits: [UInt8] = [0, 0]; small.getBytes(&bits, strides: at(1, 2), sliceOrigin: at(1, 0), sliceDimensions: at(2, 2)); check(bits == [0x32, 0x65], "4 bits"); check(device.tensorSizeAndAlign(descriptor: about(.uint4, at(3, 2))).size == 4 && device.tensorSizeAndAlign(descriptor: about(.float32, at(2, 3), at(1, 5))).size == 48, "how much memory")
    // Copies
    let to = try device.makeTensor(descriptor: about(.float32, at(4, 3))), c = queue.makeCommandBuffer()!, e = c.makeBlitCommandEncoder()!; e.copy(from: t, sourceOrigin: at(2, 1), sourceDimensions: at(2, 2), to: to, destinationOrigin: at(0, 0), destinationDimensions: at(2, 2)); e.endEncoding(); check(floats(to) == .init(repeating: 0, count: 12), "nothing before the commit"); c.commit(); c.waitUntilCompleted(); check(floats(to) == [6, 101, 0, 0, 10, 102, 0, 0, 0, 0, 0, 0], "a copy")
    let four = device.makeMTL4CommandQueue()!, cb = device.makeCommandBuffer() as (any MTL4CommandBuffer)?, done = DispatchSemaphore(value: 0); cb!.beginCommandBuffer(allocator: device.makeCommandAllocator()!); let ce = cb!.makeComputeCommandEncoder()!; ce.copy(sourceTensor: t, sourceOrigin: at(0, 0), sourceDimensions: at(4, 1), destinationTensor: to, destinationOrigin: at(0, 2), destinationDimensions: at(4, 1)); ce.endEncoding(); cb!.endCommandBuffer()
    let o = MTL4CommitOptions(); o.addFeedbackHandler { _ in done.signal() }; four.commit([cb!], options: o); done.wait(); check(Array(floats(to)[8...]) == [0, 1, 2, 100], "a copy with Metal 4")
    // Scales beside the numbers
    let q = about(.int8, at(4, 2)), plane = MTLTensorAuxiliaryPlaneDescriptor(), map = MTLTensorAuxiliaryPlaneDescriptorMap(); plane.blockFactors = at(4, 1); map.setDescriptor(plane, for: .scales); q.auxiliaryPlanes = map; let scaled = try device.makeTensor(descriptor: q); scaled.replace(sliceOrigin: at(0, 0), sliceDimensions: at(1, 2), plane: .scales, withBytes: [0.5, 2] as [Float], strides: at(1, 1)); part = [0, 0]; scaled.getBytes(&part, strides: at(1, 1), sliceOrigin: at(0, 0), sliceDimensions: at(1, 2), plane: .scales); check(part == [0.5, 2] && scaled.auxiliaryPlanes.first?.blockFactors == at(4, 1), "scales")
    // A graph reads one and writes another
    let g = MPSGraph(), x = g.placeholder(shape: [3, 4], dataType: .float32, name: nil), y = g.addition(x, g.constant(1, dataType: .float32), name: nil), sum = try b.makeTensor(descriptor: about(.float32, at(4, 3), at(1, 6)), offset: 0); g.run(with: queue, feeds: [x: MPSGraphTensorData(t)], targetOperations: nil, resultsDictionary: [y: MPSGraphTensorData(MTLTensor: sum)]); check(floats(sum) == floats(t).map { $0 + 1 }, "tensors in a graph")

    // Functions and pipelines
    let l = try device.makeLibrary(source: """
      #include <metal_stdlib>
      using namespace metal;
      vertex float4 corner(uint i [[vertex_id]]) { return float4(i == 1 ? 3 : -1, i == 2 ? 3 : -1, 0, 1); }
      fragment float4 paint(constant float4 &color [[buffer(3)]]) { return color; }
      """, options: nil), r = l.reflection(functionName: "paint"); check(r?.bindings.map(\.name) == ["color"] && r?.bindings[0].index == 3 && l.reflection(functionName: "none") == nil, "what a function takes")
    let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor()), d = MTL4RenderPipelineDescriptor(); func named(_ n: String) -> MTL4FunctionDescriptor { let f = MTL4LibraryFunctionDescriptor(); f.library = l; f.name = n; return f }
    d.vertexFunctionDescriptor = named("corner"); d.fragmentFunctionDescriptor = named("paint"); d.colorAttachments[0].pixelFormat = .unspecialized; d.colorAttachments[0].writeMask = .unspecialized; d.colorAttachments[0].blendingState = .unspecialized
    let start = try compiler.makeRenderPipelineState(descriptor: d), special = start.makeRenderPipelineDescriptorForSpecialization() as! MTL4RenderPipelineDescriptor; special.colorAttachments[0].pixelFormat = .rgba32Float; special.colorAttachments[0].writeMask = [.red, .blue]; special.colorAttachments[0].blendingState = .disabled
    let ready = try compiler.makeRenderPipelineStateBySpecialization(descriptor: special, pipeline: start), td = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: 4, height: 4, mipmapped: false); td.usage = [.renderTarget, .shaderRead]; let target = device.makeTexture(descriptor: td)!
    func draw(_ body: (any MTLRenderCommandEncoder) -> Void) -> SIMD4<Float> {
      let p = MTLRenderPassDescriptor(); p.colorAttachments[0].texture = target; p.colorAttachments[0].loadAction = .clear; p.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0); let c = queue.makeCommandBuffer()!, e = c.makeRenderCommandEncoder(descriptor: p)!; body(e); e.endEncoding(); c.commit(); c.waitUntilCompleted()
      var v = [SIMD4<Float>](repeating: .zero, count: 16); target.getBytes(&v, bytesPerRow: 64, from: MTLRegionMake2D(0, 0, 4, 4), mipmapLevel: 0); return v[5]
    }
    let color = device.makeBuffer(bytes: [1, 2, 3, 4] as [Float], length: 16)!; check(draw { $0.setRenderPipelineState(ready); $0.setFragmentBuffer(color, offset: 0, index: 3); $0.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3) } == [1, 0, 3, 0], "a pipeline with its colors chosen later")
    // Commands that say themselves which side they show
    let i = MTLIndirectCommandBufferDescriptor(); i.commandTypes = .draw; i.inheritBuffers = false; i.inheritCullMode = false; i.inheritFrontFacingWinding = false; let kept = device.makeIndirectCommandBuffer(descriptor: i, maxCommandCount: 2)!
    for (k, side) in [MTLCullMode.front, .back].enumerated() { let one = kept.indirectRenderCommandAt(k); one.setFragmentBuffer(color, offset: 0, at: 3); one.setCullMode(side); one.setFrontFacing(.counterClockwise); one.drawPrimitives(.triangle, vertexStart: 0, vertexCount: 3, instanceCount: 1, baseInstance: 0) }
    let shown = (0..<2).map { k in draw { $0.setRenderPipelineState(ready); $0.setCullMode(.none); $0.executeCommandsInBuffer(kept, range: k..<k + 1) } }; check(shown == [[0, 0, 0, 0], [1, 0, 3, 0]], "commands with a cull mode of their own")
    let mesh = MTL4MeshRenderPipelineDescriptor(); mesh.payloadMemoryLength = 64; mesh.colorAttachments[0].pixelFormat = .rgba8Unorm; let twin = mesh.copy() as! MTL4MeshRenderPipelineDescriptor; mesh.reset(); check(twin.payloadMemoryLength == 64 && twin.colorAttachments[0].pixelFormat == .rgba8Unorm && mesh.payloadMemoryLength == 0 && mesh.colorAttachments[0].pixelFormat == .invalid, "descriptions are copied and reset")
    finish("tensors")
  }
}
