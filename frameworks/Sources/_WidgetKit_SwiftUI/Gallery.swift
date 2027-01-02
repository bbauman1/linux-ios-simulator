@_spi(Host) import SwiftUI
import WidgetKit
import CoreGraphics
import Foundation
import ImageIO
import notify

/// iOS starts a program with widgets in the background and asks it for one widget at a time. Here it opens a page with all its widgets, controls and Live Activities.
///   SIM_WIDGET=kind            only this widget
///   SIM_WIDGET_FAMILY=systemSmall,systemLarge   only these sizes
///   SIM_WIDGETS_OUT=folder     writes each one as a picture and ends
@MainActor enum WidgetGallery {
  static var items: [_WidgetList.Item] = []
  static let settings = ProcessInfo.processInfo.environment
  static func start(_ make: () -> _WidgetList) {
    items = make().items.filter { settings["SIM_WIDGET"].map([$0.id].contains) ?? true }
    if let names = settings["SIM_WIDGET_FAMILY"]?.split(separator: ",").map(String.init) {
      for i in items.indices where items[i].kind == .widget { items[i].families.removeAll { !names.contains($0.description) } }
      items.removeAll { $0.families.isEmpty }
    }
    GalleryApp.main()
  }
  /// Sizes from Apple's guidelines, by the width of the screen.
  static func size(_ family: WidgetFamily, _ width: CGFloat) -> CGSize {
    let (small, wide, high): (CGFloat, CGFloat, CGFloat) = switch width { case 430...: (170, 364, 382); case 414...: (169, 360, 379); case 390...: (158, 338, 354); case 375...: (155, 329, 345); default: (141, 292, 311) }
    return switch family {
    case .systemSmall: CGSize(width: small, height: small); case .systemMedium: CGSize(width: wide, height: small); case .systemLarge: CGSize(width: wide, height: high)
    case .accessoryCircular: CGSize(width: 72, height: 72); case .accessoryRectangular: CGSize(width: 160, height: 72); case .accessoryInline: CGSize(width: 234, height: 26)
    default: CGSize(width: wide, height: high)
    }
  }
  static func write(_ folder: String) async {
    let folder = URL(fileURLWithPath: folder); try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    func save<V: View>(_ view: V, _ name: String) {
      let renderer = ImageRenderer(content: view); renderer.scale = 3
      let url = folder.appendingPathComponent(name.replacingOccurrences(of: "/", with: "-") + ".png")
      guard let image = renderer.cgImage, let out = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else { return print("tapsim: \(name) could not be drawn") }
      CGImageDestinationAddImage(out, image, nil); print(CGImageDestinationFinalize(out) ? "tapsim: wrote \(url.path)" : "tapsim: \(url.path) could not be written")
    }
    for item in items { for family in item.families {
      let size = size(family, 393), (views, _) = await item.load(family, false, size)
      for (i, view) in views.enumerated() where i == WidgetView.current(views.map(\.0)) || item.kind == .activity {
        let end = item.kind == .activity ? "-\(i + 1)" : item.kind == .control ? "" : "-\(family)"
        save(WidgetFace(item: item, family: family, size: size, content: view.1), item.id + end)
      }
      for (i, island) in item.islands().enumerated() { save(island.look.large, "\(item.id)-\(i + 1)-expanded"); save(island.look.compact, "\(item.id)-\(i + 1)-compact"); save(island.look.minimal, "\(item.id)-\(i + 1)-minimal") }
    } }
    exit(0)
  }
}
/// Counts the times that an app asked for new timelines, or changed an activity.
@MainActor final class Reloads: ObservableObject {
  static let shared = Reloads()
  @Published var count = 0
  /// Foundation keeps the defaults it has read. synchronize() makes it look at the files again.
  private static func readDefaults() {
    #if SIM_OBJC_RUNTIME
    _saveDefaults()  // synchronizes all suites that are in use
    #else
    let folder = NSHomeDirectory() + "/Library/Preferences"
    UserDefaults.standard.synchronize()
    for file in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [] where file.hasSuffix(".plist") { UserDefaults(suiteName: String(file.dropLast(6)))?.synchronize() }
    #endif
  }
  private init() {
    for name in [WidgetCenter._simulatorReload, "tapsim.activities"] { var token: Int32 = 0; notify_register_dispatch(name, &token, .main) { _ in MainActor.assumeIsolated { Self.readDefaults(); Self.shared.count += 1 } } }
  }
}

struct GalleryApp: App { var body: some Scene { WindowGroup { GalleryPage() } } }
struct GalleryPage: View {
  var body: some View {
    GeometryReader { room in
      ScrollView {
        VStack(spacing: 28) {
          ForEach(Array(WidgetGallery.items.enumerated()), id: \.offset) { _, item in
            VStack(spacing: 14) {
              if item.kind != .activity {
                VStack(spacing: 2) { (item.name ?? Text(verbatim: item.id)).font(.headline); if let details = item.details { details.font(.footnote).opacity(0.8).multilineTextAlignment(.center) } }.foregroundStyle(.white).padding(.horizontal, 24)
              }
              ForEach(item.families, id: \.self) { WidgetView(item: item, family: $0, size: WidgetGallery.size($0, room.size.width)) }
            }
          }
          if WidgetGallery.items.isEmpty { Text(verbatim: "This program has no widgets to show").foregroundStyle(.white).padding(.top, 80) }
        }.padding(.vertical, 24).frame(maxWidth: .infinity)
      }.background { LinearGradient(colors: [Color(red: 0.25, green: 0.38, blue: 0.62), Color(red: 0.45, green: 0.33, blue: 0.55)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
    }.task { if let folder = WidgetGallery.settings["SIM_WIDGETS_OUT"] { await WidgetGallery.write(folder) } }
  }
}
/// One widget in one size, which follows its timeline.
struct WidgetView: View {
  let item: _WidgetList.Item, family: WidgetFamily, size: CGSize
  @State private var shown: [AnyView] = []
  @State private var islands: [_Island] = []
  @State private var waiting = true
  @ObservedObject private var reloads = Reloads.shared
  var body: some View {
    VStack(spacing: 12) {
      ForEach(Array(shown.enumerated()), id: \.offset) { _, view in WidgetFace(item: item, family: family, size: size, content: view).redacted(reason: waiting ? .placeholder : []) }
      ForEach(islands, id: \.id) { island in island.look.large; HStack(spacing: 12) { island.look.compact; island.look.minimal } }
    }.task(id: reloads.count) { await run() }
  }
  static func current(_ dates: [Date]) -> Int { max(0, (dates.firstIndex { $0 > Date() } ?? dates.count) - 1) }
  private func run() async {
    if item.kind == .activity { shown = await item.load(family, false, size).0.map(\.1); islands = item.islands(); waiting = false; return }
    if shown.isEmpty { shown = await item.load(family, true, size).0.prefix(1).map(\.1) }
    while !Task.isCancelled {
      let (all, next) = await item.load(family, false, size), views = all.sorted { $0.0 < $1.0 }
      if Task.isCancelled { return }
      waiting = false; guard !views.isEmpty else { return }
      var i = Self.current(views.map(\.0)); shown = [views[i].1]
      let until = if case .after(let date) = next { max(date, Date() + 5) } else { Date.distantFuture }   // Entries later than a reload never show.
      while i + 1 < views.count, views[i + 1].0 < until { await Self.wait(views[i + 1].0); if Task.isCancelled { return }; i += 1; shown = [views[i].1] }
      // iOS gives a widget a few dozen new timelines a day. Here it waits five seconds at least.
      switch next { case .never: return; case .end: await Self.wait(max(views[i].0, Date() + 5)); case .after(let date): await Self.wait(max(date, Date() + 5)) }
    }
  }
  private static func wait(_ date: Date) async { try? await Task.sleep(nanoseconds: UInt64(min(max(0, date.timeIntervalSinceNow), 1e8) * 1e9)) }
}
/// How the system draws what a widget gives it: with margins, over its background, in its shape.
struct WidgetFace: View {
  let item: _WidgetList.Item, family: WidgetFamily, size: CGSize, content: AnyView
  private final class Link { var url: URL? }
  @State private var link = Link()
  @Environment(\.openURL) private var openURL
  private var onLockScreen: Bool { [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(family) }
  private var margins: EdgeInsets { let it: CGFloat = item.margins && !onLockScreen ? 16 : 0; return EdgeInsets(top: it, leading: it, bottom: it, trailing: it) }
  var body: some View {
    Group {
      if item.kind == .control { content }
      else if item.kind == .activity {
        content.foregroundStyle(.white).frame(width: size.width + 33).frame(maxHeight: 160).fixedSize(horizontal: false, vertical: true)
          .backgroundPreferenceValue(ActivityTintKey.self) { $0 ?? Color(red: 0.12, green: 0.12, blue: 0.13) }
          .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)).environment(\.colorScheme, .dark)
      } else if onLockScreen {
        content.foregroundStyle(.white).frame(width: size.width, height: size.height).clipShape(shape).grayscale(1)
          .environment(\.colorScheme, .dark).environment(\.widgetRenderingMode, .vibrant).environment(\.showsWidgetContainerBackground, false)
      } else {
        content.padding(margins).frame(width: size.width, height: size.height).backgroundPreferenceValue(WidgetBackgroundKey.self) { $0 ?? AnyView(Color.white) }.clipShape(shape)
      }
    }
    .containerShape(RoundedRectangle(cornerRadius: family == .accessoryCircular ? 36 : 22, style: .continuous))
    .environment(\.widgetFamily, family).environment(\.widgetContentMargins, margins).environment(\.containerBackgroundsAreCollected, true)
    .onPreferenceChange(WidgetURLKey.self) { [link] in link.url = $0 }
    .contentShape(Rectangle()).onTapGesture { if let url = link.url { print("tapsim: the widget opens \(url)"); openURL(url) } }
  }
  private var shape: AnyShape { family == .accessoryCircular ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: onLockScreen ? 12 : 22, style: .continuous)) }
}
