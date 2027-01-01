import _MapData
import CoreGraphics
import UIKit

/// Keeps a picture of the map up to date for a view. It is a little larger than the view, so that a finger can drag it without a new one.
@_spi(SwiftUI) @MainActor public final class PictureFeed {
  public private(set) var picture: Picture?
  /// Whether nothing lies between the ground and the names. The next pictures then have both in one, too.
  public var isJoined = false
  /// Called when there is a new picture.
  public var onChange: (() -> Void)?
  /// Whether nothing better than the picture is on its way.
  public private(set) var isSettled = false
  private static let queue = DispatchQueue(label: "tapsim.map", qos: .userInitiated), margin: CGFloat = 80
  private var wanted: Scene?, isDrawing = false, isStale = false
  private var token = 0

  private struct Weak { weak var feed: PictureFeed? }
  private static var all: [Weak] = []
  /// Whether a map in this app still waits for something. One that is offline doesn't, nor one whose server failed.
  static var isAnyLoading: Bool {
    all.removeAll { $0.feed == nil }
    return all.contains { one in one.feed.map { $0.wanted != nil && ($0.isDrawing || $0.isStale || $0.picture.map { !$0.isComplete || $0.awaitsPlaces } ?? true) } ?? false }
  }

  public init() {
    Self.all.append(Weak(feed: self))
    token = Maps.shared.listen { [weak self] in
      // Tiles often come together.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { MainActor.assumeIsolated { self?.tilesCame() } }
    }
    Glyphs.prepare()
  }
  deinit { Maps.shared.stopListening(token) }

  public func want(_ scene: Scene) {
    guard scene.projection.size.width > 0, scene.projection.size.height > 0 else { return }
    wanted = scene
    draw()
  }
  /// The scene, with a margin around it.
  private static func larger(_ scene: Scene) -> Scene {
    var scene = scene
    let eye = scene.projection.eye
    scene.projection.size.width += 2 * margin; scene.projection.size.height += 2 * margin; scene.projection.eye = eye
    return scene
  }
  /// Whether the picture that is there only has to be moved.
  private func fits(_ scene: Scene) -> Bool {
    guard let old = picture?.scene else { return false }
    var moved = Self.larger(scene)
    let c = old.projection.point(moved.projection.center), size = moved.projection.size
    moved.projection.center = old.projection.center
    return moved == old && (scene.projection.pitch == 0 ? max(abs(c.x - size.width / 2), abs(c.y - size.height / 2)) < Self.margin * 0.7 : moved.projection.center == wanted?.projection.center)
  }
  /// The name of the map under a finger.
  public func spot(at p: CGPoint, in projection: Projection) -> Spot? {
    guard let picture, projection.zoom - picture.scene.projection.zoom < 1.5, picture.scene.projection.zoom - projection.zoom < 1.5 else { return nil }
    let q = picture.scene.projection.point(projection.coordinate(p))
    return picture.spots.first { $0.box.insetBy(dx: -6, dy: -8).contains(q) }
  }
  private func settle() {
    let was = isSettled
    isSettled = picture?.isComplete == true
    if isSettled, !was { onChange?() }
  }
  private nonisolated(unsafe) static var count = 0, isEnding = false
  /// While a process ends, the renderer's fonts go away, and a picture that is still being drawn would crash. So the end waits for it.
  /// What was set up last goes away first: that is why this is done again after the first pictures, which set up the fonts.
  private nonisolated static func stopAtExit() {
    count += 1
    if count <= 4 { atexit { if !PictureFeed.isEnding { PictureFeed.isEnding = true; PictureFeed.queue.sync { PictureFeed.queue.suspend() } } } }
  }
  private func tilesCame() {
    // They were for another map if nothing is missing here.
    if let picture, picture.isComplete, !picture.failed, !picture.awaitsPlaces, !isDrawing, let wanted, fits(wanted) { return }
    isStale = true; draw()
  }
  private func draw() {
    guard !isDrawing, let scene = wanted else { return }
    if fits(scene), !isStale { settle(); return }
    let large = Self.larger(scene), old = isStale ? nil : picture, joined = isJoined
    isDrawing = true; isStale = false; isSettled = false
    Self.queue.async { [weak self] in
      let new = _simYielding { Picture.draw(large, after: old, joined: joined) }
      Self.stopAtExit()
      DispatchQueue.main.async {
        MainActor.assumeIsolated {
          guard let self else { return }
          self.isDrawing = false
          if let new { self.picture = new }
          self.onChange?()
          if new != nil { self.draw() }
        }
      }
    }
  }
}

/// For the program that runs the app: what the app still waits for, although nothing moves, or nil. The text stays the caller's to read, not to free.
/// Asked on the main thread.
@_cdecl("tapsim_is_loading") public func whatIsLoading() -> UnsafePointer<CChar>? {
  MainActor.assumeIsolated { PictureFeed.isAnyLoading } ? loadingText : nil
}
private nonisolated(unsafe) let loadingText = UnsafePointer(strdup("a map is still loading")!)

extension Glyphs {
  /// Draws the icons of places once, because UIKit's images can only be drawn on the main thread.
  @MainActor static func prepare() {
    guard image("tram.fill") == nil else { return }
    var images: [String: CGImage] = [:]
    for name in Set(style.values.map(\.1)) {
      guard let symbol = UIImage(systemName: name)?.withTintColor(.white, renderingMode: .alwaysOriginal), symbol.size.width > 0 else { continue }
      let format = UIGraphicsImageRendererFormat(); format.scale = 3
      images[name] = UIGraphicsImageRenderer(size: symbol.size, format: format).image { _ in symbol.draw(at: .zero) }.cgImage
    }
    set(images)
  }
}
