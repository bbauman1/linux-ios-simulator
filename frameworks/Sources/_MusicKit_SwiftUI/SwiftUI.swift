import FoundationNetworking
import ImageIO
@_exported import MusicKit
@_exported import SwiftUI

/// An artwork, loaded at the size it is shown in, over its own background color.
public struct ArtworkImage: View {
  private let artwork: Artwork, width: CGFloat?, height: CGFloat?
  @Environment(\.displayScale) private var scale
  @State private var image: CGImage?
  public init(_ artwork: Artwork, width: CGFloat) { self.artwork = artwork; self.width = width; height = nil }
  public init(_ artwork: Artwork, height: CGFloat) { self.artwork = artwork; width = nil; self.height = height }
  public init(_ artwork: Artwork, width: CGFloat, height: CGFloat) { self.artwork = artwork; self.width = width; self.height = height }
  public var body: some View {
    let ratio = artwork.maximumHeight > 0 && artwork.maximumWidth > 0 ? CGFloat(artwork.maximumWidth) / CGFloat(artwork.maximumHeight) : 1
    let w = width ?? height! * ratio, h = height ?? width! / ratio
    let url = artwork.url(width: Int(w * scale), height: Int(h * scale))
    ZStack {
      if let color = artwork.backgroundColor { Color(cgColor: color) }
      if let image { Image(decorative: image, scale: scale).resizable().scaledToFill() }
    }
    .task(id: url) {
      image = nil
      guard let url, let data = url.isFileURL ? try? Data(contentsOf: url) : try? await URLSession.shared.data(from: url).0, let source = CGImageSourceCreateWithData(data as NSData, nil) else { return }
      image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
    .frame(width: w, height: h).clipped()
  }
}

public enum MusicSubscriptionOffer {
  public struct Action: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let subscribe = Self("sdkSubscribe")
  }
  public struct MessageIdentifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let join = Self("join"), connect = Self("connect"), addMusic = Self("addMusic"), playMusic = Self("playMusic")
  }
  public struct Options: Hashable, Sendable, CustomStringConvertible {
    public var action: Action, messageIdentifier: MessageIdentifier, itemID: MusicItemID?, affiliateToken: String?, campaignToken: String?
    public static let `default` = Self()
    public init(action: Action = .subscribe, messageIdentifier: MessageIdentifier = .join, itemID: MusicItemID? = nil, affiliateToken: String? = nil, campaignToken: String? = nil) {
      self.action = action; self.messageIdentifier = messageIdentifier; self.itemID = itemID; self.affiliateToken = affiliateToken; self.campaignToken = campaignToken
    }
    public var description: String { "MusicSubscriptionOffer.Options(action: \(action.rawValue), messageIdentifier: \(messageIdentifier.rawValue))" }
  }
}
extension View {
  /// There is nothing to subscribe to, so the offer reports an error and closes.
  public func musicSubscriptionOffer(isPresented: Binding<Bool>, options: MusicSubscriptionOffer.Options = .init(), onLoadCompletion: @escaping ((any Error)?) -> Void = { _ in }) -> some View {
    onChange(of: isPresented.wrappedValue, initial: true) { _, shown in
      guard shown else { return }
      isPresented.wrappedValue = false; onLoadCompletion(MusicSubscription.Error.unknown)
    }
  }
}
extension View {
  /// There is no catalog and no library of the system's to pick from.
  public func musicPicker<Selection: PickableMusicItem>(isPresented: Binding<Bool>, title: Text? = nil, selection: Binding<MusicItemCollection<Selection>>) -> some View { _closesAtOnce(isPresented, "musicPicker: there is no music to pick from") }
  public func musicPicker<Selection: PickableMusicItem>(isPresented: Binding<Bool>, title: Text? = nil, selection: Binding<Selection?>) -> some View { _closesAtOnce(isPresented, "musicPicker: there is no music to pick from") }
}
