import RealityKit
import UIKit

let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

/// The colors of a picture that aren't the black background: how many points, their middle, and their mean color
func bright(_ image: UIImage) -> (count: Int, x: Double, y: Double, color: SIMD3<Double>) {
  let i = image.cgImage!, w = 100, h = 100; var p = [UInt8](repeating: 0, count: w * h * 4)
  let c = CGContext(data: &p, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h)); var n = 0, x = 0.0, y = 0.0, sum = SIMD3<Double>.zero
  for j in 0..<w * h { let v = SIMD3(Double(p[j * 4]), Double(p[j * 4 + 1]), Double(p[j * 4 + 2])); if v.max() > 40 { n += 1; x += Double(j % w); y += Double(j / w); sum += v } }
  let m = Double(max(n, 1)); return (n, x / m, y / m, sum / m)
}

@main struct RealityParticleTests {
  @MainActor static func main() {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 200)), view = ARView(frame: window.bounds, cameraMode: .nonAR); window.addSubview(view); window.isHidden = false; clock(1.0 / 60)
    view.environment.background = .color(.black)
    let anchor = AnchorEntity(world: .zero), place = Entity(); anchor.addChild(place); view.scene.addAnchor(anchor)
    func after(_ seconds: Double, _ name: String = "") -> (count: Int, x: Double, y: Double, color: SIMD3<Double>) {
      for _ in 0..<Int(seconds * 60) { clock(1.0 / 60); RunLoop.main.run(until: Date()) }
      let image = view._picture(); if !name.isEmpty, let to = ProcessInfo.processInfo.environment["PICTURES"] { try? image.pngData()?.write(to: URL(fileURLWithPath: "\(to)/particles-\(name).png")) }
      return bright(image)
    }
    same(after(0.1).count, 0, "nothing yet")

    // Up from one point
    var one = ParticleEmitterComponent(); one.emitterShape = .point; one.birthDirection = .local; one.speed = 0.8
    one.mainEmitter.size = 0.08; one.mainEmitter.sizeMultiplierAtEndOfLifespan = 1; one.mainEmitter.color = .constant(.single(.red)); one.mainEmitter.opacityCurve = .constant; one.mainEmitter.lifeSpanVariation = 0
    place.components.set(one); var seen = after(0.9, "up")
    check(seen.count > 30 && seen.color.x > 100 && seen.color.z < 30, "red: \(seen)"); check(seen.y < 45, "goes up: \(seen.y)"); check(abs(seen.x - 50) < 4, "straight: \(seen.x)")
    // Changes while it runs
    one.mainEmitter.color = .constant(.single(.blue)); one.emissionDirection = [0, -1, 0]; place.components.set(one); seen = after(1.2)
    check(seen.color.z > 100 && seen.color.x < 30, "now blue: \(seen.color)"); check(seen.y > 55, "now down: \(seen.y)")
    one.mainEmitter.color = .evolving(start: .single(.green), end: .single(.red)); one.emissionDirection = [0, 1, 0]; place.components.set(one); seen = after(1.2, "evolving")
    check(seen.color.x > 40 && seen.color.y > 40 && seen.color.z < 30, "from green to red: \(seen.color)")
    // Stops and starts
    one.isEmitting = false; place.components.set(one); same(after(1.3).count, 0, "the last ones are gone")
    one.burstCount = 60; one.birthDirection = .normal; one.burst(); place.components.set(one); seen = after(0.4, "burst"); check(seen.count > 50, "a burst: \(seen.count)"); same(after(1.2).count, 0, "only one")
    one.isEmitting = true; one.simulationState = .pause; place.components.set(one); let still = after(0.2).count; same(after(0.5).count, still, "paused")
    one.simulationState = .play; place.components.set(one); check(after(0.6).count > still + 20, "goes on"); one.simulationState = .stop; place.components.set(one); same(after(0.1).count, 0, "stopped")
    one.simulationState = .play; place.components.set(one); check(after(0.5).count > 20, "again"); place.components.remove(ParticleEmitterComponent.self); same(after(0.1).count, 0, "removed")
    // Once
    one = .init(); one.timing = .once(emit: .init(duration: 0.2)); one.mainEmitter.size = 0.05; place.components.set(one); check(after(0.3).count > 5, "once"); same(after(1.5).count, 0, "and over")
    one.restart(); place.components.set(one); check(after(0.3).count > 5, "restarted")

    for (name, preset, wait) in [("rain", ParticleEmitterComponent.Presets.rain, 1.0), ("snow", .Presets.snow, 3), ("fireworks", .Presets.fireworks, 2.2), ("impact", .Presets.impact, 0.3), ("magic", .Presets.magic, 1), ("sparks", .Presets.sparks, 0.8)] {
      place.components.remove(ParticleEmitterComponent.self); place.position = name == "rain" || name == "snow" ? [0, 1.2, 0] : name == "fireworks" ? [0, -0.9, 0] : .zero; place.components.set(preset)
      let count = after(wait, name).count; check(count > 10, "\(name): \(count)")
    }
    finish("Particles in RealityKit")
  }
}
