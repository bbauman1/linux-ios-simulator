import CoreGraphics
import Foundation
import Metal
import UIKit
import simd

/// A light that colors sprites and tile maps, and lets sprites throw shadows. What it does was measured on Apple's simulator.
@preconcurrency @MainActor open class SKLightNode: SKNode {
  open var isEnabled = true, lightColor = UIColor.white, ambientColor = UIColor.black, shadowColor = UIColor(white: 0, alpha: 0.5), falloff: CGFloat = 1, categoryBitMask: UInt32 = 1
  @preconcurrency @MainActor public override init() { super.init(); Lighting.isUsed = true }
  public required init?(coder: NSCoder) { super.init(coder: coder); Lighting.isUsed = true }
  override func blank() -> SKNode { SKLightNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKLightNode else { return }
    (isEnabled, lightColor, ambientColor, shadowColor, falloff, categoryBitMask) = (other.isEnabled, other.lightColor, other.ambientColor, other.shadowColor, other.falloff, other.categoryBitMask)
  }
  override func read(_ file: SceneArchive.Object) {
    super.read(file)
    isEnabled = file.flag("_enabled") ?? true; falloff = file.number("_falloff") ?? 1; categoryBitMask = UInt32(truncatingIfNeeded: Int(file.number("_categoryBitMask") ?? 1))
    lightColor = file.color("_lightColor").map(uiColor) ?? lightColor; ambientColor = file.color("_ambientColor").map(uiColor) ?? ambientColor; shadowColor = file.color("_shadowColor").map(uiColor) ?? shadowColor
  }
  /// Its shadows lie at its own place among the nodes: over all that is drawn before it, and under the rest.
  override func draw(_ context: CGContext, alpha: CGFloat) { Lighting.shadows(self, context, alpha: alpha) }
}

@MainActor enum Lighting {
  /// Whether the app has made a light at all
  static var isUsed = false
  private struct Caster { let node: SKSpriteNode, outline: [CGPoint], z: CGFloat, order: Int }
  private static var lights: [(node: SKLightNode, z: CGFloat, order: Int)] = [], casters: [Caster] = []
  /// From the scene to the view that shows it, and the shorter side of that view. Distances are measured in it.
  private static var view = CGAffineTransform.identity, side: CGFloat = 1, reach: CGFloat = 1

  /// Lit pictures of a view are drawn coarser than the screen while they take long, and sharp again once little changes.
  static var coarse: CGFloat { isLive ? rough : 1 }
  static var spent = 0.0
  private static var rough: CGFloat = 1, isLive = false

  /// Called before a scene is drawn. Only a view that moves on is `live`; snapshots and paused views are always sharp.
  static func begin(_ scene: SKScene, _ toView: CGAffineTransform, _ size: CGSize, live: Bool = false) {
    isLive = live; lights = []; casters = []
    guard isUsed else { return }
    if live {
      if spent > 14 { rough = min(rough * 1.5, 3) } else if spent < 3 { rough = max(rough / 1.5, 1) }
      spent = 0
    }
    (view, side, reach) = (toView, max(min(size.width, size.height), 1), 8 * max(hypot(scene.frame.width, scene.frame.height), 1))
    var order = 0
    func look(_ node: SKNode, _ z: CGFloat) {
      guard !node.isHidden else { return }
      order += 1; let z = z + node.zPosition
      if let light = node as? SKLightNode, light.isEnabled { lights.append((light, z, order)) }
      if let sprite = node as? SKSpriteNode, sprite.shadowCastBitMask != 0, sprite.alpha > 0.002 { casters.append(Caster(node: sprite, outline: outline(sprite), z: z, order: order)) }
      for child in node.children { look(child, z) }
    }
    for child in scene.children { look(child, 0) }
  }
  static func lamps(_ mask: UInt32) -> [SKLightNode] { mask == 0 || lights.isEmpty ? [] : lights.filter { $0.node.categoryBitMask & mask != 0 }.map(\.node) }

  // MARK: Light

  /// The same for every pixel: a lamp a quarter of the view's shorter side above the page.
  final class Shader: SKShader {
    init(_ count: Int) {
      super.init(source: """
      void main() {
        vec4 c = texture2D(u_texture, v_tex_coord) * v_color_mix;
        vec2 at = (v_tex_coord - u_part.xy) / u_part.zw;
        vec3 n = u_turn.z > 0.0 ? texture2D(u_normal, at).xyz * 2.0 - 1.0 : vec3(-0.004, -0.004, 1.0);
        n = normalize(vec3(n.x * u_turn.x - n.y * u_turn.y, n.x * u_turn.y + n.y * u_turn.x, n.z));
        vec2 p = u_origin + u_across * at.x + u_up * at.y;
        vec3 light = u_ambient; float shine = 0.0;
      \((0..<count).map { """
        { vec3 l = vec3(u_lamp\($0).xy - p, 0.25); float far = dot(l, l); l /= sqrt(far); float d = dot(n, l), near = min(u_lamp\($0).z / far, 1.0);
          light += u_color\($0) * (max(d, 0.0) * near); shine += near * pow(max(2.0 * d * n.z - l.z, 0.0), 16.0); }
      """ }.joined(separator: "\n"))
        gl_FragColor = vec4(c.rgb * light + (c.a > 0.0 ? 0.25 * shine : 0.0), c.a);
      }
      """)
    }
  }
  private static var shaders: [Int: Shader] = [:]

  static func draw(_ node: SKNode, _ lamps: [SKLightNode], texture: SKTexture?, normals: SKTexture?, mix: SIMD4<Float>, in bounds: CGRect, _ context: CGContext) -> Bool {
    let shader = shaders[lamps.count] ?? Shader(lamps.count); shaders[lamps.count] = shader
    let t = node.worldTransform.concatenating(view)
    // In the view's shorter sides, with y upwards
    func place(_ p: CGPoint) -> SIMD2<Float> { SIMD2(Float(p.x / side), Float(-p.y / side)) }
    let origin = place(CGPoint(x: bounds.minX, y: bounds.minY).applying(t)), right = place(CGPoint(x: bounds.maxX, y: bounds.minY).applying(t)), top = place(CGPoint(x: bounds.minX, y: bounds.maxY).applying(t))
    // Normals turn with a sprite, but a mirrored one keeps them.
    let way = (right - origin) * (node.xScale < 0 ? -1 : 1), length = max(simd_length(way), 1e-9), part = texture?.whole == nil ? CGRect(x: 0, y: 0, width: 1, height: 1) : texture!.part
    var ambient = SIMD3<Float>.zero
    var all = [SKUniform(name: "u_part", vectorFloat4: SIMD4(Float(part.minX), Float(part.minY), Float(max(part.width, 1e-9)), Float(max(part.height, 1e-9)))),
               SKUniform(name: "u_turn", vectorFloat3: SIMD3(way.x / length, way.y / length, normals == nil ? 0 : 1)),
               SKUniform(name: "u_origin", vectorFloat2: origin), SKUniform(name: "u_across", vectorFloat2: right - origin), SKUniform(name: "u_up", vectorFloat2: top - origin), SKUniform(name: "u_normal", texture: normals)]
    for (i, lamp) in lamps.enumerated() {
      let at = place(CGPoint.zero.applying(lamp.worldTransform.concatenating(view))), c = rgba(lamp.lightColor), a = rgba(lamp.ambientColor), f = Float(max(lamp.falloff, 0))
      ambient += SIMD3(a.x, a.y, a.z) * a.w
      // Full strength up to a distance, then falling with its square
      all.append(SKUniform(name: "u_lamp\(i)", vectorFloat3: SIMD3(at.x, at.y, f > 0 ? min(1 / (4 * f * f), 1e6) : 1e6)))
      all.append(SKUniform(name: "u_color\(i)", vectorFloat3: SIMD3(c.x, c.y, c.z) * c.w))
    }
    all.append(SKUniform(name: "u_ambient", vectorFloat3: ambient)); shader.uniforms = all
    return ShaderPainter.draw(shader, node, texture: texture, mix: mix, in: bounds, context)
  }
  /// A node that is made of many pictures, as one
  static func draw(_ node: SKNode, _ lamps: [SKLightNode], _ context: CGContext, alpha: CGFloat, _ blend: SKBlendMode) -> Bool {
    let area = node.contentBounds.intersection(context.boundingBoxOfClipPath), m = context.ctm, k = max(hypot(m.a, m.b), hypot(m.c, m.d)) * (context.width == 0 ? UIScreen.main.scale : 1)
    guard !area.isNull, area.width > 0, area.height > 0, k > 0 else { return true }
    let scale = min(k, 4096 / max(area.width, area.height)), w = max(1, Int((area.width * scale).rounded())), h = max(1, Int((area.height * scale).rounded()))
    guard let own = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
    own.scaleBy(x: CGFloat(w) / area.width, y: CGFloat(h) / area.height); own.translateBy(x: -area.minX, y: -area.minY); node.draw(own, alpha: 1)
    guard let image = own.makeImage() else { return false }
    context.setBlendMode(blend.cg)
    return draw(node, lamps, texture: SKTexture(image, points: area.size), normals: nil, mix: SIMD4(repeating: Float(alpha)), in: area, context)
  }

  // MARK: Shadows

  private static func outline(_ sprite: SKSpriteNode) -> [CGPoint] {
    let b = sprite.contentBounds, t = sprite.worldTransform
    guard b.width > 0, b.height > 0 else { return [] }
    guard let texture = sprite.texture else { return [CGPoint(x: b.minX, y: b.minY), CGPoint(x: b.maxX, y: b.minY), CGPoint(x: b.maxX, y: b.maxY), CGPoint(x: b.minX, y: b.maxY)].map { $0.applying(t) } }
    return texture.alpha.contour.map { CGPoint(x: b.minX + $0.x * b.width, y: b.minY + $0.y * b.height).applying(t) }
  }
  private static func contains(_ p: CGPoint, _ all: [CGPoint]) -> Bool {
    var inside = false, last = all[all.count - 1]
    for q in all { if (q.y > p.y) != (last.y > p.y), p.x < (last.x - q.x) * (p.y - q.y) / (last.y - q.y) + q.x { inside.toggle() }; last = q }
    return inside
  }
  static func shadows(_ light: SKLightNode, _ context: CGContext, alpha: CGFloat) {
    guard let (_, z, order) = lights.first(where: { $0.node === light }), light.shadowColor.cgColor.alpha > 0 else { return }
    let all = casters.filter { $0.node.shadowCastBitMask & light.categoryBitMask != 0 && $0.outline.count > 2 }
    guard !all.isEmpty else { return }
    let at = CGPoint.zero.applying(light.worldTransform), back = light.worldTransform.inverted(), path = CGMutablePath()
    func add(_ points: [CGPoint]) {
      var area: CGFloat = 0, last = points[points.count - 1]
      for p in points { area += last.x * p.y - p.x * last.y; last = p }
      // All in the same direction, so that shadows that overlap are one
      path.addLines(between: area < 0 ? points.reversed() : points, transform: back); path.closeSubpath()
    }
    func away(_ p: CGPoint) -> CGPoint { let x = p.x - at.x, y = p.y - at.y, k = reach / max(hypot(x, y), 1e-6); return CGPoint(x: p.x + x * k, y: p.y + y * k) }
    for caster in all where !contains(at, caster.outline) {
      add(caster.outline); var last = caster.outline[caster.outline.count - 1]
      for p in caster.outline { add([last, p, away(p), away(last)]); last = p }
    }
    guard !path.isEmpty else { return }
    context.saveGState(); defer { context.restoreGState() }
    // A sprite below the light isn't in its own shadow.
    for caster in all where (caster.z, caster.order) < (z, order) {
      let rest = CGMutablePath(); rest.addRect(context.boundingBoxOfClipPath.insetBy(dx: -1, dy: -1)); rest.addLines(between: caster.outline, transform: back); rest.closeSubpath()
      context.addPath(rest); context.clip(using: .evenOdd)
    }
    context.setBlendMode(.normal); context.setAlpha(alpha); context.setFillColor(light.shadowColor.cgColor); context.addPath(path); context.fillPath()
  }
}

extension AlphaMask {
  /// The outline of the lowest solid piece, from 0 to 1 with y upwards. Hollows inside it don't count.
  func traced() -> [CGPoint] {
    func at(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height && solid[y * width + x] }
    guard let first = solid.lastIndex(of: true) else { return [] }
    // Along the cells' edges with the piece on the left, y downwards: begins under the last solid cell, to the right.
    let start = (x: first % width, y: first / width + 1); var here = start, way = (x: 1, y: 0), points: [CGPoint] = []
    repeat {
      here = (here.x + way.x, here.y + way.y)
      // The two cells ahead, left and right of the way
      let left = way.x != 0 ? (here.x + (way.x > 0 ? 0 : -1), here.y + (way.x > 0 ? -1 : 0)) : (here.x + (way.y < 0 ? -1 : 0), here.y + (way.y < 0 ? -1 : 0))
      let right = way.x != 0 ? (left.0, left.1 + way.x) : (left.0 - way.y, left.1)
      let old = way
      if !at(left.0, left.1) { way = (old.y, -old.x) } else if at(right.0, right.1) { way = (-old.y, old.x) }
      if way != old {
        // Measured: every pixel counts with its lower left corner, so the outline lacks the last one above and on the right.
        var p = CGPoint(x: here.x, y: here.y)
        if width > 3, height > 3 {
          let all = [(-1, -1), (0, -1), (-1, 0), (0, 0)].filter { at(here.x + $0.0, here.y + $0.1) }
          let cell = all.count == 3 ? [(-1, -1), (0, -1), (-1, 0), (0, 0)].first { !at(here.x + $0.0, here.y + $0.1) }.map { (-1 - $0.0, -1 - $0.1) } ?? (0, 0) : all.first ?? (0, 0)
          if cell.0 < 0 { p.x -= texel.x }; if cell.1 == 0 { p.y += texel.y }
        }
        points.append(p)
      }
    } while (here != start || way != (1, 0)) && points.count < 4 * solid.count + 8
    return simpler(points).map { CGPoint(x: $0.x / CGFloat(width), y: 1 - $0.y / CGFloat(height)) }
  }
  /// Without corners that lie within a cell of the line past them, so that stairs become slopes
  private func simpler(_ p: [CGPoint]) -> [CGPoint] {
    guard p.count > 4 else { return p }
    func thin(_ a: Int, _ b: Int) -> [CGPoint] {
      guard b > a + 1 else { return [p[a]] }
      let d = CGPoint(x: p[b % p.count].x - p[a].x, y: p[b % p.count].y - p[a].y), l = max(hypot(d.x, d.y), 1e-9); var far: CGFloat = 0, which = a
      for i in a + 1..<b { let e = l < 1e-6 ? hypot(p[i].x - p[a].x, p[i].y - p[a].y) : abs((p[i].x - p[a].x) * d.y - (p[i].y - p[a].y) * d.x) / l; if e > far { (far, which) = (e, i) } }
      return far <= 1 ? [p[a]] : thin(a, which) + thin(which, b)
    }
    let half = p.indices.max { hypot(p[$0].x - p[0].x, p[$0].y - p[0].y) < hypot(p[$1].x - p[0].x, p[$1].y - p[0].y) }!
    return thin(0, half) + thin(half, p.count)
  }
}
