import CoreGraphics
import Foundation
import FoundationAdditions
import FoundationNetworking

// Items keep the JSON that Apple Music's API sends and read their properties from it, so what goes in comes out again unchanged.

public enum _MusicJSON: Codable, Hashable, Sendable {
  case null, bool(Bool), number(Double), string(String), array([_MusicJSON]), object([String: _MusicJSON])
  public init(from decoder: any Decoder) throws {
    let box = try decoder.singleValueContainer()
    if box.decodeNil() { self = .null } else if let value = try? box.decode(Bool.self) { self = .bool(value) } else if let value = try? box.decode(Double.self) { self = .number(value) }
    else if let value = try? box.decode(String.self) { self = .string(value) } else if let value = try? box.decode([Self].self) { self = .array(value) }
    else { self = .object(try box.decode([String: Self].self)) }
  }
  public func encode(to encoder: any Encoder) throws {
    var box = encoder.singleValueContainer()
    switch self {
    case .null: try box.encodeNil()
    case .bool(let value): try box.encode(value)
    case .number(let value): if let whole = Int(exactly: value) { try box.encode(whole) } else { try box.encode(value) }
    case .string(let value): try box.encode(value)
    case .array(let value): try box.encode(value)
    case .object(let value): try box.encode(value)
    }
  }
  subscript(key: String) -> Self? {
    guard case .object(let values) = self, let value = values[key], value != .null else { return nil }
    return value
  }
  var string: String? { if case .string(let value) = self { value } else { nil } }
  var double: Double? { if case .number(let value) = self { value } else { nil } }
  var int: Int? { double.flatMap { Int(exactly: $0) } }
  var bool: Bool? { if case .bool(let value) = self { value } else { nil } }
  var strings: [String]? { if case .array(let values) = self { values.compactMap(\.string) } else { nil } }
  var url: URL? { string.flatMap { URL(string: $0) } }
  /// A day, a month, a year or a moment.
  var date: Date? {
    guard let string else { return nil }
    if string.contains("T") { return try? Date(string, strategy: string.contains(".") ? Date.ISO8601FormatStyle(includingFractionalSeconds: true) : .iso8601) }
    let parts = string.split(separator: "-").map { Int($0) }
    guard (1...3).contains(parts.count), !parts.contains(nil) else { return nil }
    var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar.date(from: DateComponents(year: parts[0], month: parts.count > 1 ? parts[1] : 1, day: parts.count > 2 ? parts[2] : 1))
  }
}

/// A part of an item that is nothing but its JSON.
public protocol _MusicValue: Codable, Hashable, Sendable {
  var _json: _MusicJSON { get }
  init(_json: _MusicJSON)
}
extension _MusicValue {
  public init(from decoder: any Decoder) throws { self.init(_json: try _MusicJSON(from: decoder)) }
  public func encode(to encoder: any Encoder) throws { try _json.encode(to: encoder) }
}

public struct MusicItemID: RawRepresentable, Codable, Hashable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public init(stringLiteral value: String) { rawValue = value }
  public init(from decoder: any Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.singleValueContainer(); try box.encode(rawValue) }
  public var description: String { rawValue }
}
public protocol MusicItem: Sendable { var id: MusicItemID { get } }

/// `{id, type, href, attributes, relationships, views}`
public protocol _MusicResource: MusicItem, _MusicValue, Identifiable, CustomStringConvertible, CustomDebugStringConvertible {
  static var _types: [String] { get }
}
extension _MusicResource {
  public var id: MusicItemID { MusicItemID(_json["id"]?.string ?? "") }
  public init(from decoder: any Decoder) throws {
    let json = try _MusicJSON(from: decoder)
    guard json["id"]?.string != nil else { throw DecodingError.keyNotFound(_Key(stringValue: "id"), .init(codingPath: decoder.codingPath, debugDescription: "An item needs an id.")) }
    if let type = json["type"]?.string, !Self._types.contains(type) {
      throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Expected \(Self._types[0]), found \(type)."))
    }
    self.init(_json: json)
  }
  /// As on iOS, two items are the same when their ids are.
  public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  public func hash(into hasher: inout Hasher) { hasher.combine(id) }
  subscript(attribute: String) -> _MusicJSON? { _json["attributes"]?[attribute] }
  func value<Value: _MusicValue>(_ attribute: String) -> Value? { self[attribute].map(Value.init(_json:)) }
  func related<Item: MusicItem & Decodable>(_ name: String, view: Bool = false) -> MusicItemCollection<Item>? { _json[view ? "views" : "relationships"]?[name].flatMap { MusicItemCollection($0) } }
  public var description: String { "\(Self.self)(id: \"\(id)\"\((self["name"] ?? self["title"])?.string.map { ", \(self["name"] == nil ? "title" : "name"): \"\($0)\"" } ?? ""))" }
  public var debugDescription: String { description }
}
struct _Key: CodingKey {
  let stringValue: String, intValue: Int? = nil
  init(stringValue: String) { self.stringValue = stringValue }
  init?(intValue: Int) { nil }
}

public struct Artwork: _MusicValue, CustomStringConvertible {
  public enum CropStyle: String, Sendable { case none = "bb" }
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
  public var maximumWidth: Int { _json["width"]?.int ?? 0 }
  public var maximumHeight: Int { _json["height"]?.int ?? 0 }
  public var alternateText: String? { _json["alternateText"]?.string }
  public var backgroundColor: CGColor? { color("bgColor") }
  public var primaryTextColor: CGColor? { color("textColor1") }
  public var secondaryTextColor: CGColor? { color("textColor2") }
  public var tertiaryTextColor: CGColor? { color("textColor3") }
  public var quaternaryTextColor: CGColor? { color("textColor4") }
  /// The API sends an address with places for the size in it.
  public func url(width: Int, height: Int) -> URL? {
    _json["url"]?.string.flatMap { URL(string: $0.replacingOccurrences(of: "{w}", with: "\(width)").replacingOccurrences(of: "{h}", with: "\(height)").replacingOccurrences(of: "{c}", with: "bb").replacingOccurrences(of: "{f}", with: "jpg")) }
  }
  private func color(_ key: String) -> CGColor? {
    guard let text = _json[key]?.string, text.count == 6, let hex = UInt32(text, radix: 16) else { return nil }
    return CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
  }
  public var description: String { "Artwork(\(maximumWidth)x\(maximumHeight))" }
}
public struct EditorialNotes: _MusicValue {
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
  public var short: String? { _json["short"]?.string }
  public var standard: String? { _json["standard"]?.string }
  public var name: String? { _json["name"]?.string }
  public var tagline: String? { _json["tagline"]?.string }
}
public struct PlayParameters: _MusicValue {
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
}
public struct PreviewAsset: _MusicValue {
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
  public var url: URL? { _json["url"]?.url }
  public var hlsURL: URL? { _json["hlsUrl"]?.url }
  public var artwork: Artwork? { _json["artwork"].map(Artwork.init(_json:)) }
}
public enum ContentRating: String, Codable, Hashable, Sendable { case clean, explicit }
public enum AudioVariant: String, Codable, Hashable, Sendable, CaseIterable {
  case dolbyAtmos = "dolby-atmos", dolbyAudio = "dolby-audio", highResolutionLossless = "hi-res-lossless", lossless, lossyStereo = "lossy-stereo", spatialAudio = "spatial"
}

/// A page of items; more may be waiting on the server.
public struct MusicItemCollection<MusicItemType: MusicItem>: Sendable, RandomAccessCollection, ExpressibleByArrayLiteral {
  private var items: [MusicItemType]
  public private(set) var title: String?
  var next: String?
  public init(arrayLiteral elements: MusicItemType...) { items = elements }
  public init() { items = [] }
  public init(_ items: some Sequence<MusicItemType>) { self.items = Array(items) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { items.count }
  public subscript(position: Int) -> MusicItemType { items[position] }
  public var hasNextBatch: Bool { next != nil }
  public static func + (a: Self, b: Self) -> Self { var sum = a; sum += b; return sum }
  /// The sum goes on where `b` ends.
  public static func += (a: inout Self, b: Self) { a.items += b.items; a.next = b.next }
}
extension MusicItemCollection: Equatable where MusicItemType: Equatable {}
extension MusicItemCollection: Hashable where MusicItemType: Hashable {}
extension MusicItemCollection: CustomDebugStringConvertible { public var debugDescription: String { description } }
extension MusicItemCollection: CustomStringConvertible { public var description: String { "MusicItemCollection<\(MusicItemType.self)>(\(items))" } }
extension MusicItemCollection: Decodable where MusicItemType: Decodable {
  private enum Keys: String, CodingKey { case data, next, attributes }
  private struct Attributes: Codable { var title: String? }
  public init(from decoder: any Decoder) throws {
    guard let box = try? decoder.container(keyedBy: Keys.self) else { items = try [MusicItemType](from: decoder); return }
    items = try box.decode([MusicItemType].self, forKey: .data)
    next = try box.decodeIfPresent(String.self, forKey: .next)
    title = try box.decodeIfPresent(Attributes.self, forKey: .attributes)?.title
  }
  /// Nil when an item has another type or no id, so a property is missing rather than wrong.
  init?(_ json: _MusicJSON) {
    guard let data = try? JSONEncoder().encode(json), let made = try? JSONDecoder().decode(Self.self, from: data) else { return nil }
    self = made
  }
  public func nextBatch(limit: Int? = nil) async throws -> Self? {
    guard let next, var parts = URLComponents(string: "https://api.music.apple.com" + next) else { return nil }
    if let limit { parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "limit" } + [URLQueryItem(name: "limit", value: "\(limit)")] }
    guard let url = parts.url else { return nil }
    return try JSONDecoder().decode(Self.self, from: try await MusicDataRequest(urlRequest: URLRequest(url: url)).response().data)
  }
}
extension MusicItemCollection: Encodable where MusicItemType: Encodable {
  public func encode(to encoder: any Encoder) throws {
    var box = encoder.container(keyedBy: _Key.self)
    try box.encode(items, forKey: _Key(stringValue: "data"))
    try box.encodeIfPresent(next, forKey: _Key(stringValue: "next"))
    if let title { try box.encode(["title": title], forKey: _Key(stringValue: "attributes")) }
  }
}
