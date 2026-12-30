import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit
import CoreGraphics
import Foundation
import ImageIO

struct Entry: TimelineEntry { let date: Date, number: Int, big: Bool }
struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, number: 0, big: false) }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: .now, number: 1, big: false)) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: (0..<5).map { Entry(date: .now + Double($0) * 2, number: $0 + 1, big: context.family != .systemSmall) }, policy: .atEnd))
  }
}
struct CountView: View {
  @Environment(\.widgetFamily) var family
  let entry: Entry
  var body: some View {
    switch family {
    case .accessoryCircular: ZStack { AccessoryWidgetBackground(); Text("\(entry.number)").font(.title.bold()) }
    case .accessoryInline: Label("Count \(entry.number)", systemImage: "number")
    case .accessoryRectangular: VStack(alignment: .leading) { Text("Count").font(.headline); Text("now \(entry.number)") }.frame(maxWidth: .infinity, alignment: .leading)
    default:
      VStack(alignment: .leading) {
        Label("Count", systemImage: "number.circle.fill").font(.headline); Spacer()
        Text("\(entry.number)").font(.system(size: 54, weight: .bold, design: .rounded)).contentTransition(.numericText()); if entry.big { Text("A wider widget has room for more words").font(.caption) }
      }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).foregroundStyle(.white).widgetURL(URL(string: "demo://count"))
    }
  }
}
struct CountWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "count", provider: Provider()) { CountView(entry: $0).containerBackground(for: .widget) { LinearGradient(colors: [.orange, .pink], startPoint: .top, endPoint: .bottom) } }
      .configurationDisplayName("Count").description("Counts up every two seconds.").supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
  }
}
struct Config: WidgetConfigurationIntent { static let title: LocalizedStringResource = "Pick"; @Parameter(title: "Word", default: "Hello") var word: String }
struct WordEntry: TimelineEntry { let date: Date, word: String }
struct WordProvider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> WordEntry { WordEntry(date: .now, word: "…") }
  func snapshot(for configuration: Config, in context: Context) async -> WordEntry { WordEntry(date: .now, word: configuration.word) }
  func timeline(for configuration: Config, in context: Context) async -> Timeline<WordEntry> { Timeline(entries: [WordEntry(date: .now, word: configuration.word)], policy: .never) }
}
struct WordWidget: Widget {
  var body: some WidgetConfiguration { AppIntentConfiguration(kind: "word", intent: Config.self, provider: WordProvider()) { Text($0.word).font(.largeTitle).containerBackground(.mint, for: .widget) }.contentMarginsDisabled().supportedFamilies([.systemSmall]) }
}
struct Trip: ActivityAttributes { struct ContentState: Codable, Hashable { var left: Int }; var to: String }
struct TripWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: Trip.self) { context in
      HStack { VStack(alignment: .leading) { Text("To \(context.attributes.to)").font(.headline); Text("\(context.state.left) min left").font(.subheadline) }; Spacer(); Image(systemName: "car.fill").font(.title) }.padding().activityBackgroundTint(.indigo)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { Image(systemName: "car.fill").foregroundStyle(.yellow).font(.title2) }
        DynamicIslandExpandedRegion(.trailing) { Text("\(context.state.left) min").foregroundStyle(.white) }
        if context.state.left > 0 { DynamicIslandExpandedRegion(.bottom) { Text("On the way to \(context.attributes.to)").foregroundStyle(.white) } }
      } compactLeading: { Image(systemName: "car.fill").foregroundStyle(.yellow) } compactTrailing: { Text("\(context.state.left)m").foregroundStyle(.white) } minimal: { Text("\(context.state.left)").foregroundStyle(.white) }
    }
  }
}
struct Light: SetValueIntent { static let title: LocalizedStringResource = "Light"; @Parameter(title: "On") var value: Bool; func perform() async throws -> some IntentResult { UserDefaults.standard.set(value, forKey: "light"); return .result() } }
struct LightValue: ControlValueProvider { let previewValue = false; func currentValue() async throws -> Bool { UserDefaults.standard.bool(forKey: "light") } }
struct LightControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "light", provider: LightValue()) { on in ControlWidgetToggle("Kitchen", isOn: on, action: Light()) { Label($0 ? "On" : "Off", systemImage: "lightbulb.fill") } }.displayName("Light")
  }
}
struct Everything: WidgetBundle {
  init() { if Trip.running { do { _ = try Activity.request(attributes: Trip(to: "Oslo"), content: .init(state: .init(left: 12), staleDate: nil)) } catch {} } }
  var body: some Widget { CountWidget(); WordWidget(); TripWidget(); if #available(iOS 18, *) { LightControl() } }
}
extension Trip { static var running: Bool { Activity<Trip>.activities.isEmpty } }
#Preview(as: .systemSmall) { CountWidget() } timeline: { Entry(date: .now, number: 1, big: false); Entry(date: .now, number: 2, big: false) }

/// The program starts itself again as an extension that draws its widgets into files.
@main struct Main {
  @MainActor static func main() async throws {
    let settings = ProcessInfo.processInfo.environment
    if settings["SIM_WIDGETS_OUT"] != nil { Everything.main(); return }
    let folder = URL(fileURLWithPath: NSTemporaryDirectory() + UUID().uuidString)
    func draw(_ more: [String: String]) throws -> [String] {
      try? FileManager.default.removeItem(at: folder); let process = Process(); process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
      process.environment = settings.merging(["SIM_WIDGETS_OUT": folder.path]) { $1 }.merging(more) { $1 }; try process.run(); process.waitUntilExit(); same(process.terminationStatus, 0, "ends by itself")
      return ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).map { $0.replacingOccurrences(of: ".png", with: "") }.sorted()
    }
    func picture(_ name: String) -> CGImage? { CGImageSourceCreateWithURL(folder.appendingPathComponent(name + ".png") as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) } }
    func color(_ image: CGImage?, _ x: Double, _ y: Double) -> [Int] {
      guard let image, let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
      context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height)); let at = Int(y * Double(image.height)) * context.bytesPerRow + Int(x * Double(image.width)) * 4
      return (0..<4).map { Int(context.data!.load(fromByteOffset: at + $0, as: UInt8.self)) }
    }
    same(try draw([:]), ["Trip-1", "Trip-1-compact", "Trip-1-expanded", "Trip-1-minimal", "count-accessoryCircular", "count-accessoryInline", "count-accessoryRectangular", "count-systemMedium", "count-systemSmall", "light", "word-systemSmall"], "all of them")
    let small = picture("count-systemSmall"); same([small?.width, small?.height], [474, 474], "158 points"); same(color(small, 0, 0)[3], 0, "round corners")
    let top = color(small, 0.5, 0.01), bottom = color(small, 0.5, 0.99); check(top[1] > bottom[1] + 60 && top[3] == 255, "its background reaches the edges: \(top) \(bottom)")
    same(picture("count-systemMedium")?.width, 1014, "338 points"); same(picture("count-accessoryRectangular")?.width, 480, "160 points")
    let banner = color(picture("Trip-1"), 0.5, 0.1); check(banner[2] > banner[1] + 80, "the activity's tint: \(banner)"); same(color(picture("Trip-1-expanded"), 0.5, 0.05), [0, 0, 0, 255], "the island is black")
    same(try draw(["SIM_WIDGET": "count", "SIM_WIDGET_FAMILY": "systemSmall"]), ["count-systemSmall"], "one of them")

    let activity = Activity<Trip>.activities.first; same(activity?.attributes.to, "Oslo", "the app finds the activity that ran before"); same(activity?.content.state.left, 12, "with its state")
    await activity?.end(nil, dismissalPolicy: .immediate); same(Activity<Trip>.activities.count, 0, "ended"); same(try draw(["SIM_WIDGET": "word"]), ["word-systemSmall"], "without it")
    let context = TimelineProviderContext(_simulator: .systemSmall, isPreview: false, displaySize: CGSize(width: 1, height: 1)); same(context.environmentVariants.displayScale ?? [], [3], "variants"); same(context.environmentVariants.colorScheme?.count, 2, "both looks")
    finish("Widgets")
  }
}
