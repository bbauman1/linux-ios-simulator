import Charts
import SwiftUI
struct Sale: Identifiable { let id = UUID(); let day: Date, count: Int, city: String }
let start = Calendar.current.date(from: DateComponents(year: 2024, month: 3, day: 4))!
let sales: [Sale] = ["Rome", "Oslo"].flatMap { city in (0..<7).map { i in Sale(day: Calendar.current.date(byAdding: .day, value: i, to: start)!, count: [40, 62, 55, 80, 71, 95, 60][(i + (city == "Oslo" ? 3 : 0)) % 7], city: city) } }
struct Fruit: Identifiable { let name: String, n: Double; var id: String { name } }
let fruits = [Fruit(name: "Apple", n: 12), Fruit(name: "Pear", n: 7), Fruit(name: "Plum", n: 17), Fruit(name: "Cherry", n: 4)]
@main struct ChartsDemo: App { var body: some Scene { WindowGroup { Pages() } } }
struct Pages: View {
  let page = UserDefaults.standard.integer(forKey: "page")
  @State private var picked: String?
  var body: some View {
    VStack(spacing: 16) {
      switch page {
      case 0:
        Chart(fruits) { BarMark(x: .value("Fruit", $0.name), y: .value("Count", $0.n)) }.frame(height: 170)
        Chart(sales) { LineMark(x: .value("Day", $0.day), y: .value("Sales", $0.count)).foregroundStyle(by: .value("City", $0.city)).symbol(by: .value("City", $0.city)) }.frame(height: 190)
        Chart(sales) { BarMark(x: .value("Day", $0.day, unit: .day), y: .value("Sales", $0.count)).foregroundStyle(by: .value("City", $0.city)) }.frame(height: 190)
      case 1:
        Chart(fruits) { f in BarMark(x: .value("Count", f.n), y: .value("Fruit", f.name)).cornerRadius(6).annotation(position: .trailing) { Text("\(Int(f.n))") } }.frame(height: 150)
        Chart(fruits) { SectorMark(angle: .value("Count", $0.n), innerRadius: .ratio(0.6), angularInset: 1.5).cornerRadius(4).foregroundStyle(by: .value("Name", $0.name)) }.frame(height: 200)
        Chart {
          ForEach(sales.filter { $0.city == "Rome" }) { s in
            AreaMark(x: .value("Day", s.day), y: .value("Sales", s.count)).interpolationMethod(.catmullRom).foregroundStyle(LinearGradient(colors: [.blue.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Day", s.day), y: .value("Sales", s.count)).interpolationMethod(.catmullRom)
          }
          RuleMark(y: .value("Goal", 75)).foregroundStyle(.red).lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4])).annotation(position: .top, alignment: .leading) { Text("Goal").foregroundStyle(.red) }
        }
        .chartYScale(domain: 0...120).chartXAxis { AxisMarks(values: .stride(by: .day)) { _ in AxisGridLine(); AxisTick(); AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true) } }
        .chartYAxis { AxisMarks(position: .leading) }.chartXAxisLabel("Weekday").chartYAxisLabel("Sales").frame(height: 220)
      case 2:
        Chart(0..<40, id: \.self) { i in PointMark(x: .value("X", Double(i)), y: .value("Y", sin(Double(i) / 5) * 10)).foregroundStyle(.green).symbolSize(60) }.frame(height: 200)
        Chart(sales) { BarMark(x: .value("Day", $0.day, unit: .day), y: .value("Sales", $0.count)).foregroundStyle(by: .value("City", $0.city)).position(by: .value("City", $0.city)) }.chartForegroundStyleScale(["Rome": Color.orange, "Oslo": .purple]).chartLegend(position: .top).frame(height: 200)
        Chart(0..<30, id: \.self) { i in BarMark(x: .value("X", "n\(i)"), y: .value("Y", i % 7 + 1)) }.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 8).frame(height: 180)
      case 3:
        Chart(fruits) { f in BarMark(x: .value("Fruit", f.name), y: .value("Count", f.n)).opacity(picked == nil || picked == f.name ? 1 : 0.3) }.chartXSelection(value: $picked).frame(height: 200)
        Chart(sales) { AreaMark(x: .value("Day", $0.day), y: .value("Sales", $0.count)).foregroundStyle(by: .value("City", $0.city)) }.frame(height: 200)
        Chart(sales) { RectangleMark(x: .value("Day", $0.day, unit: .day), y: .value("City", $0.city)).foregroundStyle(by: .value("Sales", $0.count)) }.frame(height: 200)
      case 5:
        let names = ["Black Raspberry", "Custard", "Picnic Basket", "Rainbow", "Daytime"]
        let bars = names.enumerated().map { Fruit(name: $1, n: Double(265 + $0 * 90)) }
        // The labels wrap at their ideal width, which is wider than a bar's slot.
        Chart(bars) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.n)) }
          .chartXAxis { AxisMarks { value in AxisValueLabel { VStack { Circle().fill(.orange).frame(height: 24); Text(value.as(String.self) ?? "").lineLimit(2, reservesSpace: true).multilineTextAlignment(.center) }.frame(idealWidth: 80).padding(.horizontal, 4) } } }
          .frame(height: 200)
        Chart(bars) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.n)) }.frame(height: 130)
        Chart(bars) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.n)) }
          .chartXAxis { AxisMarks { AxisValueLabel(collisionResolution: .disabled) } }.frame(height: 130)
        Chart(bars) { BarMark(x: .value("Name", $0.name), y: .value("Count", $0.n)) }
          .chartXAxis { AxisMarks { AxisValueLabel(collisionResolution: .truncate) } }.frame(height: 130)
      case 6:
        // Does the choice of dates follow the visible part or all the days?
        let days = (0..<38).map { i in Sale(day: Calendar.current.date(byAdding: .day, value: i, to: start)!, count: 20 + (i * 37) % 60, city: "Rome") }
        let year = (0..<365).map { i in Sale(day: Calendar.current.date(byAdding: .day, value: i, to: start)!, count: 20 + (i * 37) % 60, city: "Rome") }
        Chart(days) { BarMark(x: .value("Day", $0.day, unit: .day), y: .value("Sales", $0.count)) }.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 21 * 86400).frame(height: 150)
        Chart(days) { BarMark(x: .value("Day", $0.day, unit: .day), y: .value("Sales", $0.count)) }.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 7 * 86400).frame(height: 150)
        Chart(year) { LineMark(x: .value("Day", $0.day), y: .value("Sales", $0.count)) }.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 90 * 86400).frame(height: 150)
        Chart(0..<200, id: \.self) { i in LineMark(x: .value("X", Double(i)), y: .value("Y", sin(Double(i) / 5) * 10)) }.chartScrollableAxes(.horizontal).chartXVisibleDomain(length: 30).frame(height: 150)
      default:
        Chart(fruits) { BarMark(x: .value("Count", $0.n)).foregroundStyle(by: .value("Name", $0.name)) }.frame(height: 110)
        Chart(0..<24, id: \.self) { m in LineMark(x: .value("Month", Calendar.current.date(byAdding: .month, value: m, to: start)!), y: .value("Money", 1200 + (m * 733) % 2100)) }.frame(height: 190)
        Chart(sales.filter { $0.city == "Rome" }) { LineMark(x: .value("Day", $0.day), y: .value("Sales", Double($0.count) / 100)).interpolationMethod(.monotone); PointMark(x: .value("Day", $0.day), y: .value("Sales", Double($0.count) / 100)) }.chartYAxis { AxisMarks(format: FloatingPointFormatStyle<Double>.Percent()) }.frame(height: 190)
      }
      Spacer()
    }.padding()
  }
}
