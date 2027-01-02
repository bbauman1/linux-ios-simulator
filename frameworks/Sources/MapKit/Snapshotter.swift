import CoreGraphics
import CoreLocation
import UIKit

/// Pictures of a map without a view.
/*@objc(MKMapSnapshotter)*/ /*@objcMembers*/ open class MKMapSnapshotter: NSObject, @unchecked Sendable {
  /*@objc(MKMapSnapshotOptions)*/ /*@objcMembers*/ open class Options: NSObject, @unchecked Sendable {
    open var camera = MKMapCamera(), mapRect = MKMapRect.null
    open var region: MKCoordinateRegion { get { .init(mapRect) } set { mapRect = Projection.rect(around: newValue) } }
    open var mapType = MKMapType.standard, preferredConfiguration: MKMapConfiguration = MKStandardMapConfiguration()
    open var size = CGSize(width: 256, height: 256), scale: CGFloat = 0, traitCollection: UITraitCollection?
    open var showsBuildings = true, showsPointsOfInterest = true, pointOfInterestFilter: MKPointOfInterestFilter?
    public override init() {}
  }
  /*@objc(MKMapSnapshot)*/ /*@objcMembers*/ open class Snapshot: NSObject, @unchecked Sendable {
    public let image: UIImage, traitCollection: UITraitCollection
    private let projection: Projection
    init(_ image: UIImage, _ projection: Projection, _ traits: UITraitCollection) { self.image = image; self.projection = projection; traitCollection = traits }
    /*@objc(pointForCoordinate:)*/ open func point(for coordinate: CLLocationCoordinate2D) -> CGPoint { projection.point(coordinate) }
  }
  public typealias CompletionHandler = (Snapshot?, (any Error)?) -> Void
  open var isLoading: Bool { lock.withLock { loading } }
  private let lock = NSLock()
  private var loading = false
  private let options: Options
  @MainActor private var feed: PictureFeed?
  @MainActor private var finishAnyway: (() -> Void)?
  private var run = 0
  public override init() { options = Options() }
  public init(options: Options) { self.options = options }
  open func start(completionHandler: @escaping CompletionHandler) { start(with: .main, completionHandler: completionHandler) }
  /*@objc(startWithQueue:completionHandler:)*/ open func start(with queue: DispatchQueue, completionHandler: @escaping CompletionHandler) {
    nonisolated(unsafe) let done = completionHandler
    // From any thread. Drawing begins on the main one.
    let mine: Int? = lock.withLock { if loading { return nil }; loading = true; run += 1; return run }
    guard let mine else { return queue.async { done(nil, MKError(.unknown)) } }
    if Thread.isMainThread { MainActor.assumeIsolated { draw(mine, queue, done) } } else { DispatchQueue.main.async { MainActor.assumeIsolated { self.draw(mine, queue, done) } } }
  }
  /// Whether this run goes on, which ends it.
  private func ends(_ mine: Int) -> Bool { lock.withLock { guard loading, run == mine else { return false }; loading = false; return true } }
  /// While a run goes on, these hold the feed, the snapshotter and the app's answer. Every end lets go of them.
  @MainActor private func letGo() { feed?.onChange = nil; feed = nil; finishAnyway = nil }
  @MainActor private func draw(_ mine: Int, _ queue: DispatchQueue, _ completionHandler: @escaping CompletionHandler) {
    nonisolated(unsafe) let done = completionHandler
    let traits = options.traitCollection ?? UITraitCollection.current, size = options.size
    guard size.width > 0, size.height > 0 else { if ends(mine) { letGo(); queue.async { done(nil, MKError(.unknown)) } }; return }
    let camera = options.camera
    let projection = options.mapRect.isNull ? Projection(lookingAt: camera.centerCoordinate, from: camera.centerCoordinateDistance > 0 ? camera.centerCoordinateDistance : 1000, in: size, heading: camera.heading, pitch: camera.pitch)
      : Projection(options.mapRect, in: size)
    let type: MKMapType = options.preferredConfiguration is MKImageryMapConfiguration ? .satellite : options.preferredConfiguration is MKHybridMapConfiguration ? .hybrid : options.mapType
    let pixels = options.scale > 0 ? options.scale : traits.displayScale > 0 ? traits.displayScale : UIScreen.main.scale
    let feed = PictureFeed()
    guard lock.withLock({ loading && run == mine }) else { return }
    letGo() // of a run that was cancelled just now
    self.feed = feed
    func finish() {
      guard let picture = feed.picture, ends(mine) else { return }
      letGo()
      let format = UIGraphicsImageRendererFormat(); format.scale = pixels; format.opaque = true
      let place = CGRect(origin: CGPoint(x: (size.width - picture.scene.projection.size.width) / 2, y: (size.height - picture.scene.projection.size.height) / 2), size: picture.scene.projection.size)
      let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
        for part in [picture.ground, picture.names].compactMap({ $0 }) { UIImage(cgImage: part, scale: pixels, orientation: .up).draw(in: place) }
        if !picture.credit.isEmpty {
          NSAttributedString(string: picture.credit, attributes: [.font: UIFont.systemFont(ofSize: 7.5), .foregroundColor: UIColor(white: picture.scene.dark || type != .standard ? 1 : 0, alpha: 0.5)]).draw(at: CGPoint(x: 4, y: size.height - 12))
        }
      }
      let result = Snapshot(image, projection, traits)
      queue.async { done(result, nil) }
    }
    feed.onChange = { if feed.isSettled { finish() } }; finishAnyway = finish
    feed.want(MKMapView.scene(projection, pixels: pixels, dark: traits.userInterfaceStyle == .dark, type: type, buildings: options.showsBuildings, places: options.showsPointsOfInterest, filter: options.pointOfInterestFilter))
    // A slow server must not keep an app waiting for ever.
    DispatchQueue.main.asyncAfter(deadline: .now() + 20) { [weak self, weak feed] in MainActor.assumeIsolated { if let self, let feed, self.feed === feed { self.finishAnyway?() } } }
  }
  /*@nonobjc*/ open func start() async throws -> Snapshot {
    try await withCheckedThrowingContinuation { next in start { snapshot, error in if let snapshot { next.resume(returning: snapshot) } else { next.resume(throwing: error ?? MKError(.unknown)) } } }
  }
  open func cancel() {
    lock.withLock { loading = false; run += 1 }
    DispatchQueue.main.async { MainActor.assumeIsolated { if !self.isLoading { self.letGo() } } }
  }
}
