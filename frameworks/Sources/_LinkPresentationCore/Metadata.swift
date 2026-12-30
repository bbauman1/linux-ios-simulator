import Foundation
import FoundationAdditions
import FoundationNetworking
import UniformTypeIdentifiers

// LinkPresentation without its view, which needs UIKit.

public let LPErrorDomain = "LPErrorDomain"
public struct LPError: Error, Hashable, CustomNSError, Sendable {
  public enum Code: Int, Sendable { case metadataFetchFailed = 1, metadataFetchCancelled, metadataFetchTimedOut, metadataFetchNotAllowed }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { LPErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static var metadataFetchFailed: Code { .metadataFetchFailed }
  public static var metadataFetchCancelled: Code { .metadataFetchCancelled }
  public static var metadataFetchTimedOut: Code { .metadataFetchTimedOut }
}

open class LPLinkMetadata: NSObject, NSCopying, NSSecureCoding {
  open var originalURL: URL?, url: URL?, title: String?
  open var iconProvider: NSItemProvider?, imageProvider: NSItemProvider?, videoProvider: NSItemProvider?, remoteVideoURL: URL?
  public override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any {
    let new = LPLinkMetadata()
    new.originalURL = originalURL; new.url = url; new.title = title; new.remoteVideoURL = remoteVideoURL
    new.iconProvider = iconProvider; new.imageProvider = imageProvider; new.videoProvider = videoProvider
    return new
  }
  public class var supportsSecureCoding: Bool { true }
  /// The pictures are left out: a provider that fetches cannot be stored.
  open func encode(with coder: NSCoder) {
    coder.encode(originalURL as NSURL?, forKey: "originalURL"); coder.encode(url as NSURL?, forKey: "URL"); coder.encode(title as NSString?, forKey: "title"); coder.encode(remoteVideoURL as NSURL?, forKey: "remoteVideoURL")
  }
  public required init?(coder: NSCoder) {
    super.init()
    originalURL = coder.decodeObject(of: NSURL.self, forKey: "originalURL") as URL?; url = coder.decodeObject(of: NSURL.self, forKey: "URL") as URL?
    title = coder.decodeObject(of: NSString.self, forKey: "title") as String?; remoteVideoURL = coder.decodeObject(of: NSURL.self, forKey: "remoteVideoURL") as URL?
  }
}

/// Reads a page's title, picture and icon. As on iOS, one provider makes one request.
open class LPMetadataProvider: NSObject, @unchecked Sendable {
  open var shouldFetchSubresources = true, timeout: TimeInterval = 30
  private let lock = NSLock()
  private var task: URLSessionDataTask?, session: URLSession?, isUsed = false, isCancelled = false
  public override init() { super.init() }

  open func startFetchingMetadata(for URL: URL, completionHandler: @escaping @Sendable (LPLinkMetadata?, (any Error)?) -> Void) {
    startFetchingMetadata(for: URLRequest(url: URL), completionHandler: completionHandler)
  }
  open func startFetchingMetadata(for request: URLRequest, completionHandler: @escaping @Sendable (LPLinkMetadata?, (any Error)?) -> Void) {
    let isFirst = lock.withLock { () -> Bool in defer { isUsed = true }; return !isUsed }
    guard isFirst else { fatalError("Trying to start fetching on an LPMetadataProvider that has already started. LPMetadataProvider is a one-shot object.") }
    if lock.withLock({ isCancelled }) { return completionHandler(nil, LPError(.metadataFetchCancelled)) }
    guard let address = request.url else { return completionHandler(nil, LPError(.metadataFetchFailed)) }
    if address.isFileURL {
      let metadata = LPLinkMetadata()
      metadata.originalURL = address; metadata.url = address; metadata.title = address.lastPathComponent
      return completionHandler(metadata, nil)
    }
    let settings = URLSessionConfiguration.ephemeral
    settings.timeoutIntervalForResource = timeout
    let session = URLSession(configuration: settings), subresources = shouldFetchSubresources
    let task = session.dataTask(with: request) { [self] data, response, error in
      defer { session.finishTasksAndInvalidate() }
      if let error {
        let code: LPError.Code = lock.withLock { isCancelled } ? .metadataFetchCancelled : (error as? URLError)?.code == .timedOut ? .metadataFetchTimedOut : .metadataFetchFailed
        return completionHandler(nil, LPError(code))
      }
      guard let data, let response, (response as? HTTPURLResponse).map({ $0.statusCode < 400 }) ?? true else { return completionHandler(nil, LPError(.metadataFetchFailed)) }
      let final = response.url ?? address, metadata = LPLinkMetadata(), type = response.mimeType ?? ""
      metadata.originalURL = address; metadata.url = final
      if type.hasPrefix("image/") {
        metadata.title = final.lastPathComponent
        metadata.imageProvider = Self.provider(final, data, type)
      } else {
        let page = Page(String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) ?? "", final)
        metadata.title = page.title; metadata.remoteVideoURL = page.video
        if subresources {
          metadata.imageProvider = page.image.map { Self.provider($0) }
          metadata.iconProvider = (page.icon ?? URL(string: "/favicon.ico", relativeTo: final)?.absoluteURL).map { Self.provider($0) }
        }
      }
      completionHandler(metadata, nil)
    }
    lock.withLock { self.task = task; self.session = session }
    task.resume()
  }
  open func startFetchingMetadata(for URL: URL) async throws -> LPLinkMetadata { try await startFetchingMetadata(for: URLRequest(url: URL)) }
  open func startFetchingMetadata(for request: URLRequest) async throws -> LPLinkMetadata {
    struct Box: @unchecked Sendable { let metadata: LPLinkMetadata }
    let box: Box = try await withCheckedThrowingContinuation { continuation in
      startFetchingMetadata(for: request) { metadata, error in continuation.resume(with: metadata.map { .success(Box(metadata: $0)) } ?? .failure(error ?? LPError(.metadataFetchFailed))) }
    }
    return box.metadata
  }
  open func cancel() { lock.withLock { isCancelled = true; return task }?.cancel() }

  /// A picture that is fetched when someone asks for it
  private static func provider(_ url: URL, _ data: Data? = nil, _ mime: String? = nil) -> NSItemProvider {
    let provider = NSItemProvider(), type = mime.flatMap { UTType(mimeType: $0) } ?? UTType(filenameExtension: url.pathExtension.lowercased(), conformingTo: .image) ?? .image
    provider.suggestedName = url.deletingPathExtension().lastPathComponent
    provider.registerDataRepresentation(forTypeIdentifier: (type.identifier.hasPrefix("dyn.") ? .image : type).identifier, visibility: .all) { done in
      if let data { done(data, nil); return nil }
      let task = URLSession.shared.dataTask(with: url) { data, response, error in
        let isFine = (response as? HTTPURLResponse).map { $0.statusCode < 400 } ?? true
        done(isFine ? data : nil, isFine ? error : LPError(.metadataFetchFailed))
      }
      task.resume()
      return task.progress
    }
    return provider
  }
}

/// What a page says about itself in <title>, <meta> and <link>
struct Page {
  private(set) var title: String?, image: URL?, icon: URL?, video: URL?
  init(_ html: String, _ base: URL) {
    var found: [String: String] = [:], icons: [(rank: Int, address: String)] = [], base = base, plain: String?
    var rest = Substring(html)
    while let start = rest.firstIndex(of: "<") {
      rest = rest[start...].dropFirst()
      if rest.hasPrefix("!--") { rest = rest.range(of: "-->").map { rest[$0.upperBound...] } ?? ""; continue }
      let name = rest.prefix { $0.isLetter }.lowercased()
      guard ["title", "meta", "link", "base", "script", "style", "body"].contains(name) else { continue }
      if name == "body", !found.isEmpty || plain != nil { break }
      rest = rest.dropFirst(name.count)
      let attributes = Self.attributes(&rest)
      switch name {
      case "title", "script", "style":
        let end = rest.range(of: "</\(name)", options: .caseInsensitive)
        if name == "title", plain == nil { plain = Self.decoded(String(rest[..<(end?.lowerBound ?? rest.endIndex)])) }
        rest = end.map { rest[$0.upperBound...] } ?? ""
      case "meta":
        if let key = (attributes["property"] ?? attributes["name"])?.lowercased(), let value = attributes["content"], !value.isEmpty, found[key] == nil { found[key] = value }
      case "link":
        let kinds = (attributes["rel"] ?? "").lowercased().split(separator: " ")
        guard let address = attributes["href"], !address.isEmpty else { break }
        let size = attributes["sizes"].flatMap { Int($0.prefix { $0.isNumber }) } ?? 0
        if kinds.contains("apple-touch-icon") || kinds.contains("apple-touch-icon-precomposed") { icons.append((10_000 + size, address)) } else if kinds.contains("icon"), !address.lowercased().hasSuffix(".svg") { icons.append((size, address)) }
      case "base": if let address = attributes["href"], let url = URL(string: address, relativeTo: base) { base = url.absoluteURL }
      default: break
      }
    }
    func url(_ text: String?) -> URL? { text.flatMap { URL(string: $0, relativeTo: base)?.absoluteURL } }
    title = found["og:title"] ?? found["twitter:title"] ?? plain
    title = title?.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    if title?.isEmpty == true { title = nil }
    image = url(found["og:image:secure_url"] ?? found["og:image"] ?? found["og:image:url"] ?? found["twitter:image"] ?? found["twitter:image:src"])
    video = url(found["og:video:secure_url"] ?? found["og:video:url"] ?? found["og:video"])
    icon = url(icons.max { $0.rank < $1.rank }?.address)
  }
  /// Leaves `rest` after the tag.
  private static func attributes(_ rest: inout Substring) -> [String: String] {
    var result: [String: String] = [:]
    while true {
      rest = rest.drop { $0.isWhitespace || $0 == "/" }
      guard let first = rest.first, first != ">" else { rest = rest.dropFirst(); return result }
      let name = rest.prefix { !$0.isWhitespace && !"=>/".contains($0) }
      guard !name.isEmpty else { rest = rest.dropFirst(); continue }
      rest = rest.dropFirst(name.count).drop { $0.isWhitespace }
      var value = Substring()
      if rest.first == "=" {
        rest = rest.dropFirst().drop { $0.isWhitespace }
        if let quote = rest.first, quote == "\"" || quote == "'" { rest = rest.dropFirst(); value = rest.prefix { $0 != quote }; rest = rest.dropFirst(value.count).dropFirst() } else { value = rest.prefix { !$0.isWhitespace && $0 != ">" }; rest = rest.dropFirst(value.count) }
      }
      if result[name.lowercased()] == nil { result[name.lowercased()] = decoded(String(value)) }
    }
  }
  private static let names = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'", "nbsp": "\u{a0}", "ndash": "–", "mdash": "—", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”", "hellip": "…", "middot": "·", "bull": "•", "raquo": "»", "laquo": "«", "copy": "©", "reg": "®", "trade": "™", "eacute": "é", "egrave": "è", "agrave": "à", "auml": "ä", "ouml": "ö", "uuml": "ü", "szlig": "ß", "ccedil": "ç", "ntilde": "ñ"]
  static func decoded(_ text: String) -> String {
    guard text.contains("&") else { return text }
    var out = "", rest = Substring(text)
    while let start = rest.firstIndex(of: "&") {
      out += rest[..<start]; rest = rest[start...]
      let word = rest.dropFirst().prefix(10).prefix { $0 != ";" }, after = rest.dropFirst(word.count + 1)
      var character: String?
      if after.first == ";" {
        if word.hasPrefix("#x") || word.hasPrefix("#X") { character = UInt32(word.dropFirst(2), radix: 16).flatMap(Unicode.Scalar.init).map { String($0) } } else if word.hasPrefix("#") { character = UInt32(word.dropFirst()).flatMap(Unicode.Scalar.init).map { String($0) } } else { character = names[String(word)] }
      }
      if let character { out += character; rest = after.dropFirst() } else { out += "&"; rest = rest.dropFirst() }
    }
    return out + rest
  }
}
