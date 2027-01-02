import RealityKit
import UIKit

func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ what: String, _ off: Float = 2e-3, line: Int = #line) { check(simd_length(a - b) <= off, "\(what): \(a), not \(b)", line: line) }
/// A toy in centimeters, with z up: a box that rises, and a leg that bends at its knee and has a shape that makes it wider
let toy = """
#usda 1.0
(
    defaultPrim = "Toy"
    metersPerUnit = 0.01
    upAxis = "Z"
    startTimeCode = 0
    endTimeCode = 24
    timeCodesPerSecond = 24
)
def Xform "Toy"
{
    def Xform "Lid"
    {
        double3 xformOp:translate.timeSamples = { 0: (300, 0, 0), 24: (300, 0, 100) }
        uniform token[] xformOpOrder = ["xformOp:translate"]
        def Cube "Box"
        {
            double size = 100
            rel material:binding = </Toy/Looks/Red>
        }
    }
    def SkelRoot "Body"
    {
        def Skeleton "Bones"
        {
            uniform token[] joints = ["hip", "hip/knee"]
            uniform matrix4d[] bindTransforms = [((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1)), ((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,100,1))]
            uniform matrix4d[] restTransforms = [((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,0,1)), ((1,0,0,0),(0,1,0,0),(0,0,1,0),(0,0,100,1))]
            rel skel:animationSource = </Toy/Body/Bend>
        }
        def Mesh "Leg" ( prepend apiSchemas = ["SkelBindingAPI"] )
        {
            int[] faceVertexCounts = [4, 4]
            int[] faceVertexIndices = [0, 1, 3, 2, 2, 3, 5, 4]
            point3f[] points = [(0,0,0), (20,0,0), (0,0,100), (20,0,100), (0,0,200), (20,0,200)]
            uniform bool doubleSided = 1
            uniform token subdivisionScheme = "none"
            color3f[] primvars:displayColor = [(0, 0, 1)]
            int[] primvars:skel:jointIndices = [0, 0, 0, 0, 1, 1] ( elementSize = 1
                interpolation = "vertex" )
            float[] primvars:skel:jointWeights = [1, 1, 1, 1, 1, 1] ( elementSize = 1
                interpolation = "vertex" )
            rel skel:skeleton = </Toy/Body/Bones>
            uniform token[] skel:blendShapes = ["wide"]
            rel skel:blendShapeTargets = </Toy/Body/Leg/wide>
            def BlendShape "wide"
            {
                uniform vector3f[] offsets = [(20,0,0)]
                uniform int[] pointIndices = [5]
            }
        }
        def SkelAnimation "Bend"
        {
            uniform token[] joints = ["hip", "hip/knee"]
            float3[] translations = [(0,0,0), (0,0,100)]
            quatf[] rotations.timeSamples = { 0: [(1,0,0,0), (1,0,0,0)], 24: [(1,0,0,0), (0.70710677,0.70710677,0,0)] }
            half3[] scales = [(1,1,1), (1,1,1)]
            uniform token[] blendShapes = ["wide"]
            float[] blendShapeWeights.timeSamples = { 0: [0], 24: [1] }
        }
    }
    def Scope "Looks"
    {
        def Material "Red"
        {
            token outputs:surface.connect = </Toy/Looks/Red/Surface.outputs:surface>
            def Shader "Surface"
            {
                uniform token info:id = "UsdPreviewSurface"
                color3f inputs:diffuseColor = (1, 0, 0)
                float inputs:roughness = 0.3
                float inputs:metallic = 1
                token outputs:surface
            }
        }
    }
}
"""

@main struct RealityModelTests {
  static func main() async throws {
    if let paths = ProcessInfo.processInfo.environment["MODELS"] { try await look(paths.split(separator: " ").map(String.init)); return }
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); let url = folder.appendingPathComponent("toy.usda"); try toy.write(to: url, atomically: true, encoding: .utf8)

    // The tree, in meters with y up
    let e = try Entity.load(contentsOf: url); guard let top = e.children.first, let lid = e.findEntity(named: "Lid"), let box = e.findEntity(named: "Box") as? ModelEntity, let leg = e.findEntity(named: "Leg") as? ModelEntity else { check(false, "things are missing: \(e)"); finish("RealityKit models"); return }
    same(top.name, "Toy", "the first thing"); same(top.children.map(\.name), ["Lid", "Body"], "what it holds"); near(lid.position(relativeTo: nil), [3, 0, 0], "the lid"); near(e.visualBounds(relativeTo: nil).max, [3.5, 2, 0.5], "bounds"); near(e.visualBounds(relativeTo: nil).min, [0, -0.5, -0.5], "bounds")
    let red = box.model?.materials.first as? PhysicallyBasedMaterial; same(red?.name, "Red", "material"); same(red?.metallic.scale, 1, "metal"); same(red?.roughness.scale, 0.3, "roughness"); near(box.model!.mesh.bounds.extents, [100, 100, 100], "the box in its own units")
    // Joints
    same(leg.jointNames, ["hip", "hip/knee"], "joints"); near(leg.jointTransforms[1].translation, [0, 0, 100], "the knee"); same(leg.blendWeightNames, [["wide"]], "shapes"); same(leg.blendWeights, [[0]], "weights")
    let c = leg.model!.mesh.contents; same(c.skeletons.count, 1, "skeletons"); same(c.models[0].parts[0].skeletonID, c.skeletons[0].id, "skeleton of the part"); same(c.models[0].parts[0].jointInfluences?.influencesPerVertex, 4, "influences"); same(c.models[0].parts[0].blendShapeNames, ["wide"], "shapes of the part")
    same(leg.components[SkeletalPosesComponent.self]?.poses.default?.jointNames, ["hip", "hip/knee"], "poses")
    leg.jointTransforms[1].translation.x = 5; same(leg.components[SkeletalPosesComponent.self]?.poses.default?["hip/knee"]?.translation.x, 5, "poses follow"); leg.jointTransforms[1].translation.x = 0
    leg.components[SkeletalPosesComponent.self]!.poses.default!["hip/knee"] = Transform(translation: [0, 0, 90]); near(leg.jointTransforms[1].translation, [0, 0, 90], "a pose sets joints"); leg.jointTransforms[1].translation.z = 100
    // Movement
    same(e.availableAnimations.count, 1, "animations"); let clip = e.availableAnimations[0], half = simd_quatf(angle: .pi / 4, axis: [1, 0, 0]); let play = e.playAnimation(clip, startsPaused: true); same(play.duration, 1, "seconds"); play.time = 0.5
    near(lid.position(relativeTo: nil), [3, 0.5, 0], "the lid rises"); near(leg.jointTransforms[1].rotation.act([0, 0, 1]), half.act([0, 0, 1]), "the knee bends"); check(abs(leg.blendWeights[0][0] - 0.5) < 1e-3, "the shape is half on")
    // Copies have joints of their own, and share the mesh.
    let copy = e.clone(recursive: true), other = copy.findEntity(named: "Leg") as! ModelEntity; near(other.jointTransforms[1].rotation.act([0, 0, 1]), half.act([0, 0, 1]), "a copy starts in the same pose"); copy.playAnimation(clip, startsPaused: true).time = 0; near(other.jointTransforms[1].rotation.act([0, 0, 1]), [0, 0, 1], "a copy moves alone"); near(leg.jointTransforms[1].rotation.act([0, 0, 1]), half.act([0, 0, 1]), "the first stays"); check(other.model!.mesh === leg.model!.mesh, "one mesh")
    // One clip after another
    let next = e.playAnimation(clip.repeat(), transitionDuration: 0.2, startsPaused: true); check(!play.isValid, "a new clip takes over"); next.time = 1; near(lid.position(relativeTo: nil), [3, 0.5, 0], "it begins where the last one was"); next.stop()
    // Named joints
    let bend = try AnimationResource.generate(with: FromToByAnimation<JointTransforms>(jointNames: ["hip/knee"], isScaleAnimated: false, isTranslationAnimated: false, to: [Transform(scale: [2, 2, 2], rotation: simd_quatf(angle: .pi, axis: [1, 0, 0]))], duration: 2)); leg.jointTransforms = leg.model!.mesh.contents.skeletons[0].joints.map(\.restPoseTransform)
    leg.playAnimation(bend, startsPaused: true).time = 2; near(leg.jointTransforms[1].rotation.act([0, 0, 1]), [0, 0, -1], "one joint turned"); near(leg.jointTransforms[1].translation, [0, 0, 100], "its place stays"); near(leg.jointTransforms[1].scale, [1, 1, 1], "its size stays")
    var weights = BlendShapeWeightsComponent(weightsMapping: BlendShapeWeightsMapping(meshResource: leg.model!.mesh)); weights.weightSet[0].weights[0] = 0.25; leg.components.set(weights); same(leg.blendWeights, [[0.25]], "weights by name")
    // As one model
    let one = try Entity.loadModel(contentsOf: url); same(one.children.count, 0, "one model"); same(one.model?.materials.count, 2, "its materials"); near(one.visualBounds(relativeTo: nil).max, [3.5, 2, 0.5], "its bounds"); same(one.jointNames, ["/Toy/Lid", "hip", "hip/knee"], "what moves is a joint")
    one.playAnimation(one.availableAnimations[0], startsPaused: true).time = 1; near(one.jointTransforms[0].translation, [3, 1, 0], "the lid as a joint"); same(one.blendWeights, [[1]], "its shape")
    let slow = try await ModelEntity(contentsOf: url); same(slow.model?.materials.count, 2, "on another thread"); check(slow.model!.mesh === one.model!.mesh, "from the same file")
    // Made by hand
    var d = MeshResource.Contents(), part = MeshResource.Part(id: "p"); part.positions = [[0, 0, 0], [1, 0, 0], [0, 2, 0]]; part.triangleIndices = [0, 1, 2]; part.skeletonID = "s"; part.jointInfluences = .init(influences: .init([0, 0, 1].map { MeshJointInfluence(jointIndex: $0, weight: 1) }), influencesPerVertex: 1)
    d.skeletons = [MeshResource.Skeleton(id: "s", jointNames: ["a", "a/b"], inverseBindPoseMatrices: [matrix_identity_float4x4, Transform(translation: [0, -1, 0]).matrix])!]; same(d.skeletons[0].joints[1].parentIndex, 0, "a parent by name"); near(d.skeletons[0].joints[1].restPoseTransform.translation, [0, 1, 0], "rest"); d.models = [.init(id: "m", parts: [part])]
    let own = ModelEntity(mesh: try .generate(from: d)); same(own.jointNames, ["a", "a/b"], "own joints"); check(MeshResource.Skeleton(id: "x", jointNames: ["a"], inverseBindPoseMatrices: []) == nil, "counts differ")
    // What isn't there
    do { _ = try Entity.load(named: "nothing"); check(false, "a missing file") } catch { check("\(error.localizedDescription)".contains("nothing"), "names it: \(error.localizedDescription)") }
    var got: Any?; let wait = Entity.loadAsync(contentsOf: url).sink(receiveCompletion: { _ in }, receiveValue: { got = $0 }); for _ in 0..<100 where got == nil { try await Task.sleep(nanoseconds: 20_000_000) }; check(got is Entity, "loadAsync"); _ = wait

    // The picture: the leg, straight and bent
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), view = ARView(frame: window.bounds, cameraMode: .nonAR, automaticallyConfigureSession: false); window.addSubview(view); window.isHidden = false; view.environment.background = .color(.white)
    let anchor = AnchorEntity(world: .zero), show = try Entity.load(contentsOf: url); anchor.addChild(show); let eye = PerspectiveCamera(); eye.look(at: [0.2, 1, 0], from: [0.2, 1, 5], relativeTo: nil); anchor.addChild(eye); let sun = DirectionalLight(); sun.look(at: .zero, from: [0, 0, 5], relativeTo: nil); anchor.addChild(sun); view.scene.addAnchor(anchor)
    func blue() async -> Int { // rows from the top that show the leg
      let i: UIImage? = await withCheckedContinuation { go in view.snapshot(saveToHDR: false) { go.resume(returning: $0) } }; guard let g = i?.cgImage else { return -1 }; var b = [UInt8](repeating: 0, count: 200 * 200 * 4)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 200, height: 200, bitsPerComponent: 8, bytesPerRow: 800, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(g, in: CGRect(x: 0, y: 0, width: 200, height: 200)) }
      return (0..<200).filter { y in (0..<200).contains { x in let p = (y * 200 + x) * 4; return Int(b[p + 2]) > Int(b[p]) + 60 } }.count
    }
    let straight = await blue(); show.playAnimation(show.availableAnimations[0], startsPaused: true).time = 1; let bent = await blue(); check(straight > 60 && abs(Double(bent) / Double(straight) - 0.5) < 0.12, "rows of the leg: \(straight), then \(bent)"); finish("RealityKit models")
  }
  /// Pictures of real files, to look at
  static func look(_ paths: [String]) async throws {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 500)), view = ARView(frame: window.bounds, cameraMode: .nonAR, automaticallyConfigureSession: false); window.addSubview(view); window.isHidden = false; let first = try Entity.load(contentsOf: URL(fileURLWithPath: paths[0]))
    let anchor = AnchorEntity(world: .zero), b = first.visualBounds(relativeTo: nil), r = b.boundingRadius; print(first, b); anchor.addChild(first); let eye = PerspectiveCamera(); eye.look(at: b.center, from: b.center + [0.5 * r, 0.4 * r, 2.2 * r], relativeTo: nil); anchor.addChild(eye); view.scene.addAnchor(anchor)
    for (i, path) in (paths.count == 1 ? paths : Array(paths.dropFirst())).enumerated() {
      let began = Date(), e = try Entity.load(contentsOf: URL(fileURLWithPath: path)); print(path, Date().timeIntervalSince(began), e.availableAnimations.map { "\($0.name ?? "") \($0.definition.duration)" })
      if let clip = e.availableAnimations.first { let c = first.playAnimation(clip, startsPaused: true); c.time = c.duration * 0.4 }
      let image: UIImage? = await withCheckedContinuation { go in view.snapshot(saveToHDR: false) { go.resume(returning: $0) } }; try image!.pngData()!.write(to: URL(fileURLWithPath: "/tmp/t/s-real\(i).png"))
    }
  }
}
