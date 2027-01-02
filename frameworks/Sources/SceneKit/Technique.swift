import Foundation
import Metal
import UIKit
import simd

/// Drawing passes of an app's own, before, after or instead of SceneKit's. A dictionary describes them, mostly from a property list.
open class SCNTechnique: NSObject, NSCopying, @unchecked Sendable {
  open private(set) var dictionaryRepresentation: [String: Any] = [:]
  /// Without one, the functions come from the app's own library.
  open var library: (any MTLLibrary)? { didSet { for p in passes { p.program?.library = library }; Changes.note() } }
  /// In the order in which they are drawn. Each knows the technique it was written for, whose targets and symbols it uses.
  private(set) var passes: [Pass] = []
  private(set) var targets: [String: Target] = [:], symbols: [String: Symbol] = [:]
  private var values: [String: Any] = [:]
  /// What makes the names of its targets different from those of others
  private(set) var label = ""
  private static let lock = NSLock()
  nonisolated(unsafe) private static var count = 0

  private override init() { super.init(); label = Self.lock.withLock { Self.count += 1; return "technique \(Self.count) " } }
  public convenience init?(dictionary: [String: Any]) {
    guard let all = dictionary["passes"] as? [String: Any], let order = dictionary["sequence"] as? [Any] else { Missing.tell("a technique needs passes and a sequence."); return nil }
    self.init(); dictionaryRepresentation = dictionary
    for (name, one) in dictionary["targets"] as? [String: Any] ?? [:] { if let one = one as? [String: Any] { targets[name] = Target(one) } }
    for (name, one) in dictionary["symbols"] as? [String: Any] ?? [:] {
      guard let one = one as? [String: Any] else { continue }; symbols[name] = Symbol(semantic: one["semantic"] as? String, type: one["type"] as? String)
      if let file = one["image"] as? String, let picture = UIImage(named: file) { values[name] = SCNMaterialProperty(contents: picture) }
    }
    var made: [String: Pass] = [:]
    for name in order.compactMap({ $0 as? String }) {
      guard let pass = made[name] ?? (all[name] as? [String: Any]).flatMap({ Pass(name, $0, self) }) else { Missing.tell("a technique's pass \(name) isn't defined, or lacks what it draws."); return nil }
      made[name] = pass; passes.append(pass)
    }
  }
  public convenience init?(bySequencingTechniques all: [SCNTechnique]) {
    self.init(); parts = all; passes = all.flatMap(\.passes); dictionaryRepresentation = ["sequence": all.map(\.dictionaryRepresentation)]
  }
  /// Keeps those that it was put together from.
  private var parts: [SCNTechnique] = []
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = parts.isEmpty ? SCNTechnique(dictionary: dictionaryRepresentation) : SCNTechnique(bySequencingTechniques: parts); c?.values = values; if library != nil { c?.library = library }; return c ?? SCNTechnique()
  }

  // MARK: Values for its symbols

  open func setObject(_ value: Any?, forKeyedSubscript key: any NSCopying) { setValue(value, forKey: (key as? NSString).map { String(describing: $0) } ?? "\(key)") }
  open func setObject(_ value: Any?, forKeyedSubscript key: String) { setValue(value, forKey: key) }
  open func object(forKeyedSubscript key: Any) -> Any? { value(forKey: "\(key)") }
  open subscript(key: Any) -> Any? { get { value(forKey: "\(key)") } set { setValue(newValue, forKey: "\(key)") } }
  /*override*/ open func setValue(_ value: Any?, forKey key: String) { if parts.isEmpty { values[key] = value } else { for p in parts { p.setValue(value, forKey: key) } }; Changes.note() }
  /*override*/ open func setValue(_ value: Any?, forKeyPath path: String) { setValue(value, forKey: path) }
  /*override*/ open func value(forKey key: String) -> Any? { values[key] ?? parts.lazy.compactMap { $0.value(forKey: key) }.first }
  /// OpenGL's way to hand over values
  open func handleBinding(ofSymbol symbol: String, using block: SCNBindingBlock? = nil) { if block != nil { Missing.tell("a technique's blocks for OpenGL symbols aren't called.") } }

  /// Whether time moves something in it, so that every frame is drawn
  var moving: Bool { passes.contains { $0.usesTime } }
  /// Whether SceneKit's own picture, or its depths, are used before one of the passes replaces them
  var needsScene: Bool {
    for p in passes {
      if p.reads("COLOR") || p.reads("DEPTH") || p.depth == "DEPTH" && !p.clearsDepth { return true }
      if p.color == "COLOR" { return !p.clears || p.mix != nil || p.viewport != nil }
    }
    return true
  }
  var readsDepth: Bool { passes.contains { $0.reads("DEPTH") || $0.depth == "DEPTH" } }

  // MARK: What is in the dictionary

  struct Symbol { var semantic: String?, type: String? }
  struct Target {
    var isColor = true, format = MTLPixelFormat.rgba8Unorm_srgb, size: (Int, Int)?, scale = 1.0
    init(_ d: [String: Any]) {
      isColor = (d["type"] as? String ?? "color") == "color"; scale = SCNTechnique.number(d["scaleFactor"]) ?? 1
      if let list = (d["size"] as? String)?.lowercased().split(separator: "x").compactMap({ Double($0.trimmingCharacters(in: .whitespaces)) }), list.count == 2, list[0] > 0, list[1] > 0 { size = (Int(list[0]), Int(list[1])) }
      let known: [String: MTLPixelFormat] = ["rgba": .rgba8Unorm_srgb, "rgb": .rgba8Unorm_srgb, "rgba8": .rgba8Unorm_srgb, "r8": .r8Unorm, "rg8": .rg8Unorm, "r16": .r16Float, "r16f": .r16Float, "rg16f": .rg16Float, "rgba16f": .rgba16Float, "rgb16f": .rgba16Float,
        "r32f": .r32Float, "rg32f": .rg32Float, "rgb32f": .rgba32Float, "rgba32f": .rgba32Float]
      if !isColor { format = .depth32Float } else if let name = d["format"] as? String { if let f = known[name.lowercased()] { format = f } else { Missing.tell("a technique's format \(name) is drawn as rgba.") } }
    }
    func pixels(_ width: Int, _ height: Int) -> (Int, Int) { (max(1, Int((Double(size?.0 ?? width) * scale).rounded())), max(1, Int((Double(size?.1 ?? height) * scale).rounded()))) }
  }
  enum What: Equatable { case scene, quad, node(String) }
  /// How a pass mixes its color with what is there
  struct Mix: Hashable { var colorFrom = MTLBlendFactor.one, colorTo = MTLBlendFactor.zero, alphaFrom = MTLBlendFactor.one, alphaTo = MTLBlendFactor.zero, color = MTLBlendOperation.add, alpha = MTLBlendOperation.add }
  struct Input { var from: String, sampler: SCNMaterialProperty? = nil }

  final class Pass {
    let name: String, what: What
    unowned let owner: SCNTechnique
    private(set) var program: SCNProgram?, inputs: [String: Input] = [:], color: String?, depth: String?, stencil: String?
    private(set) var clears = true, ground: SIMD4<Float>?, backdrop = false
    private(set) var clearsDepth = false, writesDepth: Bool?, readsDepth: Bool?, compare: MTLCompareFunction?
    private(set) var clearsStencil = false, front: MTLStencilDescriptor?, back: MTLStencilDescriptor?, reference: (UInt32, UInt32) = (0, 0)
    private(set) var cull: MTLCullMode?, mix: Mix?, viewport: [Double]?, eye: String?, samples = 1, include = -1, exclude = 0
    var usesStencil: Bool { front != nil || stencil != nil }

    init?(_ name: String, _ d: [String: Any], _ owner: SCNTechnique) {
      self.name = name; self.owner = owner
      switch d["draw"] as? String {
      case "DRAW_SCENE": what = .scene
      case "DRAW_QUAD": what = .quad
      case "DRAW_NODE": what = .node(d["node"] as? String ?? "self")
      default: return nil
      }
      if let v = d["metalVertexShader"] as? String, let f = d["metalFragmentShader"] as? String { let p = SCNProgram(); p.vertexFunctionName = v; p.fragmentFunctionName = f; program = p }
      else if d["program"] != nil { Missing.tell("a technique's OpenGL shaders aren't drawn. Passes need Metal functions.") }
      if what == .quad, program == nil { return nil }
      for (to, from) in d["inputs"] as? [String: Any] ?? [:] {
        if let from = from as? String { inputs[to] = Input(from: from) } else if let from = from as? [String: Any], let target = from["target"] as? String { inputs[to] = Input(from: target, sampler: Self.sampler(from)) }
      }
      let outputs = d["outputs"] as? [String: Any] ?? [:]; (color, depth, stencil) = (outputs["color"] as? String, outputs["depth"] as? String, outputs["stencil"] as? String)
      if let c = d["colorStates"] as? [String: Any] {
        clears = SCNTechnique.flag(c["clear"]) ?? true
        if let s = c["clearColor"] as? String { if s == "sceneBackground" { backdrop = true } else { let n = s.split(separator: " ").compactMap { Float($0) }; if n.count >= 3 { ground = SIMD4(n[0], n[1], n[2], n.count > 3 ? n[3] : 1) } } }
        if SCNTechnique.flag(c["clearWithSceneBackgroundColor"]) == true { backdrop = true }
      }
      if let s = d["depthStates"] as? [String: Any] { clearsDepth = SCNTechnique.flag(s["clear"]) ?? false; writesDepth = SCNTechnique.flag(s["enableWrite"]); readsDepth = SCNTechnique.flag(s["enableRead"]); compare = (s["func"] as? String).flatMap { Self.compares[$0] } }
      if let s = d["stencilStates"] as? [String: Any] {
        clearsStencil = SCNTechnique.flag(s["clear"]) ?? false
        if SCNTechnique.flag(s["enable"]) ?? (s["behavior"] != nil) {
          let one = Self.stencil(s["behavior"] as? [String: Any] ?? [:]), other = (s["backFaceBehavior"] as? [String: Any]).map(Self.stencil) ?? one; (front, back, reference) = (one.0, other.0, (one.1, other.1))
        }
      }
      cull = (d["cullMode"] as? String).flatMap { ["back": .back, "front": .front, "none": MTLCullMode.none][$0] }
      if let b = d["blendStates"] as? [String: Any], SCNTechnique.flag(b["enable"]) ?? true {
        func factor(_ key: String, _ usual: MTLBlendFactor) -> MTLBlendFactor { (b[key] as? String).flatMap { Self.factors[$0] } ?? usual }
        func way(_ key: String) -> MTLBlendOperation { (b[key] as? String).flatMap { Self.ways[$0] } ?? .add }
        mix = Mix(colorFrom: factor("colorSrc", .one), colorTo: factor("colorDst", .zero), alphaFrom: factor("alphaSrc", factor("colorSrc", .one)), alphaTo: factor("alphaDst", factor("colorDst", .zero)), color: way("colorOp"), alpha: way("alphaOp"))
      }
      if let list = (d["viewport"] as? String)?.split(separator: " ").compactMap({ Double($0) }), list.count == 4 { viewport = list }
      eye = d["pointOfView"] as? String; samples = max(1, SCNTechnique.number(d["samples"]).map { Int($0) } ?? 1); if samples > 1 { samples = samples > 2 ? 4 : 2 }
      include = SCNTechnique.number(d["includeCategoryMask"]).map { Int($0) } ?? -1; exclude = SCNTechnique.number(d["excludeCategoryMask"]).map { Int($0) } ?? 0
    }
    func reads(_ target: String) -> Bool { inputs.values.contains { $0.from == target } }
    var usesTime: Bool { inputs.values.contains { owner.symbols[$0.from]?.semantic == "time" } || program?.used?.usesTime == true }
    func draws(_ mask: Int) -> Bool { mask & include != 0 && mask & exclude == 0 }

    /// How it treats depths and the stencil. Anything that it doesn't say stays as the material has it.
    func state(reads: Bool, writes: Bool, equal: Bool) -> any MTLDepthStencilState {
      let reads = readsDepth ?? reads, writes = writesDepth ?? writes; if compare == nil, front == nil { return Drawing.depth(reads: reads, writes: writes, equal: equal) }
      let key = (reads ? 1 : 0) + (writes ? 2 : 0) + (equal ? 4 : 0); if let known = states[key] { return known }
      let d = MTLDepthStencilDescriptor(); d.depthCompareFunction = !reads ? .always : compare ?? (equal ? .lessEqual : .less); d.isDepthWriteEnabled = writes; if let front { d.frontFaceStencil = front; d.backFaceStencil = back ?? front }
      let made = Drawing.device.makeDepthStencilState(descriptor: d)!; states[key] = made; return made
    }
    private var states: [Int: any MTLDepthStencilState] = [:]

    private static let compares: [String: MTLCompareFunction] = ["never": .never, "always": .always, "equal": .equal, "notEqual": .notEqual, "less": .less, "lessEqual": .lessEqual, "greater": .greater, "greaterEqual": .greaterEqual]
    private static let steps: [String: MTLStencilOperation] = ["keep": .keep, "zero": .zero, "replace": .replace, "increment": .incrementClamp, "decrement": .decrementClamp, "invert": .invert, "incrementWrap": .incrementWrap, "decrementWrap": .decrementWrap]
    private static let factors: [String: MTLBlendFactor] = ["zero": .zero, "one": .one, "srcColor": .sourceColor, "oneMinusSrcColor": .oneMinusSourceColor, "srcAlpha": .sourceAlpha, "oneMinusSrcAlpha": .oneMinusSourceAlpha, "dstColor": .destinationColor, "oneMinusDstColor": .oneMinusDestinationColor,
      "dstAlpha": .destinationAlpha, "oneMinusDstAlpha": .oneMinusDestinationAlpha, "constantColor": .blendColor, "oneMinusConstantColor": .oneMinusBlendColor, "constantAlpha": .blendAlpha, "oneMinusConstantAlpha": .oneMinusBlendAlpha, "alphaSaturate": .sourceAlphaSaturated]
    private static let ways: [String: MTLBlendOperation] = ["add": .add, "subtract": .subtract, "reverseSubtract": .reverseSubtract, "min": .min, "max": .max]
    private static func stencil(_ d: [String: Any]) -> (MTLStencilDescriptor, UInt32) {
      let s = MTLStencilDescriptor(); func step(_ key: String) -> MTLStencilOperation { (d[key] as? String).flatMap { steps[$0] } ?? .keep }
      s.stencilCompareFunction = (d["function"] as? String).flatMap { compares[$0] } ?? .always; (s.stencilFailureOperation, s.depthFailureOperation, s.depthStencilPassOperation) = (step("fail"), step("depthFail"), step("pass"))
      s.readMask = UInt32(SCNTechnique.number(d["readMask"]) ?? 255); s.writeMask = UInt32(SCNTechnique.number(d["writeMask"]) ?? 255); return (s, UInt32(SCNTechnique.number(d["referenceValue"]) ?? 0))
    }
    private static func sampler(_ d: [String: Any]) -> SCNMaterialProperty {
      let p = SCNMaterialProperty(), modes: [String: SCNFilterMode] = ["linear": .linear, "nearest": .nearest, "none": SCNFilterMode.none], wraps: [String: SCNWrapMode] = ["clamp": .clamp, "repeat": .repeat, "clampToBorder": .clampToBorder, "mirror": .mirror]
      p.magnificationFilter = (d["magnificationFilter"] as? String).flatMap { modes[$0] } ?? .linear; p.minificationFilter = (d["minificationFilter"] as? String).flatMap { modes[$0] } ?? .linear; p.mipFilter = (d["mipFilter"] as? String).flatMap { modes[$0] } ?? SCNFilterMode.none
      p.wrapS = (d["wrapS"] as? String).flatMap { wraps[$0] } ?? .clamp; p.wrapT = (d["wrapT"] as? String).flatMap { wraps[$0] } ?? .clamp; return p
    }
  }
  /// Numbers and truth values come as numbers from Swift and property lists, and sometimes as text.
  fileprivate static func number(_ any: Any?) -> Double? { (any as? NSNumber)?.doubleValue ?? (any as? Double) ?? (any as? Int).map(Double.init) ?? (any as? CGFloat).map(Double.init) ?? (any as? String).flatMap(Double.init) }
  fileprivate static func flag(_ any: Any?) -> Bool? { (any as? Bool) ?? number(any).map { $0 != 0 } ?? (any as? String).map { ["true", "yes", "YES"].contains($0) } }

  /// What a pass reads, by the names that its shaders have for it
  struct Bound {
    var pass: Pass, pictures: [String: any MTLTexture]
    private func given(_ name: String) -> Any? { pass.inputs[name].flatMap { pass.owner.value(forKey: $0.from) } }
    func picture(_ name: String, cube: Bool) -> (any MTLTexture)? {
      if let t = pictures[name] { return t }; guard let any = given(name) else { return nil }
      let p = any as? SCNMaterialProperty ?? SCNMaterialProperty(contents: any); return p.contents as? any MTLTexture ?? Modifiers.picture(p, cube: cube)
    }
    func sampler(_ name: String) -> SCNMaterialProperty? { pass.inputs[name]?.sampler ?? given(name) as? SCNMaterialProperty }
    func data(_ name: String, _ type: MTLDataType, _ s: SCNProgram.Scene) -> Data? {
      guard let input = pass.inputs[name] else { return nil }
      guard let semantic = pass.owner.symbols[input.from]?.semantic else {
        guard let any = pass.owner.value(forKey: input.from) else { return nil }
        return any as? Data ?? Modifiers.columns(any).map { SCNProgram.bytes($0, type) }
      }
      func data<T>(_ v: T) -> Data { withUnsafeBytes(of: v) { Data($0) } }
      return switch semantic {
      case "time": data(s.frame.time)
      case "viewTransform": data(s.frame.view)
      case "viewInverseTransform": data(s.frame.inverseView)
      case "projectionTransform": data(s.frame.projection)
      case "projectionInverseTransform": data(s.frame.projection.inverse)
      case "normalInverseTransform": data(s.node.normal.inverse)
      case "modelInverseTransform", "modelViewInverseTransform", "modelViewProjectionInverseTransform": SCNProgram.node("inverse" + semantic.prefix(1).uppercased() + semantic.dropFirst().replacingOccurrences(of: "Inverse", with: ""), s.node)
      default: SCNProgram.node(semantic, s.node)
      }
    }
  }
}
public protocol SCNTechniqueSupport: NSObjectProtocol {
  var technique: SCNTechnique? { get set }
}
