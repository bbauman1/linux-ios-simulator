import Charts
import Foundation
@_spi(Host) import SwiftUI

struct Item: Identifiable { let name: String, count: Int, kind: String; var id: String { name + kind } }
@MainActor final class Found { var proxy: ChartProxy? }

@main @MainActor struct ChartsTests {
  /// The rectangles that the marks named `mark` cover, and the chart's proxy.
  static func draw(_ chart: some View) -> (nodes: [RenderNode], proxy: ChartProxy?) {
    let found = Found()
    let host = ViewHost(size: CGSize(width: 300, height: 200), rootView: chart.chartOverlay { proxy in let _ = found.proxy = proxy; Color.clear })
    var nodes: [RenderNode] = []
    func collect(_ node: RenderNode) { nodes.append(node); node.children.forEach(collect) }
    collect(host.render())
    nodes = []; collect(host.render())
    return (nodes, found.proxy)
  }
  static func main() {
    let items = [Item(name: "a", count: 10, kind: "x"), Item(name: "b", count: 30, kind: "x"), Item(name: "a", count: 20, kind: "y")]

    let bars = draw(Chart(items) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.count)).foregroundStyle(by: .value("Kind", $0.kind)) }.chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden))
    let proxy = bars.proxy!
    same(proxy.plotSize, CGSize(width: 300, height: 200), "a chart without axes is all plot")
    same(proxy.position(forX: "a"), 75, "first name"); same(proxy.position(forX: "b"), 225, "second name"); same(proxy.position(forX: "c") == nil, true, "unknown name")
    same(proxy.position(forY: 0), 200, "zero is at the bottom"); same(proxy.position(forY: 30), 0, "stacked bars set the top")
    same(proxy.value(atX: 200, as: String.self), "b", "name at a place"); same(proxy.value(atY: 100, as: Int.self), 15, "number at a place")
    same(proxy.positionRange(forX: "a").map { [$0.lowerBound, $0.upperBound] }, [0, 150], "room of a name")

    let start = Calendar.autoupdatingCurrent.date(from: DateComponents(year: 2024, month: 3, day: 4))!, days = (0..<4).map { start.addingTimeInterval(Double($0) * 86400) }
    let dated = draw(Chart(days, id: \.self) { BarMark(x: .value("Day", $0, unit: .day), y: .value("n", 1)) }.chartXAxis(.hidden).chartYAxis(.hidden)).proxy!
    same(dated.position(forX: start), 0, "days start at the edge"); same(dated.positionRange(forX: days[1]).map { [$0.lowerBound, $0.upperBound] }, [75, 150], "room of a day")

    let fixed = draw(Chart { RuleMark(y: .value("Goal", 5)); PointMark(x: .value("x", 1), y: .value("y", 2)) }.chartXScale(domain: 0...10).chartYScale(domain: [0, 10]).chartXAxis(.hidden).chartYAxis(.hidden)).proxy!
    same(fixed.position(forX: 5), 150, "own domain"); same(fixed.position(forY: 2.5), 150, "own domain, upright")
    let logs = draw(Chart { PointMark(x: .value("x", 10), y: .value("y", 2)) }.chartXScale(domain: 1...100, type: .log).chartXAxis(.hidden).chartYAxis(.hidden)).proxy!
    same(logs.position(forX: 10).map { ($0 * 100).rounded() / 100 }, 150, "logarithms")

    // What VoiceOver reads: one element for each name, or for each day.
    func read(_ chart: some View) -> [String] {
      var found: [String] = []
      func collect(_ element: AccessibilityElement) { if let value = element.value { found.append("\(element.label ?? ""): \(value)") }; element.children.forEach(collect) }
      let host = ViewHost(size: CGSize(width: 300, height: 200), rootView: chart)
      _ = host.render(); collect(host.accessibilityTree())
      return found
    }
    same(read(Chart(items) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.count)).foregroundStyle(by: .value("City", $0.kind)) }), ["a: 10 to 20, 2 Cities", "b: 30"], "names are read")
    same(read(Chart(0..<20, id: \.self) { PointMark(x: .value("x", $0), y: .value("y", $0 * 2)) }).first, "0 to 2: 0 to 2, 2 values", "numbers are read in stretches")

    let texts = draw(Chart(items) { LineMark(x: .value("Name", $0.name), y: .value("Count", $0.count)) }).nodes.compactMap { node -> String? in if case .text(let text) = node.content { text.runs.map(\.string).joined() } else { nil } }
    same(Set(["a", "b", "0", "10", "20", "30"]).isSubset(of: Set(texts)), true, "labels: \(texts)")
    finish("Charts")
  }
}
