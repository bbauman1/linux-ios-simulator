import CoreGraphics
import UIKit

public enum SKTileDefinitionRotation: UInt, Sendable { case rotation0 = 0, rotation90, rotation180, rotation270 }
public enum SKTileSetType: UInt, Sendable { case grid = 0, isometric, hexagonalFlat, hexagonalPointy }

/// The sides and corners where a tile has neighbors of its own kind
public struct SKTileAdjacencyMask: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let adjacencyUp = Self(rawValue: 1), adjacencyUpperRight = Self(rawValue: 2), adjacencyRight = Self(rawValue: 4), adjacencyLowerRight = Self(rawValue: 8)
  public static let adjacencyDown = Self(rawValue: 16), adjacencyLowerLeft = Self(rawValue: 32), adjacencyLeft = Self(rawValue: 64), adjacencyUpperLeft = Self(rawValue: 128)
  public static let adjacencyAll = Self(rawValue: 255)
  // The upper edge of a field has neighbors on every side but the upper one, and so on.
  public static let adjacencyUpEdge = Self(rawValue: 124), adjacencyUpperRightEdge = Self(rawValue: 112), adjacencyRightEdge = Self(rawValue: 241), adjacencyLowerRightEdge = Self(rawValue: 193)
  public static let adjacencyDownEdge = Self(rawValue: 199), adjacencyLowerLeftEdge = Self(rawValue: 7), adjacencyLeftEdge = Self(rawValue: 31), adjacencyUpperLeftEdge = Self(rawValue: 28)
  public static let adjacencyUpperRightCorner = Self(rawValue: 223), adjacencyLowerRightCorner = Self(rawValue: 127), adjacencyLowerLeftCorner = Self(rawValue: 253), adjacencyUpperLeftCorner = Self(rawValue: 247)
  public static let hexFlatAdjacencyUp = Self(rawValue: 1), hexFlatAdjacencyUpperRight = Self(rawValue: 2), hexFlatAdjacencyLowerRight = Self(rawValue: 4), hexFlatAdjacencyDown = Self(rawValue: 8)
  public static let hexFlatAdjacencyLowerLeft = Self(rawValue: 16), hexFlatAdjacencyUpperLeft = Self(rawValue: 32), hexFlatAdjacencyAll = Self(rawValue: 63)
  public static let hexPointyAdjacencyUpperLeft = Self(rawValue: 1), hexPointyAdjacencyUpperRight = Self(rawValue: 2), hexPointyAdjacencyRight = Self(rawValue: 4), hexPointyAdjacencyLowerRight = Self(rawValue: 8)
  public static let hexPointyAdjacencyLowerLeft = Self(rawValue: 16), hexPointyAdjacencyLeft = Self(rawValue: 32), hexPointyAdjacencyAdd = Self(rawValue: 63)
}

/// One picture, or a few in turn, that a tile map can repeat
open class SKTileDefinition: NSObject, NSCopying {
  open var textures: [SKTexture], normalTextures: [SKTexture] = []
  open var userData: NSMutableDictionary?, name: String?
  open var size: CGSize, timePerFrame: CGFloat = 0, placementWeight = 1
  open var rotation = SKTileDefinitionRotation.rotation0, flipVertically = false, flipHorizontally = false
  public override init() { textures = []; size = .zero }
  public init(texture: SKTexture) { textures = [texture]; size = texture.size() }
  public init(texture: SKTexture, size: CGSize) { textures = [texture]; self.size = size }
  public init(texture: SKTexture, normalTexture: SKTexture, size: CGSize) { textures = [texture]; normalTextures = [normalTexture]; self.size = size }
  public init(textures: [SKTexture], size: CGSize, timePerFrame: CGFloat) { self.textures = textures; self.size = size; self.timePerFrame = timePerFrame }
  public init(textures: [SKTexture], normalTextures: [SKTexture], size: CGSize, timePerFrame: CGFloat) {
    self.textures = textures; self.normalTextures = normalTextures; self.size = size; self.timePerFrame = timePerFrame
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = SKTileDefinition(textures: textures, normalTextures: normalTextures, size: size, timePerFrame: timePerFrame)
    (copy.name, copy.placementWeight, copy.rotation, copy.flipVertically, copy.flipHorizontally) = (name, placementWeight, rotation, flipVertically, flipHorizontally)
    copy.userData = userData.map { $0.mutableCopy() as! NSMutableDictionary }
    return copy
  }
  func texture(at time: TimeInterval) -> SKTexture? {
    textures.count > 1 && timePerFrame > 0 ? textures[Int(max(time, 0) / TimeInterval(timePerFrame)) % textures.count] : textures.first
  }
}

/// Which pictures fit where
open class SKTileGroupRule: NSObject, NSCopying {
  open var adjacency: SKTileAdjacencyMask, tileDefinitions: [SKTileDefinition], name: String?
  public init(adjacency: SKTileAdjacencyMask, tileDefinitions: [SKTileDefinition]) { (self.adjacency, self.tileDefinitions) = (adjacency, tileDefinitions) }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKTileGroupRule(adjacency: adjacency, tileDefinitions: tileDefinitions); copy.name = name; return copy }
  /// One of them by chance, the heavier the likelier
  func pick() -> SKTileDefinition? {
    let all = tileDefinitions.reduce(0) { $0 + max($1.placementWeight, 0) }
    guard all > 0 else { return tileDefinitions.first }
    var left = Int.random(in: 0..<all)
    return tileDefinitions.first { left -= max($0.placementWeight, 0); return left < 0 }
  }
}

/// A kind of ground, such as grass with its edges
open class SKTileGroup: NSObject, NSCopying {
  open var rules: [SKTileGroupRule], name: String?
  public override init() { rules = [] }
  public init(rules: [SKTileGroupRule]) { self.rules = rules }
  public init(tileDefinition: SKTileDefinition) { rules = [SKTileGroupRule(adjacency: .adjacencyAll, tileDefinitions: [tileDefinition])] }
  /// Clears the tiles where it is put.
  open class func empty() -> SKTileGroup { SKTileGroup() }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = SKTileGroup(rules: rules); copy.name = name; return copy }
  /// The rule for a tile with these neighbors of its group. A group with one rule shows it everywhere.
  /// The one for exactly these neighbors. A group with a single rule doesn't care.
  func rule(_ near: SKTileAdjacencyMask) -> SKTileGroupRule? { rules.count < 2 ? rules.first : rules.first { $0.adjacency == near } }
}

open class SKTileSet: NSObject, NSCopying {
  open var tileGroups: [SKTileGroup], name: String?, type = SKTileSetType.grid
  open var defaultTileGroup: SKTileGroup?, defaultTileSize = CGSize.zero
  public override init() { tileGroups = [] }
  public init(tileGroups: [SKTileGroup]) { self.tileGroups = tileGroups; super.init(); defaultTileSize = first }
  public init(tileGroups: [SKTileGroup], tileSetType type: SKTileSetType) { self.tileGroups = tileGroups; self.type = type; super.init(); defaultTileSize = first }
  public convenience init?(named name: String) {
    // A file can hold several sets, each with its own name.
    guard let file = Self.files[name] ?? Self.sets(Bundle.main.url(forResource: name.hasSuffix(".sks") ? String(name.dropLast(4)) : name, withExtension: "sks")).first else { return nil }
    self.init(file)
  }
  public convenience init?(from url: URL) { guard let file = Self.sets(url).first else { return nil }; self.init(file) }
  public convenience init?(fromURL url: URL) { self.init(from: url) }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = SKTileSet(tileGroups: tileGroups, tileSetType: type); (copy.name, copy.defaultTileGroup, copy.defaultTileSize) = (name, defaultTileGroup, defaultTileSize); return copy
  }
  private var first: CGSize { tileGroups.first?.rules.first?.tileDefinitions.first?.size ?? .zero }

  // MARK: Files

  private static func sets(_ url: URL?) -> [SceneArchive.Object] {
    guard let url, let data = try? Data(contentsOf: url), let archive = SceneArchive(data), let root = (archive.top["root"] ?? archive.top["_root"]).flatMap({ archive.object($0) }) else { return [] }
    return root.className == "SKTileSet" ? [root] : root.array.filter { $0.className == "SKTileSet" }
  }
  nonisolated(unsafe) private static let files: [String: SceneArchive.Object] = {
    var all: [String: SceneArchive.Object] = [:]
    for case let path as String in FileManager.default.enumerator(atPath: Bundle.main.bundlePath) ?? .init() where path.hasSuffix(".sks") {
      for set in sets(URL(fileURLWithPath: Bundle.main.bundlePath + "/" + path)) { if let name = set.string("_name"), all[name] == nil { all[name] = set } }
    }
    return all
  }()
  convenience init(_ file: SceneArchive.Object) {
    func numbered<T>(_ key: String, _ file: SceneArchive.Object, _ make: (SceneArchive.Object) -> T) -> [T] { file.object(key)?.array.map(make) ?? [] }
    let groups = numbered("_groups", file) { g in
      let group = SKTileGroup(rules: numbered("_rules", g) { r in
        let rule = SKTileGroupRule(adjacency: .init(rawValue: UInt(r.number("_adjacency") ?? 255)), tileDefinitions: numbered("_tileDefinitions", r) { d in
          let tile = SKTileDefinition(textures: numbered("_textures", d) { SceneArchive.texture($0) ?? SKTexture() }, normalTextures: [],
                                      size: CGSize(width: d.number("_width") ?? 0, height: d.number("_height") ?? 0), timePerFrame: d.number("_timePerFrame") ?? 0)
          tile.name = d.string("_name"); tile.placementWeight = Int(d.number("_placementWeight") ?? 1)
          // Not documented: the lowest bits are taken as quarter turns, the next two as the flips.
          let turn = UInt(d.number("_orientation") ?? 0)
          tile.rotation = .init(rawValue: turn & 3) ?? .rotation0; tile.flipVertically = turn & 4 != 0; tile.flipHorizontally = turn & 8 != 0
          if let data = d.object("_userData")?.dictionary { tile.userData = NSMutableDictionary(); for (key, value) in data { tile.userData?[key] = value } }
          return tile
        })
        rule.name = r.string("_name"); return rule
      })
      group.name = g.string("_name"); return group
    }
    self.init(tileGroups: groups, tileSetType: file.number("_type").flatMap { SKTileSetType(rawValue: UInt($0)) } ?? .grid)
    name = file.string("_name")
    if let w = file.number("_defaultTileSize.width"), let h = file.number("_defaultTileSize.height"), w > 0, h > 0 { defaultTileSize = CGSize(width: w, height: h) }
    if let some = file.object("_defaultTileGroup")?.string("_name") { defaultTileGroup = groups.first { $0.name == some } }
  }
}

/// A field of tiles in one node
@preconcurrency @MainActor open class SKTileMapNode: SKNode {
  private struct Cell { var group: SKTileGroup, tile: SKTileDefinition? }
  /// By rows, the lowest first
  private var cells: [Cell?] = [], isLighting = false
  open var numberOfColumns = 0 { didSet { resize(oldValue, numberOfRows) } }
  open var numberOfRows = 0 { didSet { resize(numberOfColumns, oldValue) } }
  open var tileSize = CGSize.zero, tileSet = SKTileSet()
  open var color = UIColor.white, colorBlendFactor: CGFloat = 0, blendMode = SKBlendMode.alpha
  open var anchorPoint = CGPoint(x: 0.5, y: 0.5), shader: SKShader?, lightingBitMask: UInt32 = 0
  /// Chooses each tile's picture by its neighbors, and theirs again when it changes
  /// Switching it on fits all tiles at once.
  open var enableAutomapping = true { didSet { if enableAutomapping, !oldValue { _simFit() } } }

  @preconcurrency @MainActor public override init() { super.init() }
  public init(tileSet: SKTileSet, columns: Int, rows: Int, tileSize: CGSize) {
    super.init(); self.tileSet = tileSet; self.tileSize = tileSize; numberOfColumns = max(columns, 0); numberOfRows = max(rows, 0); resize(0, 0)
  }
  public convenience init(tileSet: SKTileSet, columns: Int, rows: Int, tileSize: CGSize, fillWith tileGroup: SKTileGroup) {
    self.init(tileSet: tileSet, columns: columns, rows: rows, tileSize: tileSize); fill(with: tileGroup)
  }
  public convenience init(tileSet: SKTileSet, columns: Int, rows: Int, tileSize: CGSize, tileGroupLayout: [SKTileGroup]) {
    self.init(tileSet: tileSet, columns: columns, rows: rows, tileSize: tileSize)
    place { tileGroupLayout.indices.contains($1 * self.numberOfColumns + $0) ? tileGroupLayout[$1 * self.numberOfColumns + $0] : nil }
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  private func resize(_ columns: Int, _ rows: Int) {
    var new = [Cell?](repeating: nil, count: max(numberOfColumns, 0) * max(numberOfRows, 0))
    for r in 0..<min(max(rows, 0), max(numberOfRows, 0)) { for c in 0..<min(max(columns, 0), max(numberOfColumns, 0)) where r * columns + c < cells.count { new[r * numberOfColumns + c] = cells[r * columns + c] } }
    cells = new
  }
  override func read(_ file: SceneArchive.Object) {
    super.read(file)
    numberOfColumns = Int(file.number("_currentColumns") ?? 0); numberOfRows = Int(file.number("_currentRows") ?? 0)
    tileSize = CGSize(width: file.number("_tileWidth") ?? 0, height: file.number("_tileHeight") ?? 0)
    anchorPoint = file.point("_anchorPoint") ?? anchorPoint; enableAutomapping = file.flag("_enableAutomapping") ?? true
    color = uiColor(file.color("_baseColor") ?? RGBA(1, 1, 1, 1)); colorBlendFactor = file.number("_colorMix") ?? 0
    blendMode = file.number("_blendMode").flatMap { SKBlendMode(rawValue: Int($0)) } ?? .alpha; lightingBitMask = UInt32(file.number("_lightingBitMask") ?? 0)
    if let set = file.object("_tileSet") { tileSet = SKTileSet(set) } else if let name = file.string("_tileSetName") {
      if let set = SKTileSet(named: name) { tileSet = set } else { NSLog("%@", "tapsim: SpriteKit: there is no tile set named \(name) in the app.") }
    }
    // Two numbers for each tile: its place among all pictures of the set, and its group's place.
    let raw: [UInt8] = switch file.value("_rawTiles") { case .data(let d): d; default: if case .data(let d)? = file.object("_rawTiles")?.value("NS.data") { d } else { [] } }
    let tiles = tileSet.tileGroups.flatMap { $0.rules.flatMap(\.tileDefinitions) }
    for i in 0..<min(cells.count, raw.count / 4) {
      let tile = Int(raw[4 * i]) | Int(raw[4 * i + 1]) << 8, group = Int(raw[4 * i + 2]) | Int(raw[4 * i + 3]) << 8
      if tiles.indices.contains(tile), tileSet.tileGroups.indices.contains(group) { cells[i] = Cell(group: tileSet.tileGroups[group], tile: tiles[tile]) }
    }
  }
  override func blank() -> SKNode { SKTileMapNode() }
  override func take(_ other: SKNode) {
    super.take(other)
    guard let other = other as? SKTileMapNode else { return }
    (numberOfColumns, numberOfRows, tileSize, tileSet, cells) = (other.numberOfColumns, other.numberOfRows, other.tileSize, other.tileSet, other.cells)
    (color, colorBlendFactor, blendMode, anchorPoint) = (other.color, other.colorBlendFactor, other.blendMode, other.anchorPoint)
    (shader, lightingBitMask, enableAutomapping) = (other.shader, other.lightingBitMask, other.enableAutomapping)
  }

  // MARK: Tiles

  private func index(_ column: Int, _ row: Int) -> Int? { column >= 0 && row >= 0 && column < numberOfColumns && row < numberOfRows ? row * numberOfColumns + column : nil }
  open func tileDefinition(atColumn column: Int, row: Int) -> SKTileDefinition? { index(column, row).flatMap { cells[$0]?.tile } }
  open func tileGroup(atColumn column: Int, row: Int) -> SKTileGroup? { index(column, row).flatMap { cells[$0]?.group } }
  open func fill(with tileGroup: SKTileGroup?) { place { _, _ in tileGroup } }
  open func setTileGroup(_ tileGroup: SKTileGroup?, forColumn column: Int, row: Int) {
    guard let i = index(column, row) else { return }
    guard enableAutomapping else { return cells[i] = tileGroup.flatMap(usual) }
    // A tile without a rule for its neighbors gets neighbors, so a single one becomes a field of three by three.
    cells[i] = tileGroup.map { Cell(group: $0, tile: nil) }
    if let tileGroup, tileGroup.rule(near(column, row, tileGroup)) == nil {
      for n in neighbors(column, row) { if let at = index(n.column, n.row) { cells[at] = Cell(group: tileGroup, tile: nil) } }
    }
    fit([(column, row)] + neighbors(column, row).map { ($0.column, $0.row) }, keep: i)
  }
  /// The definition counts only without automapping.
  open func setTileGroup(_ tileGroup: SKTileGroup, andTileDefinition tileDefinition: SKTileDefinition, forColumn column: Int, row: Int) {
    if enableAutomapping { return setTileGroup(tileGroup, forColumn: column, row: row) }
    if let i = index(column, row) { cells[i] = Cell(group: tileGroup, tile: tileDefinition) }
  }
  private func place(_ group: (Int, Int) -> SKTileGroup?) {
    for r in 0..<numberOfRows { for c in 0..<numberOfColumns { cells[r * numberOfColumns + c] = group(c, r).flatMap(usual) } }
    if enableAutomapping { _simFit() }
  }
  private func usual(_ group: SKTileGroup) -> Cell? { (group.rules.first { $0.adjacency == .adjacencyAll } ?? group.rules.first)?.pick().map { Cell(group: group, tile: $0) } }
  public func _simFit() { fit((0..<numberOfRows).flatMap { r in (0..<numberOfColumns).map { ($0, r) } }) }
  /// Gives tiles the picture that their neighbors ask for. One without a fitting rule becomes the set's default tile.
  /// The sides on which the same group lies. Beyond the map's edge it goes on.
  private func near(_ c: Int, _ r: Int, _ group: SKTileGroup) -> SKTileAdjacencyMask {
    var near: SKTileAdjacencyMask = []
    for n in neighbors(c, r) { if index(n.column, n.row).map({ cells[$0]?.group === group }) ?? true { near.insert(n.side) } }
    if tileSet.type == .grid || tileSet.type == .isometric {
      // A corner counts only between two sides.
      for (corner, a, b) in [(SKTileAdjacencyMask.adjacencyUpperRight, SKTileAdjacencyMask.adjacencyUp, SKTileAdjacencyMask.adjacencyRight), (.adjacencyLowerRight, .adjacencyDown, .adjacencyRight),
                             (.adjacencyLowerLeft, .adjacencyDown, .adjacencyLeft), (.adjacencyUpperLeft, .adjacencyUp, .adjacencyLeft)] where !near.contains([a, b]) { near.remove(corner) }
    }
    return near
  }
  /// Gives each tile the picture for its neighbors, and goes on to theirs where that changes something. One without a rule goes away,
  /// except for the tile that was just set (`keep`), which stays without a picture. Measured step by step on Apple's simulator.
  private func fit(_ places: [(Int, Int)], keep: Int? = nil) {
    var work = places, at = 0, waiting = Set(places.compactMap { index($0.0, $0.1) }), left = 64 * max(cells.count, 64)
    while at < work.count, left > 0 {
      let (c, r) = work[at]; at += 1; left -= 1
      guard let i = index(c, r) else { continue }
      waiting.remove(i)
      guard let cell = cells[i] else { continue }
      if let rule = cell.group.rule(near(c, r, cell.group)) {
        if let tile = cell.tile, rule.tileDefinitions.contains(where: { $0 === tile }) { continue }
        cells[i] = Cell(group: cell.group, tile: rule.pick())
      } else if i == keep {
        if cell.tile == nil { continue }
        cells[i] = Cell(group: cell.group, tile: nil)
      } else {
        cells[i] = tileSet.defaultTileGroup.flatMap(usual)
        if cells[i]?.group === cell.group { continue }
      }
      for n in neighbors(c, r) { if let next = index(n.column, n.row), waiting.insert(next).inserted { work.append((n.column, n.row)) } }
    }
  }
  private func neighbors(_ c: Int, _ r: Int) -> [(side: SKTileAdjacencyMask, column: Int, row: Int)] {
    switch tileSet.type {
    case .grid, .isometric:
      return [(.adjacencyUp, c, r + 1), (.adjacencyUpperRight, c + 1, r + 1), (.adjacencyRight, c + 1, r), (.adjacencyLowerRight, c + 1, r - 1),
              (.adjacencyDown, c, r - 1), (.adjacencyLowerLeft, c - 1, r - 1), (.adjacencyLeft, c - 1, r), (.adjacencyUpperLeft, c - 1, r + 1)]
    case .hexagonalFlat:
      let up = r + (c & 1), down = up - 1
      return [(.hexFlatAdjacencyUp, c, r + 1), (.hexFlatAdjacencyUpperRight, c + 1, up), (.hexFlatAdjacencyLowerRight, c + 1, down),
              (.hexFlatAdjacencyDown, c, r - 1), (.hexFlatAdjacencyLowerLeft, c - 1, down), (.hexFlatAdjacencyUpperLeft, c - 1, up)]
    case .hexagonalPointy:
      let right = c + (r & 1), left = right - 1
      return [(.hexPointyAdjacencyUpperLeft, left, r + 1), (.hexPointyAdjacencyUpperRight, right, r + 1), (.hexPointyAdjacencyRight, c + 1, r),
              (.hexPointyAdjacencyLowerRight, right, r - 1), (.hexPointyAdjacencyLowerLeft, left, r - 1), (.hexPointyAdjacencyLeft, c - 1, r)]
    }
  }

  // MARK: Places

  /// Hexagons are always regular: flat ones take their size from the width, pointy ones from the height.
  private var cellSize: CGSize {
    let w = tileSize.width, h = tileSize.height, k = CGFloat(3).squareRoot() / 2
    return switch tileSet.type { case .grid, .isometric: tileSize; case .hexagonalFlat: CGSize(width: w, height: w * k); case .hexagonalPointy: CGSize(width: h * k, height: h) }
  }
  open var mapSize: CGSize {
    let c = CGFloat(numberOfColumns), r = CGFloat(numberOfRows), w = cellSize.width, h = cellSize.height
    guard c > 0, r > 0 else { return .zero }
    return switch tileSet.type {
    case .grid: CGSize(width: c * w, height: r * h)
    case .isometric: CGSize(width: (c + r) * w / 2, height: (c + r) * h / 2)
    // Measured: with an odd number of columns or rows one and a half tiles are missing, even if nothing is left.
    case .hexagonalFlat: CGSize(width: (c * 3 + 1) * w / 4 - CGFloat(numberOfColumns % 2) * w * 1.5, height: (r + 0.5) * h)
    case .hexagonalPointy: CGSize(width: (c + 0.5) * w, height: (r * 3 + 1) * h / 4 - CGFloat(numberOfRows % 2) * h * 1.5)
    }
  }
  open func centerOfTile(atColumn column: Int, row: Int) -> CGPoint {
    let c = CGFloat(column), r = CGFloat(row), w = cellSize.width, h = cellSize.height, all = mapSize
    let p = switch tileSet.type {
    case .grid: CGPoint(x: (c + 0.5) * w, y: (r + 0.5) * h)
    // Columns go down to the right, rows up to the right.
    case .isometric: CGPoint(x: (c + r + 1) * w / 2, y: (r - c + CGFloat(numberOfColumns)) * h / 2)
    case .hexagonalFlat: CGPoint(x: (c * 0.75 + 0.5) * w, y: (r + 0.5 + CGFloat(column % 2) / 2) * h)
    case .hexagonalPointy: CGPoint(x: (c + 0.5 + CGFloat(row % 2) / 2) * w, y: (r * 0.75 + 0.5) * h)
    }
    return CGPoint(x: p.x - anchorPoint.x * all.width, y: p.y - anchorPoint.y * all.height)
  }
  open func tileColumnIndex(fromPosition position: CGPoint) -> Int { tile(at: position).column }
  open func tileRowIndex(fromPosition position: CGPoint) -> Int { tile(at: position).row }
  /// Also beyond the map's edge, where the numbers go on
  private func tile(at p: CGPoint) -> (column: Int, row: Int) {
    guard tileSize.width > 0, tileSize.height > 0 else { return (0, 0) }
    let cell = cellSize, x = (p.x + anchorPoint.x * mapSize.width) / cell.width, y = (p.y + anchorPoint.y * mapSize.height) / cell.height
    switch tileSet.type {
    // Never below 0, but there is no upper limit.
    case .grid: return (max(Int(x.rounded(.down)), 0), max(Int(y.rounded(.down)), 0))
    case .isometric:
      let n = CGFloat(numberOfColumns) / 2
      return (max(Int((x - y + n).rounded(.down)), 0), max(Int((x + y - n).rounded(.down)), 0))
    case .hexagonalFlat, .hexagonalPointy:
      // The nearest center
      let c = Int((tileSet.type == .hexagonalFlat ? x / 0.75 : x).rounded(.down)), r = Int((tileSet.type == .hexagonalFlat ? y : y / 0.75).rounded(.down))
      var best = (column: c, row: r), least = CGFloat.infinity
      for i in c - 1...c + 1 { for j in r - 1...r + 1 {
        let q = centerOfTile(atColumn: i, row: j), far = hypot(p.x - q.x, p.y - q.y)
        if far < least { (best, least) = ((i, j), far) }
      } }
      return best
    }
  }

  // MARK: Drawing

  override var contentBounds: CGRect { let s = mapSize; return s == .zero ? .null : CGRect(x: -anchorPoint.x * s.width, y: -anchorPoint.y * s.height, width: s.width, height: s.height) }
  override func draw(_ context: CGContext, alpha: CGFloat) {
    guard !cells.isEmpty, tileSize.width > 0, tileSize.height > 0 else { return }
    let lamps = isLighting ? [] : Lighting.lamps(lightingBitMask)
    if !lamps.isEmpty {
      // All tiles as one picture, which is lit
      isLighting = true; defer { isLighting = false }
      if Lighting.draw(self, lamps, context, alpha: alpha, blendMode) { return }
    }
    let seen = context.boundingBoxOfClipPath, c = rgba(color), f = Float(min(max(colorBlendFactor, 0), 1)), tint = SIMD3(1, 1, 1) * (1 - f) + SIMD3(c.x, c.y, c.z) * f
    let strength = 1 - f + c.w * f, time = scene?.elapsed ?? 0, t = context.ctm, straight = abs(t.b) < 1e-4 && abs(t.c) < 1e-4, back = t.inverted()
    context.setBlendMode(blendMode.cg); context.setAlpha(alpha * CGFloat(strength)); let cell = cellSize
    func tile(_ column: Int, _ row: Int) {
      guard let d = cells[row * numberOfColumns + column]?.tile, let texture = d.texture(at: time), texture.image != nil else { return }
      let at = centerOfTile(atColumn: column, row: row), size = d.size == .zero ? tileSize : d.size
      // A picture of another size than its tile begins at the tile's lower left corner.
      var box = CGRect(x: at.x - cell.width / 2, y: at.y - cell.height / 2, width: size.width, height: size.height)
      guard box.intersects(seen) else { return }
      // Edges between two pixels would let the background through.
      if straight {
        let r = box.applying(t), x = r.minX.rounded(), y = r.minY.rounded()
        box = CGRect(x: x, y: y, width: max(r.maxX.rounded() - x, 1), height: max(r.maxY.rounded() - y, 1)).applying(back)
      } else { let far = 0.25 / max(hypot(t.a, t.b), 0.001); box = box.insetBy(dx: -far, dy: -far) }
      let turned = d.rotation != .rotation0 || d.flipVertically || d.flipHorizontally
      if turned {
        context.saveGState(); context.translateBy(x: box.midX, y: box.midY)
        // First the turn, then the flips
        context.scaleBy(x: d.flipHorizontally ? -1 : 1, y: d.flipVertically ? -1 : 1); context.rotate(by: CGFloat(d.rotation.rawValue) * .pi / 2)
        let across = d.rotation.rawValue & 1 == 1, w = across ? box.height : box.width, h = across ? box.width : box.height
        box = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
      }
      defer { if turned { context.restoreGState() } }
      if let shader, ShaderPainter.draw(shader, self, texture: texture, mix: SIMD4(tint * strength, strength) * Float(alpha), in: box, context) { return }
      guard let image = texture.tinted(tint) else { return }
      context.interpolationQuality = texture.filteringMode == .nearest ? .none : .default
      context.draw(image, in: box)
    }
    var columns = 0..<numberOfColumns, rows = 0..<numberOfRows
    if tileSet.type == .grid, !seen.isInfinite, !seen.isNull {
      // Pictures can be larger than their tiles.
      let a = self.tile(at: CGPoint(x: seen.minX, y: seen.minY)), b = self.tile(at: CGPoint(x: seen.maxX, y: seen.maxY)), more = 2
      columns = columns.clamped(to: a.column - more..<max(b.column, a.column) + more + 1); rows = rows.clamped(to: a.row - more..<max(b.row, a.row) + more + 1)
    }
    // Where pictures reach over their tiles, the lower left ones lie on top. In other layouts that changes from run to run at Apple.
    for r in rows.reversed() { for c in tileSet.type == .grid ? Array(columns.reversed()) : Array(columns) { tile(c, r) } }
  }
  open var attributeValues: [String: SKAttributeValue] { get { attributes } set { attributes = newValue } }
  open func setValue(_ value: SKAttributeValue, forAttribute key: String) { attributes[key] = value }
  open func value(forAttributeNamed key: String) -> SKAttributeValue? { attributes[key] }
}
