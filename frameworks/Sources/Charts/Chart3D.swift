import Foundation
import CoreGraphics
import Spatial
@_spi(Host) import SwiftUI
import simd

/// Where the eye is: around the chart, and above it.
public struct Chart3DPose: Hashable, Sendable {
  public var azimuth: Angle2D, inclination: Angle2D
  public init(azimuth: Angle2D, inclination: Angle2D) { (self.azimuth, self.inclination) = (azimuth, inclination) }
  private init(_ azimuth: Double, _ inclination: Double) { self.init(azimuth: .degrees(azimuth), inclination: .degrees(inclination)) }
  public static var `default`: Self { .init(30, 20) }
  public static var front: Self { .init(0, 0) }
  public static var back: Self { .init(180, 0) }
  public static var left: Self { .init(-90, 0) }
  public static var right: Self { .init(90, 0) }
  public static var top: Self { .init(0, 90) }
  public static var bottom: Self { .init(0, -90) }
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
      let hasLegend = options.legend.visibility != .hidden && (options.legend.content != nil || !model.styleNames.isEmpty), isFirst = options.legend.position == .top
      if hasLegend, isFirst { ChartLegendView(model: model) }
      Chart3DPlot(space: Space(content._marks3D, options, model))
      if hasLegend, !isFirst { ChartLegendView(model: model) }
    }
    .environment(\.chartOptions, ChartOptions())
  }
}

/// The marks in a box around the middle, whose sides usually have the length 1. x goes to the right, y up and z to the front.
@MainActor private struct Space {
  struct Side { let scale: Scale, room: ClosedRange<Double>, choice: ChartOptions.AxisChoice, title: ChartOptions.Title?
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
      return Side(scale: Scale(data, scale, axis: axis, isVertical: false, startsAtZero: false, hasBands: false), room: scale.room ?? -0.5...0.5, choice: axis, title: title)
    }
    let x = side(marks.compactMap(\.x), options.x, options.xAxis, options.xTitle), z = side(marks.compactMap(\.z), options.z, options.zAxis, options.zTitle)
    var heights = marks.compactMap(\.y)
    if options.y.domain == nil {
      for function in marks.compactMap(\.solid.function) {
        let values = Self.samples(function, x, z, count: 16).flatMap { $0 }.filter(\.isFinite)
        if let low = values.min(), let high = values.max() { heights.append(.init(value: .number(low), end: .number(high))) }
      }
    }
    sides = [x, side(heights, options.y, options.yAxis, options.yTitle), z]
  }
  static func samples(_ function: (Double, Double) -> Double, _ x: Side, _ z: Side, count: Int) -> [[Double]] {
    func value(_ side: Side, _ i: Int) -> Double { side.scale.value(at: Double(i) / Double(count), in: 1)?.number ?? 0 }
    return (0...count).map { j in (0...count).map { i in function(value(x, i), value(z, j)) } }
  }
}

/// The surfaces and symbols of a chart as triangles, which stay the same while it is turned.
private struct Mesh {
  struct Corner { var place: SIMD3<Double>, normal: SIMD3<Double>, color: SIMD4<Float>, roughness: Float, metalness: Float }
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
    let radius = Double(mark.solid.size ?? 0.04) / 2
    for corner in Self.shapes[mark.solid.shape.kind]! {
      let (place, normal) = mark.solid.turn.map { ($0.quaternion.act(corner.0), $0.quaternion.act(corner.1)) } ?? corner
      add(middle + place * radius, normal, look.color(0.5 + corner.0.x / 2, 0.5 - corner.0.y / 2), mark)
    }
  }
  private static let shapes = Dictionary(uniqueKeysWithValues: [BasicChart3DSymbolShape.Kind.sphere, .cube, .cone, .cylinder].map { ($0, shape($0)) })
  /// The corners of a symbol from -1 to 1, with the way that its side faces there.
  private static func shape(_ kind: BasicChart3DSymbolShape.Kind) -> [(SIMD3<Double>, SIMD3<Double>)] {
    var result: [(SIMD3<Double>, SIMD3<Double>)] = []
    let around = 16
    func rim(_ i: Int, _ y: Double, _ r: Double) -> SIMD3<Double> { let a = 2 * .pi * Double(i) / Double(around); return .init(cos(a) * r, y, sin(a) * r) }
    switch kind {
    case .sphere:
      let rows = 8
      func point(_ i: Int, _ j: Int) -> (SIMD3<Double>, SIMD3<Double>) { let a = .pi * Double(j) / Double(rows), p = rim(i, cos(a), sin(a)); return (p, p) }
      for j in 0..<rows { for i in 0..<around {
        let a = point(i, j), b = point(i + 1, j), c = point(i + 1, j + 1), d = point(i, j + 1)
        if j > 0 { result += [a, b, c] }
        if j < rows - 1 { result += [a, c, d] }
      } }
    case .cube:
      for side in 0..<3 { for sign in [-1.0, 1] {
        var normal = SIMD3<Double>(), u = normal, v = normal
        normal[side] = sign; u[(side + 1) % 3] = 0.8; v[(side + 2) % 3] = 0.8
        let n = normal * 0.8
        for p in [n - u - v, n + u - v, n + u + v, n - u - v, n + u + v, n - u + v] { result.append((p, normal)) }
      } }
    case .cone, .cylinder:
      let isCone = kind == .cone, up = SIMD3<Double>(0, 1, 0)
      for i in 0..<around {
        let a = rim(i, -1, 1), b = rim(i + 1, -1, 1), c = isCone ? up : rim(i + 1, 1, 1), d = isCone ? up : rim(i, 1, 1)
        func side(_ i: Double) -> SIMD3<Double> { let t = 2 * .pi * i / Double(around); return simd_normalize(SIMD3<Double>(cos(t), isCone ? 0.5 : 0, sin(t))) }
        let (na, nb) = (side(Double(i)), side(Double(i + 1)))
        result += [(a, na), (b, nb), (c, nb)]
        if !isCone { result += [(a, na), (c, nb), (d, na), (up, up), (c, up), (d, up)] }
        result += [(-up, -up), (a, -up), (b, -up)]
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
      let colors: [Color] = [.blue, .cyan, .green, .yellow, .orange, .red]
      return colors.enumerated().map { (Double($0) / Double(colors.count - 1), Look.plain($1, environment)) }
    } ?? []
    let (bottom, top) = style?.range.map { (side.place(.number(Double($0.lowerBound))) ?? low.y, side.place(.number(Double($0.upperBound))) ?? high.y) } ?? (low.y, high.y)
    var made: [[Corner?]] = []
    for j in 0...count {
      made.append((0...count).map { i in
        guard let place = at(i, j) else { return nil }
        let across = (at(i + 1, j) ?? place) - (at(i - 1, j) ?? place), along = (at(i, j + 1) ?? place) - (at(i, j - 1) ?? place), cross = simd_cross(along, across)
        let normal = simd_length(cross) > 0 ? simd_normalize(cross) : SIMD3(0, 1, 0)
        let color: SIMD4<Float>
        if let style {
          if style.isNormal { color = .init(Float(0.5 + normal.x / 2), Float(0.5 + normal.y / 2), Float(0.5 + normal.z / 2), 1) } else { color = Look.mix(stops, (place.y - bottom) / max(top - bottom, 1e-9)) }
        } else { color = look.color(Double(i) / Double(count), Double(j) / Double(count)) }
        return Corner(place: place, normal: normal, color: color, roughness: Float(mark.solid.roughness), metalness: Float(mark.solid.metalness))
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
          next.append(.init(place: a.place + (b.place - a.place) * t, normal: a.normal + (b.normal - a.normal) * t, color: a.color + (b.color - a.color) * Float(t), roughness: a.roughness, metalness: a.metalness))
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
  static func mix(_ stops: [(Double, SIMD4<Float>)], _ part: Double) -> SIMD4<Float> {
    guard let next = stops.firstIndex(where: { $0.0 >= part }) else { return stops.last?.1 ?? .zero }
    guard next > 0 else { return stops[0].1 }
    let (a, b) = (stops[next - 1], stops[next])
    return a.1 + (b.1 - a.1) * Float((part - a.0) / max(b.0 - a.0, 1e-9))
  }
}

/// How places in the box fall on the screen.
private struct Eye {
  let right: SIMD3<Double>, up: SIMD3<Double>, toEye: SIMD3<Double>, middle: SIMD3<Double>, scale: Double, size: CGSize, distance: Double?
  init(_ pose: Chart3DPose, low: SIMD3<Double>, high: SIMD3<Double>, isPerspective: Bool, size: CGSize) {
    let (a, i) = (pose.azimuth.radians, pose.inclination.radians)
    right = .init(cos(a), 0, -sin(a))
    up = .init(-sin(a) * sin(i), cos(i), -cos(a) * sin(i))
    toEye = .init(sin(a) * cos(i), sin(i), cos(a) * cos(i))
    middle = (low + high) / 2
    self.size = size
    let diagonal = simd_length(high - low)
    // The box fits from every side, with some room for the labels.
    scale = min(size.width, size.height) / max(diagonal, 1e-9) * 0.95
    distance = isPerspective ? diagonal * 1.8 : nil
  }
  /// The place in points, and how near it is.
  func place(_ p: SIMD3<Double>) -> (CGPoint, Double) {
    let p = p - middle, depth = simd_dot(p, toEye), zoom = distance.map { $0 / max($0 - depth, 0.05) } ?? 1
    return (CGPoint(x: size.width / 2 + simd_dot(p, right) * scale * zoom, y: size.height / 2 - simd_dot(p, up) * scale * zoom), distance == nil ? depth : zoom)
  }
}

private struct Chart3DPlot: View {
  let space: Space
  @Environment(\.self) private var environment
  @State private var own: Chart3DPose?
  @State private var start: Chart3DPose?
  private var pose: Binding<Chart3DPose> { space.pose ?? Binding { own ?? space.firstPose } set: { own = $0 } }

  var body: some View {
    let mesh = Mesh(space, environment)
    GeometryReader { room in
      let eye = Eye(pose.wrappedValue, low: space.low, high: space.high, isPerspective: space.projection.isPerspective, size: room.size)
      ZStack(alignment: .topLeading) {
        Canvas { context, _ in grid(&context, eye) }
        if let image = picture(mesh, eye, isMoving: start != nil) { image.resizable().frame(width: room.size.width, height: room.size.height).accessibilityHidden(true) }
        ForEach(labels(eye)) { label in label.view.fixedSize().position(label.place) }
      }
      .contentShape(Rectangle())
      .gesture(turning)
    }
    .frame(minWidth: 100, minHeight: 100)
    .accessibilityElement(children: .combine)
  }

  private var turning: some Gesture {
    DragGesture(minimumDistance: 4)
      .onChanged { drag in
        let from = start ?? pose.wrappedValue
        if start == nil { start = from }
        pose.wrappedValue = .init(azimuth: .degrees(from.azimuth.degrees - drag.translation.width / 2), inclination: .degrees(min(max(from.inclination.degrees + drag.translation.height / 2, -90), 90)))
      }
      .onEnded { _ in
        start = nil
        // Almost from one side is meant to be from that side, where the chart looks flat.
        func near(_ angle: Double) -> Double { let side = (angle / 90).rounded() * 90; return abs(angle - side) < 6 ? side : angle }
        let now = pose.wrappedValue, across = near(now.azimuth.degrees), above = near(now.inclination.degrees)
        if abs(above) == 90 || across.truncatingRemainder(dividingBy: 90) == 0 && above == 0 { pose.wrappedValue = .init(azimuth: .degrees(across), inclination: .degrees(above)) }
      }
  }

  private func picture(_ mesh: Mesh, _ eye: Eye, isMoving: Bool) -> Image? {
    let scale = isMoving ? 1.5 : 2.0, width = Int(eye.size.width * scale), height = Int(eye.size.height * scale)
    guard width > 0, height > 0, width < 5000, height < 5000 else { return nil }
    let full = scale * 2, light = simd_normalize(eye.toEye * 0.7 + eye.up * 0.6 - eye.right * 0.35), half = simd_normalize(light + eye.toEye)
    var corners = mesh.corners.map { corner -> Raster3D.Vertex in
      let (place, depth) = eye.place(corner.place)
      // Both sides of a surface can be seen.
      let normal = simd_dot(corner.normal, eye.toEye) < 0 ? -corner.normal : corner.normal
      let bright = Float(0.62 + 0.42 * max(simd_dot(normal, light), 0)), facing = max(simd_dot(normal, half), 0), sharp = facing * facing * facing, fourth = sharp * sharp * sharp * sharp, shine = Float(fourth * fourth) * (1 - corner.roughness) * 0.6
      let alpha = corner.color.w, tint = SIMD4<Float>(repeating: 1) * (1 - corner.metalness) * alpha + corner.color * corner.metalness
      var color = corner.color * bright * (1 - corner.metalness * 0.35) + tint * shine
      color = simd_min(color, SIMD4(repeating: alpha)); color.w = alpha
      return .init(x: Float(place.x * full), y: Float(place.y * full), depth: Float(depth), color: color)
    }
    for line in mesh.lines {
      let (a, da) = eye.place(line.from), (b, db) = eye.place(line.to), length = hypot(b.x - a.x, b.y - a.y)
      guard length > 0 else { continue }
      let side = CGPoint(x: -(b.y - a.y) / length, y: (b.x - a.x) / length)
      func corner(_ p: CGPoint, _ depth: Double, _ sign: Double) -> Raster3D.Vertex { .init(x: Float((p.x + side.x * sign) * full), y: Float((p.y + side.y * sign) * full), depth: Float(depth), color: line.color) }
      corners += [corner(a, da, -1), corner(a, da, 1), corner(b, db, 1), corner(a, da, -1), corner(b, db, 1), corner(b, db, -1)]
    }
    guard let provider = CGDataProvider(data: Raster3D.draw(corners, width: width, height: height) as CFData), let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
    return Image(decorative: image, scale: scale)
  }

  // MARK: The box

  private func ticks(_ side: Space.Side) -> [(place: Double, value: _ChartValue, elements: [_AxisElement])] {
    let sets: [_AxisMarkSet]
    switch side.choice {
    case .hidden: return []
    case .automatic: sets = [.init(position: .automatic, values: .automatic, make: nil)]
    case .sets(let own): sets = own
    }
    return sets.flatMap { set -> [(place: Double, value: _ChartValue, elements: [_AxisElement])] in
      let values = side.scale.ticks(set.values).0
      return values.enumerated().compactMap { index, value -> (place: Double, value: _ChartValue, elements: [_AxisElement])? in
        guard let part = side.scale.part(value), part > -1e-6, part < 1 + 1e-6, let place = side.place(value) else { return nil }
        return (place, value, set.make?(AxisValue(index: index, count: values.count, value: value)) ?? AxisGridLine()._elements + AxisValueLabel()._elements)
      }
    }
  }
  /// The three walls behind everything, with a line for each value.
  private func grid(_ context: inout GraphicsContext, _ eye: Eye) {
    let (low, high) = (space.low, space.high), marks = space.sides.map { ticks($0) }
    for wall in 0..<3 where abs(eye.toEye[wall]) > 0.02 {
      let far = eye.toEye[wall] > 0 ? low[wall] : high[wall], others = [(wall + 1) % 3, (wall + 2) % 3]
      func point(_ a: Double, _ b: Double) -> CGPoint { var p = SIMD3<Double>(); p[wall] = far; p[others[0]] = a; p[others[1]] = b; return eye.place(p).0 }
      let (a, b) = (others[0], others[1])
      context.fill(Path { $0.addLines([point(low[a], low[b]), point(high[a], low[b]), point(high[a], high[b]), point(low[a], high[b])]); $0.closeSubpath() }, with: .color(.primary.opacity(0.03)))
      var lines = Path()
      func has(_ elements: [_AxisElement]) -> Bool { elements.contains { if case .line = $0.kind { true } else { false } } }
      for mark in marks[a] where has(mark.elements) { lines.move(to: point(mark.place, low[b])); lines.addLine(to: point(mark.place, high[b])) }
      for mark in marks[b] where has(mark.elements) { lines.move(to: point(low[a], mark.place)); lines.addLine(to: point(high[a], mark.place)) }
      context.stroke(lines, with: .color(Color(.systemGray).opacity(0.35)), lineWidth: 0.5)
    }
  }
  private struct Label: Identifiable { let id: String, view: AnyView, place: CGPoint }
  /// The values and names along the outer edges of the box.
  private func labels(_ eye: Eye) -> [Label] {
    let (low, high) = (space.low, space.high), center = eye.place((low + high) / 2).0
    var result: [Label] = []
    for axis in 0..<3 {
      let others = [(axis + 1) % 3, (axis + 2) % 3]
      func corner(_ value: Double, _ a: Bool, _ b: Bool) -> CGPoint { var p = SIMD3<Double>(); p[axis] = value; p[others[0]] = a ? high[others[0]] : low[others[0]]; p[others[1]] = b ? high[others[1]] : low[others[1]]; return eye.place(p).0 }
      // Of the four edges along this axis, the one furthest down, or for the height the one furthest to the left. The lowest of those that lie in front of each other wins.
      let edges = [(false, false), (false, true), (true, false), (true, true)].map { edge -> (edge: (Bool, Bool), score: Double) in
        let a = corner(low[axis], edge.0, edge.1), b = corner(high[axis], edge.0, edge.1)
        return (edge, axis == 1 ? -(a.x + b.x) / 2 : (a.y + b.y) / 2)
      }
      let edge = edges.max { $0.score < $1.score - 1e-6 }!.edge, from = corner(low[axis], edge.0, edge.1), to = corner(high[axis], edge.0, edge.1), length = hypot(to.x - from.x, to.y - from.y)
      guard length > 40 else { continue }
      // Away from the box, across the edge.
      var out = CGPoint(x: -(to.y - from.y) / length, y: (to.x - from.x) / length)
      let middle = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
      if out.x * (middle.x - center.x) + out.y * (middle.y - center.y) < 0 { out = CGPoint(x: -out.x, y: -out.y) }
      let marks = ticks(space.sides[axis])
      for (index, mark) in marks.enumerated() {
        for element in mark.elements {
          guard case .label(let make, _) = element.kind else { continue }
          let place = corner(mark.place, edge.0, edge.1), view = make?(mark.value, nil) ?? AnyView(AxisText.text(mark.value, nil))
          let spot = CGPoint(x: place.x + out.x * 14, y: place.y + out.y * 10)
          // Two axes meet in a corner, where there is room for one value.
          guard result.allSatisfy({ abs($0.place.x - spot.x) > 14 || abs($0.place.y - spot.y) > 10 }) else { continue }
          result.append(.init(id: "\(axis) \(index)", view: AnyView(view.font(element.font ?? .caption2).foregroundStyle(element.style ?? AnyShapeStyle(.secondary))), place: spot))
        }
      }
      let names = space.marks.lazy.compactMap(\.solid.names).first, data = space.marks.lazy.compactMap { [$0.x, $0.y, $0.z][axis]?.label }.first
      let own: Text? = names.map { [$0.x, $0.y, $0.z][axis] } ?? data, title = space.sides[axis].title?.view ?? own.map { AnyView($0) }
      if let title, space.sides[axis].title != nil || !marks.isEmpty {
        var angle = atan2(to.y - from.y, to.x - from.x)
        if angle > .pi / 2 + 0.01 { angle -= .pi } else if angle <= -.pi / 2 + 0.01 { angle += .pi }
        if axis == 1 { angle = -.pi / 2 }
        result.append(.init(id: "\(axis) title", view: AnyView(title.font(.caption2).foregroundStyle(.secondary).rotationEffect(.radians(angle))), place: CGPoint(x: middle.x + out.x * 34, y: middle.y + out.y * 26)))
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
