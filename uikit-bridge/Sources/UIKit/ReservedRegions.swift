import Foundation

/// A part of a view that the fold of a half open iPhone divides, or that something covers.
extension UIView {
    public struct ReservedRegion: Identifiable, Hashable {
        public struct Kind: Hashable, Sendable {
            let raw: UIView.ReservedRegionKind
            public static var occlusion: Kind { .init(raw: .occlusion) }
            public static var division: Kind { .init(raw: .division) }
        }
        public struct QueryOptions: OptionSet, Sendable {
            public let rawValue: Int
            public init(rawValue: Int) { self.rawValue = rawValue }
            public static var includeInactive: Self { .init(rawValue: 1) }
        }
        public struct ID: Hashable, Sendable { let kind: Kind }
        public let kind: Kind, frame: CGRect, margins: UIEdgeInsets, isActive: Bool
        public var id: ID { ID(kind: kind) }
    }
    /// The regions that overlap this view, in its own coordinates. Only a folding iPhone that is open has any.
    public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = []) -> [ReservedRegion] {
        simReservedRegions(with: kind.raw, inactive: options.contains(.includeInactive)).map { ReservedRegion(kind: kind, frame: $0.frame, margins: $0.margins, isActive: $0.isActive) }
    }
}
