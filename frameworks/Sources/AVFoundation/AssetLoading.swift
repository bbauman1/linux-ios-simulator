import CoreMedia
import Foundation

// Asking a film or song for its parts, at once or when it is read

extension AVAsset {
  public convenience init(URL url: URL) { self.init(url: url) }
  private func later<T>(_ handler: @escaping (T?, (any Error)?) -> Void, _ value: @escaping () -> T?) {
    nonisolated(unsafe) let handler = handler, value = value
    DispatchQueue.global().async { do { try self._readable(); handler(value(), nil) } catch { handler(nil, error) } }
  }
  private func _readable() throws { if !isReadable { throw AVError(.fileFormatNotRecognized) } }
  public func loadTrack(withTrackID id: CMPersistentTrackID, completionHandler: @escaping (AVAssetTrack?, (any Error)?) -> Void) { later(completionHandler) { self.track(withTrackID: id) } }
  public func loadTracks(withMediaCharacteristic c: AVMediaCharacteristic, completionHandler: @escaping ([AVAssetTrack]?, (any Error)?) -> Void) { later(completionHandler) { self.tracks(withMediaCharacteristic: c) } }

  /// The format that tags have in this kind of file
  private var tagFormat: AVMetadataFormat {
    switch (self as? AVURLAsset)?.url.pathExtension.lowercased() { case "mp3", "wav", "aif", "aiff", "aac": .id3Metadata; case "mov", "qt": .quickTimeMetadata; default: .iTunesMetadata }
  }
  public var availableMetadataFormats: [AVMetadataFormat] { metadata.isEmpty ? [] : [tagFormat] }
  public func metadata(forFormat format: AVMetadataFormat) -> [AVMetadataItem] { format == tagFormat ? metadata : [] }
  public func loadMetadata(for format: AVMetadataFormat) async throws -> [AVMetadataItem] { try await _ready(); return metadata(forFormat: format) }
  public func loadMetadata(for format: AVMetadataFormat, completionHandler: @escaping ([AVMetadataItem]?, (any Error)?) -> Void) { later(completionHandler) { self.metadata(forFormat: format) } }

  /// Our reader takes no choices of language or subtitles, and no chapters, from a file.
  public func mediaSelectionGroup(forMediaCharacteristic characteristic: AVMediaCharacteristic) -> AVMediaSelectionGroup? { nil }
  public func loadMediaSelectionGroup(for characteristic: AVMediaCharacteristic) async throws -> AVMediaSelectionGroup? { try await _ready(); return nil }
  public func loadMediaSelectionGroup(for characteristic: AVMediaCharacteristic, completionHandler: @escaping (AVMediaSelectionGroup?, (any Error)?) -> Void) { later(completionHandler) { nil } }
  public func chapterMetadataGroups(withTitleLocale locale: Locale, containingItemsWithCommonKeys keys: [AVMetadataKey]? = nil) -> [AVTimedMetadataGroup] { [] }
  public func chapterMetadataGroups(bestMatchingPreferredLanguages languages: [String]) -> [AVTimedMetadataGroup] { [] }
  public func loadChapterMetadataGroups(withTitleLocale locale: Locale, containingItemsWithCommonKeys keys: [AVMetadataKey] = []) async throws -> [AVTimedMetadataGroup] { try await _ready(); return [] }
  public func loadChapterMetadataGroups(bestMatchingPreferredLanguages languages: [String]) async throws -> [AVTimedMetadataGroup] { try await _ready(); return [] }
  public func loadChapterMetadataGroups(bestMatchingPreferredLanguages languages: [String], completionHandler: @escaping ([AVTimedMetadataGroup]?, (any Error)?) -> Void) { later(completionHandler) { [] } }

  private var freeTrackID: CMPersistentTrackID { (tracks.map(\.trackID).max() ?? 0) + 1 }
  public func findUnusedTrackID() async throws -> CMPersistentTrackID { try await _ready(); return freeTrackID }
  public func findUnusedTrackID(completionHandler: @escaping (CMPersistentTrackID, (any Error)?) -> Void) { later({ completionHandler($0 ?? kCMPersistentTrackID_Invalid, $1) }) { self.freeTrackID } }
}
