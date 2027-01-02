import ModelIO
public enum SCNFogKind: Sendable { case linear }

open class SCNScene: NSObject {
  public let rootNode = SCNNode(), background = SCNMaterialProperty(), lightingEnvironment = SCNMaterialProperty()
  /// Light from all sides for physically based surfaces of a scene without surroundings of its own, for RealityKit: overall, and how much more from the right, above and the front
  public var _usualLight: SIMD4<Float>? { didSet { Changes.note() } }
  open var isPaused = false { didSet { Changes.note() } }
  open var wantsScreenSpaceReflection = false
  open var fogStartDistance: CGFloat = 0 { didSet { Changes.note() } }
  open var fogEndDistance: CGFloat = 0 { didSet { Changes.note() } }
  open var fogDensityExponent: CGFloat = 1 { didSet { Changes.note() } }
  open var fogColor: Any = UIColor.white { didSet { Changes.note() } }
  open private(set) lazy var physicsWorld = SCNPhysicsWorld(self)
  private var attributes: [String: Any] = [:]
  /// What a file's own identifiers stand for
  var identified: [String: NSObject] = [:]
  public override init() { super.init(); rootNode.owner = self }
  public required init?(coder: NSCoder) { nil }
  /// Reads .scn, .dae, .obj, .usdz, .usdc and .usda files.
  public convenience init?(named name: String) { self.init(named: name, inDirectory: nil, options: nil) }
  public convenience init?(named name: String, inDirectory directory: String?, options: [LoadingOption: Any]? = nil) {
    let full = (name as NSString).pathExtension.isEmpty ? name + ".scn" : name
    guard let path = Bundle.main.path(forResource: full, ofType: nil, inDirectory: directory) else { return nil }
    try? self.init(url: URL(fileURLWithPath: path))
  }
  public convenience init(url: URL, options: [LoadingOption: Any]? = nil) throws {
    if _USDStage.reads(url.pathExtension) { let file = USDScene(try _USDStage(url: url)); self.init(); file.fill(self, options: options); return }
    guard url.pathExtension.lowercased() == "obj" else {
      // Apple's own format also hides behind .dae: Xcode turns models into it and keeps their names.
      let data = try Data(contentsOf: url)
      if Collada.fits(data) { let file = try Collada(data, folder: url.deletingLastPathComponent(), name: url.deletingPathExtension().lastPathComponent); self.init(); file.fill(self, options: options); identified = file.entries; return }
      let file = try SceneFile(url); self.init(); file.fill(self); return
    }
    let geometry = try Model(url).geometry
    self.init(); let node = SCNNode(geometry: geometry); node.name = url.deletingPathExtension().lastPathComponent; rootNode.addChildNode(node)
  }
  public struct LoadingOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let createNormalsIfAbsent = Self(rawValue: "kSceneSourceCreateNormalsIfAbsent"), preserveOriginalTopology = Self(rawValue: "kSceneSourcePreserveOriginalTopology"), checkConsistency = Self(rawValue: "kSceneSourceCheckConsistency"), flattenScene = Self(rawValue: "kSceneSourceFlattenScene")
    public static let convertToYUp = Self(rawValue: "kSceneSourceConvertToYUpIfNeeded"), convertUnitsToMeters = Self(rawValue: "kSceneSourceConvertToUnit"), animationImportPolicy = Self(rawValue: "kSceneSourceAnimationLoadingMode"), assetDirectoryURLs = Self(rawValue: "kSceneSourceAssetDirectoryURLs")
  }
  public struct Attribute: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let startTime = Self(rawValue: "kSceneStartTimeAttributeKey"), endTime = Self(rawValue: "kSceneEndTimeAttributeKey"), frameRate = Self(rawValue: "kSceneFrameRateAttributeKey"), upAxis = Self(rawValue: "kSceneUpAxisAttributeKey")
  }
  open func attribute(forKey key: String) -> Any? { attributes[key] }
  open func setAttribute(_ value: Any?, forKey key: String) { attributes[key] = value }
}

/// A Wavefront .obj file with its .mtl file.
private struct Model {
  let geometry: SCNGeometry
  init(_ url: URL) throws {
    func lines(_ text: String) -> [[Substring]] { text.split(whereSeparator: \.isNewline).map { $0.split(whereSeparator: \.isWhitespace) }.filter { !$0.isEmpty } }
    var v: [SCNVector3] = [], n: [SCNVector3] = [], t: [CGPoint] = [], materials: [String: SCNMaterial] = [:]
    var points: [SCNVector3] = [], normals: [SCNVector3] = [], places: [CGPoint] = [], seen: [Substring: Int32] = [:], parts: [(String, [Int32])] = [("", [])]
    func f(_ line: [Substring], _ i: Int) -> Float { i < line.count ? Float(line[i]) ?? 0 : 0 }
    for line in lines(try String(contentsOf: url, encoding: .utf8)) {
      switch line[0] {
      case "v": v.append(SCNVector3(f(line, 1), f(line, 2), f(line, 3)))
      case "vn": n.append(SCNVector3(f(line, 1), f(line, 2), f(line, 3)))
      case "vt": t.append(CGPoint(x: Double(f(line, 1)), y: Double(1 - f(line, 2))))
      case "usemtl": let name = line.dropFirst().joined(separator: " "); parts.append((name, []))
      case "mtllib":
        let file = url.deletingLastPathComponent().appendingPathComponent(line.dropFirst().joined(separator: " ")); var now = SCNMaterial()
        for l in lines((try? String(contentsOf: file, encoding: .utf8)) ?? "") {
          func color() -> UIColor { UIColor(red: CGFloat(f(l, 1)), green: CGFloat(f(l, 2)), blue: CGFloat(f(l, 3)), alpha: 1) }
          switch l[0] {
          case "newmtl": now = SCNMaterial(); now.name = l.dropFirst().joined(separator: " "); materials[now.name!] = now
          case "Kd": if now.diffuse.color != nil { now.diffuse.contents = color() }
          case "Ks": now.specular.contents = color()
          case "Ke": now.emission.contents = color()
          case "d": now.transparency = CGFloat(f(l, 1))
          case "Ns": now.shininess = CGFloat(f(l, 1)) / 128
          case "map_Kd": now.diffuse.contents = url.deletingLastPathComponent().appendingPathComponent(l.dropFirst().joined(separator: " ")); now.diffuse.wrapS = .repeat; now.diffuse.wrapT = .repeat
          default: break
          }
        }
      case "f":
        let corners = line.dropFirst().map { word -> Int32 in
          if let i = seen[word] { return i }
          let p = word.split(separator: "/", omittingEmptySubsequences: false).map { Int($0) }
          func pick<T>(_ all: [T], _ i: Int) -> T? { guard i < p.count, let k = p[i] else { return nil }; let at = k > 0 ? k - 1 : all.count + k; return all.indices.contains(at) ? all[at] : nil }
          points.append(pick(v, 0) ?? SCNVector3()); places.append(pick(t, 1) ?? .zero); if let normal = pick(n, 2) { normals.append(normal) }
          // A negative number counts from here, so it means something else further on.
          let index = Int32(points.count - 1); if !word.contains("-") { seen[word] = index }; return index
        }
        if corners.count > 2 { for i in 1..<corners.count - 1 { parts[parts.count - 1].1 += [corners[0], corners[i], corners[i + 1]] } }
      default: break
      }
    }
    parts.removeAll { $0.1.isEmpty }
    guard !parts.isEmpty else { throw NSError(domain: "SCNKitErrorDomain", code: 2, userInfo: [NSLocalizedDescriptionKey: "The file has no faces."]) }
    var sources = [SCNGeometrySource(vertices: points), SCNGeometrySource(textureCoordinates: places)]
    if normals.count == points.count { sources.append(SCNGeometrySource(normals: normals)) }
    geometry = SCNGeometry(sources: sources, elements: parts.map { SCNGeometryElement(indices: $0.1, primitiveType: .triangles) })
    geometry.materials = parts.map { materials[$0.0] ?? SCNMaterial() }
  }
}
