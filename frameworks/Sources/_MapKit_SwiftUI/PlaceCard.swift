@_spi(SwiftUI) import MapKit
import SwiftUI

// Cards that say more about a place: beside what is selected on a map, or by themselves.

public struct MapItemDetailSelectionAccessoryStyle: Sendable {
  public struct CalloutStyle: Sendable {
    enum Kind { case automatic, compact, full }
    let kind: Kind
    public static var automatic: Self { .init(kind: .automatic) }
    public static var compact: Self { .init(kind: .compact) }
    public static var full: Self { .init(kind: .full) }
  }
  enum Kind { case automatic, callout(CalloutStyle), caption, sheet }
  let kind: Kind
  public static var automatic: Self { .init(kind: .automatic) }
  public static var callout: Self { .init(kind: .callout(.automatic)) }
  public static func callout(_ style: CalloutStyle) -> Self { .init(kind: .callout(style)) }
  public static var caption: Self { .init(kind: .caption) }
  public static var sheet: Self { .init(kind: .sheet) }
}

private struct FeatureAccessoryKey: EnvironmentKey { static var defaultValue: MapItemDetailSelectionAccessoryStyle? { nil } }
extension EnvironmentValues { var mapFeatureAccessory: MapItemDetailSelectionAccessoryStyle? { get { self[FeatureAccessoryKey.self] } set { self[FeatureAccessoryKey.self] = newValue } } }

extension View {
  /// For the map's own places.
  public func mapFeatureSelectionAccessory(_ style: MapItemDetailSelectionAccessoryStyle? = .automatic) -> some View { environment(\.mapFeatureAccessory, style) }
  public func mapItemDetailSheet(isPresented: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true) -> some View {
    sheet(isPresented: isPresented) { CardPage(item: item, displaysMap: displaysMap) { isPresented.wrappedValue = false } }
  }
  public func mapItemDetailSheet(item: Binding<MKMapItem?>, displaysMap: Bool = true) -> some View { mapItemDetailSheet(isPresented: item.isThere, item: item.wrappedValue, displaysMap: displaysMap) }
  public func mapItemDetailPopover(isPresented: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds)) -> some View {
    popover(isPresented: isPresented, attachmentAnchor: attachmentAnchor) { CardPage(item: item, displaysMap: displaysMap) { isPresented.wrappedValue = false }.frame(minWidth: 300, minHeight: 300) }
  }
  public func mapItemDetailPopover(isPresented: Binding<Bool>, item: MKMapItem?, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge) -> some View {
    popover(isPresented: isPresented, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge) { CardPage(item: item, displaysMap: displaysMap) { isPresented.wrappedValue = false }.frame(minWidth: 300, minHeight: 300) }
  }
  public func mapItemDetailPopover(item: Binding<MKMapItem?>, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds)) -> some View {
    mapItemDetailPopover(isPresented: item.isThere, item: item.wrappedValue, displaysMap: displaysMap, attachmentAnchor: attachmentAnchor)
  }
  public func mapItemDetailPopover(item: Binding<MKMapItem?>, displaysMap: Bool = true, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge) -> some View {
    mapItemDetailPopover(isPresented: item.isThere, item: item.wrappedValue, displaysMap: displaysMap, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge)
  }
}
extension Binding where Value == MKMapItem? {
  @MainActor fileprivate var isThere: Binding<Bool> { Binding<Bool>(get: { self.wrappedValue != nil }, set: { if !$0 { self.wrappedValue = nil } }) }
}

struct CardRowsView: View {
  let facts: CardFacts
  @Environment(\.openURL) private var openURL
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      ForEach(Array(facts.rows.enumerated()), id: \.offset) { _, row in
        VStack(alignment: .leading, spacing: 1) {
          Text(verbatim: row.name).font(.system(size: 12)).foregroundStyle(.secondary)
          if let link = row.link { Button { openURL(link) } label: { Text(verbatim: row.text).font(.system(size: 15)) }.buttonStyle(.borderless) }
          else { Text(verbatim: row.text).font(.system(size: 15)) }
        }
      }
    }
  }
}
/// The whole card. Without an item it waits for one.
struct CardPage: View {
  let item: MKMapItem?, displaysMap: Bool, close: () -> Void
  var body: some View {
    ScrollView {
      if let item {
        let facts = CardFacts(item)
        VStack(alignment: .leading, spacing: 3) {
          Text(verbatim: facts.title).font(.system(size: 22, weight: .bold)).padding(.trailing, 40)
          if !facts.line.isEmpty { Text(verbatim: facts.line).font(.system(size: 14)).foregroundStyle(.secondary) }
          if displaysMap {
            Map(initialPosition: .region(MKCoordinateRegion(center: item.placemark.coordinate, latitudinalMeters: 500, longitudinalMeters: 500)), interactionModes: []) { Marker(item: item) }
              .frame(height: 150).clipShape(RoundedRectangle(cornerRadius: 12)).padding(.top, 14)
          }
          CardRowsView(facts: facts).padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(20)
      } else { ProgressView().frame(maxWidth: .infinity).padding(.top, 80) }
    }
    .overlay(alignment: .topTrailing) {
      Button(action: close) { Image(systemName: "xmark.circle.fill").font(.system(size: 24)).foregroundStyle(.tertiary) }.buttonStyle(.plain).accessibilityLabel("Close").padding(16)
    }
    .presentationDetents([.medium, .large])
  }
}
/// The card of what is selected on a map.
struct CardBubble: View {
  let item: MKMapItem, style: MapItemDetailSelectionAccessoryStyle.CalloutStyle, isLarge: Bool
  @Environment(\.colorScheme) private var colorScheme
  var body: some View {
    let facts = CardFacts(item), isFull = switch style.kind { case .automatic: isLarge; case .compact: false; case .full: true }
    VStack(alignment: .leading, spacing: 2) {
      Text(verbatim: facts.title).font(.system(size: 15, weight: .semibold)).lineLimit(2)
      if !facts.line.isEmpty { Text(verbatim: facts.line).font(.system(size: 12)).foregroundStyle(.secondary) }
      if isFull { CardRowsView(facts: facts).padding(.top, 8) }
    }
    .frame(width: 230, alignment: .leading).padding(12)
    .background(colorScheme == .dark ? Color(red: 0.17, green: 0.17, blue: 0.18) : Color.white, in: RoundedRectangle(cornerRadius: 12))
    .shadow(color: .black.opacity(0.2), radius: 8, y: 3)
  }
}
