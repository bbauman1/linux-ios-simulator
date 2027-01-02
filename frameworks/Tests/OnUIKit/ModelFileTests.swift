import ModelIO
import SceneKit
import UIKit

/// Models of Fixtures/usd (see make.py there) in SceneKit
@main struct Main {
  @MainActor static func main() {
    if let paths = ProcessInfo.processInfo.environment["MODELS"] { look(paths.split(separator: " ").map(String.init)); return }
    let url = URL(fileURLWithPath: "Tests/Fixtures/usd/world.usdz"); guard let scene = try? SCNScene(url: url), let sheet = scene.rootNode.childNode(withName: "Sheet", recursively: true), let mover = scene.rootNode.childNode(withName: "Mover", recursively: true), let g = sheet.geometry else { check(false, "the file can't be opened"); finish("Models in SceneKit") }
    same(scene.rootNode.childNodes.map { $0.name ?? "" }, ["World"], "first thing"); same((scene.attribute(forKey: SCNScene.Attribute.upAxis.rawValue) as? NSValue)?.scnVector3Value.z, 1, "axis"); same(g.elementCount, 2, "parts"); same(g.materials.map { $0.name ?? "" }, ["Blue", "Checks"], "materials")
    same(g.materials[0].lightingModel, .physicallyBased, "light"); same(g.materials[0].transparency, 0.5, "half clear"); same((g.materials[0].metalness.contents as? NSNumber)?.floatValue, 1, "metal"); same((g.materials[1].diffuse.contents as? URL)?.lastPathComponent.hasPrefix("world.usdz"), true, "a picture in the file: \(String(describing: g.materials[1].diffuse.contents))"); same(g.materials[1].diffuse.wrapS, .mirror, "past its edge")
    same(mover.animationKeys.count, 1, "movement"); check(scene.rootNode.childNode(withName: "Two", recursively: true)?.childNodes.first?.geometry != nil, "the referred ball")
    let still = try? SCNScene(url: url, options: [.animationImportPolicy: SCNSceneSource.AnimationImportPolicy.doNotPlay, .convertToYUp: true, .convertUnitsToMeters: 1]), top = still?.rootNode.childNodes.first; same(still?.rootNode.childNode(withName: "Mover", recursively: true)?.animationKeys.count, 0, "without movement")
    let up = top.map { $0.simdConvertVector([0, 0, 1], to: nil) } ?? .zero; check(simd_length(up - [0, 0.5, 0]) < 1e-3, "turned and sized: \(up)")
    let source = SCNSceneSource(url: url); check(source?.entryWithIdentifier("/World/Sheet", withClass: SCNNode.self)?.geometry != nil, "an entry by its path"); let data = (try? Data(contentsOf: url)).flatMap { try? SCNSceneSource(data: $0)?.scene(options: nil) }; same(data?.rootNode.childNodes.first?.name, "World", "from bytes")

    // By way of Model I/O
    let asset = MDLAsset(url: url); asset.loadTextures(); let other = SCNScene(mdlAsset: asset), m = other.rootNode.childNode(withName: "Sheet", recursively: true)?.geometry; same(m?.elementCount, 2, "parts by Model I/O"); check(m?.materials.last?.diffuse.contents is MDLTexture, "a texture by Model I/O: \(String(describing: m?.materials.last?.diffuse.contents))")
    // An axis set with an angle of 0 stays, so that the angle can follow.
    let n = SCNNode(); n.rotation.y = 1; n.rotation.w += .pi / 2; check(simd_length(n.simdConvertVector([0, 0, 1], to: nil) - [1, 0, 0]) < 1e-5, "axis first, then angle"); n.eulerAngles.x = 0; n.simdOrientation = simd_quatf(angle: 1, axis: [1, 0, 0]); check(abs(n.rotation.w - 1) < 1e-5 && n.rotation.x > 0.99, "turned another way: \(n.rotation)")
    // The picture shows both halves of the sheet.
    let r = SCNRenderer(device: nil, options: nil); r.scene = scene; r.autoenablesDefaultLighting = true; let eye = SCNNode(); eye.camera = SCNCamera(); eye.camera!.zFar = 500; eye.position = SCNVector3(24, 24, 90); scene.rootNode.addChildNode(eye); r.pointOfView = eye
    let image = r.snapshot(atTime: 0, with: CGSize(width: 100, height: 100), antialiasingMode: .none); if let to = ProcessInfo.processInfo.environment["PICTURES"] { try? image.pngData()?.write(to: URL(fileURLWithPath: "\(to)/sheet.png")) }
    var b = [UInt8](repeating: 0, count: 40_000); if let c = image.cgImage { b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: 100, height: 100, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: 100, height: 100)) } }
    func count(_ xs: Range<Int>, _ f: (Int, Int, Int) -> Bool) -> Int { (0..<100).reduce(0) { n, y in n + xs.filter { x in let p = (y * 100 + x) * 4; return f(Int(b[p]), Int(b[p + 1]), Int(b[p + 2])) }.count } }
    check(count(50..<100) { $0 > $2 + 15 && $0 > 100 } > 300, "the red and blue squares at the right"); check(count(0..<48) { $0 > $2 + 15 } == 0, "the blue at the left"); finish("Models in SceneKit")
  }
  /// Pictures of real files, to look at
  @MainActor static func look(_ paths: [String]) {
    for path in paths {
      let url = URL(fileURLWithPath: path), scene = ProcessInfo.processInfo.environment["MDL"] != nil ? SCNScene(mdlAsset: MDLAsset(url: url)) : try! SCNScene(url: url), r = SCNRenderer(device: nil, options: nil); r.scene = scene; r.autoenablesDefaultLighting = true; let box = scene.rootNode.boundingSphere
      let eye = SCNNode(); eye.camera = SCNCamera(); eye.camera!.zNear = Double(box.radius) / 100; eye.camera!.zFar = Double(box.radius) * 10; scene.rootNode.addChildNode(eye); let up = (scene.attribute(forKey: SCNScene.Attribute.upAxis.rawValue) as? NSValue)?.scnVector3Value.z == 1
      eye.simdPosition = SIMD3(box.center) + (up ? SIMD3(0.5, -1.8, 0.4) : SIMD3(0.5, 0.4, 1.8)) * box.radius * 1.3; eye.look(at: box.center, up: up ? SCNVector3(0, 0, 1) : SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1)); r.pointOfView = eye
      for i in 0..<3 { Thread.sleep(forTimeInterval: 0.3); let image = r.snapshot(atTime: CACurrentMediaTime(), with: CGSize(width: 400, height: 500), antialiasingMode: .multisampling4X); try! image.pngData()!.write(to: URL(fileURLWithPath: "/tmp/t/s-usd\(i).png")) }
    }
  }
}
