import Foundation

/// Which pictures a picker shows.
public struct PHPickerFilter: Hashable, Sendable {
  private indirect enum Rule: Hashable, Sendable { case images, videos, live, nothing, any([PHPickerFilter]), all([PHPickerFilter]), not(PHPickerFilter) }
  private let rule: Rule
  public static let images = Self(rule: .images), videos = Self(rule: .videos)
  public static let livePhotos = Self(rule: .live)
  // Nothing in a folder says that a picture is one of these.
  public static let bursts = Self(rule: .nothing), cinematicVideos = Self(rule: .nothing), depthEffectPhotos = Self(rule: .nothing), panoramas = Self(rule: .nothing)
  public static let screenRecordings = Self(rule: .nothing), screenshots = Self(rule: .nothing), slomoVideos = Self(rule: .nothing), timelapseVideos = Self(rule: .nothing), spatialMedia = Self(rule: .nothing)
  public static func any(of filters: [PHPickerFilter]) -> PHPickerFilter { .init(rule: .any(filters)) }
  public static func all(of filters: [PHPickerFilter]) -> PHPickerFilter { .init(rule: .all(filters)) }
  public static func not(_ filter: PHPickerFilter) -> PHPickerFilter { .init(rule: .not(filter)) }
  public func _accepts(_ asset: _PhotoAsset) -> Bool {
    switch rule {
    case .images: !asset.isVideo
    case .videos: asset.isVideo
    case .live: asset.film != nil
    case .nothing: false
    case .any(let filters): filters.contains { $0._accepts(asset) }
    case .all(let filters): filters.allSatisfy { $0._accepts(asset) }
    case .not(let filter): !filter._accepts(asset)
    }
  }
}
/// Extended in Photos, which has the rest of it.
open class PHPhotoLibrary: NSObject, @unchecked Sendable {
  private static let only = PHPhotoLibrary()
  open class func shared() -> PHPhotoLibrary { only }
}
public struct PHPickerCapabilities: OptionSet, Hashable, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let search = Self(rawValue: 1), stagingArea = Self(rawValue: 2), collectionNavigation = Self(rawValue: 4), selectionActions = Self(rawValue: 8), sensitivityAnalysisIntervention = Self(rawValue: 16)
}
