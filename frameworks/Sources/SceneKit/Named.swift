import Foundation

/// Says once in the log what an app asks for and doesn't get.
enum Missing {
  private static let lock = NSLock()
  nonisolated(unsafe) private(set) static var told: Set<String> = []
  static func tell(_ what: String) {
    guard lock.withLock({ told.insert(what).inserted }) else { return }
    NSLog("%@", "tapsim: SceneKit: \(what)")
  }
}

/// Values under a name: a material's own properties, and the arguments of its shader modifiers under any other.
extension SCNMaterial {
  private static let numbers: [String: ReferenceWritableKeyPath<SCNMaterial, CGFloat>] = ["transparency": \.transparency, "shininess": \.shininess, "fresnelExponent": \.fresnelExponent]
  private static let flags: [String: ReferenceWritableKeyPath<SCNMaterial, Bool>] = [
    "doubleSided": \.isDoubleSided, "isDoubleSided": \.isDoubleSided, "litPerPixel": \.isLitPerPixel, "isLitPerPixel": \.isLitPerPixel, "locksAmbientWithDiffuse": \.locksAmbientWithDiffuse,
    "writesToDepthBuffer": \.writesToDepthBuffer, "readsFromDepthBuffer": \.readsFromDepthBuffer]
  private static let properties: [String: KeyPath<SCNMaterial, SCNMaterialProperty>] = [
    "diffuse": \.diffuse, "ambient": \.ambient, "specular": \.specular, "emission": \.emission, "transparent": \.transparent, "reflective": \.reflective, "multiply": \.multiply, "normal": \.normal,
    "displacement": \.displacement, "ambientOcclusion": \.ambientOcclusion, "selfIllumination": \.selfIllumination, "metalness": \.metalness, "roughness": \.roughness,
    "clearCoat": \.clearCoat, "clearCoatRoughness": \.clearCoatRoughness, "clearCoatNormal": \.clearCoatNormal]
  static func number(_ value: Any?) -> Double? {
    switch value {
    case let n as NSNumber: n.doubleValue
    case let n as any BinaryFloatingPoint: Double(n)
    case let n as any BinaryInteger: Double(n)
    default: nil
    }
  }
  func set(_ value: Any?, _ key: String) {
    if let path = Self.numbers[key] { if let n = Self.number(value) { self[keyPath: path] = CGFloat(n) } }
    else if let path = Self.flags[key] { if let b = (value as? Bool) ?? Self.number(value).map({ $0 != 0 }) { self[keyPath: path] = b } }
    else if key == "name" { name = value as? String }
    else { let old = argument(key); arguments[key] = value; if let old, old.count == 1 { change(argument: key, from: old[0]) } else { Changes.note() } }
  }
  func get(_ key: String) -> Any? {
    if let path = Self.numbers[key] { return NSNumber(value: Double(self[keyPath: path])) }
    if let path = Self.flags[key] { return NSNumber(value: self[keyPath: path]) }
    if let path = Self.properties[key] { return self[keyPath: path] }
    return key == "name" ? name : arguments[key]
  }
  func set(_ value: Any?, path: String) {
    let parts = path.split(separator: ".", maxSplits: 1).map(String.init)
    guard parts.count == 2, let property = get(parts[0]) as? SCNMaterialProperty else { return set(value, path) }
    switch parts[1] {
    case "contents": property.contents = value
    case "intensity": if let n = Self.number(value) { property.intensity = CGFloat(n) }
    case "contentsTransform": if let m = value as? SCNMatrix4 { property.contentsTransform = m }
    default: Missing.tell("\(path) can't be set by its name.")
    }
  }
  /// The value of a shader modifier's argument, where it is on its way right now
  func argument(_ name: String) -> [SIMD4<Float>]? {
    guard let list = Modifiers.columns(named(name)) else { return nil }
    return list.count == 1 ? [seen(argument: name, list[0])] : list
  }
  /// What was set by name, or a property that a subclass has under that name
  func named(_ name: String) -> Any? {
    if let value = get(name) { return value }
    guard type(of: self) != SCNMaterial.self else { return nil }
    var mirror: Mirror? = Mirror(reflecting: self)
    while let m = mirror, m.subjectType != SCNMaterial.self { if let found = m.children.first(where: { $0.label == name || $0.label == "_" + name }) { return found.value }; mirror = m.superclassMirror }
    return nil
  }
}
