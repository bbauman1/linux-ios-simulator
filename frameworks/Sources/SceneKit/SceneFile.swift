import ModelIO
import Foundation
import UIKit
import simd

// Apple's .scn files: keyed archives of the scene's own objects. The names of the values come from looking into such files.

extension SceneArchive.Object {
  /// What an NSData holds, or an NSMutableData, which can have another name for it.
  var content: Data? { if case .data(let d)? = value("NS.data") ?? value("NS.bytes") { return Data(d) }; return nil }
  func data(_ key: String) -> Data? { if case .data(let d)? = value(key) { return Data(d) }; return object(key)?.content }
  /// Floats in a row: a position, a matrix and so on.
  func floats(_ key: String, _ count: Int) -> [Float]? {
    guard case .data(let d)? = value(key), d.count >= count * 4 else { return nil }
    return d.withUnsafeBytes { raw in (0..<count).map { raw.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self) } }
  }
  func vector(_ key: String) -> SIMD3<Float>? { floats(key, 3).map { SIMD3($0[0], $0[1], $0[2]) } }
  func matrix(_ key: String) -> SCNMatrix4? { floats(key, 16).map { v in SCNMatrix4(simd_float4x4(SIMD4(v[0], v[1], v[2], v[3]), SIMD4(v[4], v[5], v[6], v[7]), SIMD4(v[8], v[9], v[10], v[11]), SIMD4(v[12], v[13], v[14], v[15]))) } }
  func whole(_ key: String) -> Int? { number(key).map { Int($0) } }
  /// A color: an object, an archive of its own inside, or four floats.
  func shade(_ key: String) -> UIColor? {
    if let data = data(key) {
      if let inner = SceneArchive(data) { return (inner.top["root"] ?? inner.top["color"] ?? inner.top.values.first).flatMap { inner.object($0) }.flatMap(SceneArchive.color) }
      if data.count == 16 { let v = data.withUnsafeBytes { raw in (0..<4).map { CGFloat(raw.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self)) } }; return UIColor(red: v[0], green: v[1], blue: v[2], alpha: v[3]) }
    }
    return object(key).flatMap(SceneArchive.color)
  }
  func objects(_ key: String) -> [SceneArchive.Object] { object(key)?.array ?? [] }
  /// An object inside a dictionary.
  func inner(_ key: String) -> SceneArchive.Object? {
    for (k, v) in zip(list("NS.keys"), list("NS.objects")) { if case .string(let k) = k, k == key { return archive.object(v) } }; return nil
  }
  /// The objects of a list, each with its place in the file, by which others refer to it
  func numbered(_ key: String) -> [(place: Int?, object: SceneArchive.Object)] {
    guard case .list(let all)? = object(key)?.map["NS.objects"].map(archive.resolved) else { return [] }
    return all.compactMap { one in archive.object(one).map { if case .ref(let i) = one { return (i, $0) }; return (nil, $0) } }
  }
  /// Data in a dictionary: the bytes themselves, or an object that holds them
  func innerData(_ key: String) -> Data? {
    for (k, v) in zip(list("NS.keys"), list("NS.objects")) { if case .string(let k) = k, k == key { if case .data(let d) = archive.resolved(v) { return Data(d) }; return archive.object(v)?.content } }; return nil
  }
}

final class SceneFile {
  private let folder: URL, archive: SceneArchive, root: SceneArchive.Object
  private var nodes: [Int: SCNNode] = [:], skins: [(SCNNode, SceneArchive.Object)] = []

  init(_ data: Data) throws {
    guard let archive = SceneArchive(data), let root = archive.top["root"].flatMap({ archive.object($0) }), root.className == "SCNScene" else { throw NSError(domain: "SCNKitErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: "The data holds no scene."]) }
    (folder, self.archive, self.root) = (URL(fileURLWithPath: "/"), archive, root)
  }
  init(_ url: URL) throws {
    func bad(_ text: String) -> NSError { NSError(domain: "SCNKitErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: text, NSURLErrorKey: url]) }
    let data = try Data(contentsOf: url)
    guard let archive = SceneArchive(data), let root = archive.top["root"].flatMap({ archive.object($0) }), root.className == "SCNScene" else {
      throw bad(data.starts(with: Array("bplist".utf8)) ? "The file holds no scene." : "tapsim's SceneKit can't read this kind of .\(url.pathExtension) file.")
    }
    (folder, self.archive, self.root) = (url.deletingLastPathComponent(), archive, root)
  }

  func fill(_ scene: SCNScene) {
    if let v = root.number("fogStartDistance") { scene.fogStartDistance = v }
    if let v = root.number("fogEndDistance") { scene.fogEndDistance = v }
    if let v = root.number("fogDensityExponent") { scene.fogDensityExponent = v }
    if let v = root.shade("fogColor") { scene.fogColor = v }
    if let v = root.flag("paused") { scene.isPaused = v }
    for (key, name) in [("startTime", SCNScene.Attribute.startTime), ("endTime", .endTime), ("frameRate", .frameRate)] { if let v = root.number(key) { scene.setAttribute(Double(v), forKey: name.rawValue) } }
    if let one = root.object("background") { read(one, scene.background) }
    if let one = root.object("environment") { read(one, scene.lightingEnvironment) }
    if let node = root.object("rootNode") { if case .ref(let i)? = root.map["rootNode"] { nodes[i] = scene.rootNode }; read(node, scene.rootNode); dress() }
  }

  // MARK: Nodes

  private func node(_ file: SceneArchive.Object) -> SCNNode {
    let node: SCNNode
    if file.className == "SCNReferenceNode", let name = file.object("referenceURL")?.string("NS.relative"), let url = find(name) {
      let one = SCNReferenceNode(url: url)!; one.loadingPolicy = .init(rawValue: file.whole("loadingPolicy") ?? 0) ?? .immediate; node = one
      if one.loadingPolicy == .immediate { one.load() }
    } else { node = SCNNode() }
    read(file, node); return node
  }
  private func read(_ file: SceneArchive.Object, _ node: SCNNode) {
    node.name = file.string("name"); node.entity = file.string("entityID") ?? file.string("nodeID")
    if let m = file.matrix("transform") { node.transform = m }
    if let v = file.vector("position") { node.simdPosition = v }
    if let v = file.vector("scale") { node.simdScale = v }
    if let v = file.floats("orientation", 4) { node.orientation = SCNQuaternion(v[0], v[1], v[2], v[3]) }
    else if let v = file.floats("rotation", 4) { node.rotation = SCNVector4(v[0], v[1], v[2], v[3]) }
    else if let v = file.vector("eulerAngles") { node.simdEulerAngles = v }
    if let m = file.matrix("pivot") { node.pivot = m }
    if let v = file.number("opacity") { node.opacity = v }
    if let v = file.flag("hidden") { node.isHidden = v }
    if let v = file.flag("castsShadow") { node.castsShadow = v }
    if let v = file.flag("paused") { node.isPaused = v }
    if let v = file.whole("renderingOrder") { node.renderingOrder = v }
    if let v = file.whole("categoryBitMask") { node.categoryBitMask = v }
    if let one = file.object("geometry") { node.geometry = geometry(one) }
    if let one = file.object("physicsBody") { node.physicsBody = body(one, node) }
    if let one = file.object("light") { node.light = light(one) }
    if let one = file.object("camera") { node.camera = camera(one) }
    for one in file.objects("particleSystem") { let system = SCNParticleSystem(); fill(system, one); node.addParticleSystem(system) }
    for (place, one) in file.numbered("childNodes") { let child = self.node(one); if let place { nodes[place] = child }; node.addChildNode(child) }
    if let one = file.object("skinner") { skins.append((node, one)) }
    // The paths of an animation name nodes below this one.
    if let all = file.object("animations") {
      let keys = (file.object("animation-keys")?.plain as? [String]) ?? [], players = file.objects("animation-players")
      for (key, value) in zip(all.list("NS.keys"), all.list("NS.objects")) {
        guard case .string(let k) = key, let plan = archive.object(value), let a = animation(plan) else { continue }
        let player = keys.firstIndex(of: k).flatMap { players.indices.contains($0) ? players[$0] : nil }, speed = player?.number("speed") ?? 1, weight = player?.number("weight") ?? 1
        if speed == 1, weight == 1, player?.flag("paused") != true { node.addAnimation(a, forKey: k); continue }
        let p = SCNAnimationPlayer(animation: SCNAnimation(caAnimation: a)); (p.speed, p.blendFactor, p.paused) = (speed, weight, player?.flag("paused") ?? false); node.addAnimationPlayer(p, forKey: k)
      }
    }
    if let keys = file.object("action-keys")?.plain as? [String], let all = file.object("actions") {
      for (key, value) in zip(all.list("NS.keys"), all.list("NS.objects")) { if case .string(let k) = key, keys.contains(k), let one = archive.object(value), let action = action(one) { node.runAction(action, forKey: k) } }
    }
  }
  /// Skins name their bones, which can come later in the file, so this waits for all nodes.
  private func dress() {
    for (node, file) in skins {
      guard let weights = file.object("boneWeights").flatMap(source), let indices = file.object("boneIndices").flatMap(source) else { continue }
      let bones = file.numbered("bones").map { place, one in place.flatMap { nodes[$0] } ?? self.node(one) }, back = bones.indices.compactMap { file.matrix("baseGeometryBindTransform-\($0)") }
      let skinner = SCNSkinner(baseGeometry: node.geometry ?? file.object("baseGeometry").map(geometry), bones: bones, boneInverseBindTransforms: back.count == bones.count ? back.map { NSValue(scnMatrix4: $0) } : nil, boneWeights: weights, boneIndices: indices)
      if let m = file.matrix("baseGeometryBindTransform") { skinner.baseGeometryBindTransform = m }
      if case .ref(let i)? = file.map["skeleton"], let top = nodes[i] { skinner.skeleton = top } else { skinner.skeleton = bones.first }
      node.skinner = skinner
    }
    skins = []
  }
  private func light(_ file: SceneArchive.Object) -> SCNLight {
    let l = SCNLight(); l.name = file.string("name"); l.type = .init(rawValue: file.string("type") ?? "omni")
    if let v = file.shade("color") { l.color = v }
    if let v = file.shade("shadowColor") { l.shadowColor = v }
    if let v = file.flag("castsShadow") { l.castsShadow = v }
    if let v = file.whole("lightCategoryBitMask") { l.categoryBitMask = v }
    if let v = file.whole("shadowSampleCount") { l.shadowSampleCount = v }
    if let v = file.object("shadowMapSize")?.size("NS.sizeval") ?? file.size("shadowMapSize") { l.shadowMapSize = v }
    let numbers: [(String, ReferenceWritableKeyPath<SCNLight, CGFloat>)] = [("intensity", \.intensity), ("temperature", \.temperature), ("shadowRadius", \.shadowRadius), ("shadowBias", \.shadowBias), ("orthographicScale", \.orthographicScale), ("zNear", \.zNear), ("zFar", \.zFar),
      ("attenuationStartDistance", \.attenuationStartDistance), ("attenuationEndDistance", \.attenuationEndDistance), ("attenuationFalloffExponent", \.attenuationFalloffExponent), ("spotInnerAngle", \.spotInnerAngle), ("spotOuterAngle", \.spotOuterAngle), ("maximumShadowDistance", \.maximumShadowDistance)]
    for (key, path) in numbers { if let v = file.number(key) { l[keyPath: path] = v } }
    return l
  }
  private func camera(_ file: SceneArchive.Object) -> SCNCamera {
    let c = SCNCamera(); c.name = file.string("name")
    if let v = file.number("zNear") { c.zNear = Double(v) }
    if let v = file.number("zFar") { c.zFar = Double(v) }
    if let v = file.flag("automaticallyAdjustsZRange") { c.automaticallyAdjustsZRange = v }
    if let v = file.whole("categoryBitMask") { c.categoryBitMask = v }
    if let v = file.number("orthographicScale") { c.orthographicScale = Double(v) }
    if let v = file.flag("usesOrthographicProjection") { c.usesOrthographicProjection = v }
    // Old files have an angle for each direction, and 0 for the usual one. Newer ones also have the lens.
    let x = file.number("xFov") ?? 0, y = file.number("yFov") ?? 0
    if let v = file.number("fov"), v > 0 { c.fieldOfView = v; if file.whole("projectionDirection") == 1 { c.projectionDirection = .horizontal } }
    else if y > 0 { c.fieldOfView = y } else if x > 0 { c.projectionDirection = .horizontal; c.fieldOfView = x }
    return c
  }

  private func body(_ file: SceneArchive.Object, _ node: SCNNode) -> SCNPhysicsBody {
    var shape: SCNPhysicsShape?
    if file.flag("isDefaultShape") != true, let one = file.object("physicsShape") {
      var options: [SCNPhysicsShape.Option: Any] = [:]; for (key, value) in one.object("options")?.dictionary ?? [:] { options[.init(rawValue: key)] = value }
      if let g = one.object("referenceObject"), g.className != "SCNNode" { shape = SCNPhysicsShape(geometry: geometry(g), options: options) } else if let g = node.geometry { shape = SCNPhysicsShape(geometry: g, options: options) }
    }
    let b = SCNPhysicsBody(type: .init(rawValue: file.whole("type") ?? 0) ?? .static, shape: shape)
    let numbers: [(String, ReferenceWritableKeyPath<SCNPhysicsBody, CGFloat>)] = [("mass", \.mass), ("charge", \.charge), ("friction", \.friction), ("restitution", \.restitution), ("rollingFriction", \.rollingFriction), ("damping", \.damping), ("angularDamping", \.angularDamping)]
    for (key, path) in numbers { if let v = file.number(key) { b[keyPath: path] = v } }
    if let v = file.vector("velocity") { b.velocity = SCNVector3(v) }
    if let v = file.floats("angularVelocity", 4) { b.angularVelocity = SCNVector4(v[0], v[1], v[2], v[3]) }
    if let v = file.vector("velocityFactor") { b.velocityFactor = SCNVector3(v) }
    if let v = file.vector("angularVelocityFactor") { b.angularVelocityFactor = SCNVector3(v) }
    if file.flag("explicitMomentOfInertia") == true, let v = file.vector("momentOfInertia") { b.momentOfInertia = SCNVector3(v) }
    if let v = file.whole("categoryBitMask") { b.categoryBitMask = v }
    if let v = file.whole("collisionBitMask") { b.collisionBitMask = v }
    if let v = file.whole("contactTestBitMask") { b.contactTestBitMask = v }
    if let v = file.flag("ignoreGravity") { b.isAffectedByGravity = !v }
    if let v = file.flag("allowsResting") { b.allowsResting = v }
    return b
  }

  // MARK: Shapes

  private func geometry(_ file: SceneArchive.Object) -> SCNGeometry {
    func n(_ key: String, _ normal: CGFloat) -> CGFloat { file.number(key) ?? normal }
    func i(_ key: String, _ normal: Int) -> Int { file.whole(key) ?? normal }
    let made: SCNGeometry
    switch file.className {
    case "SCNBox":
      let g = SCNBox(width: n("boxwidth", 1), height: n("boxheight", 1), length: n("boxlength", 1), chamferRadius: n("boxchamferRadius", 0))
      (g.widthSegmentCount, g.heightSegmentCount, g.lengthSegmentCount, g.chamferSegmentCount) = (i("boxwidthSegmentCount", 1), i("boxheightSegmentCount", 1), i("boxlengthSegmentCount", 1), i("boxchamferSegmentCount", 5)); made = g
    case "SCNPlane":
      let g = SCNPlane(width: n("width", 1), height: n("height", 1)); (g.cornerRadius, g.cornerSegmentCount, g.widthSegmentCount, g.heightSegmentCount) = (n("cornerRadius", 0), i("cornerSegmentCount", 10), i("widthSegmentCount", 1), i("heightSegmentCount", 1)); made = g
    case "SCNSphere": let g = SCNSphere(radius: n("sphereradius", 0.5)); (g.isGeodesic, g.segmentCount) = (file.flag("spheregeodesic") ?? false, i("spheresegmentCount", 48)); made = g
    case "SCNCylinder": let g = SCNCylinder(radius: n("cylinderradius", 0.5), height: n("cylinderheight", 1)); (g.radialSegmentCount, g.heightSegmentCount) = (i("cylinderradialSegmentCount", 48), i("cylinderheightSegmentCount", 1)); made = g
    // The other shapes follow the pattern of these; no file with one was at hand.
    case "SCNCone": let g = SCNCone(topRadius: n("conetopRadius", 0), bottomRadius: n("conebottomRadius", 0.5), height: n("coneheight", 1)); (g.radialSegmentCount, g.heightSegmentCount) = (i("coneradialSegmentCount", 48), i("coneheightSegmentCount", 1)); made = g
    case "SCNTube": let g = SCNTube(innerRadius: n("tubeinnerRadius", 0.25), outerRadius: n("tubeouterRadius", 0.5), height: n("tubeheight", 1)); (g.radialSegmentCount, g.heightSegmentCount) = (i("tuberadialSegmentCount", 48), i("tubeheightSegmentCount", 1)); made = g
    case "SCNCapsule": let g = SCNCapsule(capRadius: n("capsulecapRadius", 0.5), height: n("capsuleheight", 2)); (g.radialSegmentCount, g.capSegmentCount) = (i("capsuleradialSegmentCount", 48), i("capsulecapSegmentCount", 24)); made = g
    case "SCNTorus": let g = SCNTorus(ringRadius: n("torusringRadius", 0.5), pipeRadius: n("toruspipeRadius", 0.25)); (g.ringSegmentCount, g.pipeSegmentCount) = (i("torusringSegmentCount", 48), i("toruspipeSegmentCount", 24)); made = g
    case "SCNPyramid": made = SCNPyramid(width: n("pyramidwidth", 1), height: n("pyramidheight", 1), length: n("pyramidlength", 1))
    case "SCNFloor": let g = SCNFloor(); (g.width, g.length, g.reflectivity, g.reflectionFalloffStart, g.reflectionFalloffEnd) = (n("width", 0), n("length", 0), n("reflectivity", 0.25), n("reflectionFalloffStart", 0), n("reflectionFalloffEnd", 0)); made = g
    default:
      let kinds = ["Vertex", "Normal", "Color", "Texcoord", "Tangent", "BoneWeights", "BoneIndices"]
      let sources = kinds.flatMap { kind in file.objects("kGeometrySourceSemantic" + kind).compactMap { source($0) } }
      made = SCNGeometry(sources: sources, elements: file.objects("elements").compactMap { element($0) })
    }
    made.name = file.string("name"); made.subdivisionLevel = i("subdivisionLevel", 0)
    let all = file.objects("materials"); if !all.isEmpty { made.materials = all.map { material($0) } }
    return made
  }
  private func source(_ file: SceneArchive.Object) -> SCNGeometrySource? {
    guard let data = file.data("data"), let name = file.string("semantic"), let count = file.whole("vectorCount"), let parts = file.whole("componentsPerVector"), let bytes = file.whole("bytesPerComponent") else { return nil }
    let offset = file.whole("dataOffset") ?? 0, given = file.whole("dataStride") ?? 0, stride = given > 0 ? given : parts * bytes
    guard count > 0, parts > 0, bytes > 0, offset >= 0, count <= data.count, offset + (count - 1) * stride + parts * bytes <= data.count else { return nil }
    return SCNGeometrySource(data: data, semantic: .init(rawValue: name), vectorCount: count, usesFloatComponents: file.flag("floatComponents") ?? true, componentsPerVector: parts, bytesPerComponent: bytes, dataOffset: offset, dataStride: stride)
  }
  private func element(_ file: SceneArchive.Object) -> SCNGeometryElement? {
    guard let data = file.data("elementData"), let kind = SCNGeometryPrimitiveType(rawValue: file.whole("primitiveType") ?? 0), let count = file.whole("primitiveCount"), let bytes = file.whole("bytesPerIndex") else { return nil }
    let one = SCNGeometryElement(data: data, primitiveType: kind, primitiveCount: count, bytesPerIndex: bytes)
    if let v = file.number("ptSize") { one.pointSize = v }
    return one
  }

  // MARK: Particles

  /// A .scnp file, which holds a system and nothing else.
  static func particles(_ url: URL, _ system: SCNParticleSystem) throws {
    guard let archive = SceneArchive(try Data(contentsOf: url)), let root = archive.top["root"].flatMap({ archive.object($0) }), root.className == "SCNParticleSystem" else { throw CocoaError(.fileReadCorruptFile) }
    SceneFile(url.deletingLastPathComponent(), archive, root).fill(system, root)
  }
  private init(_ folder: URL, _ archive: SceneArchive, _ root: SceneArchive.Object) { (self.folder, self.archive, self.root) = (folder, archive, root) }
  private func fill(_ s: SCNParticleSystem, _ file: SceneArchive.Object) {
    for (key, path) in SCNParticleSystem.numbers { if let v = file.number(key) { s[keyPath: path] = v } }
    for (key, path) in SCNParticleSystem.flags { if let v = file.flag(key) { s[keyPath: path] = v } }
    if let v = file.whole("imageSequenceRowCount") { s.imageSequenceRowCount = v }
    if let v = file.whole("imageSequenceColumnCount") { s.imageSequenceColumnCount = v }
    func choice<T: RawRepresentable>(_ key: String, _ path: ReferenceWritableKeyPath<SCNParticleSystem, T>) where T.RawValue == Int { if let v = file.whole(key).flatMap(T.init(rawValue:)) { s[keyPath: path] = v } }
    choice("birthLocation", \.birthLocation); choice("birthDirection", \.birthDirection); choice("imageSequenceAnimationMode", \.imageSequenceAnimationMode); choice("blendMode", \.blendMode)
    choice("orientationMode", \.orientationMode); choice("sortingMode", \.sortingMode)
    if let v = file.vector("emittingDirection") { s.emittingDirection = SCNVector3(v) }
    if let v = file.vector("acceleration") { s.acceleration = SCNVector3(v) }
    if let v = file.vector("orientationDirection") { s.orientationDirection = SCNVector3(v) }
    if let v = file.floats("particleColorVariation", 4) { s.particleColorVariation = SCNVector4(v[0], v[1], v[2], v[3]) }
    if let v = file.shade("particleColor") { s.particleColor = v }
    if let one = file.object("emitterShape"), !one.className.isEmpty { s.emitterShape = geometry(one) }
    if let image = file.object("particleImage") {
      let place = image.dictionary
      if let name = place["path"] as? String ?? place["URL"] as? String ?? image.string("NS.relative"), let url = find(name) { s.particleImage = url }
      else if let data = image.data("data") ?? place["data"] as? Data, let picture = UIImage(data: data) { s.particleImage = picture }
    } else if let name = file.string("particleImage"), let url = find(name) { s.particleImage = url }
    for (key, path) in [("systemSpawnedOnCollision", \SCNParticleSystem.systemSpawnedOnCollision), ("systemSpawnedOnDying", \.systemSpawnedOnDying), ("systemSpawnedOnLiving", \.systemSpawnedOnLiving)] as [(String, ReferenceWritableKeyPath<SCNParticleSystem, SCNParticleSystem?>)] {
      if let one = file.object(key), one.className == "SCNParticleSystem" { let child = SCNParticleSystem(); fill(child, one); s[keyPath: path] = child }
    }
    guard let all = file.object("propertyControllers") else { return }
    var controllers: [SCNParticleSystem.ParticleProperty: SCNParticlePropertyController] = [:]
    for (name, value) in zip(all.list("NS.keys"), all.list("NS.objects")) {
      guard case .string(let name) = name, let one = archive.object(value), let curve = curve(one) else { continue }
      let c = SCNParticlePropertyController(animation: curve); c.inputMode = file.whole("inputMode").flatMap(SCNParticleInputMode.init(rawValue:)) ?? .overLife
      if let v = one.whole("inputMode").flatMap(SCNParticleInputMode.init(rawValue:)) { c.inputMode = v }
      if let v = one.number("inputScale") { c.inputScale = v }; if let v = one.number("inputBias") { c.inputBias = v }
      if let v = one.string("inputProperty") { c.inputProperty = .init(rawValue: v) }
      controllers[.init(rawValue: name)] = c
    }
    s.propertyControllers = controllers
  }
  /// The keys of an animation: times as wide numbers and values as plain ones, both with the high byte first.
  private func curve(_ file: SceneArchive.Object) -> CAAnimation? {
    file.object("animation")?.inner("animation").flatMap(keyframes)
  }
  /// An animation with the way to what it moves, which a group has as "channels"
  private func animation(_ file: SceneArchive.Object) -> CAAnimation? {
    guard let plan = file.inner("animation") else { return nil }; let a: CAAnimation
    if let all = plan.inner("channels")?.array {
      let g = CAAnimationGroup(); g.animations = all.compactMap(animation); if g.animations?.isEmpty != false { return nil }; a = g
    } else if let k = keyframes(plan) { a = k } else { Missing.tell("a kind of animation in a .scn file that tapsim's SceneKit can't read yet is left out."); return nil }
    if let p = a as? CAPropertyAnimation { p.keyPath = (file.inner("targetPath")?.plain as? [String])?.joined(separator: ".") }
    let v = plan.dictionary; func number(_ key: String) -> Double? { (v[key] as? NSNumber)?.doubleValue ?? v[key] as? Double ?? (v[key] as? Int).map(Double.init) }
    a.duration = number("duration") ?? 0; a.speed = Float(number("speed") ?? 1); a.repeatCount = Float(number("repeatCount") ?? 0); (a.beginTime, a.timeOffset) = (number("beginTime") ?? 0, number("timeOffset") ?? 0)
    (a.autoreverses, a.isRemovedOnCompletion, a.usesSceneTimeBase) = (number("autoreverses") == 1, number("removeOnCompletion") != 0, number("sceneTimeBased") == 1)
    (a.fadeInDuration, a.fadeOutDuration) = (number("fadeInDuration") ?? 0, number("fadeOutDuration") ?? 0); let fill = Int(number("fillModeMask") ?? 0); a.fillMode = fill == 3 ? .both : fill == 1 ? .forwards : fill == 2 ? .backwards : .removed
    return a
  }
  private func keyframes(_ plan: SceneArchive.Object) -> CAKeyframeAnimation? {
    guard let keys = plan.inner("keyframeController"), let times = keys.innerData("keytimes-data"), let values = keys.innerData("values-data"),
      let layout = keys.inner("values")?.inner("accessor")?.dictionary, let count = layout["valuesCount"] as? Int, let stride = layout["stride"] as? Int, count > 0, stride >= 4, count <= times.count / 8, count <= values.count / stride else { return nil }
    let a = CAKeyframeAnimation(); a.duration = plan.dictionary["duration"] as? Double ?? 1; let long = a.duration > 0 ? a.duration : 1
    a.keyTimes = times.withUnsafeBytes { raw in (0..<count).map { NSNumber(value: Double(bitPattern: UInt64(bigEndian: raw.loadUnaligned(fromByteOffset: $0 * 8, as: UInt64.self))) / long) } }
    let all = values.withUnsafeBytes { raw in (0..<count).map { i in (0..<min(stride / 4, 16)).map { Float(bitPattern: UInt32(bigEndian: raw.loadUnaligned(fromByteOffset: i * stride + $0 * 4, as: UInt32.self))) } } }
    if stride == 64 { a.values = all.map { v in NSValue(scnMatrix4: SCNMatrix4(simd_float4x4(SIMD4(v[0], v[1], v[2], v[3]), SIMD4(v[4], v[5], v[6], v[7]), SIMD4(v[8], v[9], v[10], v[11]), SIMD4(v[12], v[13], v[14], v[15])))) }; return a }
    a.values = all.map { v in v.count == 1 ? NSNumber(value: v[0]) as Any : SCNVector4(v[0], v[1], v[2], v.count > 3 ? v[3] : 1) as Any }
    return a
  }

  // MARK: Materials

  private func material(_ file: SceneArchive.Object) -> SCNMaterial {
    let m = SCNMaterial(); m.name = file.string("name")
    m.lightingModel = .init(rawValue: file.string("lightingModelName") ?? "SCNLightingModelBlinn")
    if let v = file.number("shininess") { m.shininess = v }
    if let v = file.number("transparency") { m.transparency = v }
    if let v = file.whole("transparencyMode").flatMap(SCNTransparencyMode.init(rawValue:)) { m.transparencyMode = v }
    if let v = file.flag("doubleSided") { m.isDoubleSided = v }
    if let v = file.whole("cullMode").flatMap(SCNCullMode.init(rawValue:)) { m.cullMode = v }
    if let v = file.whole("blendMode").flatMap(SCNBlendMode.init(rawValue:)) { m.blendMode = v }
    if file.whole("fillMode") == 1 { m.fillMode = .lines }
    if let v = file.flag("writesToDepthBuffer") { m.writesToDepthBuffer = v }
    if let v = file.flag("readsFromDepthBuffer") { m.readsFromDepthBuffer = v }
    if let v = file.flag("locksAmbientWithDiffuse") { m.locksAmbientWithDiffuse = v }
    if let v = file.flag("litPerPixel") { m.isLitPerPixel = v }
    if let v = file.number("fresnelExponent") { m.fresnelExponent = v }
    let all: [(String, SCNMaterialProperty)] = [("diffuse", m.diffuse), ("ambient", m.ambient), ("specular", m.specular), ("emission", m.emission), ("transparent", m.transparent), ("reflective", m.reflective), ("multiply", m.multiply), ("normal", m.normal),
      ("ambientOcclusion", m.ambientOcclusion), ("selfIllumination", m.selfIllumination), ("metalness", m.metalness), ("roughness", m.roughness), ("displacement", m.displacement)]
    for (key, property) in all { if let one = file.object(key) { read(one, property) } }
    return m
  }
  /// A sky as Xcode's scene editor writes one: its settings, not its pixels
  private func sky(_ v: [String: Any]) -> MDLSkyCubeTexture {
    func number(_ key: String) -> Float { (v[key] as? NSNumber)?.floatValue ?? 0 }
    let side = Int32(min(max(number("dimensions.x"), 8), 1024))
    let t = MDLSkyCubeTexture(name: v["name"] as? String, channelEncoding: MDLTextureChannelEncoding(rawValue: Int(number("channelEncoding"))) ?? .float16, textureDimensions: [side, side], turbidity: number("turbidity"), sunElevation: number("sunElevation"), sunAzimuth: number("sunAzimuth"), upperAtmosphereScattering: number("upperAtmosphereScattering"), groundAlbedo: number("groundAlbedo"))
    (t.exposure, t.brightness, t.contrast, t.saturation, t.horizonElevation) = (number("exposure"), number("brightness"), number("contrast"), number("saturation"), number("horizonElevation"))
    if number("gamma") != 0 { t.gamma = number("gamma") }
    if number("highDynamicRangeCompression.y") > 0 { t.highDynamicRangeCompression = [number("highDynamicRangeCompression.x"), number("highDynamicRangeCompression.y")] }
    return t
  }
  private func read(_ file: SceneArchive.Object, _ p: SCNMaterialProperty) {
    if let image = file.object("image") {
      let place = image.dictionary
      if place["type"] as? String == "MDLSkyCubeTexture" { p.contents = sky(place) }
      else if let name = place["path"] as? String ?? place["URL"] as? String, let url = find(name) { p.contents = url }
      else if let data = image.data("data") ?? place["data"] as? Data, let picture = UIImage(data: data) { p.contents = picture }
    } else if let color = file.shade("color") { p.contents = color }
    else if let v = file.number("float") { p.contents = NSNumber(value: Double(v)) }
    if let v = file.number("intensity") { p.intensity = v }
    if let v = file.whole("wrapS").flatMap(SCNWrapMode.init(rawValue:)) { p.wrapS = v }
    if let v = file.whole("wrapT").flatMap(SCNWrapMode.init(rawValue:)) { p.wrapT = v }
    if let v = file.whole("magnificationFilter").flatMap(SCNFilterMode.init(rawValue:)) { p.magnificationFilter = v }
    if let v = file.whole("minificationFilter").flatMap(SCNFilterMode.init(rawValue:)) { p.minificationFilter = v }
    if let v = file.whole("mipFilter").flatMap(SCNFilterMode.init(rawValue:)) { p.mipFilter = v }
    if let v = file.whole("mappingChannel") { p.mappingChannel = v }
    if let m = file.matrix("contentsTransform") { p.contentsTransform = m }
  }

  private func find(_ name: String) -> URL? { nearby(name, folder) }

  // MARK: Actions

  private func action(_ file: SceneArchive.Object) -> SCNAction? {
    let time = Double(file.number("_duration") ?? 0)
    func n(_ key: String) -> CGFloat { file.number(key) ?? 0 }
    let made: SCNAction
    switch file.className {
    case "SCNActionMove":
      guard file.flag("_isRelative") ?? true else { made = .move(to: SCNVector3(n("_posTarget.x"), n("_posTarget.y"), n("_posTarget.z")), duration: time); break }
      made = .moveBy(x: n("_posTarget.x"), y: n("_posTarget.y"), z: n("_posTarget.z"), duration: time)
    case "SCNActionRotate":
      if file.flag("_isAxisAngle") == true, let v = file.floats("_axisRot", 4) { made = file.flag("_isRelative") ?? true ? .rotate(by: CGFloat(v[3]), around: SCNVector3(v[0], v[1], v[2]), duration: time) : .rotate(toAxisAngle: SCNVector4(v[0], v[1], v[2], v[3]), duration: time) }
      else { made = file.flag("_isRelative") ?? true ? .rotateBy(x: n("_rotX"), y: n("_rotY"), z: n("_rotZ"), duration: time) : .rotateTo(x: n("_rotX"), y: n("_rotY"), z: n("_rotZ"), duration: time, usesShortestUnitArc: file.flag("_isUnitArc") ?? false) }
    case "SCNActionWait": made = .wait(duration: time)
    case "SCNActionGroup": made = .group(file.objects("_actions").compactMap { action($0) })
    case "SCNActionSequence": made = .sequence(file.objects("_actions").compactMap { action($0) })
    case "SCNActionRepeat":
      guard let inner = file.object("_repeatedAction").flatMap({ action($0) }) else { return nil }
      made = file.flag("_forever") == true ? .repeatForever(inner) : .repeat(inner, count: file.whole("_timesToRepeat") ?? 1)
    default: return nil
    }
    if let mode = file.whole("_timingMode").flatMap(SCNActionTimingMode.init(rawValue:)) { made.timingMode = mode }
    return made
  }
}

public enum SCNReferenceLoadingPolicy: Int, Sendable { case immediate, onDemand }
/// A node whose children come from another file.
open class SCNReferenceNode: SCNNode {
  open var referenceURL: URL
  open var loadingPolicy = SCNReferenceLoadingPolicy.immediate
  open private(set) var isLoaded = false
  private var loaded: [SCNNode] = []
  public init?(url: URL) { referenceURL = url; super.init() }
  public required init?(coder: NSCoder) { nil }
  open func load() {
    guard !isLoaded, let scene = try? SCNScene(url: referenceURL) else { return }
    isLoaded = true; loaded = scene.rootNode.childNodes; for node in loaded { addChildNode(node) }
  }
  open override func copy(with zone: NSZone? = nil) -> Any {
    let c = super.copy(with: zone); (c as? SCNReferenceNode)?.loadingPolicy = loadingPolicy; return c
  }
  override func fresh() -> SCNNode { type(of: self) == SCNReferenceNode.self ? SCNReferenceNode(url: referenceURL) ?? SCNNode() : super.fresh() }
  open override func clone() -> Self {
    let c = super.clone(); c.isLoaded = isLoaded
    c.loaded = zip(childNodes, c.childNodes).filter { old, _ in loaded.contains { $0 === old } }.map(\.1); return c
  }
  open func unload() { for node in loaded { node.removeFromParentNode() }; loaded = []; isLoaded = false }
}

/// A file that the scene names: next to it, by a path from there, or anywhere in its folders if the path is one of the author's machine.
func nearby(_ name: String, _ folder: URL) -> URL? {
  let plain = name.hasPrefix("file://") ? URL(string: name)?.path ?? name : name.removingPercentEncoding ?? name, files = FileManager.default
  let direct = plain.hasPrefix("/") ? URL(fileURLWithPath: plain) : folder.appendingPathComponent(plain)
  if files.fileExists(atPath: direct.path) { return direct }
  let last = (plain as NSString).lastPathComponent; if last.isEmpty { return nil }
  var place = folder
  while place.path.count > 1 {
    if place.pathExtension == "scnassets" || place == folder, let all = files.enumerator(at: place, includingPropertiesForKeys: nil) { for case let url as URL in all where url.lastPathComponent == last { return url } }
    if place.pathExtension == "scnassets" || place.pathExtension == "app" { break }
    place.deleteLastPathComponent()
  }
  return Bundle.main.url(forResource: last, withExtension: nil)
}
