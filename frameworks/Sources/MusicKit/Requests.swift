@_spi(Simulator) import AudioToolbox
import Foundation
import FoundationAdditions
import FoundationNetworking

// Requests go to Apple Music's real API, with the developer token that the app's own MusicTokenProvider gives.
// The token that iOS makes by itself doesn't exist here.

/// Set SIM_MUSIC=authorized to see what the app does with access and a subscription, whose songs can't be heard. As the name of a folder with sound files,
/// it gives access to these as the user's library, without a subscription.
let isAllowed = SimulatorMusic.isAllowed

public struct MusicAuthorization {
  public enum Status: String, Codable, Hashable, Sendable, CustomStringConvertible { case notDetermined, denied, restricted, authorized; public var description: String { rawValue } }
  private static let answer = Locked(isAllowed ? Status.authorized : .notDetermined)
  public static var currentStatus: Status { answer.value }
  /// Nobody is asked: the answer is no, or yes with SIM_MUSIC.
  @discardableResult public static func request() async -> Status {
    if answer.value == .notDetermined { answer.value = .denied }
    return answer.value
  }
}
final class Locked<Value>: @unchecked Sendable {
  private let lock = NSLock()
  private var stored: Value
  init(_ value: Value) { stored = value }
  var value: Value { get { lock.withLock { stored } } set { lock.withLock { stored = newValue } } }
}

public struct MusicSubscription: Hashable, Sendable, CustomStringConvertible {
  public enum Error: String, Swift.Error, Codable, Hashable, Sendable { case unknown, permissionDenied, privacyAcknowledgementRequired }
  public let canPlayCatalogContent = SimulatorMusic.hasSubscription, canBecomeSubscriber = false, hasCloudLibraryEnabled = SimulatorMusic.hasSubscription
  public static var current: MusicSubscription { get async throws { MusicSubscription() } }
  public static var subscriptionUpdates: Updates { Updates() }
  public var description: String { "MusicSubscription(canPlayCatalogContent: \(canPlayCatalogContent), canBecomeSubscriber: \(canBecomeSubscriber), hasCloudLibraryEnabled: \(hasCloudLibraryEnabled))" }
  /// Says once what is true and then waits, because it never changes.
  public struct Updates: AsyncSequence, Sendable {
    public typealias Element = MusicSubscription
    public struct AsyncIterator: AsyncIteratorProtocol {
      private var base = AsyncStream<MusicSubscription> { $0.yield(MusicSubscription()) }.makeAsyncIterator()
      public mutating func next() async -> MusicSubscription? { await base.next() }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  }
}

public struct MusicTokenRequestOptions: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let ignoreCache = Self(rawValue: 1)
}
public enum MusicTokenRequestError: String, Error, Codable, Hashable, Sendable, CustomStringConvertible {
  case unknown, permissionDenied, privacyAcknowledgementRequired, developerTokenRequestFailed, userTokenRequestFailed, userTokenRevoked, userNotSignedIn
  public var description: String { rawValue }
}
public protocol MusicTokenProvider: AnyObject, Sendable {
  func developerToken(options: MusicTokenRequestOptions) async throws -> String
  func userToken(for developerToken: String, options: MusicTokenRequestOptions) async throws -> String
}
extension MusicTokenProvider {
  public func userToken(for developerToken: String, options: MusicTokenRequestOptions) async throws -> String { throw MusicTokenRequestError.userNotSignedIn }
}
open class MusicUserTokenProvider: @unchecked Sendable {
  public init() {}
  open func userToken(for developerToken: String, options: MusicTokenRequestOptions) async throws -> String { throw MusicTokenRequestError.userNotSignedIn }
}
public final class DefaultMusicTokenProvider: MusicUserTokenProvider, MusicTokenProvider, @unchecked Sendable {
  public func developerToken(options: MusicTokenRequestOptions) async throws -> String { throw MusicTokenRequestError.developerTokenRequestFailed }
}

public struct MusicDataRequest: Sendable {
  private static let provider = Locked<any MusicTokenProvider>(DefaultMusicTokenProvider())
  public static var tokenProvider: any MusicTokenProvider { get { provider.value } set { provider.value = newValue } }
  /// iOS asks the account. Here it is the region that the app runs in.
  public static var currentCountryCode: String { get async throws { Locale.current.region.flatMap { $0.identifier.count == 2 ? $0.identifier.lowercased() : nil } ?? "us" } }

  public var urlRequest: URLRequest
  public init(urlRequest: URLRequest) { self.urlRequest = urlRequest }
  public func response() async throws -> MusicDataResponse {
    var request = urlRequest
    // Never give the tokens to anyone but Apple.
    guard request.url?.scheme == "https", let host = request.url?.host, host == "music.apple.com" || host.hasSuffix(".music.apple.com") else { throw URLError(.unsupportedURL) }
    let provider = Self.tokenProvider, token = try await provider.developerToken(options: [])
    request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    do { request.setValue(try await provider.userToken(for: token, options: []), forHTTPHeaderField: "Music-User-Token") } catch {
      if request.url?.path.hasPrefix("/v1/me") == true { throw error }  // only the user's own things need it
    }
    let (data, response) = try await URLSession.shared.data(for: request), answer = MusicDataResponse(data: data, urlResponse: response as! HTTPURLResponse), status = answer.urlResponse.statusCode
    if !(200..<300).contains(status) { throw Error(answer, status) }
    return answer
  }

  public struct Error: Swift.Error, Sendable, CustomStringConvertible {
    public let status: Int, code: Int, title: String, detailText: String, id: String, originalResponse: MusicDataResponse
    init(_ response: MusicDataResponse, _ status: Int) {
      var first: _MusicJSON?
      if case .array(let errors)? = (try? JSONDecoder().decode(_MusicJSON.self, from: response.data))?["errors"] { first = errors.first }
      self.status = status; originalResponse = response
      code = first?["code"]?.string.flatMap { Int($0) } ?? status * 100
      title = first?["title"]?.string ?? HTTPURLResponse.localizedString(forStatusCode: status)
      detailText = first?["detail"]?.string ?? ""; id = first?["id"]?.string ?? ""
    }
    public var description: String { "MusicDataRequest.Error(status: \(status), code: \(code), title: \"\(title)\", detailText: \"\(detailText)\")" }
  }
}
public struct MusicDataResponse: @unchecked Sendable {
  public let data: Data, urlResponse: HTTPURLResponse
  public func hash(into hasher: inout Hasher) { hasher.combine(data) }
}
extension MusicDataResponse: Hashable { public static func == (a: Self, b: Self) -> Bool { a.data == b.data } }

func fetch(_ path: String, _ query: [String: String]) async throws -> _MusicJSON {
  var parts = URLComponents(string: "https://api.music.apple.com" + path)!
  parts.queryItems = query.isEmpty ? nil : query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
  return try JSONDecoder().decode(_MusicJSON.self, from: try await MusicDataRequest(urlRequest: URLRequest(url: parts.url!)).response().data)
}

// MARK: Properties to ask for

enum PropertyPlace { case relationship, view, `extension` }
public class PartialMusicProperty<Root>: Hashable, CustomStringConvertible, @unchecked Sendable {
  let name: String, place: PropertyPlace
  init(_ name: String, _ place: PropertyPlace) { self.name = name; self.place = place }
  /// A curator and a radio show have the same name, so what they lead to counts too.
  public static func == (a: PartialMusicProperty, b: PartialMusicProperty) -> Bool { type(of: a) == type(of: b) && a.name == b.name && a.place == b.place }
  public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(type(of: self))); hasher.combine(name) }
  public var description: String { "\(Root.self).\(name)" }
}
public class PartialMusicAsyncProperty<Root>: PartialMusicProperty<Root>, @unchecked Sendable {}
public final class MusicRelationshipProperty<Root, RelatedMusicItemType>: PartialMusicAsyncProperty<Root>, @unchecked Sendable {}
public final class MusicExtendedAttributeProperty<Root, Value>: PartialMusicAsyncProperty<Root>, @unchecked Sendable {}
private func query<Root>(_ properties: [PartialMusicAsyncProperty<Root>]) -> [String: String] {
  var out: [String: String] = [:]
  for (key, place) in [("include", PropertyPlace.relationship), ("views", .view), ("extend", .extension)] {
    let names = properties.filter { $0.place == place }.map(\.name)
    if !names.isEmpty { out[key] = names.joined(separator: ",") }
  }
  return out
}

public enum MusicPropertySource: Hashable, Sendable { case catalog, library }
public protocol MusicPropertyContainer: Sendable {
  func with(_ properties: [PartialMusicAsyncProperty<Self>]) async throws -> Self
}
extension MusicPropertyContainer {
  public func with(_ properties: PartialMusicAsyncProperty<Self>...) async throws -> Self { try await with(properties) }
  public func with(_ properties: [PartialMusicAsyncProperty<Self>], preferredSource: MusicPropertySource) async throws -> Self { try await with(properties) }
}
extension MusicPropertyContainer where Self: _MusicResource {
  public func with(_ properties: [PartialMusicAsyncProperty<Self>]) async throws -> Self {
    let type = _json["type"]?.string ?? Self._types[0], isLibrary = type.hasPrefix("library-")
    if let own = Shelf.shared.whole(_json) { return Self(_json: own) }
    let base = isLibrary ? "/v1/me/library/\(type.dropFirst(8))" : "/v1/catalog/\(try await MusicDataRequest.currentCountryCode)/\(type)"
    let answer = try await fetch("\(base)/\(id)", query(properties))
    guard case .array(let items)? = answer["data"], let item = items.first else { return self }
    return Self(_json: Self.merge(_json, item))
  }
  /// The answer wins, but what only this item knows stays.
  static func merge(_ old: _MusicJSON, _ new: _MusicJSON) -> _MusicJSON {
    guard case .object(var all) = old, case .object(let more) = new else { return new }
    for (key, value) in more { all[key] = ["attributes", "relationships", "views"].contains(key) ? all[key].map { merge($0, value) } ?? value : value }
    return .object(all)
  }
}

// MARK: The catalog

/// What an item can be looked up by.
public protocol MusicCatalogResourceRequestable { associatedtype FilterableProperties }
public struct _MusicIDFilter: Sendable { public let id: MusicItemID }
public struct _MusicSongFilter: Sendable { public let id: MusicItemID, isrc: String }
public struct _MusicAlbumFilter: Sendable { public let id: MusicItemID, upc: String }
extension Song: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicSongFilter }
extension Album: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicAlbumFilter }
extension Artist: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension Playlist: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension MusicVideo: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicSongFilter }
extension Genre: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension Station: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension RecordLabel: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension Curator: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }

/// `findEquivalents` gives the same music as the user's country has it.
public struct MusicCatalogResourceRequestOption: Hashable, Sendable { let name: String; public static let findEquivalents = Self(name: "equivalents") }
public struct MusicCatalogResourceRequest<MusicItemType: _MusicResource & MusicCatalogResourceRequestable>: Sendable {
  public var limit: Int?
  nonisolated(unsafe) public var properties: [PartialMusicAsyncProperty<MusicItemType>] = []
  public var options: [MusicCatalogResourceRequestOption] = []
  private let key: String?, values: [String]
  /// The first items of the catalog, for kinds that have such a list.
  public init() { key = nil; values = [] }
  public init<Value: Hashable>(matching keyPath: KeyPath<MusicItemType.FilterableProperties, Value>, equalTo value: Value) { self.init(matching: keyPath, memberOf: [value]) }
  public init<Value: Hashable>(matching keyPath: KeyPath<MusicItemType.FilterableProperties, Value>, memberOf values: [Value]) {
    key = Value.self == MusicItemID.self ? "ids" : (keyPath as AnyKeyPath) == (\_MusicAlbumFilter.upc as AnyKeyPath) ? "filter[upc]" : "filter[isrc]"
    self.values = values.map { "\($0)" }
  }
  public func response() async throws -> MusicCatalogResourceResponse<MusicItemType> {
    var asked = query(properties)
    if let key { asked[options.contains(.findEquivalents) && key == "ids" ? "filter[equivalents]" : key] = values.joined(separator: ",") }
    if let limit { asked["limit"] = "\(limit)" }
    let answer = try await fetch("/v1/catalog/\(try await MusicDataRequest.currentCountryCode)/\(MusicItemType._types[0])", asked)
    return MusicCatalogResourceResponse(items: MusicItemCollection(answer) ?? [])
  }
}
public struct MusicCatalogResourceResponse<MusicItemType: MusicItem>: Sendable { public let items: MusicItemCollection<MusicItemType> }

public protocol MusicCatalogSearchable: MusicItem { static var _types: [String] { get } }
extension Song: MusicCatalogSearchable {}
extension Album: MusicCatalogSearchable {}
extension Artist: MusicCatalogSearchable {}
extension Playlist: MusicCatalogSearchable {}
extension MusicVideo: MusicCatalogSearchable {}
extension Station: MusicCatalogSearchable {}
extension RecordLabel: MusicCatalogSearchable {}
extension Curator: MusicCatalogSearchable {}
public struct MusicCatalogSearchRequest: Sendable {
  public let term: String, types: [any MusicCatalogSearchable.Type]
  public var limit: Int?, offset: Int?, includeTopResults = false
  public init(term: String, types: [any MusicCatalogSearchable.Type]) { self.term = term; self.types = types }
  public func response() async throws -> MusicCatalogSearchResponse {
    var asked = ["term": term, "types": types.map { $0._types[0] }.joined(separator: ",")]
    if let limit { asked["limit"] = "\(limit)" }
    if let offset { asked["offset"] = "\(offset)" }
    if includeTopResults { asked["with"] = "topResults" }
    return MusicCatalogSearchResponse(results: try await fetch("/v1/catalog/\(try await MusicDataRequest.currentCountryCode)/search", asked)["results"])
  }
}
public struct MusicCatalogSearchResponse: Hashable, Sendable {
  let results: _MusicJSON?
  private func items<Item: _MusicResource>() -> MusicItemCollection<Item> { results?[Item._types[0]].flatMap { MusicItemCollection($0) } ?? [] }
  public var songs: MusicItemCollection<Song> { items() }
  public var albums: MusicItemCollection<Album> { items() }
  public var artists: MusicItemCollection<Artist> { items() }
  public var playlists: MusicItemCollection<Playlist> { items() }
  public var musicVideos: MusicItemCollection<MusicVideo> { items() }
  public var stations: MusicItemCollection<Station> { items() }
  public var recordLabels: MusicItemCollection<RecordLabel> { items() }
  public var curators: MusicItemCollection<Curator> { items() }
}

// MARK: The library

public protocol MusicLibraryRequestable: MusicItem {
  associatedtype LibraryFilter = Self
  associatedtype LibrarySortableProperties = Self
}
extension Song: MusicLibraryRequestable {}
extension Album: MusicLibraryRequestable {}
extension Artist: MusicLibraryRequestable {}
extension Playlist: MusicLibraryRequestable {}
extension MusicVideo: MusicLibraryRequestable {}
extension Genre: MusicLibraryRequestable {}
extension Track: MusicLibraryRequestable {}
public struct MusicLibraryRequest<MusicItemType: MusicLibraryRequestable>: Sendable {
  public var limit = 0, offset = 0, includeOnlyDownloadedContent = false
  var choice = Choice<MusicItemType>()
  public init() {}
  public mutating func filter<Value: Equatable>(matching keyPath: KeyPath<MusicItemType.LibraryFilter, Value>, equalTo value: Value) { choice.keep(keyPath) { $0 == value } }
  public mutating func filter<Value: Hashable>(matching keyPath: KeyPath<MusicItemType.LibraryFilter, Value>, memberOf values: [Value]) { choice.keep(keyPath) { values.contains($0) } }
  public mutating func filter(matching keyPath: KeyPath<MusicItemType.LibraryFilter, String>, contains value: String) { choice.keep(keyPath) { $0.localizedCaseInsensitiveContains(value) } }
  public mutating func filter(matching keyPath: KeyPath<MusicItemType.LibraryFilter, String?>, contains value: String) { choice.keep(keyPath) { $0?.localizedCaseInsensitiveContains(value) ?? false } }
  public mutating func filter(text: String) { choice.keep { Shelf.matches($0, text) } }
  public mutating func sort<Value>(by keyPath: KeyPath<MusicItemType.LibrarySortableProperties, Value>, ascending: Bool) { choice.sort(keyPath, ascending) }
  public func response() async throws -> MusicLibraryResponse<MusicItemType> {
    guard MusicAuthorization.currentStatus == .authorized else { throw MusicLibrary.Error.permissionDenied }
    let all = choice.apply(Shelf.shared.items(MusicItemType.self)).dropFirst(offset); return MusicLibraryResponse(items: MusicItemCollection(limit > 0 ? all.prefix(limit) : all))
  }
}
public struct MusicLibraryResponse<MusicItemType: MusicItem>: Sendable { public let items: MusicItemCollection<MusicItemType> }

public protocol MusicLibraryAddable: MusicItem {}
extension Song: MusicLibraryAddable {}
extension Album: MusicLibraryAddable {}
extension Playlist: MusicLibraryAddable {}
extension MusicVideo: MusicLibraryAddable {}
extension Track: MusicLibraryAddable {}
/// Can't be changed, because there is no account behind it.
public final class MusicLibrary: Sendable {
  public enum Error: String, Swift.Error, Hashable, Sendable { case unknown, permissionDenied, itemAlreadyAdded, unableToAddItem, itemNotEditable }
  public static let shared = MusicLibrary()
  private var refusal: Error { MusicAuthorization.currentStatus == .authorized ? .unableToAddItem : .permissionDenied }
  public func add(_ item: some MusicLibraryAddable) async throws { throw refusal }
  @discardableResult public func add(_ item: some MusicPlaylistAddable, to playlist: Playlist) async throws -> Playlist { throw refusal }
  @discardableResult public func createPlaylist(name: String, description: String? = nil, authorDisplayName: String? = nil) async throws -> Playlist { throw refusal }
  @discardableResult public func createPlaylist<Item: MusicPlaylistAddable>(name: String, description: String? = nil, authorDisplayName: String? = nil, items: some Sequence<Item>) async throws -> Playlist { throw refusal }
}
