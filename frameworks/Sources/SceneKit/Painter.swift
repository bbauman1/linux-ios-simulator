@_implementationOnly import CBullet
import CoreImage
import Metal
func corners(_ b: (min: SIMD3<Float>, max: SIMD3<Float>)) -> [SIMD3<Float>] {
  var out: [SIMD3<Float>] = []
  for x in [b.min.x, b.max.x] { for y in [b.min.y, b.max.y] { for z in [b.min.z, b.max.z] { out.append(SIMD3(x, y, z)) } } }
  return out
}
/// Whether a box is wholly off one side of what a camera sees.
func outside(_ box: (min: SIMD3<Float>, max: SIMD3<Float>), _ m: simd_float4x4) -> Bool {
  // How far the corner that reaches farthest is over each side: a sum over the three directions, so no corner has to be looked at.
  let middle = m * SIMD4((box.min + box.max) / 2, 1), half = (box.max - box.min) / 2, a = m.columns.0 * half.x, b = m.columns.1 * half.y, c = m.columns.2 * half.z
  let one = SIMD3(repeating: middle.w), over = middle.xyz - one, under = middle.xyz + one
  func most(_ sign: Float) -> SIMD3<Float> { simd_abs(a.xyz + sign * a.w) + simd_abs(b.xyz + sign * b.w) + simd_abs(c.xyz + sign * c.w) }
  let far = over - most(-1), near = under + most(1); return far.max() > 0 || near.min() < 0
}
/// The same box after a turn, a move or a stretch, as wide as it needs to be.
func covering(_ box: (min: SIMD3<Float>, max: SIMD3<Float>), _ m: simd_float4x4) -> (min: SIMD3<Float>, max: SIMD3<Float>) {
  let middle = m.point((box.min + box.max) / 2), half = (box.max - box.min) / 2
  let r = simd_abs(m.columns.0.xyz) * half.x + simd_abs(m.columns.1.xyz) * half.y + simd_abs(m.columns.2.xyz) * half.z; return (middle - r, middle + r)
}

// Draws a scene on the CPU. Every row band of the picture is drawn by itself, so all cores can work.

struct Shot {
  var width: Int, height: Int, samples: Int, background: SIMD4<Float>, defaultLight: Bool, pointOfView: SCNNode?, time: Double, sceneTime: Double, scale: Float, technique: SCNTechnique? = nil
}


/// A material as the shaders want it.
private final class Finish {
  var look = Look(), values = MaterialValues(), textures: [(Int, any MTLTexture, (any MTLSamplerState)?)] = [], modifiers: Modifiers?, program: SCNProgram?
  var bothSides: Bool, frontCulled: Bool, blend: SCNBlendMode, reads: Bool, writes: Bool, clear = false, mask: Int, thin: Bool
  var cull: MTLCullMode { bothSides ? .none : frontCulled ? .front : .back }
  init(_ m: SCNMaterial, _ g: SCNGeometry?, opacity o: Float) {
    thin = m.fillMode == .lines; bothSides = m.isDoubleSided; frontCulled = m.cullMode == .front; blend = m.blendMode; reads = m.readsFromDepthBuffer; writes = m.writesToDepthBuffer; mask = m.colorBufferWriteMask.rawValue
    let model: Look.Model = switch m.lightingModel { case .constant: .constant; case .lambert: .lambert; case .phong: .phong; case .physicallyBased: .physical; case .shadowOnly: .shadow; default: .blinn }
    look.model = model.rawValue
    func put(_ p: SCNMaterialProperty, _ slot: Int, _ path: WritableKeyPath<MaterialValues, PropertyValues>) {
      let c = simd_float4x4(p.contentsTransform), strength = p.seenIntensity
      if let t = p.texture { textures.append((slot, t.picture, Drawing.sampler(p))); look.pictures |= 1 << Int32(slot) } else { values[keyPath: path].color = p.seen }
      values[keyPath: path].x = SIMD4(c.columns.0.x, c.columns.1.x, c.columns.3.x, strength); values[keyPath: path].y = SIMD4(c.columns.0.y, c.columns.1.y, c.columns.3.y, 0)
    }
    func has(_ p: SCNMaterialProperty) -> Bool { !(p.contents == nil || p.contents is NSNull) }
    put(m.diffuse, 0, \.diffuse); put(m.emission, 3, \.emission)
    if !m.locksAmbientWithDiffuse, has(m.ambient) { put(m.ambient, 1, \.ambient); look.flags |= Look.Flag.ambient }
    if has(m.specular) { put(m.specular, 2, \.specular); if m.specular.texture != nil || simd_length_squared(values.specular.color.xyz) > 0 { look.flags |= Look.Flag.specular } }
    if has(m.transparent) { put(m.transparent, 4, \.transparent); look.flags |= Look.Flag.transparent } else { values.transparent.color = .one }
    if has(m.multiply), m.multiply.color != .one || m.multiply.intensity != 1 { put(m.multiply, 6, \.multiply); look.flags |= Look.Flag.multiply } else { values.multiply.color = .one }
    if m.normal.texture != nil { put(m.normal, 7, \.normal) }
    if model == .physical { put(m.metalness, 8, \.metalness); put(m.roughness, 9, \.roughness) }
    if has(m.ambientOcclusion) { put(m.ambientOcclusion, 10, \.occlusion); look.flags |= Look.Flag.occlusion }
    if has(m.selfIllumination), m.selfIllumination.color != SIMD4(0, 0, 0, 1) { put(m.selfIllumination, 11, \.glow); look.flags |= Look.Flag.glow }
    if m.transparencyMode == .rgbZero { look.flags |= Look.Flag.rgbZero }
    if m.reflective.color == nil, let around = Around(m.reflective, ball: true), let picture = around.picture { look.mirror = around.kind; textures.append((13, picture, nil)); values.reflective.x.w = m.reflective.seenIntensity }
    else if has(m.reflective) { values.reflective.color = m.reflective.seen; if values.reflective.color.xyz != .zero { look.mirror = 4 } }
    let opacity = o * (blend == .alpha ? m.seenTransparency : 1); values.numbers = SIMD4(Float(m.shininess) * 128, opacity, Float(m.fresnelExponent), bothSides ? 1 : 0)   // the other ways to mix ignore the transparency
    let seeThrough = m.diffuse.texture.map { !$0.opaque } ?? (values.diffuse.color.w < 0.999)
    clear = opacity < 0.999 || look.flags & Look.Flag.transparent != 0 || blend != .alpha || model == .shadow || seeThrough
    if m.shaderModifiers?.isEmpty == false || g?.shaderModifiers?.isEmpty == false {
      modifiers = Modifiers(g?.shaderModifiers ?? [:], m.shaderModifiers ?? [:])
      if let said = modifiers?.parsed.transparent { clear = said || blend != .alpha }
    }
    program = m.program ?? g?.program; if program?.vertexFunctionName == nil { program = nil }; if let program { clear = !program.isOpaque || blend != .alpha; modifiers = nil }
    if m._toned { look.flags |= Look.Flag.toned }
    if !clear { look.flags |= Look.Flag.solid }
  }
}
private struct Item { var node: SCNNode, geometry: SCNGeometry, mesh: Mesh, world: simd_float4x4, part: Int, finish: Finish, order: Int, distance: Float, mask: Int, casts: Bool, group: Int? = nil }

final class Painter {
  private let shot: Shot, scene: SCNScene
  /// All items, and those that the camera sees, in the order in which they are drawn.
  private var items: [Item] = [], seen: [Int] = [], lamps: [LampValues] = [], masks: [Int] = [], shadows: [Int: any MTLTexture] = [:], ambient = SIMD3<Float>.zero, eye = simd_float4x4.same, camera: SCNCamera?, plainLight = false, view = simd_float4x4.same
  private(set) var project = simd_float4x4.same
  /// Filters of nodes. What such a node holds is drawn by itself: its items have the number here as their group.
  private var filtered: [[CIFilter]] = []
  private var lens = simd_float4x4.same
  static var drawnFaces = 0, drawnNodes = 0

  /// For the blocks of programs, which want one
  var renderer: SCNRenderer?
  private let canvas: Canvas, buffer: any MTLCommandBuffer
  init(_ scene: SCNScene, _ shot: Shot, _ canvas: Canvas = Canvas(), _ buffer: (any MTLCommandBuffer)? = nil) { (self.scene, self.shot, self.canvas) = (scene, shot, canvas); self.buffer = buffer ?? Drawing.queue.makeCommandBuffer()!; prepare() }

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
    // Many nodes often share a few materials.
    struct Same: Hashable { var material: ObjectIdentifier, geometry: ObjectIdentifier?, opacity: Float }
    // What is seen, if that doesn't depend on how far the scene reaches
    let whole = lens.automaticallyAdjustsZRange ? nil : lens.projection(Float(shot.width) / Float(max(shot.height, 1))) * view, bare = SCNMaterial()
    items.reserveCapacity(canvas.count)
    var finishes: [Same: Finish] = [:], last: (Same, Finish)?
    func finish(_ m: SCNMaterial, _ g: SCNGeometry, _ opacity: Float) -> Finish {
      let key = Same(material: ObjectIdentifier(m), geometry: g.program != nil || g.shaderModifiers?.isEmpty == false ? ObjectIdentifier(g) : nil, opacity: opacity)
      if let last, last.0 == key { return last.1 }
      let one = finishes[key] ?? Finish(m, g, opacity: opacity); finishes[key] = one; last = (key, one); return one
    }
    var within: Int?
    func visit(_ n: SCNNode, _ up: simd_float4x4, _ opacity: Float) {
      if n.isHidden { return }
      let outer = within; defer { within = outer }; if outer == nil, let filters = n.filters, !filters.isEmpty { within = filtered.count; filtered.append(filters.map { $0.copy() as? CIFilter ?? $0 }) }
      let pose = n.seen(at: shot.time), alpha = opacity * max(0, min(1, pose.opacity)); if alpha <= 0 { return }
      let m = n.constraints?.isEmpty ?? true ? up * n.local(pose) : n.drawnWorld(at: shot.time)
      if let light = n.light { lights.append((light, m)) }
      if var g = n.geometry, n.categoryBitMask & lens.categoryBitMask != 0 {
        let first = g.mesh.box, center = m.point((first.min + first.max) / 2), distance = simd_length(center - eye.columns.3.xyz)
        if let levels = g.levelsOfDetail, let level = levels.filter({ $0.worldSpaceDistance > 0 && Float($0.worldSpaceDistance) <= distance }).max(by: { $0.worldSpaceDistance < $1.worldSpaceDistance }) { if let other = level.geometry { g = other } else { return n.childNodes.forEach { visit($0, m, alpha) } } }
        let (mesh, m) = n.shape(g, m, at: shot.time)
        let shades = n.castsShadow && SCNLight.anyShadows
        if let whole, !shades, n.clouds.isEmpty, outside(mesh.box, whole * m) { for c in n.children { visit(c, m, alpha) }; return }
        let ahead = covering(mesh.box, view * m); reach = (min(reach.0, -ahead.max.z), max(reach.1, -ahead.min.z))
        if shades, !(g is SCNFloor) { let b = covering(mesh.box, m); casters = casters.map { (simd_min($0.min, b.min), simd_max($0.max, b.max)) } ?? b }
        for part in mesh.parts.indices {
          let material = g.material(for: part) ?? bare
          items.append(Item(node: n, geometry: g, mesh: mesh, world: m, part: part, finish: finish(material, g, alpha), order: n.renderingOrder, distance: distance, mask: n.categoryBitMask, casts: n.castsShadow, group: within))
        }
      }
      for cloud in n.clouds {
        cloud.draw(cloud.frame ?? m, eye, shot.time) { mesh, one in
          let finish = Finish(one.system.material, nil, opacity: alpha); finish.clear = true; finish.look.flags &= ~Look.Flag.solid; one.shape.materials = []
          let ahead = covering(mesh.box, view); reach = (min(reach.0, -ahead.max.z), max(reach.1, -ahead.min.z))
          items.append(Item(node: n, geometry: one.shape, mesh: mesh, world: .same, part: 0, finish: finish, order: n.renderingOrder, distance: simd_length((mesh.box.min + mesh.box.max) / 2 - eye.columns.3.xyz), mask: n.categoryBitMask, casts: false, group: within))
        }
      }
      for c in n.children { visit(c, m, alpha) }
    }
    visit(scene.rootNode, .same, 1); canvas.count = items.count
    self.lens = lens.projection(Float(shot.width) / Float(max(shot.height, 1)), reach: reach); project = self.lens * view
    // First what covers, from the front; then what lets light through, from the back.
    struct Turn { var order: Int, clear: Bool, distance: Float, index: Int }
    var turns: [Turn] = []; turns.reserveCapacity(items.count)
    for (i, item) in items.enumerated() where !outside(item.mesh.box, project * item.world) { let clear = item.finish.clear; turns.append(Turn(order: item.order, clear: clear, distance: clear ? -item.distance : item.distance, index: i)) }
    turns.sort { $0.order != $1.order ? $0.order < $1.order : $0.clear != $1.clear ? $1.clear : $0.distance != $1.distance ? $0.distance < $1.distance : $0.index < $1.index }
    seen = turns.map(\.index)
    group()

    // What is around a scene lights it too, so such a scene gets no light of its own.
    if shot.defaultLight, scene.lightingEnvironment.contents == nil, !lights.contains(where: { $0.0.type != .ambient && $0.0.type != .probe }) { let ahead = SCNLight(); ahead.type = .directional; lights.append((ahead, eye)); plainLight = true }
    for (light, m) in lights {
      let color = light.light, way = simd_length(m.columns.2.xyz) > 0 ? -simd_normalize(m.columns.2.xyz) : SIMD3(0, 0, -1), place = m.columns.3.xyz, kind: Float
      switch light.type { case .ambient: ambient += color; continue; case .probe: continue; case .directional: kind = 1; case .spot: kind = 2; default: kind = 0 }
      guard lamps.count < 32 else { Missing.tell("a scene with more than 32 lights is drawn with the first 32."); break }
      let inner = Float(light.spotInnerAngle) * .pi / 360, outer = max(Float(light.spotOuterAngle) * .pi / 360, inner + 0.001)
      var lamp = LampValues(light: SIMD4(color, kind), place: view * SIMD4(place, 1), way: view * SIMD4(way, 0), reach: SIMD4(Float(light.attenuationStartDistance), Float(light.attenuationEndDistance), Float(light.attenuationFalloffExponent), 0), cone: SIMD4(cos(inner), cos(outer), Float(light.shadowSampleCount), light.shadowMode == .deferred ? 1 : 0))
      if light.castsShadow, kind != 0, let casters, shadows.count < 4 { cast(light, m, casters, outer, &lamp); }
      if lamp.map.x > 0, lamps.count > 3 {   // the shaders look for shadows at the first four
        let free = (0..<4).first { shadows[$0] == nil }!; shadows[free] = shadows[lamps.count]; shadows[lamps.count] = nil
        lamps.append(lamps[free]); masks.append(masks[free]); lamps[free] = lamp; masks[free] = light.categoryBitMask; continue
      }
      lamps.append(lamp); masks.append(light.categoryBitMask)
    }
  }

  /// Whether two items differ only in their places, so that they can be drawn at once.
  private func alike(_ a: Item, _ b: Item) -> Bool { a.finish === b.finish && a.mesh === b.mesh && a.part == b.part && a.mask == b.mask && a.order == b.order }
  /// Brings items that are alike together, where many of them cover what is behind. They stay roughly in their order from the front.
  private func group() {
    struct Like: Hashable { var finish: ObjectIdentifier, mesh: ObjectIdentifier, part: Int, mask: Int }
    let end = seen.firstIndex { items[$0].finish.clear || items[$0].order != items[seen[0]].order } ?? seen.count; guard end > 256 else { return }
    let slab = max(256, (end + 7) / 8)
    for start in stride(from: 0, to: end, by: slab) {
      let range = start..<min(start + slab, end); var kinds: [Like: Int] = [:], lists: [[Int]] = [], last: (item: Item, kind: Int)?
      for index in seen[range] {
        let item = items[index]; if let last, alike(last.item, item) { lists[last.kind].append(index); continue }
        let like = Like(finish: ObjectIdentifier(item.finish), mesh: ObjectIdentifier(item.mesh), part: item.part, mask: item.mask), kind = kinds[like] ?? lists.count
        if kind == lists.count { kinds[like] = kind; lists.append([]) }; lists[kind].append(index); last = (item, kind)
      }
      seen.replaceSubrange(range, with: lists.joined())
    }
  }

  private func cast(_ light: SCNLight, _ m: simd_float4x4, _ box: (min: SIMD3<Float>, max: SIMD3<Float>), _ outer: Float, _ lamp: inout LampValues) {
    let p = m.parts, back: simd_float4x4, lens: simd_float4x4, middle = (box.min + box.max) / 2, r = max(simd_length(box.max - box.min) / 2, 1e-3)
    var wideness = r
    if light.type == .directional, !light.automaticallyAdjustsShadowProjection {
      // The app says itself which box in front of the light the map covers.
      let near = Float(light.zNear), far = max(Float(light.zFar), near + 1e-3); wideness = max(Float(light.orthographicScale), 1e-3)
      back = simd_float4x4(position: p.position, p.turn, scale: .one).inverse
      lens = simd_float4x4(columns: (SIMD4(1 / wideness, 0, 0, 0), SIMD4(0, 1 / wideness, 0, 0), SIMD4(0, 0, -2 / (far - near), 0), SIMD4(0, 0, -(far + near) / (far - near), 1)))
    } else if light.type == .directional {
      // Shadows end at some distance from the camera. Where that takes in less than everything, the map covers only so much, and is finer.
      let far = Float(light.maximumShadowDistance), ahead = -eye.columns.2.xyz, side = far / max(min(self.lens.columns.0.x, self.lens.columns.1.y), 1e-3), near = far > 0 && light.maximumShadowDistance < 100 ? (far * far / 4 + 2 * side * side).squareRoot() : .infinity
      let center = near < r ? eye.columns.3.xyz + ahead * (far / 2) : middle, deep = near < r ? r + simd_length(center - middle) : r; wideness = min(near, r)
      back = simd_float4x4(position: center, p.turn, scale: .one).inverse
      lens = simd_float4x4(columns: (SIMD4(1 / wideness, 0, 0, 0), SIMD4(0, 1 / wideness, 0, 0), SIMD4(0, 0, -1 / deep, 0), SIMD4(0, 0, 0, 1)))
    } else {
      back = simd_float4x4(position: p.position, p.turn, scale: .one).inverse
      let far = simd_length(middle - p.position) + r, near = max(far / 200, min(Float(light.zNear), far / 2)), f = 1 / tan(min(outer, 1.5))
      lens = simd_float4x4(columns: (SIMD4(f, 0, 0, 0), SIMD4(0, f, 0, 0), SIMD4(0, 0, -(far + near) / (far - near), -1), SIMD4(0, 0, -2 * far * near / (far - near), 0)))
    }
    let size = light.shadowMapSize.width > 0 ? min(4096, Int(light.shadowMapSize.width)) : 1024, tint = (light.shadowColor as? UIColor).map { linear($0.cgColor) } ?? SIMD4(0, 0, 0, 1)
    // How wide one place of the map is: everywhere the same, or growing with the distance
    let even = light.type == .directional, wide = even ? 2 * wideness / Float(size) : 0, narrow = even ? 0 : 2 * tan(min(outer, 1.5)) / Float(size), all = Painter.halves * lens * back
    lamp.tint = tint; lamp.map = SIMD4(Float(size), Float(light.shadowRadius), wide, narrow); lamp.shadow = all * eye
    let pass = MTLRenderPassDescriptor(), index = lamps.count; pass.depthAttachment.texture = canvas.texture("shadow \(index)", .depth32Float, size, size); pass.depthAttachment.loadAction = .clear; pass.depthAttachment.storeAction = .store; pass.depthAttachment.clearDepth = 1
    guard let map = pass.depthAttachment.texture, let way = Drawing.pipeline(Way(vertex: "scn_depth", fragment: nil, blend: nil, modifiers: nil)), let e = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
    e.setRenderPipelineState(way); e.setDepthStencilState(Drawing.depth(reads: true, writes: true, equal: false)); shadows[index] = map
    for item in items where item.casts && item.finish.look.model != Look.Model.shadow.rawValue && item.mask & light.categoryBitMask != 0 && !(item.geometry is SCNFloor) {
      let part = item.mesh.parts[item.part]; guard part.type != .line, part.type != .point, let points = item.mesh.buffers.points, let faces = item.mesh.buffers.faces[item.part] else { continue }
      var place = all * item.world; e.setVertexBytes(&place, length: 64, index: 0); e.setVertexBuffer(points, offset: 0, index: 2)
      e.drawIndexedPrimitives(type: .triangle, indexCount: part.faces.count / 3 * 3, indexType: .uint32, indexBuffer: faces, indexBufferOffset: 0)
    }
    e.endEncoding()
  }
  /// From depths between -1 and 1 to ones between 0 and 1.
  private static let halves = simd_float4x4(columns: (SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 0.5, 0), SIMD4(0, 0, 0.5, 1)))

  // MARK: The picture

  func picture() -> CGImage? {
    guard let t = draw() else { return nil }
    return _simPixels(t, opaque: false, linear: false) { if canvas.keepsBelow { canvas.below = Below($0, t.width, t.height, $1) }; return CGImage._sim(rgba: $0, width: t.width, height: t.height, bytesPerRow: $1, opaque: isOpaque) }
  }
  private var isOpaque: Bool { shot.background.w >= 0.999 }

  /// Draws everything, and returns what it drew into.
  private func draw() -> (any MTLTexture)? {
    let width = shot.width, height = shot.height; guard width > 0, height > 0 else { return nil }
    let effects = shot.pointOfView?.camera.flatMap { Effects($0, width, height, projection: Painter.halves * lens, canvas) }, techniques = [camera?.technique, shot.technique].compactMap { $0 }
    guard let end = canvas.texture("end", .rgba8Unorm_srgb, width, height), let whole = effects == nil ? end : canvas.texture("whole", .rgba16Float, width, height) else { return nil }
    let depths = effects?.focused == true || techniques.contains(where: \.readsDepth) || !filtered.isEmpty ? canvas.texture("depths", .depth32Float, width, height) : nil   // for what is out of focus, and for passes that ask
    Painter.drawnFaces = 0; Painter.drawnNodes = 0
    if techniques.first?.needsScene ?? true {
      var into = Into(color: whole, depth: depths); into.samples = shot.samples; render(into); for i in filtered.indices { filter(i, whole, depths) }; effects?.run(buffer, canvas, whole, depths, to: end)
    }
    let last = techniques.reduce(end) { run($1, $0, depths) }
    buffer.commit(); buffer.waitUntilCompleted(); effects?.adapt(canvas)
    return last
  }

  /// Where a pass draws the scene, and what it keeps of what is there
  private struct Into {
    var color: any MTLTexture, depth: (any MTLTexture)? = nil, stencil: (any MTLTexture)? = nil, name = ""
    var samples = 1, clears = true, clearsDepth = true, clearsStencil = true
    /// The color to begin with, or nil for the scene's background
    var ground: SIMD4<Float>? = nil, bound: SCNTechnique.Bound? = nil
    var pass: SCNTechnique.Pass? { bound?.pass }
    var group: Int? = nil
  }
  private func attachments(_ into: Into, _ ground: SIMD4<Float>) -> MTLRenderPassDescriptor {
    let pass = MTLRenderPassDescriptor(), first = pass.colorAttachments[0]!, width = into.color.width, height = into.color.height
    if into.samples > 1 { first.texture = canvas.texture("samples" + into.name, into.color.pixelFormat, width, height, samples: into.samples, .renderTarget); first.resolveTexture = into.color; first.storeAction = .multisampleResolve } else { first.texture = into.color; first.storeAction = .store }
    first.loadAction = into.clears ? .clear : .load; first.clearColor = MTLClearColor(red: Double(ground.x), green: Double(ground.y), blue: Double(ground.z), alpha: Double(ground.w))
    let d = pass.depthAttachment!; d.loadAction = into.clearsDepth ? .clear : .load; d.clearDepth = 1; d.storeAction = .dontCare
    if let depth = into.depth, into.samples == 1 { d.texture = depth; d.storeAction = .store } else {
      d.texture = canvas.texture("depth" + into.name, .depth32Float, width, height, samples: into.samples); if let depth = into.depth { d.resolveTexture = depth; d.storeAction = .multisampleResolve }
    }
    if into.pass?.usesStencil == true {
      let s = pass.stencilAttachment!; s.texture = into.samples == 1 ? into.stencil ?? canvas.texture("stencil" + into.name, .stencil8, width, height) : canvas.texture("stencil" + into.name, .stencil8, width, height, samples: into.samples); s.loadAction = into.clearsStencil ? .clear : .load; s.storeAction = .store
    }
    return pass
  }

  /// Draws the nodes of a group into a picture of their own, puts their filters on it, and lays it over the rest. What is nearer hides them, as it is in the depths already.
  private func filter(_ group: Int, _ onto: any MTLTexture, _ depths: (any MTLTexture)?) {
    let width = onto.width, height = onto.height, filters = filtered[group], name = " filtered \(group)"
    guard self.seen.contains(where: { items[$0].group == group }), let own = canvas.texture("own" + name, .rgba8Unorm_srgb, width, height), let done = canvas.texture("done" + name, .rgba8Unorm_srgb, width, height) else { return }
    var into = Into(color: own, depth: depths, name: name); into.group = group; into.ground = .zero; into.clearsDepth = depths == nil; render(into)
    nonisolated(unsafe) let from = own, to = done
    _simRun(buffer) {
      let whole = CGRect(x: 0, y: 0, width: width, height: height); guard let first = CIImage(mtlTexture: from) else { return }
      let image = filters.reduce(first) { $1.setValue($0, forKey: kCIInputImageKey); return $1.outputImage ?? $0 }
      Painter.filters.render(image, to: to, commandBuffer: nil, bounds: whole, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
    }
    let pass = MTLRenderPassDescriptor(), first = pass.colorAttachments[0]!; first.texture = onto; first.loadAction = .load; first.storeAction = .store
    pass.depthAttachment.texture = canvas.texture("depth" + name, .depth32Float, width, height); pass.depthAttachment.loadAction = .clear; pass.depthAttachment.clearDepth = 1; pass.depthAttachment.storeAction = .dontCare
    guard let way = Drawing.pipeline(Way(vertex: "scn_sky_vertex", fragment: "scn_over", blend: .alpha, color: onto.pixelFormat, modifiers: nil)), let e = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
    e.setRenderPipelineState(way); e.setDepthStencilState(Drawing.depth(reads: false, writes: false, equal: false)); e.setCullMode(.none); e.setFragmentTexture(done, index: 0); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
  }
  nonisolated(unsafe) private static let filters = CIContext()

  /// The passes of a technique. Returns what its color went into in the end.
  private func run(_ technique: SCNTechnique, _ color: any MTLTexture, _ depth: (any MTLTexture)?) -> any MTLTexture {
    var now: [String: any MTLTexture] = ["COLOR": color]; now["DEPTH"] = depth; let scale = Double(shot.scale)
    var fresh = Set(technique.passes.compactMap(\.depth)); fresh.remove("DEPTH")   // nothing is in these yet
    for (number, pass) in technique.passes.enumerated() {
      let owner = pass.owner
      func key(_ name: String) -> String { name == "COLOR" || name == "DEPTH" ? name : owner.label + name }
      func size(_ name: String?) -> (Int, Int)? { name.flatMap { $0 == "COLOR" || $0 == "DEPTH" ? (shot.width, shot.height) : owner.targets[$0]?.pixels(shot.width, shot.height) } }
      guard let (width, height) = size(pass.color) ?? size(pass.depth) ?? size(pass.stencil) else { Missing.tell("the technique's pass \(pass.name) draws into nothing."); continue }
      var pictures: [String: any MTLTexture] = [:]
      for (name, input) in pass.inputs { if let t = now[key(input.from)] ?? canvas.front[key(input.from)] { pictures[name] = t } }
      // What a pass reads it can't draw into, so there are two of it, in turns.
      let to = pass.color.map(key) ?? "nothing", format = pass.color == nil ? .r8Unorm : pass.color.flatMap { owner.targets[$0]?.format } ?? .rgba8Unorm_srgb, before = now[to] ?? canvas.front[to], names = ["\(to) 0", "\(to) 1"]
      let isRead = before.map { b in pictures.values.contains { $0 === b } } ?? false
      guard let target = before.flatMap({ !isRead && $0.width == width && $0.height == height && $0.pixelFormat == format ? $0 : nil }) ?? names.lazy.compactMap({ self.canvas.texture($0, format, width, height) }).first(where: { $0 !== before }) else { continue }
      var into = Into(color: target, name: " \(number) \(owner.label)"); into.bound = .init(pass: pass, pictures: pictures); into.samples = pass.samples
      // Only what covers everything needs nothing of before.
      into.clears = pass.clears && pass.mix == nil && pass.viewport == nil || before == nil || pass.what != .quad && pass.clears; into.ground = pass.backdrop ? nil : pass.ground ?? .zero
      if !into.clears, let before, before !== target, before.width == width, before.height == height, before.pixelFormat == format, let e = buffer.makeBlitCommandEncoder() { e.copy(from: before, to: target); e.endEncoding() }
      if !into.clears { into.samples = 1 }
      if let name = pass.depth, let d = key(name) == "DEPTH" ? depth : canvas.texture(key(name), .depth32Float, width, height), d.width == width, d.height == height { into.depth = d; into.clearsDepth = pass.clearsDepth || fresh.remove(name) != nil; now[key(name)] = d }
      if let name = pass.stencil { let first = now[key(name) + " stencil"] == nil; into.stencil = canvas.texture(key(name) + " stencil", .stencil8, width, height); now[key(name) + " stencil"] = into.stencil; into.clearsStencil = pass.clearsStencil || first }
      if pass.what == .quad { sheet(into, scale) } else if let name = pass.eye, let eye = scene.rootNode.childNode(withName: name, recursively: true), eye !== shot.pointOfView {
        var other = shot; other.pointOfView = eye; let room = canvas.others[into.name] ?? Canvas(); canvas.others[into.name] = room
        let p = Painter(scene, other, room, buffer); p.renderer = renderer; p.render(into); SCNBillboardConstraint.camera = self.eye
      } else { render(into) }
      if pass.color != nil { now[to] = target; if to != "COLOR" { canvas.front[to] = target } }
    }
    return now["COLOR"] ?? color
  }
  /// A pass that draws one rectangle over everything
  private func sheet(_ into: Into, _ scale: Double) {
    guard let bound = into.bound, let program = bound.pass.program, let s = program.shaders(way(of: bound.pass, into)), let e = buffer.makeRenderCommandEncoder(descriptor: attachments(into, into.ground ?? shot.background)) else { return }
    view(e, bound.pass, scale); e.setRenderPipelineState(s.state); e.setDepthStencilState(bound.pass.compare == nil && bound.pass.front == nil ? Drawing.depth(reads: false, writes: bound.pass.depth != nil && bound.pass.writesDepth != false, equal: false) : bound.pass.state(reads: false, writes: bound.pass.depth != nil, equal: false)); e.setCullMode(.none)
    let one = simd_float4x4.same, node = NodeValues(model: one, inverseModel: one, modelView: one, inverseModelView: one, normal: one, all: one, inverseAll: one, box: (SIMD3(-1, -1, 0), SIMD3(1, 1, 0)), worldBox: (SIMD3(-1, -1, 0), SIMD3(1, 1, 0)))
    program.bind(e, s, .init(frame: frame(Painter.halves * lens, into.color.width, into.color.height), node: node, of: scene.rootNode, geometry: Painter.nothing, material: nil, renderer: renderer ?? SCNRenderer(device: Drawing.device, options: nil), onMaterial: false, bound: bound), SCNProgram.Written())
    for a in s.attributes {
      let slot = SCNProgram.slot(a)
      switch a {
      case 0: e.setVertexBytes([SIMD3<Float>(-1, -1, 0), SIMD3(1, -1, 0), SIMD3(-1, 1, 0), SIMD3(1, 1, 0)], length: 64, index: slot)
      case 6...: e.setVertexBytes([SIMD2<Float>(0, 1), SIMD2(1, 1), SIMD2(0, 0), SIMD2(1, 0)], length: 32, index: slot)
      default: e.setVertexBytes([SIMD4<Float>](repeating: a == 1 ? SIMD4(0, 0, 1, 0) : a == 3 ? .one : .zero, count: 4), length: 64, index: slot)
      }
    }
    e.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4); e.endEncoding()
  }
  nonisolated(unsafe) private static let nothing = SCNGeometry()
  private func view(_ e: any MTLRenderCommandEncoder, _ pass: SCNTechnique.Pass, _ scale: Double) {
    if let v = pass.viewport { e.setViewport(MTLViewport(originX: v[0] * scale, originY: v[1] * scale, width: v[2] * scale, height: v[3] * scale, znear: 0, zfar: 1)) }
    if pass.front != nil { e.setStencilReferenceValues(front: pass.reference.0, back: pass.reference.1) }
  }
  private func way(of pass: SCNTechnique.Pass, _ into: Into) -> Way { Way(vertex: "", fragment: pass.program?.fragmentFunctionName, blend: nil, samples: into.samples, color: into.color.pixelFormat, modifiers: nil, mix: pass.mix, stencil: pass.usesStencil) }

  private func frame(_ projection: simd_float4x4, _ width: Int, _ height: Int) -> FrameValues {
    var frame = FrameValues()
    frame.view = view; frame.inverseView = eye; frame.projection = projection; frame.viewProjection = projection * view; frame.ambient = SIMD4(ambient, 1)
    frame.viewToCube = simd_float4x4(columns: (SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, -1, 0), SIMD4(0, 0, 0, 1))) * simd_float4x4(columns: (eye.columns.0, eye.columns.1, eye.columns.2, SIMD4(0, 0, 0, 1)))
    let start = Float(scene.fogStartDistance), stop = Float(scene.fogEndDistance), k = 1 / max(stop - start, 1e-6)
    frame.fog = SIMD3(-k, 1 + start * k, Float(max(scene.fogDensityExponent, 0.001))); frame.fogColor = (scene.fogColor as? UIColor).map { linear($0.cgColor) } ?? .one
    let time = Float(shot.sceneTime); frame.time = time; frame.sinTime = sin(time); frame.cosTime = cos(time); frame.random = Float.random(in: 0..<1); frame.size = SIMD4(Float(width), Float(height), 1 / Float(width), 1 / Float(height))
    frame.inverseProjection = projection.inverse; frame.inverseViewProjection = frame.viewProjection.inverse; frame.inverseSize = SIMD2(1 / Float(width), 1 / Float(height))
    return frame
  }
  /// Draws the scene, or what a technique's pass wants of it.
  private func render(_ into: Into) {
    let projection = Painter.halves * lens, samples = into.samples, format = into.color.pixelFormat, pass = into.pass, seen = pass.map { p in self.seen.filter { takes(items[$0], p) } } ?? (filtered.isEmpty ? self.seen : self.seen.filter { items[$0].group == into.group })
    var ground = into.ground ?? shot.background; let plain = scene.background.contents == nil || scene.background.contents is NSNull ? nil : scene.background.color
    if into.ground == nil, plain != nil { let c = scene.background.seen; ground = SIMD4(c.xyz * c.w, c.w) }
    let all = attachments(into, ground), fogged = scene.fogEndDistance > 0
    var sky = into.ground == nil && into.clears && plain == nil && scene.background.contents != nil && !(scene.background.contents is NSNull)
    if sky, let target = all.colorAttachments[0]!.texture, fillSky(target) { sky = false; all.colorAttachments[0]!.loadAction = .load }
    guard let e = buffer.makeRenderCommandEncoder(descriptor: all) else { return }
    if let pass { view(e, pass, Double(shot.scale)) }
    var frame = frame(projection, into.color.width, into.color.height)


    let around = scene.lightingEnvironment.color == nil ? Around(scene.lightingEnvironment, ball: false) : nil, sides = items.contains { $0.finish.look.model == Look.Model.physical.rawValue } ? around?.reflected() : nil, steady = scene.lightingEnvironment.contents == nil ? scene._usualLight.map { l in [l.x, l.y, l.z, l.w, 0, 0, 0, 0, 0].map { SIMD4($0, $0, $0, 0) } } : nil, usual = around == nil && (plainLight || steady != nil)
    var stage = StageValues(count: SIMD4(Int32(lamps.count), 0, 0, 0), around: SIMD4(scene.lightingEnvironment.seenIntensity, Float(Around.levels - 1), 0, 0)), soft = (usual ? steady ?? Around.usual : sides == nil ? nil : around?.soft().map { $0 * stage.around.x }) ?? Array(repeating: .zero, count: 9)
    let lampBuffer = lamps.isEmpty ? nil : Drawing.device.makeBuffer(bytes: lamps, length: MemoryLayout<LampValues>.stride * lamps.count, options: [])
    func common() {
    e.setVertexBytes(&frame, length: MemoryLayout<FrameValues>.stride, index: 0); e.setFragmentBytes(&frame, length: MemoryLayout<FrameValues>.stride, index: 0)
    e.setFragmentBytes(&stage, length: MemoryLayout<StageValues>.stride, index: 3); e.setFragmentBytes(&soft, length: 144, index: 5)
    if lamps.isEmpty { e.setFragmentBytes([LampValues(light: .zero, place: .zero, way: .zero, reach: .zero, cone: .zero)], length: MemoryLayout<LampValues>.stride, index: 4) }
    else { e.setFragmentBuffer(lampBuffer, offset: 0, index: 4) }
    if let sides { e.setFragmentTexture(sides, index: 12) }
    if let any = shadows.values.first { for i in 0..<4 { e.setFragmentTexture(shadows[i] ?? any, index: 14 + i) } }
    }
    common()

    let way = { (item: Item) in self.way(item, fogged: fogged, around: sides != nil ? 1 : usual ? 4 : 0, samples: samples, format: format, opaque: ground.w >= 0.999, pass: pass) }
    Drawing.ready(Set(items.lazy.filter { $0.finish.modifiers != nil }.map(way)))
    var faces = 0, nodes = Set<ObjectIdentifier>(); let written = SCNProgram.Written()
    // The background comes after what covers it, unless that leaves no trace in the depths.
    let late = seen.allSatisfy { let item = items[$0]; return item.finish.clear || item.finish.writes && item.order == 0 }
    func drawSky() { self.sky(e, into); sky = false; if let sides { e.setFragmentTexture(sides, index: 12) }; e.setFragmentBytes(&frame, length: MemoryLayout<FrameValues>.stride, index: 0) }
    if sky, !late { drawSky() }
    let places = placed(seen); if let places { e.setVertexBuffer(places, offset: 0, index: 1) }
    var at = 0
    while at < seen.count {
      let item = items[seen[at]]; if sky, item.finish.clear || item.order > 0 { drawSky() }
      let mesh = item.mesh, part = mesh.parts[item.part], quads = drawsQuads(item); if part.faces.isEmpty { at += 1; continue }
      // Those that follow and differ only in their places are drawn along.
      let own = item.finish.modifiers != nil || item.finish.program != nil || pass?.program != nil; var count = 1
      if !quads, !own { while at + count < seen.count, alike(item, items[seen[at + count]]) { count += 1 } }
      defer { at += count }
      for i in at..<at + count { nodes.insert(ObjectIdentifier(items[seen[i]].node)) }
      if let program = pass?.program {   // A pass's shaders draw everything in it.
        if let pass, let s = program.shaders(self.way(of: pass, into)) { draw(item, program, s, e, frame, written, into.bound); faces += part.faces.count / 3 }; continue
      }
      if let program = item.finish.program, let s = program.shaders(Way(vertex: "", fragment: program.fragmentFunctionName, blend: item.finish.clear ? item.finish.blend : nil, mask: way(item).mask, samples: samples, color: format, modifiers: nil, mix: pass?.mix, stencil: pass?.usesStencil == true)) {
        draw(item, program, s, e, frame, written, into.bound); faces += part.faces.count / 3
        // Its arguments took the places of SceneKit's.
        common(); if let places { e.setVertexBuffer(places, offset: 0, index: 1) }; continue
      }
      var values = item.finish.values
      for (i, mask) in masks.enumerated() where mask & item.mask != 0 && !(usual && steady == nil && item.finish.look.model == Look.Model.physical.rawValue) { values.lights.x |= 1 << Int32(i) }
      var way = way(item), look = way.look, made = Drawing.pipeline(way), modified = item.finish.modifiers; look.flags &= Look.Flag.corners | Look.Flag.colors
      if made == nil && modified != nil || item.finish.program != nil {   // As Apple's, what can't be built is drawn in magenta.
        modified = nil; way.modifiers = nil; way.look = Look(model: 0, flags: Look.Flag.solid | look.flags); values.diffuse.color = SIMD4(1, 0, 1, 1); values.emission.color = .zero; values.numbers.y = 1; made = Drawing.pipeline(way)
      }
      guard let made else { continue }
      e.setRenderPipelineState(made); e.setDepthStencilState(state(item, pass))
      e.setCullMode(quads ? .none : pass?.cull ?? item.finish.cull); e.setFrontFacing(.counterClockwise)
      e.setFragmentBytes(&values, length: MemoryLayout<MaterialValues>.stride, index: 2)
      for (slot, picture, sampler) in item.finish.textures { e.setFragmentTexture(picture, index: slot); if let sampler { e.setFragmentSamplerState(sampler, index: slot) } }
      if let modified {
        var node = nodeValues(item, projection)
        e.setVertexBytes(&node, length: MemoryLayout<NodeValues>.stride, index: 1); e.setFragmentBytes(&node, length: MemoryLayout<NodeValues>.stride, index: 1)
        modified.bind(e, item.node, item.geometry, item.geometry.material(for: item.part))
      } else if let places { e.setVertexBuffer(places, offset: at * MemoryLayout<PlaceValues>.stride, index: 1) }
      if quads {
        let list = self.quads(item, part); faces += list.count / 3; guard let b = list.withUnsafeBytes({ $0.count == 0 ? nil : Drawing.device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: []) }) else { continue }
        e.setVertexBuffer(b, offset: 0, index: 2); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: list.count); continue
      }
      let b = mesh.buffers; guard let indices = b.faces[item.part] else { continue }
      e.setVertexBuffer(b.points, offset: 0, index: 2); e.setVertexBuffer(b.normals, offset: 0, index: 3); e.setVertexBuffer(b.places, offset: 0, index: 4); if b.colors != nil { e.setVertexBuffer(b.colors, offset: 0, index: 5) }
      if modified != nil { e.setVertexBuffer(mesh.tangents, offset: 0, index: 6); e.setVertexBuffer(b.places, offset: 0, index: 7) }
      e.drawIndexedPrimitives(type: .triangle, indexCount: part.faces.count / 3 * 3, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0, instanceCount: count); faces += part.faces.count / 3 * count
    }
    if sky { drawSky() }
    e.endEncoding(); Painter.drawnFaces += faces; Painter.drawnNodes = max(Painter.drawnNodes, nodes.count)
  }
  private func state(_ item: Item, _ pass: SCNTechnique.Pass?) -> any MTLDepthStencilState {
    let f = item.finish; return pass?.state(reads: f.reads, writes: f.writes, equal: f.clear) ?? Drawing.depth(reads: f.reads, writes: f.writes, equal: f.clear)
  }
  private func takes(_ item: Item, _ pass: SCNTechnique.Pass) -> Bool {
    guard pass.draws(item.mask) else { return false }; guard case .node(let name) = pass.what else { return true }
    var at: SCNNode? = item.node; while let n = at { if name == "self" ? n === shot.pointOfView : n.name == name { return true }; at = n.parent }; return false
  }

  private func nodeValues(_ item: Item, _ projection: simd_float4x4) -> NodeValues {
    let modelView = view * item.world, inverse = item.world.inverse, box = item.mesh.box
    return NodeValues(model: item.world, inverseModel: inverse, modelView: modelView, inverseModelView: inverse * eye, normal: (inverse * eye).transpose, all: projection * modelView, inverseAll: (projection * modelView).inverse, box: box, worldBox: covering(box, item.world))
  }
  /// Draws an item with shaders of the app's own.
  private func draw(_ item: Item, _ program: SCNProgram, _ s: SCNProgram.Shaders, _ e: any MTLRenderCommandEncoder, _ frame: FrameValues, _ written: SCNProgram.Written, _ bound: SCNTechnique.Bound?) {
    let mesh = item.mesh, part = mesh.parts[item.part], b = mesh.buffers, material = item.geometry.material(for: item.part); guard let indices = b.faces[item.part] else { return }
    e.setRenderPipelineState(s.state); e.setDepthStencilState(state(item, bound?.pass)); e.setFrontFacing(.counterClockwise)
    e.setCullMode(bound?.pass.cull ?? item.finish.cull); e.setTriangleFillMode(item.finish.thin ? .lines : .fill)
    let renderer = self.renderer ?? SCNRenderer(device: Drawing.device, options: nil)
    program.bind(e, s, .init(frame: frame, node: nodeValues(item, frame.projection), of: item.node, geometry: item.geometry, material: material, renderer: renderer, onMaterial: material?.program === program, bound: bound), written)
    for a in s.attributes {
      let from: (any MTLBuffer)? = switch a { case 0: b.points; case 1: b.normals; case 2: mesh.tangents; case 3: b.colors ?? mesh.plain(1); case 4, 5: mesh.plain(0); default: b.places }
      e.setVertexBuffer(from, offset: 0, index: SCNProgram.slot(a))
    }
    let (type, count): (MTLPrimitiveType, Int) = switch part.type { case .line: (.line, part.faces.count / 2 * 2); case .point: (.point, part.faces.count); default: (.triangle, part.faces.count / 3 * 3) }
    e.drawIndexedPrimitives(type: type, indexCount: count, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0); e.setTriangleFillMode(.fill)
  }
  /// Where each item that is seen stands before the camera
  private func placed(_ seen: [Int]) -> (any MTLBuffer)? {
    guard !seen.isEmpty, let made = Drawing.device.makeBuffer(length: seen.count * MemoryLayout<PlaceValues>.stride, options: []) else { return nil }
    let to = made.contents().assumingMemoryBound(to: PlaceValues.self)
    for (i, index) in seen.enumerated() {
      let m = view * items[index].world, (x, y, z) = (m.columns.0.xyz, m.columns.1.xyz, m.columns.2.xyz), a = simd_cross(y, z), size = simd_dot(x, a), k = size == 0 ? 0 : 1 / size
      to[i] = PlaceValues(view: m, normal: simd_float4x4(columns: (SIMD4(a * k, 0), SIMD4(simd_cross(z, x) * k, 0), SIMD4(simd_cross(x, y) * k, 0), .zero)))
    }
    return made
  }
  private func drawsQuads(_ item: Item) -> Bool { let type = item.mesh.parts[item.part].type; return item.finish.thin || type == .line || type == .point }
  private func way(_ item: Item, fogged: Bool, around: Int32, samples: Int, format: MTLPixelFormat, opaque: Bool, pass: SCNTechnique.Pass?) -> Way {
    var look = item.finish.look; let quads = drawsQuads(item)
    if fogged { look.flags |= Look.Flag.fog }; if !shadows.isEmpty { look.flags |= Look.Flag.shadows }; if !item.mesh.colors.isEmpty { look.flags |= Look.Flag.colors }
    if look.model == Look.Model.physical.rawValue { look.around = around }; if quads { look.flags |= Look.Flag.corners }
    return Way(vertex: quads ? "scn_corners" : "scn_vertex", fragment: "scn_fragment", look: look, blend: item.finish.clear ? item.finish.blend : nil, mask: opaque ? item.finish.mask & 14 : item.finish.mask, samples: samples, color: format, modifiers: item.finish.modifiers, mix: pass?.mix, stencil: pass?.usesStencil == true)
  }

  /// A cube around everything, straight into the memory that the rest is drawn over. It needs no shader, and no question for each pixel.
  private func fillSky(_ target: any MTLTexture) -> Bool {
    let p = scene.background; guard let around = Around(p, ball: false), around.kind == 1, let sides = around.texture.sides, let to = _simMemory(target) else { return false }
    var all = ScnSky(); let back = (Painter.halves * self.project).inverse
    withUnsafeMutableBytes(of: &all.back) { out in withUnsafeBytes(of: back) { out.copyMemory(from: $0) } }
    all.intensity = p.seenIntensity; all.sides = UnsafePointer(sides.pixels); all.side = Int32(sides.side); all.width = Int32(target.width); all.height = Int32(target.height); all.samples = Int32(target.sampleCount)
    all.out = to.bytes.assumingMemoryBound(to: UInt8.self); all.stride = Int64(to.stride); all.slice = Int64(to.slice); all.half = target.pixelFormat == .rgba16Float
    nonisolated(unsafe) let sky = all, texture = around.texture
    _simRun(buffer) { Effects.rows(target.height) { a, b in withUnsafePointer(to: sky) { scn_sky_rows($0, a, b) } }; _ = texture }
    return true
  }
  /// The scene's background: a picture stretched over the view, or what is around the camera
  private func sky(_ e: any MTLRenderCommandEncoder, _ into: Into) {
    let p = scene.background; guard let texture = p.texture else { return }
    var look = Look(), numbers = SIMD4<Float>(p.seenIntensity, 0, 0, 0), back = (Painter.halves * project).inverse, moved = PropertyValues()
    if let around = Around(p, ball: false), let picture = around.picture { look.around = around.kind; e.setFragmentTexture(picture, index: 12) } else {
      look.pictures = 1; e.setFragmentTexture(texture.picture, index: 0); e.setFragmentSamplerState(Drawing.sampler(p), index: 0)
      let c = simd_float4x4(p.contentsTransform); moved.x = SIMD4(c.columns.0.x, c.columns.1.x, c.columns.3.x, 1); moved.y = SIMD4(c.columns.0.y, c.columns.1.y, c.columns.3.y, 0)
    }
    guard let way = Drawing.pipeline(Way(vertex: "scn_sky_vertex", fragment: "scn_sky", look: look, blend: nil, samples: into.samples, color: into.color.pixelFormat, modifiers: nil, stencil: into.pass?.usesStencil == true)) else { return }
    e.setRenderPipelineState(way); e.setDepthStencilState(Drawing.depth(reads: true, writes: false, equal: true)); e.setCullMode(.none)
    e.setFragmentBytes(&back, length: 64, index: 0); e.setFragmentBytes(&numbers, length: 16, index: 1); e.setFragmentBytes(&moved, length: MemoryLayout<PropertyValues>.stride, index: 2)
    e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
  }

  /// Lines and points as triangles that are as wide on the screen as they should be.
  private func quads(_ item: Item, _ part: Mesh.Part) -> [CornerValues] {
    let mesh = item.mesh, turned = (item.world.inverse * eye).transpose, modelView = view * item.world, projection = Painter.halves * lens, half = SIMD2(Float(shot.width) / 2, Float(shot.height) / 2)
    var out: [CornerValues] = []
    func vertex(_ i: Int32) -> CornerValues {
      let i = Int(i), p = modelView * SIMD4(mesh.points[i], 1)
      return CornerValues(clip: projection * p, place: p, normal: turned * SIMD4(mesh.normals[i], 0), picture: SIMD4(mesh.places[i].x, mesh.places[i].y, 0, 0), color: mesh.colors.isEmpty ? .one : mesh.colors[i])
    }
    func moved(_ v: CornerValues, _ by: SIMD2<Float>) -> CornerValues { var v = v; v.clip.x += by.x * v.clip.w; v.clip.y += by.y * v.clip.w; return v }
    func between(_ a: CornerValues, _ b: CornerValues, _ t: Float) -> CornerValues {
      CornerValues(clip: a.clip + (b.clip - a.clip) * t, place: a.place + (b.place - a.place) * t, normal: a.normal + (b.normal - a.normal) * t, picture: a.picture + (b.picture - a.picture) * t, color: a.color + (b.color - a.color) * t)
    }
    func line(_ a: CornerValues, _ b: CornerValues) {
      var a = a, b = b; let p = a.clip.z, q = b.clip.z; if p <= 0, q <= 0 { return }   // below 0 it is nearer than the near plane
      if p <= 0 { a = between(b, a, q / (q - p) * 0.999) } else if q <= 0 { b = between(a, b, p / (p - q) * 0.999) }
      let from = SIMD2(a.clip.x, a.clip.y) / a.clip.w * half, to = SIMD2(b.clip.x, b.clip.y) / b.clip.w * half; var d = to - from; d = simd_length(d) > 0 ? simd_normalize(d) : SIMD2(1, 0)
      let side = SIMD2(-d.y, d.x) * max(shot.scale / 2, 0.5) / half, (s, t, u, v) = (moved(a, side), moved(a, -side), moved(b, -side), moved(b, side)); out += [s, t, u, s, u, v]
    }
    let f = part.faces
    switch part.type {
    case .line: for i in stride(from: 0, to: f.count - 1, by: 2) { line(vertex(f[i]), vertex(f[i + 1])) }
    case .point:
      let s = SIMD2(repeating: max(part.pointSize * shot.scale, 1) / 2) / half
      for i in f { let v = vertex(i); if v.clip.z > 0 { let (a, b, c, d) = (moved(v, -s), moved(v, SIMD2(s.x, -s.y)), moved(v, s), moved(v, SIMD2(-s.x, s.y))); out += [a, b, c, a, c, d] } }
    default: for i in stride(from: 0, to: f.count - 2, by: 3) { let (a, b, c) = (vertex(f[i]), vertex(f[i + 1]), vertex(f[i + 2])); line(a, b); line(b, c); line(c, a) }
    }
    return out
  }
}
extension SCNNode { func camera(below n: SCNNode) -> SCNCamera? { var out: SCNCamera?; n.walk { out = $0.camera; return out != nil }; return out } }
