import CoreGraphics
import Foundation
import ModelIO
import UIKit
import simd

/// Models in USD files, as nodes. What reads the files is in Model I/O.
@_spi(USD) public final class USDScene {
  private let stage: _USDStage
  private var nodes: [String: SCNNode] = [:], materials: [String: SCNMaterial] = [:], geometries: [String: SCNGeometry] = [:], waiting: [(SCNNode, _USDSkin)] = [], pictures: [String: CGImage] = [:]
  /// What moves each node, by the node's path or its skeleton's
  public private(set) var movements: [(name: String, parts: [(node: SCNNode, animation: CAAnimation)])] = []
  var entries: [String: NSObject] = [:]
  public init(_ stage: _USDStage) { self.stage = stage }

  public var length: Double { max(0, ((stage.end ?? 0) - (stage.start ?? 0)) / stage.codesPerSecond) }
  /// Nodes for everything in the file, without their movement
  public func tops() -> [SCNNode] {
    let all = stage.root.children.compactMap(node)
    for (node, skin) in waiting {
      guard let holder = nodes[skin.skeleton], let s = stage.prim(skin.skeleton).flatMap(stage.skeleton) else { continue }; let bones = s.joints.map { nodes[s.path + "#" + $0]! }
      func source(_ data: Data, _ kind: SCNGeometrySource.Semantic, _ floats: Bool, _ size: Int) -> SCNGeometrySource { SCNGeometrySource(data: data, semantic: kind, vectorCount: data.count / size / 4, usesFloatComponents: floats, componentsPerVector: 4, bytesPerComponent: size, dataOffset: 0, dataStride: size * 4) }
      let k = SCNSkinner(baseGeometry: node.geometry, bones: bones, boneInverseBindTransforms: s.bind.map { NSValue(scnMatrix4: SCNMatrix4($0.inverse)) }, boneWeights: source(skin.weights.withUnsafeBytes { Data($0) }, .boneWeights, true, 4), boneIndices: source(skin.bones.withUnsafeBytes { Data($0) }, .boneIndices, false, 2))
      k.baseGeometryBindTransform = SCNMatrix4(skin.bind); k.skeleton = holder; node.skinner = k
    }
    return all
  }
  private func node(_ p: _USDPrim) -> SCNNode? {
    if ["Material", "Shader", "NodeGraph", "GeomSubset", "BlendShape", "SkelAnimation"].contains(p.type) { return nil }
    let n = SCNNode(); n.name = p.name; n.simdTransform = p.transform(); n.isHidden = p.isInvisible; nodes[p.path] = n; entries[p.path] = n
    if let m = stage.mesh(p) {
      let g = geometry(p, m); n.geometry = g; if let skin = stage.skin(p, m) { waiting.append((n, skin)) }
      let forms = stage.forms(p, m)
      if !forms.isEmpty {
        let morpher = SCNMorpher(); morpher.targets = forms.map { f in let t = SCNGeometry(sources: [SCNGeometrySource(vertices: zip(m.points, f.moves).map { SCNVector3($0 + $1) }), SCNGeometrySource(normals: zip(m.normals, f.normals).map { SCNVector3(simd_normalize($0 + $1)) })], elements: g.elements); t.name = f.name; return t }
        for (i, w) in (stage.formWeights(p)?.at(nil) ?? []).enumerated() { morpher.setWeight(CGFloat(w), forTargetAt: i) }; n.morpher = morpher
      }
    }
    if p.type == "Camera" { n.camera = camera(p) } else if p.type.hasSuffix("Light"), p.type != "DomeLight" { n.light = light(p) }
    if let s = stage.skeleton(p) {
      let now = stage.pose(s)?.at(nil) ?? s.rest, bones = s.names.enumerated().map { i, name in let b = SCNNode(); b.name = name; b.simdTransform = now[i]; nodes[p.path + "#" + s.joints[i]] = b; return b }
      for (i, b) in bones.enumerated() { (s.parents[i].map { bones[$0] } ?? n).addChildNode(b) }
    }
    for c in p.children { if let c = node(c) { n.addChildNode(c) } }; return n
  }

  private func geometry(_ p: _USDPrim, _ m: _USDMesh) -> SCNGeometry {
    var sources = [SCNGeometrySource(vertices: m.points.map { SCNVector3($0) }), SCNGeometrySource(normals: m.normals.map { SCNVector3($0) })]
    for t in [m.places, m.morePlaces].compactMap({ $0 }) { sources.append(SCNGeometrySource(textureCoordinates: t.map { CGPoint(x: Double($0.x), y: 1 - Double($0.y)) })) }
    if let c = m.colors { sources.append(SCNGeometrySource(data: c.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: c.count, usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16)) }
    let g = SCNGeometry(sources: sources, elements: m.parts.map { SCNGeometryElement(indices: $0.indices, primitiveType: .triangles) }); g.name = p.name
    g.materials = m.parts.map { part in
      if let path = part.material, let found = material(path) { if !m.isDoubleSided { return found }; found.isDoubleSided = true; return found }
      let plain = SCNMaterial(); plain.lightingModel = .physicallyBased; plain.roughness.contents = NSNumber(value: 0.5); plain.isDoubleSided = m.isDoubleSided
      let c = p["primvars:displayColor"]?.floats ?? []; plain.diffuse.contents = m.colors == nil ? c.count >= 3 ? Self.color(SIMD3(c[0], c[1], c[2])) : UIColor(white: 0.5, alpha: 1) : UIColor.white; return plain
    }
    return g
  }
  public static func color(_ c: SIMD3<Float>) -> UIColor { let d = _display(c); return UIColor(red: CGFloat(d.x), green: CGFloat(d.y), blue: CGFloat(d.z), alpha: 1) }
  /// A picture of the file. One channel of it becomes a gray one, or one that is as opaque as the channel says.
  public func picture(_ p: _USDMaterial.Picture, clear: Bool = false) -> CGImage? {
    let key = p.url.path + "#" + p.channel + (clear ? "#" : ""); if let old = pictures[key] { return old }
    guard let whole = _usdData(at: p.url).flatMap({ UIImage(data: $0)?.cgImage }) else { NSLog("SceneKit: %@ can't be read.", p.url.lastPathComponent); return nil }; var out = whole
    if p.channel != "rgb", let c = ["r": 0, "g": 1, "b": 2, "a": 3][p.channel], clear || c != 0 {
      let w = whole.width, h = whole.height; var b = [UInt8](repeating: 0, count: w * h * 4)
      b.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.draw(whole, in: CGRect(x: 0, y: 0, width: w, height: h)) }
      for i in 0..<w * h { let v = b[4 * i + c]; for k in 0..<4 { b[4 * i + k] = k == 3 && !clear ? 255 : v } }
      if let made = CGDataProvider(data: Data(b) as CFData).flatMap({ CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: $0, decode: nil, shouldInterpolate: true, intent: .defaultIntent) }) { out = made }
    }
    pictures[key] = out; return out
  }
  private func material(_ path: String) -> SCNMaterial? {
    if let m = materials[path] { return m }; guard let u = stage.material(path) else { return nil }; let m = SCNMaterial(); m.name = u.name; m.lightingModel = .physicallyBased; materials[path] = m; entries[path] = m
    func set(_ to: SCNMaterialProperty, _ name: String, color: Bool = false, usual: Float? = nil) {
      if let p = u.picture(name) {
        to.contents = p.channel == "rgb" ? p.url : picture(p); let modes: [String: SCNWrapMode] = ["clamp": .clamp, "mirror": .mirror, "black": .clampToBorder]; (to.wrapS, to.wrapT) = (modes[p.wrapS] ?? .repeat, modes[p.wrapT] ?? .repeat); to.mipFilter = .linear
        if name != "normal" { to.intensity = CGFloat(p.scale.x) }
        if p.size != .one || p.turn != 0 || p.offset != .zero {  // USD counts from the bottom, SceneKit from the top.
          let flip = simd_float4x4([1, 0, 0, 0], [0, -1, 0, 0], [0, 0, 1, 0], [0, 1, 0, 1]); var t = simd_float4x4(simd_quatf(angle: p.turn, axis: [0, 0, 1])) * simd_float4x4(diagonal: SIMD4(p.size.x, p.size.y, 1, 1)); t.columns.3 = SIMD4(p.offset.x, p.offset.y, 0, 1); to.contentsTransform = SCNMatrix4(flip * t * flip)
        }
      } else if color, let c = u.color(name) { to.contents = Self.color(c) } else if let n = u.number(name) ?? usual { to.contents = NSNumber(value: n) }
    }
    m.diffuse.contents = Self.color(SIMD3(repeating: 0.18)); set(m.diffuse, "diffuseColor", color: true); set(m.metalness, "metallic", usual: 0); set(m.roughness, "roughness", usual: 0.5); set(m.emission, "emissiveColor", color: true); if u.picture("normal") != nil { set(m.normal, "normal") }
    if u.picture("occlusion") != nil { set(m.ambientOcclusion, "occlusion") }; if (u.number("clearcoat") ?? 0) > 0 || u.picture("clearcoat") != nil { set(m.clearCoat, "clearcoat"); set(m.clearCoatRoughness, "clearcoatRoughness", usual: 0.01) }
    if let o = u.number("opacity"), o < 1 { m.transparency = CGFloat(o) } else if let p = u.picture("opacity") { m.transparent.contents = picture(p, clear: true); (m.transparent.wrapS, m.transparent.wrapT) = (.repeat, .repeat) }
    return m
  }
  private func camera(_ p: _USDPrim) -> SCNCamera {
    let c = SCNCamera(), high = p.number("verticalAperture", 15.2908), f = p.number("focalLength", 50); c.name = p.name
    if f > 0 { c.fieldOfView = CGFloat(2 * atan(high / (2 * f)) * 180 / .pi) }; if let r = p["clippingRange"]?.floats, r.count > 1 { c.zNear = Double(r[0]); c.zFar = Double(r[1]) }
    // A camera without perspective sees as much as its film is high, in tenths of a unit.
    if p["projection"]?.word == "orthographic" { c.usesOrthographicProjection = true; c.orthographicScale = high / 20 }; return c
  }
  private func light(_ p: _USDPrim) -> SCNLight {
    let l = SCNLight(), cone = (p["inputs:shaping:cone:angle"] ?? p["shaping:cone:angle"])?.number ?? 90; l.name = p.name
    l.type = p.type == "DistantLight" ? .directional : ["RectLight", "DiskLight"].contains(p.type) ? .area : cone < 90 ? .spot : .omni; if l.type == .spot { l.spotOuterAngle = CGFloat(cone * 2); l.spotInnerAngle = CGFloat(cone * 2 * (1 - p.number("inputs:shaping:cone:softness", 0))) }
    if let c = (p["inputs:color"] ?? p["color"])?.floats, c.count >= 3 { l.color = Self.color(SIMD3(c[0], c[1], c[2])) }; l.intensity = CGFloat(((p["inputs:intensity"] ?? p["intensity"])?.number ?? 1) * pow(2, (p["inputs:exposure"] ?? p["exposure"])?.number ?? 0)); return l
  }

  // MARK: Movement

  public func readMovements() {
    let start = stage.start ?? 0, length = self.length; guard length > 0 else { return }
    func at(_ times: [Double], angles: Bool = false) -> [Double] {
      var all = Set(times.map { min(max($0, start), start + length * stage.codesPerSecond) }); all.insert(start); all.insert(start + length * stage.codesPerSecond)
      if angles, length < 600 { for i in 0...Int(length * 30) { all.insert(start + Double(i) / 30 * stage.codesPerSecond) } }; return all.sorted()
    }
    func keys(_ path: String, _ times: [Double], _ values: [Any]) -> CAKeyframeAnimation { let k = CAKeyframeAnimation(keyPath: path); k.keyTimes = times.map { NSNumber(value: ($0 - start) / stage.codesPerSecond / length) }; k.values = values; k.duration = length; return k }
    func group(_ times: [Double], _ all: [simd_float4x4]) -> CAAnimation {
      var places: [Any] = [], turns: [Any] = [], sizes: [Any] = [], before: simd_quatf?
      for m in all { let p = m.parts; var q = p.turn; if let b = before, simd_dot(b.vector, q.vector) < 0 { q = simd_quatf(vector: -q.vector) }; before = q; places.append(SCNVector3(p.position)); turns.append(SCNVector4(q.vector)); sizes.append(SCNVector3(p.scale)) }
      let g = CAAnimationGroup(); g.animations = [keys("position", times, places), keys("orientation", times, turns), keys("scale", times, sizes)]; g.duration = length; return g
    }
    stage.root.walk { p in
      guard let n = nodes[p.path] else { return }
      let moves = p.moves; if moves.count > 1 { let t = at(moves, angles: p.turnsByAngles); movements.append((p.name, [(n, group(t, p.places(at: t)))])) }
      if let s = stage.skeleton(p), let pose = stage.pose(s), pose.times.count > 1 { let t = at(pose.times), all = t.map { pose.at($0) }; movements.append((s.animation?.name ?? p.name, s.joints.indices.map { j in (nodes[p.path + "#" + s.joints[j]]!, group(t, all.map { $0[j] })) })) }
      if let morpher = n.morpher, let w = stage.formWeights(p), w.times.count > 1 { let t = at(w.times), all = t.map { w.at($0) }; movements.append((p.name + "-forms", morpher.targets.indices.map { i in (n, keys("morpher.weights[\(i)]", t, all.map { NSNumber(value: i < $0.count ? $0[i] : 0) })) })) }
    }
  }

  func fill(_ scene: SCNScene, options: [SCNScene.LoadingOption: Any]?) {
    func number(_ key: SCNScene.LoadingOption) -> Double? { (options?[key] as? NSNumber)?.doubleValue ?? options?[key] as? Double ?? (options?[key] as? Bool).map { $0 ? 1 : 0 } }
    for n in tops() { scene.rootNode.addChildNode(n) }
    var whole = simd_float4x4(1), axis = stage.upAxis
    if number(.convertToYUp) ?? 0 != 0 { if axis == "Z" { whole = simd_float4x4(simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])) }; axis = "Y" }
    if let unit = number(.convertUnitsToMeters), unit > 0 { let size = Float(stage.metersPerUnit / unit); whole = simd_float4x4(diagonal: SIMD4(size, size, size, 1)) * whole }
    if whole != simd_float4x4(1) { let top = SCNNode(); top.simdTransform = whole; for c in scene.rootNode.childNodes { c.removeFromParentNode(); top.addChildNode(c) }; scene.rootNode.addChildNode(top) }
    scene.setAttribute(NSValue(scnVector3: axis == "Z" ? SCNVector3(0, 0, 1) : SCNVector3(0, 1, 0)), forKey: SCNScene.Attribute.upAxis.rawValue)

    let policy = options?[.animationImportPolicy] as? SCNSceneSource.AnimationImportPolicy ?? (options?[.animationImportPolicy] as? String).map(SCNSceneSource.AnimationImportPolicy.init(rawValue:)) ?? .playRepeatedly
    readMovements()
    for (name, parts) in movements { for (i, (node, a)) in parts.enumerated() {
      a.repeatCount = policy == .play ? 1 : .infinity; a.isRemovedOnCompletion = policy == .play; let key = parts.count > 1 && parts[0].node === node ? "\(name)-\(i)" : name; entries["\(name)-\(i)"] = a; if policy != .doNotPlay { node.addAnimation(a, forKey: key) }
    } }
    if length > 0 { for (key, value) in [(SCNScene.Attribute.startTime, 0), (.endTime, length), (.frameRate, stage.codesPerSecond)] { scene.setAttribute(value, forKey: key.rawValue) } }
    scene.identified = entries
  }
}
