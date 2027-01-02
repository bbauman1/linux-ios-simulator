import ModelIO
import SceneKit
import UIKit

@main struct Main {
  @MainActor static func main() {
    if let paths = ProcessInfo.processInfo.environment["MODELS"] {  // pictures of real files, to look at
      for path in paths.split(separator: " ").map(String.init) {
        let began = Date(); let scene = ProcessInfo.processInfo.environment["MDL"] != nil ? SCNScene(mdlAsset: MDLAsset(url: URL(fileURLWithPath: path))) : try! SCNScene(url: URL(fileURLWithPath: path)), r = SCNRenderer(device: nil, options: nil); r.scene = scene; r.autoenablesDefaultLighting = true
        print(path, Date().timeIntervalSince(began)); let box = scene.rootNode.boundingSphere; if let n = scene.rootNode.childNodes.first { n.rotation.y = 1; print(n.rotation); n.rotation.w += .pi / 2; print(n.rotation); n.rotation = SCNVector4() }; print(box, scene.rootNode.boundingBox)
        let eye = SCNNode(); eye.camera = SCNCamera(); eye.camera!.zNear = Double(box.radius) / 100; eye.camera!.zFar = Double(box.radius) * 10; scene.rootNode.addChildNode(eye); let up = (scene.attribute(forKey: SCNScene.Attribute.upAxis.rawValue) as? NSValue)?.scnVector3Value.z == 1
        eye.simdPosition = SIMD3(box.center) + (up ? SIMD3(0.5, -1.8, 0.4) : SIMD3(0.5, 0.4, 1.8)) * box.radius * 1.3; eye.look(at: box.center, up: up ? SCNVector3(0, 0, 1) : SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1)); r.pointOfView = eye
        for i in 0..<3 { Thread.sleep(forTimeInterval: 0.3); let image = r.snapshot(atTime: CACurrentMediaTime(), with: CGSize(width: 400, height: 500), antialiasingMode: .multisampling4X); try! image.pngData()!.write(to: URL(fileURLWithPath: "/tmp/t/s-usd\(i).png")) }
      }
      return
    }
  }
}
