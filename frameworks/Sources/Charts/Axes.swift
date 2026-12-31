import Foundation
import SwiftUI

public struct AxisMarkPosition: Hashable, Sendable {
  let name: String
  public static let automatic = Self(name: "automatic"), leading = Self(name: "leading"), trailing = Self(name: "trailing"), top = Self(name: "top"), bottom = Self(name: "bottom")
}
public struct AxisMarkPreset: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), extended = Self(name: "extended"), aligned = Self(name: "aligned"), inset = Self(name: "inset") }
public struct AxisMarkValues {
  enum Kind { case automatic(Int?, minimum: Double?), step(Double), dates(Calendar.Component, Int, Calendar), list([_ChartValue]) }
  let kind: Kind
  /// Whether the domain goes on to the next value of the axis at each end.
  var roundsLow = true, roundsHigh = true
  public static var automatic: Self { .init(kind: .automatic(nil, minimum: nil)) }
  public static func automatic(desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { .init(kind: .automatic(desiredCount, minimum: nil), roundsLow: roundLowerBound ?? true, roundsHigh: roundUpperBound ?? true) }
  public static func automatic<P: Plottable>(minimumStride: P, desiredCount: Int? = nil, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { .init(kind: .automatic(desiredCount, minimum: minimumStride.chartValue.number), roundsLow: roundLowerBound ?? true, roundsHigh: roundUpperBound ?? true) }
  public static func stride<P: Plottable>(by step: P, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil) -> Self { .init(kind: .step(step.chartValue.number ?? 1), roundsLow: roundLowerBound ?? true, roundsHigh: roundUpperBound ?? true) }
  public static func stride(by component: Calendar.Component, count: Int = 1, roundLowerBound: Bool? = nil, roundUpperBound: Bool? = nil, calendar: Calendar? = nil) -> Self { .init(kind: .dates(component, max(count, 1), calendar ?? .autoupdatingCurrent)) }
}
public struct AxisValue {
  public let index: Int, count: Int
  let value: _ChartValue
  public func `as`<P: Plottable>(_ type: P.Type) -> P? { P(chartValue: value) }
}

public struct _AxisElement {
  enum Kind {
    case line, tick(CGFloat?)
    /// Without a view, the value in the usual form.
    case label((@MainActor (_ChartValue, Calendar.Component?) -> AnyView)?, isCentered: Bool?)
  }
  var kind: Kind, stroke: StrokeStyle? = nil, isCentered: Bool? = nil, style: AnyShapeStyle? = nil, font: Font? = nil, offset = CGSize.zero, anchor: UnitPoint? = nil, spacing: CGFloat? = nil, collisions = AxisValueLabelCollisionResolution.automatic
}
@MainActor @preconcurrency public protocol AxisMark { var _elements: [_AxisElement] { get } }
public struct _AxisElements: AxisMark { public let _elements: [_AxisElement] }
@MainActor @preconcurrency @resultBuilder public enum AxisMarkBuilder {
  public static func buildExpression<M: AxisMark>(_ mark: M) -> _AxisElements { .init(_elements: mark._elements) }
  public static func buildBlock(_ parts: _AxisElements...) -> _AxisElements { .init(_elements: parts.flatMap(\._elements)) }
  public static func buildOptional(_ part: _AxisElements?) -> _AxisElements { part ?? .init(_elements: []) }
  public static func buildEither(first: _AxisElements) -> _AxisElements { first }
  public static func buildEither(second: _AxisElements) -> _AxisElements { second }
  public static func buildLimitedAvailability<M: AxisMark>(_ mark: M) -> _AxisElements { .init(_elements: mark._elements) }
}
extension AxisMark {
  private func change(_ change: (inout _AxisElement) -> Void) -> _AxisElements { .init(_elements: _elements.map { var copy = $0; change(&copy); return copy }) }
  public func foregroundStyle<S: ShapeStyle>(_ style: S) -> some AxisMark { change { $0.style = AnyShapeStyle(style) } }
  public func font(_ font: Font?) -> some AxisMark { change { $0.font = font } }
  public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some AxisMark { change { $0.offset.width += x; $0.offset.height += y } }
  public func offset(_ offset: CGSize) -> some AxisMark { self.offset(x: offset.width, y: offset.height) }
}
public struct AxisGridLine: AxisMark {
  public let _elements: [_AxisElement]
  public init(centered: Bool? = nil, stroke: StrokeStyle? = nil) { _elements = [.init(kind: .line, stroke: stroke, isCentered: centered)] }
}
public struct AxisTick: AxisMark {
  public struct Length: ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    var points: CGFloat?
    public init(integerLiteral value: Int) { points = CGFloat(value) }
    public init(floatLiteral value: Double) { points = value }
    init(_ points: CGFloat?) { self.points = points }
    public static var automatic: Self { .init(nil) }
    public static var label: Self { .init(nil) }
    public static var longestLabel: Self { .init(nil) }
    public static func label(extendPastBy length: CGFloat = 0) -> Self { .init(12 + length) }
    public static func longestLabel(extendPastBy length: CGFloat = 0) -> Self { .init(12 + length) }
  }
  public let _elements: [_AxisElement]
  /// Without a length, ticks below the plot go on to the end of the labels.
  public init(centered: Bool? = nil, length: Length = .automatic, stroke: StrokeStyle? = nil) { _elements = [.init(kind: .tick(length.points), stroke: stroke, isCentered: centered)] }
  public init(centered: Bool? = nil, length: CGFloat, stroke: StrokeStyle? = nil) { self.init(centered: centered, length: Length(length), stroke: stroke) }
}
public struct AxisValueLabelOrientation: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), horizontal = Self(name: "horizontal"), vertical = Self(name: "vertical"), verticalReversed = Self(name: "verticalReversed") }
public struct AxisValueLabelCollisionResolution: Hashable, Sendable {
  let name: String
  public static let automatic = Self(name: "automatic"), disabled = Self(name: "disabled"), truncate = Self(name: "truncate"), greedy = Self(name: "greedy")
  public static func greedy(priority: Double = 0, minimumSpacing: CGFloat? = nil) -> Self { greedy }
}
public struct AxisValueLabel<Content: View>: AxisMark {
  public let _elements: [_AxisElement]
  private init(_ make: (@MainActor (_ChartValue, Calendar.Component?) -> AnyView)?, _ centered: Bool?, _ anchor: UnitPoint?, _ spacing: CGFloat?, _ collisions: AxisValueLabelCollisionResolution) { _elements = [.init(kind: .label(make, isCentered: centered), isCentered: centered, anchor: anchor, spacing: spacing, collisions: collisions)] }
  public init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
    let view = AnyView(content())
    self.init({ _, _ in view }, centered, anchor, horizontalSpacing ?? verticalSpacing, collisionResolution)
  }
}
extension AxisValueLabel where Content == Text {
  public init(centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
    self.init(nil, centered, anchor, horizontalSpacing ?? verticalSpacing, collisionResolution)
  }
  public init(_ title: LocalizedStringKey, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
    self.init({ _, _ in AnyView(Text(title)) }, centered, anchor, horizontalSpacing ?? verticalSpacing, collisionResolution)
  }
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
    self.init({ _, _ in AnyView(Text(title)) }, centered, anchor, horizontalSpacing ?? verticalSpacing, collisionResolution)
  }
  public init<F: FormatStyle>(format: F, centered: Bool? = nil, anchor: UnitPoint? = nil, multiLabelAlignment: Alignment? = nil, collisionResolution: AxisValueLabelCollisionResolution = .automatic, offsetsMarks: Bool? = nil, orientation: AxisValueLabelOrientation = .automatic, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) where F.FormatInput: Plottable, F.FormatOutput == String {
    self.init({ value, _ in AnyView(F.FormatInput(chartValue: value).map { Text(verbatim: format.format($0)) } ?? AxisText.text(value, nil)) }, centered, anchor, horizontalSpacing ?? verticalSpacing, collisionResolution)
  }
}
enum AxisText {
  static func text(_ value: _ChartValue, _ unit: Calendar.Component?, withYear: Bool = false) -> Text {
    switch value {
    case .category(let name): return Text(verbatim: name)
    case .number(let n): return Text(verbatim: n.formatted(.number.precision(.fractionLength(0...3))))
    case .date(let n):
      let date = Date(timeIntervalSinceReferenceDate: n)
      switch unit {
      case .year?: return Text(verbatim: date.formatted(.dateTime.year()))
      case .month?, .quarter? where withYear: return Text(verbatim: date.formatted(.dateTime.month(.abbreviated).year()))
      case .month?, .quarter?: return Text(verbatim: date.formatted(.dateTime.month(.abbreviated)))
      case .hour?: return Text(verbatim: date.formatted(.dateTime.hour()))
      case .minute?: return Text(verbatim: date.formatted(.dateTime.hour().minute()))
      case .second?: return Text(verbatim: date.formatted(.dateTime.minute().second()))
      default: return Text(verbatim: date.formatted(.dateTime.month(.abbreviated).day()))
      }
    }
  }
}

public struct _AxisMarkSet { var position: AxisMarkPosition, values: AxisMarkValues, make: (@MainActor (AxisValue) -> [_AxisElement])? }
@MainActor @preconcurrency public protocol AxisContent { var _sets: [_AxisMarkSet] { get } }
public struct _AxisSets: AxisContent { public let _sets: [_AxisMarkSet] }
@MainActor @preconcurrency @resultBuilder public enum AxisContentBuilder {
  public static func buildExpression<C: AxisContent>(_ content: C) -> _AxisSets { .init(_sets: content._sets) }
  public static func buildBlock(_ parts: _AxisSets...) -> _AxisSets { .init(_sets: parts.flatMap(\._sets)) }
  public static func buildOptional(_ part: _AxisSets?) -> _AxisSets { part ?? .init(_sets: []) }
  public static func buildEither(first: _AxisSets) -> _AxisSets { first }
  public static func buildEither(second: _AxisSets) -> _AxisSets { second }
  public static func buildLimitedAvailability<C: AxisContent>(_ content: C) -> _AxisSets { .init(_sets: content._sets) }
}
public struct AxisMarks<Content: AxisMark>: AxisContent {
  public let _sets: [_AxisMarkSet]
  public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping (AxisValue) -> Content) { _sets = [.init(position: position, values: values) { content($0)._elements }] }
  public init<P: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [P], @AxisMarkBuilder content: @escaping (AxisValue) -> Content) { self.init(preset: preset, position: position, values: .init(kind: .list(values.map(\.chartValue))), content: content) }
  public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, @AxisMarkBuilder content: @escaping () -> Content) { self.init(preset: preset, position: position, values: values) { (_: AxisValue) -> Content in return content() } }
  public init<P: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [P], @AxisMarkBuilder content: @escaping () -> Content) { self.init(preset: preset, position: position, values: values) { (_: AxisValue) -> Content in return content() } }
}
extension AxisMarks where Content == _AxisElements {
  public init(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) {
    _sets = [.init(position: position, values: values, make: stroke.map { stroke in { _ in AxisGridLine(stroke: stroke)._elements + AxisTick(stroke: stroke)._elements + AxisValueLabel()._elements } })]
  }
  public init<P: Plottable>(preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [P], stroke: StrokeStyle? = nil) { self.init(preset: preset, position: position, values: .init(kind: .list(values.map(\.chartValue))), stroke: stroke) }
  public init<F: FormatStyle>(format: F, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: AxisMarkValues = .automatic, stroke: StrokeStyle? = nil) where F.FormatInput: Plottable, F.FormatOutput == String {
    _sets = [.init(position: position, values: values) { _ in AxisGridLine(stroke: stroke)._elements + AxisTick(stroke: stroke)._elements + AxisValueLabel(format: format)._elements }]
  }
  public init<F: FormatStyle, P: Plottable>(format: F, preset: AxisMarkPreset = .automatic, position: AxisMarkPosition = .automatic, values: [P], stroke: StrokeStyle? = nil) where F.FormatInput: Plottable, F.FormatOutput == String { self.init(format: format, preset: preset, position: position, values: .init(kind: .list(values.map(\.chartValue))), stroke: stroke) }
}
