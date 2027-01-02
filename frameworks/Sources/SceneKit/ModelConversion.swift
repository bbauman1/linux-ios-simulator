import CoreGraphics
import Foundation
import ModelIO
import UIKit
import simd

// Between Model I/O and SceneKit: Apple's module SceneKit.ModelIO.
// Pictures on a surface start at the bottom in Model I/O and at the top in SceneKit, so their places are turned over.

// MARK: To SceneKit

extension SCNGeometryElement {
  /// Faces with more corners become triangles.
  public convenience init(mdlSubmesh submesh: MDLSubmesh) {
    let kind: SCNGeometryPrimitiveType, to: MDLGeometryType
    switch submesh.geometryType {
    case .points: (kind, to) = (.point, .points)
    case .lines: (kind, to) = (.line, .lines)
    case .triangleStrips: (kind, to) = (.triangleStrip, .triangleStrips)
    default: (kind, to) = (.triangles, .triangles)
    }
    guard let s = MDLSubmesh(mdlSubmesh: submesh, indexType: .uInt32, geometryType: to) else { self.init(data: Data(), primitiveType: .triangles, primitiveCount: 0, bytesPerIndex: 4); return }
    let map = s.indexBuffer.map()
    self.init(indices: (0..<s.indexCount).map { map.bytes.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self) }, primitiveType: kind)
  }
}

extension SCNGeometry {
  public convenience init(mdlMesh mesh: MDLMesh) {
    var sources: [SCNGeometrySource] = []
    func add(_ name: String, _ semantic: SCNGeometrySource.Semantic, _ format: MDLVertexFormat, _ parts: Int, flipped: Bool = false) {
      guard let values = mesh.vertexAttributeData(forAttributeNamed: name, as: format), mesh.vertexCount > 0 else { return }
      var list: [Float] = []; list.reserveCapacity(mesh.vertexCount * parts)
      for i in 0..<mesh.vertexCount {
        for c in 0..<parts {
          let v = values.dataStart.loadUnaligned(fromByteOffset: i * values.stride + c * 4, as: Float.self)
          list.append(flipped && c == 1 ? 1 - v : v)
        }
      }
      sources.append(SCNGeometrySource(data: list.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: mesh.vertexCount, usesFloatComponents: true,
        componentsPerVector: parts, bytesPerComponent: 4, dataOffset: 0, dataStride: parts * 4))
    }
    add(MDLVertexAttributePosition, .vertex, .float3, 3); add(MDLVertexAttributeNormal, .normal, .float3, 3)
    add(MDLVertexAttributeTextureCoordinate, .texcoord, .float2, 2, flipped: true); add(MDLVertexAttributeColor, .color, .float4, 4); add(MDLVertexAttributeTangent, .tangent, .float4, 4)
    let parts = (mesh.submeshes ?? []).compactMap { $0 as? MDLSubmesh }
    self.init(sources: sources, elements: parts.map { SCNGeometryElement(mdlSubmesh: $0) })
    name = mesh.name.isEmpty ? nil : mesh.name
    if !parts.isEmpty { materials = parts.map { $0.material.map { SCNMaterial(mdlMaterial: $0) } ?? SCNMaterial() } }
  }
}

extension SCNMaterial {
  public convenience init(mdlMaterial m: MDLMaterial) {
    self.init(); name = m.name.isEmpty ? nil : m.name
    let physical = m.scatteringFunction is MDLPhysicallyPlausibleScatteringFunction
    lightingModel = physical ? .physicallyBased : .blinn
    isDoubleSided = m.materialFace == .doubleSided
    func set(_ p: SCNMaterialProperty, _ s: MDLMaterialSemantic, number: Bool = false) {
      guard let from = m.property(with: s) else { return }
      switch from.type {
      case .texture: if let t = from.textureSamplerValue?.texture { p.contents = t }; (p.wrapS, p.wrapT) = (.repeat, .repeat)
      case .URL: p.contents = from.urlValue; (p.wrapS, p.wrapT) = (.repeat, .repeat)
      case .string: p.contents = from.stringValue; (p.wrapS, p.wrapT) = (.repeat, .repeat)
      case .float: if number { p.contents = NSNumber(value: from.floatValue) } else { p.contents = UIColor(white: CGFloat(from.floatValue), alpha: 1) }
      case .color, .float3, .float4:
        if let c = from.color { p.contents = UIColor(cgColor: c) }
        else { let v = m._isLinear ? SIMD4(_display(SIMD3(from.float4Value.x, from.float4Value.y, from.float4Value.z)), from.float4Value.w) : from.float4Value; p.contents = UIColor(red: CGFloat(v.x), green: CGFloat(v.y), blue: CGFloat(v.z), alpha: from.type == .float4 ? CGFloat(v.w) : 1) }
      default: break
      }
    }
    set(diffuse, .baseColor); set(emission, .emission); set(normal, .tangentSpaceNormal); set(ambientOcclusion, .ambientOcclusion)
    if physical { set(metalness, .metallic, number: true); set(roughness, .roughness, number: true) }
    else { set(specular, .specular); if let e = m.property(with: .specularExponent), e.type == .float, e.floatValue > 0 { shininess = CGFloat(e.floatValue / 128) } }
    if let o = m.property(with: .opacity) { if o.type == .float { transparency = CGFloat(o.floatValue) } else { set(transparent, .opacity) } }
  }
}

extension SCNLight {
  public convenience init(mdlLight l: MDLLight) {
    self.init(); name = l.name.isEmpty ? nil : l.name
    switch l.lightType {
    case .ambient, .environment: type = .ambient
    case .directional: type = .directional
    case .spot, .photometric: type = .spot
    case .discArea, .rectangularArea, .superElliptical: type = .area
    default: type = .omni
    }
    guard let p = l as? MDLPhysicallyPlausibleLight else { return }
    if let c = p.color { color = UIColor(cgColor: c) }
    if p.lumens > 0 { intensity = CGFloat(p.lumens) }
    spotInnerAngle = CGFloat(p.innerConeAngle); if p.outerConeAngle > 0 { spotOuterAngle = CGFloat(p.outerConeAngle) }
    attenuationStartDistance = CGFloat(p.attenuationStartDistance); attenuationEndDistance = CGFloat(p.attenuationEndDistance)
  }
}
extension SCNCamera {
  public convenience init(mdlCamera c: MDLCamera) {
    self.init(); name = c.name.isEmpty ? nil : c.name
    if c.fieldOfView > 0 { fieldOfView = CGFloat(c.fieldOfView) }
    if c.nearVisibilityDistance > 0 { zNear = Double(c.nearVisibilityDistance) }; if c.farVisibilityDistance > 0 { zFar = Double(c.farVisibilityDistance) }
  }
}

extension SCNNode {
  /// With everything below the object
  public convenience init(mdlObject o: MDLObject) {
    self.init(); name = o.name.isEmpty ? nil : o.name; isHidden = o.hidden
    if let t = o.transform { simdTransform = t.matrix }
    if let m = o as? MDLMesh { geometry = SCNGeometry(mdlMesh: m) }
    if let l = o as? MDLLight { light = SCNLight(mdlLight: l) }
    if let c = o as? MDLCamera { camera = SCNCamera(mdlCamera: c) }
    for child in o.children.objects + (o.instance.map { [$0] } ?? []) { addChildNode(SCNNode(mdlObject: child)) }
  }
}
extension SCNScene {
  public convenience init(mdlAsset asset: MDLAsset) { self.init(); for i in 0..<asset.count { rootNode.addChildNode(SCNNode(mdlObject: asset.object(at: i))) } }
}

// MARK: To Model I/O

extension MDLSubmesh {
  public convenience init(scnGeometryElement e: SCNGeometryElement) { self.init(scnGeometryElement: e, bufferAllocator: nil) }
  public convenience init(scnGeometryElement e: SCNGeometryElement, bufferAllocator: (any MDLMeshBufferAllocator)?) {
    let list = e.faces().map { UInt32($0) }, kind: MDLGeometryType
    switch e.primitiveType { case .point: kind = .points; case .line: kind = .lines; default: kind = .triangles }
    let buffer = (bufferAllocator ?? MDLMeshBufferDataAllocator()).newBuffer(with: list.withUnsafeBytes { Data($0) }, type: .index)
    self.init(indexBuffer: buffer, indexCount: list.count, indexType: .uInt32, geometryType: kind, material: nil)
  }
}

extension MDLMesh {
  public convenience init(scnGeometry g: SCNGeometry) { self.init(scnGeometry: g, bufferAllocator: nil) }
  public convenience init(scnGeometry g: SCNGeometry, bufferAllocator: (any MDLMeshBufferAllocator)?) {
    let allocator = bufferAllocator ?? MDLMeshBufferDataAllocator(), count = g.sources(for: .vertex).first?.vectorCount ?? 0
    let layout = MDLVertexDescriptor(); var columns: [([SIMD4<Float>], Int, Bool)] = [], at = 0
    func add(_ semantic: SCNGeometrySource.Semantic, _ name: String, _ format: MDLVertexFormat, _ parts: Int, flipped: Bool = false) {
      guard let s = g.sources(for: semantic).first, s.vectorCount == count, count > 0 else { return }
      layout.addOrReplaceAttribute(MDLVertexAttribute(name: name, format: format, offset: at, bufferIndex: 0)); at += parts * 4; columns.append((s.vectors(rest: semantic == .color ? 1 : 0), parts, flipped))
    }
    add(.vertex, MDLVertexAttributePosition, .float3, 3); add(.normal, MDLVertexAttributeNormal, .float3, 3)
    add(.texcoord, MDLVertexAttributeTextureCoordinate, .float2, 2, flipped: true); add(.color, MDLVertexAttributeColor, .float4, 4)
    layout.layouts[0] = MDLVertexBufferLayout(stride: at)
    var all: [Float] = []; all.reserveCapacity(count * at / 4)
    for i in 0..<count { for (values, parts, flipped) in columns { for c in 0..<parts { all.append(flipped && c == 1 ? 1 - values[i][c] : values[i][c]) } } }
    let parts = g.elements.enumerated().map { i, e in
      let s = MDLSubmesh(scnGeometryElement: e, bufferAllocator: allocator)
      if !g.materials.isEmpty { s.material = MDLMaterial(scnMaterial: g.materials[i % g.materials.count]) }
      return s
    }
    self.init(vertexBuffer: allocator.newBuffer(with: all.withUnsafeBytes { Data($0) }, type: .vertex), vertexCount: count, descriptor: layout, submeshes: parts)
    name = g.name ?? ""
  }
}

extension MDLMaterial {
  public convenience init(scnMaterial m: SCNMaterial) {
    let physical = m.lightingModel == .physicallyBased
    self.init(name: m.name ?? "", scatteringFunction: physical ? MDLPhysicallyPlausibleScatteringFunction() : MDLScatteringFunction())
    materialFace = m.isDoubleSided ? .doubleSided : .front
    func set(_ s: MDLMaterialSemantic, _ name: String, _ p: SCNMaterialProperty) {
      let to: MDLMaterialProperty
      switch p.contents {
      case let c as UIColor: to = MDLMaterialProperty(name: name, semantic: s, color: c.cgColor)
      case let n as NSNumber: to = MDLMaterialProperty(name: name, semantic: s, float: n.floatValue)
      case let n as Double: to = MDLMaterialProperty(name: name, semantic: s, float: Float(n))
      case let u as URL: to = MDLMaterialProperty(name: name, semantic: s, url: u)
      case let t as String: to = MDLMaterialProperty(name: name, semantic: s, string: t)
      case let i as UIImage: guard let i = i.cgImage, let t = MDLTexture(picture: i) else { return }; let k = MDLTextureSampler(); k.texture = t; to = MDLMaterialProperty(name: name, semantic: s, textureSampler: k)
      case let x? where CFGetTypeID(x as AnyObject) == CGColor.typeID: to = MDLMaterialProperty(name: name, semantic: s, color: x as! CGColor)
      case let x? where CFGetTypeID(x as AnyObject) == CGImage.typeID: guard let t = MDLTexture(picture: x as! CGImage) else { return }; let k = MDLTextureSampler(); k.texture = t; to = MDLMaterialProperty(name: name, semantic: s, textureSampler: k)
      default: return
      }
      setProperty(to)
    }
    set(.baseColor, "baseColor", m.diffuse); set(.emission, "emission", m.emission); set(.tangentSpaceNormal, "normal", m.normal); set(.ambientOcclusion, "ambientOcclusion", m.ambientOcclusion)
    if physical { set(.metallic, "metallic", m.metalness); set(.roughness, "roughness", m.roughness) }
    else { set(.specular, "specular", m.specular); setProperty(MDLMaterialProperty(name: "specularExponent", semantic: .specularExponent, float: Float(m.shininess) * 128)) }
    if m.transparency < 1 { setProperty(MDLMaterialProperty(name: "opacity", semantic: .opacity, float: Float(m.transparency))) }
  }
}
extension MDLTexture {
  fileprivate convenience init?(picture i: CGImage) {
    let row = i.width * 4; var bytes = [UInt8](repeating: 0, count: row * i.height)
    let drawn = bytes.withUnsafeMutableBytes { b -> Bool in
      guard let c = CGContext(data: b.baseAddress, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: row, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
      c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height)); return true
    }
    guard drawn else { return nil }
    self.init(data: Data(bytes), topLeftOrigin: true, name: nil, dimensions: SIMD2(Int32(i.width), Int32(i.height)), rowStride: row, channelCount: 4, channelEncoding: .uInt8, isCube: false)
  }
}

extension MDLLight {
  /// Apple's gives back an `MDLPhysicallyPlausibleLight`. Its settings are only kept by one of those.
  public convenience init(scnLight l: SCNLight) { self.init(); fill(l) }
  fileprivate func fill(_ l: SCNLight) {
    name = l.name ?? ""
    switch l.type { case .ambient: lightType = .ambient; case .directional: lightType = .directional; case .spot: lightType = .spot; case .area: lightType = .rectangularArea; default: lightType = .point }
    guard let p = self as? MDLPhysicallyPlausibleLight else { return }
    p.color = (l.color as? UIColor)?.cgColor; p.lumens = Float(l.intensity); p.innerConeAngle = Float(l.spotInnerAngle); p.outerConeAngle = Float(l.spotOuterAngle)
    p.attenuationStartDistance = Float(l.attenuationStartDistance); p.attenuationEndDistance = Float(l.attenuationEndDistance)
  }
}
extension MDLCamera {
  public convenience init(scnCamera c: SCNCamera) {
    self.init(); name = c.name ?? ""; projection = c.usesOrthographicProjection ? .orthographic : .perspective
    fieldOfView = Float(c.fieldOfView); nearVisibilityDistance = Float(c.zNear); farVisibilityDistance = Float(c.zFar)
  }
}

extension MDLObject {
  /// A node with a shape becomes a mesh, one with a light a light, and so on, with everything below it.
  fileprivate static func made(_ n: SCNNode, _ a: (any MDLMeshBufferAllocator)?) -> MDLObject {
    let o: MDLObject
    if let g = n.geometry { o = MDLMesh(scnGeometry: g, bufferAllocator: a) }
    else if let l = n.light { let p = MDLPhysicallyPlausibleLight(); p.fill(l); o = p }
    else if let c = n.camera { o = MDLCamera(scnCamera: c) }
    else { o = MDLObject() }
    o.take(n, a); return o
  }
  private func take(_ n: SCNNode, _ a: (any MDLMeshBufferAllocator)?) {
    if let s = n.name { name = s }
    hidden = n.isHidden; transform = MDLTransform(matrix: n.simdTransform)
    for c in n.childNodes { addChild(.made(c, a)) }
  }
  /// The node's own shape, light or camera is a child of this object, because an initializer can't give back a mesh.
  public convenience init(scnNode n: SCNNode) { self.init(scnNode: n, bufferAllocator: nil) }
  public convenience init(scnNode n: SCNNode, bufferAllocator a: (any MDLMeshBufferAllocator)?) {
    self.init(); take(n, a)
    if let g = n.geometry { addChild(MDLMesh(scnGeometry: g, bufferAllocator: a)) }
    if let l = n.light { let p = MDLPhysicallyPlausibleLight(); p.fill(l); addChild(p) }
    if let c = n.camera { addChild(MDLCamera(scnCamera: c)) }
  }
}
extension MDLAsset {
  public convenience init(scnScene s: SCNScene) { self.init(scnScene: s, bufferAllocator: nil) }
  public convenience init(scnScene s: SCNScene, bufferAllocator a: (any MDLMeshBufferAllocator)?) { self.init(bufferAllocator: a); for n in s.rootNode.childNodes { add(MDLObject.made(n, a)) } }
}

extension SCNScene {
  /// Writes `.obj` and `.stl` files. Apple's own `.scn` and `.usdz` can't be written: that gives false, and an error to the handler.
  @discardableResult public func write(to url: URL, options: [String: Any]? = nil, delegate: (any SCNSceneExportDelegate)? = nil, progressHandler: SCNSceneExportProgressHandler? = nil) -> Bool {
    var stop = ObjCBool(false); progressHandler?(0, nil, &stop); if stop.boolValue { return false }
    do { try MDLAsset(scnScene: self).export(to: url); progressHandler?(1, nil, &stop); return true }
    catch { NSLog("SceneKit: %@ was not written: %@", url.lastPathComponent, error.localizedDescription); progressHandler?(1, error, &stop); return false }
  }
}
