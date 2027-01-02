// Choosing apps, categories and websites for Screen Time. The app gets tokens only, and shows them with `Label(token)`.
import Foundation
import ManagedSettings
import SwiftUI

public struct FamilyActivitySelection: Codable, Equatable, @unchecked Sendable {
  public var categoryTokens: Set<ActivityCategoryToken> = [], applicationTokens: Set<ApplicationToken> = [], webDomainTokens: Set<WebDomainToken> = []
  /// Whether choosing a category also gives the tokens of its apps.
  public let includeEntireCategory: Bool
  public var categories: Set<ActivityCategory> { Set(categoryTokens.map { ActivityCategory(token: $0) }) }
  public var applications: Set<Application> { Set(applicationTokens.map { Application(token: $0) }) }
  public var webDomains: Set<WebDomain> { Set(webDomainTokens.map { WebDomain(token: $0) }) }
  public init(includeEntireCategory: Bool) { self.includeEntireCategory = includeEntireCategory }
  public init() { self.init(includeEntireCategory: false) }

  mutating func toggle(_ app: Offered.App) { applicationTokens.formSymmetricDifference([app.token]) }
  mutating func toggle(_ category: Offered.Category) {
    let chosen = categoryTokens.contains(category.token), apps = category.apps.map(\.token)
    if chosen { categoryTokens.remove(category.token) } else { categoryTokens.insert(category.token) }
    if includeEntireCategory { if chosen { applicationTokens.subtract(apps) } else { applicationTokens.formUnion(apps) } }
  }
  var everything: Bool { Offered.categories.allSatisfy { categoryTokens.contains($0.token) } }
  mutating func toggleEverything() {
    let on = !everything
    for category in Offered.categories where categoryTokens.contains(category.token) != on { toggle(category) }
  }
}

/// What can be chosen: Screen Time's categories, and apps that every iPhone comes with.
enum Offered {
  struct App {
    let id: String, name: String, symbol: String, color: Color
    var token: ApplicationToken { Token(_sim: id) }
  }
  struct Category {
    let name: String, picture: String, apps: [App]
    var token: ActivityCategoryToken { Token(_sim: name) }
  }
  private static func app(_ id: String, _ name: String, _ symbol: String, _ color: Color) -> App {
    App(id: "com.apple." + id, name: name, symbol: symbol, color: color)
  }
  static let categories = [
    Category(name: "Social", picture: "💬", apps: [app("MobileSMS", "Messages", "message.fill", .green), app("facetime", "FaceTime", "video.fill", .green)]),
    Category(name: "Games", picture: "🚀", apps: [app("games", "Games", "gamecontroller.fill", .indigo)]),
    Category(name: "Entertainment", picture: "🍿", apps: [
      app("Music", "Music", "music.note", .pink), app("podcasts", "Podcasts", "mic.fill", .purple), app("tv", "TV", "tv.fill", .black)]),
    Category(name: "Creativity", picture: "🎨", apps: [app("camera", "Camera", "camera.fill", .gray), app("mobileslideshow", "Photos", "photo.fill", .orange)]),
    Category(name: "Education", picture: "🌍", apps: [app("iBooks", "Books", "book.fill", .orange)]),
    Category(name: "Health & Fitness", picture: "🚴", apps: [app("Health", "Health", "heart.fill", .pink), app("Fitness", "Fitness", "figure.run", .black)]),
    Category(name: "Information & Reading", picture: "📚", apps: [
      app("mobilesafari", "Safari", "safari.fill", .blue), app("news", "News", "newspaper.fill", .red), app("weather", "Weather", "cloud.sun.fill", .cyan)]),
    Category(name: "Productivity & Finance", picture: "✍️", apps: [
      app("mobilecal", "Calendar", "calendar", .red), app("mobilemail", "Mail", "envelope.fill", .blue), app("mobilenotes", "Notes", "note.text", .yellow),
      app("reminders", "Reminders", "checklist", .blue), app("stocks", "Stocks", "chart.line.uptrend.xyaxis", .black)]),
    Category(name: "Shopping & Food", picture: "🛍️", apps: [app("AppStore", "App Store", "bag.fill", .blue)]),
    Category(name: "Travel", picture: "🏝️", apps: [app("Maps", "Maps", "map.fill", .green)]),
    Category(name: "Utilities", picture: "📐", apps: [
      app("calculator", "Calculator", "plus.forwardslash.minus", .orange), app("mobiletimer", "Clock", "clock.fill", .black), app("DocumentsApp", "Files", "folder.fill", .blue)]),
    Category(name: "Other", picture: "💠", apps: []),
  ]
  static func app(_ id: String) -> App? { categories.lazy.flatMap(\.apps).first { $0.id == id } }
}

private enum Shown {
  case app(String), category(String), website(String)
  var name: String {
    switch self {
    case .app(let id): Offered.app(id)?.name ?? id
    case .category(let name), .website(let name): name
    }
  }
}
public struct FamilyActivityTitleView: View {
  fileprivate let shown: Shown
  public var body: some View { Text(shown.name) }
}
public struct FamilyActivityIconView: View {
  fileprivate let shown: Shown
  public var body: some View {
    switch shown {
    case .app(let id):
      let app = Offered.app(id)
      tile(app?.symbol ?? "app.fill", app?.color ?? .gray)
    case .category(let name): Text(Offered.categories.first { $0.name == name }?.picture ?? "💠")
    case .website: tile("safari.fill", .blue)
    }
  }
  private func tile(_ symbol: String, _ color: Color) -> some View {
    Image(systemName: symbol).resizable().scaledToFit().foregroundStyle(.white).padding(5).frame(width: 26, height: 26)
      .background(color, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
  }
}
extension Label where Title == FamilyActivityTitleView, Icon == FamilyActivityIconView {
  private init(_ shown: Shown) { self.init { FamilyActivityTitleView(shown: shown) } icon: { FamilyActivityIconView(shown: shown) } }
  public init(_ token: ApplicationToken) { self.init(Shown.app(token._sim)) }
  public init(_ token: ActivityCategoryToken) { self.init(Shown.category(token._sim)) }
  public init(_ token: WebDomainToken) { self.init(Shown.website(token._sim)) }
}

public struct FamilyActivityPicker: View {
  @Binding private var selection: FamilyActivitySelection
  private let header: String?, footer: String?
  @State private var open: Set<String> = []
  @State private var search = ""
  @State private var website = ""
  public init(selection: Binding<FamilyActivitySelection>) { self.init(headerText: nil, footerText: nil, selection: selection) }
  public init(headerText: String? = nil, footerText: String? = nil, selection: Binding<FamilyActivitySelection>) {
    header = headerText; footer = footerText; _selection = selection
  }

  public var body: some View {
    List {
      Section {
        HStack {
          Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
          TextField("Search", text: $search).autocorrectionDisabled()
        }
      }
      let words = search.trimmingCharacters(in: .whitespaces)
      Section {
        if words.isEmpty {
          row(selection.everything) { selection.toggleEverything() } label: { Label { Text("All Apps & Categories") } icon: { Text("📱") } }
          ForEach(Offered.categories, id: \.name) { category in
            row(selection.categoryTokens.contains(category.token), count: count(category), open: isOpen(category)) { selection.toggle(category) } label: { Label(category.token) }
            if open.contains(category.name) { apps(category.apps) }
          }
        } else {
          apps(Offered.categories.flatMap(\.apps).filter { $0.name.localizedCaseInsensitiveContains(words) })
        }
      } header: { if let header { Text(header) } } footer: { if let footer { Text(footer) } }
      if words.isEmpty {
        Section("Websites") {
          ForEach(selection.webDomainTokens.sorted { $0._sim < $1._sim }, id: \.self) { site in
            row(true) { selection.webDomainTokens.remove(site) } label: { Label(site) }
          }
          TextField("Add Website", text: $website).autocorrectionDisabled().onSubmit(addWebsite)
        }
      }
    }
  }
  private func apps(_ apps: [Offered.App]) -> some View {
    ForEach(apps, id: \.id) { app in
      row(selection.applicationTokens.contains(app.token)) { selection.toggle(app) } label: { Label(app.token) }.padding(.leading, 20)
    }
  }
  private func row(_ chosen: Bool, count: Int = 0, open: Binding<Bool>? = nil, toggle: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
    HStack {
      Button(action: toggle) {
        HStack(spacing: 12) {
          Image(systemName: chosen ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary)).imageScale(.large)
          label().foregroundStyle(Color.primary)
          Spacer(minLength: 0)
        }.contentShape(Rectangle())
      }.buttonStyle(.plain).accessibilityAddTraits(chosen ? .isSelected : [])
      if count > 0 { Text("\(count)").foregroundStyle(.secondary) }
      if let open {
        Button { withAnimation { open.wrappedValue.toggle() } } label: {
          Image(systemName: "chevron.right").foregroundStyle(.tertiary).rotationEffect(.degrees(open.wrappedValue ? 90 : 0))
        }.buttonStyle(.plain).accessibilityLabel(open.wrappedValue ? "Collapse" : "Expand")
      }
    }
  }
  private func count(_ category: Offered.Category) -> Int { category.apps.count { selection.applicationTokens.contains($0.token) } }
  private func isOpen(_ category: Offered.Category) -> Binding<Bool>? {
    if category.apps.isEmpty { return nil }
    return Binding { open.contains(category.name) } set: { if $0 { open.insert(category.name) } else { open.remove(category.name) } }
  }
  private func addWebsite() {
    let typed = website.trimmingCharacters(in: .whitespaces).lowercased()
    let host = (typed.contains("://") ? URL(string: typed) : URL(string: "https://" + typed))?.host ?? ""
    guard host.contains(".") else { return }
    selection.webDomainTokens.insert(Token(_sim: host.hasPrefix("www.") ? String(host.dropFirst(4)) : host))
    website = ""
  }
}

/// The picker in its sheet. The app gets the selection with Done only.
private struct PickerSheet: View {
  let title: String, header: String?, footer: String?
  @Binding var isPresented: Bool
  @Binding var selection: FamilyActivitySelection
  @State private var changed: FamilyActivitySelection?
  var body: some View {
    NavigationStack {
      FamilyActivityPicker(headerText: header, footerText: footer, selection: Binding { changed ?? selection } set: { changed = $0 })
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isPresented = false } }
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") {
              if let changed { selection = changed }
              isPresented = false
            }
          }
        }
    }
  }
}
extension View {
  public func familyActivityPicker(isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View {
    familyActivityPicker(title: nil, isPresented: isPresented, selection: selection)
  }
  public func familyActivityPicker(headerText: String? = nil, footerText: String? = nil, isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View {
    familyActivityPicker(title: nil, headerText: headerText, footerText: footerText, isPresented: isPresented, selection: selection)
  }
  public func familyActivityPicker(title: String?, headerText: String? = nil, footerText: String? = nil, isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View {
    sheet(isPresented: isPresented) {
      PickerSheet(title: title ?? "Choose Activities", header: headerText, footer: footerText, isPresented: isPresented, selection: selection)
    }
  }
}
