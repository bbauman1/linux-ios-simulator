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
    check(shape.boundingBox.max.x == 0.9, "and reads it again when it changed")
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
    finish("SceneKitBufferTests")
  }
}
