import CoreTransferable
import Foundation
import FoundationAdditions
import FoundationNetworking
import UniformTypeIdentifiers

/// What LPLinkMetadata holds, as a value. Its pictures are here once they are loaded, and only then written by an encoder.
public struct LinkMetadata: Codable, Sendable, CustomLocalizedStringResourceConvertible {
  public struct Attachment: Sendable {
    let name: String
    public static var icon: Attachment { Attachment(name: "icon") }
    public static var image: Attachment { Attachment(name: "image") }
    public static var video: Attachment { Attachment(name: "video") }
  }
  private struct Piece: Codable { var type: String, data: Data }
  /// An attachment: an item provider, whose bytes are kept when they have come
  private final class Medium: @unchecked Sendable {
    let provider: NSItemProvider, lock = NSLock(); private var piece: Piece?
    init(_ provider: NSItemProvider) { self.provider = provider }
    init(_ piece: Piece) { self.piece = piece; provider = NSItemProvider(); provider.registerDataRepresentation(forTypeIdentifier: piece.type, visibility: .all) { done in done(piece.data, nil); return nil } }
    var loaded: Piece? { lock.withLock { piece } }
    func load() async {
      guard loaded == nil, let type = provider.registeredTypeIdentifiers.first else { return }
      let data: Data? = await withCheckedContinuation { done in _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in done.resume(returning: data) } }
      if let data { lock.withLock { piece = Piece(type: type, data: data) } }
    }
  }
  public var originalURL: URL, url: URL, title: String?, remoteVideo: URL?
  private var media: [String: Medium] = [:]

  public init(url: URL) { originalURL = url; self.url = url }
  public init?(_ metadata: sending LPLinkMetadata) { self.init(reading: metadata) }
  private init?(reading metadata: LPLinkMetadata) {
    guard let address = metadata.url ?? metadata.originalURL else { return nil }
    originalURL = metadata.originalURL ?? address; url = address; title = metadata.title; remoteVideo = metadata.remoteVideoURL
    for (name, provider) in [("icon", metadata.iconProvider), ("image", metadata.imageProvider), ("video", metadata.videoProvider)] { if let provider { media[name] = Medium(provider) } }
  }
  public init(fetching url: URL, timeout: Duration = .seconds(30), includeSubresources: Bool = true) async throws {
    try await self.init(fetching: URLRequest(url: url), timeout: timeout, includeSubresources: includeSubresources)
  }
  public init(fetching request: URLRequest, timeout: Duration = .seconds(30), includeSubresources: Bool = true) async throws {
    let provider = LPMetadataProvider(); provider.timeout = Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18; provider.shouldFetchSubresources = includeSubresources
    let found: LinkMetadata = try await withCheckedThrowingContinuation { done in
      provider.startFetchingMetadata(for: request) { metadata, error in
        if let metadata, let value = LinkMetadata(reading: metadata) { done.resume(returning: value) } else { done.resume(throwing: error ?? LPError(.metadataFetchFailed)) }
      }
    }
    await withTaskGroup(of: Void.self) { group in for m in found.media.values { group.addTask { await m.load() } } }
    self = found
  }

  public func containsMedia(_ attachment: Attachment, exportableAs type: (some Transferable).Type) -> Bool { media[attachment.name]?.provider.hasItem(for: type) ?? false }
  public func media<Media: Transferable>(_ attachment: Attachment, as type: Media.Type) async throws -> Media? {
    guard let provider = media[attachment.name]?.provider, provider.hasItem(for: type) else { return nil }
    return try await withCheckedThrowingContinuation { done in provider.loadTransferable(type: type) { done.resume(with: $0) } }
  }
  public mutating func setMedia(_ content: some Transferable, for attachment: Attachment) {
    let provider = NSItemProvider(); nonisolated(unsafe) let content = content; provider.register(content)
    let medium = Medium(provider); media[attachment.name] = medium; Task { await medium.load() }
  }

  private enum CodingKeys: String, CodingKey { case originalURL, url, title, remoteVideo, media }
  public init(from decoder: any Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    originalURL = try c.decode(URL.self, forKey: .originalURL); url = try c.decode(URL.self, forKey: .url); title = try c.decodeIfPresent(String.self, forKey: .title)
    remoteVideo = try c.decodeIfPresent(URL.self, forKey: .remoteVideo); media = try c.decodeIfPresent([String: Piece].self, forKey: .media)?.mapValues { Medium($0) } ?? [:]
  }
  public func encode(to encoder: any Encoder) throws {
    var c = encoder.container(keyedBy: CodingKeys.self)
    try c.encode(originalURL, forKey: .originalURL); try c.encode(url, forKey: .url); try c.encodeIfPresent(title, forKey: .title); try c.encodeIfPresent(remoteVideo, forKey: .remoteVideo)
    try c.encode(media.compactMapValues(\.loaded), forKey: .media)
  }
  public var localizedStringResource: LocalizedStringResource { LocalizedStringResource(stringLiteral: title ?? url.host ?? url.absoluteString) }
}
extension LinkMetadata: Transferable {
  /// As what the metadata is about, a link
  public static var transferRepresentation: some TransferRepresentation { ProxyRepresentation(exporting: \LinkMetadata.url, importing: { LinkMetadata(url: $0) }) }
}
