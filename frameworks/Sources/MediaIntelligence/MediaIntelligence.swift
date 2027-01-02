// The names of Apple's MediaIntelligence, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreMedia

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaIntelligence: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class FaceGroupAnalyzer: NSObject, @unchecked Sendable {
  open var workingDirectory: URL = URL(fileURLWithPath: "/")
  open var state: FaceGroupAnalyzer.State = .ready
  public var allFaces: some AsyncSequence<FaceGroupAnalyzer.Face, any Error> { AsyncThrowingStream<FaceGroupAnalyzer.Face, any Error> { $0.finish() } }
  public var allFacesByEntityID: some AsyncSequence<(entityID: FaceGroupAnalyzer.Entity.ID, faces: Array<FaceGroupAnalyzer.Face>), any Error> { AsyncThrowingStream<(entityID: FaceGroupAnalyzer.Entity.ID, faces: Array<FaceGroupAnalyzer.Face>), any Error> { $0.finish() } }
  public var allEntities: some AsyncSequence<FaceGroupAnalyzer.Entity, any Error> { AsyncThrowingStream<FaceGroupAnalyzer.Entity, any Error> { $0.finish() } }
  public var allAssetIDs: some AsyncSequence<MediaIntelligenceImageAsset.ID, any Error> { AsyncThrowingStream<MediaIntelligenceImageAsset.ID, any Error> { $0.finish() } }
  public var allAssetIDsByEntityID: some AsyncSequence<(entityID: FaceGroupAnalyzer.Entity.ID, assetIDs: Array<MediaIntelligenceImageAsset.ID>), any Error> { AsyncThrowingStream<(entityID: FaceGroupAnalyzer.Entity.ID, assetIDs: Array<MediaIntelligenceImageAsset.ID>), any Error> { $0.finish() } }
  public convenience init(workingDirectory: URL) throws { self.init(); self.workingDirectory = workingDirectory }
  open func deleteAssets(_ a: [MediaIntelligenceImageAsset.ID]) async throws { throw _unavailable() }
  open func deleteAllAssets() async throws { throw _unavailable() }
  public static func purge(workingDirectory: URL) async throws { throw _unavailable() }
}
extension FaceGroupAnalyzer { public enum State: String, Sendable, Codable {
  case ready
  case stale
  case updating
} }
extension FaceGroupAnalyzer { public struct Face: @unchecked Sendable {
  public var id: UUID = UUID()
  public var entityID: FaceGroupAnalyzer.Entity.ID? = nil
  private var _assetID: MediaIntelligenceImageAsset.ID?; public var assetID: MediaIntelligenceImageAsset.ID { get { _assetID ?? MediaIntelligenceImageAsset.ID() } set { _assetID = newValue } }
  public var bounds: CGRect = .zero
  init() {}
} }
extension FaceGroupAnalyzer.Face { public struct ID: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension FaceGroupAnalyzer { public struct Entity: @unchecked Sendable {
  public var id: UUID = UUID()
  init() {}
} }
extension FaceGroupAnalyzer.Entity { public struct ID: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
public struct MediaIntelligenceImageAsset: @unchecked Sendable {
  public var id: UUID = UUID()
  private var _kind: MediaIntelligenceImageAsset.Kind?; public var kind: MediaIntelligenceImageAsset.Kind { get { _kind ?? _missing() } set { _kind = newValue } }
  public init(id: MediaIntelligenceImageAsset.ID, kind: MediaIntelligenceImageAsset.Kind) { self.kind = kind }
  init() {}
}
extension MediaIntelligenceImageAsset { public struct ID: @unchecked Sendable, Codable {
  public init(_ a: String) {  }
  init() {}
} }
extension MediaIntelligenceImageAsset { public enum Kind: Sendable {
  case url(URL)
} }
open class VideoAnalyzer: NSObject, @unchecked Sendable {
  public static let shared: VideoAnalyzer = VideoAnalyzer()
}
extension VideoAnalyzer { public protocol Request {
  associatedtype Result
} }
extension VideoAnalyzer { public protocol Result {
} }
public struct MediaIntelligenceVideoAsset: @unchecked Sendable {
  public var id: UUID = UUID()
  private var _kind: MediaIntelligenceVideoAsset.Kind?; public var kind: MediaIntelligenceVideoAsset.Kind { get { _kind ?? _missing() } set { _kind = newValue } }
  public init(id: MediaIntelligenceVideoAsset.ID, kind: MediaIntelligenceVideoAsset.Kind) { self.kind = kind }
  init() {}
}
extension MediaIntelligenceVideoAsset { public struct ID: @unchecked Sendable, Codable {
  public init(_ a: String) {  }
  init() {}
} }
extension MediaIntelligenceVideoAsset { public enum Kind: Sendable {
  case url(URL)
} }
open class HighlightAnalysisRequest: NSObject, @unchecked Sendable {
}
extension HighlightAnalysisRequest { public struct Result: @unchecked Sendable {
  public var highlights: [CMTimeRange] = []
  public var levels: [(timeRange: CMTimeRange, level: Float)] = []
  init() {}
} }
open class KeyFrameAnalysisRequest: NSObject, @unchecked Sendable {
}
extension KeyFrameAnalysisRequest { public struct Result: @unchecked Sendable {
  public var timestamp: CMTime = .invalid
  init() {}
} }
public enum MediaIntelligenceError: Swift.Error, Sendable, LocalizedError {
  case faceGroupProcessing
  case mediaProcessing
  case resultFetching
  case workingDirectory
}
