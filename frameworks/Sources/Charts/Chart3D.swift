import Foundation
import CoreGraphics
import Spatial
@_spi(Host) import SwiftUI
import simd

/// Where the eye is: around the chart, and above it. With an azimuth over 0 the left side is seen. All angles are measured on iOS 27.2 with test app 28.
public struct Chart3DPose: Hashable, Sendable {
  public var azimuth: Angle2D, inclination: Angle2D
  public init(azimuth: Angle2D, inclination: Angle2D) { (self.azimuth, self.inclination) = (azimuth, inclination) }
  private init(_ azimuth: Double, _ inclination: Double) { self.init(azimuth: .degrees(azimuth), inclination: .degrees(inclination)) }
  public static var `default`: Self { .init(-30, 15) }
  public static var front: Self { .init(0, 0) }
  public static var back: Self { .init(180, 0) }
  public static var left: Self { .init(90, 0) }
  public static var right: Self { .init(-90, 0) }
  public static var top: Self { .init(0, 89.9) }
  public static var bottom: Self { .init(0, -89.9) }
}
public struct Chart3DCameraProjection: Hashable, Sendable {
  let isPerspective: Bool
  public static var automatic: Self { .init(isPerspective: false) }
  public static var orthographic: Self { .init(isPerspective: false) }
  public static var perspective: Self { .init(isPerspective: true) }
}

public struct Chart3D<Content: Chart3DContent>: View {
  let content: Content
  @Environment(\.chartOptions) private var options
  public init(@Chart3DContentBuilder content: () -> Content) { self.content = content() }
  public init<Data: RandomAccessCollection, C: Chart3DContent>(_ data: Data, @Chart3DContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, Data.Element.ID, C>, Data.Element: Identifiable { self.content = ForEach(data, content: content) }
  public init<Data: RandomAccessCollection, ID: Hashable, C: Chart3DContent>(_ data: Data, id: KeyPath<Data.Element, ID>, @Chart3DContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, ID, C> { self.content = ForEach(data, id: id, content: content) }
  public var body: some View {
    let model = ChartModel(content._marks3D.filter { $0.kind == .point }, options)
    VStack(alignment: options.legend.alignment?.horizontal ?? .leading, spacing: options.legend.spacing ?? 4) {
      // Names get their own colors, but only a legend that is asked for.
      let hasLegend = options.legend.visibility == .visible || options.legend.visibility != .hidden && options.legend.content != nil, isFirst = options.legend.position == .top
      if hasLegend, isFirst { ChartLegendView(model: model) }
      Chart3DPlot(space: Space(content._marks3D, options, model))
      if hasLegend, !isFirst { ChartLegendView(model: model) }
    }
    .environment(\.chartOptions, ChartOptions())
  }
}

/// The marks in a box around the middle. Numbers have the same length on all sides, and the longest side is 1. x goes to the right, y up and z to the front.
@MainActor private struct Space {
  struct Side { let scale: Scale, room: ClosedRange<Double>, choice: ChartOptions.AxisChoice, title: ChartOptions.Title?
    /// How many numbers the side covers, but not for dates and names.
    var span: Double? { if case .continuous(let a, let b, false) = scale.domain, scale.type == .linear, a != b { abs(b - a) } else { nil } }
    func place(_ value: _ChartValue) -> Double? { scale.part(value).map { room.lowerBound + $0 * (room.upperBound - room.lowerBound) } }
  }
  let marks: [_ChartMark], sides: [Side], model: ChartModel, pose: Binding<Chart3DPose>?, firstPose: Chart3DPose, projection: Chart3DCameraProjection
  var low: SIMD3<Double> { .init(sides[0].room.lowerBound, sides[1].room.lowerBound, sides[2].room.lowerBound) }
  var high: SIMD3<Double> { .init(sides[0].room.upperBound, sides[1].room.upperBound, sides[2].room.upperBound) }

  init(_ marks: [_ChartMark], _ options: ChartOptions, _ model: ChartModel) {
    (self.marks, self.model, pose, firstPose, projection) = (marks, model, options.pose, options.firstPose ?? .default, options.projection)
    func side(_ data: [_ChartDatum], _ scale: ScaleOptions, _ axis: ChartOptions.AxisChoice, _ title: ChartOptions.Title?) -> Side {
      // A function alone is shown from -1 to 1.
      let data = data.isEmpty ? [_ChartDatum(value: .number(-1), end: .number(1))] : data
      // The box ends at the data, not at the next round number.
      return Side(scale: Scale(data, scale, axis: .hidden, isVertical: false, startsAtZero: false, hasBands: false), room: scale.room ?? -0.5...0.5, choice: axis, title: title)
    }
    let x = side(marks.compactMap(\.x), options.x, options.xAxis, options.xTitle), z = side(marks.compactMap(\.z), options.z, options.zAxis, options.zTitle)
    var heights = marks.compactMap(\.y)
    if options.y.domain == nil {
      for function in marks.compactMap(\.solid.function) {
        let values = Self.samples(function, x, z, count: 16).flatMap { $0 }.filter(\.isFinite)
        if let low = values.min(), let high = values.max() { heights.append(.init(value: .number(min(low, -1)), end: .number(max(high, 1)))) }
      }
    }
    let all = [x, side(heights, options.y, options.yAxis, options.yTitle), z], rooms = [options.x.room, options.y.room, options.z.room], longest = all.compactMap(\.span).max() ?? 1
    sides = zip(all, rooms).map { side, room in
      guard room == nil, let span = side.span else { return side }
      return Side(scale: side.scale, room: -span / longest / 2...span / longest / 2, choice: side.choice, title: side.title)
    }
  }
  static func samples(_ function: (Double, Double) -> Double, _ x: Side, _ z: Side, count: Int) -> [[Double]] {
    func value(_ side: Side, _ i: Int) -> Double { side.scale.value(at: Double(i) / Double(count), in: 1)?.number ?? 0 }
    return (0...count).map { j in (0...count).map { i in function(value(x, i), value(z, j)) } }
  }
}

/// The surfaces and symbols of a chart as triangles, which stay the same while it is turned.
private struct Mesh {
  struct Corner { var place: SIMD3<Double>, normal: SIMD3<Double>, color: SIMD4<Float>, roughness: Float, metalness: Float, isNormal = false }
  struct Line { var from: SIMD3<Double>, to: SIMD3<Double>, color: SIMD4<Float> }
  var corners: [Corner] = [], lines: [Line] = []

  @MainActor init(_ space: Space, _ environment: EnvironmentValues) {
    var looks: [_ChartValue: Look] = [:]
    for mark in space.marks {
      let look: Look
      if let name = mark.styleBy?.value {
        look = looks[name] ?? Look(space.model.style(for: name), environment)
        looks[name] = look
      } else { look = Look(mark.style ?? AnyShapeStyle(Color.blue), environment) }
      if let function = mark.solid.function { surface(function, mark, look, space, environment); continue }
      let data = [mark.x, mark.y, mark.z]
      var from = SIMD3<Double>(), to = SIMD3<Double>(), isWhole = true
      for i in 0..<3 {
        guard let datum = data[i], let a = space.sides[i].place(datum.value) else { isWhole = false; break }
        (from[i], to[i]) = (a, datum.end.flatMap { space.sides[i].place($0) } ?? a)
      }
      guard isWhole else { continue }
      switch mark.kind {
      case .rule: lines.append(.init(from: from, to: to, color: look.color(0.5, 0.5)))
      case .rectangle:
        let flat = (0..<3).first { from[$0] == to[$0] } ?? 2, a = (flat + 1) % 3, b = (flat + 2) % 3
        var normal = SIMD3<Double>(), second = from, last = from
        normal[flat] = 1; second[a] = to[a]; last[b] = to[b]
        quad(from, second, to, last, normal, mark, look)
      default: symbol(at: (from + to) / 2, mark, look)
      }
    }
  }
  private mutating func quad(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ c: SIMD3<Double>, _ d: SIMD3<Double>, _ normal: SIMD3<Double>, _ mark: _ChartMark, _ look: Look) {
    for (place, u, v) in [(a, 0.0, 0.0), (b, 1, 0), (c, 1, 1), (a, 0, 0), (c, 1, 1), (d, 0, 1)] { add(place, normal, look.color(u, v), mark) }
  }
  private mutating func add(_ place: SIMD3<Double>, _ normal: SIMD3<Double>, _ color: SIMD4<Float>, _ mark: _ChartMark) {
    corners.append(.init(place: place, normal: normal, color: color, roughness: Float(mark.solid.roughness), metalness: Float(mark.solid.metalness)))
  }
  private mutating func symbol(at middle: SIMD3<Double>, _ mark: _ChartMark, _ look: Look) {
    let size = Double(mark.solid.size ?? 1 / 64)
    for corner in (size > 0.05 ? Self.large : Self.small)[mark.solid.shape.kind]! {
      let (place, normal) = mark.solid.turn.map { ($0.quaternion.act(corner.0), $0.quaternion.act(corner.1)) } ?? corner
      add(middle + place * size, normal, look.color(0.5 + corner.0.x, 0.5 - corner.0.y), mark)
    }
  }
  private static let small = shapes(around: 16), large = shapes(around: 32)
  private static func shapes(around: Int) -> [BasicChart3DSymbolShape.Kind: [(SIMD3<Double>, SIMD3<Double>)]] { .init(uniqueKeysWithValues: [.sphere, .cube, .cone, .cylinder].map { ($0, shape($0, around)) }) }
  /// The corners of a symbol of the size 1, with the way that its side faces there. As in Apple's, the size is a sphere's radius, but the height and width of a cube and
  /// a cylinder. A cone is as high as its size and two thirds as wide.
  private static func shape(_ kind: BasicChart3DSymbolShape.Kind, _ around: Int) -> [(SIMD3<Double>, SIMD3<Double>)] {
    var result: [(SIMD3<Double>, SIMD3<Double>)] = []
    func rim(_ i: Int, _ y: Double, _ r: Double) -> SIMD3<Double> { let a = 2 * .pi * Double(i) / Double(around); return .init(cos(a) * r, y, sin(a) * r) }
    switch kind {
    case .sphere:
      let rows = around / 2
      func point(_ i: Int, _ j: Int) -> (SIMD3<Double>, SIMD3<Double>) { let a = .pi * Double(j) / Double(rows), p = rim(i, cos(a), sin(a)); return (p, p) }
      for j in 0..<rows { for i in 0..<around {
        let a = point(i, j), b = point(i + 1, j), c = point(i + 1, j + 1), d = point(i, j + 1)
        if j > 0 { result += [a, b, c] }
        if j < rows - 1 { result += [a, c, d] }
      } }
    case .cube:
      for side in 0..<3 { for sign in [-1.0, 1] {
        var normal = SIMD3<Double>(), u = normal, v = normal
        normal[side] = sign; u[(side + 1) % 3] = 0.5; v[(side + 2) % 3] = 0.5
        let n = normal * 0.5
        for p in [n - u - v, n + u - v, n + u + v, n - u - v, n + u + v, n - u + v] { result.append((p, normal)) }
      } }
    case .cone, .cylinder:
      let isCone = kind == .cone, up = SIMD3<Double>(0, 1, 0), top = up * 0.5, r = isCone ? 1.0 / 3 : 0.5
      for i in 0..<around {
        let a = rim(i, -0.5, r), b = rim(i + 1, -0.5, r), c = isCone ? top : rim(i + 1, 0.5, r), d = isCone ? top : rim(i, 0.5, r)
        func side(_ i: Double) -> SIMD3<Double> { let t = 2 * .pi * i / Double(around); return simd_normalize(SIMD3<Double>(cos(t), isCone ? 1.0 / 3 : 0, sin(t))) }
        let (na, nb) = (side(Double(i)), side(Double(i + 1)))
        result += [(a, na), (b, nb), (c, nb)]
        if !isCone { result += [(a, na), (c, nb), (d, na), (top, up), (c, up), (d, up)] }
        result += [(-top, -up), (a, -up), (b, -up)]
      }
    }
    return result
  }
  @MainActor private mutating func surface(_ function: (Double, Double) -> Double, _ mark: _ChartMark, _ look: Look, _ space: Space, _ environment: EnvironmentValues) {
    let count = 64, heights = Space.samples(function, space.sides[0], space.sides[2], count: count), side = space.sides[1], low = space.low, high = space.high
    let places: [[SIMD3<Double>?]] = heights.enumerated().map { j, row in row.enumerated().map { i, value in
      let part = SIMD2(Double(i), Double(j)) / Double(count)
      return value.isFinite ? side.place(.number(value)).map { .init(low.x + part.x * (high.x - low.x), $0, low.z + part.y * (high.z - low.z)) } : nil
    } }
    func at(_ i: Int, _ j: Int) -> SIMD3<Double>? { places[min(max(j, 0), count)][min(max(i, 0), count)] }
    let style = mark.solid.surface
    let stops = style.map { style -> [(Double, SIMD4<Float>)] in
      if let own = style.gradient { return own.stops.map { (Double($0.location), Look.plain($0.color, environment)) } }
      return Look.heights
    } ?? []
    // By themselves the colors belong to places, not to values: in a flat box only those of the middle show.
    let (bottom, top) = style?.range.map { (side.place(.number(Double($0.lowerBound))) ?? low.y, side.place(.number(Double($0.upperBound))) ?? high.y) } ?? (-0.5, 0.5)
    var made: [[Corner?]] = []
    for j in 0...count {
      made.append((0...count).map { i in
        guard let place = at(i, j) else { return nil }
        let across = (at(i + 1, j) ?? place) - (at(i - 1, j) ?? place), along = (at(i, j + 1) ?? place) - (at(i, j - 1) ?? place), cross = simd_cross(along, across)
        let normal = simd_length(cross) > 0 ? simd_normalize(cross) : SIMD3(0, 1, 0)
        let color: SIMD4<Float>
        if let style {
          if style.isNormal { color = .one } else { color = Look.mix(stops, (place.y - bottom) / max(top - bottom, 1e-9)) }
        } else { color = look.color(Double(i) / Double(count), Double(j) / Double(count)) }
        return Corner(place: place, normal: normal, color: color, roughness: Float(mark.solid.roughness), metalness: Float(mark.solid.metalness), isNormal: style?.isNormal == true)
      })
    }
    for j in 0..<count { for i in 0..<count {
      guard let a = made[j][i], let b = made[j][i + 1], let c = made[j + 1][i + 1], let d = made[j + 1][i] else { continue }
      for triangle in [[a, b, c], [a, c, d]] { clip(triangle, low.y, high.y) }
    } }
  }
  /// Leaves out what lies above or below the box.
  private mutating func clip(_ triangle: [Corner], _ low: Double, _ high: Double) {
    if triangle.allSatisfy({ $0.place.y >= low - 1e-9 && $0.place.y <= high + 1e-9 }) { corners += triangle; return }
    var shape = triangle
    for (edge, sign) in [(low, 1.0), (high, -1.0)] {
      var next: [Corner] = []
      for (i, a) in shape.enumerated() {
        let b = shape[(i + 1) % shape.count], da = (a.place.y - edge) * sign, db = (b.place.y - edge) * sign
        if da >= 0 { next.append(a) }
        if (da >= 0) != (db >= 0) {
          let t = da / (da - db)
          next.append(.init(place: a.place + (b.place - a.place) * t, normal: a.normal + (b.normal - a.normal) * t, color: a.color + (b.color - a.color) * Float(t), roughness: a.roughness, metalness: a.metalness, isNormal: a.isNormal))
        }
      }
      shape = next
      if shape.count < 3 { return }
    }
    for i in 1..<shape.count - 1 { corners += [shape[0], shape[i], shape[i + 1]] }
  }
}

/// A style as colors: one, or a small picture of a gradient.
private struct Look {
  private static let size = 33
  let pixels: [SIMD4<Float>]
  @MainActor init(_ style: AnyShapeStyle, _ environment: EnvironmentValues) {
    if let color = style._color { pixels = [Self.plain(color, environment)]; return }
    let size = CGFloat(Self.size)
    let renderer = ImageRenderer(content: Rectangle().fill(style).frame(width: size, height: size).environment(\.colorScheme, environment.colorScheme))
    guard let image = renderer.cgImage, image.bitsPerPixel == 32, let data = image.dataProvider?.data as Data?, data.count >= image.bytesPerRow * image.height, image.width == Self.size else { pixels = [Self.plain(.blue, environment)]; return }
    let all = (0..<Self.size * Self.size).map { i -> SIMD4<Float> in
      let o = i / Self.size * image.bytesPerRow + i % Self.size * 4
      return SIMD4(Float(data[o]), Float(data[o + 1]), Float(data[o + 2]), Float(data[o + 3])) / 255
    }
    pixels = all.allSatisfy { $0 == all[0] } ? [all[0]] : all
  }
  func color(_ u: Double, _ v: Double) -> SIMD4<Float> {
    guard pixels.count > 1 else { return pixels[0] }
    let last = Double(Self.size - 1)
    return pixels[Int(min(max(v, 0), 1) * last + 0.5) * Self.size + Int(min(max(u, 0), 1) * last + 0.5)]
  }
  static func plain(_ color: Color, _ environment: EnvironmentValues) -> SIMD4<Float> {
    let c = color.resolve(in: environment)
    return .init(c.red * c.opacity, c.green * c.opacity, c.blue * c.opacity, c.opacity)
  }
  /// The colors of a surface by its height, across the length 1 around the middle. The middle half is measured on iOS 27.2, the ends are a guess. Some are brighter than a screen's
  /// brightest, and the light makes them darker.
  static let heights: [(Double, SIMD4<Float>)] = [(0, 0, 130, 280), (0.25, 0, 195, 260), (0.3125, 0, 245, 204), (0.375, 0, 282, 148), (0.4375, 89, 301, 76), (0.5, 166, 300, 0), (0.5625, 220, 275, 0),
    (0.625, 267, 233, 13), (0.6875, 288, 178, 18), (0.75, 281, 117, 0), (1, 255, 56, 60)].map { ($0.0, SIMD4($0.1, $0.2, $0.3, 255) / 255) }
  static func mix(_ stops: [(Double, SIMD4<Float>)], _ part: Double) -> SIMD4<Float> {
    guard let next = stops.firstIndex(where: { $0.0 >= part }) else { return stops.last?.1 ?? .zero }
    guard next > 0 else { return stops[0].1 }
    let (a, b) = (stops[next - 1], stops[next])
    return a.1 + (b.1 - a.1) * Float((part - a.0) / max(b.0 - a.0, 1e-9))
  }
}

/// How places in the box fall on the screen: the length 1 is half as long as the chart is high.
private struct Eye {
  let right: SIMD3<Double>, up: SIMD3<Double>, toEye: SIMD3<Double>, middle: SIMD3<Double>, scale: Double, size: CGSize, distance: Double?
  init(_ pose: Chart3DPose, low: SIMD3<Double>, high: SIMD3<Double>, isPerspective: Bool, size: CGSize) {
    let (a, i) = (pose.azimuth.radians, pose.inclination.radians)
    right = .init(cos(a), 0, sin(a))
    up = .init(sin(a) * sin(i), cos(i), -cos(a) * sin(i))
    toEye = .init(-sin(a) * cos(i), sin(i), cos(a) * cos(i))
    middle = (low + high) / 2
    self.size = size
    distance = isPerspective ? 3.21 : nil
    scale = size.height / 2 * (isPerspective ? 0.968 : 1)
  }
  /// The place in points, and how near it is.
  func place(_ p: SIMD3<Double>) -> (CGPoint, Double) {
    let p = p - middle, depth = simd_dot(p, toEye), zoom = distance.map { $0 / max($0 - depth, 0.05) } ?? 1
    return (CGPoint(x: size.width / 2 + simd_dot(p, right) * scale * zoom, y: size.height / 2 - simd_dot(p, up) * scale * zoom), distance == nil ? depth : zoom)
  }
  func toEye(from p: SIMD3<Double>) -> SIMD3<Double> { distance.map { simd_normalize(toEye * $0 - (p - middle)) } ?? toEye }
}

/// The light in a chart, which stays around the chart as in a room while the eye turns. Fitted to 24 pictures of test app 28 on iOS 27.2, where it is off by
/// about 6 of 255 steps: what reaches a side goes by where it faces, and what it mirrors by where the eye's ray goes on from there.
private enum Light {
  private static let diffuse: [Float] = [0.795, 0.093, 0.419, 0.359, -0.170, -0.011, -0.021, -0.021, 0.296]
  private static let mirrored: [Float] = [0.027, 0.009, 0.087, 0.026, 0.076, 0.005, -0.082, 0.000, -0.091, 0.000, -0.011, -0.031, 0.020, 0.010, 0.003, 0.034, 0.043, -0.025, -0.111, 0.158, -0.144, -0.008, 0.017, 0.017, 0.019]
  private static let grazing: [Float] = [0.097, -0.198, -0.198, -0.304, -0.340, -0.142, -0.487, 0.397, 1.003]
  /// The sum of c * x^i * y^j * z^k with i + j + k up to `order`, where k is 0 or 1.
  @inline(__always) private static func sum(_ c: UnsafePointer<Float>, _ d: SIMD3<Float>, _ order: Int) -> Float {
    var result: Float = 0, at = 0, px: Float = 1
    for i in 0...order {
      var row: Float = 0, py: Float = 1
      for j in 0...order - i {
        row += py * c[at]; at += 1
        if i + j < order { row += py * d.z * c[at]; at += 1 }
        py *= d.y
      }
      result += row * px; px *= d.x
    }
    return result
  }
  private static let toLinear = (0...306).map { i -> Float in let c = Float(i) / 255; return c <= 0.04045 ? c / 12.92 : powf((c + 0.055) / 1.055, 2.4) }
  private static let toBytes = (0...4096).map { i -> Float in let c = Float(i) / 4096; return c <= 0.0031308 ? c * 12.92 : 1.055 * powf(c, 1 / 2.4) - 0.055 }
  /// Two long lamps, which only smooth sides show.
  private static let lamps: [(middle: SIMD3<Float>, along: SIMD3<Float>, across: SIMD3<Float>)] = [(-47, 34, 18), (-14, 44, 14)].map { (azimuth: Float, height: Float, tilt: Float) in
    let a = azimuth * .pi / 180, h = height * .pi / 180, t = tilt * .pi / 180
    let middle = SIMD3(sin(a) * cos(h), sin(h), cos(a) * cos(h)), side = SIMD3(cos(a), 0, -sin(a)), up = simd_cross(middle, side)
    return (middle, side * cos(t) + up * sin(t), up * cos(t) - side * sin(t))
  }
  static func color(_ corner: Mesh.Corner, _ toEye: SIMD3<Float>) -> SIMD4<Float> {
    var normal = SIMD3<Float>(corner.normal), facing = simd_dot(normal, toEye)
    // Both sides of a surface can be seen.
    if facing < 0 { normal = -normal; facing = -facing }
    let alpha = corner.color.w
    guard alpha > 0 else { return .zero }
    var plain = SIMD3(corner.color.x, corner.color.y, corner.color.z) / alpha
    if corner.isNormal { plain = SIMD3(0.73, 0.76, 0.82) + normal.x * SIMD3(0.01, -0.29, 0.01) + normal.y * SIMD3(0.32, -0.11, -0.06) + normal.z * SIMD3(0, 0.04, 0.23) }
    plain = simd_clamp(plain, .zero, SIMD3(repeating: 1.2)) * 255
    let red = toLinear[Int(plain.x + 0.5)], green = toLinear[Int(plain.y + 0.5)], blue = toLinear[Int(plain.z + 0.5)]
    let base = red * SIMD3(0.960, 0.012, -0.004) + green * SIMD3(0.096, 1.007, 0.027) + blue * SIMD3(0.002, -0.015, 1.025)
    let ray = 2 * facing * normal - toEye, edge = 1 - min(facing, 1), edge2 = edge * edge
    var shine = max(sum(mirrored, ray, 4) + edge2 * edge2 * edge * sum(grazing, ray, 2), 0)
    let smooth = max(1 - corner.roughness / 0.6, 0)
    if smooth > 0 {
      for lamp in lamps where simd_dot(ray, lamp.middle) > 0.8 {
        let a = simd_dot(ray, lamp.along) / 0.15, b = simd_dot(ray, lamp.across) / 0.045, q = a * a + b * b
        shine += 0.9 * smooth * smooth / (1 + q * q * q)
      }
    }
    var light = base * max(sum(diffuse, normal, 2), 0) * (1 - corner.metalness) + SIMD3(repeating: shine) * (1 - corner.metalness)
    if corner.metalness > 0 { light += base * (max(sum(diffuse, ray, 2), 0) + shine) * corner.metalness }
    light = simd_min(light / (1 + 0.55 * light), .one) * 4096
    return SIMD4(toBytes[Int(light.x)], toBytes[Int(light.y)], toBytes[Int(light.z)], 1) * alpha
  }
}

private struct Chart3DPlot: View {
  let space: Space
  @Environment(\.self) private var environment
  @State private var own: Chart3DPose?
  @State private var start: Chart3DPose?
  @State private var pace = Pace()
  private var pose: Binding<Chart3DPose> { space.pose ?? Binding { own ?? space.firstPose } set: { own = $0 } }

  var body: some View {
    let mesh = Mesh(space, environment), ticks = space.sides.map(ticks)
    GeometryReader { room in
      let eye = Eye(pose.wrappedValue, low: space.low, high: space.high, isPerspective: space.projection.isPerspective, size: room.size), labels = labels(eye, ticks)
      // Values hang below the box, so the marks hide them from above but not from far below.
      let isBelow = eye.toEye.y < -0.5
      ZStack(alignment: .topLeading) {
        if !isBelow { ForEach(labels) { label in label.view.fixedSize().position(label.place) } }
        Canvas { context, _ in lines(&context, eye, ticks, isNear: false) }
        if let image = picture(mesh, eye) { image.resizable().frame(width: room.size.width, height: room.size.height).accessibilityHidden(true) }
        Canvas { context, _ in lines(&context, eye, ticks, isNear: true) }
        if isBelow { ForEach(labels) { label in label.view.fixedSize().position(label.place) } }
      }
      .clipped()
      .contentShape(Rectangle())
      .gesture(turning)
    }
    .frame(minWidth: 100, minHeight: 100)
    .accessibilityElement(children: .combine)
  }

  /// A degree for each point, and never quite over the top.
  private var turning: some Gesture {
    DragGesture(minimumDistance: 4)
      .onChanged { drag in
        let from = start ?? pose.wrappedValue
        if start == nil { (start, pace.slow) = (from, 0) }
        pose.wrappedValue = .init(azimuth: .degrees(from.azimuth.degrees + drag.translation.width), inclination: .degrees(min(max(from.inclination.degrees + drag.translation.height, -89.9), 89.9)))
      }
      .onEnded { _ in start = nil }
  }

  /// Counts pictures that took longer than half a frame. After three, a chart gets half as many pixels each way until the finger lifts.
  private final class Pace { var slow = 0 }

  private func picture(_ mesh: Mesh, _ eye: Eye) -> Image? {
    let began = DispatchTime.now().uptimeNanoseconds, isMoving = start != nil
    defer { if isMoving, DispatchTime.now().uptimeNanoseconds - began > 8_000_000 { pace.slow += 1 } }
    let scale = isMoving && pace.slow >= 3 ? 1.5 : environment.displayScale, width = Int(eye.size.width * scale), height = Int(eye.size.height * scale)
    guard width > 0, height > 0, width < 5000, height < 5000, !mesh.corners.isEmpty || !mesh.lines.isEmpty else { return nil }
    let full = scale * 2, count = mesh.corners.count, part = 1024
    var corners = [Raster3D.Vertex](unsafeUninitializedCapacity: count) { target, made in
      let target = Room(start: target.baseAddress!)
      DispatchQueue.concurrentPerform(iterations: (count + part - 1) / part) { p in
        for i in p * part..<min((p + 1) * part, count) {
          let corner = mesh.corners[i], (place, depth) = eye.place(corner.place)
          (target.start + i).initialize(to: .init(x: Float(place.x * full), y: Float(place.y * full), depth: Float(depth), color: Light.color(corner, SIMD3<Float>(eye.toEye(from: corner.place)))))
        }
      }
      made = count
    }
    let wide = eye.size.height / 2 * Self.thin * full / 2
    for line in mesh.lines {
      let (a, da) = eye.place(line.from), (b, db) = eye.place(line.to), length = hypot(b.x - a.x, b.y - a.y)
      guard length > 0 else { continue }
      let side = CGPoint(x: -(b.y - a.y) / length * wide, y: (b.x - a.x) / length * wide)
      let color = Light.color(.init(place: line.from, normal: eye.toEye, color: line.color, roughness: 1, metalness: 0), SIMD3<Float>(eye.toEye))
      func corner(_ p: CGPoint, _ depth: Double, _ sign: Double) -> Raster3D.Vertex { .init(x: Float(p.x * full + side.x * sign), y: Float(p.y * full + side.y * sign), depth: Float(depth), color: color) }
      corners += [corner(a, da, -1), corner(a, da, 1), corner(b, db, 1), corner(a, da, -1), corner(b, db, 1), corner(b, db, -1)]
    }
    guard let image = Raster3D.draw(corners, width: width, height: height) else { return nil }
    return Image(decorative: image, scale: scale)
  }
  private struct Room: @unchecked Sendable { let start: UnsafeMutablePointer<Raster3D.Vertex> }

  // MARK: The box. All its lengths are parts of the length 1, so a large chart also has large values.

  private static let thin = 0.0027, thick = 0.0054, tick = 0.03, toLabel = 0.0735, toTitle = 0.146, toSideTitle = 0.211, letters = 0.061

  private typealias Tick = (place: Double, value: _ChartValue, elements: [_AxisElement])
  private func ticks(_ side: Space.Side) -> [Tick] {
    let sets: [_AxisMarkSet]
    switch side.choice {
    case .hidden: return []
    case .automatic: sets = [.init(position: .automatic, values: .automatic, make: nil)]
    case .sets(let own): sets = own
    }
    return sets.flatMap { set -> [Tick] in
      let values: [_ChartValue]
      if case .automatic(nil, nil) = set.values.kind, let span = side.span, case .continuous(let a, let b, _) = side.scale.domain {
        // Up to four steps, and nothing at the ends.
        let size = pow(10, log10(span / 4).rounded(.down)), step = [1, 2, 5, 10].first { span / ($0 * size) <= 4 + 1e-9 }! * size, first = Int((min(a, b) / step + 1e-6).rounded(.up)), last = Int((max(a, b) / step - 1e-6).rounded(.down))
        values = first <= last ? (first...last).map { .number(Double($0) * step) }.filter { abs($0.number! - a) > step * 1e-6 && abs($0.number! - b) > step * 1e-6 } : []
      } else { values = side.scale.ticks(set.values).0 }
      return values.enumerated().compactMap { index, value -> Tick? in
        guard let part = side.scale.part(value), part > -1e-6, part < 1 + 1e-6, let place = side.place(value) else { return nil }
        return (place, value, set.make?(AxisValue(index: index, count: values.count, value: value)) ?? AxisGridLine()._elements + AxisTick()._elements + AxisValueLabel()._elements)
      }
    }
  }
  /// The edge that shows an axis: for x and z the lower one in front, for y the one at the left or right that keeps its place while the chart turns by a quarter.
  /// With it, the way to its values, which is also the way of its ticks.
  private func edge(_ axis: Int, _ eye: Eye) -> (from: SIMD3<Double>, to: SIMD3<Double>, out: SIMD3<Double>) {
    let (low, high) = (space.low, space.high), isRight = eye.toEye.x > -1e-9, isFront = eye.toEye.z > -1e-9
    var from = low, out = SIMD3<Double>(0, -1, 0)
    switch axis {
    case 0: from.z = isFront ? high.z : low.z
    case 1:
      from.x = isRight ? low.x : high.x; from.z = isFront ? high.z : low.z
      out = .init(isRight ? -1 : 1, 0, isFront ? 1 : -1) * 0.5.squareRoot()
    default: from.x = isRight ? high.x : low.x
    }
    var to = from
    to[axis] = high[axis]
    return (from, to, out)
  }
  /// The edges of the box, a line for each value on the three far sides, and the ticks. The edges that touch a near side lie over the marks.
  private func lines(_ context: inout GraphicsContext, _ eye: Eye, _ ticks: [[Tick]], isNear: Bool) {
    let (low, high) = (space.low, space.high), isLight = environment.colorScheme == .light
    let color = isLight ? Color(red: 60 / 255, green: 60 / 255, blue: 71 / 255).opacity(0.374) : Color(red: 235 / 255, green: 235 / 255, blue: 245 / 255).opacity(0.553)
    func line(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ width: Double) {
      let (from, near) = eye.place(a), (to, far) = eye.place(b), zoom = eye.distance == nil ? 1 : (near + far) / 2
      context.stroke(Path { $0.move(to: from); $0.addLine(to: to) }, with: .color(color), lineWidth: width * eye.scale * zoom)
    }
    for axis in 0..<3 {
      let (a, b) = ((axis + 1) % 3, (axis + 2) % 3)
      for (isHighA, isHighB) in [(false, false), (false, true), (true, false), (true, true)] {
        guard (isHighA == (eye.toEye[a] >= 0) || isHighB == (eye.toEye[b] >= 0)) == isNear else { continue }
        var from = low
        from[a] = isHighA ? high[a] : low[a]; from[b] = isHighB ? high[b] : low[b]
        var to = from
        to[axis] = high[axis]
        line(from, to, Self.thick)
      }
    }
    guard !isNear else { return }
    for wall in 0..<3 where abs(eye.toEye[wall]) > 0.02 {
      let far = eye.toEye[wall] > 0 ? low[wall] : high[wall]
      for (axis, other) in [((wall + 1) % 3, (wall + 2) % 3), ((wall + 2) % 3, (wall + 1) % 3)] {
        for tick in ticks[axis] where tick.elements.contains(where: { if case .line = $0.kind { true } else { false } }) {
          var from = SIMD3<Double>()
          from[wall] = far; from[axis] = tick.place; from[other] = low[other]
          var to = from
          to[other] = high[other]
          line(from, to, Self.thin)
        }
      }
    }
    for axis in 0..<3 where abs(eye.toEye[axis]) < 0.98 {
      let edge = edge(axis, eye)
      for tick in ticks[axis] where tick.elements.contains(where: { if case .tick = $0.kind { true } else { false } }) {
        var from = edge.from
        from[axis] = tick.place
        line(from, from + edge.out * Self.tick, Self.thick)
      }
    }
  }
  private struct Label: Identifiable { let id: String, view: AnyView, place: CGPoint }
  /// The values and names of the axes. They stay upright, and lie over each other when there is no room.
  private func labels(_ eye: Eye, _ ticks: [[Tick]]) -> [Label] {
    let font = Font.system(size: Self.letters * eye.scale, weight: .light)
    var result: [Label] = []
    for axis in 0..<3 where abs(eye.toEye[axis]) < 0.98 {
      let edge = edge(axis, eye)
      func add(_ id: String, _ view: AnyView, _ font: Font, _ style: AnyShapeStyle, _ place: SIMD3<Double>) {
        let spot = eye.place(place).0
        result.append(.init(id: id, view: AnyView(view.font(font).foregroundStyle(style)), place: CGPoint(x: spot.x + 0.004 * eye.scale, y: spot.y - 0.002 * eye.scale)))
      }
      for (index, mark) in ticks[axis].enumerated() {
        for element in mark.elements {
          guard case .label(let make, _) = element.kind else { continue }
          var place = edge.from
          place[axis] = mark.place
          add("\(axis) \(index)", make?(mark.value, nil) ?? AnyView(AxisText.text(mark.value, nil)), element.font ?? font, element.style ?? AnyShapeStyle(.primary), place + edge.out * Self.toLabel)
        }
      }
      // Without `chartXAxisLabel` an axis is called X, Y or Z, whatever its values are called.
      let own = Text(verbatim: ["X", "Y", "Z"][axis])
      if space.sides[axis].title != nil || !ticks[axis].isEmpty {
        add("\(axis) title", space.sides[axis].title?.view ?? AnyView(own), font, AnyShapeStyle(.primary), (edge.from + edge.to) / 2 + edge.out * (axis == 1 ? Self.toSideTitle : Self.toTitle))
      }
    }
    return result
  }
}

extension View {
  /// The chart changes the binding when a finger turns it.
  public func chart3DPose(_ pose: Binding<Chart3DPose>) -> some View { chartOption { $0.pose = pose } }
  public func chart3DPose(_ pose: Chart3DPose) -> some View { chartOption { $0.pose = nil; $0.firstPose = pose } }
  public func chart3DCameraProjection(_ projection: Chart3DCameraProjection) -> some View { chartOption { $0.projection = projection } }

  public func chartXScale<D: ScaleDomain>(domain: D, range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.x = .init(domain: domain._domain, type: type ?? $0.x.type, room: range) } }
  public func chartYScale<D: ScaleDomain>(domain: D, range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.y = .init(domain: domain._domain, type: type ?? $0.y.type, room: range) } }
  public func chartXScale(range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.x.room = range; $0.x.type = type ?? $0.x.type } }
  public func chartYScale(range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.y.room = range; $0.y.type = type ?? $0.y.type } }
  public func chartZScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View { chartOption { $0.z = .init(domain: domain._domain, type: type ?? $0.z.type, room: $0.z.room) } }
  public func chartZScale<D: ScaleDomain>(domain: D, range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.z = .init(domain: domain._domain, type: type ?? $0.z.type, room: range) } }
  public func chartZScale(range: ClosedRange<Double>, type: ScaleType? = nil) -> some View { chartOption { $0.z.room = range; $0.z.type = type ?? $0.z.type } }

  public func chartZAxis(_ visibility: Visibility) -> some View { chartOption { if visibility != .automatic { $0.hidesZ = visibility == .hidden } } }
  public func chartZAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { let sets = content()._sets; return chartOption { $0.zSets = sets } }
  public func chartZAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View {
    let title = ChartOptions.Title(view: AnyView(content()), position: position, alignment: alignment, spacing: spacing)
    return chartOption { $0.zTitle = title }
  }
  public func chartZAxisLabel(_ label: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartZAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
  @_disfavoredOverload public func chartZAxisLabel<S: StringProtocol>(_ label: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartZAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
}
