import Foundation
@_spi(Builders) import SwiftUI

// What goes inside `Chart { … }`. Everything becomes a list of marks, which the chart then draws.

public struct MarkDimension: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral, Sendable {
  enum Kind { case automatic, fixed(CGFloat), inset(CGFloat), ratio(CGFloat) }
  let kind: Kind
  init(kind: Kind) { self.kind = kind }
  public init(floatLiteral value: Double) { kind = .fixed(value) }
  public init(integerLiteral value: Int) { kind = .fixed(CGFloat(value)) }
  public static let automatic = Self(kind: .automatic)
  public static func fixed(_ value: CGFloat) -> Self { Self(kind: .fixed(value)) }
  public static func inset(_ value: CGFloat) -> Self { Self(kind: .inset(value)) }
  public static func ratio(_ value: CGFloat) -> Self { Self(kind: .ratio(value)) }
  func size(in room: CGFloat, automatic: CGFloat) -> CGFloat {
    switch kind {
    case .automatic: automatic
    case .fixed(let size): size
    case .inset(let inset): max(room - 2 * inset, 0)
    case .ratio(let part): room * part
    }
  }
}
public struct MarkStackingMethod: Hashable, Sendable {
  let name: String
  public static let standard = Self(name: "standard"), normalized = Self(name: "normalized"), center = Self(name: "center"), unstacked = Self(name: "unstacked")
}
public struct InterpolationMethod: Hashable, Sendable, CustomStringConvertible {
  public var description: String { switch kind { case .linear: "linear"; case .monotone: "monotone"; case .catmullRom: "catmullRom"; case .cardinal: "cardinal"; case .stepStart: "stepStart"; case .stepCenter: "stepCenter"; case .stepEnd: "stepEnd" } }
  enum Kind: Hashable { case linear, monotone, catmullRom(CGFloat), cardinal(CGFloat), stepStart, stepCenter, stepEnd }
  let kind: Kind
  public static let linear = Self(kind: .linear), monotone = Self(kind: .monotone), catmullRom = Self(kind: .catmullRom(0.5)), cardinal = Self(kind: .cardinal(0))
  public static let stepStart = Self(kind: .stepStart), stepCenter = Self(kind: .stepCenter), stepEnd = Self(kind: .stepEnd)
  public static func catmullRom(alpha: CGFloat) -> Self { Self(kind: .catmullRom(alpha)) }
  public static func cardinal(tension: CGFloat) -> Self { Self(kind: .cardinal(tension)) }
}
public struct AnnotationPosition: Hashable, Sendable {
  let name: String
  public static let automatic = Self(name: "automatic"), overlay = Self(name: "overlay"), top = Self(name: "top"), bottom = Self(name: "bottom"), leading = Self(name: "leading"), trailing = Self(name: "trailing")
  public static let topLeading = Self(name: "topLeading"), topTrailing = Self(name: "topTrailing"), bottomLeading = Self(name: "bottomLeading"), bottomTrailing = Self(name: "bottomTrailing")
}
public struct AnnotationOverflowResolution: Sendable {
  public struct Boundary: Sendable { let name: String; public static let automatic = Self(name: "automatic"), chart = Self(name: "chart"), plot = Self(name: "plot") }
  public struct Strategy: Sendable {
    let fits: Bool
    public static let automatic = Self(fits: false), fit = Self(fits: true), padScale = Self(fits: false), disabled = Self(fits: false)
    /// Both the chart and the plot count as the plot.
    public static func fit(to boundary: Boundary) -> Self { fit }
  }
  var x: Strategy, y: Strategy
  public init(x: Strategy = .automatic, y: Strategy = .automatic) { (self.x, self.y) = (x, y) }
  public static let automatic = Self()
}
public struct AnnotationContext { public let targetSize: CGSize }

/// One mark of a chart.
public struct _ChartMark {
  enum Kind { case line, area, bar, point, rule, rectangle, sector }
  struct Note { let position: AnnotationPosition, alignment: Alignment, spacing: CGFloat, overflow: AnnotationOverflowResolution, make: (AnnotationContext) -> AnyView }
  var id = AnyHashable(0), kind: Kind
  var x: _ChartDatum?, y: _ChartDatum?, stacking: MarkStackingMethod?
  var width = MarkDimension.automatic, height = MarkDimension.automatic
  var style: AnyShapeStyle?, styleBy: _ChartDatum?
  var symbol: ChartSymbol?, symbolSize: CGFloat?, interpolation = InterpolationMethod.linear
  var opacity = 1.0, offset = CGSize.zero, zIndex = 0.0

  /// What few marks have. It lies outside of the mark, because a chart with hundreds of marks copies each of them many times in every picture.
  /// `z` and `solid` are only for Chart3D. `endOffsets` moves the ends of a bar, rectangle or rule, beside `offset`. Each one of `masks` hides the parts of
  /// this mark that its marks don't cover.
  private struct Rare {
    var xEnd: _ChartDatum?
    var yEnd: _ChartDatum?
    var z: _ChartDatum?
    var solid: Solid = Solid()
    var series: _ChartDatum?
    var innerRadius: MarkDimension = .automatic
    var outerRadius: MarkDimension = .automatic
    var angularInset: CGFloat = 0
    var symbolBy: _ChartDatum?
    var sizeBy: _ChartDatum?
    var stroke: StrokeStyle?
    var strokeBy: _ChartDatum?
    var place: (by: _ChartDatum, axis: Axis?, span: MarkDimension)?
    var blur: CGFloat = 0
    var corners: RectangleCornerRadii?
    var endOffsets: (xStart: CGFloat, xEnd: CGFloat, yStart: CGFloat, yEnd: CGFloat) = (0, 0, 0, 0)
    var shadow: (Color, CGFloat, CGFloat, CGFloat)?
    var clip: ((CGRect) -> Path)?
    var masks: [[_ChartMark]] = []
    var notes: [Note] = []
    var label: Text?
    var value: Text?
    var identifier: String?
    var isHidden: Bool = false
  }
  private final class Shared: @unchecked Sendable { var rare: Rare; init(_ rare: Rare) { self.rare = rare } }
  private var shared: Shared?
  private var rare: Rare {
    get { shared?.rare ?? Rare() }
    _modify {
      if shared == nil { shared = Shared(Rare()) } else if !isKnownUniquelyReferenced(&shared) { shared = Shared(shared!.rare) }
      yield &shared!.rare
    }
  }
  var xEnd: _ChartDatum? { get { if let shared { shared.rare.xEnd } else { nil } } _modify { yield &rare.xEnd } }
  var yEnd: _ChartDatum? { get { if let shared { shared.rare.yEnd } else { nil } } _modify { yield &rare.yEnd } }
  var z: _ChartDatum? { get { if let shared { shared.rare.z } else { nil } } _modify { yield &rare.z } }
  var solid: Solid { get { if let shared { shared.rare.solid } else { Solid() } } _modify { yield &rare.solid } }
  var series: _ChartDatum? { get { if let shared { shared.rare.series } else { nil } } _modify { yield &rare.series } }
  var innerRadius: MarkDimension { get { if let shared { shared.rare.innerRadius } else { .automatic } } _modify { yield &rare.innerRadius } }
  var outerRadius: MarkDimension { get { if let shared { shared.rare.outerRadius } else { .automatic } } _modify { yield &rare.outerRadius } }
  var angularInset: CGFloat { get { if let shared { shared.rare.angularInset } else { 0 } } _modify { yield &rare.angularInset } }
  var symbolBy: _ChartDatum? { get { if let shared { shared.rare.symbolBy } else { nil } } _modify { yield &rare.symbolBy } }
  var sizeBy: _ChartDatum? { get { if let shared { shared.rare.sizeBy } else { nil } } _modify { yield &rare.sizeBy } }
  var stroke: StrokeStyle? { get { if let shared { shared.rare.stroke } else { nil } } _modify { yield &rare.stroke } }
  var strokeBy: _ChartDatum? { get { if let shared { shared.rare.strokeBy } else { nil } } _modify { yield &rare.strokeBy } }
  var place: (by: _ChartDatum, axis: Axis?, span: MarkDimension)? { get { if let shared { shared.rare.place } else { nil } } _modify { yield &rare.place } }
  var blur: CGFloat { get { if let shared { shared.rare.blur } else { 0 } } _modify { yield &rare.blur } }
  var corners: RectangleCornerRadii? { get { if let shared { shared.rare.corners } else { nil } } _modify { yield &rare.corners } }
  var endOffsets: (xStart: CGFloat, xEnd: CGFloat, yStart: CGFloat, yEnd: CGFloat) { get { if let shared { shared.rare.endOffsets } else { (0, 0, 0, 0) } } _modify { yield &rare.endOffsets } }
  var shadow: (Color, CGFloat, CGFloat, CGFloat)? { get { if let shared { shared.rare.shadow } else { nil } } _modify { yield &rare.shadow } }
  var clip: ((CGRect) -> Path)? { get { if let shared { shared.rare.clip } else { nil } } _modify { yield &rare.clip } }
  var masks: [[_ChartMark]] { get { if let shared { shared.rare.masks } else { [] } } _modify { yield &rare.masks } }
  var notes: [Note] { get { if let shared { shared.rare.notes } else { [] } } _modify { yield &rare.notes } }
  var label: Text? { get { if let shared { shared.rare.label } else { nil } } _modify { yield &rare.label } }
  var value: Text? { get { if let shared { shared.rare.value } else { nil } } _modify { yield &rare.value } }
  var identifier: String? { get { if let shared { shared.rare.identifier } else { nil } } _modify { yield &rare.identifier } }
  var isHidden: Bool { get { if let shared { shared.rare.isHidden } else { false } } _modify { yield &rare.isHidden } }
  init(_ kind: Kind, x: _ChartDatum? = nil, xEnd: _ChartDatum? = nil, y: _ChartDatum? = nil, yEnd: _ChartDatum? = nil) {
    (self.kind, self.x, self.y) = (kind, x, y)
    if let xEnd { self.xEnd = xEnd }
    if let yEnd { self.yEnd = yEnd }
  }
}

@MainActor @preconcurrency public protocol ChartContent {
  associatedtype ChartBody: ChartContent
  @ChartContentBuilder @MainActor @preconcurrency var body: ChartBody { get }
  @MainActor @preconcurrency var _marks: [_ChartMark] { get }
}
extension ChartContent { public var _marks: [_ChartMark] { body._marks } }
extension Never: ChartContent {
  public typealias ChartBody = Never
  public var _marks: [_ChartMark] { [] } }
/// Marks that are already made.
public struct _ChartMarks: ChartContent {
  public var _marks: [_ChartMark]
  init(_ marks: [_ChartMark]) { _marks = marks }
  public var body: Never { return fatalError() }
}
public typealias AnyChartContent = _ChartMarks
extension _ChartMarks {
  public init<C: ChartContent>(_ content: C) { self.init(content._marks) }
}

@MainActor @preconcurrency @resultBuilder public enum ChartContentBuilder {
  /// The place in the builder is part of what identifies a mark.
  private static func join(_ parts: [_ChartMarks]) -> _ChartMarks {
    .init(parts.enumerated().flatMap { index, part in part._marks.map { var mark = $0; mark.id = AnyHashable([AnyHashable(index), mark.id]); return mark } })
  }
  public static func buildExpression<C: ChartContent>(_ content: C) -> _ChartMarks { .init(content._marks) }
  public static func buildBlock(_ parts: _ChartMarks...) -> _ChartMarks { join(parts) }
  public static func buildOptional(_ part: _ChartMarks?) -> _ChartMarks { part ?? .init([]) }
  public static func buildEither(first: _ChartMarks) -> _ChartMarks { join([first]) }
  public static func buildEither(second: _ChartMarks) -> _ChartMarks { join([.init([]), second]) }
  public static func buildLimitedAvailability<C: ChartContent>(_ content: C) -> _ChartMarks { .init(content._marks) }
}
extension ForEach: ChartContent where Content: ChartContent {
  public typealias ChartBody = Never
  public var body: Never { return fatalError() }
  public var _marks: [_ChartMark] {
    data.flatMap { element in content(element)._marks.map { var mark = $0; mark.id = AnyHashable([AnyHashable(_id(of: element)), mark.id]); return mark } }
  }
}
extension ForEach where Content: ChartContent {
  @_disfavoredOverload public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> Content) { self.init(_data: data, id: { $0[keyPath: id] }, content: content) }
  @_disfavoredOverload public init(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(_data: data, id: { $0.id }, content: content) }
  @_disfavoredOverload public init(_ data: Range<Int>, @ChartContentBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int { self.init(_data: data, id: { $0 }, content: content) }
}
extension Group: ChartContent where Content: ChartContent {
  public typealias ChartBody = Never
  public var body: Never { return fatalError() }
  public var _marks: [_ChartMark] { _content._marks }
}
extension Group where Content: ChartContent { @_disfavoredOverload public init(@ChartContentBuilder content: () -> Content) { self.init(_content: content()) } }
/// Marks that are layered over each other as one, with their own modifiers.
public struct Plot<Content: ChartContent>: ChartContent {
  let content: Content
  @_disfavoredOverload public init(@ChartContentBuilder content: () -> Content) { self.content = content() }
  public var _marks: [_ChartMark] { content._marks }
  public var body: Never { return fatalError() }
}

// MARK: - The marks

public struct LineMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) { mark = .init(.line, x: x.datum, y: y.datum) }
  public init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) { self.init(x: x, y: y); mark.series = series.datum }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
public struct AreaMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, stacking: MarkStackingMethod = .standard) { mark = .init(.area, x: x.datum, y: y.datum); mark.stacking = stacking }
  public init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>, stacking: MarkStackingMethod = .standard) { self.init(x: x, y: y, stacking: stacking); mark.series = series.datum }
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { mark = .init(.area, x: x.datum, y: yStart.datum, yEnd: yEnd.datum) }
  public init<X: Plottable, Y: Plottable, S: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, series: PlottableValue<S>) { self.init(x: x, yStart: yStart, yEnd: yEnd); mark.series = series.datum }
  /// Lying: from one place to another along x, as in a violin plot.
  public init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) { mark = .init(.area, x: xStart.datum, xEnd: xEnd.datum, y: y.datum) }
  public init<X: Plottable, Y: Plottable, S: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, series: PlottableValue<S>) { self.init(xStart: xStart, xEnd: xEnd, y: y); mark.series = series.datum }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
public struct PointMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>) { mark = .init(.point, x: x.datum, y: y.datum) }
  public init<X: Plottable>(x: PlottableValue<X>, y: CGFloat? = nil) { mark = .init(.point, x: x.datum) }
  public init<Y: Plottable>(x: CGFloat? = nil, y: PlottableValue<Y>) { mark = .init(.point, y: y.datum) }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
public struct BarMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) {
    mark = .init(.bar, x: x.datum, y: y.datum); (mark.width, mark.height, mark.stacking) = (width, height, stacking)
  }
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) { mark = .init(.bar, x: x.datum, y: yStart.datum, yEnd: yEnd.datum); mark.width = width }
  public init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) { mark = .init(.bar, x: xStart.datum, xEnd: xEnd.datum, y: y.datum); mark.height = height }
  /// One number alone is the length of the bar. Any other value gives a strip over the whole height or width.
  public init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) {
    mark = .init(.bar, x: x.datum); (mark.width, mark.stacking) = (width, stacking)
  }
  public init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic, stacking: MarkStackingMethod = .standard) { mark = .init(.bar, y: y.datum); (mark.height, mark.stacking) = (height, stacking) }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
public struct RectangleMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, y: PlottableValue<Y>, width: MarkDimension = .automatic, height: MarkDimension = .automatic) { mark = .init(.rectangle, x: x.datum, y: y.datum); (mark.width, mark.height) = (width, height) }
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>, width: MarkDimension = .automatic) { mark = .init(.rectangle, x: x.datum, y: yStart.datum, yEnd: yEnd.datum); mark.width = width }
  public init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>, height: MarkDimension = .automatic) { mark = .init(.rectangle, x: xStart.datum, xEnd: xEnd.datum, y: y.datum); mark.height = height }
  public init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { mark = .init(.rectangle, x: xStart.datum, xEnd: xEnd.datum, y: yStart.datum, yEnd: yEnd.datum) }
  public init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil, width: MarkDimension = .automatic) { mark = .init(.rectangle, x: x.datum); mark.width = width }
  public init<X: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { mark = .init(.rectangle, x: xStart.datum, xEnd: xEnd.datum) }
  public init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { mark = .init(.rectangle, y: yStart.datum, yEnd: yEnd.datum) }
  public init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>, height: MarkDimension = .automatic) { mark = .init(.rectangle, y: y.datum); mark.height = height }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
public struct RuleMark: ChartContent {
  var mark: _ChartMark
  public init<X: Plottable>(x: PlottableValue<X>, yStart: CGFloat? = nil, yEnd: CGFloat? = nil) { mark = .init(.rule, x: x.datum) }
  public init<Y: Plottable>(xStart: CGFloat? = nil, xEnd: CGFloat? = nil, y: PlottableValue<Y>) { mark = .init(.rule, y: y.datum) }
  public init<X: Plottable, Y: Plottable>(x: PlottableValue<X>, yStart: PlottableValue<Y>, yEnd: PlottableValue<Y>) { mark = .init(.rule, x: x.datum, y: yStart.datum, yEnd: yEnd.datum) }
  public init<X: Plottable, Y: Plottable>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) { mark = .init(.rule, x: xStart.datum, xEnd: xEnd.datum, y: y.datum) }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}
/// A slice of a pie or ring.
public struct SectorMark: ChartContent {
  var mark: _ChartMark
  public init<V: Plottable>(angle: PlottableValue<V>, innerRadius: MarkDimension = .automatic, outerRadius: MarkDimension = .automatic, angularInset: CGFloat? = nil) {
    mark = .init(.sector, y: angle.datum); (mark.innerRadius, mark.outerRadius, mark.angularInset) = (innerRadius, outerRadius, angularInset ?? 0)
  }
  public var _marks: [_ChartMark] { [mark] }
  public var body: Never { return fatalError() }
}

// MARK: - Symbols

nonisolated public protocol ChartSymbolShape: Shape { var perceptualUnitRect: CGRect { get } }
public struct BasicChartSymbolShape: ChartSymbolShape, Hashable {
  enum Kind: Int { case circle, square, triangle, diamond, pentagon, plus, cross, asterisk }
  let kind: Kind
  var lineWidth: CGFloat?
  static let all: [Self] = (0..<8).map { Self(kind: Kind(rawValue: $0)!) }
  nonisolated public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
  public func strokeBorder(lineWidth: CGFloat = 1) -> Self { var copy = self; copy.lineWidth = lineWidth; return copy }
  nonisolated public func path(in rect: CGRect) -> Path {
    let full = outline(rect.insetBy(dx: (lineWidth ?? 0) / 2, dy: (lineWidth ?? 0) / 2))
    return lineWidth.map { full.strokedPath(StrokeStyle(lineWidth: $0)) } ?? full
  }
  nonisolated private func outline(_ r: CGRect) -> Path {
    func polygon(_ corners: Int, _ turn: Double) -> Path {
      Path { path in
        for i in 0..<corners {
          let angle = turn + Double(i) * 2 * .pi / Double(corners), point = CGPoint(x: r.midX + cos(angle) * r.width * 0.58, y: r.midY + sin(angle) * r.height * 0.58)
          if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
      }
    }
    func bars(_ angles: [Double]) -> Path {
      Path { path in
        for angle in angles { let dx = cos(angle) * r.width / 2, dy = sin(angle) * r.height / 2; path.move(to: CGPoint(x: r.midX - dx, y: r.midY - dy)); path.addLine(to: CGPoint(x: r.midX + dx, y: r.midY + dy)) }
      }
      .strokedPath(StrokeStyle(lineWidth: r.width * 0.25))
    }
    switch kind {
    case .circle: return Path(ellipseIn: r)
    case .square: return Path(r.insetBy(dx: r.width * 0.06, dy: r.height * 0.06))
    case .triangle: return polygon(3, -.pi / 2)
    case .diamond: return polygon(4, -.pi / 2)
    case .pentagon: return polygon(5, -.pi / 2)
    case .plus: return bars([0, .pi / 2])
    case .cross: return bars([.pi / 4, -.pi / 4])
    case .asterisk: return bars([.pi / 2, .pi / 6, -.pi / 6])
    }
  }
}
extension ChartSymbolShape where Self == BasicChartSymbolShape {
  public static var circle: Self { .init(kind: .circle) }
  public static var square: Self { .init(kind: .square) }
  public static var triangle: Self { .init(kind: .triangle) }
  public static var diamond: Self { .init(kind: .diamond) }
  public static var pentagon: Self { .init(kind: .pentagon) }
  public static var plus: Self { .init(kind: .plus) }
  public static var cross: Self { .init(kind: .cross) }
  public static var asterisk: Self { .init(kind: .asterisk) }
}
private protocol OutlinedSymbol { var full: AnyShape { get } }
struct OutlinedSymbolShape<Base: ChartSymbolShape>: ChartSymbolShape, OutlinedSymbol {
  fileprivate var full: AnyShape { AnyShape(base) }
  let base: Base, style: StrokeStyle
  nonisolated var perceptualUnitRect: CGRect { base.perceptualUnitRect }
  nonisolated func path(in rect: CGRect) -> Path { style.lineWidth <= 0 ? Path() : base.path(in: rect.insetBy(dx: style.lineWidth / 2, dy: style.lineWidth / 2)).strokedPath(style) }
}
extension ChartSymbolShape {
  /// The shape with what is inside its outline.
  fileprivate var inside: AnyShape {
    if let outlined = self as? any OutlinedSymbol { return outlined.full }
    guard var basic = self as? BasicChartSymbolShape else { return AnyShape(self) }
    basic.lineWidth = nil
    return AnyShape(basic)
  }
  public func strokeBorder(lineWidth: CGFloat = 1) -> some ChartSymbolShape { OutlinedSymbolShape(base: self, style: StrokeStyle(lineWidth: lineWidth)) }
  public func strokeBorder(style: StrokeStyle) -> some ChartSymbolShape { OutlinedSymbolShape(base: self, style: style) }
}
extension Circle: ChartSymbolShape { nonisolated public var perceptualUnitRect: CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) } }
enum ChartSymbol { case shape(AnyShape, inside: AnyShape), view(AnyView) }

// MARK: - Modifiers

extension ChartContent {
  private func change(_ change: (inout _ChartMark) -> Void) -> _ChartMarks { .init(_marks.map { var mark = $0; change(&mark); return mark }) }

  public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some ChartContent { change { $0.style = AnyShapeStyle(style) } }
  public func foregroundStyle<D: Plottable>(by value: PlottableValue<D>) -> some ChartContent { change { $0.styleBy = value.datum } }
  public func opacity(_ value: Double) -> some ChartContent { change { $0.opacity *= value } }
  public func blur(radius: CGFloat) -> some ChartContent { change { $0.blur = radius } }
  public func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { change { $0.shadow = (color, radius, x, y) } }
  public func cornerRadius(_ radius: CGFloat, style: RoundedCornerStyle = .continuous) -> some ChartContent { change { $0.corners = .init(topLeading: radius, bottomLeading: radius, bottomTrailing: radius, topTrailing: radius) } }
  public func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> some ChartContent {
    change { mark in
      if let shape = shape as? UnevenRoundedRectangle { mark.corners = shape.cornerRadii } else { mark.clip = { shape.path(in: $0) } }
    }
  }
  public func mask<C: ChartContent>(@ChartContentBuilder content: () -> C) -> some ChartContent { let marks = content()._marks; return change { $0.masks.append(marks) } }
  public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { change { $0.offset.width += x; $0.offset.height += y } }
  @_disfavoredOverload public func offset(x: CGFloat = 0, yStart: CGFloat = 0, yEnd: CGFloat = 0) -> some ChartContent { offset(xStart: x, xEnd: x, yStart: yStart, yEnd: yEnd) }
  @_disfavoredOverload public func offset(xStart: CGFloat = 0, xEnd: CGFloat = 0, y: CGFloat = 0) -> some ChartContent { offset(xStart: xStart, xEnd: xEnd, yStart: y, yEnd: y) }
  /// Lines, points and areas have no ends to move apart: they move with the end.
  public func offset(xStart: CGFloat, xEnd: CGFloat, yStart: CGFloat, yEnd: CGFloat) -> some ChartContent {
    change {
      guard [.bar, .rectangle, .rule].contains($0.kind) else { $0.offset.width += xEnd; $0.offset.height += yEnd; return }
      let now = $0.endOffsets
      $0.endOffsets = (now.xStart + xStart, now.xEnd + xEnd, now.yStart + yStart, now.yEnd + yEnd)
    }
  }
  public func offset(_ offset: CGSize) -> some ChartContent { self.offset(x: offset.width, y: offset.height) }
  public func zIndex(_ value: Double) -> some ChartContent { change { $0.zIndex = value } }
  public func compositingLayer() -> some ChartContent { self }
  public func alignsMarkStylesWithPlotArea(_ aligns: Bool = true) -> some ChartContent { self }

  public func lineStyle(_ style: StrokeStyle) -> some ChartContent { change { $0.stroke = style } }
  public func lineStyle<D: Plottable>(by value: PlottableValue<D>) -> some ChartContent { change { $0.strokeBy = value.datum } }
  public func interpolationMethod(_ method: InterpolationMethod) -> some ChartContent { change { $0.interpolation = method } }
  public func symbol<S: ChartSymbolShape>(_ shape: S) -> some ChartContent { change { $0.symbol = .shape(AnyShape(shape), inside: shape.inside) } }
  public func symbol<D: Plottable>(by value: PlottableValue<D>) -> some ChartContent { change { $0.symbolBy = value.datum } }
  public func symbol<V: View>(@ViewBuilder symbol: () -> V) -> some ChartContent { let view = AnyView(symbol()); return change { $0.symbol = .view(view) } }
  /// The area of the symbol in square points.
  public func symbolSize(_ area: CGFloat) -> some ChartContent { change { $0.symbolSize = area } }
  public func symbolSize(_ size: CGSize) -> some ChartContent { symbolSize(size.width * size.height * .pi / 4) }
  public func symbolSize<D: Plottable>(by value: PlottableValue<D>) -> some ChartContent { change { $0.sizeBy = value.datum } }
  public func position<D: Plottable>(by value: PlottableValue<D>, axis: Axis? = nil, span: MarkDimension = .automatic) -> some ChartContent { change { $0.place = (value.datum, axis, span) } }

  public func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some ChartContent {
    let view = AnyView(content())
    return note(position, alignment, spacing, .automatic) { _ in view }
  }
  public func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: @escaping (AnnotationContext) -> C) -> some ChartContent {
    note(position, alignment, spacing, .automatic) { AnyView(content($0)) }
  }
  public func annotation<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment = .center, spacing: CGFloat? = nil, overflowResolution: AnnotationOverflowResolution, @ViewBuilder content: () -> C) -> some ChartContent {
    let view = AnyView(content())
    return note(position, alignment, spacing, overflowResolution) { _ in view }
  }
  private func note(_ position: AnnotationPosition, _ alignment: Alignment, _ spacing: CGFloat?, _ overflow: AnnotationOverflowResolution, _ make: @escaping (AnnotationContext) -> AnyView) -> _ChartMarks {
    change { $0.notes.append(.init(position: position, alignment: alignment, spacing: spacing ?? 4, overflow: overflow, make: make)) }
  }

  public func accessibilityLabel(_ label: Text) -> some ChartContent { change { $0.label = label } }
  public func accessibilityLabel(_ label: LocalizedStringKey) -> some ChartContent { change { $0.label = Text(label) } }
  @_disfavoredOverload public func accessibilityLabel<S: StringProtocol>(_ label: S) -> some ChartContent { change { $0.label = Text(label) } }
  public func accessibilityValue(_ value: Text) -> some ChartContent { change { $0.value = value } }
  public func accessibilityValue(_ value: LocalizedStringKey) -> some ChartContent { change { $0.value = Text(value) } }
  @_disfavoredOverload public func accessibilityValue<S: StringProtocol>(_ value: S) -> some ChartContent { change { $0.value = Text(value) } }
  public func accessibilityIdentifier(_ identifier: String) -> some ChartContent { change { $0.identifier = identifier } }
  public func accessibilityHidden(_ isHidden: Bool) -> some ChartContent { change { $0.isHidden = isHidden } }
}
