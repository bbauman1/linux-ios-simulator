@_exported import CoreGraphics
@_exported import Foundation
@_exported import UIKit

// Drawings: points, paths, strokes and how ink looks. The canvas is in Canvas.swift, the tool picker in ToolPicker.swift.
// Apple doesn't publish how its inks draw or how it writes a drawing to a file, so both are our own here.

public let PKAppleDrawingTypeIdentifier: CFString = "com.apple.drawing"

public enum PKContentVersion: Int, Codable, Comparable, Sendable { case version1 = 1, version2, version3, version4, version5; public static var latest: PKContentVersion { .version5 }; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }

// MARK: Points and paths

public struct PKStrokePoint: Hashable, Codable, Sendable {
  public let location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat, lateralJitter: CGFloat
  public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat = 1, threshold: CGFloat = 0, lateralJitter: CGFloat = 0) {
    self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale; self.threshold = threshold; self.lateralJitter = lateralJitter
  }
  private var numbers: [Double] { [location.x, location.y, timeOffset, size.width, size.height, opacity, force, azimuth, altitude, secondaryScale, threshold, lateralJitter] }
  private init(_ n: [Double]) { self.init(location: CGPoint(x: n[0], y: n[1]), timeOffset: n[2], size: CGSize(width: n[3], height: n[4]), opacity: n[5], force: n[6], azimuth: n[7], altitude: n[8], secondaryScale: n[9], threshold: n[10], lateralJitter: n[11]) }
  /// The sum of four points, each times its weight
  static func mix(_ points: (PKStrokePoint, PKStrokePoint, PKStrokePoint, PKStrokePoint), _ w: (Double, Double, Double, Double)) -> PKStrokePoint { let a = points.0.numbers, b = points.1.numbers, c = points.2.numbers, d = points.3.numbers; return PKStrokePoint((0..<12).map { a[$0] * w.0 + b[$0] * w.1 + c[$0] * w.2 + d[$0] * w.3 }) }
  func moved(_ to: CGPoint) -> PKStrokePoint { PKStrokePoint(location: to, timeOffset: timeOffset, size: size, opacity: opacity, force: force, azimuth: azimuth, altitude: altitude, secondaryScale: secondaryScale, threshold: threshold, lateralJitter: lateralJitter) }
}
/// The points steer a uniform cubic B-spline, which begins at the first and ends at the last
public struct PKStrokePath: RandomAccessCollection, Identifiable, @unchecked Sendable {
  let points: [PKStrokePoint]
  public let creationDate: Date, id: UUID
  public init() { points = []; creationDate = Date(); id = UUID() }
  public init<T: Sequence>(controlPoints: T, creationDate: Date) where T.Element == PKStrokePoint { self.init(controlPoints: controlPoints, creationDate: creationDate, id: UUID()) }
  public init<T: Sequence>(controlPoints: T, creationDate: Date, id: UUID) where T.Element == PKStrokePoint { points = Array(controlPoints); self.creationDate = creationDate; self.id = id }
  public struct ConvertedBezierPoint: Sendable { public let location: CGPoint, bezierSegmentIndex: Int, index: Int, pointCount: Int }
  /// Points about 4 apart on the lines and curves
  public init(bezierPath: CGPath, creationDate: Date, pointProvider: @escaping (ConvertedBezierPoint) -> PKStrokePoint) {
    var spots: [(CGPoint, Int)] = [], at = CGPoint.zero, start = CGPoint.zero, segment = 0
    func run(_ guess: CGFloat, _ place: (CGFloat) -> CGPoint) { let steps = Swift.max(1, Int((guess / 4).rounded(.up))); if spots.isEmpty { spots.append((at, segment)) }; for i in 1...steps { spots.append((place(CGFloat(i) / CGFloat(steps)), segment)) }; at = spots.last!.0; segment += 1 }
    func line(_ to: CGPoint) { let from = at; run(hypot(to.x - from.x, to.y - from.y)) { CGPoint(x: from.x + (to.x - from.x) * $0, y: from.y + (to.y - from.y) * $0) } }
    bezierPath.applyWithBlock { element in
      let p = element.pointee.points, from = at
      switch element.pointee.type {
      case .moveToPoint: at = p[0]; start = at
      case .addLineToPoint: line(p[0])
      case .addQuadCurveToPoint: let (a, b) = (p[0], p[1]); run(hypot(a.x - from.x, a.y - from.y) + hypot(b.x - a.x, b.y - a.y)) { t in let u = 1 - t; return CGPoint(x: u * u * from.x + 2 * u * t * a.x + t * t * b.x, y: u * u * from.y + 2 * u * t * a.y + t * t * b.y) }
      case .addCurveToPoint: let (a, b, c) = (p[0], p[1], p[2]); run(hypot(a.x - from.x, a.y - from.y) + hypot(b.x - a.x, b.y - a.y) + hypot(c.x - b.x, c.y - b.y)) { t in let u = 1 - t; return CGPoint(x: u * u * u * from.x + 3 * u * u * t * a.x + 3 * u * t * t * b.x + t * t * t * c.x, y: u * u * u * from.y + 3 * u * u * t * a.y + 3 * u * t * t * b.y + t * t * t * c.y) }
      case .closeSubpath: line(start)
      @unknown default: break
      }
    }
    self.init(controlPoints: spots.enumerated().map { pointProvider(ConvertedBezierPoint(location: $0.element.0, bezierSegmentIndex: $0.element.1, index: $0.offset, pointCount: spots.count)) }, creationDate: creationDate)
  }
  public var startIndex: Int { 0 }
  public var endIndex: Int { points.count }
  public subscript(position: Int) -> PKStrokePoint { points[position] }

  /// 0 is the first point, count - 1 the last
  public func interpolatedPoint(at value: CGFloat) -> PKStrokePoint {
    guard let first = points.first else { return PKStrokePoint(location: .zero, timeOffset: 0, size: .zero, opacity: 0, force: 0, azimuth: 0, altitude: 0) }; guard points.count > 1 else { return first }
    let t = Swift.min(Swift.max(value, 0), CGFloat(points.count - 1)), i = Swift.min(Int(t), points.count - 2), u = Double(t) - Double(i), last = points.count - 1
    let ends = { (a: PKStrokePoint, b: PKStrokePoint) in PKStrokePoint.mix((a, b, b, b), (2, -1, 0, 0)) }, before = i == 0 ? ends(points[0], points[1]) : points[i - 1], after = i + 2 > last ? ends(points[last], points[last - 1]) : points[i + 2], v = 1 - u
    return .mix((before, points[i], points[i + 1], after), (v * v * v / 6, (3 * u * u * u - 6 * u * u + 4) / 6, (-3 * u * u * u + 3 * u * u + 3 * u + 1) / 6, u * u * u / 6))
  }
  public func interpolatedLocation(at value: CGFloat) -> CGPoint { interpolatedPoint(at: value).location }
  public func parametricValue(_ value: CGFloat, offsetBy step: InterpolatedSlice.Stride) -> CGFloat {
    let end = CGFloat(Swift.max(0, points.count - 1)); if case .parametricStep(let by) = step { return Swift.min(Swift.max(value + by, 0), end) }
    let goal: CGFloat; switch step { case .distance(let by): goal = by; case .time(let by): goal = by; case .parametricStep: goal = 0 }
    let way: CGFloat = goal < 0 ? -1 : 1; var at = value, left = abs(goal), last = interpolatedPoint(at: at)
    while left > 0, way > 0 ? at < end : at > 0 {
      let next = Swift.min(Swift.max(at + way / 16, 0), end), point = interpolatedPoint(at: next), gone: CGFloat; if case .time = step { gone = abs(point.timeOffset - last.timeOffset) } else { gone = hypot(point.location.x - last.location.x, point.location.y - last.location.y) }
      if gone >= left { return at + (next - at) * left / gone }; left -= gone; at = next; last = point
    }
    return at
  }
  public struct InterpolatedSlice: Sequence, IteratorProtocol, @unchecked Sendable {
    public enum Stride: Sendable { case distance(CGFloat), time(TimeInterval), parametricStep(CGFloat) }
    let path: PKStrokePath, end: CGFloat, step: Stride; var at: CGFloat?
    public mutating func next() -> PKStrokePoint? { guard let now = at else { return nil }; let next = path.parametricValue(now, offsetBy: step); at = now >= end ? nil : next >= end - 0.02 || next <= now ? end : next; return path.interpolatedPoint(at: now) }
  }
  public func interpolatedPoints(in range: ClosedRange<CGFloat>? = nil, by step: InterpolatedSlice.Stride) -> InterpolatedSlice { InterpolatedSlice(path: self, end: range?.upperBound ?? CGFloat(Swift.max(0, points.count - 1)), step: step, at: points.isEmpty ? nil : range?.lowerBound ?? 0) }
  public var bezierRepresentation: CGPath { let path = CGMutablePath(); for (i, point) in interpolatedPoints(by: .distance(2)).enumerated() { if i == 0 { path.move(to: point.location) } else { path.addLine(to: point.location) } }; return path }
}

// MARK: Ink and tools

public protocol PKTool {}
public struct PKInk: Equatable, @unchecked Sendable {
  public typealias InkType = PKInkingTool.InkType
  public var inkType: InkType, color: UIColor
  public init(_ type: InkType, color: UIColor = .black) { inkType = type; self.color = color }
  public var requiredContentVersion: PKContentVersion { inkType.requiredContentVersion }
}
public struct PKInkingTool: PKTool, Equatable, @unchecked Sendable {
  public enum InkType: String, Codable, CaseIterable, Sendable {
    case pen = "com.apple.ink.pen", pencil = "com.apple.ink.pencil", marker = "com.apple.ink.marker", monoline = "com.apple.ink.monoline", fountainPen = "com.apple.ink.fountainpen", watercolor = "com.apple.ink.watercolor", crayon = "com.apple.ink.crayon", reed = "com.apple.ink.reedcalligraphy"
    public var defaultWidth: CGFloat { switch self { case .pen: 3; case .pencil: 2.4; case .marker: 15; case .monoline: 2; case .fountainPen: 4; case .watercolor: 20; case .crayon: 12; case .reed: 6 } }
    public var validWidthRange: ClosedRange<CGFloat> { switch self { case .pen: 0.9...25.7; case .pencil: 2.4...16; case .marker: 5...80; case .monoline: 0.5...4; case .fountainPen: 1.5...15; case .watercolor: 10...80; case .crayon: 10...50; case .reed: 2...30 } }
    public var requiredContentVersion: PKContentVersion { switch self { case .pen, .pencil, .marker: .version1; case .reed: .version4; default: .version2 } }
  }
  public var ink: PKInk, width: CGFloat, azimuth: CGFloat = 0
  public var inkType: InkType { get { ink.inkType } set { ink.inkType = newValue } }
  public var color: UIColor { get { ink.color } set { ink.color = newValue } }
  public init(_ type: InkType, color: UIColor = .black, width: CGFloat? = nil) { self.init(ink: PKInk(type, color: color), width: width ?? type.defaultWidth) }
  public init(_ type: InkType, color: UIColor = .black, width: CGFloat? = nil, azimuth: CGFloat) { self.init(type, color: color, width: width); self.azimuth = azimuth }
  public init(ink: PKInk, width: CGFloat) { self.ink = ink; let range = ink.inkType.validWidthRange; self.width = min(max(width, range.lowerBound), range.upperBound) }
  public var requiredContentVersion: PKContentVersion { ink.requiredContentVersion }
  /// Black ink is white on a dark page: the hue stays and the lightness turns round
  public static func convertColor(_ color: UIColor, from: UIUserInterfaceStyle, to: UIUserInterfaceStyle) -> UIColor {
    guard (from == .dark) != (to == .dark) else { return color }; var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a); let turn = 1 - max(r, g, b) - min(r, g, b)
    return UIColor(red: r + turn, green: g + turn, blue: b + turn, alpha: a)
  }
}
public struct PKEraserTool: PKTool, Equatable, Sendable {
  public enum EraserType: Hashable, Sendable { case vector, bitmap, fixedWidthBitmap; public var defaultWidth: CGFloat { self == .vector ? 0 : 20 }; public var validWidthRange: ClosedRange<CGFloat> { self == .vector ? 0...0 : 1...200 } }
  public var eraserType: EraserType, width: CGFloat
  public init(_ type: EraserType) { self.init(type, width: type.defaultWidth) }
  public init(_ type: EraserType, width: CGFloat) { eraserType = type; self.width = width }
}
public struct PKLassoTool: PKTool, Equatable, Sendable { public init() {} }

// MARK: Strokes

public struct PKStroke: Identifiable, @unchecked Sendable {
  public struct RenderState: Hashable, Codable, Sendable { public var grainOffset: CGPoint?; public init(grainOffset: CGPoint? = nil) { self.grainOffset = grainOffset } }
  public var ink: PKInk, transform: CGAffineTransform, path: PKStrokePath, mask: UIBezierPath?, randomSeed: UInt32, id: UUID, renderGroupID: UUID?, renderState: RenderState?
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform = .identity, mask: UIBezierPath? = nil) { self.init(ink: ink, path: path, transform: transform, mask: mask, randomSeed: .random(in: 0 ... .max)) }
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform = .identity, mask: UIBezierPath? = nil, randomSeed: UInt32) { self.init(ink: ink, path: path, transform: transform, mask: mask, randomSeed: randomSeed, id: UUID()) }
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform = .identity, mask: UIBezierPath? = nil, randomSeed: UInt32, id: UUID, renderGroupID: UUID? = nil, renderState: RenderState? = nil) { self.ink = ink; self.path = path; self.transform = transform; self.mask = mask; self.randomSeed = randomSeed; self.id = id; self.renderGroupID = renderGroupID; self.renderState = renderState }
  public var requiredContentVersion: PKContentVersion { ink.requiredContentVersion }
  public var renderBounds: CGRect {
    guard let first = path.first else { return .null }; var box = CGRect(origin: first.location, size: .zero), wide: CGFloat = 0
    for point in path.interpolatedPoints(by: .distance(4)) { box = box.union(CGRect(origin: point.location, size: .zero)); wide = max(wide, point.size.width, point.size.height) }
    box = box.insetBy(dx: -wide / 2, dy: -wide / 2).applying(transform); return mask.map { box.intersection($0.bounds) } ?? box
  }
  /// The parts of the path inside the mask
  public var maskedPathRanges: [ClosedRange<CGFloat>] { let end = CGFloat(max(0, path.count - 1)); guard !path.isEmpty else { return [] }; guard let mask else { return [0...end] }; return ranges { mask.contains($0.location.applying(transform)) } }
  func ranges(_ keep: (PKStrokePoint) -> Bool) -> [ClosedRange<CGFloat>] {
    var out: [ClosedRange<CGFloat>] = [], from: CGFloat?, last: CGFloat = 0, at: CGFloat = 0; let end = CGFloat(max(0, path.count - 1))
    while true { if keep(path.interpolatedPoint(at: at)) { if from == nil { from = at }; last = at } else if let start = from { out.append(start...last); from = nil }; if at >= end { break }; let next = path.parametricValue(at, offsetBy: .distance(1.5)); at = next > at ? next : end }
    if let from { out.append(from...last) }; return out
  }
  public func substroke(range: ClosedRange<CGFloat>) -> PKStroke { var new = self; new.path = PKStrokePath(controlPoints: path.interpolatedPoints(in: range, by: .distance(3)), creationDate: path.creationDate); new.id = UUID(); return new }

  /// Strokes of ink with round ends. Marker and watercolor let what is under them show.
  func paint(_ context: CGContext, dark: Bool) {
    guard let first = path.first else { return }; let color = dark ? PKInkingTool.convertColor(ink.color, from: .light, to: .dark) : ink.color, see: CGFloat
    switch ink.inkType { case .marker: see = 0.55; case .watercolor: see = 0.4; case .pencil: see = 0.8; case .crayon: see = 0.85; default: see = 1 }
    context.saveGState(); defer { context.restoreGState() }; if let mask { context.addPath(mask.cgPath); context.clip() }
    context.concatenate(transform); context.setAlpha(see * first.opacity); context.beginTransparencyLayer(auxiliaryInfo: nil); defer { context.endTransparencyLayer() }
    context.setAlpha(1); context.setStrokeColor(color.cgColor); context.setFillColor(color.cgColor); context.setLineCap(.round); context.setLineJoin(.round)
    let points = Array(path.interpolatedPoints(by: .distance(2))), wide = { (point: PKStrokePoint) in max(0.1, (point.size.width + point.size.height) / 2) }
    guard points.count > 1 else { let r = wide(first) / 2; context.fillEllipse(in: CGRect(x: first.location.x - r, y: first.location.y - r, width: 2 * r, height: 2 * r)); return }
    // pieces of about the same width go in one line
    var i = 0; while i < points.count - 1 { let width = wide(points[i]); context.move(to: points[i].location); var j = i + 1; context.addLine(to: points[j].location); while j < points.count - 1, abs(wide(points[j]) - width) < 0.08 * width { j += 1; context.addLine(to: points[j].location) }; context.setLineWidth(width); context.strokePath(); i = j }
  }
  /// For PaperKit: whether some part comes this near
  public func _touches(_ spot: CGPoint, _ radius: CGFloat) -> Bool { touches(spot, radius) }
  /// Whether some part comes this near
  func touches(_ spot: CGPoint, _ radius: CGFloat) -> Bool {
    guard renderBounds.insetBy(dx: -radius, dy: -radius).contains(spot) else { return false }
    return path.interpolatedPoints(by: .distance(2)).contains { let p = $0.location.applying(transform); return hypot(p.x - spot.x, p.y - spot.y) <= radius + $0.size.width / 2 && mask?.contains(p) != false }
  }
}

// MARK: Drawings

public struct PKDrawing: Equatable, Codable, @unchecked Sendable {
  public var strokes: [PKStroke] = []
  public init() {}
  public init<S: Sequence>(strokes: S) where S.Element == PKStroke { self.strokes = Array(strokes) }
  public var bounds: CGRect { strokes.reduce(CGRect.null) { $0.union($1.renderBounds) } }
  public var requiredContentVersion: PKContentVersion { strokes.map(\.requiredContentVersion).max() ?? .version1 }
  public static func == (a: Self, b: Self) -> Bool { a.strokes.count == b.strokes.count && zip(a.strokes, b.strokes).allSatisfy { $0.id == $1.id && $0.transform == $1.transform && $0.ink == $1.ink && $0.path.id == $1.path.id } }
  public func image(from rect: CGRect, scale: CGFloat) -> UIImage {
    guard !rect.isEmpty, !rect.isNull, !rect.isInfinite else { return UIImage() }; let format = UIGraphicsImageRendererFormat(), dark = UITraitCollection.current.userInterfaceStyle == .dark; format.scale = scale > 0 ? scale : 1; format.opaque = false
    return UIGraphicsImageRenderer(size: rect.size, format: format).image { $0.cgContext.translateBy(x: -rect.minX, y: -rect.minY); paint($0.cgContext, in: rect, dark: dark) }
  }
  /// For PaperKit, which draws strokes between its shapes
  public func _paint(_ context: CGContext, in rect: CGRect, dark: Bool) { paint(context, in: rect, dark: dark) }
  func paint(_ context: CGContext, in rect: CGRect, dark: Bool) { for stroke in strokes where stroke.renderBounds.insetBy(dx: -1, dy: -1).intersects(rect) { stroke.paint(context, dark: dark) } }
  public func draw(in context: CGContext, frame: CGRect, from rect: CGRect, darkUserInterfaceStyle: Bool) async { guard !rect.isEmpty else { return }; context.saveGState(); context.clip(to: frame); context.translateBy(x: frame.minX, y: frame.minY); context.scaleBy(x: frame.width / rect.width, y: frame.height / rect.height); context.translateBy(x: -rect.minX, y: -rect.minY); paint(context, in: rect, dark: darkUserInterfaceStyle); context.restoreGState() }
  public mutating func transform(using transform: CGAffineTransform) { for i in strokes.indices { strokes[i].transform = strokes[i].transform.concatenating(transform); if let mask = strokes[i].mask?.copy() as? UIBezierPath { mask.apply(transform); strokes[i].mask = mask } } }
  public func transformed(using transform: CGAffineTransform) -> PKDrawing { var new = self; new.transform(using: transform); return new }
  public mutating func append(_ drawing: PKDrawing) { strokes += drawing.strokes }
  public func appending(_ drawing: PKDrawing) -> PKDrawing { var new = self; new.append(drawing); return new }
  /// Takes away what is near the points of a path, half as far as each point is wide. Strokes fall into pieces.
  public mutating func erasePath(_ path: PKStrokePath, mask: UIBezierPath? = nil, transform: CGAffineTransform = .identity) { let spots = path.interpolatedPoints(by: .distance(3)).map { ($0.location.applying(transform), $0.size.width / 2) }.filter { mask?.contains($0.0) != false }; for spot in spots { erase(spot.0, spot.1) } }
  public func erasingPath(_ path: PKStrokePath, mask: UIBezierPath? = nil, transform: CGAffineTransform = .identity) -> PKDrawing { var new = self; new.erasePath(path, mask: mask, transform: transform); return new }
  @discardableResult public mutating func _erase(_ spot: CGPoint, _ radius: CGFloat) -> Bool { erase(spot, radius) }
  @discardableResult mutating func erase(_ spot: CGPoint, _ radius: CGFloat) -> Bool {
    var changed = false
    strokes = strokes.flatMap { stroke -> [PKStroke] in
      guard stroke.touches(spot, radius) else { return [stroke] }; changed = true
      return stroke.ranges { let p = $0.location.applying(stroke.transform); return hypot(p.x - spot.x, p.y - spot.y) > radius + $0.size.width / 2 }.filter { $0.upperBound > $0.lowerBound }.map { stroke.substroke(range: $0) }
    }
    return changed
  }

  // MARK: Saving

  private struct Saved: Codable { var version = 1, strokes: [Stroke] }
  private struct Stroke: Codable { var ink: String, color: [CGFloat], transform: [CGFloat], date: Date, path: UUID, id: UUID, seed: UInt32, group: UUID?, state: PKStroke.RenderState?, mask: [[CGFloat]]?, points: [CGFloat] }
  private static let mark = Data("tapsim drawing\n".utf8)
  /// Our own format. A drawing saved on a phone can't be read, and a phone can't read this.
  public func dataRepresentation() -> Data {
    let list = strokes.map { one in
      var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; one.ink.color.getRed(&r, green: &g, blue: &b, alpha: &a); let t = one.transform; var mask: [[CGFloat]]?
      if let path = one.mask?.cgPath { var parts: [[CGFloat]] = []; path.applyWithBlock { e in let kind = e.pointee.type, count = [1, 1, 2, 3, 0][Int(kind.rawValue)]; parts.append([CGFloat(kind.rawValue)] + (0..<count).flatMap { [e.pointee.points[$0].x, e.pointee.points[$0].y] }) }; mask = parts }
      return Stroke(ink: one.ink.inkType.rawValue, color: [r, g, b, a], transform: [t.a, t.b, t.c, t.d, t.tx, t.ty], date: one.path.creationDate, path: one.path.id, id: one.id, seed: one.randomSeed, group: one.renderGroupID, state: one.renderState, mask: mask, points: one.path.points.flatMap { [$0.location.x, $0.location.y, $0.timeOffset, $0.size.width, $0.size.height, $0.opacity, $0.force, $0.azimuth, $0.altitude, $0.secondaryScale, $0.threshold, $0.lateralJitter] })
    }
    let coder = PropertyListEncoder(); coder.outputFormat = .binary; return Self.mark + ((try? coder.encode(Saved(strokes: list))) ?? Data())
  }
  public init(data: Data) throws {
    guard data.starts(with: Self.mark) else { throw CocoaError(.coderReadCorrupt, userInfo: [NSLocalizedDescriptionKey: "This isn't a drawing that was saved here."]) }
    strokes = try PropertyListDecoder().decode(Saved.self, from: Data(data.dropFirst(Self.mark.count))).strokes.map { one in
      guard let type = PKInkingTool.InkType(rawValue: one.ink), one.color.count == 4, one.transform.count == 6, one.points.count % 12 == 0 else { throw CocoaError(.coderReadCorrupt) }; let c = one.color, t = one.transform
      let points = stride(from: 0, to: one.points.count, by: 12).map { i in let p = one.points[i..<i + 12].map { $0 }; return PKStrokePoint(location: CGPoint(x: p[0], y: p[1]), timeOffset: p[2], size: CGSize(width: p[3], height: p[4]), opacity: p[5], force: p[6], azimuth: p[7], altitude: p[8], secondaryScale: p[9], threshold: p[10], lateralJitter: p[11]) }
      let mask = one.mask.map { parts in let path = CGMutablePath(); for p in parts { switch (Int(p[0]), p.count) { case (0, 3): path.move(to: CGPoint(x: p[1], y: p[2])); case (1, 3): path.addLine(to: CGPoint(x: p[1], y: p[2])); case (2, 5): path.addQuadCurve(to: CGPoint(x: p[3], y: p[4]), control: CGPoint(x: p[1], y: p[2])); case (3, 7): path.addCurve(to: CGPoint(x: p[5], y: p[6]), control1: CGPoint(x: p[1], y: p[2]), control2: CGPoint(x: p[3], y: p[4])); default: path.closeSubpath() } }; return UIBezierPath(cgPath: path) }
      return PKStroke(ink: PKInk(type, color: UIColor(red: c[0], green: c[1], blue: c[2], alpha: c[3])), path: PKStrokePath(controlPoints: points, creationDate: one.date, id: one.path), transform: CGAffineTransform(a: t[0], b: t[1], c: t[2], d: t[3], tx: t[4], ty: t[5]), mask: mask, randomSeed: one.seed, id: one.id, renderGroupID: one.group, renderState: one.state)
    }
  }
  public init(from decoder: any Decoder) throws { try self.init(data: decoder.singleValueContainer().decode(Data.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.singleValueContainer(); try box.encode(dataRepresentation()) }
}

/// Reading handwriting needs a model that isn't here
public final class PKStrokeRecognizer: @unchecked Sendable {
  public struct SearchResult: Sendable { public var strokes: Set<UUID>, bounds: CGRect }
  public private(set) var drawing = PKDrawing()
  public var languages: [Locale.Language]
  public init(preferredLanguages: [Locale.Language]? = nil) { languages = preferredLanguages ?? [] }
  public static var supportedLanguages: Set<Locale.Language> { [] }
  public static var recognitionVersion: Int { 0 }
  public var indexableContent: String? { get async { nil } }
  public func updateDrawing(_ drawing: PKDrawing) async { self.drawing = drawing }
  public func recognizedText(strokeIDs: Set<UUID>? = nil) async -> String? { nil }
  public func search(_ text: String, fullWordsOnly: Bool = false, caseMatchingOnly: Bool = false) async -> [SearchResult] { [] }
}
