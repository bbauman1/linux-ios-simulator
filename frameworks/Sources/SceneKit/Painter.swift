func corners(_ b: (min: SIMD3<Float>, max: SIMD3<Float>)) -> [SIMD3<Float>] {
  var out: [SIMD3<Float>] = []
  for x in [b.min.x, b.max.x] { for y in [b.min.y, b.max.y] { for z in [b.min.z, b.max.z] { out.append(SIMD3(x, y, z)) } } }
  return out
}
/// Whether a box is wholly off one side of what a camera sees.
func outside(_ box: (min: SIMD3<Float>, max: SIMD3<Float>), _ m: simd_float4x4) -> Bool {
  let all = corners(box).map { m * SIMD4($0, 1) }
  for i in 0..<3 { if all.allSatisfy({ $0[i] > $0.w }) || all.allSatisfy({ $0[i] < -$0.w }) { return true } }
  return false
}

// Draws a scene on the CPU. Every row band of the picture is drawn by itself, so all cores can work.

struct Shot {
  var width: Int, height: Int, samples: Int, background: SIMD4<Float>, defaultLight: Bool, pointOfView: SCNNode?, time: Double, scale: Float
}

/// What a pixel needs to know about a property.
private struct Paint {
  // The scene keeps the texture while it is drawn. Counting its users for every pixel would keep the cores waiting for each other.
  var color: SIMD4<Float>, levels: UnsafeMutableBufferPointer<Texture.Level>?, opaque: Bool, matrix: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>)?, wrap: (SCNWrapMode, SCNWrapMode), nearest: Bool, mips: Bool, strength: Float
  init(_ p: SCNMaterialProperty) {
    let texture = p.texture; levels = texture?.levels; opaque = texture?.opaque ?? true; strength = Float(p.intensity); color = p.seen; wrap = (p.wrapS, p.wrapT); nearest = p.magnificationFilter == .nearest; mips = p.mipFilter != .none
    let m = simd_float4x4(p.contentsTransform); matrix = m == .same ? nil : (SIMD2(m.columns.0.x, m.columns.0.y), SIMD2(m.columns.1.x, m.columns.1.y), SIMD2(m.columns.3.x, m.columns.3.y))
  }
  /// `spread` is how far the place moves from one pixel to the next.
  func at(_ place: SIMD2<Float>, _ spread: Float) -> SIMD4<Float> {
    guard let levels else { return color }
    var p = place; if let (a, b, c) = matrix { p = a * p.x + b * p.y + c }
    let first = levels[0], wide = spread * Float(max(first.width, first.height))
    let index = mips && wide > 1 ? min(levels.count - 1, Int(log2(wide) + 0.5)) : 0, level = levels[index]
    let x = p.x * Float(level.width), y = p.y * Float(level.height)
    guard x.isFinite, y.isFinite, Swift.abs(x) < 1e8, Swift.abs(y) < 1e8 else { return color }
    func wrapped(_ i: Int, _ n: Int, _ mode: SCNWrapMode) -> Int {
      switch mode {
      case .repeat: let r = i % n; return r < 0 ? r + n : r
      case .mirror: let r = ((i % (2 * n)) + 2 * n) % (2 * n); return r < n ? r : 2 * n - 1 - r
      default: return max(0, min(n - 1, i))
      }
    }
    func pixel(_ x: Int, _ y: Int) -> SIMD4<Float> { level.pixels[wrapped(y, level.height, wrap.1) * level.width + wrapped(x, level.width, wrap.0)] }
    var c: SIMD4<Float>
    if nearest, wide <= 1 { c = pixel(Int(x.rounded(.down)), Int(y.rounded(.down))) } else {
      let u = x - 0.5, v = y - 0.5, i = Int(u.rounded(.down)), j = Int(v.rounded(.down)), s = u - Float(i), t = v - Float(j)
      let top = pixel(i, j) * (1 - s) + pixel(i + 1, j) * s, bottom = pixel(i, j + 1) * (1 - s) + pixel(i + 1, j + 1) * s
      c = top * (1 - t) + bottom * t
    }
    c.x *= strength; c.y *= strength; c.z *= strength; return c
  }
}

private struct Look {
  enum Model { case constant, lambert, blinn, phong, physical, shadow }
  var model: Model, diffuse: Paint, ambient: Paint?, specular: Paint, emission: Paint, multiply: Paint?, transparent: Paint?, glow: Paint?, normal: Paint?, metal: Paint, rough: Paint, occlusion: Paint?
  var shine: Float, opacity: Float, rgbZero: Bool, bothSides: Bool, frontCulled: Bool, blend: SCNBlendMode, reads: Bool, writes: Bool, clear = false, mask: Int, hasSpecular = false, around: Surround?, shimmer = SIMD3<Float>.zero, edge: Float = 0, reflecting = false
  init(_ m: SCNMaterial, opacity o: Float, view: simd_float4x4) {
    func maybe(_ p: SCNMaterialProperty) -> Paint? { p.contents == nil ? nil : Paint(p) }
    switch m.lightingModel { case .constant: model = .constant; case .lambert: model = .lambert; case .phong: model = .phong; case .physicallyBased: model = .physical; case .shadowOnly: model = .shadow; default: model = .blinn }
    diffuse = Paint(m.diffuse); ambient = m.locksAmbientWithDiffuse ? nil : maybe(m.ambient); specular = Paint(m.specular); emission = Paint(m.emission)
    multiply = m.multiply.color == SIMD4(1, 1, 1, 1) && m.multiply.intensity == 1 ? nil : maybe(m.multiply)
    transparent = maybe(m.transparent); normal = m.normal.texture == nil ? nil : Paint(m.normal); metal = Paint(m.metalness); rough = Paint(m.roughness); occlusion = maybe(m.ambientOcclusion)
    glow = m.selfIllumination.color == SIMD4(0, 0, 0, 1) ? nil : maybe(m.selfIllumination)
    shine = Float(m.shininess) * 128; opacity = o * m.seenTransparency; rgbZero = m.transparencyMode == .rgbZero; bothSides = m.isDoubleSided; frontCulled = m.cullMode == .front
    blend = m.blendMode; reads = m.readsFromDepthBuffer; writes = m.writesToDepthBuffer; mask = m.colorBufferWriteMask.rawValue
    around = m.reflective.color == nil ? Surround(m.reflective, ball: true, view: view) : nil; if around == nil, m.reflective.contents != nil { shimmer = m.reflective.seen.xyz }; edge = Float(m.fresnelExponent); reflecting = around != nil || shimmer != .zero
    hasSpecular = specular.levels != nil || simd_length_squared(specular.color.xyz) > 0
    let seeThrough = diffuse.levels != nil ? !diffuse.opaque : (diffuse.color.w < 0.999), faint = opacity < 0.999, special = blend != .alpha || model == .shadow
    clear = faint || transparent != nil || special || seeThrough
  }
}

private struct Lamp {
  enum Kind { case omni, directional, spot }
  var kind: Kind, light: SIMD3<Float>, place: SIMD3<Float>, way: SIMD3<Float>, start: Float, end: Float, falloff: Float, inner: Float, outer: Float, mask: Int, shadow: Shadow.Map?
}
/// How far a light sees in every direction.
private final class Shadow {
  struct Map {
    let size: Int, matrix: simd_float4x4, tint: SIMD4<Float>, radius: Float, depth: UnsafeMutablePointer<Float>, wide: Float, narrow: Float
    @inline(__always) private func seen(_ p: SIMD3<Float>) -> SIMD4<Float> { let a = matrix.columns.0 * p.x, b = matrix.columns.1 * p.y; return a + b + matrix.columns.2 * p.z + matrix.columns.3 }
    /// From 0 in full light to 1. Looks from a little above the surface, or it would be in its own shadow.
    func cover(_ place: SIMD3<Float>, _ n: SIMD3<Float>, slope: Float) -> Float {
      var c = seen(place); guard c.w > 0 else { return 0 }
      c = seen(place + n * ((wide + narrow * c.w) * (0.5 + slope) * (2 + radius))); guard c.w > 0 else { return 0 }
      let x = (c.x / c.w * 0.5 + 0.5) * Float(size) - 0.5, y = (c.y / c.w * 0.5 + 0.5) * Float(size) - 0.5, z = c.z / c.w - 0.0005
      guard x > 0, y > 0, x < Float(size), y < Float(size), z < 1 else { return 0 }
      let step = max(radius / 2, 0.5); var hit: Float = 0
      for j in -2...2 { for i in -2...2 {
        let u = Int(x + 0.5 + Float(i) * step), v = Int(y + 0.5 + Float(j) * step)
        if u >= 0, v >= 0, u < size, v < size, depth[v * size + u] < z { hit += 1 }
      } }
      return hit / 25
    }
  }
  let map: Map
  init(_ map: Map) { self.map = map; map.depth.initialize(repeating: .infinity, count: map.size * map.size) }
  deinit { map.depth.deallocate() }
}

private struct Vertex { var clip: SIMD4<Float>, world: SIMD3<Float>, normal: SIMD3<Float>, place: SIMD2<Float>, color: SIMD4<Float> }
private struct Corner { var world: SIMD3<Float>, normal: SIMD3<Float>, place: SIMD2<Float>, color: SIMD4<Float> }   // each divided by w
private struct Triangle {
  var x: SIMD3<Double>, y: SIMD3<Double>, z: SIMD3<Float>, w: SIMD3<Float>, area: Double, a: Corner, b: Corner, c: Corner, item: Int32, front: Bool, top: Int32, bottom: Int32
}
private struct Item { var node: SCNNode, geometry: SCNGeometry, mesh: Mesh, world: simd_float4x4, part: Int, look: Look, order: Int, distance: Float, mask: Int, casts: Bool }

/// The light in a scene, as plain values.
private struct Stage {
  var lamps: UnsafeBufferPointer<Lamp>, ambient: SIMD3<Float>, eye: SIMD3<Float>, fogStart: Float, fogEnd: Float, fogPower: Float, fog: SIMD3<Float>, around: Surround?

  func shade(_ look: borrowing Look, _ mask: Int, _ p: SIMD3<Float>, _ given: SIMD3<Float>, _ place: SIMD2<Float>, _ tint: SIMD4<Float>, _ spread: Float, _ t: borrowing Triangle) -> SIMD4<Float> {
    var base = look.diffuse.at(place, spread) * tint, alpha = look.opacity * base.w
    if let clear = look.transparent { let c = clear.at(place, spread); alpha *= look.rgbZero ? 1 - (0.212671 * c.x + 0.71516 * c.y + 0.072169 * c.z) : c.w }
    if alpha <= 0 { return .zero }
    var out: SIMD3<Float>
    if look.model == .constant { out = base.xyz + look.emission.at(place, spread).xyz } else {
      var n = simd_length_squared(given) > 0 ? simd_normalize(given) : given; if !t.front { n = -n }
      if let map = look.normal { n = bend(n, map.at(place, spread), t) }
      let v = simd_normalize(eye - p)
      let physical = look.model == .physical, metal = physical ? max(0, min(1, look.metal.at(place, spread).x)) : 0, rough = physical ? max(0.045, min(1, look.rough.at(place, spread).x)) : 1
      let f0 = SIMD3<Float>(repeating: 0.04) * (1 - metal) + base.xyz * metal, a2 = rough * rough * rough * rough
      var light = SIMD3<Float>.zero, shine = SIMD3<Float>.zero, dark: Float = 0, darkTint = SIMD3<Float>.zero
      for i in 0..<lamps.count where lamps[i].mask & mask != 0 {
        let lamp = lamps[i]
        var l = -lamp.way, power: Float = 1
        if lamp.kind != .directional {
          let d = lamp.place - p, far = simd_length(d); l = far > 0 ? d / far : n
          if lamp.end > 0 { power = far >= lamp.end ? 0 : far <= lamp.start ? 1 : pow((lamp.end - far) / (lamp.end - lamp.start), lamp.falloff) }
          if lamp.kind == .spot { let c = -simd_dot(l, lamp.way), s = max(0, min(1, (c - lamp.outer) / (lamp.inner - lamp.outer))); power *= s * s * (3 - 2 * s) }
        }
        let facing = simd_dot(n, l); if facing <= 0 || power <= 0 { continue }
        var color = lamp.light * (power * facing)
        if let shadow = lamp.shadow {
          let c = shadow.cover(p, n, slope: 1 - facing) * shadow.tint.w
          if c > 0 { dark = max(dark, c); darkTint = shadow.tint.xyz; color = color * (1 - c) + shadow.tint.xyz * color * c }
        }
        if physical {
          let h = simd_normalize(l + v), nh = max(simd_dot(n, h), 0), nv = max(simd_dot(n, v), 1e-3), k = rough * rough / 2, e = nh * nh * (a2 - 1) + 1
          let f = f0 + (1 - f0) * pow(1 - max(simd_dot(h, v), 0), 5), g = 1 / ((facing * (1 - k) + k) * (nv * (1 - k) + k)), d = a2 / (e * e)
          light += color * (1 - f) * (1 - metal); shine += color * f * (d * g / 4)
        } else {
          light += color
          if look.hasSpecular {
            var s: Float = 0
            if look.model == .blinn { s = pow(max(simd_dot(n, simd_normalize(l + v)), 0), look.shine) } else if look.model == .phong { s = pow(max(simd_dot(2 * simd_dot(n, l) * n - l, v), 0), look.shine) }
            shine += color / facing * s
          }
        }
      }
      if look.model == .shadow { return SIMD4(darkTint * dark, dark) * look.opacity }
      let open = look.occlusion?.at(place, spread).x ?? 1
      out = base.xyz * light
      out += (look.ambient?.at(place, spread).xyz ?? base.xyz * (1 - metal)) * ambient * open
      if physical, let around {
        let nv = max(simd_dot(n, v), 1e-3), mirrored = 2 * simd_dot(n, v) * n - v
        out += base.xyz * around.falling(on: n) * ((1 - metal) * open)
        out += around.at(mirrored, blur: rough) * reflects(f0, rough, nv) * open
      }
      if look.reflecting {
        let facing = max(0, simd_dot(n, v)), mirrored = 2 * simd_dot(n, v) * n - v, part = look.edge > 0 ? pow(1 - facing, look.edge) : 1
        if let around = look.around { out += around.at(mirrored, blur: 0) * part } else { out += look.shimmer * part }
      }
      if physical { out += shine + ambient * f0 * open } else if look.hasSpecular { out += shine * look.specular.at(place, spread).xyz }
      if let glow = look.glow { out += base.xyz * glow.at(place, spread).xyz }
      out += look.emission.at(place, spread).xyz
    }
    if let m = look.multiply { out *= m.at(place, spread).xyz }
    if fogEnd > 0 { let f = pow(max(0, min(1, (simd_length(eye - p) - fogStart) / max(fogEnd - fogStart, 1e-6))), fogPower); out = out * (1 - f) + fog * f }
    base = SIMD4(out, 1); return base * alpha
  }
  @inline(never) private func bend(_ n: SIMD3<Float>, _ c: SIMD4<Float>, _ t: borrowing Triangle) -> SIMD3<Float> {
    let p0 = t.a.world / t.w.x, e1 = t.b.world / t.w.y - p0, e2 = t.c.world / t.w.z - p0, u0 = t.a.place / t.w.x, d1 = t.b.place / t.w.y - u0, d2 = t.c.place / t.w.z - u0, det = d1.x * d2.y - d2.x * d1.y
    guard det != 0 else { return n }
    var x = (e1 * d2.y - e2 * d1.y) / det; let y0 = (e1 * d2.x - e2 * d1.x) / det   // y0 points to smaller v, which is up in the picture
    x = x - n * simd_dot(n, x); guard simd_length_squared(x) > 0 else { return n }; x = simd_normalize(x)
    var y = simd_cross(n, x); if simd_dot(y, y0) < 0 { y = -y }
    let v = c.xyz * 2 - 1; return simd_normalize(x * v.x + y * v.y + n * v.z)
  }
}

final class Painter {
  private let shot: Shot, scene: SCNScene
  private var items: [Item] = [], lamps: [Lamp] = [], shadows: [Shadow] = [], ambient = SIMD3<Float>.zero, eye = simd_float4x4.same, camera: SCNCamera?, view = simd_float4x4.same
  private(set) var project = simd_float4x4.same
  private var triangles: [Triangle] = []
  static var drawnFaces = 0, drawnNodes = 0

  init(_ scene: SCNScene, _ shot: Shot) { (self.scene, self.shot) = (scene, shot); prepare() }

  /// The camera's place and lens, also when the scene has none.
  static func eye(_ scene: SCNScene, _ pointOfView: SCNNode?, _ time: Double) -> (simd_float4x4, SCNCamera) {
    if let node = pointOfView { return (node.drawnWorld(at: time), node.camera ?? node.camera(below: node) ?? SCNCamera()) }
    let camera = SCNCamera(), box = scene.rootNode.box ?? (SIMD3(repeating: -1), SIMD3(repeating: 1)), middle = (box.min + box.max) / 2, r = max(simd_length(box.max - box.min) / 2, 1e-4)
    let far = r / sin(Float(camera.fieldOfView) * .pi / 360)
    camera.automaticallyAdjustsZRange = false; camera.zNear = Double(max(far - r * 1.5, far / 1000)); camera.zFar = Double(far + r * 100)
    return (simd_float4x4(position: middle + SIMD3(0, 0, far), turn(0, .zero), scale: .one), camera)
  }

  private func prepare() {
    SCNIKConstraint.solve(scene.rootNode, shot.time)
    let (world, lens) = Painter.eye(scene, shot.pointOfView, shot.time)
    let p = world.parts; eye = simd_float4x4(position: p.position, p.turn, scale: .one); camera = lens; view = eye.inverse; SCNBillboardConstraint.camera = eye
    var lights: [(SCNLight, simd_float4x4)] = [], reach: (Float, Float) = (.infinity, 0), casters: (min: SIMD3<Float>, max: SIMD3<Float>)?
    func visit(_ n: SCNNode, _ up: simd_float4x4, _ opacity: Float) {
      if n.isHidden { return }
      let pose = n.seen(at: shot.time), alpha = opacity * max(0, min(1, pose.opacity)); if alpha <= 0 { return }
      let m = n.constraints?.isEmpty ?? true ? up * n.local(pose) : n.drawnWorld(at: shot.time)
      if let light = n.light { lights.append((light, m)) }
      if var g = n.geometry, n.categoryBitMask & lens.categoryBitMask != 0 {
        let first = g.mesh.box, center = m.point((first.min + first.max) / 2), distance = simd_length(center - eye.columns.3.xyz)
        if let levels = g.levelsOfDetail, let level = levels.filter({ $0.worldSpaceDistance > 0 && Float($0.worldSpaceDistance) <= distance }).max(by: { $0.worldSpaceDistance < $1.worldSpaceDistance }) { if let other = level.geometry { g = other } else { return n.childNodes.forEach { visit($0, m, alpha) } } }
        let (mesh, m) = n.shape(g, m, at: shot.time)
        for corner in corners(mesh.box) {
          let p = m.point(corner), z = -view.point(p).z
          reach = (min(reach.0, z), max(reach.1, z)); if n.castsShadow, !(g is SCNFloor) { casters = casters.map { (simd_min($0.min, p), simd_max($0.max, p)) } ?? (p, p) }
        }
        for part in mesh.parts.indices {
          items.append(Item(node: n, geometry: g, mesh: mesh, world: m, part: part, look: Look(g.material(for: part) ?? SCNMaterial(), opacity: alpha, view: view), order: n.renderingOrder, distance: distance, mask: n.categoryBitMask, casts: n.castsShadow))
        }
      }
      for cloud in n.clouds {
        cloud.draw(cloud.frame ?? m, eye, shot.time) { mesh, one in
          var look = Look(one.system.material, opacity: alpha, view: view); look.clear = true; one.shape.materials = []
          for corner in corners(mesh.box) { let z = -view.point(corner).z; reach = (min(reach.0, z), max(reach.1, z)) }
          items.append(Item(node: n, geometry: one.shape, mesh: mesh, world: .same, part: 0, look: look, order: n.renderingOrder, distance: simd_length((mesh.box.min + mesh.box.max) / 2 - eye.columns.3.xyz), mask: n.categoryBitMask, casts: false))
        }
      }
      for c in n.childNodes { visit(c, m, alpha) }
    }
    visit(scene.rootNode, .same, 1)
    project = lens.projection(Float(shot.width) / Float(max(shot.height, 1)), reach: reach) * view
    // First what covers, from the front; then what lets light through, from the back.
    items.sort { ($0.order, $0.look.clear ? 1 : 0, $0.look.clear ? -$0.distance : $0.distance) < ($1.order, $1.look.clear ? 1 : 0, $1.look.clear ? -$1.distance : $1.distance) }

    if shot.defaultLight, !lights.contains(where: { $0.0.type != .ambient && $0.0.type != .probe }) { lights.append((SCNLight(), eye)) }
    for (light, m) in lights {
      let color = light.light, way = simd_length(m.columns.2.xyz) > 0 ? -simd_normalize(m.columns.2.xyz) : SIMD3(0, 0, -1), place = m.columns.3.xyz, kind: Lamp.Kind
      switch light.type { case .ambient: ambient += color; continue; case .probe: continue; case .directional: kind = .directional; case .spot: kind = .spot; default: kind = .omni }
      let inner = Float(light.spotInnerAngle) * .pi / 360, outer = max(Float(light.spotOuterAngle) * .pi / 360, inner + 0.001)
      var lamp = Lamp(kind: kind, light: color, place: place, way: way, start: Float(light.attenuationStartDistance), end: Float(light.attenuationEndDistance), falloff: Float(light.attenuationFalloffExponent), inner: cos(inner), outer: cos(outer), mask: light.categoryBitMask, shadow: nil)
      if light.castsShadow, kind != .omni, let casters { lamp.shadow = cast(light, m, casters, outer) }
      lamps.append(lamp)
    }
    if let c = scene.lightingEnvironment.contents, !(c is NSNull), scene.lightingEnvironment.color != nil { ambient += scene.lightingEnvironment.seen.xyz }
    collect()
  }

  private func cast(_ light: SCNLight, _ m: simd_float4x4, _ box: (min: SIMD3<Float>, max: SIMD3<Float>), _ outer: Float) -> Shadow.Map {
    let p = m.parts, back: simd_float4x4, lens: simd_float4x4, middle = (box.min + box.max) / 2, r = max(simd_length(box.max - box.min) / 2, 1e-3)
    if light.type == .directional {
      back = simd_float4x4(position: middle, p.turn, scale: .one).inverse
      lens = simd_float4x4(columns: (SIMD4(1 / r, 0, 0, 0), SIMD4(0, 1 / r, 0, 0), SIMD4(0, 0, -1 / r, 0), SIMD4(0, 0, 0, 1)))
    } else {
      back = simd_float4x4(position: p.position, p.turn, scale: .one).inverse
      let far = simd_length(middle - p.position) + r, near = max(far / 200, min(Float(light.zNear), far / 2)), f = 1 / tan(min(outer, 1.5))
      lens = simd_float4x4(columns: (SIMD4(f, 0, 0, 0), SIMD4(0, f, 0, 0), SIMD4(0, 0, -(far + near) / (far - near), -1), SIMD4(0, 0, -2 * far * near / (far - near), 0)))
    }
    let size = light.shadowMapSize.width > 0 ? min(4096, Int(light.shadowMapSize.width)) : 1024, tint = (light.shadowColor as? UIColor).map { linear($0.cgColor) } ?? SIMD4(0, 0, 0, 0.5)
    // How wide one place of the map is: everywhere the same, or growing with the distance
    let even = light.type == .directional, wide = even ? 2 * r / Float(size) : 0, narrow = even ? 0 : 2 * tan(min(outer, 1.5)) / Float(size)
    let made = Shadow(.init(size: size, matrix: lens * back, tint: tint, radius: Float(light.shadowRadius), depth: .allocate(capacity: size * size), wide: wide, narrow: narrow)), shadow = made.map; shadows.append(made)
    for item in items where item.casts && item.look.model != .shadow && item.mask & light.categoryBitMask != 0 && !(item.geometry is SCNFloor) {
      let mesh = item.mesh, part = mesh.parts[item.part], all = shadow.matrix * item.world; guard part.type != .line, part.type != .point else { continue }
      let clip = mesh.points.map { all * SIMD4($0, 1) }
      for i in stride(from: 0, to: part.faces.count - 2, by: 3) {
        let (a, b, c) = (clip[Int(part.faces[i])], clip[Int(part.faces[i + 1])], clip[Int(part.faces[i + 2])]); guard a.w > 1e-4, b.w > 1e-4, c.w > 1e-4 else { continue }
        let half = Float(size) / 2, x = (SIMD3(a.x / a.w, b.x / b.w, c.x / c.w) + 1) * half - 0.5, y = (SIMD3(a.y / a.w, b.y / b.w, c.y / c.w) + 1) * half - 0.5, z = SIMD3(a.z / a.w, b.z / b.w, c.z / c.w)
        let area = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]); guard area != 0, x.max() > 0, y.max() > 0, x.min() < Float(size), y.min() < Float(size) else { continue }
        let x0 = max(0, Int(x.min().rounded(.up))), x1 = min(size - 1, Int(min(x.max(), Float(size)))), y0 = max(0, Int(y.min().rounded(.up))), y1 = min(size - 1, Int(min(y.max(), Float(size))))
        guard x0 <= x1, y0 <= y1 else { continue }
        for j in y0...y1 { for k in x0...x1 {
          let u = ((x[1] - Float(k)) * (y[2] - Float(j)) - (x[2] - Float(k)) * (y[1] - Float(j))) / area, v = ((x[2] - Float(k)) * (y[0] - Float(j)) - (x[0] - Float(k)) * (y[2] - Float(j))) / area, w = 1 - u - v
          if u >= 0, v >= 0, w >= 0 { let d = u * z[0] + v * z[1] + w * z[2]; if d < shadow.depth[j * size + k] { shadow.depth[j * size + k] = d } }
        } }
      }
    }
    return shadow
  }

  /// All faces as triangles on the screen.
  private func collect() {
    let half = SIMD2(Float(shot.width) / 2, Float(shot.height) / 2); var done = Set<ObjectIdentifier>()
    func add(_ a: Vertex, _ b: Vertex, _ c: Vertex, _ item: Int, always: Bool = false) {
      func screen(_ v: Vertex) -> (Double, Double) { (Double(half.x) * (1 + Double(v.clip.x) / Double(v.clip.w)), Double(half.y) * (1 - Double(v.clip.y) / Double(v.clip.w))) }
      let p = screen(a), q = screen(b), r = screen(c), area = (q.0 - p.0) * (r.1 - p.1) - (r.0 - p.0) * (q.1 - p.1), front = area < 0, look = items[item].look
      if area == 0 || !area.isFinite { return }
      if !always, !look.bothSides, front == look.frontCulled { return }
      let top = min(p.1, q.1, r.1), bottom = max(p.1, q.1, r.1), left = min(p.0, q.0, r.0), right = max(p.0, q.0, r.0)
      if bottom < 0 || right < 0 || top > Double(shot.height) || left > Double(shot.width) { return }
      func corner(_ v: Vertex) -> Corner { let o = 1 / v.clip.w; return Corner(world: v.world * o, normal: v.normal * o, place: v.place * o, color: v.color * o) }
      triangles.append(Triangle(x: SIMD3(p.0, q.0, r.0), y: SIMD3(p.1, q.1, r.1), z: SIMD3(a.clip.z / a.clip.w, b.clip.z / b.clip.w, c.clip.z / c.clip.w), w: SIMD3(1 / a.clip.w, 1 / b.clip.w, 1 / c.clip.w), area: area,
        a: corner(a), b: corner(b), c: corner(c), item: Int32(item), front: always || front, top: Int32(max(0, top)), bottom: Int32(min(Double(shot.height - 1), bottom))))
    }
    func between(_ a: Vertex, _ b: Vertex, _ t: Float) -> Vertex {
      Vertex(clip: a.clip + (b.clip - a.clip) * t, world: a.world + (b.world - a.world) * t, normal: a.normal + (b.normal - a.normal) * t, place: a.place + (b.place - a.place) * t, color: a.color + (b.color - a.color) * t)
    }
    func behind(_ v: Vertex) -> Float { v.clip.z + v.clip.w }   // below 0 it is nearer than the near plane
    func face(_ a: Vertex, _ b: Vertex, _ c: Vertex, _ item: Int) {
      let d = (behind(a), behind(b), behind(c)); if d.0 > 0, d.1 > 0, d.2 > 0 { return add(a, b, c, item) }
      if d.0 <= 0, d.1 <= 0, d.2 <= 0 { return }
      let all = [a, b, c]; var kept: [Vertex] = []
      for i in 0..<3 { let u = all[i], v = all[(i + 1) % 3], p = behind(u), q = behind(v); if p > 0 { kept.append(u) }; if (p > 0) != (q > 0) { var n = between(u, v, p / (p - q)); n.clip.w = max(n.clip.w, 1e-6); kept.append(n) } }
      for i in 1..<max(kept.count - 1, 1) { add(kept[0], kept[i], kept[i + 1], item) }
    }
    /// A line or a point as a flat piece of the screen.
    func line(_ a: Vertex, _ b: Vertex, _ item: Int) {
      var a = a, b = b; let p = behind(a), q = behind(b); if p <= 0, q <= 0 { return }
      if p <= 0 { a = between(b, a, q / (q - p) * 0.999) } else if q <= 0 { b = between(a, b, p / (p - q) * 0.999) }
      let from = SIMD2(a.clip.x, a.clip.y) / a.clip.w * half, to = SIMD2(b.clip.x, b.clip.y) / b.clip.w * half; var d = to - from; d = simd_length(d) > 0 ? simd_normalize(d) : SIMD2(1, 0)
      let side = SIMD2(-d.y, d.x) * max(shot.scale / 2, 0.5) / half
      func moved(_ v: Vertex, _ by: SIMD2<Float>) -> Vertex { var v = v; v.clip.x += by.x * v.clip.w; v.clip.y += by.y * v.clip.w; return v }
      let (s, t, u, v) = (moved(a, side), moved(a, -side), moved(b, -side), moved(b, side)); add(s, t, u, item, always: true); add(s, u, v, item, always: true)
    }
    for (index, item) in items.enumerated() {
      let mesh = item.mesh, part = mesh.parts[item.part], turned = item.world.inverse.transpose, all = project * item.world
      if outside(mesh.box, all) { continue }
      done.insert(ObjectIdentifier(item.node))
      var made = [Vertex?](repeating: nil, count: mesh.points.count)
      func vertex(_ i: Int32) -> Vertex {
        let i = Int(i); if let v = made[i] { return v }
        let w = item.world * SIMD4(mesh.points[i], 1), n = turned.vector(mesh.normals[i]), long = simd_length(n)
        let v = Vertex(clip: project * w, world: w.xyz, normal: long > 0 ? n / long : n, place: mesh.places[i], color: mesh.colors.isEmpty ? .one : mesh.colors[i]); made[i] = v; return v
      }
      let f = part.faces, thin = item.geometry.materials.isEmpty ? false : item.geometry.material(for: item.part)?.fillMode == .lines
      switch part.type {
      case .line: for i in stride(from: 0, to: f.count - 1, by: 2) { line(vertex(f[i]), vertex(f[i + 1]), index) }
      case .point:
        for i in f {
          let v = vertex(i); guard behind(v) > 0 else { continue }
          let s = SIMD2(repeating: max(part.pointSize * shot.scale, 1) / 2) / half * v.clip.w
          func at(_ x: Float, _ y: Float) -> Vertex { var c = v; c.clip.x += x * s.x; c.clip.y += y * s.y; return c }
          add(at(-1, -1), at(1, -1), at(1, 1), index, always: true); add(at(-1, -1), at(1, 1), at(-1, 1), index, always: true)
        }
      default:
        for i in stride(from: 0, to: f.count - 2, by: 3) {
          let (a, b, c) = (vertex(f[i]), vertex(f[i + 1]), vertex(f[i + 2]))
          if thin { line(a, b, index); line(b, c, index); line(c, a, index) } else { face(a, b, c, index) }
        }
      }
    }
    Painter.drawnFaces = triangles.count; Painter.drawnNodes = done.count
  }

  // MARK: The picture

  private static let spots: [Int: [(Double, Double)]] = [1: [(0.5, 0.5)], 2: [(0.25, 0.25), (0.75, 0.75)], 4: [(0.375, 0.125), (0.875, 0.375), (0.125, 0.625), (0.625, 0.875)]]
  private static let bytes: [UInt8] = (0...4096).map { let c = Float($0) / 4096; return UInt8(((c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1 / 2.4) - 0.055) * 255).rounded()) }

  func picture() -> CGImage? {
    let width = shot.width, height = shot.height, rows = 16, bands = (height + rows - 1) / rows, count = width * height * 4
    guard width > 0, height > 0 else { return nil }
    let out = UnsafeMutablePointer<UInt8>.allocate(capacity: count)
    var lists = [[Int32]](repeating: [], count: bands)
    for (i, t) in triangles.enumerated() where t.bottom >= t.top { for b in Int(t.top) / rows...Int(t.bottom) / rows { lists[b].append(Int32(i)) } }
    let back = backdrop(), sky = Surround(scene.background, ball: false, view: view), fog = (scene.fogColor as? UIColor).map { linear($0.cgColor).xyz } ?? .one
    nonisolated(unsafe) let me = self, target = out, all = lists
    lamps.withUnsafeBufferPointer { lamps in
      nonisolated(unsafe) let stage = Stage(lamps: lamps, ambient: ambient, eye: eye.columns.3.xyz, fogStart: Float(scene.fogStartDistance), fogEnd: Float(scene.fogEndDistance), fogPower: Float(max(scene.fogDensityExponent, 0.001)), fog: fog, around: scene.lightingEnvironment.color == nil ? Surround(scene.lightingEnvironment, ball: true, view: view, soft: true) : nil)
      DispatchQueue.concurrentPerform(iterations: bands) { b in me.band(b * rows, min(height, (b + 1) * rows), all[b], back, sky, stage, target) }
    }
    let data = Data(bytesNoCopy: out, count: count, deallocator: .custom { p, _ in p.assumingMemoryBound(to: UInt8.self).deallocate() })
    guard let provider = CGDataProvider(data: data as CFData) else { return nil }
    return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
  }
  /// The scene's background, stretched over the view.
  private func backdrop() -> (Paint?, SIMD4<Float>) {
    guard scene.background.contents != nil else { return (nil, shot.background) }
    if scene.background.texture != nil { return (Paint(scene.background), shot.background) }
    guard scene.background.color != nil else { return (nil, shot.background) }
    let c = scene.background.seen; return (nil, SIMD4(c.xyz * c.w, c.w))
  }

  private func band(_ from: Int, _ to: Int, _ list: [Int32], _ back: (Paint?, SIMD4<Float>), _ sky: Surround?, _ stage: Stage, _ out: UnsafeMutablePointer<UInt8>) {
    let width = shot.width, spots = Painter.spots[shot.samples]!, n = spots.count, size = width * (to - from) * n
    let colors = UnsafeMutablePointer<SIMD4<Float>>.allocate(capacity: size), depths = UnsafeMutablePointer<Float>.allocate(capacity: size); defer { colors.deallocate(); depths.deallocate() }
    depths.initialize(repeating: 1, count: size); colors.initialize(repeating: back.1, count: size)
    if let sky {
      // Two places on the way to a pixel give its direction, whatever the lens.
      let back = project.inverse
      func ahead(_ x: Float, _ y: Float) -> SIMD3<Float> { let a = back * SIMD4(x, y, 0, 1), b = back * SIMD4(x, y, 0.9, 1); return simd_normalize(b.xyz / b.w - a.xyz / a.w) }
      for y in from..<to { for x in 0..<width {
        let c = SIMD4(sky.at(ahead((Float(x) + 0.5) / Float(width) * 2 - 1, 1 - (Float(y) + 0.5) / Float(shot.height) * 2), blur: 0), 1)
        for s in 0..<n { colors[((y - from) * width + x) * n + s] = c }
      } }
    } else if let paint = back.0 {
      for y in from..<to { for x in 0..<width {
        let c = paint.at(SIMD2((Float(x) + 0.5) / Float(width), (Float(y) + 0.5) / Float(shot.height)), 1 / Float(width)), p = SIMD4(c.xyz * c.w, c.w)
        for s in 0..<n { colors[((y - from) * width + x) * n + s] = p }
      } }
    }
    triangles.withUnsafeBufferPointer { triangles in items.withUnsafeBufferPointer { items in for index in list {
      let t = triangles[Int(index)], x0 = max(0, Int(t.x.min())), x1 = min(width - 1, Int(min(t.x.max(), Double(width)))); guard x0 <= x1 else { continue }
      let look = items[Int(t.item)].look, mask = items[Int(t.item)].mask, over = 1 / t.area
      // How much of each corner is in a point: u for the first, v for the second.
      let ux = (t.y[1] - t.y[2]) * over, uy = (t.x[2] - t.x[1]) * over, u0 = (t.x[1] * t.y[2] - t.x[2] * t.y[1]) * over
      let vx = (t.y[2] - t.y[0]) * over, vy = (t.x[0] - t.x[2]) * over, v0 = (t.x[2] * t.y[0] - t.x[0] * t.y[2]) * over
      let textured = look.diffuse.levels != nil || look.normal != nil || look.emission.levels != nil || look.transparent?.levels != nil || look.specular.levels != nil || look.metal.levels != nil || look.rough.levels != nil || look.multiply?.levels != nil
      // An edge between two triangles belongs to one of them only.
      func owns(_ a: Double, _ b: Double) -> Bool { a > 0 || (a == 0 && b > 0) }
      let eu = owns(ux, uy) ? 0 : 1e-12, ev = owns(vx, vy) ? 0 : 1e-12, ew = owns(-ux - vx, -uy - vy) ? 0 : 1e-12
      for y in max(from, Int(t.top))..<min(to, Int(t.bottom) + 1) {
        // Only the part of the row that can be inside
        var low = Double(x0), high = Double(x1) + 1
        for (a, b, c) in [(ux, uy, u0), (vx, vy, v0), (-ux - vx, -uy - vy, 1 - u0 - v0)] {
          let most = c + max(b * Double(y), b * Double(y + 1))
          if a > 0 { low = max(low, -most / a - 1) } else if a < 0 { high = min(high, -most / a + 1) } else if most < 0 { high = -1 }
        }
        guard high >= low else { continue }
        for x in Int(low)..<min(width, Int(high.rounded(.up)) + 1) {
          let at = ((y - from) * width + x) * n; var hits = 0
          for s in 0..<n {
            let px = Double(x) + spots[s].0, py = Double(y) + spots[s].1, u = ux * px + uy * py + u0, v = vx * px + vy * py + v0, w = 1 - u - v
            if u < eu || v < ev || w < ew { continue }
            let z = Float(u) * t.z.x + Float(v) * t.z.y + Float(w) * t.z.z
            if z > 1 || (look.reads && z >= depths[at + s] && !(look.clear && z == depths[at + s])) { continue }
            hits |= 1 << s; if look.writes { depths[at + s] = z }
          }
          if hits == 0 { continue }
          // The color is that of the middle, or of a point inside when the middle is outside.
          func inside(_ px: Double, _ py: Double) -> SIMD3<Float> { let u = Float(ux * px + uy * py + u0), v = Float(vx * px + vy * py + v0); return SIMD3(u, v, 1 - u - v) }
          var c = inside(Double(x) + 0.5, Double(y) + 0.5)
          if c.min() < 0 { let s = hits.trailingZeroBitCount; c = inside(Double(x) + spots[s].0, Double(y) + spots[s].1) }
          let one = 1 / (c.x * t.w.x + c.y * t.w.y + c.z * t.w.z)
          let world = (t.a.world * c.x + t.b.world * c.y + t.c.world * c.z) * one, normal = t.a.normal * c.x + t.b.normal * c.y + t.c.normal * c.z
          let tint = (t.a.color * c.x + t.b.color * c.y + t.c.color * c.z) * one
          var place = SIMD2<Float>.zero, spread: Float = 0
          if textured {
            place = (t.a.place * c.x + t.b.place * c.y + t.c.place * c.z) * one
            func next(_ dx: Double, _ dy: Double) -> Float {
              let d = SIMD3(c.x + Float(ux * dx + uy * dy), c.y + Float(vx * dx + vy * dy), c.z - Float((ux + vx) * dx + (uy + vy) * dy)), k = 1 / (d.x * t.w.x + d.y * t.w.y + d.z * t.w.z)
              let p = (t.a.place * d.x + t.b.place * d.y + t.c.place * d.z) * k - place; return simd_length(p)
            }
            // Between the two ways, so that a slanted floor stays sharp
            let a = next(1, 0), b = next(0, 1); spread = (a * b).squareRoot()
            if !spread.isFinite { spread = 1 }
          }
          let color = stage.shade(look, mask, world, normal, place, tint, spread, t)
          if color.w <= 0, look.blend == .alpha { continue }
          for s in 0..<n where hits & (1 << s) != 0 {
            let old = colors[at + s]; var new: SIMD4<Float>
            switch look.blend {
            case .alpha: new = look.clear ? color + old * (1 - color.w) : color
            case .add: new = old + color; new.w = min(1, new.w)
            case .subtract: new = SIMD4(simd_max(old.xyz - color.xyz, .zero), old.w)
            case .multiply: new = SIMD4(old.xyz * color.xyz, old.w)
            case .screen: new = SIMD4(color.xyz + old.xyz * (1 - color.xyz), max(old.w, color.w))
            case .replace: new = color
            case .max: new = simd_max(old, color)
            }
            if look.mask != 15 { for (i, bit) in [8, 4, 2, 1].enumerated() where look.mask & bit == 0 { new[i] = old[i] } }
            colors[at + s] = new
          }
        }
      }
    } } }
    let share = 4096 / Float(n)
    Painter.bytes.withUnsafeBufferPointer { bytes in
      for i in 0..<width * (to - from) {
        // What is brighter than white is white before the samples come together, as on a screen's own buffer.
        var c = simd_min(colors[i * n], .one); for s in 1..<max(n, 1) where s < n { c += simd_min(colors[i * n + s], .one) }
        let p = out + (from * width + i) * 4, a = c.w / Float(n)
        if a >= 0.999 { for k in 0..<3 { p[k] = bytes[Int(max(0, min(4096, c[k] * share)))] }; p[3] = 255 } else if a <= 0 { p[0] = 0; p[1] = 0; p[2] = 0; p[3] = 0 } else {
          for k in 0..<3 { p[k] = UInt8(Float(bytes[Int(max(0, min(4096, c[k] * share / a)))]) * a) }; p[3] = UInt8(a * 255)
        }
      }
    }
  }
}
extension SCNNode { func camera(below n: SCNNode) -> SCNCamera? { var out: SCNCamera?; n.walk { out = $0.camera; return out != nil }; return out } }
