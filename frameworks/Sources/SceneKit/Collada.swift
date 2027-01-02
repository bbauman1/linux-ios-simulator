import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif
import UIKit
import simd

/// One element of an XML file.
private final class Tag {
  let name: String, attributes: [String: String]
  var text = "", children: [Tag] = []
  init(_ name: String, _ attributes: [String: String]) { (self.name, self.attributes) = (name, attributes) }
  subscript(_ child: String) -> Tag? { children.first { $0.name == child } }
  func all(_ child: String) -> [Tag] { children.filter { $0.name == child } }
  /// Down a path of names
  func at(_ path: String...) -> Tag? { var now: Tag? = self; for one in path { now = now?[one] }; return now }
  /// The first element with this name, however deep
  func deep(_ wanted: String) -> Tag? { for c in children { if c.name == wanted { return c }; if let d = c.deep(wanted) { return d } }; return nil }
  var words: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
  /// What `#name` in this attribute points to. Other files aren't read.
  func link(_ attribute: String) -> String? { attributes[attribute].flatMap { $0.hasPrefix("#") ? String($0.dropFirst()) : nil } }
  var floats: [Float] {
    var out: [Float] = []
    text.withCString { start in
      var at = UnsafeMutablePointer(mutating: start), end: UnsafeMutablePointer<CChar>?
      while true { let v = strtof(at, &end); guard let next = end, next != at else { break }; out.append(v); at = next }
    }
    return out
  }
  var wholes: [Int] {
    var out: [Int] = []
    text.withCString { start in
      var at = UnsafeMutablePointer(mutating: start), end: UnsafeMutablePointer<CChar>?
      while true { let v = strtol(at, &end, 10); guard let next = end, next != at else { break }; out.append(v); at = next }
    }
    return out
  }
}
private final class TagReader: NSObject, XMLParserDelegate {
  var root: Tag?, open: [Tag] = []
  func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
    let tag = Tag(String(name.split(separator: ":").last ?? ""), attributes)
    if let last = open.last { last.children.append(tag) } else if root == nil { root = tag }
    open.append(tag); if open.count > 2000 { parser.abortParsing() }
  }
  func parser(_ parser: XMLParser, foundCharacters words: String) { open.last?.text += words }
  func parser(_ parser: XMLParser, didEndElement: String, namespaceURI: String?, qualifiedName: String?) { open.removeLast() }
}

/// A COLLADA file (.dae), from the format's public description. Apple's Xcode turns these into its own format when it builds an app.
final class Collada {
  /// A list of numbers that belong together, such as the points of a mesh
  private struct Source {
    var numbers: [Float] = [], names: [String] = [], stride = 1, offset = 0, count = 0
    func row(_ i: Int) -> ArraySlice<Float> { let a = offset + i * stride; return i >= 0 && a >= 0 && a + stride <= numbers.count ? numbers[a..<a + stride] : [] }
    func vector(_ i: Int, rest: Float = 0) -> SIMD4<Float> { var v = SIMD4<Float>(0, 0, 0, rest); for (c, f) in row(i).prefix(4).enumerated() { v[c] = f }; return v }
  }
  /// A mesh with one entry for each corner that differs. `origins` says which of the file's points each one was.
  private struct Shape { var geometry: SCNGeometry, origins: [Int], symbols: [String], corners: [[Int]] }
  /// One step of a node's transform, kept apart because animations change single steps
  private struct Step {
    var kind: String, sid: String?, values: [Float]
    var matrix: simd_float4x4 {
      func v(_ i: Int) -> Float { i < values.count ? values[i] : 0 }
      var m = simd_float4x4(1)
      switch kind {
      case "translate": m.columns.3 = SIMD4(v(0), v(1), v(2), 1)
      case "scale": m.columns.0.x = v(0); m.columns.1.y = v(1); m.columns.2.z = v(2)
      case "rotate":
        let axis = SIMD3(v(0), v(1), v(2)); if simd_length_squared(axis) > 0 { m = simd_float4x4(simd_quatf(angle: v(3) * .pi / 180, axis: simd_normalize(axis))) }
      case "matrix": if values.count >= 16 { m = Collada.matrix(values) }
      case "lookat":
        let eye = SIMD3(v(0), v(1), v(2)), back = eye - SIMD3(v(3), v(4), v(5)), side = simd_cross(SIMD3(v(6), v(7), v(8)), back)
        if simd_length_squared(back) > 0, simd_length_squared(side) > 0 {
          let z = simd_normalize(back), x = simd_normalize(side); m = simd_float4x4(columns: (SIMD4(x, 0), SIMD4(simd_cross(z, x), 0), SIMD4(z, 0), SIMD4(eye, 1)))
        }
      default: break
      }
      return m
    }
  }
  private static func matrix(_ f: [Float]) -> simd_float4x4 {
    func c(_ i: Int) -> SIMD4<Float> { SIMD4(f[i], f[i + 4], f[i + 8], f[i + 12]) }; return simd_float4x4(columns: (c(0), c(1), c(2), c(3)))
  }

  private let folder: URL, root: Tag
  private var ids: [String: Tag] = [:], sources: [String: Source] = [:], shapes: [String: Shape] = [:], materials: [String: SCNMaterial] = [:]
  private var steps: [ObjectIdentifier: [Step]] = [:], byID: [String: SCNNode] = [:], bySID: [(sid: String, node: SCNNode)] = []
  /// Skins wait until every bone is there.
  private var waiting: [(node: SCNNode, tag: Tag, shape: Shape, roots: [String])] = [], morphs: [String: [SCNNode]] = [:]
  private(set) var entries: [String: NSObject] = [:]

  static func fits(_ data: Data) -> Bool { String(decoding: data.prefix(4096), as: UTF8.self).contains("COLLADA") }
  /// What the file is called. Animations without a name have it with a number.
  private let title: String
  init(_ data: Data, folder: URL, name: String) throws {
    title = name
    let reader = TagReader(), parser = XMLParser(data: data); parser.delegate = reader
    guard parser.parse(), reader.open.isEmpty, let root = reader.root, root.name == "COLLADA" else {
      throw NSError(domain: "SCNKitErrorDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: "The COLLADA file is damaged at line \(parser.lineNumber)."])
    }
    (self.folder, self.root) = (folder, root)
    var left = [root]; while let tag = left.popLast() { if let id = tag.attributes["id"], ids[id] == nil { ids[id] = tag }; left += tag.children }
  }

  // MARK: The scene

  func fill(_ scene: SCNScene, options: [SCNScene.LoadingOption: Any]?) {
    let wanted = root.at("scene", "instance_visual_scene")?.link("url").flatMap { ids[$0] } ?? root.at("library_visual_scenes", "visual_scene")
    for one in wanted?.all("node") ?? [] { scene.rootNode.addChildNode(node(one, 0)) }
    for one in waiting { skin(one.node, one.tag, one.shape, one.roots, scene.rootNode) }
    func on(_ key: SCNScene.LoadingOption) -> Bool { (options?[key] as? NSNumber)?.boolValue ?? (options?[key] as? Bool) ?? false }
    let policy = options?[.animationImportPolicy] as? SCNSceneSource.AnimationImportPolicy
      ?? (options?[.animationImportPolicy] as? String).map(SCNSceneSource.AnimationImportPolicy.init(rawValue:)) ?? .playRepeatedly
    animate(scene, policy)

    var whole = simd_float4x4(1), axis = root.at("asset", "up_axis")?.words ?? "Y_UP"
    if on(.convertToYUp) {
      if axis == "Z_UP" { whole = simd_float4x4(simd_quatf(angle: -.pi / 2, axis: SIMD3(1, 0, 0))) }
      if axis == "X_UP" { whole = simd_float4x4(simd_quatf(angle: .pi / 2, axis: SIMD3(0, 0, 1))) }
      axis = "Y_UP"
    }
    if let unit = (options?[.convertUnitsToMeters] as? NSNumber)?.floatValue, unit > 0 {
      let size = (Float(root.at("asset", "unit")?.attributes["meter"] ?? "") ?? 1) / unit
      whole = simd_float4x4(diagonal: SIMD4(size, size, size, 1)) * whole
    }
    if whole != simd_float4x4(1) {
      // In a node of its own, because animations set the transforms of the others.
      let top = SCNNode(); top.simdTransform = whole
      for child in scene.rootNode.childNodes { child.removeFromParentNode(); top.addChildNode(child) }
      scene.rootNode.addChildNode(top)
    }
    scene.setAttribute(NSValue(scnVector3: axis == "Z_UP" ? SCNVector3(0, 0, 1) : axis == "X_UP" ? SCNVector3(1, 0, 0) : SCNVector3(0, 1, 0)), forKey: SCNScene.Attribute.upAxis.rawValue)
  }

  private func node(_ tag: Tag, _ depth: Int) -> SCNNode {
    let node = SCNNode(); node.name = tag.attributes["name"] ?? tag.attributes["id"]
    if let id = tag.attributes["id"], byID[id] == nil { byID[id] = node; entries[id] = node }
    if let sid = tag.attributes["sid"] { bySID.append((sid, node)) }
    let kinds: Set = ["translate", "scale", "rotate", "matrix", "lookat"], own = tag.children.filter { kinds.contains($0.name) }.map { Step(kind: $0.name, sid: $0.attributes["sid"], values: $0.floats) }
    steps[ObjectIdentifier(node)] = own; place(node, own)
    var shown = false
    /// A node holds one shape, so another one gets a node of its own.
    func holder() -> SCNNode { if !shown { shown = true; return node }; let more = SCNNode(); node.addChildNode(more); return more }
    for part in tag.children {
      switch part.name {
      case "node": if depth < 500 { node.addChildNode(self.node(part, depth + 1)) }
      case "instance_node": if depth < 50, let target = part.link("url").flatMap({ ids[$0] }), target.name == "node" { node.addChildNode(self.node(target, depth + 1)) }
      case "instance_geometry": if let id = part.link("url"), let shape = shape(id) { holder().geometry = dressed(shape, part) }
      case "instance_controller": if let id = part.link("url") { control(holder(), id, part) }
      case "instance_light": if let id = part.link("url"), let l = ids[id].flatMap(light) { node.light = l; entries[id] = l }
      case "instance_camera": if let id = part.link("url"), let c = ids[id].flatMap(camera) { node.camera = c; entries[id] = c }
      default: break
      }
    }
    return node
  }
  private func place(_ node: SCNNode, _ steps: [Step]) { if !steps.isEmpty { node.simdTransform = steps.reduce(simd_float4x4(1)) { $0 * $1.matrix } } }

  // MARK: Meshes

  private func source(_ id: String) -> Source? {
    if let done = sources[id] { return done }
    guard let tag = ids[id] else { return nil }
    var s = Source(), accessor = tag.at("technique_common", "accessor")
    if let list = tag["float_array"] { s.numbers = list.floats }
    else if let list = tag["Name_array"] ?? tag["IDREF_array"] { s.names = list.words.split(whereSeparator: \.isWhitespace).map(String.init) }
    else if let other = accessor?.link("source"), let list = ids[other], list !== tag { s.numbers = list.floats }
    if tag.name == "float_array" { s.numbers = tag.floats; accessor = nil }
    func whole(_ key: String, _ rest: Int) -> Int { accessor?.attributes[key].flatMap { Int($0) } ?? rest }
    s.stride = max(1, min(whole("stride", 1), 1 << 16)); s.offset = max(0, whole("offset", 0)); s.count = max(0, whole("count", max(s.numbers.count, s.names.count) / s.stride))
    sources[id] = s; return s
  }

  private func shape(_ id: String) -> Shape? {
    if let done = shapes[id] { return done }
    guard let tag = ids[id], let mesh = tag["mesh"] else { return nil }
    var points: Source?, extra: [(String, Source)] = []
    for input in mesh["vertices"]?.all("input") ?? [] {
      guard let s = input.link("source").flatMap(source), let semantic = input.attributes["semantic"] else { continue }
      if semantic == "POSITION" { points = s } else { extra.append((semantic, s)) }
    }
    guard let points else { return nil }
    var out: [SCNVector3] = [], normals: [SCNVector3] = [], places: [[CGPoint]] = [], colors: [Float] = [], origins: [Int] = [], corners: [[Int]] = [], seen: [[Int]: Int32] = [:]
    var elements: [SCNGeometryElement] = [], symbols: [String] = [], normalsWhole = true, channels = 0, colored = false
    for part in mesh.children where ["triangles", "polylist", "polygons", "tristrips", "trifans", "lines", "linestrips"].contains(part.name) {
      var inputs: [(semantic: String, offset: Int, source: Source)] = [], place = 0, width = 1
      for input in part.all("input").sorted(by: { (Int($0.attributes["set"] ?? "") ?? 0) < (Int($1.attributes["set"] ?? "") ?? 0) }) {
        let offset = Int(input.attributes["offset"] ?? "") ?? 0; guard (0..<256).contains(offset) else { continue }; width = max(width, offset + 1)
        if input.attributes["semantic"] == "VERTEX" { place = offset } else if let semantic = input.attributes["semantic"], let s = input.link("source").flatMap(source) { inputs.append((semantic, offset, s)) }
      }
      for (semantic, s) in extra { inputs.append((semantic, -1, s)) }
      let normal = inputs.first { $0.semantic == "NORMAL" }, texts = inputs.filter { $0.semantic == "TEXCOORD" }, color = inputs.first { $0.semantic == "COLOR" }
      channels = max(channels, min(texts.count, 8)); if normal == nil { normalsWhole = false }; if color != nil { colored = true }
      func corner(_ p: ArraySlice<Int>) -> Int32? {
        let at = p[p.startIndex + place]; guard at >= 0, at < points.count else { return nil }
        func index(_ i: (semantic: String, offset: Int, source: Source)) -> Int { i.offset < 0 ? at : p[p.startIndex + i.offset] }
        let key = [at, normal.map(index) ?? -1, color.map(index) ?? -1] + texts.prefix(8).map(index)
        // Parts of a mesh can take their numbers from different lists.
        let whole = key + [elements.count]
        if let i = seen[whole] { return i }
        out.append(SCNVector3(points.vector(at).xyz)); origins.append(at); corners.append(key)
        normals.append(normal.map { SCNVector3($0.source.vector(index($0)).xyz) } ?? SCNVector3())
        places.append(texts.prefix(8).map { let v = $0.source.vector(index($0)); return CGPoint(x: Double(v.x), y: Double(1 - v.y)) })
        let c = color.map { $0.source.vector(index($0), rest: 1) } ?? SIMD4(repeating: 1); colors += [c.x, c.y, c.z, c.w]
        let i = Int32(out.count - 1); seen[whole] = i; return i
      }
      func run(_ list: ArraySlice<Int>) -> [Int32?] { stride(from: list.startIndex, to: list.endIndex - width + 1, by: width).map { corner(list[$0..<$0 + width]) } }
      var faces: [Int32] = [], kind = SCNGeometryPrimitiveType.triangles
      func triangle(_ a: Int32?, _ b: Int32?, _ c: Int32?) { if let a, let b, let c { faces += [a, b, c] } }
      func fan(_ c: [Int32?]) { if c.count > 2 { for i in 1..<c.count - 1 { triangle(c[0], c[i], c[i + 1]) } } }
      switch part.name {
      case "triangles": for p in part.all("p") { let c = run(p.wholes[...]); for i in stride(from: 0, to: c.count - 2, by: 3) { triangle(c[i], c[i + 1], c[i + 2]) } }
      case "polylist":
        let list = part["p"]?.wholes ?? []; var at = 0
        for count in part["vcount"]?.wholes ?? [] { guard count >= 0, count <= list.count, at + count * width <= list.count else { break }; fan(run(list[at..<at + count * width])); at += count * width }
      case "polygons": for p in part.all("p") + part.all("ph").compactMap({ $0["p"] }) { fan(run(p.wholes[...])) }
      case "trifans": for p in part.all("p") { fan(run(p.wholes[...])) }
      case "tristrips": for p in part.all("p") { let c = run(p.wholes[...]); for i in 0..<max(0, c.count - 2) { i % 2 == 0 ? triangle(c[i], c[i + 1], c[i + 2]) : triangle(c[i + 1], c[i], c[i + 2]) } }
      default:
        kind = .line
        for p in part.all("p") { let c = run(p.wholes[...]); for i in stride(from: 0, to: c.count - 1, by: part.name == "lines" ? 2 : 1) { if let a = c[i], let b = c[i + 1] { faces += [a, b] } } }
      }
      if !faces.isEmpty { elements.append(SCNGeometryElement(indices: faces, primitiveType: kind)); symbols.append(part.attributes["material"] ?? "") }
    }
    guard !elements.isEmpty else { return nil }
    var lists = [SCNGeometrySource(vertices: out)]
    if normalsWhole { lists.append(SCNGeometrySource(normals: normals)) }
    for c in 0..<channels { lists.append(SCNGeometrySource(textureCoordinates: places.map { c < $0.count ? $0[c] : .zero })) }
    if colored { lists.append(SCNGeometrySource(data: colors.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: out.count, usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16)) }
    let geometry = SCNGeometry(sources: lists, elements: elements); geometry.name = tag.attributes["name"] ?? id
    let made = Shape(geometry: geometry, origins: origins, symbols: symbols, corners: corners); shapes[id] = made; entries[id] = geometry; return made
  }
  /// The mesh with the materials that this use of it names
  private func dressed(_ shape: Shape, _ use: Tag) -> SCNGeometry {
    var bound: [String: String] = [:]
    for one in use.at("bind_material", "technique_common")?.all("instance_material") ?? [] { if let s = one.attributes["symbol"], let t = one.link("target") { bound[s] = t } }
    let geometry = shape.geometry.copy() as! SCNGeometry
    geometry.materials = shape.symbols.map { material(bound[$0] ?? $0) ?? SCNMaterial() }; return geometry
  }

  // MARK: Bones and shape changes

  private func control(_ node: SCNNode, _ id: String, _ use: Tag) {
    guard let tag = ids[id] else { return }
    var under = tag, deep = 0
    // A skin can lie over shape changes.
    while let inner = under["skin"]?.link("source") ?? under["morph"]?.link("source"), let next = ids[inner], next.name == "controller", deep < 8 { under = next; deep += 1 }
    guard let base = (under["skin"] ?? under["morph"])?.link("source"), let shape = shape(base) else { return }
    node.geometry = dressed(shape, use)
    for one in [tag, under] { if let m = one["morph"], node.morpher == nil { morph(node, m, shape) } }
    if let s = tag["skin"] ?? under["skin"] { waiting.append((node, s, shape, use.all("skeleton").map { $0.words.hasPrefix("#") ? String($0.words.dropFirst()) : $0.words })) }
  }
  private func morph(_ node: SCNNode, _ tag: Tag, _ base: Shape) {
    var names: [String] = [], weights: [Float] = [], list = ""
    for input in tag["targets"]?.all("input") ?? [] {
      guard let id = input.link("source"), let s = source(id) else { continue }
      if input.attributes["semantic"] == "MORPH_TARGET" { names = s.names } else if input.attributes["semantic"] == "MORPH_WEIGHT" { weights = s.numbers; list = id }
    }
    let morpher = SCNMorpher(); morpher.calculationMode = tag.attributes["method"] == "RELATIVE" ? .additive : .normalized
    morpher.targets = names.compactMap { name in
      guard let target = shape(name), let vertices = target.geometry.sources(for: .vertex).first?.vectors() else { return nil }
      if target.corners == base.corners { return target.geometry }
      // The target was cut into corners in another way: take its points by their number in the file.
      var byOrigin: [Int: SIMD3<Float>] = [:]; for (i, o) in target.origins.enumerated() { byOrigin[o] = vertices[i].xyz }
      let own = base.geometry.sources(for: .vertex)[0].vectors(), points = base.origins.enumerated().map { SCNVector3(byOrigin[$1] ?? own[$0].xyz) }
      let g = SCNGeometry(sources: [SCNGeometrySource(vertices: points)], elements: base.geometry.elements); g.name = target.geometry.name; return g
    }
    guard !morpher.targets.isEmpty, morpher.targets.count == names.count else { return }
    morpher.weights = names.indices.map { NSNumber(value: $0 < weights.count ? weights[$0] : 0) }
    node.morpher = morpher; morphs[list, default: []].append(node)
    if let array = ids[list]?["float_array"]?.attributes["id"] { morphs[array, default: []].append(node) }
  }
  private func skin(_ node: SCNNode, _ tag: Tag, _ shape: Shape, _ roots: [String], _ top: SCNNode) {
    var joints: Source?, back: Source?, amounts: Source?, jointAt = 0, amountAt = 1, width = 1
    for input in tag["joints"]?.all("input") ?? [] {
      let s = input.link("source").flatMap(source); if input.attributes["semantic"] == "JOINT" { joints = s } else if input.attributes["semantic"] == "INV_BIND_MATRIX" { back = s }
    }
    guard let table = tag["vertex_weights"], let joints, !joints.names.isEmpty else { return }
    for input in table.all("input") {
      let o = Int(input.attributes["offset"] ?? "") ?? 0; guard (0..<256).contains(o) else { return }; width = max(width, o + 1)
      if input.attributes["semantic"] == "JOINT" { jointAt = o } else if input.attributes["semantic"] == "WEIGHT" { amountAt = o; amounts = input.link("source").flatMap(source) }
    }
    guard let amounts, amountAt < width else { return }
    let starts = roots.compactMap { byID[$0] }
    func bone(_ name: String) -> SCNNode? {
      let same = bySID.filter { $0.sid == name }.map(\.node)
      return same.first { n in starts.contains { s in var up: SCNNode? = n; while let now = up { if now === s { return true }; up = now.parent }; return false } }
        ?? byID[name] ?? same.first ?? top.childNode(withName: name, recursively: true)
    }
    // A bone that isn't in the scene stays where it is, so that the numbers of the others still fit.
    let bones = joints.names.map { bone($0) ?? SCNNode() }
    let matrices = joints.names.indices.map { i -> NSValue in let f = back.map { Array($0.row(i)) } ?? []; return NSValue(scnMatrix4: f.count >= 16 ? SCNMatrix4(Collada.matrix(f)) : SCNMatrix4Identity) }

    // Four bones for each point: the ones that pull the most
    var each: [(SIMD4<Float>, SIMD4<UInt16>)] = [], at = 0; let list = table["v"]?.wholes ?? []
    for count in table["vcount"]?.wholes ?? [] {
      guard count >= 0, count <= list.count, at + count * width <= list.count else { break }
      var pulls = (0..<count).map { k -> (Float, Int) in (amounts.vector(list[at + k * width + amountAt]).x, list[at + k * width + jointAt]) }.filter { $0.0 > 0 && $0.1 >= 0 && $0.1 < bones.count }
      at += count * width; pulls.sort { $0.0 > $1.0 }
      let best = pulls.prefix(4), sum = best.reduce(0) { $0 + $1.0 }; var w = SIMD4<Float>.zero, b = SIMD4<UInt16>.zero
      for (c, p) in best.enumerated() where sum > 0 { w[c] = p.0 / sum; b[c] = UInt16(truncatingIfNeeded: p.1) }
      each.append((w, b))
    }
    let mine = shape.origins.map { $0 < each.count ? each[$0] : (.zero, .zero) }
    let weights = mine.flatMap { [$0.0.x, $0.0.y, $0.0.z, $0.0.w] }, places = mine.flatMap { [$0.1.x, $0.1.y, $0.1.z, $0.1.w] }
    let skinner = SCNSkinner(baseGeometry: node.geometry, bones: bones, boneInverseBindTransforms: matrices,
      boneWeights: SCNGeometrySource(data: weights.withUnsafeBytes { Data($0) }, semantic: .boneWeights, vectorCount: mine.count, usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0, dataStride: 16),
      boneIndices: SCNGeometrySource(data: places.withUnsafeBytes { Data($0) }, semantic: .boneIndices, vectorCount: mine.count, usesFloatComponents: false, componentsPerVector: 4, bytesPerComponent: 2, dataOffset: 0, dataStride: 8))
    if let f = tag["bind_shape_matrix"]?.floats, f.count >= 16 { skinner.baseGeometryBindTransform = SCNMatrix4(Collada.matrix(f)) }
    skinner.skeleton = starts.first ?? bones.first; node.skinner = skinner
  }

  // MARK: Materials, lights and cameras

  private func color(_ f: [Float]) -> UIColor { func c(_ i: Int, _ rest: Float) -> CGFloat { CGFloat(max(0, min(1, i < f.count ? f[i] : rest))) }; return UIColor(red: c(0, 0), green: c(1, 0), blue: c(2, 0), alpha: c(3, 1)) }
  private func material(_ id: String) -> SCNMaterial? {
    if let done = materials[id] { return done }
    guard let tag = ids[id], tag.name == "material" else { return nil }
    let m = SCNMaterial(); m.name = tag.attributes["name"] ?? id; materials[id] = m; entries[id] = m
    guard let effect = tag["instance_effect"]?.link("url").flatMap({ ids[$0] }), let profile = effect["profile_COMMON"], let technique = profile["technique"] else { return m }
    var parameters: [String: Tag] = [:]; for p in effect.all("newparam") + profile.all("newparam") + technique.all("newparam") { if let sid = p.attributes["sid"] { parameters[sid] = p } }
    /// The picture of a texture, through its sampler and surface
    func picture(_ texture: Tag, _ into: SCNMaterialProperty) {
      let name = texture.attributes["texture"] ?? "", sampler = parameters[name]?["sampler2D"]
      let image = sampler?["instance_image"]?.link("url") ?? sampler?["source"].flatMap { parameters[$0.words]?.at("surface", "init_from")?.words } ?? name
      guard let from = ids[image]?["init_from"], let url = nearby(from["ref"]?.words ?? from.words, folder) else { return }
      func wrap(_ key: String) -> SCNWrapMode { switch sampler?[key]?.words { case "CLAMP": .clamp; case "MIRROR": .mirror; case "BORDER", "NONE": .clampToBorder; default: .repeat } }
      into.contents = url; into.wrapS = wrap("wrap_s"); into.wrapT = wrap("wrap_t")
      if sampler?["magfilter"]?.words.hasPrefix("NEAREST") == true { into.magnificationFilter = .nearest }
    }
    func number(_ tag: Tag?) -> Float? { tag.flatMap { $0["float"]?.floats.first ?? $0["param"]?.attributes["ref"].flatMap { parameters[$0]?["float"]?.floats.first } } }
    func shade(_ tag: Tag?, _ into: SCNMaterialProperty) {
      guard let tag else { return }
      if let t = tag["texture"] { picture(t, into) } else if let f = tag["color"]?.floats ?? tag["param"]?.attributes["ref"].flatMap({ (parameters[$0]?["float4"] ?? parameters[$0]?["float3"])?.floats }) { into.contents = color(Array(f.prefix(3))) }
    }
    guard let look = technique.children.first(where: { ["phong", "blinn", "lambert", "constant"].contains($0.name) }) else { return m }
    m.lightingModel = ["phong": .phong, "blinn": .blinn, "lambert": .lambert, "constant": .constant][look.name] ?? .blinn
    shade(look["diffuse"], m.diffuse); shade(look["specular"], m.specular); shade(look["emission"], m.emission)
    if look.name == "constant", look["diffuse"] == nil { shade(look["emission"], m.diffuse); m.emission.contents = UIColor.black }
    if let a = look["ambient"], a["texture"] != nil { m.locksAmbientWithDiffuse = false; shade(a, m.ambient) }
    if let r = look["reflective"], r["texture"] != nil { shade(r, m.reflective); m.reflective.intensity = CGFloat(number(look["reflectivity"]) ?? 1) }
    if let s = number(look["shininess"]) { m.shininess = CGFloat(s > 1 ? min(s / 128, 1) : max(s, 0)) }
    if let bump = technique["extra"]?.deep("bump")?["texture"] ?? look["extra"]?.deep("bump")?["texture"] { picture(bump, m.normal) }
    let clear = look["transparent"], amount = number(look["transparency"])
    if let texture = clear?["texture"] { picture(texture, m.transparent); if clear?.attributes["opaque"] == "RGB_ZERO" { m.transparencyMode = .rgbZero } }
    if clear?["texture"] == nil, clear != nil || amount != nil {
      let f = (clear?["color"]?.floats ?? []) + [1, 1, 1, 1].dropFirst(clear?["color"]?.floats.count ?? 0), light = 0.212671 * f[0] + 0.71516 * f[1] + 0.072169 * f[2], a = amount ?? 1
      let seen: Float; switch clear?.attributes["opaque"] ?? "A_ONE" { case "RGB_ZERO": seen = 1 - light * a; case "A_ZERO": seen = 1 - f[3] * a; case "RGB_ONE": seen = light * a; default: seen = f[3] * a }
      // Some programs write it the other way round. A material that nobody could see isn't meant.
      m.transparency = seen <= 0 || !seen.isFinite ? 1 : CGFloat(min(seen, 1))
    }
    if profile["extra"]?.deep("double_sided")?.words == "1" || effect["extra"]?.deep("double_sided")?.words == "1" || technique["extra"]?.deep("double_sided")?.words == "1" { m.isDoubleSided = true }
    return m
  }
  private func light(_ tag: Tag) -> SCNLight? {
    guard let one = tag["technique_common"]?.children.first else { return nil }
    let l = SCNLight(); l.name = tag.attributes["name"] ?? tag.attributes["id"]
    l.type = ["point": .omni, "directional": .directional, "spot": .spot, "ambient": .ambient][one.name] ?? .omni
    // Blender writes the watts of its lamps into the color.
    if var f = one["color"]?.floats, f.count >= 3 { let most = max(f[0], f[1], f[2]); if most > 1 { f = f.prefix(3).map { $0 / most } }; l.color = color(Array(f.prefix(3))) }
    if let a = one["falloff_angle"]?.floats.first { l.spotOuterAngle = CGFloat(a) }
    return l
  }
  private func camera(_ tag: Tag) -> SCNCamera? {
    guard let one = tag.at("optics", "technique_common")?.children.first else { return nil }
    func f(_ key: String) -> Float? { one[key]?.floats.first }
    let c = SCNCamera(); c.name = tag.attributes["name"] ?? tag.attributes["id"]; let aspect = f("aspect_ratio") ?? 0
    if one.name == "orthographic" {
      c.usesOrthographicProjection = true
      if let y = f("ymag") ?? f("xmag").flatMap({ aspect > 0 ? $0 / aspect : nil }) { c.orthographicScale = Double(y) } else if let x = f("xmag") { c.projectionDirection = .horizontal; c.orthographicScale = Double(x) }
    } else if let y = f("yfov") { c.fieldOfView = CGFloat(y) }
    else if let x = f("xfov") {
      if aspect > 0 { c.fieldOfView = CGFloat(2 * atan(tan(x * .pi / 360) / aspect) * 180 / .pi) } else { c.projectionDirection = .horizontal; c.fieldOfView = CGFloat(x) }
    }
    if let v = f("znear") { c.zNear = Double(v) }; if let v = f("zfar") { c.zFar = Double(v) }
    return c
  }

  // MARK: Animations

  /// The values of one channel over time
  private struct Track {
    var times: [Float], values: Source, ways: [String], into: Source?, out: Source?
    var curved: Bool { ways.contains("BEZIER") && into != nil && out != nil && values.stride == 1 }
    func value(_ t: Float) -> [Float] {
      let last = times.count - 1; guard last > 0, t > times[0] else { return Array(values.row(0)) }; if t >= times[last] { return Array(values.row(last)) }
      let i = (times.lastIndex { $0 <= t } ?? 0), a = Array(values.row(i)), b = Array(values.row(i + 1)), long = times[i + 1] - times[i], way = i < ways.count ? ways[i] : "LINEAR"
      guard a.count == b.count, long > 0, way != "STEP" else { return a }
      var part = (t - times[i]) / long
      if way == "BEZIER", curved, let out, let into, out.stride == 2, into.stride == 2 {
        let p = out.vector(i), q = into.vector(i + 1), x1 = max(0, min(1, (p.x - times[i]) / long)), x2 = max(0, min(1, (q.x - times[i]) / long))
        func curve(_ s: Float, _ p0: Float, _ p1: Float, _ p2: Float, _ p3: Float) -> Float { let r = 1 - s; return r * r * r * p0 + 3 * r * r * s * p1 + 3 * r * s * s * p2 + s * s * s * p3 }
        var low: Float = 0, high: Float = 1; for _ in 0..<20 { part = (low + high) / 2; if curve(part, 0, x1, x2, 1) < (t - times[i]) / long { low = part } else { high = part } }
        return [curve(part, a[0], p.y, q.y, b[0])]
      }
      return zip(a, b).map { $0 + ($1 - $0) * part }
    }
  }
  private func track(_ sampler: Tag) -> Track? {
    var lists: [String: Source] = [:]; for i in sampler.all("input") { if let k = i.attributes["semantic"], let s = i.link("source").flatMap(source) { lists[k] = s } }
    guard let times = lists["INPUT"]?.numbers, let values = lists["OUTPUT"], !times.isEmpty, values.numbers.count >= times.count * values.stride, zip(times, times.dropFirst()).allSatisfy({ $0 <= $1 }) else { return nil }
    return Track(times: times, values: values, ways: lists["INTERPOLATION"]?.names ?? [], into: lists["IN_TANGENT"], out: lists["OUT_TANGENT"])
  }
  private func animate(_ scene: SCNScene, _ policy: SCNSceneSource.AnimationImportPolicy) {
    var moves: [(node: SCNNode, id: String, name: String?, changes: [(step: Int, member: Int?, track: Track)], outer: [String])] = [], weights: [(SCNNode, Int, Track, String?, [String])] = [], end: Float = 0
    func visit(_ tag: Tag, _ outer: String?, _ above: [String]) {
      let name = tag.attributes["id"] ?? tag.attributes["name"] ?? outer, all = above + [tag.attributes["id"], tag.attributes["name"]].compactMap { $0 }
      for c in tag.children {
        if c.name == "animation" { visit(c, name, all) }
        guard c.name == "channel", let target = c.attributes["target"], let track = c.link("source").flatMap({ ids[$0] }).flatMap(track) else { continue }
        // node/step, node/step.X, node/step(1)(2) or weights(3)
        let halves = target.split(separator: "/", maxSplits: 1).map(String.init); guard let first = halves.first else { continue }
        func numbers(_ s: Substring) -> [Int] { s.split(whereSeparator: { "()".contains($0) }).compactMap { Int($0) } }
        if halves.count == 1 || morphs[first] != nil {
          let open = first.firstIndex(of: "(") ?? first.endIndex, list = String(first[..<open])
          for node in morphs[list] ?? [] { if let i = numbers(first[open...]).first ?? (halves.count > 1 ? halves[1].firstIndex(of: "(").flatMap { numbers(halves[1][$0...]).first } : nil), i >= 0, i < node.morpher?.targets.count ?? 0 { weights.append((node, i, track, name, all)); end = max(end, track.times.last!) } }
          continue
        }
        guard let node = byID[first], let own = steps[ObjectIdentifier(node)] else { continue }
        let rest = halves[1], cut = rest.firstIndex { $0 == "." || $0 == "(" } ?? rest.endIndex, tail = rest[cut...]
        guard let step = own.firstIndex(where: { $0.sid == String(rest[..<cut]) }) else { continue }
        var member: Int?
        if tail.hasPrefix(".") { member = ["X": 0, "Y": 1, "Z": 2, "ANGLE": 3, "W": 3][String(tail.dropFirst())]; if member == nil { continue } }
        else if tail.hasPrefix("(") { let n = numbers(tail); guard let a = n.first else { continue }; member = n.count > 1 ? n[1] * 4 + a : a }
        if let m = member, m < 0 || m >= own[step].values.count { continue }
        end = max(end, track.times.last!)
        if let i = moves.firstIndex(where: { $0.node === node }) { moves[i].changes.append((step, member, track)); moves[i].outer += all } else { moves.append((node, first, name, [(step, member, track)], all)) }
      }
    }
    var count = 0; for library in root.all("library_animations") { for one in library.all("animation") { count += 1; visit(one, nil, one.attributes["id"] == nil && one.attributes["name"] == nil ? ["\(title)-\(count)"] : []) } }
    guard end > 0 else { return }
    func times(_ tracks: [Track]) -> [Float] {
      var all = Set(tracks.flatMap(\.times)); all.insert(0); all.insert(end)
      // Curves, and turns written as angles, need places between the keys.
      if tracks.contains(where: { $0.curved || $0.values.stride < 16 }), end < 600 { for i in 0...Int(end * 30) { all.insert(Float(i) / 30) } }
      return all.filter { $0 >= 0 && $0 <= end }.sorted()
    }
    func keys(_ path: String, _ at: [Float], _ values: [Any]) -> CAKeyframeAnimation {
      let k = CAKeyframeAnimation(keyPath: path); k.keyTimes = at.map { NSNumber(value: $0 / end) }; k.values = values; k.duration = Double(end); return k
    }
    var pieces: [(node: SCNNode, animation: CAAnimation, key: String, whole: String?)] = []
    func start(_ node: SCNNode, _ a: CAAnimation, _ name: String, _ whole: String?) { a.duration = Double(end); pieces.append((node, a, name, whole)) }
    // An animation of the file as one that an app takes out and adds to a character. Its paths name the nodes.
    var wholes: [String: (parts: [CAAnimation], end: Float)] = [:]
    func also(_ node: SCNNode, _ all: [CAKeyframeAnimation], _ outer: [String], _ last: Float) {
      guard let name = node.name else { return }
      let parts = all.map { a in let b = a.copy() as! CAKeyframeAnimation; b.keyPath = "/\(name).\(a.keyPath ?? "")"; return b }
      for o in Set(outer) { wholes[o, default: ([], 0)].parts += parts; wholes[o]!.end = max(wholes[o]!.end, last) }
    }
    for (node, id, name, changes, outer) in moves {
      let own = steps[ObjectIdentifier(node)]!, at = times(changes.map(\.track)); var places: [Any] = [], turns: [Any] = [], sizes: [Any] = [], before: simd_quatf?
      for t in at {
        var now = own
        for (step, member, track) in changes { let v = track.value(t); if let member { if let f = v.first { now[step].values[member] = f } } else { for (i, f) in v.enumerated() where i < now[step].values.count { now[step].values[i] = f } } }
        let parts = now.reduce(simd_float4x4(1)) { $0 * $1.matrix }.parts; var q = parts.turn
        // Two rotations are the same turn. The one near the last keeps the way short.
        if let b = before, simd_dot(b.vector, q.vector) < 0 { q = simd_quatf(vector: -q.vector) }; before = q
        places.append(SCNVector3(parts.position)); turns.append(SCNVector4(q.vector)); sizes.append(SCNVector3(parts.scale))
      }
      let group = CAAnimationGroup(), all = [keys("position", at, places), keys("orientation", at, turns), keys("scale", at, sizes)]; group.animations = all; also(node, all, outer, changes.map { $0.track.times.last! }.max()!)
      start(node, group, name ?? id, outer.first)
    }
    for (node, i, track, name, outer) in weights {
      let at = times([track]), all = keys("morpher.weights[\(i)]", at, at.map { NSNumber(value: track.value($0).first ?? 0) }); also(node, [all], outer, track.times.last!)
      start(node, all, "\(name ?? "weights")-\(i)", outer.first)
    }
    func whole(_ name: String) -> CAAnimation { let (parts, last) = wholes[name]!, g = CAAnimationGroup(); g.animations = parts; g.duration = Double(last); g.repeatCount = policy == .play ? 1 : .infinity; return g }
    func play(_ node: SCNNode, _ a: CAAnimation, _ key: String) { a.repeatCount = policy == .play ? 1 : .infinity; a.isRemovedOnCompletion = policy == .play; if policy != .doNotPlay { node.addAnimation(a, forKey: key) } }
    // One that moves several nodes runs in the node above all of them, where apps look for it. Its paths need names that only one node has.
    var names: [String: Int] = [:]; scene.rootNode.enumerateHierarchy { n, _ in if let name = n.name { names[name, default: 0] += 1 } }
    for (name, all) in Dictionary(grouping: pieces, by: { $0.whole ?? "" }) {
      guard all.count > 1, wholes[name] != nil, all.allSatisfy({ $0.node.name.map { names[$0] == 1 } ?? false }) else { for p in all { play(p.node, p.animation, p.key) }; continue }
      func up(_ n: SCNNode) -> [SCNNode] { Array(sequence(first: n) { $0.parent }) }
      var above = up(all[0].node); for p in all.dropFirst() { let own = Set(up(p.node).map(ObjectIdentifier.init)); above = Array(above.drop { !own.contains(ObjectIdentifier($0)) }) }
      play(above.first ?? scene.rootNode, whole(name), name)
    }
    for name in wholes.keys { let g = whole(name); if entries[name] == nil || entries[name] is CAAnimation { entries[name] = g } else { entries[name + "-animation"] = g } }
    for (key, value) in [(SCNScene.Attribute.startTime, 0), (.endTime, Double(end))] { scene.setAttribute(value, forKey: key.rawValue) }
  }
}
