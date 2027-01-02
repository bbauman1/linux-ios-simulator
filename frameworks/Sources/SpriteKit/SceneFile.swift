import CoreGraphics
import UIKit

extension SceneArchive {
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
}
// Older games read their files with an NSKeyedUnarchiver, as Xcode's first templates did. Foundation can't decode what is in such a file, so the first
// node takes the file's data out of the unarchiver and reads all of it here.
extension SceneArchive {
  @MainActor static func root(of coder: NSCoder) -> Object? {
    guard coder is NSKeyedUnarchiver, let data = data(of: coder), let archive = SceneArchive(data) else { return nil }
    return (archive.top["root"] ?? archive.top["_root"]).flatMap { archive.object($0) }.flatMap { $0.className.hasPrefix("SK") || $0.string("_name") != nil || $0.object("_children") != nil ? $0 : nil }
  }
  private static func data(of coder: NSCoder) -> Data? {
#if SIM_OBJC_RUNTIME
    return coder.value(forKey: "_archive").flatMap { try? PropertyListSerialization.data(fromPropertyList: $0, format: .binary, options: 0) }
#else
    var mirror: Mirror? = Mirror(reflecting: coder)
    while let m = mirror {
      if let stream = m.children.first(where: { $0.label == "_stream" }) { return Mirror(reflecting: stream.value).children.first?.value as? Data }
      mirror = m.superclassMirror
    }
    return nil
#endif
  }
}
/// Files name the classes without their module.
@used @section(".init_array") private let names: @convention(c) () -> Void = {
  let all: [SKNode.Type] = [SKNode.self, SKScene.self, SKSpriteNode.self, SKLabelNode.self, SKShapeNode.self, SKEmitterNode.self, SKCameraNode.self, SKEffectNode.self, SKCropNode.self, SKLightNode.self, SKAudioNode.self, SKReferenceNode.self]
  for type in all { NSKeyedUnarchiver.setClass(type, forClassName: "\(type)") }
}
/// Handed to `init(coder:)` of the app's scenes. It holds nothing: the properties are set afterwards.
private final class NoCoder: NSCoder {
  override var allowsKeyedCoding: Bool { true }
  override func containsValue(forKey key: String) -> Bool { false }
}
