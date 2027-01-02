import ModelIO
import SceneKit
import UIKit

// Shapes, materials and trees from SceneKit to Model I/O and back
@main struct ModelConversionTests {
  @MainActor static func main() throws {
    let box = SCNBox(width: 2, height: 4, length: 6, chamferRadius: 0); box.name = "box"
    let red = SCNMaterial(); red.name = "red"; red.lightingModel = .physicallyBased; red.diffuse.contents = UIColor.red; red.metalness.contents = 0.25; red.isDoubleSided = true; box.materials = [red]
    let mesh = MDLMesh(scnGeometry: box); same(mesh.name, "box", "name"); same(mesh.vertexCount, box.sources(for: .vertex)[0].vectorCount, "corners")
    same(mesh.boundingBox.maxBounds, SIMD3(1, 2, 3), "size"); same(mesh.submeshes?.count, box.elements.count, "parts")
    let m = (mesh.submeshes?.firstObject as? MDLSubmesh)?.material
    check(m?.scatteringFunction is MDLPhysicallyPlausibleScatteringFunction && m?.name == "red" && m?.materialFace == .doubleSided, "material")
    same(m?.property(with: .baseColor)?.color?.components, [1, 0, 0, 1], "its color"); same(m?.property(with: .metallic)?.floatValue, 0.25, "how metallic")

    let back = SCNGeometry(mdlMesh: mesh); same(back.boundingBox.max.y, 2, "back again"); same(back.elements.map(\.primitiveCount).reduce(0, +), 12, "triangles")
    same(back.sources(for: .normal).count, 1, "normals"); same(back.firstMaterial?.lightingModel, .physicallyBased, "lighting"); check(back.firstMaterial?.isDoubleSided == true, "both sides")
    same((back.firstMaterial?.diffuse.contents as? UIColor)?.cgColor.components, [1, 0, 0, 1], "color back"); same((back.firstMaterial?.metalness.contents as? NSNumber)?.floatValue, 0.25, "metal back")
    // Places on pictures are turned over and back
    let plane = SCNGeometry(sources: [SCNGeometrySource(vertices: [SCNVector3(0, 0, 0), SCNVector3(1, 0, 0), SCNVector3(0, 1, 0)]), SCNGeometrySource(textureCoordinates: [CGPoint(x: 0, y: 1), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 0.25)])], elements: [SCNGeometryElement(indices: [UInt16(0), 1, 2], primitiveType: .triangles)])
    let flat = MDLMesh(scnGeometry: plane), places = flat.vertexAttributeData(forAttributeNamed: MDLVertexAttributeTextureCoordinate, as: .float2)!
    same(places.dataStart.loadUnaligned(fromByteOffset: places.stride * 2 + 4, as: Float.self), 0.75, "from the bottom")
    let again = SCNGeometry(mdlMesh: flat).sources(for: .texcoord)[0]
    same(again.data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: again.dataOffset + again.dataStride * 2 + 4, as: Float.self) }, 0.25, "from the top")

    // A tree
    let scene = SCNScene(), arm = SCNNode(), hand = SCNNode(geometry: box), lamp = SCNNode(), eye = SCNNode()
    arm.name = "arm"; arm.simdPosition = SIMD3(1, 2, 3); hand.name = "hand"; hand.simdScale = SIMD3(repeating: 2); hand.isHidden = true; arm.addChildNode(hand); scene.rootNode.addChildNode(arm)
    lamp.light = SCNLight(); lamp.light!.type = .spot; lamp.light!.intensity = 500; lamp.light!.spotOuterAngle = 30; scene.rootNode.addChildNode(lamp)
    eye.camera = SCNCamera(); eye.camera!.fieldOfView = 40; eye.camera!.zFar = 9; scene.rootNode.addChildNode(eye)
    let asset = MDLAsset(scnScene: scene); same(asset.count, 3, "at the top"); check(asset.object(atPath: "/arm/hand") is MDLMesh, "a mesh in the tree"); check(asset.object(at: 1) is MDLLight && asset.object(at: 2) is MDLCamera, "a light and a camera")
    let copy = SCNScene(mdlAsset: asset), found = copy.rootNode.childNode(withName: "hand", recursively: true)
    same(found?.parent?.simdPosition, SIMD3(1, 2, 3), "place"); same(found?.simdScale.x, 2, "scale"); same(found?.isHidden, true, "hidden"); check(found?.geometry != nil, "shape")
    let light = copy.rootNode.childNodes[1].light, camera = copy.rootNode.childNodes[2].camera
    check(light?.type == .spot && light?.intensity == 500 && light?.spotOuterAngle == 30, "light"); check(abs((camera?.fieldOfView ?? 0) - 40) < 1e-3 && camera?.zFar == 9, "camera")
    same(SCNNode(mdlObject: MDLObject(scnNode: arm)).childNodes.count, 1, "one object"); check(SCNNode(mdlObject: MDLObject(scnNode: hand)).childNodes.first?.geometry != nil, "its shape")

    // Files
    let folder = FileManager.default.temporaryDirectory, file = folder.appendingPathComponent("tree-\(getpid()).obj"); defer { try? FileManager.default.removeItem(at: file) }
    hand.isHidden = false; var steps: [Float] = []
    check(scene.write(to: file, options: nil, delegate: nil) { p, _, _ in steps.append(p) } && steps == [0, 1], "written"); let read = SCNScene(mdlAsset: MDLAsset(url: file)).rootNode.childNodes.first?.geometry
    same(read?.boundingBox.max.z, 9, "read: moved and scaled")
    var failed = false; check(!scene.write(to: folder.appendingPathComponent("x.usdz"), options: nil, delegate: nil) { _, e, _ in if e != nil { failed = true } } && failed, "what it can't write")
    finish("Model conversion")
  }
}
