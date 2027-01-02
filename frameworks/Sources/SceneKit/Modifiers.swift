import CoreGraphics
import Foundation
import Metal
import UIKit
import simd

/// The lines of an app's own that change how something is drawn: a geometry's, then its material's.
struct Modifiers: Hashable {
  /// For each entry point, in the order in which they run.
  let texts: [[String]]
  init(_ geometry: [SCNShaderModifierEntryPoint: String], _ material: [SCNShaderModifierEntryPoint: String]) {
    texts = [.geometry, .surface, .lightingModel, .fragment].map { point in [geometry[point], material[point]].compactMap { $0 } }
  }

  struct Argument { var name: String, type: String, slot: Int, first: String? }
  /// What they say, taken apart. Kept, as every frame asks for it.
  final class Parsed {
    var globals = "", bodies = [String](repeating: "", count: 4), varyings = "", arguments: [Argument] = [], pictures: [(name: String, type: String)] = [], transparent: Bool?, slots = 0, usesTime = false

    private static let widths = ["float2x2": 2, "float3x3": 3, "float4x4": 4, "half3x3": 3, "half4x4": 4]
    private static let known = try! NSRegularExpression(pattern: "^(packed_)?(float|half|int|uint|short|ushort|bool)([234](x[234])?)?$")
    private static let declared = try! NSRegularExpression(pattern: "^\\s*(?:constant\\s+|device\\s+)?([A-Za-z_][\\w:]*(?:\\s*<[^>;]*>)?)\\s+[&*]?\\s*([A-Za-z_]\\w*)\\s*(?:=\\s*([^;]+?)\\s*)?;")
    private static let uniform = try! NSRegularExpression(pattern: "\\buniform\\s+([A-Za-z_]\\w*)\\s+([A-Za-z_]\\w*)\\s*(?:=\\s*([^;]+?)\\s*)?;")
    /// Words of OpenGL's language, and SceneKit's names for it
    private static let words: [String: String] = {
      var all = ["vec2": "float2", "vec3": "float3", "vec4": "float4", "ivec2": "int2", "ivec3": "int3", "ivec4": "int4", "bvec2": "bool2", "bvec3": "bool3", "bvec4": "bool4", "mat2": "float2x2", "mat3": "float3x3", "mat4": "float4x4", "mat4x4": "float4x4",
                 "sampler2D": "texture2d<float>", "samplerCube": "texturecube<float>", "inversesqrt": "rsqrt", "dFdx": "dfdx", "dFdy": "dfdy", "texture2D": "scn_texture", "textureCube": "scn_texture", "mod": "scn_mod", "highp": "", "mediump": "", "lowp": "",
                 "u_time": "scn_frame.time", "u_inverseResolution": "scn_frame.inverseResolution", "u_viewportSize": "scn_frame.viewportSize", "gl_FragCoord": "in.position", "u_boundingBox": "scn_node.boundingBox", "u_viewTransform": "scn_frame.viewTransform", "u_inverseViewTransform": "scn_frame.inverseViewTransform", "u_projectionTransform": "scn_frame.projectionTransform",
                 "u_modelTransform": "scn_node.modelTransform", "u_inverseModelTransform": "scn_node.inverseModelTransform", "u_modelViewTransform": "scn_node.modelViewTransform", "u_inverseModelViewTransform": "scn_node.inverseModelViewTransform",
                 "u_normalTransform": "scn_node.normalTransform", "u_modelViewProjectionTransform": "scn_node.modelViewProjectionTransform", "u_inverseModelViewProjectionTransform": "scn_node.inverseModelViewProjectionTransform"]
      for p in ["diffuse", "ambient", "specular", "normal", "emission", "transparent", "multiply"] { all["u_\(p)Texture"] = "scn_picture_\(p)" }
      return all
    }()
    private static let old = try! NSRegularExpression(pattern: "\\b(vec[234]|mat[34]|uniform|u_[a-zA-Z]+|gl_FragCoord|texture2D|textureCube|sampler2D)\\b")
    private static let word = try! NSRegularExpression(pattern: "\\b[A-Za-z_]\\w*\\b")

    private static func translated(_ text: String) -> String {
      let all = text as NSString; guard old.firstMatch(in: text, range: NSRange(location: 0, length: all.length)) != nil else { return text }
      var out = "", at = 0
      for m in word.matches(in: text, range: NSRange(location: 0, length: all.length)) {
        guard let new = words[all.substring(with: m.range)] else { continue }
        out += all.substring(with: NSRange(location: at, length: m.range.location - at)) + new; at = m.range.location + m.range.length
      }
      return out + all.substring(from: at)
    }
    private func take(_ type: String, _ name: String, _ first: String?) {
      let type = type.replacingOccurrences(of: "metal::", with: "").replacingOccurrences(of: " ", with: "")
      if type.hasPrefix("texture") || type.hasPrefix("depth") { if !pictures.contains(where: { $0.name == name }) { pictures.append((name, type)) }; return }
      guard Self.known.firstMatch(in: type, range: NSRange(location: 0, length: (type as NSString).length)) != nil else { return Missing.tell("a shader modifier's argument of the type \(type), \(name), isn't known here.") }
      guard !arguments.contains(where: { $0.name == name }) else { return }
      arguments.append(Argument(name: name, type: type, slot: slots, first: first)); slots += Self.widths[type] ?? 1
    }
    init(_ texts: [[String]]) {
      for (point, list) in texts.enumerated() { for text in list { add(Self.translated(text), point) } }
      usesTime = bodies.contains { $0.contains("scn_frame.") && ($0.contains("ime") || $0.contains("random01")) }
    }
    private func add(_ text: String, _ point: Int) {
      enum Part { case globals, arguments, varyings, body }
      var text = text, body = ""
      // Uniforms can stand anywhere.
      while let m = Self.uniform.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) {
        let all = text as NSString; take(all.substring(with: m.range(at: 1)), all.substring(with: m.range(at: 2)), m.range(at: 3).location == NSNotFound ? nil : all.substring(with: m.range(at: 3))); text = all.replacingCharacters(in: m.range, with: "")
      }
      if let m = text.range(of: "uniform\\s+texture\\w+<float>\\s+\\w+\\s*;", options: .regularExpression) {
        let words = text[m].dropLast().split(whereSeparator: \.isWhitespace); if words.count >= 3 { take(String(words[1]), String(words[2]), nil) }; text.removeSubrange(m)
      }
      let split = text.contains("#pragma body"); var part = split ? Part.globals : .body
      for line in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
        let words = line.split(whereSeparator: \.isWhitespace)
        if words.first == "#pragma", words.count > 1 {
          switch words[1] {
          case "arguments": part = .arguments
          case "varyings": part = .varyings
          case "declaration", "declarations": part = .globals
          case "body": part = .body
          case "transparent": transparent = true; if !split { part = .body }
          case "opaque": transparent = false; if !split { part = .body }
          default: break
          }
          continue
        }
        var rest = String(line)
        if part == .arguments {
          while let m = Self.declared.firstMatch(in: rest, range: NSRange(location: 0, length: (rest as NSString).length)) {
            let all = rest as NSString; take(all.substring(with: m.range(at: 1)), all.substring(with: m.range(at: 2)), nil)   // Apple's takes no first value from here either.
            rest = all.substring(from: m.range.location + m.range.length)
          }
          let left = rest.trimmingCharacters(in: .whitespaces); if left.isEmpty || left.hasPrefix("//") { continue }
          part = split ? .globals : .body
        }
        switch part { case .globals: globals += rest + "\n"; case .varyings: varyings += rest + "\n"; default: body += rest + "\n" }
      }
      if !body.isEmpty { bodies[point] += "{\n" + body + "\n}\n" }
    }
    /// The arguments as values that a body can name
    var locals: String {
      arguments.map { a in
        let at = "scn_arguments[\(a.slot)]", n = Self.widths[a.type]
        if let n { return "\(a.type) \(a.name) = \(a.type)(" + (0..<n).map { "scn_arguments[\(a.slot + $0)]" + (n == 4 ? "" : n == 3 ? ".xyz" : ".xy") }.joined(separator: ", ") + ");" }
        let count = a.type.last.flatMap { Int(String($0)) } ?? 1; return "\(a.type) \(a.name) = \(a.type)(\(at)\([".x", ".xy", ".xyz", ""][count - 1]));"
      }.joined(separator: " ")
    }
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [Modifiers: Parsed] = [:]
  var parsed: Parsed { Self.lock.withLock { if let p = Self.known[self] { return p }; let p = Parsed(texts); Self.known[self] = p; return p } }

  /// SceneKit's shaders with these lines in them, for one kind of material only, so that they are built quickly.
  func source(_ look: Look) -> String {
    let p = parsed; var s = Drawing.source
    for (i, (name, value)) in [("kModel", look.model), ("kPictures", look.pictures), ("kFlags", look.flags), ("kAround", look.around), ("kMirror", look.mirror)].enumerated() { s = s.replacingOccurrences(of: "constant int \(name) [[function_constant(\(i))]];", with: "constant int \(name) = \(value);") }
    s = s.replacingOccurrences(of: ", function_constant\\(k\\w+\\)", with: "", options: .regularExpression)
    let locals = p.locals
    func body(_ i: Int) -> String { p.bodies[i].isEmpty ? "" : "{ \(locals)\n#line 1 \"shader modifier\"\n\(p.bodies[i])}\n#line 1 \"SceneKit\"\n" }
    let pictures = p.pictures.enumerated().map { ", \($1.type) \($1.name) [[texture(\(20 + $0))]]" }.joined()
    for (mark, text) in [("globals", p.globals), ("varyings", p.varyings), ("pictures", pictures), ("geometry", body(0)), ("surface", body(1)), ("lighting", body(2)), ("fragment", body(3))] { s = s.replacingOccurrences(of: "/*@\(mark)@*/", with: text) }
    return "#define SCN_MODIFIED\n" + (p.bodies[2].isEmpty ? "" : "#define SCN_LIGHTING\n") + s
  }

  /// Gives the arguments their values, from the material or the geometry.
  func bind(_ e: any MTLRenderCommandEncoder, _ node: SCNNode, _ geometry: SCNGeometry, _ material: SCNMaterial?) {
    let p = parsed; var numbers = [SIMD4<Float>](repeating: .zero, count: max(p.slots, 1))
    for a in p.arguments {
      var list = Modifiers.columns(geometry.value(forKey: a.name)) ?? a.first.flatMap(Modifiers.constant) ?? [.zero]
      // An animation can move one that was never set.
      if let set = material?.argument(a.name) { list = set } else if list.count == 1 { list[0] = geometry._moves.seen(a.name, material?.seen(argument: a.name, list[0]) ?? list[0]) }
      for (i, c) in list.enumerated() where a.slot + i < numbers.count && i < 4 { numbers[a.slot + i] = c }
    }
    e.setVertexBytes(&numbers, length: numbers.count * 16, index: 8); e.setFragmentBytes(&numbers, length: numbers.count * 16, index: 8)
    for (i, one) in p.pictures.enumerated() {
      let given = material?.named(one.name) ?? geometry.value(forKey: one.name), property = given as? SCNMaterialProperty ?? given.map { SCNMaterialProperty(contents: $0) }
      guard let picture = Modifiers.picture(property, cube: one.type.contains("cube")) else { continue }
      e.setVertexTexture(picture, index: 20 + i); e.setFragmentTexture(picture, index: 20 + i)
    }
  }
  /// A property as a texture, also if it is one color only. Without anything it is white.
  static func picture(_ p: SCNMaterialProperty?, cube: Bool) -> (any MTLTexture)? {
    if let p, let t = cube ? p.texture?.cube : p.texture?.picture { return t }
    guard !cube, let c = p?.seen, c != .one else { return white(cube: cube) }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: 1, height: 1, mipmapped: false), t = Drawing.device.makeTexture(descriptor: d); var color = c
    t?.replace(region: MTLRegionMake2D(0, 0, 1, 1), mipmapLevel: 0, withBytes: &color, bytesPerRow: 16); return t
  }
  private static func white(cube: Bool) -> (any MTLTexture)? {
    let p = SCNMaterialProperty(contents: UIGraphicsImageRenderer(size: CGSize(width: cube ? 6 : 1, height: 1)).image { UIColor.white.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 6, height: 1)) }); return cube ? p.texture?.cube : p.texture?.picture
  }
  /// A first value in the text, such as `0.5` or `float3(1.0, 0.0, 0.0)`
  private static func constant(_ text: String) -> [SIMD4<Float>]? {
    let inner = text.contains("(") ? String(text[text.index(after: text.firstIndex(of: "(")!)...].prefix { $0 != ")" }) : text
    if text.contains("true") { return [.one] }
    let n = inner.split(separator: ",").compactMap { Float($0.trimmingCharacters(in: CharacterSet(charactersIn: " fh"))) }; guard let first = n.first else { return nil }
    return [n.count == 1 ? SIMD4(repeating: first) : SIMD4(n[0], n[1], n.count > 2 ? n[2] : 0, n.count > 3 ? n[3] : 0)]
  }
  /// Any value that an argument can have, as columns
  static func columns(_ any: Any?) -> [SIMD4<Float>]? {
    // Before the casts below: one to CGPoint would read whatever the value holds as a point, and end the app.
    if let any, type(of: any) is NSValue.Type, !(any is NSNumber) { return columns(any as! NSValue) }
    switch any {
    case nil: return nil
    case let b as Bool: return [SIMD4(repeating: b ? 1 : 0)]
    case let n as Float: return [SIMD4(repeating: n)]
    case let n as Double: return [SIMD4(repeating: Float(n))]
    case let n as CGFloat: return [SIMD4(repeating: Float(n))]
    case let n as any BinaryInteger: return [SIMD4(repeating: Float(n))]
    case let v as SCNVector3: return [SIMD4(SIMD3<Float>(v), 0)]
    case let v as SCNVector4: return [SIMD4<Float>(v)]
    case let v as SIMD2<Float>: return [SIMD4(v.x, v.y, 0, 0)]
    case let v as SIMD3<Float>: return [SIMD4(v, 0)]
    case let v as SIMD4<Float>: return [v]
    case let v as CGPoint: return [SIMD4(Float(v.x), Float(v.y), 0, 0)]
    case let v as CGSize: return [SIMD4(Float(v.width), Float(v.height), 0, 0)]
    case let v as CGVector: return [SIMD4(Float(v.dx), Float(v.dy), 0, 0)]
    case let m as SCNMatrix4: let c = simd_float4x4(m).columns; return [c.0, c.1, c.2, c.3]
    case let m as simd_float4x4: return [m.columns.0, m.columns.1, m.columns.2, m.columns.3]
    case let m as simd_float3x3: return [SIMD4(m.columns.0, 0), SIMD4(m.columns.1, 0), SIMD4(m.columns.2, 0)]
    case let c as UIColor: return [linear(c.cgColor)]
    case let d as Data:
      var n = [Float](repeating: 0, count: min(16, d.count / 4)); _ = n.withUnsafeMutableBytes { d.copyBytes(to: $0) }; return stride(from: 0, to: n.count, by: 4).map { i in SIMD4(n[i], i + 1 < n.count ? n[i + 1] : 0, i + 2 < n.count ? n[i + 2] : 0, i + 3 < n.count ? n[i + 3] : 0) }
    case let n as NSNumber: return [SIMD4(repeating: n.floatValue)]
    case let v as NSValue: return columns(v)
    default: return nil
    }
  }
  private static func columns(_ v: NSValue) -> [SIMD4<Float>]? {
    let type = String(cString: v.objCType); if type == "[16f]" { let m = simd_float4x4(v.scnMatrix4Value).columns; return [m.0, m.1, m.2, m.3] }
    if type.contains("Rect") { return [SIMD4<Float>(v.scnVector4Value)] }   // first, as its name has those of points and sizes in it
    if type.contains("Point") || type.contains("Size") || type == "{CGVector=dd}" { let p = v.cgPointValue; return [SIMD4(Float(p.x), Float(p.y), 0, 0)] }
    return [SIMD4<Float>(v.scnVector4Value)]
  }
}
