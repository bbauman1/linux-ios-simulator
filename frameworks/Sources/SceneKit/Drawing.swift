@_implementationOnly import CBullet
import Foundation
import Metal
import simd

// What SceneKit hands to its shaders in Shaders/Scene.metal. The structs have the layout of the ones there.

struct FrameValues {
  var view = simd_float4x4.same, inverseView = simd_float4x4.same, projection = simd_float4x4.same, viewProjection = simd_float4x4.same, viewToCube = simd_float4x4.same
  var ambient = SIMD4<Float>.zero, fogColor = SIMD4<Float>.zero, fog = SIMD3<Float>.zero, time: Float = 0, sinTime: Float = 0, cosTime: Float = 1, random: Float = 0, size = SIMD4<Float>.zero
  /// For shaders of an app's own
  var inverseProjection = simd_float4x4.same, inverseViewProjection = simd_float4x4.same, inverseSize = SIMD2<Float>.zero
}
struct NodeValues {
  var model: simd_float4x4, inverseModel: simd_float4x4, modelView: simd_float4x4, inverseModelView: simd_float4x4, normal: simd_float4x4, all: simd_float4x4, inverseAll: simd_float4x4
  var box: (SIMD3<Float>, SIMD3<Float>), worldBox: (SIMD3<Float>, SIMD3<Float>)
}
struct PlaceValues { var view: simd_float4x4, normal: simd_float4x4 }
struct PropertyValues { var color = SIMD4<Float>(0, 0, 0, 1), x = SIMD4<Float>(1, 0, 0, 1), y = SIMD4<Float>(0, 1, 0, 0) }
struct MaterialValues {
  var diffuse = PropertyValues(), ambient = PropertyValues(), specular = PropertyValues(), emission = PropertyValues(), transparent = PropertyValues(), reflective = PropertyValues()
  var multiply = PropertyValues(), normal = PropertyValues(), metalness = PropertyValues(), roughness = PropertyValues(), occlusion = PropertyValues(), glow = PropertyValues()
  var numbers = SIMD4<Float>.zero, lights = SIMD4<Int32>.zero
}
struct LampValues { var light: SIMD4<Float>, place: SIMD4<Float>, way: SIMD4<Float>, reach: SIMD4<Float>, cone: SIMD4<Float>, tint = SIMD4<Float>.zero, map = SIMD4<Float>.zero, shadow = simd_float4x4.same }
struct StageValues { var count: SIMD4<Int32>, around: SIMD4<Float> }
struct CornerValues { var clip: SIMD4<Float>, place: SIMD4<Float>, normal: SIMD4<Float>, picture: SIMD4<Float>, color: SIMD4<Float> }

/// A mesh in Metal's memory
struct Buffers {
  let points: (any MTLBuffer)?, normals: (any MTLBuffer)?, places: (any MTLBuffer)?, colors: (any MTLBuffer)?, faces: [(any MTLBuffer)?]
  init(_ m: Mesh) {
    func buffer<T>(_ list: [T]) -> (any MTLBuffer)? { list.isEmpty ? nil : list.withUnsafeBytes { Drawing.device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: []) } }
    points = buffer(m.points); normals = buffer(m.normals); places = buffer(m.places); colors = buffer(m.colors); faces = m.parts.map { buffer($0.faces) }
  }
}

struct Look: Hashable {
  enum Model: Int32 { case constant, lambert, blinn, phong, physical, shadow }
  enum Flag { static let specular: Int32 = 1, fog: Int32 = 2, ambient: Int32 = 4, multiply: Int32 = 8, transparent: Int32 = 16, rgbZero: Int32 = 32, occlusion: Int32 = 64, glow: Int32 = 128, colors: Int32 = 256, shadows: Int32 = 512, solid: Int32 = 1024, corners: Int32 = 4096, toned: Int32 = 8192 }
  /// The function constants, in their order
  var model: Int32 = 0, pictures: Int32 = 0, flags: Int32 = 0, around: Int32 = 0, mirror: Int32 = 0
}
struct Way: Hashable { var vertex: String, fragment: String?, look = Look(), blend: SCNBlendMode?, mask = 15, samples = 1, color = MTLPixelFormat.rgba8Unorm_srgb, modifiers: Modifiers?, mix: SCNTechnique.Mix? = nil, stencil = false }

enum Drawing {
  static let device: any MTLDevice = MTLCreateSystemDefaultDevice()!
  static let queue: any MTLCommandQueue = device.makeCommandQueue()!
  static let source = String(decoding: UnsafeBufferPointer(start: scn_shaders_source(), count: Int(scn_shaders_source_size())), as: UTF8.self)
  /// Built with the framework. A processor that lacks what it was built for gets one of its own.
  private static let library: any MTLLibrary = {
    if scn_shaders_fit(), scn_shaders_library_size() > 0 {
      let data = DispatchData(bytes: UnsafeRawBufferPointer(start: scn_shaders_library(), count: Int(scn_shaders_library_size())))
      if let made = try? device.makeLibrary(data: data) { return made }
    }
    do { return try device.makeLibrary(source: source, options: nil) } catch { fatalError("tapsim: SceneKit's shaders can't be built: \(error)") }
  }()
  private static let lock = NSLock()
  nonisolated(unsafe) private static var ways: [Way: any MTLRenderPipelineState] = [:], depths: [Int: any MTLDepthStencilState] = [:], samplers: [Int: any MTLSamplerState] = [:]
  nonisolated(unsafe) private static var libraries: [String: Result<any MTLLibrary, any Error>] = [:]

  static func pipeline(_ way: Way) -> (any MTLRenderPipelineState)? {
    if let known = lock.withLock({ ways[way] }) { return known }
    let d = MTLRenderPipelineDescriptor(), values = MTLFunctionConstantValues(); var from = library
    if let modifiers = way.modifiers {
      let text = modifiers.source(way.look), made = lock.withLock { libraries[text] } ?? { let r = Result { try device.makeLibrary(source: text, options: nil) }; lock.withLock { libraries[text] = r }; return r }()
      switch made {
      case .success(let l): from = l
      case .failure(let error): Missing.tell("a shader modifier can't be built: \(error.localizedDescription)"); return nil
      }
    }
    var numbers = [way.look.model, way.look.pictures, way.look.flags, way.look.around, way.look.mirror]; values.setConstantValues(&numbers, type: .int, range: 0..<5)
    do {
      d.vertexFunction = try from.makeFunction(name: way.vertex, constantValues: values); d.fragmentFunction = try way.fragment.map { try from.makeFunction(name: $0, constantValues: values) }
    } catch { NSLog("%@", "tapsim: SceneKit: a shader is missing: \(error)"); return nil }
    describe(d, way)
    do { let made = try device.makeRenderPipelineState(descriptor: d); lock.withLock { ways[way] = made }; return made } catch { NSLog("%@", "tapsim: SceneKit: \(error)"); return nil }
  }
  /// What a pipeline draws into, and how it mixes with what is there
  static func describe(_ d: MTLRenderPipelineDescriptor, _ way: Way) {
    d.rasterSampleCount = way.samples; d.depthAttachmentPixelFormat = .depth32Float; if way.stencil { d.stencilAttachmentPixelFormat = .stencil8 }
    if way.fragment != nil {
      let c = d.colorAttachments[0]!; c.pixelFormat = way.color
      var mask: MTLColorWriteMask = []; for (bit, one) in [(8, MTLColorWriteMask.red), (4, .green), (2, .blue), (1, .alpha)] where way.mask & bit != 0 { mask.insert(one) }; c.writeMask = mask
      if let mix = way.mix {
        c.isBlendingEnabled = true; (c.sourceRGBBlendFactor, c.destinationRGBBlendFactor, c.sourceAlphaBlendFactor, c.destinationAlphaBlendFactor, c.rgbBlendOperation, c.alphaBlendOperation) = (mix.colorFrom, mix.colorTo, mix.alphaFrom, mix.alphaTo, mix.color, mix.alpha)
      } else if let blend = way.blend, blend != .replace {
        c.isBlendingEnabled = true; c.sourceRGBBlendFactor = .one; c.sourceAlphaBlendFactor = .one; c.destinationAlphaBlendFactor = .one
        switch blend {
        case .alpha, .replace: c.destinationRGBBlendFactor = .oneMinusSourceAlpha; c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        case .add: c.destinationRGBBlendFactor = .one
        case .subtract: c.destinationRGBBlendFactor = .one; c.rgbBlendOperation = .reverseSubtract; c.sourceAlphaBlendFactor = .zero
        case .multiply: c.sourceRGBBlendFactor = .destinationColor; c.destinationRGBBlendFactor = .zero; c.sourceAlphaBlendFactor = .zero
        case .screen: c.destinationRGBBlendFactor = .oneMinusSourceColor; c.alphaBlendOperation = .max
        case .max: c.destinationRGBBlendFactor = .one; c.rgbBlendOperation = .max; c.alphaBlendOperation = .max
        }
      }
    }
  }
  /// Builds shaders that apps changed side by side, since each can take seconds the first time.
  static func ready(_ all: Set<Way>) {
    let new = all.filter { way in lock.withLock { ways[way] == nil } }; guard new.count > 1 else { return }
    let list = Array(new); DispatchQueue.concurrentPerform(iterations: list.count) { _ = pipeline(list[$0]) }
  }
  static func depth(reads: Bool, writes: Bool, equal: Bool) -> any MTLDepthStencilState {
    let key = (reads ? 1 : 0) + (writes ? 2 : 0) + (equal ? 4 : 0)
    return lock.withLock {
      if let known = depths[key] { return known }
      let d = MTLDepthStencilDescriptor(); d.depthCompareFunction = !reads ? .always : equal ? .lessEqual : .less; d.isDepthWriteEnabled = writes
      let made = device.makeDepthStencilState(descriptor: d)!; depths[key] = made; return made
    }
  }
  static func sampler(_ p: SCNMaterialProperty) -> any MTLSamplerState {
    let key = p.wrapS.rawValue + p.wrapT.rawValue * 8 + p.magnificationFilter.rawValue * 64 + p.minificationFilter.rawValue * 256 + p.mipFilter.rawValue * 1024
    return lock.withLock {
      if let known = samplers[key] { return known }
      func wrap(_ w: SCNWrapMode) -> MTLSamplerAddressMode { switch w { case .repeat: .repeat; case .mirror: .mirrorRepeat; default: .clampToEdge } }
      let d = MTLSamplerDescriptor(); d.sAddressMode = wrap(p.wrapS); d.tAddressMode = wrap(p.wrapT)
      d.magFilter = p.magnificationFilter == .linear ? .linear : .nearest; d.minFilter = p.minificationFilter == .linear ? .linear : .nearest
      d.mipFilter = p.mipFilter == .linear ? .linear : p.mipFilter == .none || p.minificationFilter == .linear ? .notMipmapped : .nearest   // as measured
      let made = device.makeSamplerState(descriptor: d)!; samplers[key] = made; return made
    }
  }
  static func texture(_ format: MTLPixelFormat, _ w: Int, _ h: Int, samples: Int = 1, _ usage: MTLTextureUsage) -> (any MTLTexture)? {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: false); d.usage = usage
    if samples > 1 { d.textureType = .type2DMultisample; d.sampleCount = samples }
    return device.makeTexture(descriptor: d)
  }
}

/// Textures that a view draws into, kept from one frame to the next.
final class Canvas {
  var keepsBelow = false, below: Below?   // the last picture, if the 2D scene over it needs it
  var count = 0   // of items in the last picture
  private var kept: [String: any MTLTexture] = [:]
  /// Which of two pictures a technique drew last, and room for its passes with other cameras
  var front: [String: any MTLTexture] = [:], others: [String: Canvas] = [:]
  var light: Float = 0.18, adapted = 0.0   // how bright a picture the eye is used to, and since when
  private var room: UnsafeMutablePointer<Float>?, size = 0
  /// Memory for what lies between two steps of a picture
  func floats(_ count: Int) -> UnsafeMutablePointer<Float> {
    if count > size { room?.deallocate(); room = .allocate(capacity: count); size = count }
    return room!
  }
  deinit { room?.deallocate() }
  func texture(_ name: String, _ format: MTLPixelFormat, _ w: Int, _ h: Int, samples: Int = 1, _ usage: MTLTextureUsage = [.renderTarget, .shaderRead]) -> (any MTLTexture)? {
    if let t = kept[name], t.width == w, t.height == h, t.pixelFormat == format, t.sampleCount == samples { return t }
    let t = Drawing.texture(format, w, h, samples: samples, usage); kept[name] = t; return t
  }
}
