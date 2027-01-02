import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct Entry: TimelineEntry { let date: Date; let n: Int }
struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, n: 0) }
  func getSnapshot(in context: Context, completion: @escaping (Entry) -> ()) { completion(Entry(date: .now, n: 1)) }
  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) { completion(Timeline(entries: [Entry(date: .now, n: 1)], policy: .atEnd)) }
}
struct Choice: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "Choose"
  @Parameter(title: "Name") var name: String?
}
/// Shows a view in the end, and can return early without one.
struct Shows: AppIntent {
  static let title: LocalizedStringResource = "Shows"
  @Parameter(title: "Early") var early: Bool
  func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
    if early { return .result(dialog: "Nothing to show") }
    return .result(dialog: "Here", view: Text("Picture"))
  }
}
struct IntentProvider: AppIntentTimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: .now, n: 0) }
  func snapshot(for configuration: Choice, in context: Context) async -> Entry { Entry(date: .now, n: 0) }
  func timeline(for configuration: Choice, in context: Context) async -> Timeline<Entry> { Timeline(entries: [], policy: .never) }
}
struct EntryView: View {
  @Environment(\.widgetFamily) var family
  var entry: Provider.Entry
  var body: some View {
    switch family {
    case .systemSmall: Text("\(entry.n)").widgetAccentable()
    default: Text(entry.date, style: .time).containerBackground(.fill.tertiary, for: .widget)
    }
  }
}
struct Small: Widget {
  let kind = "Small"
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: Provider()) { entry in
      if #available(iOS 17.0, *) { EntryView(entry: entry) } else { EntryView(entry: entry).padding() }
    }
    .configurationDisplayName("My Widget").description("An example").supportedFamilies([.systemSmall, .accessoryCircular]).contentMarginsDisabled()
  }
}
struct Chosen: Widget {
  var body: some WidgetConfiguration { AppIntentConfiguration(kind: "c", intent: Choice.self, provider: IntentProvider()) { EntryView(entry: $0) } }
}
struct Attr: ActivityAttributes { struct ContentState: Codable, Hashable { var emoji: String }; var name: String }
struct Live: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: Attr.self) { context in
      VStack { Text("Hello \(context.state.emoji)") }.activityBackgroundTint(Color.cyan).activitySystemActionForegroundColor(.black)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { Text("L") }
        DynamicIslandExpandedRegion(.trailing) { Text("T") }
        DynamicIslandExpandedRegion(.bottom, priority: 1) { Text("B \(context.state.emoji)") }
      } compactLeading: { Text("L") } compactTrailing: { Text("T") } minimal: { Text(context.state.emoji) }
      .widgetURL(URL(string: "http://example.com")).keylineTint(.red)
    }
  }
}
struct StartTimer: SetValueIntent {
  static var title: LocalizedStringResource = "Start"
  @Parameter(title: "On") var value: Bool
  func perform() async throws -> some IntentResult { .result() }
}
struct Control: ControlWidget {
  struct Provider: ControlValueProvider { var previewValue: Bool { false }; func currentValue() async throws -> Bool { true } }
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "x", provider: Provider()) { value in
      ControlWidgetToggle("Start Timer", isOn: value, action: StartTimer()) { on in Label(on ? "On" : "Off", systemImage: "timer") }
    }.displayName("Timer").description("A timer.")
  }
}
struct Bundle1: WidgetBundle {
  var body: some Widget {
    Small()
    Chosen()
    if #available(iOS 18.0, *) { Control() }
    Live()
  }
}
@main struct Main {
  @MainActor static func main() async {
    // Views from a widget draw in the app's own screens too, and its values have defaults there.
    same(EnvironmentValues().widgetFamily, .systemMedium, "family"); check(EnvironmentValues().showsWidgetContainerBackground, "background")
    _ = Bundle1().body; _ = Small().body; _ = Live().body; _ = Control().body; _ = Chosen().body
    finish("WidgetsTests")
  }
}
