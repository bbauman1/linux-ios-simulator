import CoreGraphics
import UIKit

/// Reads .sks files, which are keyed archives. Foundation on Linux can't decode classes that it doesn't know, so this reads
/// the binary property list itself and picks out the values that it understands.
final class SceneArchive {
  enum Value { case null, flag(Bool), int(Int), real(Double), string(String), data([UInt8]), list([Value]), map([String: Value]), ref(Int) }
  struct Object {
    let archive: SceneArchive, map: [String: Value]
    private func value(_ key: String) -> Value? { map[key].map { archive.resolved($0) } }
    var className: String { if case .map(let c)? = value("$class"), case .string(let name)? = c["$classname"].map({ archive.resolved($0) }) { return name }; return "" }
    func object(_ key: String) -> Object? { value(key).flatMap { archive.object($0) } }
    func string(_ key: String) -> String? { if case .string(let s)? = value(key), s != "$null" { return s }; return nil }
    func number(_ key: String) -> CGFloat? {
      switch value(key) {
      case .int(let i): CGFloat(i)
      case .real(let r): CGFloat(r)
      case .flag(let f): f ? 1 : 0
      default: nil
      }
    }
    func flag(_ key: String) -> Bool? { number(key).map { $0 != 0 } }
    /// The numbers in `{0, 0}`, which stand alone or inside an NSValue.
    private func numbers(_ key: String) -> [CGFloat]? {
      let text = string(key) ?? object(key).flatMap { $0.string("NS.pointval") ?? $0.string("NS.sizeval") ?? $0.string("NS.rectval") }
      return text?.split { "{}, ".contains($0) }.compactMap { Double($0).map { CGFloat($0) } }
    }
    func point(_ key: String) -> CGPoint? { numbers(key).flatMap { $0.count == 2 ? CGPoint(x: $0[0], y: $0[1]) : nil } }
    func size(_ key: String) -> CGSize? { point(key).map { CGSize(width: $0.x, height: $0.y) } }
    func rect(_ key: String) -> CGRect? { numbers(key).flatMap { $0.count == 4 ? CGRect(x: $0[0], y: $0[1], width: $0[2], height: $0[3]) : nil } }
    func color(_ key: String) -> RGBA? {
      guard let r = number(key + "R"), let g = number(key + "G"), let b = number(key + "B") else { return nil }
      return RGBA(Float(r), Float(g), Float(b), Float(number(key + "A") ?? 1))
    }
    private func list(_ key: String) -> [Value] { if case .list(let all)? = value(key) { return all.map { archive.resolved($0) } }; return [] }
    var array: [Object] { list("NS.objects").compactMap { archive.object($0) } }
    var plain: [Any] { list("NS.objects").map { archive.plain($0) } }
    var dictionary: [String: Any] {
      Dictionary(zip(list("NS.keys"), list("NS.objects")).compactMap { key, value in if case .string(let k) = key { return (k, archive.plain(value)) }; return nil }, uniquingKeysWith: { $1 })
    }
    var bytes: [UInt8]? { if case .data(let d)? = value("NSRGB") { return d }; return nil }
    var white: [UInt8]? { if case .data(let d)? = value("NSWhite") { return d }; return nil }
  }

  private let bytes: [UInt8]
  private var offsets: [Int] = [], width = 0, objects: [Value] = [], top: [String: Value] = [:]

  init?(_ data: Data) {
    bytes = [UInt8](data)
    guard bytes.count > 40, bytes.starts(with: Array("bplist00".utf8)) else { return nil }
    let end = bytes.count - 32, wide = Int(bytes[end + 6]); width = Int(bytes[end + 7])
    let count = number(end + 8, 8), root = number(end + 16, 8), table = number(end + 24, 8)
    guard wide > 0, width > 0, count < bytes.count, table >= 0, table + count * wide <= bytes.count else { return nil }
    offsets = (0..<count).map { number(table + $0 * wide, wide) }
    guard case .map(let all) = read(root, 0), case .list(let list)? = all["$objects"], case .map(let top)? = all["$top"] else { return nil }
    objects = list; self.top = top
  }
  private func number(_ at: Int, _ count: Int) -> Int { at >= 0 && at + count <= bytes.count ? bytes[at..<at + count].reduce(0) { $0 << 8 | Int($1) } : 0 }
  private func read(_ index: Int, _ depth: Int) -> Value {
    guard depth < 16, offsets.indices.contains(index), bytes.indices.contains(offsets[index]) else { return .null }
    var at = offsets[index]
    let kind = bytes[at] >> 4, low = Int(bytes[at] & 15)
    at += 1
    func length() -> Int {
      guard low == 15, at < bytes.count else { return low }
      let size = 1 << Int(bytes[at] & 15), n = number(at + 1, size)
      at += 1 + size
      return n
    }
    switch kind {
    case 0: return low == 8 ? .flag(false) : low == 9 ? .flag(true) : .null
    case 1: return .int(number(at, 1 << low))
    case 2: return .real(low == 2 ? Double(Float(bitPattern: UInt32(truncatingIfNeeded: number(at, 4)))) : Double(bitPattern: UInt64(bitPattern: Int64(number(at, 8)))))
    case 4: let n = length(); return at + n <= bytes.count ? .data(Array(bytes[at..<at + n])) : .null
    case 5: let n = length(); return at + n <= bytes.count ? .string(String(decoding: bytes[at..<at + n], as: UTF8.self)) : .null
    case 6: let n = length(); return at + 2 * n <= bytes.count ? .string(String(decoding: (0..<n).map { UInt16(number(at + 2 * $0, 2)) }, as: UTF16.self)) : .null
    case 8: return .ref(number(at, low + 1))
    case 10: let n = length(); return n < bytes.count ? .list((0..<n).map { read(number(at + $0 * width, width), depth + 1) }) : .null
    case 13:
      let n = length()
      guard n < bytes.count else { return .null }
      var map: [String: Value] = [:]
      for i in 0..<n { if case .string(let key) = read(number(at + i * width, width), depth + 1) { map[key] = read(number(at + (n + i) * width, width), depth + 1) } }
      return .map(map)
    default: return .null
    }
  }
  private func resolved(_ value: Value) -> Value { if case .ref(let i) = value { return objects.indices.contains(i) ? objects[i] : .null }; return value }
  private func object(_ value: Value) -> Object? { if case .map(let map) = resolved(value) { return Object(archive: self, map: map) }; return nil }
  private func plain(_ value: Value) -> Any {
    switch resolved(value) {
    case .null, .ref: return NSNull()
    case .flag(let f): return f
    case .int(let i): return i
    case .real(let r): return r
    case .string(let s): return s
    case .data(let d): return Data(d)
    case .list(let l): return l.map(plain)
    case .map(let map):
      let object = Object(archive: self, map: map)
      if object.className.hasSuffix("Color") { return Self.color(object) ?? UIColor.white }
      if object.className.contains("Dictionary") { return object.dictionary }
      if object.className.contains("Array") { return object.plain }
      return object.string("NS.string") ?? NSNull()
    }
  }

  // MARK: Making nodes

  @MainActor static func load(_ name: String, as wanted: SKNode.Type? = nil) -> SKNode? {
    let base = name.hasSuffix(".sks") ? String(name.dropLast(4)) : name
    guard let url = Bundle.main.url(forResource: base, withExtension: "sks"), let data = try? Data(contentsOf: url), let archive = SceneArchive(data) else { return nil }
    return (archive.top["root"] ?? archive.top["_root"]).flatMap { archive.object($0) }.flatMap { file in
      let made = node(file)
      // Files made without a class of the app still give one to the app's `GameScene(fileNamed:)`.
      guard let wanted, made.map({ !$0.isKind(of: wanted) }) ?? true, let other = wanted.init(coder: NoCoder()) else { return made }
      other.read(file)
      return other
    }
  }
  @MainActor static func node(_ file: Object) -> SKNode? {
    let custom = file.object("_info")?.dictionary["_PB_previewSKNodeCustomClassName"] as? String
    let node: SKNode?
    if let type = custom.flatMap({ $0.isEmpty ? nil : self.type($0) }) { node = type.init(coder: NoCoder()) }
    else {
      node = switch file.className {
      case "SKScene": SKScene(size: .zero)
      case "SKSpriteNode": SKSpriteNode()
      case "SKLabelNode": SKLabelNode()
      case "SKShapeNode": SKShapeNode()
      case "SKEmitterNode": SKEmitterNode()
      case "SKCameraNode": SKCameraNode()
      case "SKEffectNode": SKEffectNode()
      case "SKCropNode": SKCropNode()
      case "SKLightNode": SKLightNode()
      case "SKAudioNode": SKAudioNode()
      case "SKReferenceNode": SKReferenceNode()
      default: SKNode()
      }
    }
    node?.read(file)
    return node
  }
  /// A class of the app, by the name that the scene editor stored, with or without the module.
  @MainActor private static func type(_ name: String) -> SKNode.Type? {
    let app = (Bundle.main.infoDictionary?["CFBundleExecutable"] as? String ?? ProcessInfo.processInfo.processName)
    let module = String(app.map { $0.isLetter || $0.isNumber || $0 == "_" ? $0 : "_" })
    for name in [module + "." + name, name] { if let type = NSClassFromString(name) as? SKNode.Type { return type } }
    return nil
  }
  @MainActor static func texture(_ file: Object) -> SKTexture? {
    guard let name = file.string("_imgName") else { return nil }
    let texture = SKTexture(imageNamed: name)
    if texture.image != nil { return texture }
    // The editor's own spark isn't in the app. Ours is a soft round dot of the same size.
    return name.lowercased().contains("spark") || name.lowercased().contains("bokeh") ? softDot : texture
  }
  nonisolated(unsafe) static let softDot: SKTexture = {
    var bytes = [UInt8](repeating: 0, count: 64 * 64 * 4)
    for y in 0..<64 { for x in 0..<64 {
      let far = min(hypot(Double(x) - 31.5, Double(y) - 31.5) / 31.5, 1), a = UInt8(255 * pow(1 - far, 2))
      for c in 0..<4 { bytes[(y * 64 + x) * 4 + c] = a }
    } }
    return SKTexture(SKTexture.picture(bytes, 64, 64), points: CGSize(width: 64, height: 64))
  }()
  static func color(_ file: Object) -> UIColor? {
    func numbers(_ bytes: [UInt8]?) -> [Double] { bytes.map { String(decoding: $0, as: UTF8.self).split { $0 == " " || $0 == "\0" }.compactMap { Double($0) } } ?? [] }
    if let r = file.number("UIRed"), let g = file.number("UIGreen"), let b = file.number("UIBlue") { return UIColor(red: r, green: g, blue: b, alpha: file.number("UIAlpha") ?? 1) }
    if let w = file.number("UIWhite") { return UIColor(white: w, alpha: file.number("UIAlpha") ?? 1) }
    let c = numbers(file.bytes)
    if c.count >= 3 { return UIColor(red: c[0], green: c[1], blue: c[2], alpha: c.count > 3 ? c[3] : 1) }
    let w = numbers(file.white)
    return w.first.map { UIColor(white: $0, alpha: w.count > 1 ? w[1] : 1) }
  }
}
/// Handed to `init(coder:)` of the app's scenes. It holds nothing: the properties are set afterwards.
private final class NoCoder: NSCoder {
  override var allowsKeyedCoding: Bool { true }
  override func containsValue(forKey key: String) -> Bool { false }
}
