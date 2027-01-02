import CoreLocation
import Foundation
import UIKit

/*@objc(MKLookAroundScene)*/ /*@objcMembers*/ public final class MKLookAroundScene: NSObject, NSCopying, @unchecked Sendable {
  override init() {}
  public func copy(with zone: NSZone? = nil) -> Any { self }
}
/// There are no street pictures, so there is never a scene.
/*@objc(MKLookAroundSceneRequest)*/ /*@objcMembers*/ public final class MKLookAroundSceneRequest: NSObject, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D?, mapItem: MKMapItem?
  private let lock = NSLock()
  private nonisolated(unsafe) var cancelled = false, loading = false
  public var isCancelled: Bool { lock.withLock { cancelled } }
  public var isLoading: Bool { lock.withLock { loading } }
  public init(coordinate: CLLocationCoordinate2D) { self.coordinate = coordinate; mapItem = nil }
  public init(mapItem: MKMapItem) { coordinate = nil; self.mapItem = mapItem }
  public var scene: MKLookAroundScene? { get async throws { if isCancelled { throw CancellationError() }; return nil } }
  /// No scene and no error: that is how iOS says that a place has none.
  @preconcurrency public func getSceneWithCompletionHandler(_ handler: @escaping @Sendable (MKLookAroundScene?, (any Error)?) -> Void) {
    lock.withLock { loading = true }
    DispatchQueue.main.async { [self] in
      let stopped = lock.withLock { loading = false; return cancelled }
      handler(nil, stopped ? CancellationError() : nil)
    }
  }
  public func cancel() { lock.withLock { cancelled = true } }
}

@preconcurrency @MainActor public protocol MKLookAroundViewControllerDelegate: NSObjectProtocol {
  func lookAroundViewControllerWillUpdateScene(_ viewController: MKLookAroundViewController)
  func lookAroundViewControllerDidUpdateScene(_ viewController: MKLookAroundViewController)
  func lookAroundViewControllerWillPresentFullScreen(_ viewController: MKLookAroundViewController)
  func lookAroundViewControllerDidPresentFullScreen(_ viewController: MKLookAroundViewController)
  func lookAroundViewControllerWillDismissFullScreen(_ viewController: MKLookAroundViewController)
  func lookAroundViewControllerDidDismissFullScreen(_ viewController: MKLookAroundViewController)
}
extension MKLookAroundViewControllerDelegate {
  public func lookAroundViewControllerWillUpdateScene(_ viewController: MKLookAroundViewController) {}
  public func lookAroundViewControllerDidUpdateScene(_ viewController: MKLookAroundViewController) {}
  public func lookAroundViewControllerWillPresentFullScreen(_ viewController: MKLookAroundViewController) {}
  public func lookAroundViewControllerDidPresentFullScreen(_ viewController: MKLookAroundViewController) {}
  public func lookAroundViewControllerWillDismissFullScreen(_ viewController: MKLookAroundViewController) {}
  public func lookAroundViewControllerDidDismissFullScreen(_ viewController: MKLookAroundViewController) {}
}
/// Says that there is nothing to see here.
@preconcurrency @MainActor /*@objc(MKLookAroundViewController)*/ /*@objcMembers*/ open class MKLookAroundViewController: UIViewController {
  open weak var delegate: (any MKLookAroundViewControllerDelegate)?
  open var scene: MKLookAroundScene?
  open var isNavigationEnabled = true, showsRoadLabels = true, pointOfInterestFilter: MKPointOfInterestFilter?, badgePosition = MKLookAroundBadgePosition.topLeading
  public init(scene: MKLookAroundScene) { self.scene = scene; super.init(nibName: nil, bundle: nil) }
  public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle) }
  #if SIM_OBJC_RUNTIME
  public required init?(coder: NSCoder) { super.init(nibName: nil, bundle: nil) }
  #else
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  #endif
  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .secondarySystemBackground
    let label = UILabel()
    label.text = "No Look Around Available"; label.font = .preferredFont(forTextStyle: .footnote); label.textColor = .secondaryLabel; label.textAlignment = .center
    label.frame = view.bounds; label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(label)
  }
}
/*@objc(MKLookAroundSnapshotter)*/ /*@objcMembers*/ public final class MKLookAroundSnapshotter: NSObject, @unchecked Sendable {
  /*@objc(MKLookAroundSnapshotOptions)*/ /*@objcMembers*/ public final class Options: NSObject, @unchecked Sendable {
    public var pointOfInterestFilter: MKPointOfInterestFilter?, size = CGSize(width: 256, height: 256), traitCollection = UITraitCollection()
  }
  /*@objc(MKLookAroundSnapshot)*/ /*@objcMembers*/ public final class Snapshot: NSObject, @unchecked Sendable { public let image: UIImage; init(image: UIImage) { self.image = image } }
  public let isLoading = false
  public init(scene: MKLookAroundScene, options: Options) {}
  /// Nobody has a scene to take a picture of.
  public var snapshot: Snapshot { get async throws { throw MKError(.serverFailure) } }
  @preconcurrency public func getSnapshotWithCompletionHandler(_ handler: @escaping @Sendable (Snapshot?, (any Error)?) -> Void) { DispatchQueue.main.async { handler(nil, MKError(.serverFailure)) } }
  public func cancel() {}
}

/*@objc(MKDistanceFormatter)*/ /*@objcMembers*/ open class MKDistanceFormatter: Formatter, @unchecked Sendable {
  /*@objc(MKDistanceFormatterUnits)*/ public enum Units: UInt, Sendable { case `default`, metric, imperial, imperialWithYards }
  /*@objc(MKDistanceFormatterUnitStyle)*/ public enum DistanceUnitStyle: UInt, Sendable { case `default`, abbreviated, full }
  open var units = Units.default, unitStyle = DistanceUnitStyle.default, locale: Locale! = .current
  /*@objc(stringFromDistance:)*/ open func string(fromDistance distance: CLLocationDistance) -> String {
    let metric = units == .metric || (units == .default && locale.measurementSystem == .metric), full = unitStyle == .full
    func text(_ value: Double, _ short: String, _ long: String) -> String {
      let number = value.formatted(.number.precision(.fractionLength(0...(value < 10 ? 1 : 0))).locale(locale))
      return number + " " + (full ? long + (number == "1" ? "" : "s") : short)
    }
    if metric { return distance < 1000 ? text((distance / 10).rounded() * 10, "m", "meter") : text(distance / 1000, "km", "kilometer") }
    let feet = distance * 3.28084
    if feet >= 528 { return text(distance / 1609.344, "mi", "mile") }
    let round = (feet / 50).rounded() * 50
    return "\(Int(round)) " + (full ? "feet" : "ft")
  }
  open override func string(for object: Any?) -> String? { (object as? Double).map(string(fromDistance:)) }
}
/*@objc*/ public enum MKLookAroundBadgePosition: Int, Sendable { case topLeading, topTrailing, bottomTrailing }
