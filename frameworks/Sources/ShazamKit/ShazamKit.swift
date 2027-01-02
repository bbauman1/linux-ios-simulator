// The names of Apple's ShazamKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ShazamKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SHSession: NSObject, @unchecked Sendable {
  open weak var delegate: (any SHSessionDelegate)? = nil
  private var _catalog: SHCatalog?; open var catalog: SHCatalog { get { if let it = _catalog { return it }; let it: SHCatalog = SHCatalog(); _catalog = it; return it } set { _catalog = newValue } }
  private var _results: SHSession.Results?; open var results: SHSession.Results { get { if let it = _results { return it }; let it: SHSession.Results = SHSession.Results(); _results = it; return it } set { _results = newValue } }
  public convenience init(catalog: SHCatalog) { self.init(); self.catalog = catalog }
  open func match(_ a: SHSignature) { DispatchQueue.main.async { [weak self] in if let self { delegate?.session(self, didNotFindMatchFor: a, error: _unavailable()) } } }
  open func matchStreamingBuffer(_ a: AVAudioPCMBuffer, at: AVAudioTime? = nil) {  }
  open func result(from: SHSignature) async -> SHSession.Result { .error(_unavailable(), from) }
}
extension SHSession { public struct Results: AsyncSequence, @unchecked Sendable {
  public typealias Element = SHSession.Result
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> SHSession.Result? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension SHSession { public enum Result: Sendable {
  case match(SHMatch)
  case noMatch(SHSignature)
  case error(any Error, SHSignature)
} }
open class SHManagedSession: NSObject, @unchecked Sendable {
  open var state: SHManagedSession.State = .idle
  private var _results: SHSession.Results?; open var results: SHSession.Results { get { if let it = _results { return it }; let it: SHSession.Results = SHSession.Results(); _results = it; return it } set { _results = newValue } }
  public convenience init(catalog: SHCatalog) { self.init() }
  open func result() async -> SHSession.Result { _missing("result") }
  open func cancel() {  }
  open func prepare() async {  }
}
extension SHManagedSession { public enum State: Sendable {
  case idle
  case matching
  case prerecording
} }
public protocol SHSessionDelegate: NSObjectProtocol {
  func session(_ a: SHSession, didFind: SHMatch)
  func session(_ a: SHSession, didNotFindMatchFor: SHSignature, error: (any Error)?)
}
extension SHSessionDelegate {
  public func session(_ a: SHSession, didFind: SHMatch) {  }
  public func session(_ a: SHSession, didNotFindMatchFor: SHSignature, error: (any Error)?) {  }
}
open class SHMatch: NSObject, @unchecked Sendable {
  open var mediaItems: [SHMatchedMediaItem] = []
  private var _querySignature: SHSignature?; open var querySignature: SHSignature { get { if let it = _querySignature { return it }; let it: SHSignature = SHSignature(); _querySignature = it; return it } set { _querySignature = newValue } }
}
open class SHMatchedMediaItem: SHMediaItem, @unchecked Sendable {
  open var matchOffset: TimeInterval = 0
  open var predictedCurrentMatchOffset: TimeInterval = 0
  open var frequencySkew: Float = 0
  open var confidence: Float = 0
}
open class SHMediaItem: NSObject, @unchecked Sendable, Identifiable {
  open var timeRanges: [Range<TimeInterval>] = []
  open var frequencySkewRanges: [Range<Float>] = []
  open var title: String? = nil
  open var subtitle: String? = nil
  open var artist: String? = nil
  open var artworkURL: URL? = nil
  open var videoURL: URL? = nil
  open var genres: [String] = []
  open var explicitContent: Bool = false
  open var creationDate: Date? = nil
  open var isrc: String? = nil
  open var id: UUID = UUID()
  open var appleMusicURL: URL? = nil
  open var appleMusicID: String? = nil
  open var webURL: URL? = nil
  open var shazamID: String? = nil
  public convenience init(properties: [SHMediaItemProperty : Any]) { self.init() }
  public static func fetch(shazamID: String, completionHandler: @escaping (SHMediaItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func fetch(shazamID: String) async throws -> SHMediaItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SHMediaItem, any Error>) in fetch(shazamID: shazamID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public struct SHMediaItemProperty: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let title = SHMediaItemProperty(rawValue: "sh_title")
  public static let subtitle = SHMediaItemProperty(rawValue: "sh_subtitle")
  public static let artist = SHMediaItemProperty(rawValue: "sh_artist")
  public static let artworkURL = SHMediaItemProperty(rawValue: "sh_artworkURL")
  public static let videoURL = SHMediaItemProperty(rawValue: "sh_videoURL")
  public static let genres = SHMediaItemProperty(rawValue: "sh_genres")
  public static let explicitContent = SHMediaItemProperty(rawValue: "sh_explicitContent")
  public static let ISRC = SHMediaItemProperty(rawValue: "sh_isrc")
  public static let frequencySkewRanges = SHMediaItemProperty(rawValue: "sh_frequencySkewRanges_Swift")
  public static let creationDate = SHMediaItemProperty(rawValue: "sh_creationDate")
  public static let timeRanges = SHMediaItemProperty(rawValue: "sh_timeRanges_Swift")
  public static let appleMusicURL = SHMediaItemProperty(rawValue: "sh_appleMusicURL")
  public static let appleMusicID = SHMediaItemProperty(rawValue: "sh_appleMusicID")
  public static let webURL = SHMediaItemProperty(rawValue: "sh_webURL")
  public static let shazamID = SHMediaItemProperty(rawValue: "sh_shazamID")
  public static let matchOffset = SHMediaItemProperty(rawValue: "sh_matchOffset")
  public static let frequencySkew = SHMediaItemProperty(rawValue: "sh_frequencySkew")
  public static let confidence = SHMediaItemProperty(rawValue: "sh_confidence")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class SHSignature: NSObject, @unchecked Sendable {
  open var dataRepresentation: Data = Data()
  open var duration: TimeInterval = 0
  public convenience init(dataRepresentation: Data) throws { self.init(); self.dataRepresentation = dataRepresentation }
  open func slices(from: TimeInterval, duration: TimeInterval, stride: TimeInterval? = nil) throws -> SHSignature.Slices { throw _unavailable() }
}
extension SHSignature { public struct Slices: @unchecked Sendable {
  init() {}
} }
extension SHSignature.Slices { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class SHSignatureGenerator: NSObject, @unchecked Sendable {
  open func append(_ a: AVAudioPCMBuffer, at: AVAudioTime? = nil) throws { throw _unavailable() }
  open func signature() -> SHSignature { SHSignature() }
  public static func generateSignature(from: AVAsset, completionHandler: @escaping (SHSignature?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func generateSignature(from: AVAsset) async throws -> SHSignature { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SHSignature, any Error>) in generateSignature(from: from, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class SHCustomCatalog: SHCatalog, @unchecked Sendable {
  open var dataRepresentation: Data = Data()
  public convenience init(dataRepresentation: Data) throws { self.init(); self.dataRepresentation = dataRepresentation }
  open func addReferenceSignature(_ a: SHSignature, representing: [SHMediaItem]) throws { throw _unavailable() }
  open func add(from: URL) throws { throw _unavailable() }
  open func write(to: URL) throws { throw _unavailable() }
}
open class SHCatalog: NSObject, @unchecked Sendable {
  open var maximumQuerySignatureDuration: TimeInterval = 0
  open var minimumQuerySignatureDuration: TimeInterval = 0
}
open class SHLibrary: NSObject, @unchecked Sendable {
  public static let `default`: SHLibrary = SHLibrary()
  open var items: [SHMediaItem] = []
  open func addItems(_ a: [SHMediaItem]) async throws { throw _unavailable() }
  open func removeItems(_ a: [SHMediaItem]) async throws { throw _unavailable() }
}
open class SHMediaLibrary: NSObject, @unchecked Sendable {
  public static let `default`: SHMediaLibrary = SHMediaLibrary()
  open func add(_ a: [SHMediaItem], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func add(_ a: [SHMediaItem]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in add(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public struct SHError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.ShazamKit" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var matchAttemptFailed: SHError.Code { .matchAttemptFailed }
  public static var signatureInvalid: SHError.Code { .signatureInvalid }
  public static var signatureDurationInvalid: SHError.Code { .signatureDurationInvalid }
  public static var invalidAudioFormat: SHError.Code { .invalidAudioFormat }
  public static var internalError: SHError.Code { .internalError }
  public static var audioDiscontinuity: SHError.Code { .audioDiscontinuity }
  public static var customCatalogInvalidURL: SHError.Code { .customCatalogInvalidURL }
  public static var customCatalogInvalid: SHError.Code { .customCatalogInvalid }
  public static var mediaItemFetchFailed: SHError.Code { .mediaItemFetchFailed }
  public static var mediaLibrarySyncFailed: SHError.Code { .mediaLibrarySyncFailed }
}
extension SHError { public enum Code: Int, Sendable {
  /// `catch SHError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SHError)?.code == code }
  case matchAttemptFailed
  case signatureInvalid
  case signatureDurationInvalid
  case invalidAudioFormat
  case audioDiscontinuity
  case customCatalogInvalidURL
  case customCatalogInvalid
  case mediaItemFetchFailed
  case mediaLibrarySyncFailed
  case internalError
} }
public let SHErrorDomain: String = "com.apple.ShazamKit"
