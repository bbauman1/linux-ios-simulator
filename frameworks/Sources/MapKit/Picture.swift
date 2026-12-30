import _MapData
import CoreFoundation
import CoreGraphics
import CoreText
import Foundation
import UIKit

// Draws the map itself, on a thread of its own: one picture of the ground and the roads, and one of the names, so that shapes can lie between.

/// Everything that changes how the map looks.
@_spi(SwiftUI) public struct Scene: Hashable, Sendable {
  public var projection: Projection, pixels: CGFloat, dark = false, look = Look.standard, muted = false
  public var showsBuildings = true, showsNames = true, showsPlaces = true
  /// Of MKPointOfInterestCategory. Nil shows all of them.
  public var categories: Set<String>?, excluded: Set<String> = []
  /// Where an app's markers stand: names of the map leave them room.
  public var markers: [Marker] = []
  public struct Marker: Hashable, Sendable {
    private let x: Double, y: Double
    let box: CGRect
    public var at: SIMD2<Double> { SIMD2(x, y) }
    /// The box is around the place, in points.
    public init(_ place: CLLocationCoordinate2D, _ box: CGRect) { let p = MKMapPoint(place); x = p.x; y = p.y; self.box = box }
    public static func == (a: Self, b: Self) -> Bool { a.x == b.x && a.y == b.y && a.box == b.box }
    public func hash(into hasher: inout Hasher) { hasher.combine(x); hasher.combine(y) }
  }
  /// With more than these, they would leave no names, and take long.
  public static let mostMarkers = 500
  public enum Look: Sendable { case standard, imagery, hybrid }
  public init(projection: Projection, pixels: CGFloat) { self.projection = projection; self.pixels = pixels }
}
/// A place of the map itself.
@_spi(SwiftUI) public struct Spot: Hashable, Sendable {
  public enum Kind: Int, Sendable { case pointOfInterest, territory, physicalFeature }
  public let kind: Kind, name: String, category: String, latitude: Double, longitude: Double
  let box: CGRect
  public var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
  public var pointOfInterestCategory: MKPointOfInterestCategory? { category.isEmpty ? nil : .init(rawValue: "MKPOICategory" + category) }
  public var color: UInt32 { Glyphs.style[category]?.0 ?? 0x8A8D93 }
  public var symbol: String { Glyphs.style[category]?.1 ?? "mappin" }
}
@_spi(SwiftUI) public final class Picture: @unchecked Sendable {
  public let scene: Scene
  /// `scene.projection.size` large.
  public let ground: CGImage, names: CGImage?
  /// Both in one, if that was asked for: a screen draws it in half the time.
  public let whole: CGImage?
  /// Whether every tile was there.
  public let isComplete: Bool, failed: Bool, awaitsPlaces: Bool, credit: String
  /// The names that can be tapped, and where they were written.
  public let spots: [Spot]
  /// With an earlier picture, only what that one doesn't show is drawn.
  public static func draw(_ scene: Scene, after old: Picture? = nil, joined: Bool = false) -> Picture? { Painter(scene, after: old).picture(joined: joined) }
  init(scene: Scene, ground: CGImage, names: CGImage?, whole: CGImage?, isComplete: Bool, failed: Bool, awaitsPlaces: Bool, credit: String, spots: [Spot]) {
    self.spots = spots; self.scene = scene; self.ground = ground; self.names = names; self.whole = whole; self.isComplete = isComplete; self.failed = failed; self.awaitsPlaces = awaitsPlaces; self.credit = credit }
}

// MARK: Colors and sizes

private struct Palette {
  var water: UInt32, land: UInt32, areas: [Kind: UInt32], roads: [Kind: (fill: UInt32, edge: UInt32)], road: (fill: UInt32, edge: UInt32)
  var path: UInt32, rail: UInt32, border: UInt32, building: UInt32, buildingEdge: UInt32, wall: UInt32
  var text: UInt32, faint: UInt32, halo: UInt32, onWater: UInt32, onPark: UInt32, grid: UInt32

  static let light = Palette(
    water: 0xA6DBEE, land: 0xF8F5EC,
    areas: [.urban: 0xF1EDE3, .commercial: 0xFAF1DA, .industrial: 0xEEEBE4, .farmland: 0xF3F1DF, .grass: 0xE0EFCF, .wood: 0xD3E9C2, .park: 0xCBEAB6, .ice: 0xFCFDFE, .sand: 0xF6ECCD, .school: 0xF2EADB,
            .hospital: 0xF9E6E3, .airport: 0xE6E6EE, .cemetery: 0xD9E6CB, .pitch: 0xBDE3A6, .plaza: 0xF3EFE6],
    roads: [.motorway: (0xFFDD85, 0xE6BB56), .trunk: (0xFFE9AD, 0xE8C983)], road: (0xFFFFFF, 0xDCD6C8),
    path: 0xDDD0B2, rail: 0xBDBBB6, border: 0x9A97A0, building: 0xEFEADF, buildingEdge: 0xDDD6C7, wall: 0xDCD5C6,
    text: 0x3B3B40, faint: 0x77777D, halo: 0xFFFFFF, onWater: 0x3C87A8, onPark: 0x3F8043, grid: 0xE4E0D5)
  static let dark = Palette(
    water: 0x163A4F, land: 0x26292E,
    areas: [.urban: 0x2B2E33, .commercial: 0x34322E, .industrial: 0x2D2F33, .farmland: 0x2B2F2D, .grass: 0x28372D, .wood: 0x24382B, .park: 0x233F2D, .ice: 0x4A525A, .sand: 0x3A372D, .school: 0x33312F,
            .hospital: 0x3D2D30, .airport: 0x31343C, .cemetery: 0x2C3930, .pitch: 0x2A4A34, .plaza: 0x313439],
    roads: [.motorway: (0x7A6A41, 0x33312C), .trunk: (0x635A42, 0x302F2C)], road: (0x484D55, 0x202327),
    path: 0x55524A, rail: 0x565A61, border: 0x858A93, building: 0x33373D, buildingEdge: 0x40454C, wall: 0x2B2F34,
    text: 0xE8E8EB, faint: 0xA3A6AD, halo: 0x1C1E22, onWater: 0x7DB9D4, onPark: 0x8CC58E, grid: 0x33373D)
  /// Where there are no pictures from above, the ground only has their colors.
  static let imagery = Palette(
    water: 0x0E2B3F, land: 0x4A5340,
    areas: [.urban: 0x6A6A62, .commercial: 0x6E6D66, .industrial: 0x6C6B66, .farmland: 0x65683F, .grass: 0x566343, .wood: 0x2F4029, .park: 0x41552F, .ice: 0xE6EBEE, .sand: 0xB3A17C, .school: 0x68675C, .hospital: 0x6E6A63,
            .airport: 0x75756F, .cemetery: 0x4B5B3C, .pitch: 0x4F7A3C, .plaza: 0x7D7A72],
    roads: [.motorway: (0xD8B65C, 0x4A4636), .trunk: (0xCDB878, 0x4A4636)], road: (0x8D8C86, 0x55564C),
    path: 0x858069, rail: 0x5E5D58, border: 0xE4E4E8, building: 0x87847B, buildingEdge: 0x6B685F, wall: 0x6A675F,
    text: 0xFFFFFF, faint: 0xE3E3E6, halo: 0x20231E, onWater: 0xA9D3E6, onPark: 0xCDE8C4, grid: 0x55604A)
}
private func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
  CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
}
/// The width of a road in points, or nil if it doesn't show at this zoom.
private func width(_ kind: Kind, _ zoom: Double, ramp: Bool) -> Double? {
  let (from, normal, least): (Double, Double, Double)
  switch kind {
  case .motorway: (from, normal, least) = (5, 9, 1.4)
  case .trunk: (from, normal, least) = (6, 8, 1.2)
  case .primary: (from, normal, least) = (8, 7.5, 1.1)
  case .secondary: (from, normal, least) = (9.5, 6.5, 1)
  case .tertiary: (from, normal, least) = (11, 5.5, 0.9)
  case .minor: (from, normal, least) = (12.3, 4.2, 0.7)
  case .service: (from, normal, least) = (14.2, 2, 0.8)
  case .path: (from, normal, least) = (14.8, 1.1, 0.8)
  default: return nil
  }
  guard zoom >= (ramp ? max(from, 11.5) : from) else { return nil }
  let grown = normal * (ramp ? 0.6 : 1) * (zoom < 16 ? pow(1.45, zoom - 15) : 1.45 * pow(1.75, zoom - 16))
  return max(least, min(grown, 60))
}

// MARK: Shapes

/// Turns the points of a tile into points of the view.
private struct Lens {
  let projection: Projection, copy: Double, origin: SIMD2<Double>, across: SIMD2<Double>, down: SIMD2<Double>
  let low: SIMD2<Float>, high: SIMD2<Float>  // what shows, in the tile's own measure
  init(_ projection: Projection, _ tile: TileID, copy: Double, visible: (SIMD2<Double>, SIMD2<Double>)) {
    let world = MKMapSize.world.width
    func flat(_ p: SIMD2<Double>) -> SIMD2<Double> { projection.flat(MKMapPoint(x: (p.x + copy) * world, y: p.y * world)) }
    self.projection = projection; self.copy = copy; origin = flat(tile.origin)
    across = flat(tile.origin + SIMD2(tile.side, 0)) - origin; down = flat(tile.origin + SIMD2(0, tile.side)) - origin
    let margin = 40 * projection.scale / world  // for wide lines
    low = SIMD2<Float>((visible.0 - SIMD2(copy, 0) - margin - tile.origin) / tile.side); high = SIMD2<Float>((visible.1 - SIMD2(copy, 0) + margin - tile.origin) / tile.side)
  }
  func shows(_ f: Feature) -> Bool { f.high.x >= low.x && f.high.y >= low.y && f.low.x <= high.x && f.low.y <= high.y }
  func flat(_ p: SIMD2<Float>) -> SIMD2<Double> { origin + across * Double(p.x) + down * Double(p.y) }

  /// The parts of a line that show, or an area without its far sides. Close up, a tile is so large that the renderer can't count its pixels.
  private func cut(_ part: [SIMD2<Float>], closed: Bool) -> [[SIMD2<Float>]] {
    let room = (high - low) * 0.5, a = low - room, b = high + room
    if closed {
      var part = part
      for axis in 0...1 {
        for (limit, sign) in [(a[axis], Float(1)), (b[axis], -1)] {
          guard var before = part.last else { return [] }
          var new: [SIMD2<Float>] = []
          for p in part {
            let isIn = (p[axis] - limit) * sign >= 0
            if isIn != ((before[axis] - limit) * sign >= 0) { new.append(before + (p - before) * ((limit - before[axis]) / (p[axis] - before[axis]))) }
            if isIn { new.append(p) }
            before = p
          }
          part = new
        }
      }
      return part.count > 2 ? [part] : []
    }
    var pieces: [[SIMD2<Float>]] = [], piece: [SIMD2<Float>] = []
    for (p, q) in zip(part, part.dropFirst()) {
      // From where to where between the two points
      var from: Float = 0, to: Float = 1
      let d = q - p
      for axis in 0...1 {
        if d[axis] == 0 { if p[axis] < a[axis] || p[axis] > b[axis] { to = -1 }; continue }
        let s = (a[axis] - p[axis]) / d[axis], t = (b[axis] - p[axis]) / d[axis]
        from = max(from, min(s, t)); to = min(to, max(s, t))
      }
      guard from < to else { if piece.count > 1 { pieces.append(piece) }; piece = []; continue }
      if piece.isEmpty || from > 0 { if piece.count > 1 { pieces.append(piece) }; piece = [from > 0 ? p + d * from : p] }
      piece.append(to < 1 ? p + d * to : q)
    }
    if piece.count > 1 { pieces.append(piece) }
    return pieces
  }
  func add(_ part: [SIMD2<Float>], closed: Bool, to path: CGMutablePath) {
    if isLarge { for piece in cut(part, closed: closed) { write(piece, closed: closed, to: path) } } else { write(part, closed: closed, to: path) }
  }
  /// Shapes that reach far out of the picture take several times as long to draw.
  private var isLarge: Bool { abs(across.x) + abs(across.y) > 1000 }
  private func write(_ part: [SIMD2<Float>], closed: Bool, to path: CGMutablePath) {
    if projection.pitch == 0 {
      // Points that fall together are left out: tiles hold more detail than small scales show. Not at the edges of the tile, where
      // areas that were cut have sides that lie exactly on each other.
      var last = SIMD2(Double.infinity, 0)
      for (i, p) in part.enumerated() {
        let q = flat(p), d = q - last
        if d.x * d.x + d.y * d.y < 0.12, i < part.count - 1, p.x > 0, p.y > 0, p.x < 1, p.y < 1 { continue }
        if i == 0 { path.move(to: projection.onScreen(q)) } else { path.addLine(to: projection.onScreen(q)) }
        last = q
      }
      if closed { path.closeSubpath() }
      return
    }
    // What is behind the eye is cut off.
    let limit = projection.nearest
    var points: [SIMD2<Double>] = [], before = closed ? part.last.map(flat) : nil
    func finish() {
      if points.count > (closed ? 2 : 1) { path.addLines(between: points.map(projection.onScreen)); if closed { path.closeSubpath() } }
      points = []
    }
    for p in part {
      let q = flat(p)
      if let a = before, (a.y > limit) != (q.y > limit) {
        points.append(a + (q - a) * ((limit - a.y) / (q.y - a.y)))
        if !closed, q.y > limit { finish() }
      }
      if q.y <= limit { points.append(q) }
      before = q
    }
    finish()
  }
}

private struct Layer { let tile: Tile, lens: Lens }

/// A square of a picture from above.
private struct Square {
  let id: TileID, copy: Double
  /// The square whose picture this is, which can be a larger one.
  let from: TileID, image: CGImage

  /// The squares that cover the view, larger ones further away.
  static func needed(_ projection: Projection) -> [(TileID, Double)] {
    let world = MKMapSize.world.width, bounds = projection.bounds, view = CGRect(origin: .zero, size: projection.size)
    let low = SIMD2(bounds.minX, bounds.minY) / world, high = SIMD2(bounds.maxX, bounds.maxY) / world, middle = SIMD2(projection.center.x, projection.center.y) / world
    var found: [(TileID, Double)] = []
    func visit(_ id: TileID, _ copy: Double) {
      let a = id.origin + SIMD2(copy, 0), b = a + id.side
      guard a.x < high.x, a.y < high.y, b.x > low.x, b.y > low.y, found.count < 300 else { return }
      let corners = [a, SIMD2(b.x, a.y), b, SIMD2(a.x, b.y)].map { projection.flat(MKMapPoint(x: $0.x * world, y: $0.y * world)) }
      var near = corners.map(projection.magnification).max()!
      if projection.pitch != 0 {
        // Squares that are cut by the lower edge of the view are at least as near as that edge.
        let nearest = projection.magnification(projection.flat(projection.mapPoint(CGPoint(x: view.midX, y: view.maxY))))
        near = min(near, nearest)
        let points = corners.map(projection.onScreen)
        if points.allSatisfy({ $0.x < 0 }) || points.allSatisfy({ $0.x > view.maxX }) || points.allSatisfy({ $0.y < 0 }) || (corners.allSatisfy { $0.y < projection.nearest } && points.allSatisfy { $0.y > view.maxY }) { return }
      }
      if a.x <= middle.x, a.y <= middle.y, b.x >= middle.x, b.y >= middle.y { near = max(near, 1) }
      if id.side * world / projection.scale * near > 270, id.z < 20 {
        for i in 0..<4 { visit(TileID(z: id.z + 1, x: id.x * 2 + i & 1, y: id.y * 2 + i >> 1), copy) }
      } else { found.append((id, copy)) }
    }
    for copy in Int(low.x.rounded(.down))...max(Int(low.x.rounded(.down)), Int(high.x.rounded(.down))) { visit(TileID(z: 0, x: 0, y: 0), Double(copy)) }
    return found
  }
  private nonisolated(unsafe) static let images: NSCache<NSData, CGImage> = { let cache = NSCache<NSData, CGImage>(); cache.countLimit = 300; return cache }()
  static func image(_ data: Data) -> CGImage? {
    let key = data as NSData
    if let known = images.object(forKey: key) { return known }
    guard let image = UIImage(data: data)?.cgImage else { return nil }
    images.setObject(image, forKey: key)
    return image
  }
  func draw(_ context: CGContext, _ projection: Projection) {
    let world = MKMapSize.world.width, size = CGFloat(image.width), up = id.z - from.z, share = 1 / CGFloat(1 << up), start = CGPoint(x: CGFloat(id.x - from.x << up) * share * size, y: CGFloat(id.y - from.y << up) * share * size)
    // A picture can only be turned and stretched evenly. On a map that leans back, small pieces of it come close enough.
    let n = projection.pitch == 0 ? 1 : 8
    context.saveGState(); defer { context.restoreGState() }
    context.interpolationQuality = .medium
    for row in 0..<n {
      for column in 0..<n {
        func corner(_ i: Int, _ j: Int) -> (flat: SIMD2<Double>, point: CGPoint) {
          let p = id.origin + SIMD2(Double(column + i), Double(row + j)) / Double(n) * id.side, flat = projection.flat(MKMapPoint(x: (p.x + copy) * world, y: p.y * world))
          return (flat, projection.onScreen(flat))
        }
        let a = corner(0, 0), b = corner(1, 0), c = corner(0, 1), d = corner(1, 1)
        if n > 1 {
          let box = [b, c, d].reduce(CGRect(origin: a.point, size: .zero)) { $0.union(CGRect(origin: $1.point, size: .zero)) }
          guard [a, b, c, d].allSatisfy({ $0.flat.y < projection.nearest }), box.maxX > 0, box.maxY > 0, box.minX < projection.size.width, box.minY < projection.size.height else { continue }
        }
        let cell = share * size / CGFloat(n), part = up == 0 && n == 1 ? image : image.cropping(to: CGRect(x: start.x + CGFloat(column) * cell, y: start.y + CGFloat(row) * cell, width: max(cell, 1), height: max(cell, 1)))
        guard let part else { continue }
        // The middle of the piece is where it belongs, and its sides are as long as the opposite ones on average.
        let u = CGVector(dx: (b.point.x - a.point.x + d.point.x - c.point.x) / 2, dy: (b.point.y - a.point.y + d.point.y - c.point.y) / 2)
        let v = CGVector(dx: (c.point.x - a.point.x + d.point.x - b.point.x) / 2, dy: (c.point.y - a.point.y + d.point.y - b.point.y) / 2)
        let m = CGPoint(x: (a.point.x + b.point.x + c.point.x + d.point.x) / 4, y: (a.point.y + b.point.y + c.point.y + d.point.y) / 4)
        let wide = hypot(u.dx, u.dy), high = hypot(v.dx, v.dy)
        guard wide > 0.01, high > 0.01 else { continue }
        context.saveGState()
        context.concatenate(CGAffineTransform(a: u.dx, b: u.dy, c: -v.dx, d: -v.dy, tx: m.x, ty: m.y))
        // Slightly larger, so that no lines show between them
        let x = 0.5 + (n == 1 ? 0.3 : 0.6) / wide, y = 0.5 + (n == 1 ? 0.3 : 0.6) / high
        context.draw(part, in: CGRect(x: -x, y: -y, width: 2 * x, height: 2 * y))
        context.restoreGState()
      }
    }
  }
}

struct Painter {
  private let scene: Scene, projection: Projection, zoom: Double, palette: Palette, size: CGSize
  private var world: [Layer] = [], detail: [Layer] = [], grounds: [Layer] = []
  private var answer: Maps.Answer
  /// The squares of pictures from above, and whether they cover the ground.
  private var squares: [Square] = [], isCovered = false, credits: [String] = []

  /// An earlier picture of the same map, how far it moved in whole pixels, and what it doesn't cover.
  private var before: (picture: Picture, dx: Int, dy: Int, new: [CGRect])?

  /// With an earlier picture, only the ground that it doesn't show is drawn. The center then moves by less than a pixel.
  init(_ wanted: Scene, after old: Picture? = nil) {
    var scene = wanted
    if let old, old.isComplete, !old.failed, !old.awaitsPlaces, scene.projection.pitch == 0 {
      var same = scene
      same.projection.center = old.scene.projection.center; same.markers = old.scene.markers
      let way = old.scene.projection.point(scene.projection.center), size = scene.projection.size, pixels = scene.pixels
      let dx = ((way.x - size.width / 2) * pixels).rounded(), dy = ((way.y - size.height / 2) * pixels).rounded()
      if same == old.scene, abs(dx) < size.width * pixels / 2, abs(dy) < size.height * pixels / 2 {
        scene.projection.center = old.scene.projection.mapPoint(CGPoint(x: size.width / 2 + dx / pixels, y: size.height / 2 + dy / pixels))
        let wide = abs(dx) / pixels, high = abs(dy) / pixels
        var new: [CGRect] = []
        if wide > 0 { new.append(CGRect(x: dx > 0 ? size.width - wide : 0, y: 0, width: wide, height: size.height)) }
        if high > 0 { new.append(CGRect(x: dx > 0 ? 0 : wide, y: dy > 0 ? size.height - high : 0, width: size.width - wide, height: high)) }
        before = (old, Int(dx), Int(dy), new)
      }
    }
    self.scene = scene; projection = scene.projection; size = projection.size; zoom = projection.zoom
    var palette = scene.look != .standard ? Palette.imagery : scene.dark ? .dark : .light
    if scene.muted { palette.roads = [:] }
    self.palette = palette
    let box = projection.bounds, whole = MKMapSize.world.width
    let low = SIMD2(box.minX, box.minY) / whole, high = SIMD2(box.maxX, box.maxY) / whole
    var answer = Maps.Answer(), isDone = true, makers: [String] = []
    if scene.look != .standard, Imagery.shared.isOn {
      Imagery.shared.begin(); isCovered = true
      for (id, copy) in Square.needed(projection) {
        switch Imagery.shared.picture(id) {
        case .ready(let from, let data, let isLast):
          isDone = isDone && isLast
          guard let image = Square.image(data) else { isCovered = false; continue }
          var parts = [(from, image)]
          if ![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo) {
            switch Imagery.shared.ground(id) {
            case .ready(let below, let data, _): if let image = Square.image(data) { parts.insert((below, image), at: 0) }
            case .loading: isDone = false
            case .nothing: break
            }
          }
          for (from, image) in parts {
            squares.append(Square(id: id, copy: copy, from: from, image: image))
            let maker = Imagery.shared.credit(from)
            if !maker.isEmpty, !makers.contains(maker) { makers.append(maker) }
          }
        case .loading: isDone = false; isCovered = false
        case .nothing: isCovered = false
        }
      }
    }
    let needsMap = scene.look != .imagery || !isCovered
    // The world repeats to both sides.
    for copy in Int(low.x.rounded(.down))...max(Int(low.x.rounded(.down)), Int(high.x.rounded(.down))) {
      let shift = SIMD2(Double(copy), 0), a = pointwiseMax(low - shift, SIMD2(0, 0)), b = pointwiseMin(high - shift, SIMD2(1, 1))
      guard a.x < b.x, a.y < b.y else { continue }
      func layer(_ tile: Tile) -> Layer { Layer(tile: tile, lens: Lens(scene.projection, tile.id, copy: Double(copy), visible: (low, high))) }
      world += Maps.builtIn(from: a, to: b, zoom: zoom).map(layer)
      guard needsMap else { continue }
      let part = Maps.shared.tiles(from: a, to: b, zoom: zoom)
      answer.isComplete = answer.isComplete && part.isComplete; answer.failed = answer.failed || part.failed; answer.awaitsPlaces = answer.awaitsPlaces || part.awaitsPlaces
      detail += part.tiles.map(layer)
      grounds += part.ground.map { layer(Tile(id: $0, features: [])) }
    }
    answer.isComplete = answer.isComplete && isDone
    credits = makers + (grounds.isEmpty ? [] : [Maps.shared.credit])
    self.answer = answer
  }

  func picture(joined: Bool) -> Picture? {
    guard let ground = canvas(opaque: true, { c in
      guard let before else { paintGround(c); return }
      copy(before.picture.ground, to: c, dx: before.dx, dy: before.dy)
      for area in before.new { c.saveGState(); c.clip(to: area); part(area).paintGround(c); c.restoreGState() }
    }) else { return nil }
    let hidden = !scene.showsNames || scene.look == .imagery
    var spots: [Spot] = []
    let names = hidden ? nil : canvas(opaque: false) { paintNames($0, &spots) }
    let whole = joined ? names.flatMap { names in canvas(opaque: true) { copy(ground, to: $0); copy(names, to: $0) } } : nil
    return Picture(scene: scene, ground: ground, names: names, whole: whole, isComplete: answer.isComplete, failed: answer.failed, awaitsPlaces: answer.awaitsPlaces, credit: credits.joined(separator: ", "), spots: spots)
  }
  /// Moved by whole pixels
  private func copy(_ image: CGImage, to c: CGContext, dx: Int = 0, dy: Int = 0) {
    c.saveGState(); defer { c.restoreGState() }
    c.interpolationQuality = .none
    // The picture stands on its head here.
    c.translateBy(x: -CGFloat(dx) / scene.pixels, y: CGFloat(image.height - dy) / scene.pixels); c.scaleBy(x: 1 / scene.pixels, y: -1 / scene.pixels)
    c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
  }
  /// The same, but only with what shows in a part of it.
  private func part(_ area: CGRect) -> Painter {
    var part = self
    let world = MKMapSize.world.width
    let corners = [CGPoint(x: area.minX, y: area.minY), CGPoint(x: area.maxX, y: area.minY), CGPoint(x: area.minX, y: area.maxY), CGPoint(x: area.maxX, y: area.maxY)].map { let p = projection.mapPoint($0); return SIMD2(p.x, p.y) / world }
    let visible = (corners.reduce(corners[0], pointwiseMin), corners.reduce(corners[0], pointwiseMax))
    func cut(_ layers: [Layer]) -> [Layer] { layers.map { Layer(tile: $0.tile, lens: Lens(projection, $0.tile.id, copy: $0.lens.copy, visible: visible)) } }
    part.world = cut(self.world); part.detail = cut(detail); part.grounds = cut(grounds)
    part.squares = squares.filter { square in
      let low = square.id.origin + SIMD2(square.copy, 0), high = low + square.id.side
      return low.x <= visible.1.x && low.y <= visible.1.y && high.x >= visible.0.x && high.y >= visible.0.y
    }
    return part
  }
  private func canvas(opaque: Bool, _ paint: (CGContext) -> Void) -> CGImage? {
    let width = Int((size.width * scene.pixels).rounded(.up)), height = Int((size.height * scene.pixels).rounded(.up))
    guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    context.translateBy(x: 0, y: CGFloat(height)); context.scaleBy(x: scene.pixels, y: -scene.pixels)  // y points down, as in a view
    paint(context)
    return context.makeImage()
  }

  private func path(_ layers: [Layer], _ kind: Kind, where wanted: (Feature) -> Bool = { _ in true }) -> [CGPath] {
    // Many short paths are drawn much faster than a long one.
    var paths: [CGPath] = [], path = CGMutablePath(), count = 0
    for layer in layers {
      for f in layer.tile[kind] where wanted(f) && layer.lens.shows(f) {
        for part in f.parts { layer.lens.add(part, closed: f.kind.isArea, to: path); count += part.count }
        if count > 300 { paths.append(path); path = CGMutablePath(); count = 0 }
      }
    }
    if !path.isEmpty { paths.append(path) }
    return paths
  }
  private func stroke(_ c: CGContext, _ paths: [CGPath], _ hex: UInt32, _ width: Double, alpha: CGFloat = 1, dash: [CGFloat] = [], cap: CGLineCap = .round) {
    guard !paths.isEmpty else { return }
    // Nobody sees round corners on thin lines.
    let thin = width * scene.pixels < 5
    c.setStrokeColor(color(hex, alpha)); c.setLineWidth(width); c.setLineCap(thin ? .butt : cap); c.setLineJoin(thin ? .bevel : .round); c.setLineDash(phase: 0, lengths: dash)
    for path in paths { c.addPath(path); c.strokePath() }
  }

  // MARK: The ground

  private func paintGround(_ c: CGContext) {
    if isCovered { for square in squares { square.draw(c, projection) } } else { paintAreas(c) }
    if scene.look != .imagery {
      // The ground shows through roads on pictures.
      if isCovered { c.saveGState(); c.setAlpha(0.55); c.beginTransparencyLayer(auxiliaryInfo: nil) }
      roads(c)
      if isCovered { c.endTransparencyLayer(); c.restoreGState() }
    }
    if !isCovered, showsBlocks { blocks(c) }

    if scene.look != .imagery {
      let lines = zoom < 9 || grounds.isEmpty ? world : detail
      if zoom > 3 { stroke(c, path(lines, .stateLine) { Double($0.rank) <= zoom + 1 }, palette.border, 0.8, alpha: 0.7, dash: [4, 3], cap: .butt) }
      stroke(c, path(lines, .countryLine) { $0.extra.isEmpty }, palette.border, zoom < 4 ? 0.8 : 1.3)
      stroke(c, path(lines, .countryLine) { !$0.extra.isEmpty }, palette.border, zoom < 4 ? 0.8 : 1.3, dash: [3, 3], cap: .butt)
    }
  }
  /// Whether buildings stand up.
  private var showsBlocks: Bool { scene.showsBuildings && projection.pitch > 0 && zoom >= 15 }
  /// Land, water, parks and whatever else is flat, with those pictures from above that are there.
  private func paintAreas(_ c: CGContext) {
    let whole = CGRect(origin: .zero, size: size), plain = palette.areas
    c.setFillColor(color(palette.water)); c.fill(whole)
    // Each polygon by itself: where two overlap, even and odd would cut a hole.
    func areas(_ layers: [Layer], _ kinds: [Kind]) {
      for kind in kinds {
        guard let hex = kind == .land ? palette.land : kind == .water ? palette.water : plain[kind] else { continue }
        c.setFillColor(color(hex))
        for layer in layers {
          for f in layer.tile[kind] where layer.lens.shows(f) && (layer.tile.id.z > 5 || Double(f.rank) <= zoom + 1) {
            let path = CGMutablePath()
            for part in f.parts { layer.lens.add(part, closed: true, to: path) }
            c.addPath(path); c.fillPath(using: .evenOdd)
          }
        }
      }
    }
    areas(world, [.land, .ice] + (zoom > 4 ? [.urban] : []) + [.water])
    if zoom > 9.5, grounds.isEmpty, answer.isComplete {  // nothing better will come
      let grid = projection.grid()
      c.setFillColor(color(palette.grid))
      for x in grid.vertical { c.fill(CGRect(x: x, y: 0, width: 1, height: size.height)) }
      for y in grid.horizontal { c.fill(CGRect(x: 0, y: y, width: size.width, height: 1)) }
    }
    let square = CGMutablePath()
    for layer in grounds { layer.lens.add([SIMD2(-0.0005, -0.0005), SIMD2(1.0005, -0.0005), SIMD2(1.0005, 1.0005), SIMD2(-0.0005, 1.0005)], closed: true, to: square) }
    if !square.isEmpty { c.setFillColor(color(palette.land)); c.addPath(square); c.fillPath() }
    areas(detail, [.urban, .farmland, .industrial, .commercial, .school, .hospital, .airport, .grass, .wood, .park, .cemetery, .ice, .sand, .plaza, .pitch, .water])

    // Rivers
    for rank in 0...2 as ClosedRange<UInt8> where zoom > [3, 10, 12.5][Int(rank)] {
      stroke(c, path(grounds.isEmpty ? world : detail, .river) { grounds.isEmpty ? Double($0.rank) <= zoom && rank == 0 : min($0.rank, 2) == rank }, palette.water, max(0.7, [2.4, 1.8, 1.2][Int(rank)] * pow(1.35, zoom - 14)))
    }
    let runway = palette.areas[.airport].map { scene.dark ? $0 + 0x101010 : $0 - 0x101010 } ?? 0
    stroke(c, path(detail, .taxiway), runway, max(1, 2.5 * pow(1.8, zoom - 14)), cap: .butt)
    stroke(c, path(detail, .runway), runway, max(1.5, 7 * pow(1.8, zoom - 14)), cap: .butt)

    if zoom >= 14.6, !showsBlocks {
      let buildings = path(detail, .building)
      c.setFillColor(color(palette.building))
      for part in buildings { c.addPath(part); c.fillPath() }
      if zoom >= 15.3 { stroke(c, buildings, palette.buildingEdge, 0.7) }
    }
    for square in squares { square.draw(c, projection) }
  }

  private func roads(_ c: CGContext) {
    let layers = grounds.isEmpty ? world : detail, builtIn = grounds.isEmpty, classes: [Kind] = [.service, .minor, .tertiary, .secondary, .primary, .trunk, .motorway]
    func shows(_ f: Feature) -> Bool { f.rank != 255 && (!builtIn || Double(f.rank) <= zoom + 0.5) }
    if zoom >= 10.5 {
      stroke(c, path(layers, .rail) { !$0.flags.contains(.tunnel) }, palette.rail, zoom > 15 ? 1.6 : 1)
      if zoom >= 14.5 { stroke(c, path(layers, .rail) { !$0.flags.contains(.tunnel) }, palette.rail, 5, dash: [1, 9], cap: .butt) }
    }
    if zoom >= 9 { stroke(c, path(layers, .ferry), palette.onWater, 1, alpha: 0.6, dash: [4, 4], cap: .butt) }
    if let w = width(.path, zoom, ramp: false) { stroke(c, path(layers, .path) { !$0.flags.contains(.tunnel) }, palette.path, w, dash: zoom > 16 ? [4, 3] : []) }
    // Tunnels first, then everything on the ground, then bridges. Edges of one level never cross its roads.
    for level in [Flags.tunnel, [], .bridge] {
      let found = classes.flatMap { kind in
        [true, false].compactMap { ramp -> (path: [CGPath], colors: (fill: UInt32, edge: UInt32), width: Double)? in
          guard let w = width(kind, builtIn ? max(zoom, 5) : zoom, ramp: ramp) else { return nil }
          let path = path(layers, kind, where: { $0.flags.contains(.ramp) == ramp && $0.flags.intersection([.tunnel, .bridge]) == level && shows($0) })
          guard !path.isEmpty else { return nil }
          return (path, palette.roads[kind] ?? palette.road, w)
        }
      }
      let alpha: CGFloat = level == .tunnel ? 0.4 : 1
      for road in found where road.width > 1.5 || zoom > 11 && road.colors.fill == palette.road.fill { stroke(c, road.path, road.colors.edge, road.width + (road.width > 3 ? 1.4 : 0.9), alpha: alpha, cap: level.isEmpty ? .round : .butt) }
      for road in found where road.width > 1.1 || road.colors.fill != palette.road.fill { stroke(c, road.path, road.colors.fill, road.width, alpha: alpha) }
    }
  }

  /// Buildings with walls, when the map leans back. Far ones come first.
  private func blocks(_ c: CGContext) {
    struct Block { var y: Double, feature: Feature, lens: Lens }
    let meter = 1 / (projection.scale * MKMetersPerMapPointAtLatitude(projection.center.coordinate.latitude)), limit = projection.nearest * 0.95
    var blocks: [Block] = []
    for layer in detail {
      for f in layer.tile[.building] where layer.lens.shows(f) {
        let near = max(layer.lens.flat(f.low).y, layer.lens.flat(f.high).y, layer.lens.flat(SIMD2(f.low.x, f.high.y)).y, layer.lens.flat(SIMD2(f.high.x, f.low.y)).y)
        if near < limit { blocks.append(Block(y: near, feature: f, lens: layer.lens)) }
      }
    }
    blocks.sort { $0.y < $1.y }
    let growth = min(1, (zoom - 15) * 2 + 0.3)
    let dark = palette.wall, edge = color(palette.buildingEdge), roof = color(palette.building)
    for block in blocks {
      let height = Double(block.feature.height == 0 ? 6 : block.feature.height) * meter * growth
      for ring in block.feature.parts {
        let ground = ring.map(block.lens.flat)
        var area = 0.0
        for i in ground.indices { let a = ground[i], b = ground[(i + 1) % ground.count]; area += a.x * b.y - b.x * a.y }
        for i in ground.indices {
          let a = ground[i], b = ground[(i + 1) % ground.count], d = b - a
          let out = area > 0 ? SIMD2(d.y, -d.x) : SIMD2(-d.y, d.x)
          guard out.y > 0 || height > 40 else { continue }  // its back is towards the eye
          let light = 0.92 + 0.08 * out.x / max(hypot(d.x, d.y), 0.001)
          c.setFillColor(CGColor(srgbRed: CGFloat(dark >> 16 & 255) / 255 * light, green: CGFloat(dark >> 8 & 255) / 255 * light, blue: CGFloat(dark & 255) / 255 * light, alpha: 1))
          c.beginPath(); c.move(to: projection.onScreen(a)); c.addLine(to: projection.onScreen(b)); c.addLine(to: projection.onScreen(b, height: height)); c.addLine(to: projection.onScreen(a, height: height)); c.closePath(); c.fillPath()
        }
      }
      let top = CGMutablePath()
      for ring in block.feature.parts { top.addLines(between: ring.map { projection.onScreen(block.lens.flat($0), height: height) }); top.closeSubpath() }
      c.setFillColor(roof); c.addPath(top); c.fillPath(using: .evenOdd)
      c.setStrokeColor(edge); c.setLineWidth(0.6); c.setLineDash(phase: 0, lengths: []); c.addPath(top); c.strokePath()
    }
  }

  // MARK: Names

  private func paintNames(_ c: CGContext, _ spots: inout [Spot]) {
    var writer = Writing(size: size, halo: palette.halo, context: c, taken: scene.markers.map { let p = projection.point(MKMapPoint(x: $0.at.x, y: $0.at.y)); return $0.box.offsetBy(dx: p.x, dy: p.y) })
    let local = zoom >= 9 && !grounds.isEmpty
    struct Name { var order: Double, feature: Feature, at: CGPoint, world: SIMD2<Double> }
    func keep(_ name: Name, _ box: CGRect?, _ kind: Spot.Kind) {
      guard let box else { return }
      let c = World.coordinate(name.world)
      spots.append(Spot(kind: kind, name: name.feature.name, category: name.feature.extra.count > 1 && kind == .pointOfInterest ? name.feature.extra : "", latitude: c.latitude, longitude: c.longitude, box: box))
    }
    var names: [Name] = [], places: [Name] = []
    let kinds: [Kind] = [.country, .state, .city, .town, .village, .suburb, .ocean, .lake, .place, .peak, .houseNumber]
    func collect(_ layers: [Layer], _ order: (Feature) -> Double?) {
      for layer in layers {
        for f in kinds.lazy.flatMap({ layer.tile[$0] }) where !f.name.isEmpty {
          guard let place = f.parts.first?.first, let order = order(f), layer.lens.shows(f) else { continue }
          let flat = layer.lens.flat(place)
          guard flat.y < projection.nearest else { continue }
          let at = projection.onScreen(flat)
          guard at.x > -60, at.y > -20, at.x < size.width + 60, at.y < size.height + 20 else { continue }
          if f.kind == .place || f.kind == .houseNumber { places.append(.init(order: order, feature: f, at: at, world: layer.tile.world(place))) } else { names.append(.init(order: order, feature: f, at: at, world: layer.tile.world(place))) }
        }
      }
    }
    collect(world) { f in
      let rank = Double(f.rank)
      switch f.kind {
      case .country: return rank <= zoom + 1.7 && zoom < 7 ? rank * 0.5 : nil
      case .state: return rank <= zoom + 0.8 && zoom > 3 && zoom < 8 ? 6 + rank * 0.1 : nil
      case .ocean: return rank <= zoom + 1 && zoom < 9 ? 4 + rank : nil
      case .city: return rank <= zoom + (f.extra == "c" ? 2.6 : 1.2) && zoom < 13 && !(local && answer.isComplete) ? 5 + rank - (f.extra == "c" ? 3 : 0) : nil
      default: return nil
      }
    }
    if local {
      collect(detail) { f in
        let rank = Double(min(f.rank, 30))
        switch f.kind {
        case .city: return zoom < 14.5 ? rank : nil
        case .town: return zoom < 15.5 ? 10 + rank : nil
        case .village: return zoom > 10 && zoom < 16 ? 20 + rank : nil
        case .suburb: return zoom > (rank < 10 ? 11.5 : rank < 12 ? 13 : 14.5) && zoom < 16.5 ? 30 + rank : nil
        case .lake, .peak, .ocean: return zoom > 11 ? 40 + rank : nil
        case .place:
          guard scene.showsPlaces, zoom >= 14.5, scene.categories?.contains(f.extra) ?? true, !scene.excluded.contains(f.extra) else { return nil }
          if f.extra.isEmpty, scene.categories != nil { return nil }
          if f.rank >= 240, zoom < 17 { return nil }
          return Double(f.rank) > (zoom < 17 ? 20 : 60) && f.contact != "" ? nil : Glyphs.importance[f.extra].map { $0 + Double(min(f.rank, 100)) * 0.05 }
        case .houseNumber: return zoom >= 17.5 ? 99 : nil
        default: return nil
        }
      }
    }
    var written: [String: [CGPoint]] = [:]
    for name in names.sorted(by: { ($0.order, $0.feature.name) < ($1.order, $1.feature.name) }) {
      // A city and its county often have the same name.
      if written[name.feature.name]?.contains(where: { hypot($0.x - name.at.x, $0.y - name.at.y) < 250 }) == true { continue }
      written[name.feature.name, default: []].append(name.at)
      let f = name.feature, big = Double(f.rank) <= 5, box: CGRect?
      switch f.kind {
      case .country: box = writer.write(f.name, at: name.at, 13 + max(0, 5 - Double(f.rank)), .semibold, palette.faint, wraps: true)
      case .state: box = writer.write(f.name.uppercased(), at: name.at, 10, .medium, palette.faint, wraps: true)
      case .ocean, .lake: box = writer.write(f.name, at: name.at, f.rank < 2 ? 14 : 11, .medium, palette.onWater, wraps: true)
      case .peak: box = writer.write("▲ " + f.name, at: name.at, 10, .medium, palette.onPark)
      case .city:
        // Small scales show a dot with the name beside it.
        if zoom < 9 { box = writer.write(f.name, at: name.at, f.extra == "c" || big ? 13 : 11.5, f.extra == "c" || big ? .semibold : .medium, palette.text, dot: f.extra == "c" ? 5 : 4) }
        else { box = writer.write(f.name, at: name.at, big || f.rank < 8 ? 18 : 15, .semibold, palette.text) }
      case .town: box = writer.write(f.name, at: name.at, 14, .semibold, palette.text)
      case .village: box = writer.write(f.name, at: name.at, 12.5, .medium, palette.text)
      default: box = writer.write(f.name, at: name.at, 11, .semibold, palette.faint, wraps: true)
      }
      keep(name, box, [.ocean, .lake, .peak].contains(f.kind) ? .physicalFeature : .territory)
    }
    if local, zoom >= 12 { streets(&writer) }
    if zoom >= 6, zoom < 15.5 || !local { numbers(&writer) }
    if local, zoom >= 14 { parks(&writer) }
    for place in places.sorted(by: { ($0.order, $0.feature.name) < ($1.order, $1.feature.name) }).prefix(600) {
      if place.feature.kind == .houseNumber { writer.write(place.feature.name, at: place.at, 9, .medium, palette.faint) }
      else { keep(place, writer.place(place.feature, at: place.at, small: zoom < 16, dark: scene.dark || scene.look != .standard), .pointOfInterest) }
    }
  }
  /// Names of parks, campuses and the like, in their middle.
  private func parks(_ writer: inout Writing) {
    var found: [(size: Double, name: String, at: CGPoint, kind: Kind)] = []
    for layer in detail {
      for f in layer.tile.features where f.kind.isArea && !f.name.isEmpty && f.kind != .building && layer.lens.shows(f) {
        let a = layer.lens.flat(f.low), b = layer.lens.flat(f.high), size = abs((b.x - a.x) * (b.y - a.y)), middle = (a + b) / 2
        if size > 3000, middle.y < projection.nearest { found.append((size, f.name, projection.onScreen(middle), f.kind)) }
      }
    }
    for f in found.sorted(by: { ($0.size, $0.name) > ($1.size, $1.name) }).prefix(40) {
      writer.write(f.name, at: f.at, 10.5, .semibold, f.kind == .water ? palette.onWater : [.park, .grass, .wood, .cemetery, .pitch].contains(f.kind) ? palette.onPark : palette.faint, wraps: true)
    }
  }
  /// Names along streets, where a street is straight for long enough.
  private func streets(_ writer: inout Writing) {
    struct Key: Hashable { let name: String, kind: Kind }
    var lines: [Key: [[CGPoint]]] = [:]
    let from: [Kind: Double] = [.motorway: 12.5, .trunk: 12.5, .primary: 12.5, .secondary: 13.3, .tertiary: 14, .minor: 14.8, .service: 16, .path: 16.5]
    for layer in detail {
      for f in layer.tile.features where f.kind.isRoad && !f.name.isEmpty && zoom >= from[f.kind] ?? 99 && !f.flags.contains(.ramp) && layer.lens.shows(f) {
        for part in f.parts {
          let flat = part.map(layer.lens.flat)
          if flat.count > 1, flat.allSatisfy({ $0.y < projection.nearest }) { lines[Key(name: f.name, kind: f.kind), default: []].append(flat.map(projection.onScreen)) }
        }
      }
    }
    let whole = CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 4)
    for (key, parts) in lines.sorted(by: { ($1.key.kind.rawValue, $0.key.name) < ($0.key.kind.rawValue, $1.key.name) }) {
      let font: CGFloat = key.kind.rawValue >= Kind.primary.rawValue ? 11 : 10
      guard let line = writer.line(key.name, font, .medium, palette.text) else { continue }
      var placed: [CGPoint] = []
      for chain in joined(parts) {
        for run in straight(chain) {
          let a = run.0, b = run.1, length = hypot(b.x - a.x, b.y - a.y)
          // The middle of what shows
          let steps = max(1, Int(length / (line.width + 160)))
          for i in 0..<steps {
            let t = (CGFloat(i) + 0.5) / CGFloat(steps), p = CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            guard length > line.width + 6, whole.contains(p), !placed.contains(where: { hypot($0.x - p.x, $0.y - p.y) < 220 }) else { continue }
            var angle = atan2(b.y - a.y, b.x - a.x)
            if angle > .pi / 2 { angle -= .pi } else if angle <= -.pi / 2 { angle += .pi }
            if writer.write(line, along: p, angle: angle) { placed.append(p) }
          }
        }
      }
    }
  }
  /// Pieces of a street that touch, as one line.
  private func joined(_ parts: [[CGPoint]]) -> [[CGPoint]] {
    var rest = parts, result: [[CGPoint]] = []
    func near(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) + abs(a.y - b.y) < 1.5 }
    if rest.count > 400 { rest = Array(rest.prefix(400)) }
    while var line = rest.popLast() {
      var i = 0
      while i < rest.count {
        let part = rest[i]
        if near(line.last!, part.first!) { line += part.dropFirst() } else if near(line.last!, part.last!) { line += part.reversed().dropFirst() }
        else if near(line.first!, part.last!) { line = part + line.dropFirst() } else if near(line.first!, part.first!) { line = part.reversed() + line.dropFirst() }
        else { i += 1; continue }
        rest.remove(at: i); i = 0
      }
      result.append(line)
    }
    return result
  }
  /// The stretches of a line that bend by little.
  private func straight(_ line: [CGPoint]) -> [(CGPoint, CGPoint)] {
    var runs: [(CGPoint, CGPoint)] = [], start = 0
    var direction: CGFloat?
    for i in 1..<max(line.count, 1) {
      let dx = line[i].x - line[i - 1].x, dy = line[i].y - line[i - 1].y
      if abs(dx) + abs(dy) < 0.5 { continue }
      let angle = atan2(dy, dx)
      if let old = direction, abs(remainder(angle - old, 2 * .pi)) > 0.2 { runs.append((line[start], line[i - 1])); start = i - 1; direction = angle }
      else if direction == nil { direction = angle }
    }
    if line.count > 1 { runs.append((line[start], line.last!)) }
    return runs
  }
  /// The numbers of highways, on small signs.
  private func numbers(_ writer: inout Writing) {
    var seen: [String: [CGPoint]] = [:], count = 0
    let layers = grounds.isEmpty ? world : detail
    for kind in [Kind.motorway, .trunk, .primary] where kind != .primary || zoom > 11 {
      for layer in layers {
        for f in layer.tile[kind] where !f.extra.isEmpty && f.extra.count < 7 && !f.flags.contains(.ramp) && layer.lens.shows(f) && (!grounds.isEmpty || Double(f.rank) <= zoom) {
          guard count < 24, let part = f.parts.max(by: { $0.count < $1.count }), part.count > 1 else { continue }
          let p = projection.onScreen(layer.lens.flat(part[part.count / 2]))
          guard p.x > 20, p.y > 20, p.x < size.width - 20, p.y < size.height - 20, !(seen[f.extra] ?? []).contains(where: { hypot($0.x - p.x, $0.y - p.y) < 260 }) else { continue }
          if writer.sign(f.extra, at: p, kind == .motorway ? 0x3E6DB5 : 0x5E8C61) { seen[f.extra, default: []].append(p); count += 1 }
        }
      }
    }
  }
}

// MARK: Text

/// Writes names where there is room for them.
private struct Writing {
  enum Weight { case medium, semibold }
  struct Line { let fill: CTLine, edge: CTLine, width: CGFloat, ascent: CGFloat, descent: CGFloat; var height: CGFloat { ascent + descent } }
  let size: CGSize, halo: UInt32, context: CGContext
  private var taken: [CGRect] = [], near: [String: [CGPoint]] = [:]
  init(size: CGSize, halo: UInt32, context: CGContext, taken: [CGRect] = []) { self.size = size; self.halo = halo; self.context = context; self.taken = taken }

  private static let base = CTFontCreateUIFontForLanguage(.system, 12, nil)!, bold = CTFontCreateUIFontForLanguage(.emphasizedSystem, 12, nil) ?? base
  private static let lock = NSLock()
  private nonisolated(unsafe) static var fonts: [String: CTFont] = [:]
  private static func font(_ size: CGFloat, _ weight: Weight) -> CTFont {
    lock.withLock {
      let key = "\(size) \(weight)"
      if let font = fonts[key] { return font }
      let traits = [kCTFontWeightTrait as String: weight == .semibold ? 0.3 : 0.23]
      let font = CTFontCreateCopyWithAttributes(weight == .semibold ? bold : base, size, nil, CTFontDescriptorCreateWithAttributes([kCTFontTraitsAttribute as String: traits] as NSDictionary))
      fonts[key] = font
      return font
    }
  }
  func line(_ text: String, _ size: CGFloat, _ weight: Weight, _ hex: UInt32) -> Line? {
    guard !text.isEmpty else { return nil }
    let font = Self.font(size, weight)
    func make(_ more: [NSAttributedString.Key: Any]) -> CTLine {
      CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font].merging(more) { $1 }))
    }
    let fill = make([NSAttributedString.Key(kCTForegroundColorAttributeName as String): color(hex)])
    let edge = make([NSAttributedString.Key(kCTStrokeWidthAttributeName as String): 2.6 / size * 100, NSAttributedString.Key(kCTStrokeColorAttributeName as String): color(halo, 0.85)])
    var ascent: CGFloat = 0, descent: CGFloat = 0
    let width = CTLineGetTypographicBounds(fill, &ascent, &descent, nil)
    return Line(fill: fill, edge: edge, width: width, ascent: ascent, descent: descent)
  }
  /// Long names go on two lines.
  private func lines(_ text: String, _ size: CGFloat, _ weight: Weight, _ hex: UInt32, wraps: Bool) -> [Line] {
    let words = text.split(separator: " ")
    guard wraps, text.count > 14, words.count > 1 else { return [line(text, size, weight, hex)].compactMap { $0 } }
    let cuts = (1..<words.count).map { (words[..<$0].joined(separator: " "), words[$0...].joined(separator: " ")) }
    let best = cuts.min { max($0.0.count, $0.1.count) < max($1.0.count, $1.1.count) }!
    return [line(best.0, size, weight, hex), line(best.1, size, weight, hex)].compactMap { $0 }
  }
  private mutating func take(_ box: CGRect) -> Bool {
    guard box.maxX > 0, box.maxY > 0, box.minX < size.width, box.minY < size.height, !taken.contains(where: { $0.intersects(box) }) else { return false }
    taken.append(box)
    return true
  }
  /// The same name isn't written twice close to itself: neighbouring tiles both have it.
  private mutating func isNew(_ text: String, _ p: CGPoint, _ distance: CGFloat = 120) -> Bool {
    if near[text]?.contains(where: { hypot($0.x - p.x, $0.y - p.y) < distance }) == true { return false }
    return true
  }
  private func draw(_ line: Line, x: CGFloat, baseline: CGFloat) {
    context.saveGState()
    context.translateBy(x: x, y: baseline); context.scaleBy(x: 1, y: -1)
    context.setLineJoin(.round); context.textMatrix = .identity
    context.textPosition = .zero; CTLineDraw(line.edge, context)
    context.textPosition = .zero; CTLineDraw(line.fill, context)
    context.restoreGState()
  }
  /// Where it was written, or nil if there was no room.
  @discardableResult mutating func write(_ text: String, at p: CGPoint, _ size: CGFloat, _ weight: Weight, _ hex: UInt32, wraps: Bool = false, dot: CGFloat = 0) -> CGRect? {
    guard isNew(text, p) else { return nil }
    let all = lines(text, size, weight, hex, wraps: wraps), width = all.map(\.width).max() ?? 0, height = all.reduce(0) { $0 + $1.height }
    guard width > 0 else { return nil }
    let left = dot > 0 ? p.x + dot + 1 : p.x - width / 2
    let box = CGRect(x: dot > 0 ? p.x - dot : left, y: p.y - height / 2, width: dot > 0 ? width + 2 * dot + 1 : width, height: height)
    guard take(box.insetBy(dx: -4, dy: -2)) else { return nil }
    near[text, default: []].append(p)
    if dot > 0 {
      context.setFillColor(color(halo)); context.fillEllipse(in: CGRect(x: p.x - dot / 2 - 1, y: p.y - dot / 2 - 1, width: dot + 2, height: dot + 2))
      context.setFillColor(color(hex)); context.fillEllipse(in: CGRect(x: p.x - dot / 2, y: p.y - dot / 2, width: dot, height: dot))
    }
    var y = box.minY
    for line in all { draw(line, x: dot > 0 ? left : p.x - line.width / 2, baseline: y + line.ascent); y += line.height }
    return box
  }
  mutating func write(_ line: Line, along p: CGPoint, angle: CGFloat) -> Bool {
    let w = line.width / 2 + 2, h = line.height / 2
    // Boxes along the text, since a single one around slanted text would be far too large
    let steps = max(1, Int((line.width / line.height).rounded(.up)))
    let boxes = (0..<steps).map { i -> CGRect in
      let t = (CGFloat(i) + 0.5) / CGFloat(steps) * 2 - 1
      return CGRect(x: p.x + cos(angle) * w * t - h, y: p.y + sin(angle) * w * t - h, width: 2 * h, height: 2 * h)
    }
    guard !boxes.contains(where: { box in taken.contains { $0.intersects(box) } }) else { return false }
    taken += boxes
    context.saveGState()
    context.translateBy(x: p.x, y: p.y); context.rotate(by: angle)
    draw(line, x: -line.width / 2, baseline: line.ascent - line.height / 2)
    context.restoreGState()
    return true
  }
  mutating func sign(_ text: String, at p: CGPoint, _ hex: UInt32) -> Bool {
    let words = text.split(separator: " "), short = words.count == 2 && words[1].count < 4 && words[1].first!.isNumber ? String(words[1]) : text
    guard let line = Writing(size: size, halo: hex, context: context).line(short, 9, .semibold, 0xFFFFFF) else { return false }
    let box = CGRect(x: p.x - max(line.width + 7, 16) / 2, y: p.y - 7, width: max(line.width + 7, 16), height: 14)
    guard take(box.insetBy(dx: -2, dy: -2)) else { return false }
    context.setFillColor(color(0xFFFFFF)); context.addPath(CGPath(roundedRect: box.insetBy(dx: -1, dy: -1), cornerWidth: 4.5, cornerHeight: 4.5, transform: nil)); context.fillPath()
    context.setFillColor(color(hex)); context.addPath(CGPath(roundedRect: box, cornerWidth: 3.5, cornerHeight: 3.5, transform: nil)); context.fillPath()
    draw(line, x: p.x - line.width / 2, baseline: box.midY - line.height / 2 + line.ascent)
    return true
  }
  /// A round sign with the kind of the place, and its name to the right.
  mutating func place(_ f: Feature, at p: CGPoint, small: Bool, dark: Bool) -> CGRect? {
    guard isNew(f.name, p, 60), let style = Glyphs.style[f.extra] ?? Optional((0x8A8D93, "")) else { return nil }
    let r: CGFloat = small ? 7 : 9, sign = CGRect(x: p.x - r - 5, y: p.y - r - 4, width: 3 * r + 15, height: 2 * r + 8)
    guard !taken.contains(where: { $0.intersects(sign) }) else { return nil }
    let hex = dark ? Glyphs.lighter(style.0) : Glyphs.darker(style.0)
    let all = lines(f.name.count > 34 ? String(f.name.prefix(32)) + "…" : f.name, 10.5, .semibold, hex, wraps: true), width = all.map(\.width).max() ?? 0, height = all.reduce(0) { $0 + $1.height }
    let box = CGRect(x: p.x - r, y: p.y - max(r, height / 2), width: 2 * r + 3 + width, height: max(2 * r, height))
    guard take(box.insetBy(dx: -5, dy: -4)) else { return nil }
    near[f.name, default: []].append(p)
    context.setFillColor(color(0xFFFFFF, dark ? 0.25 : 1)); context.fillEllipse(in: CGRect(x: p.x - r - 1, y: p.y - r - 1, width: 2 * r + 2, height: 2 * r + 2))
    context.setFillColor(color(style.0)); context.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
    if let glyph = Glyphs.image(style.1) {
      let k = r * 1.25 / CGFloat(max(glyph.width, glyph.height)), w = CGFloat(glyph.width) * k, h = CGFloat(glyph.height) * k
      context.saveGState(); context.translateBy(x: p.x, y: p.y); context.scaleBy(x: 1, y: -1)
      context.draw(glyph, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
      context.restoreGState()
    }
    var y = p.y - height / 2
    for line in all { draw(line, x: p.x + r + 3, baseline: y + line.ascent); y += line.height }
    return box
  }
}

/// How places look: a color and an icon for each kind. The icons are tapsim's own set.
enum Glyphs {
  static let style: [String: (UInt32, String)] = [
    "Airport": (0x5B7FD4, "airplane"), "AmusementPark": (0xE0679E, "ticket.fill"), "Aquarium": (0xE0679E, "fish.fill"), "ATM": (0x8A8D93, "dollarsign"), "Bakery": (0xF09A37, "birthday.cake.fill"), "Bank": (0x8A8D93, "building.columns.fill"),
    "Beach": (0x3FA9D6, "figure.pool.swim"), "Brewery": (0xF09A37, "mug.fill"), "Cafe": (0xF09A37, "cup.and.saucer.fill"), "Campground": (0x4FA65A, "tent.fill"), "CarRental": (0x8A8D93, "car.fill"), "EVCharger": (0x3FAE5A, "bolt.fill"),
    "FireStation": (0xE25B4F, "flame.fill"), "FitnessCenter": (0x3FA9A0, "dumbbell.fill"), "FoodMarket": (0xE8B33A, "cart.fill"), "GasStation": (0x4B8FE0, "fuelpump.fill"), "Hospital": (0xE25B4F, "cross.fill"), "Hotel": (0x9A78D6, "bed.double.fill"),
    "Laundry": (0x8A8D93, "washer.fill"), "Library": (0xA9805A, "books.vertical.fill"), "Marina": (0x3FA9D6, "sailboat.fill"), "MovieTheater": (0xE0679E, "popcorn.fill"), "Museum": (0xE0679E, "building.columns.fill"), "NationalPark": (0x4FA65A, "tree.fill"),
    "Nightlife": (0xE0679E, "wineglass.fill"), "Park": (0x4FA65A, "tree.fill"), "Parking": (0x4B8FE0, "p.circle.fill"), "Pharmacy": (0xE25B4F, "pills.fill"), "Police": (0x5F6E8C, "shield.fill"), "PostOffice": (0x8A8D93, "envelope.fill"),
    "PublicTransport": (0x4B8FE0, "tram.fill"), "Restaurant": (0xF09A37, "fork.knife"), "Restroom": (0x9A78D6, "toilet.fill"), "School": (0xA9805A, "graduationcap.fill"), "Stadium": (0x4FA65A, "sportscourt.fill"), "Store": (0xE8B33A, "bag.fill"),
    "Theater": (0xE0679E, "theatermasks.fill"), "University": (0xA9805A, "graduationcap.fill"), "Winery": (0xE0679E, "wineglass.fill"), "Zoo": (0xE0679E, "pawprint.fill"),
  ]
  /// Lower is written first.
  static let importance: [String: Double] = {
    let groups: [[String]] = [["Airport", "Stadium", "Museum", "Hospital", "University", "Zoo", "Aquarium", "AmusementPark", "NationalPark"], ["PublicTransport", "Park", "Library", "Theater", "MovieTheater", "Beach", "Marina"],
                              ["Hotel", "School", "Restaurant", "Cafe", "Store", "FoodMarket", "Bakery", "Police", "FireStation", "PostOffice", "Winery", "Brewery"], ["Nightlife", "Pharmacy", "Bank", "GasStation", "FitnessCenter", "Campground", "EVCharger", "CarRental"], ["Laundry", "Parking", "ATM", "Restroom"]]
    return Dictionary(uniqueKeysWithValues: groups.enumerated().flatMap { i, names in names.map { ($0, 50 + 6 * Double(i)) } })
  }()
  static func darker(_ hex: UInt32) -> UInt32 { (hex >> 1 & 0x7F7F7F) + (hex >> 3 & 0x1F1F1F) + (hex >> 4 & 0x0F0F0F) }
  static func lighter(_ hex: UInt32) -> UInt32 { hex + ((0xFFFFFF - hex) >> 2 & 0x3F3F3F) }

  private static let lock = NSLock()
  private nonisolated(unsafe) static var images: [String: CGImage] = [:]
  static func image(_ name: String) -> CGImage? { lock.withLock { images[name] } }
  static func set(_ new: [String: CGImage]) { lock.withLock { images = new } }
}
