// Part of ContactsUI itself: an app finds these in every file as soon as one of its files imports ContactsUI.
#if canImport(SwiftUI)
@_spi(ContactsUI) import Contacts
import SwiftUI

private func name(_ one: CNContact) -> String { CNContactFormatter.string(from: one, style: .fullName) ?? one.emailAddresses.first.map { $0.value as String } ?? one.phoneNumbers.first?.value.stringValue ?? "No Name" }
private func digits(_ text: String) -> String { text.filter(\.isNumber) }

/// Everyone in the address book, with a mark at those that the app may see
private struct AccessList: View {
  let people: [CNContact], done: ([String]) -> Void
  @State private var chosen = CNContactStore.granted
  @State private var search = ""
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      List(people.filter { search.isEmpty || name($0).localizedCaseInsensitiveContains(search) }, id: \.identifier) { one in
        Button { if chosen.remove(one.identifier) == nil { chosen.insert(one.identifier) } } label: {
          HStack { Image(systemName: chosen.contains(one.identifier) ? "checkmark.circle.fill" : "circle").foregroundStyle(chosen.contains(one.identifier) ? Color.accentColor : .secondary); Text(name(one)).foregroundStyle(Color.primary); Spacer() }
        }
      }
      .listStyle(.plain).searchable(text: $search).navigationTitle("Select Contacts").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss(); done([]) } }
        ToolbarItem(placement: .confirmationAction) { Button("Done") { let old = CNContactStore.granted; CNContactStore.granted = chosen; dismiss(); done(chosen.subtracting(old).sorted()) } }
      }
    }
  }
}
private struct AccessPicker: ViewModifier {
  @Binding var isPresented: Bool; let done: ([String]) -> Void
  private var limited: Bool { CNContactStore.authorizationStatus(for: .contacts) == .limited }
  func body(content: Content) -> some View {
    content.sheet(isPresented: Binding { isPresented && limited } set: { isPresented = $0 }) { AccessList(people: CNContactStore.everyone().sorted { name($0).localizedCaseInsensitiveCompare(name($1)) == .orderedAscending }, done: done) }
      .onChange(of: isPresented, initial: true) { _, new in if new, !limited { isPresented = false; done([]) } }
  }
}
extension View {
  /// Lets the person choose which contacts an app with limited access may see. The handler gets those that are new. Without limited access, nothing opens.
  public func contactAccessPicker(isPresented: Binding<Bool>, completionHandler: @escaping ([String]) -> Void = { _ in }) -> some View { modifier(AccessPicker(isPresented: isPresented, done: completionHandler)) }
  public func contactAccessButtonCaption(_ caption: ContactAccessButton.Caption) -> some View { environment(\.accessCaption, caption) }
  public func contactAccessButtonStyle(_ style: ContactAccessButton.Style) -> some View { environment(\.accessStyle, style) }
}
extension EnvironmentValues { @Entry fileprivate var accessCaption = ContactAccessButton.Caption.defaultText; @Entry fileprivate var accessStyle = ContactAccessButton.Style.automatic }

/// Offers contacts that match a search and that an app with limited access can't see yet.
public struct ContactAccessButton: View {
  public enum Caption: String, Hashable, Sendable { case defaultText, email, phone }
  public struct Style: Sendable {
    let padding: CGFloat, width: CGFloat, color: Color?
    public init(imageTrailingEdgePadding: CGFloat? = nil, imageWidth: CGFloat? = nil, imageColor: Color? = nil) { padding = imageTrailingEdgePadding ?? 12; width = imageWidth ?? 40; color = imageColor }
    public static let automatic = Style()
  }
  private let query: String, emails: Set<String>, phones: Set<String>, approved: (([String]) -> Void)?
  @State private var picking = false
  @State private var status = CNContactStore.authorizationStatus(for: .contacts)
  @State private var granted = CNContactStore.granted
  @Environment(\.accessCaption) private var caption
  @Environment(\.accessStyle) private var style
  public init(queryString query: String, ignoredEmails: Set<String>? = nil, ignoredPhoneNumbers: Set<String>? = nil, approvalCallback: (([String]) -> Void)? = nil) { self.query = query; emails = Set((ignoredEmails ?? []).map { $0.lowercased() }); phones = Set((ignoredPhoneNumbers ?? []).map(digits)); approved = approvalCallback }

  private var matches: [CNContact] {
    guard !query.isEmpty else { return [] }; let number = digits(query)
    return CNContactStore.everyone().filter { one in
      !granted.contains(one.identifier) && !one.emailAddresses.contains { emails.contains(($0.value as String).lowercased()) } && !one.phoneNumbers.contains { phones.contains(digits($0.value.stringValue)) }
        && (name(one).localizedCaseInsensitiveContains(query) || one.emailAddresses.contains { ($0.value as String).localizedCaseInsensitiveContains(query) } || !number.isEmpty && one.phoneNumbers.contains { digits($0.value.stringValue).contains(number) })
    }
  }
  public var body: some View {
    Group { if status == .limited { let all = matches; if let one = all.first { offer(all.count == 1 ? one : nil, all) } } else if status != .authorized { ask } }
      .contactAccessPicker(isPresented: $picking) { new in granted = CNContactStore.granted; if !new.isEmpty { approved?(new) } }
      .onReceive(NotificationCenter.default.publisher(for: .CNContactStoreDidChange)) { _ in granted = CNContactStore.granted; status = CNContactStore.authorizationStatus(for: .contacts) }
  }
  private var ask: some View {
    Button { CNContactStore().requestAccess(for: .contacts) { _, _ in Task { @MainActor in status = CNContactStore.authorizationStatus(for: .contacts) } } } label: { line("Search Contacts", "Allow access to contacts", "Continue") }
  }
  private func offer(_ one: CNContact?, _ all: [CNContact]) -> some View {
    Button { if let one { CNContactStore.granted.insert(one.identifier); granted = CNContactStore.granted; approved?([one.identifier]) } else { picking = true } } label: {
      if let one { line(name(one), caption == .email ? one.emailAddresses.first.map { $0.value as String } ?? "" : caption == .phone ? one.phoneNumbers.first?.value.stringValue ?? "" : "Not shared with this app", "Add") }
      else { line("\(all.count) Contacts Found", "Not shared with this app", "Select") }
    }
  }
  private func line(_ title: String, _ below: String, _ action: String) -> some View {
    HStack(spacing: 0) {
      Image(systemName: "person.crop.circle.fill").resizable().scaledToFit().frame(width: style.width).foregroundStyle(style.color ?? .gray).padding(.trailing, style.padding)
      VStack(alignment: .leading, spacing: 2) { Text(title).foregroundStyle(Color.primary); if !below.isEmpty { Text(below).font(.subheadline).foregroundStyle(.secondary) } }
      Spacer(minLength: 8); Text(action).font(.subheadline.weight(.semibold)).foregroundStyle(Color.accentColor)
    }.contentShape(Rectangle())
  }
}
#endif
