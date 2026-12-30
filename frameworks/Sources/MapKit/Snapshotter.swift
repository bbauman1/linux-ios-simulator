import CoreGraphics
import CoreLocation
import UIKit

/// Pictures of a map without a view.
@preconcurrency @MainActor open class MKMapSnapshotter: NSObject {
  open class Options: NSObject, @unchecked Sendable {
    open var camera = MKMapCamera(), mapRect = MKMapRect.null
    open var region: MKCoordinateRegion { get { .init(mapRect) } set { mapRect = Projection.rect(around: newValue) } }
    open var mapType = MKMapType.standard, preferredConfiguration: MKMapConfiguration = MKStandardMapConfiguration()
    open var size = CGSize(width: 256, height: 256), scale: CGFloat = 0, traitCollection: UITraitCollection?
    open var showsBuildings = true, showsPointsOfInterest = true, pointOfInterestFilter: MKPointOfInterestFilter?
    public override init() {}
  }
  open class Snapshot: NSObject, @unchecked Sendable {
    public let image: UIImage, traitCollection: UITraitCollection
    private let projection: Projection
    init(_ image: UIImage, _ projection: Projection, _ traits: UITraitCollection) { self.image = image; self.projection = projection; traitCollection = traits }
    open func point(for coordinate: CLLocationCoordinate2D) -> CGPoint { projection.point(coordinate) }
  }
  public typealias CompletionHandler = (Snapshot?, (any Error)?) -> Void
  open private(set) var isLoading = false
  private let options: Options
  private var feed: PictureFeed?, run = 0
  public override init() { options = Options() }
  public init(options: Options) { self.options = options }
  open func start(completionHandler: @escaping CompletionHandler) { start(with: .main, completionHandler: completionHandler) }
  open func start(with queue: DispatchQueue, completionHandler: @escaping CompletionHandler) {
    nonisolated(unsafe) let done = completionHandler
    let traits = options.traitCollection ?? UITraitCollection.current, size = options.size
    guard !isLoading, size.width > 0, size.height > 0 else { return queue.async { done(nil, MKError(.unknown)) } }
    let camera = options.camera
    let projection = options.mapRect.isNull ? Projection(lookingAt: camera.centerCoordinate, from: camera.centerCoordinateDistance > 0 ? camera.centerCoordinateDistance : 1000, in: size, heading: camera.heading, pitch: camera.pitch)
      : Projection(options.mapRect, in: size)
    let type: MKMapType = options.preferredConfiguration is MKImageryMapConfiguration ? .satellite : options.preferredConfiguration is MKHybridMapConfiguration ? .hybrid : options.mapType
    let pixels = options.scale > 0 ? options.scale : traits.displayScale > 0 ? traits.displayScale : UIScreen.main.scale
    let feed = PictureFeed()
    isLoading = true; run += 1; self.feed = feed
    let mine = run
    func finish() {
      guard isLoading, run == mine, let picture = feed.picture else { return }
      isLoading = false; self.feed = nil; feed.onChange = nil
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
    feed.onChange = { if feed.isSettled { finish() } }
    feed.want(MKMapView.scene(projection, pixels: pixels, dark: traits.userInterfaceStyle == .dark, type: type, buildings: options.showsBuildings, places: options.showsPointsOfInterest, filter: options.pointOfInterestFilter))
    // A slow server must not keep an app waiting for ever.
    DispatchQueue.main.asyncAfter(deadline: .now() + 20) { MainActor.assumeIsolated { finish() } }
  }
  open func start() async throws -> Snapshot {
    try await withCheckedThrowingContinuation { next in start { snapshot, error in if let snapshot { next.resume(returning: snapshot) } else { next.resume(throwing: error ?? MKError(.unknown)) } } }
  }
  open func cancel() { isLoading = false; run += 1; feed?.onChange = nil; feed = nil }
}
