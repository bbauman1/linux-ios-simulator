import Foundation
import Metal

// What the shaders of 3D engines do beside plain drawing: the same results for eight pixels at once and for one at a time.
@main struct MetalEightMaterialsTests {
  static let source = """
  #include <metal_stdlib>
  using namespace metal;
  typedef struct { float4 color; float4 position; } LightData;
  typedef enum LightType { LightTypeDirectional = 0, LightTypePoint = 1, LightTypeSpot = 2 } LightType;
  enum Side : ushort { left, right };
  struct Corner { float4 position [[position]]; float3 xyz; float2 uv; int side = -1; float3 tint = float3(1, 0, 0); };  // First values, as shader modifiers have
  constexpr sampler smooth(filter::linear, mip_filter::linear, s_address::repeat, t_address::clamp_to_edge, r_address::repeat);

  struct Shade { float strength; float bias; };
  struct Shades { constant Shade *data [[id(0)]]; array<depth2d<float>, 2> textures [[id(1)]]; };
  fragment float4 shaded(Corner in [[stage_in]], constant Shades &shades [[buffer(0)]]) {
    constexpr sampler compare(filter::linear, compare_func::less_equal);
    float all = 0;
    for (int i = 0; i < 2; i++) {
      const float2 size = 1.0 / float2(shades.textures[i].get_width(), shades.textures[i].get_height());
      all += shades.data[i].strength * shades.textures[i].sample_compare(compare, in.uv + size * i, in.uv.x - shades.data[i].bias);
    }
    return float4(all, in.uv, 1);
  }

  static float dither(float2 p, float v) { return v + fract(p.x * 0.37 + p.y * 0.61) * 0.1; }
  static float3 dither(float2 p, float3 v) { return v + dither(p, 0.0); }
  static float dither(float2 p) { return dither(p, 0.25); }

  static float3 light(LightData l, float3 at, thread float &away) {
    const LightType type = (LightType)l.position.w;
    float3 result = l.color.rgb * l.color.a;
    away = 1;
    if (type > LightTypeDirectional) {
      away = distance(l.position.xyz, at);
      result /= 1 + away;
      if (type == LightTypeSpot) result *= smoothstep(0.1, 0.9, at.x);
    }
    return result;
  }

  // Sides and levels of a cube, a turn and whole parts only where a point takes part
  kernel void cube(texturecube<float, access::write> out [[texture(0)]], texturecube<float> in [[texture(1)]], uint3 id [[thread_position_in_grid]]) {
    const uint step = id.y % 2, size = out.get_width(step);
    if (id.x >= size || id.y >= size) return;
    float c = 0.5, s = 0.25, whole = 7;
    if ((id.x + id.y) % 3 != 0) { s = sincos(float(id.x) * 0.7 + id.z, c); }
    float part = 0.125;
    if (id.x % 2 == 1) part = modf(id.x * 0.45 + id.y, whole);
    const float3 way = float3(c, s, part - 0.3);
    const float4 seen = in.sample(smooth, way, level(id.x % 2)) + in.read(uint2(id.xy % 2), (id.x + id.z) % 6, 1);
    out.write(float4(c + whole, s, part, in.get_num_mip_levels()) + seen, id.xy, id.z, step);
  }

  // The level is not the same for all
  kernel void flat(texture2d<float, access::write> out [[texture(0)]], texture2d<float> in [[texture(1)]], device float4 *sizes [[buffer(0)]], uint2 id [[thread_position_in_grid]]) {
    const uint level = id.x % 3;
    sizes[id.y * 16 + id.x] = float4(in.get_width(level), in.get_height(level), in.get_num_mip_levels(), 1);
    out.write(in.read(id % 4, level) + float(level), id);
  }

  vertex Corner corners(uint i [[vertex_id]]) {
    const float2 p = float2(i == 1 ? 3 : -1, i == 2 ? 3 : -1);
    return { float4(p, 0, 1), float3(p, 0.5), p * 0.5 + 0.5 };
  }
  fragment float4 material(Corner in [[stage_in]], texture2d<float> plain [[texture(0)]], texture2d<float> levels [[texture(1)]], constant LightData *lights [[buffer(0)]]) {
    float3 sum = in.xyz * 0.1 + in.xyz.zyx * 0.05;
    for (int i = 0; i < 3; i++) { float away; sum += light(lights[(i + int(in.position.x)) % 3], in.xyz, away) * 0.2 + away * 0.01; }
    sum += plain.sample(smooth, in.uv, int2(-1, 1)).rgb - plain.sample(smooth, in.uv, int2(2, 0)).bgr;
    sum += levels.sample(smooth, in.uv * 6, int2(1, -1)).rgb + levels.sample(smooth, in.uv, level(in.uv.x * 2), int2(1, 1)).rgb;
    const Side side = in.uv.x > 0.4 ? right : left;
    if (side == right) sum = dither(in.position.xy, sum);
    return float4(sum, dither(in.position.xy));
  }
  """

  static let device = MTLCreateSystemDefaultDevice()!

  static func picture(_ type: MTLTextureType, _ side: Int, levels: Int, usage: MTLTextureUsage, filled: Bool) -> MTLTexture {
    let d = MTLTextureDescriptor()
    d.textureType = type; d.pixelFormat = .rgba32Float; d.width = side; d.height = side; d.mipmapLevelCount = levels; d.usage = usage
    let t = device.makeTexture(descriptor: d)!
    for level in 0..<levels { for slice in 0..<(type == .typeCube ? 6 : 1) {
      let n = side >> level
      let values = (0..<n * n * 4).map { filled ? Float(($0 * 7 + level * 5 + slice * 3) % 23) / 23 : 0 }
      t.replace(region: MTLRegionMake2D(0, 0, n, n), mipmapLevel: level, slice: slice, withBytes: values, bytesPerRow: n * 16, bytesPerImage: n * n * 16)
    } }
    return t
  }
  static func depth(_ n: Int) -> MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: 16, height: 16, mipmapped: false)
    d.usage = .shaderRead
    let t = device.makeTexture(descriptor: d)!
    t.replace(region: MTLRegionMake2D(0, 0, 16, 16), mipmapLevel: 0, withBytes: (0..<256).map { Float(($0 * 5 + n * 3) % 17) / 17 }, bytesPerRow: 64)
    return t
  }
  static func values(_ t: MTLTexture) -> [Float] {
    var all: [Float] = []
    for level in 0..<t.mipmapLevelCount { for slice in 0..<(t.textureType == .typeCube ? 6 : 1) {
      let n = t.width >> level
      var some = [Float](repeating: 0, count: n * n * 4)
      t.getBytes(&some, bytesPerRow: n * 16, bytesPerImage: n * n * 16, from: MTLRegionMake2D(0, 0, n, n), mipmapLevel: level, slice: slice)
      all += some
    } }
    return all
  }

  static func results(one: Bool) throws -> [[Float]] {
    if one { setenv("TAPSIM_METAL_ONE", "1", 1) }
    let library = try device.makeLibrary(source: source + "\n// \(one ? "one" : "eight") \(getpid())", options: nil), queue = device.makeCommandQueue()!
    let buffer = queue.makeCommandBuffer()!, group = MTLSize(width: 8, height: 1, depth: 1)
    let cube = picture(.typeCube, 16, levels: 2, usage: [.shaderWrite, .shaderRead], filled: false), around = picture(.typeCube, 8, levels: 2, usage: .shaderRead, filled: true)
    let flat = picture(.type2D, 16, levels: 1, usage: [.shaderWrite, .shaderRead], filled: false), levels = picture(.type2D, 16, levels: 3, usage: .shaderRead, filled: true)
    let plain = picture(.type2D, 16, levels: 1, usage: .shaderRead, filled: true), drawn = picture(.type2D, 64, levels: 1, usage: [.renderTarget, .shaderRead], filled: false)
    let sizes = device.makeBuffer(length: 16 * 256)!
    let e = buffer.makeComputeCommandEncoder()!
    e.setComputePipelineState(try device.makeComputePipelineState(function: library.makeFunction(name: "cube")!))
    e.setTextures([cube, around], range: 0..<2)
    e.dispatchThreads(MTLSize(width: 16, height: 16, depth: 6), threadsPerThreadgroup: group)
    e.setComputePipelineState(try device.makeComputePipelineState(function: library.makeFunction(name: "flat")!))
    e.setTextures([flat, levels], range: 0..<2); e.setBuffer(sizes, offset: 0, index: 0)
    e.dispatchThreads(MTLSize(width: 16, height: 16, depth: 1), threadsPerThreadgroup: group)
    e.endEncoding()
    let p = MTLRenderPipelineDescriptor(), pass = MTLRenderPassDescriptor()
    p.vertexFunction = library.makeFunction(name: "corners"); p.fragmentFunction = library.makeFunction(name: "material"); p.colorAttachments[0].pixelFormat = .rgba32Float
    pass.colorAttachments[0].texture = drawn; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
    let r = buffer.makeRenderCommandEncoder(descriptor: pass)!
    r.setRenderPipelineState(try device.makeRenderPipelineState(descriptor: p))
    let lights: [SIMD4<Float>] = [[1, 0.5, 0.2, 1], [0, 1, 0, 0], [0.3, 1, 0.4, 2], [0.5, 0.5, 1, 1], [0.9, 0.2, 1, 1.5], [-0.5, 0.2, 2, 2]]
    r.setFragmentBytes(lights, length: 96, index: 0); r.setFragmentTextures([plain, levels], range: 0..<2)
    r.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); r.endEncoding()
    // Textures and a pointer in a struct
    let shaded = picture(.type2D, 64, levels: 1, usage: [.renderTarget, .shaderRead], filled: false), depths = (0..<2).map { depth($0) }
    let function = library.makeFunction(name: "shaded")!, data = device.makeBuffer(bytes: [0.6, 0.1, 0.3, -0.2] as [Float], length: 16)!
    let encoder = function.makeArgumentEncoder(bufferIndex: 0), arguments = device.makeBuffer(length: encoder.encodedLength)!
    encoder.setArgumentBuffer(arguments, offset: 0); encoder.setBuffer(data, offset: 0, index: 0); encoder.setTextures(depths, range: 1..<3)
    p.fragmentFunction = function; pass.colorAttachments[0].texture = shaded
    let q = buffer.makeRenderCommandEncoder(descriptor: pass)!
    q.setRenderPipelineState(try device.makeRenderPipelineState(descriptor: p)); q.setFragmentBuffer(arguments, offset: 0, index: 0)
    q.useResources(depths, usage: .read, stages: .fragment); q.useResource(data, usage: .read, stages: .fragment)
    q.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); q.endEncoding()
    buffer.commit(); buffer.waitUntilCompleted()
    return [values(cube), values(flat), (0..<1024).map { sizes.contents().load(fromByteOffset: $0 * 4, as: Float.self) }, values(drawn), values(shaded)]
  }

  /// What metalc says about shaders that it can't build for eight pixels
  static func complaints() throws -> String {
    let e = ProcessInfo.processInfo.environment, folder = FileManager.default.temporaryDirectory.appendingPathComponent("eight-\(getpid())"), p = Process(), said = Pipe()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    try source.write(to: folder.appendingPathComponent("a.metal"), atomically: true, encoding: .utf8)
    p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["python3", e["TAPSIM_METALC"]!, folder.path + "/a.metal", "-o", folder.path + "/a.metallib", "--verbose"]
    p.environment = e.merging(e["TAPSIM_CLANG"].map { ["CLANG": $0, "CLANGXX": $0 + "++"] } ?? [:]) { $1 }; p.standardError = said
    try p.run(); let text = String(decoding: said.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self); p.waitUntilExit()
    return text
  }

  static func main() throws {
    let text = try complaints()
    check(text.isEmpty, "all of it runs on eight pixels: \(text.prefix(1500))")
    let eight = try results(one: false), one = try results(one: true)
    for (n, name) in ["sides and levels of a cube", "levels of a picture", "their sizes", "a material", "shadows from a struct"].enumerated() {
      let far = zip(eight[n], one[n]).map { abs($0 - $1) }, worst = far.max()!, at = far.firstIndex(of: worst)!
      check(worst < 0.002 && !far.contains { $0.isNaN }, "\(name): \(worst) apart at \(at), \(eight[n][at]) and \(one[n][at]), \(far.filter { $0 >= 0.002 }.count) of \(far.count)")
      check(Set(one[n]).count > 3, "\(name): not empty")
    }
    check(Array(eight[2][0..<12]) == [16, 16, 3, 1, 8, 8, 3, 1, 4, 4, 3, 1], "sizes of each level: \(eight[2][0..<12])")
    finish("eight materials")
  }
}
