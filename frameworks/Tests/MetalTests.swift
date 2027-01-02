import Foundation
import CoreImage
import CoreVideo
import Metal

// Each part draws or computes something whose result can be worked out by hand.
let source = """
#include <metal_stdlib>
using namespace metal;
struct VIn { float2 at [[attribute(0)]]; float4 color [[attribute(1)]]; };
struct VOut { float4 at [[position]]; float4 color; float2 uv; uint layer [[flat]]; };
vertex VOut plain(VIn in [[stage_in]], constant float2 &move [[buffer(1)]], uint i [[instance_id]]) {
  VOut o; o.at = float4(in.at + move * float(i), 0.5, 1); o.color = in.color; o.uv = in.at * 0.5 + 0.5; o.layer = i; return o;
}
fragment float4 colored(const VOut in [[stage_in]]) { return in.color; }
fragment half4 halves(VOut in [[stage_in]], constant half4 *colors [[buffer(0)]]) { return colors[1]; }
struct Whole { float4 at [[position]]; float2 uv; };
vertex Whole whole(uint i [[vertex_id]], constant float &z [[buffer(0)]]) { float2 p = float2((i << 1) & 2, i & 2); Whole o; o.at = float4(p * 2 - 1, z, 1); o.uv = float2(p.x, 1 - p.y); return o; }
fragment float4 sampled(struct Whole const in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]]) { return t.sample(s, in.uv); }
fragment float4 leveled(Whole in [[stage_in]], texture2d<float> t [[texture(0)]], sampler s [[sampler(0)]]) { return t.sample(s, in.uv * 4); }
fragment float4 sky(Whole in [[stage_in]], texturecube<float> t [[texture(0)]], constant float3 &d [[buffer(0)]]) { constexpr sampler s(filter::nearest); return t.sample(s, d); }
fragment float4 stacked(Whole in [[stage_in]], texture2d_array<float> t [[texture(0)]], constant uint &n [[buffer(0)]]) { constexpr sampler s(filter::nearest); return t.sample(s, in.uv, n); }
vertex void only_writes(uint i [[vertex_id]], device float *out [[buffer(0)]]) { out[i] = float(i) * 2; }
fragment float4 solid(Whole in [[stage_in]], constant float4 &c [[buffer(0)]]) { return c; }
constant int times [[function_constant(0)]];
constant bool negative [[function_constant(1)]];
constant int factor = negative ? -times : times;
kernel void scale(device float *data [[buffer(0)]], uint i [[thread_position_in_grid]]) { data[i] *= factor; }
struct Material { texture2d<float> picture [[id(0)]]; sampler how [[id(1)]]; float4 tint [[id(2)]]; device float *out [[id(3)]]; };
kernel void material(constant Material &m [[buffer(0)]], uint i [[thread_position_in_grid]]) { float4 c = m.picture.sample(m.how, float2(0.5)) * m.tint; m.out[i] = c[i]; }
struct Direct { device float *data; float add; };
kernel void direct(constant Direct &d [[buffer(0)]], uint i [[thread_position_in_grid]]) { d.data[i] += d.add; }
kernel void fill(texture3d<float, access::write> t [[texture(0)]], uint3 p [[thread_position_in_grid]]) { t.write(float4(float3(p) / 3, 1), p); }
kernel void sums(device const uint *in [[buffer(0)]], device atomic_uint *all [[buffer(1)]], threadgroup atomic_uint *part [[threadgroup(0)]], uint i [[thread_position_in_grid]], uint l [[thread_index_in_threadgroup]]) {
  if (l == 0) atomic_store_explicit(part, 0, memory_order_relaxed);
  threadgroup_barrier(mem_flags::mem_threadgroup);
  atomic_fetch_add_explicit(part, in[i], memory_order_relaxed);
  threadgroup_barrier(mem_flags::mem_threadgroup);
  if (l == 0) atomic_fetch_add_explicit(all, atomic_load_explicit(part, memory_order_relaxed), memory_order_relaxed);
}
"""
struct Corner { var x, y: Float; var color: (UInt8, UInt8, UInt8, UInt8) }

@main struct MetalTests {
  /// A volume with one channel between its pixels, next to the same blend by hand. Places lie also outside, and some begin at odd bytes.
  static func volumes() throws {
    let text = { (kind: String) in """
      #include <metal_stdlib>
      using namespace metal;
      constexpr sampler edge(filter::linear, address::clamp_to_edge), again(filter::linear, address::repeat);
      kernel void look(texture3d<\(kind)> t [[texture(0)]], device float2 *out [[buffer(0)]], uint i [[thread_position_in_grid]]) {
        float k = i; float3 p = float3(fract(k * 0.37), fract(k * 0.61), fract(k * 0.83)) * 1.4 - 0.2;
        out[i] = float2(t.sample(edge, p).r, t.sample(again, p).r);
      }
      """ }
    let (w, h, d) = (7, 5, 3)
    for (format, size, kind) in [(MTLPixelFormat.r8Unorm, 1, "float"), (.r16Unorm, 2, "float"), (.r16Float, 2, "float"), (.r32Float, 4, "float"), (.r16Sint, 2, "short"), (.r16Uint, 2, "ushort")] {
      let about = MTLTextureDescriptor(); (about.textureType, about.pixelFormat, about.width, about.height, about.depth) = (.type3D, format, w, h, d)
      let t = device.makeTexture(descriptor: about)!; var bytes = [UInt8](repeating: 0, count: w * h * d * size), numbers = [Float]()
      for i in 0..<w * h * d {
        let n = (i * 7919 + 13) % 30011
        bytes.withUnsafeMutableBytes { b in
          switch format {
          case .r8Unorm: b[i] = UInt8(n % 256); numbers.append(Float(n % 256) / 255)
          case .r16Unorm: b.storeBytes(of: UInt16(n * 2), toByteOffset: i * 2, as: UInt16.self); numbers.append(Float(n * 2) / 65535)
          case .r16Float: b.storeBytes(of: UInt16((n % 30) << 10 | n % 1024), toByteOffset: i * 2, as: UInt16.self); numbers.append(n % 30 == 0 ? Float(n % 1024) * 0x1p-24 : (1 + Float(n % 1024) / 1024) * Float(sign: .plus, exponent: n % 30 - 15, significand: 1))
          case .r32Float: b.storeBytes(of: Float(n) / 9, toByteOffset: i * 4, as: Float.self); numbers.append(Float(n) / 9)
          case .r16Uint: b.storeBytes(of: UInt16(n * 2), toByteOffset: i * 2, as: UInt16.self); numbers.append(Float(n * 2))
          default: b.storeBytes(of: Int16(n - 15000), toByteOffset: i * 2, as: Int16.self); numbers.append(Float(n - 15000))
          }
        }
      }
      t.replace(region: MTLRegionMake3D(0, 0, 0, w, h, d), mipmapLevel: 0, slice: 0, withBytes: bytes, bytesPerRow: w * size, bytesPerImage: w * h * size)
      let count = 403, out = device.makeBuffer(length: count * 8)!, way = try device.makeComputePipelineState(function: device.makeLibrary(source: text(kind), options: nil).makeFunction(name: "look")!)
      let work = queue.makeCommandBuffer()!, e = work.makeComputeCommandEncoder()!; e.setComputePipelineState(way); e.setTexture(t, index: 0); e.setBuffer(out, offset: 0, index: 0)
      e.dispatchThreads(MTLSize(width: count, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 32, height: 1, depth: 1)); e.endEncoding(); work.commit(); work.waitUntilCompleted()
      let got = UnsafeBufferPointer(start: out.contents().assumingMemoryBound(to: SIMD2<Float>.self), count: count); var worst: Float = 0
      for i in 0..<count {
        func place(_ k: Float, _ n: Int) -> (Int, Float) { let v = Float(i) * k, at = ((v - v.rounded(.down)) * 1.4 - 0.2) * Float(n) - 0.5; return (Int(at.rounded(.down)), at - at.rounded(.down)) }
        let (x, fx) = place(0.37, w), (y, fy) = place(0.61, h), (z, fz) = place(0.83, d)
        for again in [false, true] {
          func inside(_ v: Int, _ n: Int) -> Int { again ? ((v % n) + n) % n : min(max(v, 0), n - 1) }
          var sum: Float = 0
          for (k, share) in [(1 - fx) * (1 - fy) * (1 - fz), fx * (1 - fy) * (1 - fz), (1 - fx) * fy * (1 - fz), fx * fy * (1 - fz), (1 - fx) * (1 - fy) * fz, fx * (1 - fy) * fz, (1 - fx) * fy * fz, fx * fy * fz].enumerated() {
            sum += share * numbers[(inside(z + k / 4, d) * h + inside(y + k / 2 % 2, h)) * w + inside(x + k % 2, w)]
          }
          worst = max(worst, abs((again ? got[i].y : got[i].x) - sum))
        }
      }
      let most = numbers.map(abs).max()!; check(worst <= (kind == "float" ? most * 0.001 : 1 + most * 0.001), "a volume of \(kind), format \(format.rawValue): off by \(worst) of \(most)")
    }
  }

  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func target(_ w: Int, _ h: Int, _ format: MTLPixelFormat = .rgba8Unorm, _ more: (MTLTextureDescriptor) -> Void = { _ in }) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: false)
    d.usage = [.renderTarget, .shaderRead, .shaderWrite]; more(d)
    return device.makeTexture(descriptor: d)!
  }
  static func pixel(_ t: any MTLTexture, _ x: Int, _ y: Int, level: Int = 0, slice: Int = 0) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 4)
    t.getBytes(&p, bytesPerRow: 4, bytesPerImage: 4, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: level, slice: slice)
    return p
  }
  static func pass(_ t: any MTLTexture, clear: MTLClearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)) -> MTLRenderPassDescriptor {
    let d = MTLRenderPassDescriptor()
    d.colorAttachments[0].texture = t; d.colorAttachments[0].loadAction = .clear; d.colorAttachments[0].clearColor = clear; d.colorAttachments[0].storeAction = .store
    return d
  }
  static func run(_ body: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; body(b); b.commit(); b.waitUntilCompleted(); same(b.status, .completed, "status") }
  static func draw(_ d: MTLRenderPassDescriptor, _ body: (any MTLRenderCommandEncoder) -> Void) { run { let e = $0.makeRenderCommandEncoder(descriptor: d)!; body(e); e.endEncoding() } }

  static func main() throws {
    let start = Date(), library = try device.makeLibrary(source: source, options: nil)
    print("shaders compiled in \(Int(Date().timeIntervalSince(start) * 1000)) ms")
    check(library.functionNames.contains("plain") && library.functionNames.count == 15, "names \(library.functionNames.count)")
    func pipeline(_ v: String, _ f: String, _ format: MTLPixelFormat = .rgba8Unorm, _ more: (MTLRenderPipelineDescriptor) -> Void = { _ in }) throws -> any MTLRenderPipelineState {
      let d = MTLRenderPipelineDescriptor(); d.vertexFunction = library.makeFunction(name: v); d.fragmentFunction = library.makeFunction(name: f); d.colorAttachments[0].pixelFormat = format
      more(d)
      return try device.makeRenderPipelineState(descriptor: d)
    }
    // Vertex descriptor with bytes for colors, setVertexBytes, indices, instances
    let layout = MTLVertexDescriptor()
    layout.attributes[0].format = .float2; layout.attributes[1].format = .uchar4Normalized; layout.attributes[1].offset = 8
    layout.layouts[0].stride = MemoryLayout<Corner>.stride
    let red: (UInt8, UInt8, UInt8, UInt8) = (255, 0, 0, 255)
    let corners = [Corner(x: -1, y: -1, color: red), Corner(x: 0, y: -1, color: red), Corner(x: -1, y: 0, color: red), Corner(x: 0, y: 0, color: red)]
    let square = device.makeBuffer(bytes: corners, length: 48)!, indices: [UInt16] = [0, 1, 2, 2, 1, 3]
    let order = device.makeBuffer(bytes: indices, length: 12, options: .storageModeShared)!
    let plain = try pipeline("plain", "colored") { $0.vertexDescriptor = layout }
    let t = target(8, 8)
    draw(pass(t, clear: MTLClearColor(red: 0, green: 0, blue: 1, alpha: 1))) { e in
      e.setRenderPipelineState(plain); e.setVertexBuffer(square, offset: 0, index: 0)
      var move = SIMD2<Float>(1, 1); e.setVertexBytes(&move, length: 8, index: 1); move = .zero  // copied at once
      e.drawIndexedPrimitives(type: .triangle, indexCount: 6, indexType: .uint16, indexBuffer: order, indexBufferOffset: 0, instanceCount: 2)
    }
    same(pixel(t, 1, 6), [255, 0, 0, 255], "the first instance, below left"); same(pixel(t, 6, 1), [255, 0, 0, 255], "the second, above right"); same(pixel(t, 1, 1), [0, 0, 255, 255], "cleared")
    check((try? pipeline("plain", "colored")) == nil, "no vertex descriptor")
    // half in a buffer, blending, write mask
    let halves = try pipeline("plain", "halves") {
      $0.vertexDescriptor = layout; let c = $0.colorAttachments[0]!
      c.isBlendingEnabled = true; c.sourceRGBBlendFactor = .sourceAlpha; c.destinationRGBBlendFactor = .oneMinusSourceAlpha; c.writeMask = [.red, .green]
    }
    var move = SIMD2<Float>()
    draw(pass(t, clear: MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1))) { e in
      let colors: [UInt16] = [0, 0, 0, 0, 0, 0x3800, 0, 0x3800]  // 0, 0.5, 0, 0.5
      e.setRenderPipelineState(halves); e.setVertexBuffer(square, offset: 0, index: 0); e.setVertexBytes(&move, length: 8, index: 1); e.setFragmentBytes(colors, length: 16, index: 0)
      e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }
    same(pixel(t, 1, 6), [128, 191, 255, 255], "half blended, blue masked")

    // Mipmaps: the average of all pixels is on the last level, and a small picture of it is drawn from there
    let mips = target(4, 4) { $0.mipmapLevelCount = 3 }
    let board = (0..<16).flatMap { i -> [UInt8] in (i + i / 4) % 2 == 0 ? [200, 0, 0, 255] : [0, 100, 0, 255] }
    mips.replace(region: MTLRegionMake2D(0, 0, 4, 4), mipmapLevel: 0, withBytes: board, bytesPerRow: 16)
    run { let e = $0.makeBlitCommandEncoder()!; e.generateMipmaps(for: mips); e.endEncoding() }
    same(pixel(mips, 0, 0, level: 2), [100, 50, 0, 255], "the smallest mipmap")
    let how = MTLSamplerDescriptor(); how.minFilter = .linear; how.magFilter = .nearest; how.mipFilter = .nearest; how.sAddressMode = .repeat; how.tAddressMode = .repeat
    let sampler = device.makeSamplerState(descriptor: how)!
    var z: Float = 0
    let tiny = target(4, 4)
    let leveled = try pipeline("whole", "leveled")
    draw(pass(tiny)) { e in e.setRenderPipelineState(leveled); e.setVertexBytes(&z, length: 4, index: 0); e.setFragmentTexture(mips, index: 0); e.setFragmentSamplerState(sampler, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3) }
    same(pixel(tiny, 1, 2), [100, 50, 0, 255], "a picture drawn much smaller")

    // sRGB: 0.5 of light is 188. Reading it gives 0.5 back.
    var gray = SIMD4<Float>(0.5, 0.5, 0.5, 1)
    let light = target(2, 2, .rgba8Unorm_srgb), solidLight = try pipeline("whole", "solid", .rgba8Unorm_srgb), solid = try pipeline("whole", "solid"), sampled = try pipeline("whole", "sampled")
    draw(pass(light)) { e in e.setRenderPipelineState(solidLight); e.setVertexBytes(&z, length: 4, index: 0); e.setFragmentBytes(&gray, length: 16, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3) }
    same(pixel(light, 0, 0), [188, 188, 188, 255], "written as sRGB")
    func show(_ p: any MTLRenderPipelineState, _ picture: any MTLTexture, _ bytes: UnsafeRawPointer? = nil, _ n: Int = 0) -> [UInt8] {
      var z: Float = 0
      draw(pass(tiny)) { e in
        e.setRenderPipelineState(p); e.setVertexBytes(&z, length: 4, index: 0); e.setFragmentTexture(picture, index: 0); e.setFragmentSamplerState(sampler, index: 0)
        if let bytes { e.setFragmentBytes(bytes, length: n, index: 0) }
        e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
      }
      return pixel(tiny, 2, 2)
    }
    same(show(sampled, light), [128, 128, 128, 255], "read from sRGB")
    same(show(sampled, light.makeTextureView(pixelFormat: .rgba8Unorm)!), [188, 188, 188, 255], "a view without sRGB")

    // Cubes and arrays, each part in a color of its own
    let cube = MTLTextureDescriptor.textureCubeDescriptor(pixelFormat: .rgba8Unorm, size: 2, mipmapped: false), faces = device.makeTexture(descriptor: cube)!
    let stack = target(2, 2) { $0.textureType = .type2DArray; $0.arrayLength = 3 }
    for i in 0..<6 {
      let color = [UInt8](repeating: UInt8(i * 40), count: 16)
      faces.replace(region: MTLRegionMake2D(0, 0, 2, 2), mipmapLevel: 0, slice: i, withBytes: color, bytesPerRow: 8, bytesPerImage: 16)
      if i < 3 { stack.replace(region: MTLRegionMake2D(0, 0, 2, 2), mipmapLevel: 0, slice: i, withBytes: color, bytesPerRow: 8, bytesPerImage: 16) }
    }
    let sky = try pipeline("whole", "sky"), stacked = try pipeline("whole", "stacked")
    for (i, d) in [SIMD3<Float>(1, 0, 0), SIMD3(-1, 0, 0), SIMD3(0, 1, 0), SIMD3(0, -1, 0), SIMD3(0, 0, 1), SIMD3(0, 0, -1)].enumerated() { var d = d; same(show(sky, faces, &d, 16)[0], UInt8(i * 40), "face \(i)") }
    for i in 0..<3 { var n = UInt32(i); same(show(stacked, stack, &n, 4)[0], UInt8(i * 40), "slice \(i)") }

    // Depth: what is nearer stays, whatever the order. Four samples: half of an edge pixel is covered.
    let depth = target(4, 4, .depth32Float) { $0.usage = .renderTarget; $0.storageMode = .memoryless }
    let nearer = MTLDepthStencilDescriptor(); nearer.depthCompareFunction = .less; nearer.isDepthWriteEnabled = true
    let state = device.makeDepthStencilState(descriptor: nearer)!, deep = pass(tiny); deep.depthAttachment.texture = depth; deep.depthAttachment.loadAction = .clear; deep.depthAttachment.clearDepth = 1
    draw(deep) { e in
      e.setRenderPipelineState(solid); e.setDepthStencilState(state)
      for (at, color) in [(Float(0.3), SIMD4<Float>(0, 1, 0, 1)), (0.7, SIMD4(1, 0, 0, 1))] { var at = at, color = color; e.setVertexBytes(&at, length: 4, index: 0); e.setFragmentBytes(&color, length: 16, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3) }
    }
    same(pixel(tiny, 1, 1), [0, 255, 0, 255], "the nearer color")
    let samples = target(3, 3) { $0.textureType = .type2DMultisample; $0.sampleCount = 4 }, resolved = target(3, 3), smooth = pass(samples)
    smooth.colorAttachments[0].resolveTexture = resolved; smooth.colorAttachments[0].storeAction = .multisampleResolve
    let many = try pipeline("plain", "colored") { $0.vertexDescriptor = layout; $0.rasterSampleCount = 4 }
    draw(smooth) { e in e.setRenderPipelineState(many); e.setVertexBuffer(square, offset: 0, index: 0); e.setVertexBytes(&move, length: 8, index: 1); e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4) }
    same(pixel(resolved, 0, 2)[0], 255, "inside"); same(pixel(resolved, 1, 2)[0], 128, "an edge through the middle of a pixel"); same(pixel(resolved, 2, 2)[0], 0, "outside")
    // What was cleared stays for the next pass, also in rows that nothing was drawn in.
    smooth.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 1, 1); smooth.colorAttachments[0].storeAction = .storeAndMultisampleResolve
    draw(smooth) { _ in }
    same(pixel(resolved, 1, 1), [0, 0, 255, 255], "a pass that draws nothing")
    smooth.colorAttachments[0].loadAction = .load; smooth.colorAttachments[0].clearColor = MTLClearColorMake(1, 0, 0, 1)
    draw(smooth) { e in e.setRenderPipelineState(many); e.setVertexBuffer(square, offset: 0, index: 0); e.setVertexBytes(&move, length: 8, index: 1); e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4) }
    same(pixel(resolved, 2, 2), [0, 0, 255, 255], "what the pass before left"); same(pixel(resolved, 2, 0), [0, 0, 255, 255], "also above")

    // Compute: function constants, dispatchThreads with a rest, textures in 3D, threadgroup memory
    let values = MTLFunctionConstantValues(); var times: Int32 = 3, yes = true
    values.setConstantValue(&times, type: .int, index: 0); values.setConstantValue(&yes, type: .bool, withName: "negative")
    let scale = try device.makeComputePipelineState(function: library.makeFunction(name: "scale", constantValues: values))
    let numbers = device.makeBuffer(bytes: (0..<10).map(Float.init), length: 40)!
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(scale); e.setBuffer(numbers, offset: 8, index: 0); e.dispatchThreads(MTLSizeMake(7, 1, 1), threadsPerThreadgroup: MTLSizeMake(4, 1, 1)); e.endEncoding() }
    same((0..<10).map { numbers.contents().load(fromByteOffset: $0 * 4, as: Float.self) }, [0, 1, -6, -9, -12, -15, -18, -21, -24, 9], "times -3, only seven")
    let far = try device.makeLibrary(source: """
      #include <metal_stdlib>
      using namespace metal;
      constant int first [[function_constant(3)]];
      constant float2 second [[function_constant(1029)]];
      constant int third [[function_constant(65535)]];
      kernel void far(device float *out [[buffer(0)]]) { out[0] = first; out[1] = second.y; out[2] = is_function_constant_defined(third) ? 1 : 0; }
      """, options: nil)
    let high = MTLFunctionConstantValues(); var pair = SIMD2<Float>(5, 7)
    high.setConstantValue(&times, type: .int, index: 3); high.setConstantValue(&pair, type: .float2, index: 1029)
    let distant = try device.makeComputePipelineState(function: far.makeFunction(name: "far", constantValues: high)), got = device.makeBuffer(length: 12)!
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(distant); e.setBuffer(got, offset: 0, index: 0); e.dispatchThreadgroups(MTLSizeMake(1, 1, 1), threadsPerThreadgroup: MTLSizeMake(1, 1, 1)); e.endEncoding() }
    same((0..<3).map { got.contents().load(fromByteOffset: $0 * 4, as: Float.self) }, [3, 7, 0], "function constants with large indexes")
    func compute(_ name: String) throws -> any MTLComputePipelineState { try device.makeComputePipelineState(function: library.makeFunction(name: name)!) }
    let volume = MTLTextureDescriptor(); volume.textureType = .type3D; volume.pixelFormat = .rgba8Unorm; volume.width = 4; volume.height = 4; volume.depth = 4; volume.usage = [.shaderWrite, .shaderRead]
    let room = device.makeTexture(descriptor: volume)!, fill = try compute("fill")
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(fill); e.setTexture(room, index: 0); e.dispatchThreadgroups(MTLSizeMake(2, 2, 2), threadsPerThreadgroup: MTLSizeMake(2, 2, 2)); e.endEncoding() }
    var voxel = [UInt8](repeating: 0, count: 4); room.getBytes(&voxel, bytesPerRow: 4, bytesPerImage: 4, from: MTLRegionMake3D(3, 1, 2, 1, 1, 1), mipmapLevel: 0, slice: 0)
    same(voxel, [255, 85, 170, 255], "a place in a 3D texture")
    let ones = device.makeBuffer(bytes: (1...64).map(UInt32.init), length: 256)!, all = device.makeBuffer(length: 4)!, sums = try compute("sums")
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(sums); e.setBuffer(ones, offset: 0, index: 0); e.setBuffer(all, offset: 0, index: 1); e.setThreadgroupMemoryLength(16, index: 0); e.dispatchThreadgroups(MTLSizeMake(4, 1, 1), threadsPerThreadgroup: MTLSizeMake(16, 1, 1)); e.endEncoding() }
    same(all.contents().load(as: UInt32.self), 2080, "sums of groups")

    // Argument buffers, through an encoder and written directly
    let material = library.makeFunction(name: "material")!, encoder = material.makeArgumentEncoder(bufferIndex: 0), arguments = device.makeBuffer(length: encoder.encodedLength)!, out = device.makeBuffer(length: 16)!
    encoder.setArgumentBuffer(arguments, offset: 0); encoder.setTexture(light, index: 0); encoder.setSamplerState(sampler, index: 1); encoder.constantData(at: 2).storeBytes(of: SIMD4<Float>(1, 2, 4, 1), as: SIMD4<Float>.self); encoder.setBuffer(out, offset: 0, index: 3)
    let shade = try compute("material")
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(shade); e.setBuffer(arguments, offset: 0, index: 0); e.useResource(out, usage: .write); e.dispatchThreads(MTLSizeMake(4, 1, 1), threadsPerThreadgroup: MTLSizeMake(4, 1, 1)); e.endEncoding() }
    let shaded = out.contents().load(as: SIMD4<Float>.self); check(abs(shaded.x - 0.503) < 0.002 && abs(shaded.z - 2.01) < 0.01 && shaded.w == 1, "through an argument buffer: \(shaded)")
    struct Direct { var data: UInt64, add: Float }
    var directly = Direct(data: out.gpuAddress, add: 10); let direct = try compute("direct")
    run { let e = $0.makeComputeCommandEncoder()!; e.setComputePipelineState(direct); e.setBytes(&directly, length: MemoryLayout<Direct>.stride, index: 0); e.dispatchThreads(MTLSizeMake(4, 1, 1), threadsPerThreadgroup: MTLSizeMake(4, 1, 1)); e.endEncoding() }
    same(out.contents().load(as: SIMD4<Float>.self).w, 11, "through a buffer's address")

    // Reflection
    var about: MTLRenderPipelineReflection?
    let d = MTLRenderPipelineDescriptor(); d.vertexFunction = library.makeFunction(name: "whole"); d.fragmentFunction = library.makeFunction(name: "sampled"); d.colorAttachments[0].pixelFormat = .rgba8Unorm
    _ = try device.makeRenderPipelineState(descriptor: d, options: [.bindingInfo, .bufferTypeInfo], reflection: &about)
    same(about?.vertexBindings.first?.name, "z", "a binding's name"); same(about?.fragmentBindings.map(\.type), [.texture, .sampler], "fragment bindings")

    // Indirect command buffers
    let recipe = MTLIndirectCommandBufferDescriptor(); recipe.commandTypes = .draw; recipe.inheritBuffers = false; recipe.maxVertexBufferBindCount = 2; recipe.inheritPipelineState = true
    let commands = device.makeIndirectCommandBuffer(descriptor: recipe, maxCommandCount: 2, options: [])!, moves = device.makeBuffer(bytes: [Float(0), 0, 1, 1], length: 16)!
    for i in 0..<2 { let c = commands.indirectRenderCommandAt(i); c.setVertexBuffer(square, offset: 0, at: 0); c.setVertexBuffer(moves, offset: 0, at: 1); c.drawPrimitives(.triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: 1, baseInstance: 0) }
    draw(pass(t)) { e in e.setRenderPipelineState(plain); e.executeCommandsInBuffer(commands, range: 0..<2) }
    same(pixel(t, 1, 6), [255, 0, 0, 255], "drawn by an indirect command")

    // Events and handlers: the second buffer waits for a value that the app sets later
    let event = device.makeSharedEvent()!, waits = queue.makeCommandBuffer()!, done = DispatchSemaphore(value: 0), later = numbers
    waits.encodeWaitForEvent(event, value: 5)
    let blit = waits.makeBlitCommandEncoder()!; blit.fill(buffer: later, range: 0..<4, value: 0); blit.endEncoding()
    waits.addCompletedHandler { _ in done.signal() }
    later.contents().storeBytes(of: 7, as: Float.self); waits.commit()
    Thread.sleep(forTimeInterval: 0.02); same(later.contents().load(as: Float.self), 7, "waiting"); check(waits.status != .completed, "not completed yet")
    event.signaledValue = 5; waits.waitUntilCompleted()
    same(later.contents().load(as: Float.self), 0, "after the event"); same(done.wait(timeout: .now() + 1), .success, "handler")

    // Errors tell the line.
    do { _ = try device.makeLibrary(source: "kernel void bad() { nothing(); }", options: nil); check(false, "compiled nonsense") } catch { check("\(error)".contains("nothing"), "\(error)") }
    // What stages pass on can be in a namespace of its own, as in the headers of shader libraries.
    let spaced = """
    #include <metal_stdlib>
    using namespace metal;
    struct Corner { float2 at; };
    namespace kit { typedef ::Corner In; typedef struct { float4 p [[position]]; float2 t; } Out; static float half_of(float x) { return x / 2; } }
    namespace other { struct Plain { float x; }; }
    using namespace kit;
    vertex Out v(uint i [[vertex_id]]) { return { float4(i & 1 ? 3 : -1, i & 2 ? 3 : -1, 0, 1), float2(1, other::Plain{2}.x) }; }
    fragment float4 f(Out in [[stage_in]]) { return float4(half_of(in.t.x), kit::half_of(in.t.y), 0, 1); }
    """
    do { same(Set(try device.makeLibrary(source: spaced, options: nil).functionNames), ["v", "f"], "stages with a struct in a namespace") } catch { check(false, "\(error)") }

    // How long a frame's overhead is: 10,000 small draws with a changed offset each
    let big = target(64, 64), t0 = Date()
    draw(pass(big)) { e in e.setRenderPipelineState(plain); e.setVertexBuffer(square, offset: 0, index: 0); e.setVertexBytes(&move, length: 8, index: 1); for _ in 0..<10000 { e.setVertexBufferOffset(0, index: 0); e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4) } }
    print("10,000 draws in \(Int(Date().timeIntervalSince(t0) * 1000)) ms")

    // A vertex function that returns nothing still runs.
    let nothing = MTLRenderPipelineDescriptor(); nothing.vertexFunction = library.makeFunction(name: "only_writes"); nothing.isRasterizationEnabled = false; nothing.colorAttachments[0].pixelFormat = .bgra8Unorm
    let written = device.makeBuffer(length: 32)!, writes = try device.makeRenderPipelineState(descriptor: nothing)
    draw(pass(big)) { e in e.setRenderPipelineState(writes); e.setVertexBuffer(written, offset: 0, index: 0); e.drawPrimitives(type: .point, vertexStart: 0, vertexCount: 8) }
    same((0..<8).map { written.contents().load(fromByteOffset: $0 * 4, as: Float.self) }, (0..<8).map { Float($0) * 2 }, "a vertex function that only writes")

    // Textures in the memory of a pixel buffer
    var cache: CVMetalTextureCache?, buffer: CVPixelBuffer?, image: CVMetalTexture?
    check(CVMetalTextureCacheCreate(nil, nil, device, nil, &cache) == kCVReturnSuccess && CVPixelBufferCreate(nil, 5, 3, kCVPixelFormatType_32BGRA, nil, &buffer) == kCVReturnSuccess, "a texture cache")
    check(CVMetalTextureCacheCreateTextureFromImage(nil, cache!, buffer!, [kCVMetalTextureUsage: MTLTextureUsage.renderTarget.rawValue] as NSDictionary, .bgra8Unorm, 5, 3, 0, &image) == kCVReturnSuccess, "a texture from a pixel buffer")
    if let t = image.flatMap(CVMetalTextureGetTexture) {
      draw(pass(t, clear: MTLClearColor(red: 1, green: 0, blue: 0, alpha: 1))) { _ in }
      let p = CVPixelBufferGetBaseAddress(buffer!)! + 2 * CVPixelBufferGetBytesPerRow(buffer!) + 16
      same((0..<4).map { p.load(fromByteOffset: $0, as: UInt8.self) }, [0, 0, 255, 255], "drawing goes into the pixel buffer")
    } else { check(false, "the texture") }
    check(CVMetalTextureCacheCreateTextureFromImage(nil, cache!, buffer!, nil, .rgba32Float, 5, 3, 0, &image) != kCVReturnSuccess, "a format that doesn't fit")

    // Core Image: red above blue goes in with the bottom in row 0, and comes back the right way up, as in Apple's simulator.
    let two = big.device.makeTexture(descriptor: { let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 4, height: 4, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; return d }())!
    let blue = CIImage(color: CIColor(red: 0, green: 0, blue: 1)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 2)), both = CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 2, width: 4, height: 2)).composited(over: blue)
    let core = CIContext(mtlDevice: device)
    run { core.render(both, to: two, commandBuffer: $0, bounds: both.extent, colorSpace: CGColorSpaceCreateDeviceRGB()) }
    var column = [UInt8](repeating: 0, count: 64); two.getBytes(&column, bytesPerRow: 16, from: MTLRegionMake2D(0, 0, 4, 4), mipmapLevel: 0)
    same([Array(column[0..<4]), Array(column[48..<52])], [[255, 0, 0, 255], [0, 0, 255, 255]], "Core Image draws into a texture")
    var back = [UInt8](repeating: 0, count: 64); core.render(CIImage(mtlTexture: two)!, toBitmap: &back, rowBytes: 16, bounds: both.extent, format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
    same(Array(back[0..<4]), [255, 0, 0, 255], "a picture from a texture is the right way up")
    try volumes()
    finish("Metal")
  }
}
