@_spi(Tests) import Charts
import Foundation
@_spi(Host) import SwiftUI

struct Item: Identifiable { let name: String, count: Int, kind: String; var id: String { name + kind } }
@MainActor final class Found { var proxy: ChartProxy? }

final class Window: ObservableObject { @Published var start = 0 }
private struct Sliding: View {
  @ObservedObject var window: Window
  var body: some View {
    Chart(window.start..<(window.start + 150), id: \.self) { PointMark(x: .value("x", $0), y: .value("y", $0 % 7)) }
      .chartXScale(domain: window.start...(window.start + 150)).chartYScale(domain: 0...10).chartXAxis(.hidden).chartYAxis(.hidden)
  }
}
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
    let ends = draw(Chart { RuleMark(x: .value("x", 5)).offset(x: 0, yStart: -5).foregroundStyle(.red) }.chartXScale(domain: 0...10).chartXAxis(.hidden).chartYAxis(.hidden)).nodes
    same(ends.contains { $0.frame.minY == -5 && $0.frame.height == 205 }, true, "the start of a rule can be moved")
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

    // Charts in space. Seen from the front they are flat, from above the height is gone.
    func names(_ chart: some View) -> [String] {
      var found: [String] = []
      func collect(_ element: AccessibilityElement) { if let label = element.label { found.append(label) }; element.children.forEach(collect) }
      let host = ViewHost(size: CGSize(width: 300, height: 300), rootView: chart)
      _ = host.render(); collect(host.accessibilityTree())
      return found
    }
    let space = Chart3D(0..<5, id: \.self) { PointMark(x: .value("Wide", $0), y: .value("High", $0 * 10), z: .value("Deep", $0 * 100)) }
    func has(_ pose: Chart3DPose) -> [Bool] { let text = names(space.chart3DPose(pose)).joined(separator: " "); return ["X", "Y", "Z"].map(text.contains) }
    same(has(.default), [true, true, true], "three axes"); same(has(.front), [true, true, false], "no depth from the front"); same(has(.top), [true, false, true], "no height from above")
    same(names(space.chartXAxisLabel("Wide").chart3DPose(.front)).joined(separator: " ").contains("Wide"), true, "a name of one's own")
    same([Chart3DPose.default, .left, .top].map { [$0.azimuth.degrees.rounded(), $0.inclination.degrees.rounded()] }, [[-30, 15], [90, 0], [0, 90]], "the angles of iOS 27.2")

    func pixel(_ image: CGImage?, _ x: Int, _ y: Int) -> [UInt8] { let data = image!.dataProvider!.data! as Data; return Array(data[(y * 8 + x) * 4..<(y * 8 + x) * 4 + 4]) }
    func triangle(_ depth: Float, _ color: SIMD4<Float>) -> [Raster3D.Vertex] { [(0, 0), (32, 0), (0, 32)].map { .init(x: $0.0, y: $0.1, depth: depth, color: color) } }
    let red = triangle(1, .init(1, 0, 0, 1)), blue = triangle(0, .init(0, 0, 1, 1)), glass = triangle(2, .init(0, 0.5, 0, 0.5))
    same(pixel(Raster3D.draw(red + blue, width: 8, height: 8), 1, 1), [255, 0, 0, 255], "the nearer one is seen")
    same(pixel(Raster3D.draw(glass + blue, width: 8, height: 8), 1, 1), [0, 128, 128, 255], "what is behind shows through")
    same(pixel(Raster3D.draw(Array(red.map { var v = $0; v.x /= 4; return v }), width: 8, height: 8), 6, 6), [0, 0, 0, 0], "nothing is clear")

    func isRound(_ node: RenderNode) -> Bool {
      var isRound = false
      if case .shape(let path, _, _) = node.content { path.forEach { if case .curve = $0 { isRound = true } } }
      return isRound
    }
    // Many plain dots are one drawing, unless something needs them to be apart.
    func pieces(_ count: Int, _ change: @escaping (PointMark) -> some ChartContent) -> Int {
      draw(Chart(0..<count, id: \.self) { change(PointMark(x: .value("x", $0), y: .value("y", $0 * 2))) }.chartXAxis(.hidden).chartYAxis(.hidden)).nodes.count { isRound($0) }
    }
    same(pieces(200) { $0 }, 1, "200 dots"); same(pieces(20) { $0 }, 20, "20 dots")
    same(pieces(200) { $0.opacity(0.5) }, 200, "see-through dots"); same(pieces(200) { $0.foregroundStyle(.red.opacity(0.5)) }, 200, "see-through color")

    // So are bars and dots of several colors, and rectangles colored by a number, and they cover what they would cover apart.
    func cover(_ chart: some View) -> (together: Bool, places: [CGRect]) {
      var together = false, places: [CGRect] = []
      func collect(_ node: RenderNode, _ x: Double, _ y: Double) {
        let x = x + node.frame.minX, y = y + node.frame.minY
        if node.frame.minX < 0, node.frame.width > 300, node.children.count >= 150 { together = true }
        if case .shape(let path, _, _) = node.content, !path.isEmpty {
          let box = path.boundingRect
          places.append(CGRect(x: (x + box.minX).rounded(), y: (y + box.minY).rounded(), width: box.width.rounded(), height: box.height.rounded()))
        }
        for child in node.children { collect(child, x, y) }
      }
      let host = ViewHost(size: CGSize(width: 300, height: 200), rootView: chart.chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden))
      collect(host.render(), 0, 0)
      return (together, places)
    }
    let kinds = ["A", "B", "C"]
    func compare(_ name: String, _ mark: @escaping (Int) -> some ChartContent) {
      let one = cover(Chart(0..<150, id: \.self) { mark($0) }), apart = cover(Chart(0..<150, id: \.self) { mark($0).accessibilityLabel("a") })
      same(one.together, true, "\(name) are one drawing"); same(apart.together, false, "\(name) with own names are not")
      same(apart.places.count >= 150 && apart.places.allSatisfy(one.places.contains), true, "\(name) are where they would be apart")
    }
    compare("bars") { BarMark(x: .value("x", $0), y: .value("y", 1), width: 1).cornerRadius(0).foregroundStyle(by: .value("k", kinds[$0 % 3])) }
    compare("dots of three colors") { PointMark(x: .value("x", $0), y: .value("y", $0 % 7)).foregroundStyle(by: .value("k", kinds[$0 % 3])) }
    compare("rectangles") { RectangleMark(x: .value("x", $0), y: .value("y", $0 % 7)).foregroundStyle(by: .value("v", $0)) }

    // A dot that goes away doesn't send the others to their neighbors' places, and new ones are there at once.
    let window = Window(), host = ViewHost(size: CGSize(width: 300, height: 200), rootView: Sliding(window: window))
    host.playsAnimatedValues = true
    func middles(at time: Double) -> [CGFloat] {
      host.advance(to: time)
      var found: [CGFloat] = []
      func collect(_ node: RenderNode) {
        if isRound(node), case .shape(let path, _, _) = node.content { path.forEach { if case .move(let to) = $0 { found.append(to.x.rounded()) } } }
        node.children.forEach(collect)
      }
      collect(host.render(at: time)); return found
    }
    let before = middles(at: 0)
    withAnimation(.linear(duration: 1)) { window.start = 30 }
    _ = middles(at: 1); let between = middles(at: 1.5), after = middles(at: 3)
    same(before.count, 150, "dots before"); same(after.count, 150, "dots after")
    // Each step is two points: 30 steps to the left.
    same(before[30] - after[0], 60, "the first dot that stays"); same(before[30] - between[0], 30, "halfway")
    same(between[149], after[149], "a new dot")

    let texts = draw(Chart(items) { LineMark(x: .value("Name", $0.name), y: .value("Count", $0.count)) }).nodes.compactMap { node -> String? in if case .text(let text) = node.content { text.runs.map(\.string).joined() } else { nil } }
    same(Set(["a", "b", "0", "10", "20", "30"]).isSubset(of: Set(texts)), true, "labels: \(texts)")

    func words(_ chart: some View) -> Set<String> { Set(draw(chart).nodes.compactMap { node in if case .text(let text) = node.content { text.runs.map(\.string).joined() } else { nil } }) }
    func dots(_ top: Double) -> some View { Chart { PointMark(x: .value("x", 1), y: .value("y", top)) } }
    // Axes
    same(words(dots(4).chartXAxis { AxisMarks { AxisValueLabel("own") } }.chartXAxis(.hidden).chartYAxis(.hidden)), [], "an axis with own marks can be hidden outside")
    same(words(dots(4).chartXAxis { AxisMarks { AxisValueLabel("own") } }.chartXAxis(.visible).chartYAxis(.hidden)), ["own"], "and keeps its marks when shown")
    func top(_ chart: some View) -> Double? { let proxy = draw(chart).proxy!; return proxy.value(atY: 0, as: Double.self).map { ($0 * 1000).rounded() / 1000 } }
    same(top(dots(7.3).chartYAxis(.hidden)), 7.3, "without an axis the scale ends at the data")
    same(top(dots(7.3)), 8, "with one it ends at a round value")
    same(top(dots(7.3).chartYAxis { AxisMarks(values: .automatic(desiredCount: 4, roundUpperBound: false)) }), 7.3, "unless the app says no")
    same(top(dots(7.3).chartYAxis { AxisMarks(values: [0, 9]) }), 9, "or gives the values")
    same(top(dots(2.5).chartYAxis { AxisMarks(values: .automatic(desiredCount: 12)) }), 2.6, "the scale has the steps of its axis")
    same(words(dots(4).chartYScale(domain: 0...30).chartXAxis(.hidden)), ["0", "10", "20", "30"], "of two steps that fit equally well, the wider one")
    // Bars between two values have the height of a bar, also when marks for the hidden axis are given.
    let pyramid = draw(Chart(items) { BarMark(xStart: .value("a", 0), xEnd: .value("b", -$0.count), y: .value("Name", $0.name)) }.chartYAxis { AxisMarks { AxisValueLabel() } }.chartYAxis(.hidden).chartXAxis(.hidden))
    same(pyramid.nodes.contains { abs($0.frame.height - 70) < 0.01 }, true, "height of a lying bar")
    // A rectangle over the whole plot cuts off what reaches over its edges, and shows the rest.
    let cut = draw(Chart { PointMark(x: .value("x", 5), y: .value("y", 12)).mask { RectangleMark() } }.chartXAxis(.hidden).chartYAxis(.hidden)).nodes.flatMap { $0.mask ?? [] }
    same(cut.contains { $0.frame.width > 100 && $0.frame.height > 50 }, true, "a mask over the whole plot")
    // Marks that show through a mask
    let masked = Chart { RectangleMark(xStart: .value("x", 0), xEnd: .value("x", 10)).mask { PointMark(x: .value("x", 5), y: .value("y", 12)).annotation { Text(verbatim: "note") } } }
    same(words(masked.chartYScale(domain: 0...20).chartXAxis(.hidden)), Set(stride(from: 0, through: 20, by: 5).map { "\($0)" }), "values in a mask have an axis")
    let hidden = draw(masked.chartYScale(domain: 0...14)).nodes.flatMap { $0.mask ?? [] }
    func strings(_ nodes: [RenderNode]) -> [String] {
      nodes.flatMap { node -> [String] in
        if case .text(let text) = node.content { return [text.runs.map(\.string).joined()] }
        return strings(node.children)
      }
    }
    same(strings(hidden), ["note"], "and their notes show through")
    // Names in the colors of a gradient
    let colors = draw(Chart(items) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.count)).foregroundStyle(by: .value("Kind", $0.kind)) }.chartForegroundStyleScale(range: Gradient(colors: [.yellow, .red]))).proxy!
    same([colors.foregroundStyle(for: "x"), colors.foregroundStyle(for: "y")].map { String(describing: $0!) } , [0.0, 1].map { String(describing: AnyShapeStyle(Color.yellow.mix(with: .red, by: $0))) }, "names in a gradient")

    // Scales with their own domain and type
    func resolved(_ proxy: ChartProxy, _ value: Double) -> String { String(describing: proxy.foregroundStyle(for: value)!) }
    func mix(_ part: Double) -> String { String(describing: AnyShapeStyle(Color.yellow.mix(with: .red, by: part))) }
    let heat = Chart(1..<11, id: \.self) { PointMark(x: .value("x", $0), y: .value("y", $0)).foregroundStyle(by: .value("Heat", Double($0))) }
    same(resolved(draw(heat.chartForegroundStyleScale(domain: 0...20, range: Gradient(colors: [.yellow, .red]))).proxy!, 5), mix(0.25), "a color scale with its own domain")
    same(resolved(draw(heat.chartForegroundStyleScale(domain: 1...100, range: [Color.yellow, .red], type: .log)).proxy!, 10), mix(0.5), "and its own type")
    let sized = Chart([0.0, 5, 10], id: \.self) { PointMark(x: .value("x", $0), y: .value("y", $0)).symbolSize(by: .value("Size", $0)) }.chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden)
    func widths(_ chart: some View) -> [Int] { draw(chart).nodes.filter(isRound).map { Int($0.frame.width.rounded()) }.sorted() }
    same(widths(sized.chartSymbolSizeScale(domain: 0...10, range: [0, .pi * 400])), [0, 28, 40], "sizes in a range")
    same(widths(sized.chartSymbolSizeScale(mapping: { (value: Double) in value > 4 ? .pi * 100 : .pi * 25 })), [10, 20, 20], "sizes from a closure")
    let shapes = draw(Chart(items) { PointMark(x: .value("Name", $0.name), y: .value("Count", $0.count)).symbol(by: .value("Kind", $0.kind)) }.chartSymbolScale(domain: ["y", "x"], range: [BasicChartSymbolShape.square, .circle])).proxy!
    same(shapes.symbol(for: "x").map { $0.path(in: CGRect(x: 0, y: 0, width: 1, height: 1)) == BasicChartSymbolShape.circle.path(in: CGRect(x: 0, y: 0, width: 1, height: 1)) }, true, "symbols in the order of the domain")

    // An axis changed as a whole keeps the plot's size.
    let plain = draw(Chart(items) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.count)) }).proxy!.plotSize
    let styled = draw(Chart(items) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.count)) }.chartXAxisStyle { $0.opacity(0.5) }.chartYAxisStyle { $0.background(.yellow) })
    same(styled.proxy!.plotSize, plain, "styled axes take the same room")
    same(styled.nodes.contains { $0.opacity == 0.5 }, true, "and the style reaches them")

    // Up and down
    final class Place { var y = 0.0, x = 0.0 }
    let place = Place()
    func rows(_ behavior: ValueAlignedChartScrollTargetBehavior) -> ViewHost {
      ViewHost(size: CGSize(width: 300, height: 200), rootView: Chart(0..<100, id: \.self) { PointMark(x: .value("x", $0 % 10), y: .value("y", $0)) }
        .chartYScale(domain: 0...100).chartXAxis(.hidden).chartYAxis(.hidden).chartScrollableAxes(.vertical).chartYVisibleDomain(length: 20)
        .chartScrollPosition(y: Binding(get: { place.y }, set: { place.y = $0 })).chartScrollTargetBehavior(behavior))
    }
    place.y = 40
    let scrolled = rows(.valueAligned(unit: 5))
    _ = scrolled.render(); scrolled.advance(to: 1); _ = scrolled.render()
    same(place.y.rounded(), 40, "starts with the value at the lower edge")
    // 1000 points for 100: a drag of 33 points down shows higher values, and ends at a multiple of five.
    scrolled.touchBegan(at: CGPoint(x: 150, y: 80), time: 2)
    for step in 1...10 { scrolled.touchMoved(at: CGPoint(x: 150, y: 80 + Double(step) * 4.3), time: 2 + Double(step) / 10) }
    scrolled.touchMoved(at: CGPoint(x: 150, y: 123), time: 3.4)
    scrolled.touchEnded(at: CGPoint(x: 150, y: 123), time: 3.5)
    for step in 1...60 { scrolled.advance(to: 3.5 + Double(step) / 20); _ = scrolled.render() }
    same((place.y * 100).rounded() / 100, 45, "and stops at a multiple of the unit")

    // Ranges, through the proxy as an app's own gesture does it
    final class Chosen { var range: ClosedRange<Int>?, value: Int? }
    let chosen = Chosen()
    let choice = draw(Chart(0..<11, id: \.self) { PointMark(x: .value("x", $0), y: .value("y", $0)) }.chartXAxis(.hidden).chartYAxis(.hidden)
      .chartXSelection(range: Binding(get: { chosen.range }, set: { chosen.range = $0 })).chartXSelection(value: Binding(get: { chosen.value }, set: { chosen.value = $0 }))).proxy!
    choice.selectXRange(from: 240, to: 60); choice.selectXValue(at: 150)
    same(chosen.range, 2...8, "a range of values"); same(chosen.value, 5, "and a single one")
    finish("Charts")
  }
}
