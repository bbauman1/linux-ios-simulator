import Metal
import ModelIO
@_spi(USD) import SceneKit

/// Entities from USD files. What reads the files is in Model I/O, and pictures come the way SceneKit takes them.
@MainActor enum ModelFile {
  // MARK: Which file
  nonisolated static func unreadable(_ name: String) -> any Error { CocoaError(.fileReadUnsupportedScheme, userInfo: [NSLocalizedDescriptionKey: "Reading \(name) needs Apple's reader for Reality files, which doesn't exist on Linux. USD files (.usdz, .usdc, .usda) can be read."]) }
  static func find(_ name: String, _ bundle: Bundle?) throws -> URL {
    let b = bundle ?? .main; if !(name as NSString).pathExtension.isEmpty, let url = b.url(forResource: name, withExtension: nil) { return url }
    for kind in ["usdz", "usdc", "usda", "usd", "reality", "rcproject"] { if let url = b.url(forResource: name, withExtension: kind) { return url } }
    throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "Failed to find resource with name \"\(name)\" in bundle"])
  }
  nonisolated private static func read(_ url: URL) throws -> Read {
    guard FileManager.default.fileExists(atPath: url.path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]) }
    guard _USDStage.reads(url.pathExtension) else { throw unreadable(url.lastPathComponent) }; return Read(try _USDStage(url: url))
  }

  /// The newest files that were opened. Opening one again makes copies that share its meshes and pictures.
  private static var kept: [(url: URL, date: Date?, isOne: Bool, entity: Entity)] = []
  private static func known(_ url: URL, _ one: Bool) -> Entity? { let d = date(url); return kept.first { $0.url == url && $0.date == d && $0.isOne == one }?.entity.clone(recursive: true) }
  nonisolated private static func date(_ url: URL) -> Date? { (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date }
  private static func keep(_ e: Entity, _ url: URL, _ one: Bool) -> Entity { kept.removeAll { $0.url == url && $0.isOne == one }; kept.append((url, date(url), one, e)); if kept.count > 8 { kept.removeFirst() }; return e.clone(recursive: true) }

  static func open(_ url: URL, _ name: String?) throws -> Entity { try known(url, false) ?? keep(Maker(read(url)).tree(), url, false) }
  static func openModel(_ url: URL) throws -> ModelEntity { try (known(url, true) ?? keep(Maker(read(url)).one(), url, true)) as! ModelEntity }
  /// Reads on another thread
  static func open(_ url: URL, _ name: String?, asOne: Bool) async throws -> Entity {
    if let e = known(url, asOne) { return e }; let r = try await Task.detached { let r = try read(url); r.warm(); return r }.value; let m = Maker(r); return keep(asOne ? m.one() : m.tree(), url, asOne)
  }

  /// What is the same for every entity of a file
  final class Read: @unchecked Sendable {
    let stage: _USDStage, scene: USDScene, whole: float4x4
    private var meshes: [String: _USDMesh?] = [:], looks: [String: _USDMaterial?] = [:]
    init(_ s: _USDStage) {
      stage = s; scene = USDScene(s); let size = Float(s.metersPerUnit); var m = float4x4(diagonal: SIMD4(size, size, size, 1))
      if s.upAxis == "Z" { m = m * float4x4(simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])) }; whole = m
    }
    func mesh(_ p: _USDPrim) -> _USDMesh? { if let m = meshes[p.path] { return m }; let m = stage.mesh(p); meshes[p.path] = .some(m); return m }
    func look(_ path: String) -> _USDMaterial? { if let m = looks[path] { return m }; let m = stage.material(path); looks[path] = .some(m); return m }
    func warm() { stage.root.walk { p in guard let m = self.mesh(p) else { return }; for part in m.parts { if let path = part.material, let u = self.look(path) { for (name, input) in u.inputs { if case .picture(let p) = input { _ = self.scene.picture(p, clear: false); _ = name } } } } } }
  }

  // MARK: Entities
  @MainActor private final class Maker {
    let file: Read, stage: _USDStage
    private var materials: [String: PhysicallyBasedMaterial] = [:], textures: [ObjectIdentifier: TextureResource] = [:]
    init(_ f: Read) { file = f; stage = f.stage }
    private static let unseen: Set = ["Material", "Shader", "NodeGraph", "GeomSubset", "BlendShape", "SkelAnimation"]
    private func isSeen(_ p: _USDPrim) -> Bool { !Self.unseen.contains(p.type) && !(p.type == "Scope" && !p.children.isEmpty && !p.children.contains(where: isSeen)) }
    /// From a prim to the whole model, in meters with y up
    private func world(_ p: _USDPrim, at time: Double? = nil) -> float4x4 { p.parent == nil ? file.whole : (p.standsAlone ? file.whole : world(p.parent!, at: time)) * p.transform(at: time) }

    func tree() -> Entity {
      let root = Entity(); var clip = FileClip(name: "default subtree animation", length: length, parts: [])
      func add(_ p: _USDPrim, _ path: [String], to up: Entity) {
        guard isSeen(p) else { return }; let m = file.mesh(p), model = m.map { _ in ModelEntity() }, e = model ?? Entity(), path = path + [p.name], top = p.parent?.parent == nil
        e.name = p.name; e.transform = Transform(matrix: top ? file.whole * p.transform() : p.transform()); if p.isInvisible { e.isEnabled = false }
        let moves = p.moves; if moves.count > 1, length > 0 { let t = times(moves, angles: p.turnsByAngles); clip.parts.append(.init(path: path, times: seconds(t), frames: .move(p.places(at: t).map { Transform(matrix: top ? file.whole * $0 : $0) }))) }
        if let m, let model {
          var pile = Pile(); let skin = stage.skin(p, m), skeleton = skin.flatMap { stage.prim($0.skeleton) }.flatMap(stage.skeleton), to = skeleton.map { world(p).inverse * world(stage.prim($0.path)!) } ?? matrix_identity_float4x4
          pile.add(m, name: p.name, place: matrix_identity_float4x4, skin: skin, skeleton: skeleton, to: to, forms: stage.forms(p, m), rigid: nil)
          show(pile, p, on: model); if let skeleton, let part = joints(skeleton, to, path) { clip.parts.append(part) }; if let part = forms(p, path) { clip.parts.append(part) }
        }
        up.addChild(e); for c in p.children { add(c, path, to: e) }
      }
      for p in stage.root.children { add(p, [], to: root) }; finish(root, clip); return root
    }
    /// Everything as a single model. What moves as a whole becomes a joint.
    func one() -> Entity {
      let e = ModelEntity(); var clip = FileClip(name: "default subtree animation", length: length, parts: []), pile = Pile(), rigid: [String: Int] = [:], known: Set<String> = [], names: [(String, [String])] = [], first: _USDPrim?
      e.name = (stage.defaultPrim ?? stage.root.children.first(where: isSeen))?.name ?? ""; var all: [_USDPrim] = []; stage.root.walk { if self.file.mesh($0) != nil { all.append($0) } }
      func isHidden(_ p: _USDPrim) -> Bool { p.isInvisible || (p.parent.map(isHidden) ?? false) }; all.removeAll(where: isHidden); guard !all.isEmpty else { return e }
      func mover(_ p: _USDPrim) -> _USDPrim? { var up: _USDPrim? = p; while let one = up { if one.moves.count > 1 { return one }; up = one.parent }; return nil }
      let jointed = length > 0 && all.contains { mover($0) != nil } || all.contains { self.stage.skin($0, self.file.mesh($0)!) != nil }
      for p in all {
        let m = file.mesh(p)!, skin = stage.skin(p, m), skeleton = skin.flatMap { stage.prim($0.skeleton) }.flatMap(stage.skeleton), place = world(p); first = first ?? p; var stiff: Int?
        if jointed, skin == nil || skeleton == nil {
          let holder = mover(p) ?? stage.root; if rigid[holder.path] == nil {
            let at = holder === stage.root ? matrix_identity_float4x4 : world(holder); rigid[holder.path] = pile.joints.count; let name = holder.path.isEmpty || holder === stage.root ? "root" : holder.path
            pile.joints.append(.init(name: name, parentIndex: nil, inverseBindPoseMatrix: at.inverse, restPoseTransform: Transform(matrix: at)))
            if holder !== stage.root { var moving: Set<Double> = [], turning = false, up: _USDPrim? = holder; while let one = up { moving.formUnion(one.moves); turning = turning || one.turnsByAngles; up = one.parent }; let t = times(Array(moving), angles: turning); clip.parts.append(.init(path: [], times: seconds(t), frames: .joints([name], t.map { [Transform(matrix: world(holder, at: $0))] }))) }
          }
          stiff = rigid[holder.path]
        }
        let to = skeleton.map { world(stage.prim($0.path)!) } ?? matrix_identity_float4x4, forms = stage.forms(p, m); pile.add(m, name: p.name, place: place, skin: skin, skeleton: skeleton, to: to, forms: forms, rigid: stiff)
        if let s = skeleton, known.insert(s.path).inserted, let part = joints(s, to, []) { clip.parts.append(part) }; if !forms.isEmpty { names.append((p.path, forms.map(\.name))) }
      }
      show(pile, first!, on: e); if let f = all.first(where: { !stage.forms($0, file.mesh($0)!).isEmpty }), let part = forms(f, []) { clip.parts.append(part) }; finish(e, clip); return e
    }
    private func finish(_ root: Entity, _ clip: FileClip) { if !clip.parts.isEmpty, clip.length > 0 { root.library = [AnimationResource(clip)] } }

    // MARK: Movement
    private var length: Double { file.scene.length }
    private func times(_ all: [Double], angles: Bool = false) -> [Double] {
      let start = stage.start ?? 0, end = start + length * stage.codesPerSecond; var out = Set(all.map { min(max($0, start), end) }); out.insert(start); out.insert(end)
      if angles, length < 600 { for i in 0...Int(length * 30) { out.insert(start + Double(i) / 30 * stage.codesPerSecond) } }; return out.sorted()
    }
    private func seconds(_ t: [Double]) -> [Double] { t.map { ($0 - (stage.start ?? 0)) / stage.codesPerSecond } }
    private func joints(_ s: _USDSkeleton, _ to: float4x4, _ path: [String]) -> FileClip.Part? {
      guard length > 0, let pose = stage.pose(s), pose.times.count > 1 else { return nil }; let t = times(pose.times)
      return .init(path: path, times: seconds(t), frames: .joints(s.joints, t.map { pose.at($0).enumerated().map { i, m in Transform(matrix: s.parents[i] == nil ? to * m : m) } }))
    }
    private func forms(_ p: _USDPrim, _ path: [String]) -> FileClip.Part? { guard length > 0, let w = stage.formWeights(p), w.times.count > 1 else { return nil }; let t = times(w.times); return .init(path: path, times: seconds(t), frames: .forms(t.map { w.at($0) })) }

    // MARK: Looks
    private func show(_ pile: Pile, _ p: _USDPrim, on e: ModelEntity) {
      let mesh = pile.mesh(p.name); e.model = ModelComponent(mesh: mesh, materials: pile.looks.map { material($0, p) })
      if let bones = e.bones { // A skeleton rests, unless the file holds it in one pose.
        for s in pile.skeletons { if let pose = stage.pose(s.skeleton), pose.times.count < 2 { e.setJoints(pose.at(nil).enumerated().map { i, m in Transform(matrix: s.skeleton.parents[i] == nil ? s.to * m : m) }, names: s.skeleton.joints) } }
        mesh.bounds = pile.bounds(bones); e.components.set(SkeletalPosesComponent(poses: [.init(id: pile.skeletons.first?.skeleton.path ?? "skeleton", joints: zip(bones.joints.map(\.name), bones.pose).map { ($0, $1) })]))
      }
      if let w = stage.formWeights(p)?.at(nil), !e.forms.isEmpty { e.forms = e.forms.indices.map { $0 < w.count ? w[$0] : 0 } }
    }
    private func texture(_ p: _USDMaterial.Picture, _ kind: TextureResource.Semantic) -> MaterialParameters.Texture? {
      guard let image = file.scene.picture(p) else { return nil }; let t = textures[ObjectIdentifier(image)] ?? TextureResource(image, kind); textures[ObjectIdentifier(image)] = t; var out = MaterialParameters.Texture(t)
      func wrap(_ w: String) -> MTLSamplerAddressMode { w == "clamp" ? .clampToEdge : w == "mirror" ? .mirrorRepeat : w == "black" ? .clampToZero : .repeat }; out.sampler.modify { $0.sAddressMode = wrap(p.wrapS); $0.tAddressMode = wrap(p.wrapT) }; return out
    }
    private func material(_ look: Pile.Look, _ p: _USDPrim) -> PhysicallyBasedMaterial {
      let key = (look.material ?? "#\(p.path)") + (look.isDoubleSided ? "#2" : "") + (look.isPainted ? "#c" : ""); if let m = materials[key] { return m }; var m = PhysicallyBasedMaterial(); defer { materials[key] = m }; if look.isDoubleSided { m.faceCulling = .none }
      guard let path = look.material, let u = file.look(path) else { let c = p["primvars:displayColor"]?.floats ?? []; m.baseColor.tint = look.isPainted ? .white : c.count >= 3 ? USDScene.color(SIMD3(c[0], c[1], c[2])) : UIColor(white: 0.5, alpha: 1); m.roughness = 0.5; return m }
      func amount<K>(_ name: String, _ usual: Float) -> PhysicallyBasedMaterial.Amount<K> { if let p = u.picture(name) { return .init(scale: p.scale.x, texture: texture(p, .scalar)) }; return .init(scale: u.number(name) ?? usual) }
      m.name = u.name; m.baseColor = .init(tint: u.color("diffuseColor").map(USDScene.color) ?? .white, texture: u.picture("diffuseColor").flatMap { texture($0, .color) }); if u.inputs["diffuseColor"] == nil { m.baseColor.tint = USDScene.color(SIMD3(repeating: 0.18)) }
      if let s = u.picture("diffuseColor")?.scale, s != .one { m.baseColor.tint = USDScene.color(SIMD3(s.x, s.y, s.z)) }
      m.roughness = amount("roughness", 0.5); m.metallic = amount("metallic", 0); m.normal.texture = u.picture("normal").flatMap { texture($0, .normal) }; m.ambientOcclusion.texture = u.picture("occlusion").flatMap { texture($0, .raw) }
      if u.inputs["clearcoat"] != nil { m.clearcoat = amount("clearcoat", 0); m.clearcoatRoughness = amount("clearcoatRoughness", 0.01) }
      if let p = u.picture("emissiveColor") { m.emissiveColor = .init(texture: texture(p, .color)); m.emissiveIntensity = p.scale.x } else if let c = u.color("emissiveColor"), c != .zero { let most = max(c.max(), 1); m.emissiveColor = .init(color: USDScene.color(c / most)); m.emissiveIntensity = most }
      let edge = u.number("opacityThreshold") ?? 0; if let p = u.picture("opacity") { m.blending = .transparent(opacity: .init(scale: 1, texture: texture(p, .raw))) } else if let o = u.number("opacity"), o < 1 { m.blending = .transparent(opacity: .init(scale: o)) }; if edge > 0 { m.opacityThreshold = edge }
      if let p = ["diffuseColor", "normal", "roughness", "metallic", "occlusion", "emissiveColor"].lazy.compactMap({ u.picture($0) }).first, p.size != .one || p.turn != 0 || p.offset != .zero { // USD counts from the bottom, SceneKit from the top.
        let t = simd_act(p.turn, [0, 1]) * p.size.y; m.textureCoordinateTransform = .init(offset: SIMD2(p.offset.x + t.x, p.offset.y + t.y - 1), scale: p.size, rotation: -p.turn)
      }
      return m
    }
  }
}
private func simd_act(_ angle: Float, _ v: SIMD2<Float>) -> SIMD2<Float> { let (s, c) = (sin(angle), cos(angle)); return SIMD2(c * v.x - s * v.y, s * v.x + c * v.y) }

/// Meshes of a file put together
private struct Pile {
  struct Look: Equatable { var material: String?, mesh: String?, isDoubleSided: Bool, isPainted: Bool }
  var points: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], places: [SIMD2<Float>] = [], more: [SIMD2<Float>] = [], colors: [SIMD4<Float>] = [], looks: [Look] = [], faces: [[UInt32]] = []
  var hasMore = false, hasColors = false
  var joints: [MeshResource.Skeleton.Joint] = [], bones: [SIMD4<UInt16>] = [], pulls: [SIMD4<Float>] = [], skeletons: [(skeleton: _USDSkeleton, to: float4x4, first: Int)] = [], forms: [MeshResource.Form] = []

  /// `to` says how a skeleton stands in the model.
  mutating func add(_ m: _USDMesh, name: String, place: float4x4, skin: _USDSkin?, skeleton: _USDSkeleton?, to: float4x4, forms new: [(name: String, moves: [SIMD3<Float>], normals: [SIMD3<Float>])], rigid: Int?) {
    let from = UInt32(points.count), n = m.points.count, whole = skeleton != nil && skin != nil ? to * skin!.bind : place, turn = whole.inverse.transpose, mirrors = simd_determinant(whole) < 0, still = whole == matrix_identity_float4x4
    func unit(_ v: SIMD3<Float>) -> SIMD3<Float> { let l = simd_length(v); return l > 0 ? v / l : v }
    points += still ? m.points : m.points.map(whole.point); normals += still ? m.normals : m.normals.map { unit(turn.direction($0)) }; places += m.places ?? Array(repeating: .zero, count: n); more += m.morePlaces ?? Array(repeating: .zero, count: n); colors += m.colors ?? Array(repeating: .one, count: n)
    hasMore = hasMore || m.morePlaces != nil; hasColors = hasColors || m.colors != nil
    for p in m.parts {
      let look = Look(material: p.material, mesh: p.material == nil ? name : nil, isDoubleSided: m.isDoubleSided, isPainted: m.colors != nil); var i = looks.count; if let old = looks.firstIndex(of: look) { i = old } else { looks.append(look); faces.append([]) }
      if mirrors { for k in stride(from: 0, to: p.indices.count - 2, by: 3) { faces[i] += [p.indices[k] + from, p.indices[k + 2] + from, p.indices[k + 1] + from] } } else { faces[i] += from == 0 ? p.indices : p.indices.map { $0 + from } }
    }
    if let s = skeleton, let skin {
      let first: Int; if let old = skeletons.first(where: { $0.skeleton.path == s.path }) { first = old.first } else {
        first = joints.count; skeletons.append((s, to, first)); let back = to.inverse
        joints += s.joints.indices.map { i in .init(name: s.joints[i], parentIndex: s.parents[i].map { $0 + first }, inverseBindPoseMatrix: s.bind[i].inverse * back, restPoseTransform: Transform(matrix: s.parents[i] == nil ? to * s.rest[i] : s.rest[i])) }
      }
      bones += first == 0 ? skin.bones : skin.bones.map { $0 &+ SIMD4(repeating: UInt16(first)) }; pulls += skin.weights
    } else if let rigid { bones += Array(repeating: SIMD4(UInt16(rigid), 0, 0, 0), count: n); pulls += Array(repeating: SIMD4(1, 0, 0, 0), count: n) }
    for f in new {
      var i = forms.firstIndex { $0.name == f.name } ?? -1; if i < 0 { i = forms.count; forms.append(.init(name: f.name, moves: Array(repeating: .zero, count: Int(from)), normals: Array(repeating: .zero, count: Int(from)))) }
      forms[i].moves += f.moves.map { whole.direction($0) }; forms[i].normals += f.normals.map { turn.direction($0) }
    }
    for i in forms.indices where forms[i].moves.count < points.count { let rest = points.count - forms[i].moves.count; forms[i].moves += Array(repeating: .zero, count: rest); forms[i].normals += Array(repeating: .zero, count: rest) }
  }
  @MainActor func mesh(_ name: String) -> MeshResource {
    var sources = [SCNGeometrySource(vertices: points.map { SCNVector3($0) }), SCNGeometrySource(normals: normals.map { SCNVector3($0) }), SCNGeometrySource(textureCoordinates: places.map { CGPoint(x: Double($0.x), y: 1 - Double($0.y)) })]
    if hasMore { sources.append(SCNGeometrySource(textureCoordinates: more.map { CGPoint(x: Double($0.x), y: 1 - Double($0.y)) })) }
    if hasColors { sources.append(SCNGeometrySource(data: colors.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: colors.count, usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16)) }
    let g = SCNGeometry(sources: sources, elements: faces.map { SCNGeometryElement(indices: $0, primitiveType: .triangles) }); g.name = name; let m = MeshResource(g, materials: faces.count); m.forms = forms
    if !joints.isEmpty { m.skin = .init(skeletons: [.init(id: skeletons.first?.skeleton.path ?? "skeleton", joints: joints)], bones: bones, weights: pulls) }; return m
  }
  /// Around the model in the pose that it is in
  @MainActor func bounds(_ b: Bones) -> BoundingBox {
    let all = zip(b.world, b.joints).map { $0 * $1.inverseBindPoseMatrix }; var box = BoundingBox.empty
    for i in points.indices { let p = SIMD4(points[i], 1); var q = SIMD4<Float>.zero; for k in 0..<4 where pulls[i][k] > 0 { q += all[Int(bones[i][k])] * p * pulls[i][k] }; box.formUnion(SIMD3(q.x, q.y, q.z)) }; return box
  }
}

/// The movement in a file. It also plays on another entity that has joints of the same names.
struct FileClip: AnimationDefinition {
  enum Frames { case move([Transform]), joints([String], [[Transform]]), forms([[Float]]) }
  struct Part { var path: [String], times: [Double], frames: Frames }
  var name: String, blendLayer: Int32 = 0, bindTarget = BindTarget.transform, fillMode: AnimationFillMode = [], repeatMode = AnimationRepeatMode.none, _timing = _Timing(), length: Double, parts: [Part]
  var duration: TimeInterval { length }
  init(name: String, length: Double, parts: [Part]) { self.name = name; self.length = length; self.parts = parts }
  private func find(_ p: Part, in e: Entity) -> Entity? {
    var now: Entity? = e; for n in p.path { now = now?.kids.first { $0.name == n } }
    switch p.frames {
    case .joints(let names, _): return now?.bones != nil && now?.bearer(of: names) === now ? now : e.bearer(of: names)
    case .move: return now ?? p.path.last.flatMap { e.findEntity(named: $0) }
    case .forms(let f): if let now, now.forms.count == f.first?.count { return now }; var found: Entity?; e.walk { if found == nil, !$0.forms.isEmpty, $0.forms.count == f.first?.count { found = $0 } }; return found
    }
  }
  @MainActor public func _targets(_ e: Entity) -> [(Entity, BindTarget)] { parts.compactMap { p in find(p, in: e).map { switch p.frames { case .move: ($0, .transform); case .joints: ($0, .jointTransforms); case .forms: ($0, .blendShapeWeights) } } } }
  func _begin(_ entity: Entity) -> (TimeInterval, Int) -> Void {
    let all: [(Entity, Part, [Int?])] = parts.compactMap { p in find(p, in: entity).map { e in
      if case .joints(let names, _) = p.frames, let b = e.bones { return (e, p, names.map { b.places[$0] ?? b.places[String($0.split(separator: "/").last ?? "")] }) }; return (e, p, []) } }
    return { t, _ in
      for (e, p, to) in all {
        guard !p.times.isEmpty else { continue }; var low = 0, high = p.times.count - 1; while low < high { let mid = (low + high + 1) / 2; if p.times[mid] <= t { low = mid } else { high = mid - 1 } }
        let next = min(low + 1, p.times.count - 1), gap = p.times[next] - p.times[low], x = gap > 0 ? Float(min(max((t - p.times[low]) / gap, 0), 1)) : 0
        switch p.frames {
        case .move(let f): e.transform = ._mix(f[low], f[next], x)
        case .forms(let f): e.forms = zip(f[low], f[next]).map { $0 + ($1 - $0) * x }
        case .joints(_, let f): if let b = e.bones { var pose = b.pose; for (i, j) in to.enumerated() { if let j, j < pose.count { pose[j] = ._mix(f[low][i], f[next][i], x) } }; e.setJoints(pose) }
        }
      }
    }
  }
}
