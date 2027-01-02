import Foundation
import Spatial
@_spi(Builders) import SwiftUI
import simd

// What goes inside `Chart3D { … }`: points, rules, rectangles and surfaces, as in a flat chart one list of marks.

/// What only marks in space have.
struct Solid {
  var function: ((Double, Double) -> Double)?, names: (x: Text, y: Text, z: Text)?
  var surface: BasicChart3DSurfaceStyle?, shape = BasicChart3DSymbolShape.sphere, size: CGFloat?, turn: Rotation3D?
  var roughness = 0.6, metalness = 0.0
}

@MainActor @preconcurrency public protocol Chart3DContent {
  associatedtype Body: Chart3DContent
  @Chart3DContentBuilder @MainActor @preconcurrency var body: Body { get }
  @MainActor @preconcurrency var _marks3D: [_ChartMark] { get }
}
extension Chart3DContent { public var _marks3D: [_ChartMark] { body._marks3D } }
extension Never: Chart3DContent { public var _marks3D: [_ChartMark] { [] } }
/// Marks that are already made.
public struct _Chart3DMarks: Chart3DContent {
  public let _marks3D: [_ChartMark]
  public var body: Never { return fatalError() }
}
@MainActor @preconcurrency @resultBuilder public enum Chart3DContentBuilder {
  public static func buildExpression<C: Chart3DContent>(_ content: C) -> _Chart3DMarks { .init(_marks3D: content._marks3D) }
  public static func buildBlock(_ parts: _Chart3DMarks...) -> _Chart3DMarks { .init(_marks3D: parts.flatMap(\._marks3D)) }
  public static func buildOptional(_ part: _Chart3DMarks?) -> _Chart3DMarks { part ?? .init(_marks3D: []) }
  public static func buildEither(first: _Chart3DMarks) -> _Chart3DMarks { first }
  public static func buildEither(second: _Chart3DMarks) -> _Chart3DMarks { second }
  public static func buildLimitedAvailability<C: Chart3DContent>(_ content: C) -> _Chart3DMarks { .init(_marks3D: content._marks3D) }
}
extension ForEach: Chart3DContent where Content: Chart3DContent {
  public var body: Never { return fatalError() }
  public var _marks3D: [_ChartMark] { data.flatMap { content($0)._marks3D } }
}
extension ForEach where Content: Chart3DContent {
  public init(_ data: Data, id: KeyPath<Data.Element, ID>, @Chart3DContentBuilder content: @escaping (Data.Element) -> Content) { self.init(_data: data, id: { $0[keyPath: id] }, content: content) }
  public init(_ data: Data, @Chart3DContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(_data: data, id: { $0.id }, content: content) }
  public init(_ data: Range<Int>, @Chart3DContentBuilder content: @escaping (Int) -> Content) where Data == Range<Int>, ID == Int { self.init(_data: data, id: { $0 }, content: content) }
}
extension Group: Chart3DContent where Content: Chart3DContent {
  public var body: Never { return fatalError() }
  public var _marks3D: [_ChartMark] { _content._marks3D }
}
extension Group where Content: Chart3DContent { public init(@Chart3DContentBuilder content: () -> Content) { self.init(_content: content()) } }

extension PointMark: Chart3DContent {
  public init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { mark = .init(.point, x: x.datum, y: y.datum); mark.z = z.datum }
  public var _marks3D: [_ChartMark] { [mark] }
}
extension RuleMark: Chart3DContent {
  public init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { mark = .init(.rule, x: x.datum, y: y.datum); mark.z = z.datum }
  public var _marks3D: [_ChartMark] { [mark] }
}
extension RectangleMark: Chart3DContent {
  public init(x: PlottableValue<some Plottable>, y: PlottableValue<some Plottable>, z: PlottableValue<some Plottable>) { mark = .init(.rectangle, x: x.datum, y: y.datum); mark.z = z.datum }
  public var _marks3D: [_ChartMark] { [mark] }
}
/// The surface of a function y = f(x, z).
public struct SurfacePlot: Chart3DContent {
  public let _marks3D: [_ChartMark]
  public init(x: Text, y: Text, z: Text, function: @escaping (Double, Double) -> Double) {
    var mark = _ChartMark(.area)
    (mark.solid.function, mark.solid.names) = (function, (x, y, z))
    _marks3D = [mark]
  }
  public init(x: LocalizedStringKey, y: LocalizedStringKey, z: LocalizedStringKey, function: @escaping (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: function) }
  @_disfavoredOverload public init(x: LocalizedStringResource, y: LocalizedStringResource, z: LocalizedStringResource, function: @escaping (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: function) }
  @_disfavoredOverload public init(x: some StringProtocol, y: some StringProtocol, z: some StringProtocol, function: @escaping (Double, Double) -> Double) { self.init(x: Text(x), y: Text(y), z: Text(z), function: function) }
  public var body: Never { return fatalError() }
}

public protocol Chart3DSymbolShape {}
public struct BasicChart3DSymbolShape: Chart3DSymbolShape, Hashable, Sendable {
  enum Kind { case sphere, cube, cone, cylinder }
  let kind: Kind
}
extension Chart3DSymbolShape where Self == BasicChart3DSymbolShape {
  public static var sphere: Self { .init(kind: .sphere) }
  public static var cube: Self { .init(kind: .cube) }
  public static var cone: Self { .init(kind: .cone) }
  public static var cylinder: Self { .init(kind: .cylinder) }
}
public protocol Chart3DSurfaceStyle: Hashable {}
public struct BasicChart3DSurfaceStyle: Chart3DSurfaceStyle {
  var gradient: Gradient?, range: ClosedRange<CGFloat>?, isNormal = false
}
extension Chart3DSurfaceStyle where Self == BasicChart3DSurfaceStyle {
  public static var heightBased: Self { .init() }
  public static var normalBased: Self { .init(isNormal: true) }
  public static func heightBased(_ gradient: Gradient, yRange: ClosedRange<CGFloat>? = nil) -> Self { .init(gradient: gradient, range: yRange) }
  public static func heightBased(yRange: ClosedRange<CGFloat>) -> Self { .init(range: yRange) }
}

extension Chart3DContent {
  private func change(_ change: (inout _ChartMark) -> Void) -> _Chart3DMarks { .init(_marks3D: _marks3D.map { var mark = $0; change(&mark); return mark }) }

  public func foregroundStyle(_ style: some ShapeStyle) -> some Chart3DContent { change { $0.style = AnyShapeStyle(style); $0.solid.surface = nil } }
  public func foregroundStyle(_ style: some Chart3DSurfaceStyle) -> some Chart3DContent { change { $0.solid.surface = style as? BasicChart3DSurfaceStyle } }
  public func foregroundStyle<D: Plottable>(by value: PlottableValue<D>) -> some Chart3DContent { change { $0.styleBy = value.datum } }
  public func symbol<S: Chart3DSymbolShape>(_ symbol: S) -> some Chart3DContent { change { $0.solid.shape = symbol as? BasicChart3DSymbolShape ?? .sphere } }
  /// As a part of the length of the chart's sides.
  public func symbolSize(_ size: CGFloat) -> some Chart3DContent { change { $0.solid.size = size } }
  public func symbolRotation(_ rotation: Rotation3D) -> some Chart3DContent { change { $0.solid.turn = rotation } }
  public func roughness(_ value: Double) -> some Chart3DContent { change { $0.solid.roughness = min(max(value, 0), 1) } }
  public func metalness(_ value: Double) -> some Chart3DContent { change { $0.solid.metalness = min(max(value, 0), 1) } }
}
