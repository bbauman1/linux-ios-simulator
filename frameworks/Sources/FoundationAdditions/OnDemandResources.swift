import Foundation

/// Files that the App Store holds back until an app asks for them by tag. Here they are all in the app from the start.
open class NSBundleResourceRequest: NSObject, ProgressReporting, @unchecked Sendable {
  public let tags: Set<String>
  public let bundle: Bundle
  public let progress = Progress(totalUnitCount: 1)
  open var loadingPriority = 0.5
  public init(tags: Set<String>, bundle: Bundle) { (self.tags, self.bundle) = (tags, bundle) }
  public convenience init(tags: Set<String>) { self.init(tags: tags, bundle: .main) }

  open func beginAccessingResources() async throws { progress.completedUnitCount = 1 }
  open func conditionallyBeginAccessingResources() async -> Bool { progress.completedUnitCount = 1; return true }
  @preconcurrency open func beginAccessingResources(completionHandler: @escaping @Sendable ((any Error)?) -> Void) {
    progress.completedUnitCount = 1
    DispatchQueue.global().async { completionHandler(nil) }
  }
  @preconcurrency open func conditionallyBeginAccessingResources(completionHandler: @escaping @Sendable (Bool) -> Void) {
    progress.completedUnitCount = 1
    DispatchQueue.global().async { completionHandler(true) }
  }
  open func endAccessingResources() {}
}
public let NSBundleResourceRequestLoadingPriorityUrgent = Double.greatestFiniteMagnitude
public var NSBundleOnDemandResourceOutOfSpaceError: Int { 4992 }
public var NSBundleOnDemandResourceExceededMaximumSizeError: Int { 4993 }
public var NSBundleOnDemandResourceInvalidTagError: Int { 4994 }
extension Notification.Name { public static let NSBundleResourceRequestLowDiskSpace = Notification.Name("NSBundleResourceRequestLowDiskSpaceNotification") }
extension Bundle {
  /// What the system would delete first. Nothing is deleted here.
  public func setPreservationPriority(_ priority: Double, forTags tags: Set<String>) {}
  public func preservationPriority(forTag tag: String) -> Double { 0 }
}
