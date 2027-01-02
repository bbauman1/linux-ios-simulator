// iOS 27.1: parts of a view that a camera or a fold takes, and the hinge. These phones have neither, so no region is ever found.
import CoreGraphics
import Foundation

extension UIView {
  public struct ReservedRegion: Identifiable, Hashable {
    public struct Kind: Hashable, Sendable {
      let name: String
      public static let occlusion = Kind(name: "occlusion"), division = Kind(name: "division")
    }
    public struct QueryOptions: OptionSet, Sendable {
      public let rawValue: Int
      public init(rawValue: Int) { self.rawValue = rawValue }
      public static let includeInactive = QueryOptions(rawValue: 1)
    }
    public let id: AnyHashable, kind: Kind, frame: CGRect, margins: UIEdgeInsets, isActive: Bool
    public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.kind == b.kind && a.frame == b.frame && a.margins == b.margins && a.isActive == b.isActive }
    public func hash(into hasher: inout Hasher) { hasher.combine(id); hasher.combine(kind) }
  }
  public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = []) -> [ReservedRegion] { [] }
}
