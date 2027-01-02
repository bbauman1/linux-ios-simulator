import CoreGraphics
@_exported import CoreTransferable
@_exported import Foundation
import FoundationAdditions
import ImageIO
@_exported import UniformTypeIdentifiers

// What Photos and PhotosUI share: the pictures and films in one folder, which stands for the device's photo library.
// It is the folder in SIM_PHOTOS. Without that, a few pictures are drawn into Photos in the app's home folder, so that a picker is never empty.

/// A picture or film in the library.
public struct _PhotoAsset: Hashable, Identifiable, Sendable {
  /// The path within the library. It serves as `itemIdentifier` and `localIdentifier`.
  public let id: String
  public let url: URL, type: UTType, date: Date
  /// The film of a Live Photo: a .mov next to the picture that has the same name, as cameras and Photos on a Mac write them.
  public let film: URL?
  public init(id: String, url: URL, type: UTType, date: Date, film: URL? = nil) { (self.id, self.url, self.type, self.date, self.film) = (id, url, type, date, film) }
  public var isVideo: Bool { type.conforms(to: .movie) }
  /// Without reading the picture. Nil for films.
  public var pixelSize: CGSize? {
    guard !isVideo, let source = CGImageSourceCreateWithURL(url as CFURL, nil), let values = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any],
          let width = (values["PixelWidth"] as? NSNumber)?.doubleValue, let height = (values["PixelHeight"] as? NSNumber)?.doubleValue else { return nil }
    return CGSize(width: width, height: height)
  }
  /// Upright, and at most this many pixels on its longer side.
  public func image(maxPixelSize: Int? = nil) -> CGImage? {
    guard !isVideo, let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    var options: [String: Any] = ["kCGImageSourceCreateThumbnailFromImageAlways": true, "kCGImageSourceCreateThumbnailWithTransform": true]
    if let maxPixelSize { options["kCGImageSourceThumbnailMaxPixelSize"] = maxPixelSize }
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }
  /// A Live Photo in a pasteboard or item provider is the places of its two files.
  public static func livePhoto(_ files: [URL]) -> Data { Data(files.map(\.absoluteString).joined(separator: "\n").utf8) }
  public static func files(ofLivePhoto data: Data) -> [URL] { String(decoding: data, as: UTF8.self).split(separator: "\n").compactMap { URL(string: String($0)) } }
  public func itemProvider() -> NSItemProvider {
    let provider = NSItemProvider(), url = url
    provider.suggestedName = url.deletingPathExtension().lastPathComponent
    provider.registerFileRepresentation(forTypeIdentifier: type.identifier, fileOptions: [], visibility: .all) { done in done(url, false, nil); return nil }
    if let film { provider.registerDataRepresentation(forTypeIdentifier: UTType.livePhoto.identifier, visibility: .all) { done in done(Self.livePhoto([url, film]), nil); return nil } }
    return provider
  }
}
public final class _PhotoLibrary: @unchecked Sendable {
  public static let shared = _PhotoLibrary()
  /// Sent after `add` and `remove`, on the thread that called them.
  public static let didChange = Notification.Name("SimulatorPhotoLibraryDidChange")
  private let lock = NSLock()
  private var known: URL?

  public var folder: URL {
    lock.withLock {
      if let known { return known }
      let folder: URL
      if let path = ProcessInfo.processInfo.environment["SIM_PHOTOS"], !path.isEmpty { folder = URL(fileURLWithPath: path) } else {
        folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Photos")  // UIImagePickerController looks here too
        if !FileManager.default.fileExists(atPath: folder.path) { SamplePictures.write(to: folder) }
      }
      known = folder
      return folder
    }
  }
  /// Whether a picture belongs to an album, by the identifiers and the notes of our Photos framework. Nil for an album that it doesn't know.
  public func test(album id: String) -> ((_PhotoAsset) -> Bool)? {
    struct Notes: Decodable { struct Album: Decodable { let assets: [String] }; let favorites: Set<String>, albums: [String: Album] }
    if id == "recents" { return { _ in true } }
    if id == "videos" { return { $0.isVideo } }
    if id.hasPrefix("folder:") { let folder = id.dropFirst(7) + "/"; return { $0.id.hasPrefix(folder) && !$0.id.dropFirst(folder.count).contains("/") } }
    guard let data = try? Data(contentsOf: folder.appendingPathComponent(".tapsim-photos.json")), let notes = try? JSONDecoder().decode(Notes.self, from: data) else { return nil }
    return (id == "favorites" ? notes.favorites : notes.albums[id].map { Set($0.assets) }).map { ids in { ids.contains($0.id) } }
  }
  /// The newest first.
  public func assets() -> [_PhotoAsset] {
    let root = folder.resolvingSymlinksInPath()
    var result: [_PhotoAsset] = []
    for case let path as String in FileManager.default.enumerator(atPath: root.path) ?? .init() where !path.split(separator: "/").contains(where: { $0.hasPrefix(".") }) {
      if let asset = asset(path, in: root) { result.append(asset) }
    }
    let films = Set(result.compactMap { $0.film?.lastPathComponent })
    if !films.isEmpty {
      let hidden = Set(result.compactMap { a in a.film.map { (a.id as NSString).deletingLastPathComponent + "/" + $0.lastPathComponent } })
      result.removeAll { $0.isVideo && films.contains($0.url.lastPathComponent) && hidden.contains(($0.id as NSString).deletingLastPathComponent + "/" + $0.url.lastPathComponent) }
    }
    return result.sorted { ($1.date, $0.id) < ($0.date, $1.id) }
  }
  public func asset(id: String) -> _PhotoAsset? { id.split(separator: "/").contains("..") ? nil : asset(id, in: folder.resolvingSymlinksInPath()) }
  private func asset(_ path: String, in root: URL) -> _PhotoAsset? {
    let url = root.appendingPathComponent(path)
    guard let type = UTType(filenameExtension: url.pathExtension), type.conforms(to: .image) || type.conforms(to: .movie),
          let values = try? FileManager.default.attributesOfItem(atPath: url.resolvingSymlinksInPath().path) else { return nil }
    return _PhotoAsset(id: path, url: url, type: type, date: values[.modificationDate] as? Date ?? .distantPast, film: type.conforms(to: .image) ? film(of: url) : nil)
  }
  private func film(of picture: URL) -> URL? {
    let name = picture.deletingPathExtension()
    return ["mov", "MOV"].lazy.map { name.appendingPathExtension($0) }.first { FileManager.default.fileExists(atPath: $0.path) }
  }
  /// Saves a picture or film as a new asset. This writes into the folder of SIM_PHOTOS.
  @discardableResult public func add(_ data: Data, type: UTType) throws -> _PhotoAsset {
    let folder = folder, name = "IMG_\(UUID().uuidString.prefix(8)).\(type.preferredFilenameExtension ?? "png")"
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try data.write(to: folder.appendingPathComponent(name), options: .atomic)
    NotificationCenter.default.post(name: Self.didChange, object: self)
    guard let asset = asset(id: name) else { throw CocoaError(.fileWriteUnknown) }
    return asset
  }
  public func remove(_ asset: _PhotoAsset) throws {
    try FileManager.default.removeItem(at: asset.url)
    if let film = asset.film { try? FileManager.default.removeItem(at: film) }
    NotificationCenter.default.post(name: Self.didChange, object: self)
  }
}

/// Eight landscapes under different skies, the same each time.
private enum SamplePictures {
  static func write(to folder: URL) {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let skies: [(UInt32, UInt32, UInt32)] = [(0x4A90D9, 0xD8ECFA, 0x3F7D4E), (0xF2709C, 0xFFC29B, 0x5B3A6E), (0x141E4A, 0x5B5FA8, 0x10182E), (0x36B5A2, 0xF5F3C7, 0x2A6E63),
                                             (0xF7B733, 0xFFF0C2, 0xB5651D), (0x8E9EAB, 0xEEF2F3, 0x55626B), (0x7F53AC, 0xF3C5FF, 0x3D2C5E), (0xD9483B, 0xFAD0A0, 0x4A1F2B)]
    for (index, colors) in skies.enumerated() {
      let isTall = index % 3 == 1, width = isTall ? 900 : 1200, height = isTall ? 1200 : 900
      guard let image = draw(colors, index, width, height) else { continue }
      let url = folder.appendingPathComponent("IMG_\(String(format: "%04d", index + 1)).png")
      guard let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { continue }
      CGImageDestinationAddImage(target, image, nil)
      _ = CGImageDestinationFinalize(target)
      try? FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1_735_689_600 + Double(index) * 86_400)], ofItemAtPath: url.path)
    }
  }
  private static func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
  }
  private static func draw(_ colors: (UInt32, UInt32, UInt32), _ index: Int, _ width: Int, _ height: Int) -> CGImage? {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!, w = CGFloat(width), h = CGFloat(height)
    guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          let sky = CGGradient(colorsSpace: space, colors: [color(colors.1), color(colors.0)] as CFArray, locations: [0, 1]) else { return nil }
    context.drawLinearGradient(sky, start: CGPoint(x: 0, y: h * 0.3), end: CGPoint(x: 0, y: h), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    let sun = CGFloat(110 + index * 9), x = w * (0.2 + 0.08 * CGFloat(index))
    context.setFillColor(color(0xFFFFFF, 0.85))
    context.fillEllipse(in: CGRect(x: x, y: h * 0.62, width: sun, height: sun))
    for layer in 0..<3 {
      let base = h * (0.42 - 0.13 * CGFloat(layer)), path = CGMutablePath()
      path.move(to: .zero)
      for step in 0...60 {
        let t = CGFloat(step) / 60, wave = sin(t * .pi * CGFloat(2 + layer) + CGFloat(index) * 1.3 + CGFloat(layer) * 2)
        path.addLine(to: CGPoint(x: t * w, y: base + wave * h * 0.06))
      }
      path.addLine(to: CGPoint(x: w, y: 0)); path.closeSubpath()
      context.addPath(path)
      context.setFillColor(color(colors.2, 0.45 + 0.27 * CGFloat(layer)))
      context.fillPath()
    }
    return context.makeImage()
  }
}

/// For UIImagePickerController, which finds this by name: makes the sample pictures if there is no library yet.
@_cdecl("simPreparePhotos") public func _preparePhotos() { _ = _PhotoLibrary.shared.folder }
