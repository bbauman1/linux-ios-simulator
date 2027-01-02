import MusicKit
import SwiftUI

extension View {
  /// Shows the songs of the library, which is the folder that SIM_MUSIC names. There is no catalog.
  public func musicPicker<Selection: PickableMusicItem>(isPresented: Binding<Bool>, title: Text? = nil, selection: Binding<MusicItemCollection<Selection>>) -> some View {
    sheet(isPresented: isPresented) { MusicPickerSheet<Selection>(title: title, before: Array(selection.wrappedValue), isMultiple: true) { selection.wrappedValue = MusicItemCollection($0) } }
  }
  public func musicPicker<Selection: PickableMusicItem>(isPresented: Binding<Bool>, title: Text? = nil, selection: Binding<Selection?>) -> some View {
    sheet(isPresented: isPresented) { MusicPickerSheet<Selection>(title: title, before: selection.wrappedValue.map { [$0] } ?? [], isMultiple: false) { selection.wrappedValue = $0.first } }
  }
}

private struct MusicPickerSheet<Item: PickableMusicItem>: View {
  let title: Text?, before: [Item], isMultiple: Bool, done: ([Item]) -> Void
  @State private var items: [Item]?
  @State private var chosen: [Item] = []
  @State private var text = ""
  @Environment(\.dismiss) private var dismiss

  private static func load(_ text: String) async -> [Item] {
    await MusicAuthorization.request()
    func found<Kind: MusicLibraryRequestable>(_ kind: Kind.Type) async -> [Item] {
      var request = MusicLibraryRequest<Kind>()
      if !text.isEmpty { request.filter(text: text) }
      return ((try? await request.response())?.items ?? []).compactMap { $0 as? Item }
    }
    return Item.self == Song.self ? await found(Song.self) : Item.self == Track.self ? await found(Track.self) : []
  }
  var body: some View {
    NavigationStack {
      List(items ?? [], id: \.id) { item in
        Button { tapped(item) } label: { row(item) }.accessibilityAddTraits(isChosen(item) ? .isSelected : [])
      }
      .listStyle(.plain)
      .overlay {
        if items?.isEmpty == true {
          if text.isEmpty { ContentUnavailableView("No Music", systemImage: "music.note", description: Text("Start the app with SIM_MUSIC=<folder of songs> to have some here.")) } else { ContentUnavailableView.search(text: text) }
        }
      }
      .searchable(text: $text, prompt: "Library")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .principal) { (title ?? Text("Add Music")).fontWeight(.semibold) }
        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
        if isMultiple { ToolbarItem(placement: .confirmationAction) { Button("Done") { done(chosen); dismiss() } } }
      }
    }
    .onAppear { chosen = before }
    .task(id: text) { items = await Self.load(text) }
  }
  private func isChosen(_ item: Item) -> Bool { chosen.contains { $0.id == item.id } }
  private func tapped(_ item: Item) {
    guard isMultiple else { done([item]); dismiss(); return }
    if isChosen(item) { chosen.removeAll { $0.id == item.id } } else { chosen.append(item) }
  }
  @ViewBuilder private func row(_ item: Item) -> some View {
    let song: (title: String, artist: String, artwork: Artwork?) = switch item {
    case let song as Song: (song.title, song.artistName, song.artwork)
    case let track as Track: (track.title, track.artistName, track.artwork)
    default: (item.id.rawValue, "", nil)
    }
    HStack(spacing: 12) {
      Group {
        if let artwork = song.artwork { ArtworkImage(artwork, width: 48) } else { Image(systemName: "music.note").accessibilityHidden(true).foregroundStyle(Color.secondary).frame(width: 48, height: 48).background(Color(white: 0.5, opacity: 0.15)) }
      }
      .clipShape(RoundedRectangle(cornerRadius: 5))
      VStack(alignment: .leading, spacing: 2) {
        Text(song.title).foregroundStyle(Color.primary).lineLimit(1)
        if !song.artist.isEmpty { Text(song.artist).font(.subheadline).foregroundStyle(Color.secondary).lineLimit(1) }
      }
      Spacer()
      if isMultiple { Image(systemName: isChosen(item) ? "checkmark.circle.fill" : "plus.circle").font(.title3).foregroundStyle(.tint) }
    }
    .accessibilityElement(children: .combine)
  }
}
