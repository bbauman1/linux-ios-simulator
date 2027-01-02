import Metal
import SceneKit

/// Moves a shape's points on the view's own queue, as Apple's documentation shows it, without waiting for the end.
final class Mover: NSObject, SCNSceneRendererDelegate {
  let buffer: any MTLBuffer, pipeline: any MTLComputePipelineState
  var x: Float = 0
  init(_ buffer: any MTLBuffer) {
    self.buffer = buffer
    let code = "#include <metal_stdlib>\nusing namespace metal; kernel void move(device packed_float3 *p [[buffer(0)]], constant float &x [[buffer(1)]], uint i [[thread_position_in_grid]]) { p[i].x = (i == 1 ? 0.4 : 0.0) + x; }"
    pipeline = try! buffer.device.makeComputePipelineState(function: buffer.device.makeLibrary(source: code, options: nil).makeFunction(name: "move")!)
  }
  func renderer(_ renderer: any SCNSceneRenderer, willRenderScene scene: SCNScene, atTime time: TimeInterval) {
    let b = renderer.commandQueue!.makeCommandBuffer()!, e = b.makeComputeCommandEncoder()!
    e.setComputePipelineState(pipeline); e.setBuffer(buffer, offset: 0, index: 0); e.setBytes(&x, length: 4, index: 1)
    e.dispatchThreads(MTLSize(width: 3, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 3, height: 1, depth: 1)); e.endEncoding(); b.commit()
  }
}

@main struct SceneKitBufferTests {
  /// Two shader files of one library that each have a struct of the same name, with other fields.
  static func layouts(_ device: any MTLDevice) {
    let environment = ProcessInfo.processInfo.environment, files = URL(fileURLWithPath: environment["TAPSIM_METALC"] ?? "").deletingLastPathComponent().appendingPathComponent("../tests/two_layouts").standardizedFileURL
    let made = (environment["work"] ?? "/tmp") + "/two-layouts.metallib"
    let run = Process(); run.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    run.arguments = ["python3", "-I", environment["TAPSIM_METALC"] ?? "", files.appendingPathComponent("near.metal").path, files.appendingPathComponent("far.metal").path, "-o", made]
    var tools = environment; tools["CLANGXX"] = (environment["TAPSIM_CLANG"] ?? "clang") + "++"; run.environment = tools
    guard (try? run.run()) != nil else { return check(false, "metalc runs") }; run.waitUntilExit()
    guard let library = try? device.makeLibrary(URL: URL(fileURLWithPath: made)) else { return check(false, "two files with a struct of the same name make a library") }
    for (name, offset) in [("nearTint", 64), ("farTint", 0)] {
      var told: MTLComputePipelineReflection?; let way = try! device.makeComputePipelineState(function: library.makeFunction(name: name)!, options: [.argumentInfo, .bufferTypeInfo], reflection: &told), from = device.makeBuffer(length: 512)!, to = device.makeBuffer(length: 16)!
      from.contents().storeBytes(of: SIMD4<Float>(1, 2, 3, 4), toByteOffset: offset, as: SIMD4<Float>.self)
      let work = device.makeCommandQueue()!.makeCommandBuffer()!, e = work.makeComputeCommandEncoder()!
      e.setComputePipelineState(way); e.setBuffer(from, offset: 0, index: 0); e.setBuffer(to, offset: 0, index: 1)
      e.dispatchThreads(MTLSize(width: 1, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 1, height: 1, depth: 1)); e.endEncoding(); work.commit(); work.waitUntilCompleted()
      same(to.contents().load(as: SIMD4<Float>.self), SIMD4(1, 2, 3, 4), "\(name) reads its own file's struct")
      same(told?.arguments.first { $0.name == "node" }?.bufferStructType?.memberByName("tint")?.offset, offset, "\(name)'s struct is described as in its own file")
    }
  }

  /// Animations that begin later, by a length or by the clock's time.
  static func delays() {
    func seen(_ begin: Double, after wait: Double, _ change: (CABasicAnimation) -> any SCNAnimationProtocol = { $0 }) -> Float {
      let a = CABasicAnimation(keyPath: "position.x"); (a.fromValue, a.toValue, a.duration, a.beginTime, a.fillMode, a.isRemovedOnCompletion) = (5, 5, 0.1, begin, .forwards, false)
      let n = SCNNode(); n.addAnimation(change(a), forKey: "a"); Thread.sleep(forTimeInterval: wait); return n.presentation.position.x
    }
    same(seen(CACurrentMediaTime() + 0.2, after: 0.02), 0, "by the clock, before"); same(seen(CACurrentMediaTime() + 0.2, after: 0.25), 5, "by the clock, then")
    same(seen(0.2, after: 0.02), 0, "by a length, before"); same(seen(0.2, after: 0.25), 5, "by a length, then")
    same(seen(0, after: 0.02) { let s = SCNAnimation(caAnimation: $0); s.startDelay = 0.2; return s }, 0, "startDelay, before")
    same(seen(CACurrentMediaTime() + 0.2, after: 0.35) { SCNAnimation(caAnimation: $0) }, 5, "SceneKit's animation from one by the clock, then")
    // A shader modifier's argument that only an animation sets
    for own in [true, false] {
      let scene = SCNScene(), eye = SCNNode(), n = SCNNode(geometry: SCNPlane(width: 9, height: 9)); eye.camera = SCNCamera(); eye.position.z = 2; scene.rootNode.addChildNode(eye); scene.rootNode.addChildNode(n)
      let m = n.geometry!.firstMaterial!, text = [SCNShaderModifierEntryPoint.fragment: "#pragma arguments\nfloat share;\n#pragma body\n_output.color = float4(share, 0.0, 0.0, 1.0);"]
      if own { m.shaderModifiers = text } else { n.geometry!.shaderModifiers = text }
      let a = CABasicAnimation(keyPath: "share"); (a.fromValue, a.toValue, a.duration, a.repeatCount) = (1, 1, 9, .infinity); if own { m.addAnimation(a, forKey: "a") } else { n.geometry!.addAnimation(a, forKey: "a") }
      let r = SCNRenderer(device: MTLCreateSystemDefaultDevice(), options: nil); r.scene = scene; r.pointOfView = eye
      var pixel = [UInt8](repeating: 0, count: 4); let image = r.snapshot(atTime: 0, with: CGSize(width: 8, height: 8), antialiasingMode: .none).cgImage!
      CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: -4, y: -4, width: 8, height: 8))
      check(pixel[0] > 250, "an animation moves an argument that was never set, on a \(own ? "material" : "geometry"): \(pixel)")
    }
  }

  @MainActor static func main() {
    let device = MTLCreateSystemDefaultDevice()!
    func look(_ g: SCNGeometry, _ delegate: (any SCNSceneRendererDelegate)? = nil) -> (Int, Int) -> [Int] {
      let scene = SCNScene(), eye = SCNNode(), lens = SCNCamera(); lens.usesOrthographicProjection = true; lens.orthographicScale = 1; eye.camera = lens; eye.position = SCNVector3(0, 0, 5)
      let m = SCNMaterial(); m.lightingModel = .constant; m.isDoubleSided = true; g.materials = [m]; scene.rootNode.addChildNode(eye); scene.rootNode.addChildNode(SCNNode(geometry: g))
      let r = SCNRenderer(device: device, options: nil); r.scene = scene; r.pointOfView = eye; r.delegate = delegate
      let image = r.snapshot(atTime: 0, with: CGSize(width: 64, height: 64), antialiasingMode: .none).cgImage!; var bytes = [UInt8](repeating: 0, count: 64 * 64 * 4)
      CGContext(data: &bytes, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 256, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))
      return { x, y in (0..<4).map { Int(bytes[(y * 64 + x) * 4 + $0]) } }
    }

    // Points in a buffer
    let start: [Float] = [0, -0.5, 0, 0.4, -0.5, 0, 0, 0.5, 0], buffer = device.makeBuffer(bytes: start, length: 36, options: [])!
    let source = SCNGeometrySource(buffer: buffer, vertexFormat: .float3, semantic: .vertex, vertexCount: 3, dataOffset: 0, dataStride: 12)
    check(source.vectorCount == 3 && source.componentsPerVector == 3 && source.bytesPerComponent == 4 && source.usesFloatComponents && source.data.count == 36, "a source says what its buffer holds")
    let shape = SCNGeometry(sources: [source], elements: [SCNGeometryElement(indices: [UInt16(0), 1, 2], primitiveType: .triangles)])
    check(shape.boundingBox.max.x == 0.4, "a shape reads its buffer")
    buffer.contents().storeBytes(of: 0.9, toByteOffset: 12, as: Float.self)
    check(shape.boundingBox.max.x == 0.4, "its box stays as it was first, as Apple's does")
    let mover = Mover(buffer); var at = look(shape, mover); check(at(34, 40)[3] == 255 && at(10, 40)[3] == 0, "a compute shader's points, drawn in the same frame \(at(34, 40)) \(at(10, 40))")
    mover.x = -0.8; at = look(shape, mover); check(at(34, 40)[3] == 0 && at(10, 40)[3] == 255, "and the next ones \(at(34, 40)) \(at(10, 40))")

    // Smaller numbers
    let small = device.makeBuffer(bytes: [Int16(32767), -32768, 0, 16384], length: 8, options: [])!
    let halves = SCNGeometry(sources: [SCNGeometrySource(buffer: small, vertexFormat: .short2Normalized, semantic: .vertex, vertexCount: 2, dataOffset: 0, dataStride: 0)], elements: [])
    check(halves.boundingBox.min.y == -1 && halves.boundingBox.max.x == 1 && abs(halves.boundingBox.max.y - 0.5) < 0.001, "whole numbers that stand for -1 to 1")
    let order = device.makeBuffer(bytes: [UInt16(0), 1, 2], length: 6, options: [])!
    let listed = SCNGeometry(sources: [source], elements: [SCNGeometryElement(buffer: order, primitiveType: .triangles, primitiveCount: 1, bytesPerIndex: 2)]); at = look(listed)
    check(at(10, 40)[3] == 255, "indices in a buffer")

    // A corner with one index for its point and another for its color
    let points = SCNGeometrySource(vertices: [SCNVector3(-0.8, -0.8, 0), SCNVector3(0.8, -0.8, 0), SCNVector3(0.8, 0.8, 0), SCNVector3(-0.8, 0.8, 0)]), list: [Float] = [1, 0, 0, 1, 0, 1, 0, 1, 0, 0, 1, 1]
    let paints = SCNGeometrySource(data: list.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: 3, usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16)
    let side: [UInt16] = [0, 2, 1, 2, 2, 2, 0, 1, 2, 1, 3, 1], apart: [UInt16] = [0, 1, 2, 0, 2, 3, 2, 2, 2, 1, 1, 1]
    for (d, inter) in [(side, true), (apart, false)] {
      let e = SCNGeometryElement(data: d.withUnsafeBytes { Data($0) }, primitiveType: .triangles, primitiveCount: 2, indicesChannelCount: 2, interleavedIndicesChannels: inter, bytesPerIndex: 2)
      let g = SCNGeometry(sources: [points, paints], elements: [e], sourceChannels: [0, 1]); at = look(g)
      check(at(48, 48)[2] > 250 && at(48, 48)[1] < 5 && at(16, 16)[1] > 250 && at(16, 16)[2] < 5, "a blue and a green half, interleaved \(inter): \(at(48, 48)) \(at(16, 16))")
      check(e.indicesChannelCount == 2 && e.hasInterleavedIndicesChannels == inter && g.geometrySourceChannels == [0, 1], "what an element says about its channels")
    }
    let faces: [UInt8] = [4, 0, 1, 2, 3], whole = SCNGeometry(sources: [points], elements: [SCNGeometryElement(data: Data(faces), primitiveType: .polygon, primitiveCount: 1, bytesPerIndex: 1)]); at = look(whole)
    check(at(48, 16)[3] == 255 && at(16, 48)[3] == 255, "a polygon with four corners")
    programs(device); cameras()
    techniques(device)
    layouts(device); delays()
    finish("SceneKitBufferTests")
  }
}

/// Shaders of the app's own, which get what they name.
@MainActor private func programs(_ device: any MTLDevice) {
  let code = """
  #include <metal_stdlib>
  using namespace metal;
  #include <SceneKit/scn_metal>
  typedef struct { float3 position [[attribute(SCNVertexSemanticPosition)]]; float2 uv [[attribute(SCNVertexSemanticTexcoord0)]]; } VertexIn;
  struct Node { float4x4 modelViewProjectionTransform; float2x3 boundingBox; };
  struct Colors { float4 first; float amount; };
  struct Out { float4 position [[position]]; float2 uv; float width; };
  vertex Out own_vertex(VertexIn in [[stage_in]], constant SCNSceneBuffer &scn_frame [[buffer(0)]], constant Node &scn_node [[buffer(1)]]) {
    Out o; o.position = scn_node.modelViewProjectionTransform * float4(in.position, 1); o.uv = in.uv; o.width = scn_node.boundingBox[1].x - scn_node.boundingBox[0].x; return o;
  }
  fragment float4 own_fragment(Out in [[stage_in]], constant Colors &colors [[buffer(2)]], constant float4 &tint [[buffer(0)]], texture2d<float> photo [[texture(0)]]) {
    constexpr sampler s(filter::nearest);
    return in.uv.x < 0.5 ? float4(colors.first.rgb * colors.amount, 1) : in.uv.y < 0.5 ? photo.sample(s, in.uv) : float4(tint.rgb * (in.width / 2), 1);
  }
  fragment float4 half_clear(Out in [[stage_in]]) { return float4(0.5, 0, 0, 0.5); }
  """
  let library = try! device.makeLibrary(source: code, options: nil)
  final class Errors: NSObject, SCNProgramDelegate { var all: [String] = []; func program(_ p: SCNProgram, handleError e: any Error) { all.append(e.localizedDescription) } }
  func draw(_ set: (SCNMaterial, SCNProgram) -> Void) -> (Int, Int) -> [Int] {
    let scene = SCNScene(), eye = SCNNode(), lens = SCNCamera(); lens.usesOrthographicProjection = true; lens.orthographicScale = 1; eye.camera = lens; eye.position = SCNVector3(0, 0, 5); scene.rootNode.addChildNode(eye)
    scene.background.contents = UIColor.blue
    let plane = SCNPlane(width: 2, height: 2), m = SCNMaterial(), p = SCNProgram(); p.library = library; p.vertexFunctionName = "own_vertex"; p.fragmentFunctionName = "own_fragment"; m.program = p; set(m, p); plane.materials = [m]
    // One in front with SceneKit's own shaders, which must not notice
    let small = SCNPlane(width: 0.2, height: 0.2); small.firstMaterial!.lightingModel = .constant; small.firstMaterial!.diffuse.contents = UIColor.white; let front = SCNNode(geometry: small); front.position.z = 1; front.renderingOrder = 1
    scene.rootNode.addChildNode(SCNNode(geometry: plane)); scene.rootNode.addChildNode(front)
    let r = SCNRenderer(device: device, options: nil); r.scene = scene; r.pointOfView = eye
    let image = r.snapshot(atTime: 0, with: CGSize(width: 64, height: 64), antialiasingMode: .none).cgImage!; var bytes = [UInt8](repeating: 0, count: 64 * 64 * 4)
    CGContext(data: &bytes, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 256, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: 64, height: 64))
    return { x, y in (0..<3).map { Int(bytes[(y * 64 + x) * 4 + $0]) } }
  }
  var asked = 0
  var at = draw { m, p in
    var colors: (SIMD4<Float>, Float, Float, Float, Float) = (SIMD4(1, 1, 0, 1), 1, 0, 0, 0); m.setValue(Data(bytes: &colors, count: 32), forKey: "colors")
    m.setValue(SCNMaterialProperty(contents: UIColor.green), forKey: "photo")
    p.handleBinding(ofBufferNamed: "tint", frequency: .perNode) { stream, node, shadable, renderer in
      asked += 1; var c = SIMD4<Float>(1, 0, 0, 1); if shadable === m, node.geometry is SCNPlane, renderer.scene != nil { stream.writeBytes(&c, count: 16) }
    }
  }
  check(at(10, 32) == [255, 255, 0], "a struct as bytes \(at(10, 32))"); check(at(50, 10) == [0, 255, 0], "a picture \(at(50, 10))"); check(at(50, 54) == [255, 0, 0] && asked == 1, "a block's bytes, and the box of the node \(at(50, 54)) \(asked)")
  check(at(32, 32) == [255, 255, 255], "and the next material is drawn as usual \(at(32, 32))")
  at = draw { m, _ in m.setValue(NSValue(scnVector4: SCNVector4(0, 1, 1, 1)), forKey: "colors.first"); m.setValue(1.0, forKey: "colors.amount") }
  check(at(10, 32) == [0, 255, 255], "members of a struct by their names \(at(10, 32))")
  at = draw { _, p in p.fragmentFunctionName = "half_clear"; p.isOpaque = false }; check(at(10, 32)[0] > 180 && at(10, 32)[2] > 180, "see-through \(at(10, 32))")
  let errors = Errors(); at = draw { _, p in p.fragmentFunctionName = "missing"; p.delegate = errors }
  check(errors.all.count == 1 && at(10, 32) == [255, 0, 255], "a function that isn't there \(errors.all) \(at(10, 32))")
}

/// The numbers are Apple's, measured with iOS 18.0 and 27.2.
@MainActor private func cameras() {
  let port = CGSize(width: 300, height: 600)
  func near(_ what: String, _ place: SIMD3<Float>, _ front: SIMD3<Float>? = nil, up: SIMD3<Float>? = nil, _ act: (SCNCameraController) -> Void) {
    let scene = SCNScene(), eye = SCNNode(); eye.camera = SCNCamera(); eye.position = SCNVector3(0, 3, 10); eye.look(at: SCNVector3Zero); scene.rootNode.addChildNode(eye)
    let c = SCNCameraController(); c.pointOfView = eye; act(c)
    check(simd_length(eye.simdWorldPosition - place) < 0.02 && front.map { simd_length($0 - eye.simdWorldFront) < 0.002 } ?? true && up.map { simd_length($0 - eye.simdWorldUp) < 0.002 } ?? true, "\(what): \(eye.simdWorldPosition) \(eye.simdWorldFront) \(eye.simdWorldUp)")
  }
  func drag(_ c: SCNCameraController, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 1) { c.beginInteraction(CGPoint(x: 150, y: 300), withViewport: port); c.continueInteraction(CGPoint(x: 150 + x, y: 300 + y), withViewport: port, sensitivity: s) }
  near("turning", [1.7365, 3, 9.8481], [-0.1663, -0.2873, -0.9433]) { $0.rotateBy(x: 10, y: 0) }
  near("rising", [0.0006, 1.2179, 10.3690], [-0.0001, -0.1167, -0.9932]) { $0.rotateBy(x: 0, y: 10) }
  near("turning about another target", [1.7973, 3, 10.5427], [-0.1663, -0.2873, -0.9433]) { $0.target = SCNVector3(4, 0, 0); $0.rotateBy(x: 10, y: 0) }
  near("a limit below", [0.0032, -7.3824, 7.3824], [-0.0003, 0.7071, -0.7071]) { $0.minimumVerticalAngle = -45; $0.maximumVerticalAngle = 45; $0.rotateBy(x: 0, y: 90) }
  near("a limit above", [-0.0017, 7.3824, 7.3824]) { $0.minimumVerticalAngle = -45; $0.maximumVerticalAngle = 45; $0.rotateBy(x: 0, y: -90) }
  near("a limit at the side", [7.0711, 3, 7.0711]) { $0.minimumHorizontalAngle = -45; $0.maximumHorizontalAngle = 45; $0.rotateBy(x: 90, y: 0) }
  near("no limit", [0.0036, -10, 3]) { $0.rotateBy(x: 0, y: 90) }
  near("a drag", [-3.0902, 3, 9.5106], [0.2960, -0.2873, -0.9109]) { drag($0, 30, 0) }
  near("a drag down", [-0.0011, 5.9433, 8.5835]) { drag($0, 0, 30) }
  near("a sensitive drag", [-5.8779, 3, 8.0902]) { drag($0, 30, 0, 2) }
  near("by angles", [-3.2262, 2.8521, 9.5109], [0.3090, -0.2732, -0.9110]) { $0.interactionMode = .orbitAngleMapping; drag($0, 30, 0) }
  near("flying", [0, 3, 10], [0.2960, -0.2873, -0.9109]) { $0.interactionMode = .fly; drag($0, 30, 0) }
  near("panning", [-30, 2.9901, 10.0030]) { $0.interactionMode = .pan; drag($0, 30, 0) }
  near("panning up", [-0.0104, 31.7348, 1.3796]) { $0.interactionMode = .pan; drag($0, 0, 30) }
  near("driving", [0, -5.6204, -18.7348]) { $0.interactionMode = .truck; drag($0, 0, 30) }
  near("sideways", [1, 3.0003, 9.9999]) { $0.translateInCameraSpaceBy(x: 1, y: 0, z: 0) }
  near("backwards", [0, 3.2873, 10.9578]) { $0.translateInCameraSpaceBy(x: 0, y: 0, z: 1) }
  near("rolling", [0, 3, 10], up: [0.1733, 0.9433, -0.2830]) { $0.rollAroundTarget(10) }
  near("rolling about another target", [0, 3, 10], [0.0051, -0.2273, -0.9738], up: [0.1618, 0.9612, -0.2235]) { $0.target = SCNVector3(4, 0, 0); $0.rollAroundTarget(10) }
  near("level again", [0, 3, 10], up: [0, 0.9578, -0.2873]) { $0.rollAroundTarget(10); $0.clearRoll() }
  near("away", [0, 8.7470, 29.1565]) { $0.dolly(toTarget: 20) }
  near("away from another target", [-0.3578, 3.2683, 10.8944]) { $0.target = SCNVector3(4, 0, 0); $0.dolly(toTarget: 1) }
}

/// Passes of an app's own. The scene: a red square on the left (category 2) and a green one on the right, over blue.
@MainActor func techniques(_ device: any MTLDevice) {
  let code = """
  #include <metal_stdlib>
  using namespace metal;
  #include <SceneKit/scn_metal>
  struct In { float4 position [[attribute(SCNVertexSemanticPosition)]]; };
  struct Node { float4x4 modelViewProjectionTransform; };
  struct Out { float4 position [[position]]; float2 uv; };
  struct Inputs { float3 tint; float amount; };
  vertex Out whole(In in [[stage_in]]) { Out o; o.position = in.position; o.uv = float2((in.position.x + 1) * 0.5, 1 - (in.position.y + 1) * 0.5); return o; }
  vertex Out placed(In in [[stage_in]], constant Node& scn_node [[buffer(0)]]) { Out o; o.position = scn_node.modelViewProjectionTransform * float4(in.position.xyz, 1); o.uv = 0; return o; }
  constexpr sampler s(filter::nearest);
  fragment half4 turned(Out in [[stage_in]], texture2d<float> photo [[texture(0)]]) { return half4(photo.sample(s, in.uv).gbra); }
  fragment half4 white(Out in [[stage_in]]) { return half4(1); }
  fragment half4 less(Out in [[stage_in]], texture2d<float> photo [[texture(0)]]) { return half4(photo.sample(s, in.uv) * float4(0, 1, 1, 1)); }
  fragment half4 tinted(Out in [[stage_in]], texture2d<float> photo [[texture(0)]], texture2d<float> mask [[texture(1)]], constant Inputs& inputs [[buffer(0)]]) {
    float m = mask.sample(s, in.uv).g; return half4(half3(mix(photo.sample(s, in.uv).rgb, inputs.tint * inputs.amount, m)), 1); }
  fragment half4 deep(Out in [[stage_in]], depth2d<float> depths [[texture(0)]]) { float d = depths.sample(s, in.uv); return half4(d < 1 ? 1 : 0, 0, 0, 1); }
  """
  let library = try! device.makeLibrary(source: code, options: nil)
  func draw(_ t: SCNTechnique?, onCamera: Bool = false, _ change: (SCNNode) -> Void = { _ in }, samples: SCNAntialiasingMode = .none, _ size: Int = 64) -> (Int, Int) -> [Int] {
    t?.library = library
    let scene = SCNScene(), eye = SCNNode(), lens = SCNCamera(); lens.usesOrthographicProjection = true; lens.orthographicScale = 1; eye.camera = lens; eye.position = SCNVector3(0, 0, 5); scene.rootNode.addChildNode(eye); scene.background.contents = UIColor.blue
    for (x, color, mask, name) in [(-0.5, UIColor.red, 2, "left"), (0.5, .green, 4, "right")] {
      let plane = SCNPlane(width: 0.6, height: 0.6); plane.firstMaterial!.lightingModel = .constant; plane.firstMaterial!.diffuse.contents = color
      let n = SCNNode(geometry: plane); n.position.x = Float(x); n.categoryBitMask = mask; n.name = name; scene.rootNode.addChildNode(n)
    }
    change(scene.rootNode)
    let r = SCNRenderer(device: device, options: nil); r.scene = scene; r.pointOfView = eye; if onCamera { lens.technique = t } else { r.technique = t }
    let image = r.snapshot(atTime: 0, with: CGSize(width: size, height: size), antialiasingMode: samples).cgImage!; var bytes = [UInt8](repeating: 0, count: size * size * 4)
    CGContext(data: &bytes, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    return { x, y in (0..<3).map { Int(bytes[(y * size + x) * 4 + $0]) } }
  }
  func quad(_ f: String, _ inputs: [String: Any], _ to: String = "COLOR", _ more: [String: Any] = [:]) -> [String: Any] {
    ["draw": "DRAW_QUAD", "program": "none", "metalVertexShader": "whole", "metalFragmentShader": f, "inputs": inputs, "outputs": ["color": to]].merging(more) { $1 }
  }
  func masked(_ more: [String: Any]) -> [String: Any] { ["draw": "DRAW_SCENE", "metalVertexShader": "placed", "metalFragmentShader": "white", "outputs": ["color": "MASK"]].merging(more) { $1 } }
  let red = [255, 0, 0], green = [0, 255, 0], blue = [0, 0, 255], black = [0, 0, 0], white = [255, 255, 255]
  func three(_ at: (Int, Int) -> [Int]) -> [[Int]] { [at(16, 32), at(48, 32), at(32, 4)] }

  let turn = SCNTechnique(dictionary: ["passes": ["turn": quad("turned", ["photo": "COLOR"])], "sequence": ["turn"]])!
  for (samples, onCamera) in [(SCNAntialiasingMode.none, false), (.multisampling4X, false), (.none, true)] { let at = draw(turn, onCamera: onCamera, samples: samples); check(three(at) == [blue, red, green], "a pass over the picture \(three(at)) \(onCamera)") }
  var at = draw(SCNTechnique(bySequencingTechniques: [turn, turn])); check(three(at) == [green, blue, red], "two in a row \(three(at))")
  at = draw(turn.copy() as? SCNTechnique); check(three(at) == [blue, red, green], "a copy \(three(at))")

  let target: [String: Any] = ["MASK": ["type": "color", "size": "32x32"]], symbols: [String: Any] = ["tintSymbol": ["type": "vec3"], "amountSymbol": ["type": "float"]]
  let tint = SCNTechnique(dictionary: ["passes": ["mask": masked(["includeCategoryMask": 2]), "mix": quad("tinted", ["photo": "COLOR", "mask": "MASK", "tint": "tintSymbol", "amount": "amountSymbol"])], "sequence": ["mask", "mix"], "targets": target, "symbols": symbols])!
  tint.setValue(NSValue(scnVector3: SCNVector3(1, 0, 1)), forKeyPath: "tintSymbol"); tint.setObject(NSNumber(value: 1), forKeyedSubscript: "amountSymbol")
  at = draw(tint); check(three(at) == [[255, 0, 255], green, blue], "a mask of some nodes, and values for symbols \(three(at))")
  let other = SCNTechnique(dictionary: ["passes": ["mask": masked(["draw": "DRAW_NODE", "node": "right"]), "mix": quad("tinted", ["photo": "COLOR", "mask": ["target": "MASK"], "tint": "tintSymbol", "amount": "amountSymbol"])], "sequence": ["mask", "mix"], "targets": target, "symbols": symbols])!
  other["tintSymbol"] = SCNVector3(1, 1, 1); other["amountSymbol"] = 1.0; at = draw(other); check(three(at) == [red, white, blue], "one node \(three(at))")

  // SceneKit's materials into a picture of the app's, which the last pass enlarges
  func scene(_ states: [String: Any], _ more: [String: Any] = [:]) -> SCNTechnique? {
    SCNTechnique(dictionary: ["passes": ["scene": ["draw": "DRAW_SCENE", "outputs": ["color": "small"], "colorStates": states].merging(more) { $1 }, "show": quad("turned", ["photo": "small"])], "sequence": ["scene", "show"], "targets": ["small": ["type": "color", "size": "8x8"]]])
  }
  at = draw(scene(["clear": true, "clearColor": "sceneBackground"])); check(three(at) == [blue, red, green], "the scene, small \(three(at))")
  at = draw(scene(["clear": true, "clearColor": "1.0 1.0 0.0 1.0"], ["excludeCategoryMask": 4])); check(three(at) == [blue, [255, 0, 255], [255, 0, 255]], "another background, without one node \(three(at))")
  // Reading and writing the same picture
  let same = SCNTechnique(dictionary: ["passes": ["mask": masked([:]), "less": quad("less", ["photo": "MASK"], "MASK"), "show": quad("turned", ["photo": "MASK"])], "sequence": ["mask", "less", "show"], "targets": target])
  at = draw(same); check(three(at) == [[255, 255, 0], [255, 255, 0], black], "a pass reads what it replaces \(three(at))")
  // Adding, in a part of the picture
  let part = SCNTechnique(dictionary: ["passes": ["add": quad("white", [:], "COLOR", ["viewport": "0 0 32 64", "blendStates": ["enable": true, "colorSrc": "dstColor", "colorDst": "one"]])], "sequence": ["add"]])
  at = draw(part); check(three(at) == [red, green, blue], "mixing \(three(at))")
  at = draw(SCNTechnique(dictionary: ["passes": ["a": quad("white", [:], "COLOR", ["viewport": "0 0 32 64"])], "sequence": ["a"]])); check(three(at) == [white, green, blue], "a part of the picture \(three(at))")
  // A stencil: where the left one is, the sheet isn't drawn.
  let stencil = SCNTechnique(dictionary: ["passes": [
    "write": masked(["includeCategoryMask": 2, "outputs": ["color": "MASK", "stencil": "S"], "stencilStates": ["clear": true, "enable": true, "behavior": ["pass": "replace", "referenceValue": 1, "function": "always"]]]),
    "read": quad("white", [:], "COLOR", ["outputs": ["color": "COLOR", "stencil": "S"], "colorStates": ["clear": false], "stencilStates": ["enable": true, "behavior": ["function": "notEqual", "referenceValue": 1]]])],
    "sequence": ["write", "read"], "targets": ["MASK": ["type": "color"], "S": ["type": "stencil"]]])
  at = draw(stencil); check(three(at) == [red, white, white], "a stencil \(three(at))")
  for samples in [SCNAntialiasingMode.none, .multisampling4X] { at = draw(SCNTechnique(dictionary: ["passes": ["deep": quad("deep", ["depths": "DEPTH"])], "sequence": ["deep"]]), samples: samples); check(three(at) == [red, red, black], "the depths \(three(at))") }
  check(SCNTechnique(dictionary: ["passes": [:] as [String: Any], "sequence": ["missing"]]) == nil, "a technique without its pass")
  at = draw(nil); check(three(at) == [red, green, blue], "without one \(three(at))")
  // Filters of a node: on its own picture, not on what is behind or beside it. What is nearer still covers it.
  for samples in [SCNAntialiasingMode.none, .multisampling4X] {
    at = draw(nil, { root in
      let left = root.childNode(withName: "left", recursively: false)!; left.filters = [CIFilter(name: "CIColorInvert")!]; check((left.clone() as SCNNode).filters?.count == 1, "a clone keeps the filters")
      let front = SCNNode(geometry: SCNPlane(width: 0.2, height: 0.6)); front.geometry!.firstMaterial!.lightingModel = .constant; front.geometry!.firstMaterial!.diffuse.contents = UIColor.white; front.position = SCNVector3(-0.7, 0, 1); root.addChildNode(front)
    }, samples: samples)
    check(three(at) == [[0, 255, 255], green, blue] && at(9, 32) == white, "a filter \(three(at)) \(at(9, 32))")
  }
  at = draw(nil, { $0.childNode(withName: "left", recursively: false)!.filters = [CIFilter(name: "CIGaussianBlur", parameters: ["inputRadius": 4])!] }); let edge = at(6, 32); check(edge[0] > 20 && edge[2] > 100 && at(48, 32) == green, "a blur reaches beyond the node \(edge)")
  // OpenGL's names in a modifier
  at = draw(nil, { $0.childNode(withName: "left", recursively: false)!.geometry!.firstMaterial!.shaderModifiers = [.fragment: "vec2 uv = gl_FragCoord.xy * u_inverseResolution.xy; _output.color = vec4(uv.x < 0.25 ? 1.0 : 0.0, 1.0, 0.0, 1.0);"] })
  check(at(10, 32) == [255, 255, 0] && at(22, 32) == green, "places on the screen \(at(10, 32)) \(at(22, 32))")
}
