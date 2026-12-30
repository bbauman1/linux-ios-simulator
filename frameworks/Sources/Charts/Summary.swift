import Foundation
import SwiftUI

/// What VoiceOver reads for a chart: one element for each name, or for each stretch of dates or numbers.
struct ChartSummary: Identifiable {
  let id: Int, rect: CGRect, label: Text, value: Text

  /// Whether the mark is read as part of a stretch. Marks with words of their own, rules and slices stand for themselves.
  static func covers(_ mark: _ChartMark) -> Bool {
    guard mark.kind != .rule, mark.kind != .sector, mark.label == nil, mark.value == nil, mark.identifier == nil, !mark.isHidden else { return false }
    return mark.x != nil && mark.y != nil
  }

  @MainActor static func all(_ model: ChartModel, in size: CGSize) -> [ChartSummary] {
    let marks = model.marks.filter { covers($0.mark) }
    guard let first = marks.first else { return [] }
    // Along the names, dates or numbers that the values belong to.
    let isLying = first.isHorizontal, scale = isLying ? model.y : model.x, length = isLying ? size.height : size.width
    func key(_ placed: ChartModel.Placed) -> _ChartDatum { isLying ? placed.mark.y! : placed.mark.x! }
    var stretches: [Stretch] = []
    if scale.isNames {
      stretches = marks.map { Stretch(start: key($0).value, end: nil, hasHours: false) }
    } else if let unit = scale.unit {
      stretches = marks.compactMap { let datum = key($0); return datum.end.map { Stretch(start: datum.value, end: $0, hasHours: [.day, .hour, .minute, .second].contains(unit)) } }
    } else if case .continuous(let a, let b, let isDate) = scale.domain {
      let numbers = marks.compactMap { key($0).value.number }
      stretches = Self.stretches(numbers, min(a, b), max(a, b), isDate: isDate)
    }
    var seen = Set<_ChartValue>()
    stretches = stretches.filter { seen.insert($0.start).inserted }
    return stretches.enumerated().compactMap { index, stretch -> ChartSummary? in
      let members = marks.filter { placed in
        let value = key(placed).value
        guard let low = stretch.start.number, let high = stretch.end?.number, let n = value.number else { return value == stretch.start }
        return n >= low - 1e-9 && n < high - 1e-9
      }
      guard !members.isEmpty, let rect = place(stretch, members, model, scale, isLying, length, size) else { return nil }
      return ChartSummary(id: index, rect: rect, label: stretch.label, value: value(members, isLying))
    }
  }

  private struct Stretch {
    let start: _ChartValue, end: _ChartValue?, hasHours: Bool
    var label: Text {
      guard let end else { return AxisText.text(start, nil) }
      return Text(verbatim: "\(text(start)) to \(text(end))")
    }
    private func text(_ value: _ChartValue) -> String {
      switch value {
      case .date(let n):
        let day = Date.FormatStyle.dateTime.year().month(.abbreviated).day()
        return Date(timeIntervalSinceReferenceDate: n).formatted(hasHours ? day.hour() : day)
      case .number(let n): return ChartSummary.text(n)
      case .category(let name): return name
      }
    }
  }
  /// About ten round stretches for values without a unit.
  private static func stretches(_ numbers: [Double], _ low: Double, _ high: Double, isDate: Bool) -> [Stretch] {
    guard high > low else { return [] }
    if isDate {
      let (starts, _, hasHours) = Ticks.stretches(low, high, 10)
      return zip(starts, starts.dropFirst()).map { Stretch(start: .date($0), end: .date($1), hasHours: hasHours) }
    }
    let step = Ticks.step(high - low, 10), first = (low / step + 1e-9).rounded(.down), last = (high / step + 1e-9).rounded(.down)
    return stride(from: first, through: last, by: 1).map { Stretch(start: .number($0 * step + 0), end: .number(($0 + 1) * step + 0), hasHours: false) }
  }

  @MainActor private static func place(_ stretch: Stretch, _ members: [ChartModel.Placed], _ model: ChartModel, _ scale: Scale, _ isLying: Bool, _ length: CGFloat, _ size: CGSize) -> CGRect? {
    let boxes = members.compactMap { model.rect($0, in: size) }
    if members.allSatisfy({ $0.mark.kind == .rectangle }) { return boxes.dropFirst().reduce(boxes.first) { $0?.union($1) } }
    var span: (CGFloat, CGFloat)
    if scale.isNames {
      guard let middle = scale.position(stretch.start, in: length), let room = scale.band(in: length) else { return nil }
      span = (middle - room / 2, middle + room / 2)
    } else {
      guard let end = stretch.end, let a = scale.position(stretch.start, in: length), let b = scale.position(end, in: length) else { return nil }
      span = (min(a, b), max(a, b))
    }
    // Bars side by side take the room of their group.
    if let group = members.lazy.compactMap(\.mark.place).first {
      let room = span.1 - span.0, middle = (span.0 + span.1) / 2, all = group.span.size(in: room, automatic: room * 0.7)
      span = (middle - all / 2, middle + all / 2)
    }
    return isLying ? CGRect(x: 0, y: span.0, width: size.width, height: span.1 - span.0) : CGRect(x: span.0, y: 0, width: span.1 - span.0, height: size.height)
  }

  /// Whole numbers, and two digits of others.
  static func text(_ n: Double) -> String {
    abs(n) >= 10 || n == n.rounded() ? n.formatted(.number.precision(.fractionLength(0))) : n.formatted(.number.precision(.significantDigits(1...2)))
  }
  private static func value(_ members: [ChartModel.Placed], _ isLying: Bool) -> Text {
    let data = members.compactMap { placed -> _ChartValue? in
      let mark = placed.mark, own = isLying ? mark.xEnd ?? mark.x : mark.yEnd ?? mark.y  // of a range the far end
      // The color of a rectangle is its value.
      if mark.kind == .rectangle, let number = mark.styleBy?.value.number { return .number(number) }
      return own?.value
    }
    func text(_ value: _ChartValue) -> String {
      switch value {
      case .number(let n): return Self.text(n)
      case .category(let name): return name
      case .date(let n): return Date(timeIntervalSinceReferenceDate: n).formatted(.dateTime.year().month(.abbreviated).day())
      }
    }
    guard data.count > 1, let first = data.first, let last = data.last else { return Text(verbatim: data.first.map(text) ?? "") }
    let count = count(members, data.count, isLying), numbers = data.compactMap(\.number)
    guard data.count > 2, numbers.count == data.count, let low = numbers.min(), let high = numbers.max() else { return Text(verbatim: "\(text(first)) to \(text(last)), ") + count }
    // The two extremes come in the order they are met in.
    let isRising = numbers.firstIndex(of: low)! < numbers.firstIndex(of: high)!, ends = isRising ? (low, high) : (high, low)
    let range = "varies between \(Self.text(ends.0)) and \(Self.text(ends.1)), "
    let isLine = members.allSatisfy { $0.mark.kind == .line }
    return Text(verbatim: isLine ? "starts at \(text(first)), \(range)ends at \(text(last)), " : range) + count
  }
  /// "2 Cities" for the values of two series that have a name, and otherwise "3 values".
  private static func count(_ members: [ChartModel.Placed], _ all: Int, _ isLying: Bool) -> Text {
    if members.allSatisfy({ $0.mark.kind == .line }) {
      let names = Set(members.compactMap { ($0.mark.series ?? $0.mark.styleBy ?? $0.mark.symbolBy ?? $0.mark.strokeBy)?.value })
      if names.count > 1 { return Text(verbatim: "\(names.count) series") }
    }
    let keys: [(ChartModel.Placed) -> _ChartDatum?] = [{ $0.mark.styleBy }, { $0.mark.place?.by }, { $0.mark.kind == .rectangle ? (isLying ? $0.mark.x : $0.mark.y) : nil }]
    let parts = keys.compactMap { key -> Text? in
      let data = members.compactMap(key), names = Set(data.map(\.value))
      guard names.count > 1, !names.contains(where: { $0.number != nil }), let label = data.first?.label else { return nil }
      return Text("^[\(names.count) \(label)](inflect: true)")
    }
    return parts.first.map { parts.dropFirst().reduce($0) { $0 + Text(verbatim: ", ") + $1 } } ?? Text(verbatim: "\(all) values")
  }
}
