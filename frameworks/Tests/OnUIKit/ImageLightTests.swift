import RealityKit
import UIKit

func middle(_ image: UIImage?) -> [Int] {
  guard let i = image?.cgImage else { return [] }
  var p = [UInt8](repeating: 0, count: 4)
  let c = CGContext(data: &p, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(i, in: CGRect(x: -i.width / 2, y: -i.height / 2, width: i.width, height: i.height))
  return p.prefix(3).map(Int.init)
}
func sky(_ color: UIColor) -> CGImage {
  UIGraphicsImageRenderer(size: CGSize(width: 32, height: 16)).image { color.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 32, height: 16)) }.cgImage!
}

@main struct ImageLightTests {
  static func main() async throws {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), view = ARView(frame: window.bounds, cameraMode: .nonAR)
    window.addSubview(view); window.isHidden = false; window.layoutIfNeeded()
    view.environment.background = .color(.black)
    let anchor = AnchorEntity(world: .zero), ball = ModelEntity(mesh: .generateSphere(radius: 0.5), materials: [SimpleMaterial(color: .white, roughness: 1, isMetallic: false)])
    anchor.addChild(ball); view.scene.addAnchor(anchor)
    let shot = { middle(view._picture()) }
    let plain = shot()
    check(abs(plain[0] - plain[2]) < 12, "gray at first: \(plain)")

    let lamp = Entity(), red = try await EnvironmentResource(equirectangular: sky(.red)), blue = try await EnvironmentResource(equirectangular: sky(.blue))
    lamp.components.set(ImageBasedLightComponent(source: .single(red))); anchor.addChild(lamp)
    same(shot(), plain, "without a receiver it lights nothing")
    ball.components.set(ImageBasedLightReceiverComponent(imageBasedLight: lamp))
    let lit = shot(); check(lit[0] > lit[2] + 60, "red: \(lit)")
    lamp.components[ImageBasedLightComponent.self]?.intensityExponent = -2
    let dim = shot(); check(dim[0] < lit[0] - 20, "less light: \(dim), \(lit)")
    lamp.components.set(ImageBasedLightComponent(source: .blend(red, blue, 0.8)))
    let cold = shot(); check(cold[2] > cold[0] + 60, "blue: \(cold)")
    lamp.isEnabled = false; same(shot(), plain, "off")
    lamp.isEnabled = true; ball.components.remove(ImageBasedLightReceiverComponent.self); same(shot(), plain, "no receiver any more")

    // Parts of entities that only hold their values
    ball.components.set(GroundingShadowComponent(castsShadow: true)); same(ball.components[GroundingShadowComponent.self]?.castsShadow, true, "kept")
    same(try MeshResource.generateBox(size: 1).lowLevelMesh == nil, true, "no low level mesh")
    finish("Image light")
  }
}
