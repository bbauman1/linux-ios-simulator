import CoreGraphics
import Foundation
import simd

/// The bytes of a file, also of one inside a model's archive: `toy.usdz[0/wood.png]`
public func _usdData(at url: URL) -> Data? { USDPlace.data(at: url) }

/// A USD stage as Model I/O's objects. Materials aren't part of the tree: meshes have them.
final class USDAssetReader {
  private let stage: _USDStage, allocator: any MDLMeshBufferAllocator, layout: MDLVertexDescriptor?
  private var materials: [String: MDLMaterial] = [:], skeletons: [String: MDLSkeleton] = [:], bound: [(MDLMesh, _USDSkin)] = []
  private(set) var animations: [MDLPackedJointAnimation] = [], moving: [String: MDLPackedJointAnimation] = [:]
  init(_ s: _USDStage, _ a: any MDLMeshBufferAllocator, _ d: MDLVertexDescriptor?) { (stage, allocator, layout) = (s, a, d) }

  func objects() -> [MDLObject] {
    let all = children(stage.root)
    for (mesh, skin) in bound {
      let b = MDLAnimationBindComponent(), m = skin.bind; b.skeleton = skeletons[skin.skeleton]; b.jointPaths = b.skeleton?.jointPaths
      b.geometryBindTransform = simd_double4x4(SIMD4<Double>(m.columns.0), SIMD4<Double>(m.columns.1), SIMD4<Double>(m.columns.2), SIMD4<Double>(m.columns.3))
      b.jointAnimation = stage.prim(skin.skeleton).flatMap(stage.skeleton)?.animation.flatMap { moving[$0.path] }; mesh.setComponent(b, for: (any MDLComponent).self)
    }
    return all
  }
  /// Movements come before the things that move.
  private func children(_ p: _USDPrim) -> [MDLObject] {
    func moves(_ q: _USDPrim) -> Bool { q.type == "SkelAnimation" || !q.children.isEmpty && ["Scope", ""].contains(q.type) && q.children.allSatisfy(moves) }
    return (p.children.filter(moves) + p.children.filter { !moves($0) }).compactMap(object)
  }
  private func seconds(_ code: Double) -> TimeInterval { code / stage.codesPerSecond }

  private func object(_ p: _USDPrim) -> MDLObject? {
    let o: MDLObject
    switch p.type {
    case "Material", "Shader", "NodeGraph", "GeomSubset", "BlendShape": return nil
    case "Mesh", "Cube", "Sphere", "Cylinder", "Cone", "Capsule", "Plane": o = mesh(p) ?? MDLObject()
    case "Camera": o = camera(p)
    case "Skeleton": o = stage.skeleton(p).map { s in let k = MDLSkeleton(name: p.name, jointPaths: s.joints); k.jointBindTransforms.float4x4Array = s.bind; k.jointRestTransforms.float4x4Array = s.rest; skeletons[p.path] = k; return k } ?? MDLObject()
    case "SkelAnimation": o = animation(p)
    default: o = p.type.hasSuffix("Light") ? light(p) : MDLObject()
    }
    o.name = p.name; o.hidden = p.isInvisible; o.transform = transform(p); for c in children(p) { o.addChild(c) }; return o
  }
  private func transform(_ p: _USDPrim) -> (any MDLTransformComponent)? {
    let order = p["xformOpOrder"]?.words ?? []; guard !order.isEmpty else { return nil }; let t = MDLTransformStack(); t.resetsTransform = p.standsAlone
    for word in order {
      let back = word.hasPrefix("!invert!"), name = back ? String(word.dropFirst(8)) : word, parts = name.split(separator: ":"); guard parts.count > 1, let property = p.properties[name] else { continue }
      let kind = String(parts[1]), samples: [(Double, [Float])] = property.samples?.map { (seconds($0.time), $0.value()?.floats ?? []) } ?? [(0, property.value?.floats ?? [])]
      func each(_ n: Int, _ set: ([Float], Double) -> Void) { for (time, f) in samples where f.count >= n { set(f, time) } }
      switch kind {
      case "translate": let v = t.addTranslateOp(name, inverse: back).animatedValue; each(3) { v.setFloat3([$0[0], $0[1], $0[2]], atTime: $1) }
      case "scale": let v = t.addScaleOp(name, inverse: back).animatedValue; each(3) { v.setFloat3([$0[0], $0[1], $0[2]], atTime: $1) }
      case "orient": let v = t.addOrientOp(name, inverse: back).animatedValue; each(4) { v.setFloat4(simd_normalize(SIMD4($0[0], $0[1], $0[2], $0[3])), atTime: $1) }
      case "transform": let v = t.addMatrixOp(name, inverse: back).animatedValue; each(16) { v.setFloat4x4(simd_float4x4(usd: $0)!, atTime: $1) }
      case "rotateX": let v = t.addRotateXOp(name, inverse: back).animatedValue; each(1) { v.setFloat($0[0], atTime: $1) }
      case "rotateY": let v = t.addRotateYOp(name, inverse: back).animatedValue; each(1) { v.setFloat($0[0], atTime: $1) }
      case "rotateZ": let v = t.addRotateZOp(name, inverse: back).animatedValue; each(1) { v.setFloat($0[0], atTime: $1) }
      default:
        guard let order = ["rotateXYZ": MDLTransformOpRotationOrder.XYZ, "rotateXZY": .XZY, "rotateYXZ": .YXZ, "rotateYZX": .YZX, "rotateZXY": .ZXY, "rotateZYX": .ZYX][kind] else { continue }
        let v = t.addRotateOp(name, order: order, inverse: back).animatedValue; each(3) { v.setFloat3([$0[0], $0[1], $0[2]], atTime: $1) }
      }
    }
    return t
  }

  private func mesh(_ p: _USDPrim) -> MDLMesh? {
    guard let m = stage.mesh(p) else { return nil }; let skin = stage.skin(p, m)
    var v: [(String, MDLVertexFormat, [SIMD4<Float>])] = [(MDLVertexAttributePosition, .float3, m.points.map { SIMD4($0, 1) }), (MDLVertexAttributeNormal, .float3, m.normals.map { SIMD4($0, 1) })]
    if let t = m.places { v.append((MDLVertexAttributeTextureCoordinate, .float2, t.map { SIMD4($0.x, $0.y, 0, 1) })) }; if let c = m.colors { v.append((MDLVertexAttributeColor, .float4, c)) }
    if let skin { v.append((MDLVertexAttributeJointIndices, .uShort4, skin.bones.map { SIMD4<Float>($0) })); v.append((MDLVertexAttributeJointWeights, .float4, skin.weights)) }
    let out = MDLMesh(p.name, v, m.parts.map { ($0.name, $0.indices, $0.material.flatMap(material)) }, .triangles, allocator); if let layout { out.vertexDescriptor = layout }
    if m.isDoubleSided { for s in out.parts { s.material?.materialFace = .doubleSided } }; if let skin { bound.append((out, skin)) }; return out
  }
  private func material(_ path: String) -> MDLMaterial? {
    if let m = materials[path] { return m }; guard let u = stage.material(path) else { return nil }
    let f = MDLPhysicallyPlausibleScatteringFunction(), m = MDLMaterial(name: u.name, scatteringFunction: f); m._isLinear = true
    func set(_ from: String, _ name: String, _ s: MDLMaterialSemantic, color: Bool = false) {
      if let p = u.picture(from) { m.setProperty(MDLMaterialProperty(name: name, semantic: s, url: p.url)) } else if color, let c = u.color(from) { m.setProperty(MDLMaterialProperty(name: name, semantic: s, float3: c)) } else if let n = u.number(from) { m.setProperty(MDLMaterialProperty(name: name, semantic: s, float: n)) }
    }
    set("diffuseColor", "baseColor", .baseColor, color: true); set("emissiveColor", "emission", .emission, color: true); set("metallic", "metallic", .metallic); set("roughness", "roughness", .roughness); set("normal", "normal", .tangentSpaceNormal, color: true)
    set("occlusion", "ambientOcclusion", .ambientOcclusion); set("opacity", "opacity", .opacity); set("clearcoat", "clearcoat", .clearcoat); set("clearcoatRoughness", "clearcoatGloss", .clearcoatGloss); set("ior", "materialIndexOfRefraction", .materialIndexOfRefraction)
    if u.picture("normal") == nil, let p = m.propertyNamed("normal") { m.remove(p) }; set("displacement", "displacement", .displacement); if u.number("useSpecularWorkflow") == 1 { set("specularColor", "specular", .specular, color: true) }
    materials[path] = m; return m
  }
  private func camera(_ p: _USDPrim) -> MDLCamera {
    let c = MDLCamera(), high = Float(p.number("verticalAperture", 15.2908)); if high > 0 { c.sensorVerticalAperture = high; c.sensorAspect = Float(p.number("horizontalAperture", 20.955)) / high }; c.focalLength = Float(p.number("focalLength", 50))
    if p["projection"]?.word == "orthographic" { c.projection = .orthographic }; if let r = p["clippingRange"]?.floats, r.count > 1 { c.nearVisibilityDistance = r[0]; c.farVisibilityDistance = r[1] }
    if let f = p["fStop"]?.number, f > 0 { c.fStop = Float(f) }; if let d = p["focusDistance"]?.number, d > 0 { c.focusDistance = Float(d * stage.metersPerUnit) }; c.worldToMetersConversionScale = Float(stage.metersPerUnit); return c
  }
  private func light(_ p: _USDPrim) -> MDLLight {
    let l = ["RectLight", "DiskLight"].contains(p.type) ? MDLAreaLight() : MDLPhysicallyPlausibleLight(), cone = (p["inputs:shaping:cone:angle"] ?? p["shaping:cone:angle"])?.number ?? 90
    l.lightType = switch p.type { case "DistantLight": .directional; case "DomeLight": .environment; case "RectLight": .rectangularArea; case "DiskLight": .discArea; case "CylinderLight": .linear; default: cone < 90 ? .spot : .point }
    let c = (p["inputs:color"] ?? p["color"])?.floats ?? [1, 1, 1]; if c.count >= 3 { l.color = CGColor(red: CGFloat(c[0]), green: CGFloat(c[1]), blue: CGFloat(c[2]), alpha: 1) }
    l.lumens = Float(((p["inputs:intensity"] ?? p["intensity"])?.number ?? 1) * pow(2, (p["inputs:exposure"] ?? p["exposure"])?.number ?? 0)); if l.lightType == .spot { l.outerConeAngle = Float(cone); l.innerConeAngle = Float(cone) * (1 - Float(p.number("inputs:shaping:cone:softness", 0))) }
    if let a = l as? MDLAreaLight { a.areaRadius = Float(p.number("inputs:radius", 0.5)) }; return l
  }
  private func animation(_ p: _USDPrim) -> MDLPackedJointAnimation {
    let a = MDLPackedJointAnimation(name: p.name, jointPaths: p["joints"]?.words ?? [])
    func each(_ n: String, _ set: ([Float], Double) -> Void) { guard let q = p.properties[n] else { return }; if let all = q.samples { for s in all { set(s.value()?.floats ?? [], seconds(s.time)) } } else { set(q.value?.floats ?? [], 0) } }
    func three(_ f: [Float]) -> [SIMD3<Float>] { (0..<f.count / 3).map { SIMD3(f[3 * $0], f[3 * $0 + 1], f[3 * $0 + 2]) } }
    each("translations") { a.translations.set(float3Array: three($0), atTime: $1) }; each("scales") { a.scales.set(float3Array: three($0), atTime: $1) }
    each("rotations") { f, t in a.rotations.set(floatQuaternionArray: (0..<f.count / 4).map { simd_quatf(ix: f[4 * $0], iy: f[4 * $0 + 1], iz: f[4 * $0 + 2], r: f[4 * $0 + 3]) }, atTime: t) }
    animations.append(a); moving[p.path] = a; return a
  }
}
extension MDLAsset {
  func usd(_ data: Data, _ url: URL) throws {
    let stage = try _USDStage(data, url), reader = USDAssetReader(stage, bufferAllocator, vertexDescriptor); for o in reader.objects() { add(o) }; for a in reader.animations { animations.add(a) }
    startTime = (stage.start ?? 0) / stage.codesPerSecond; endTime = (stage.end ?? 0) / stage.codesPerSecond; if endTime > startTime { frameInterval = 1 / stage.codesPerSecond }; upAxis = stage.upAxis == "Z" ? [0, 0, 1] : stage.upAxis == "X" ? [1, 0, 0] : [0, 1, 0]
  }
}
