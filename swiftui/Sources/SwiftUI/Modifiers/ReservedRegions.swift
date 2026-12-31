/// A part of a view that something else covers or divides, such as a hinge or a camera. The phones and tablets here have none
/// besides what the safe area already leaves out.
public struct ReservedRegion: Identifiable, Sendable {
    public struct ID: Hashable, Sendable { let number: Int }
    public struct Kind: Hashable, Sendable {
        let name: String
        public static var division: Self { .init(name: "division") }
        public static var occlusion: Self { .init(name: "occlusion") }
    }
    @frozen public struct QueryOptions: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static var includeInactive: Self { .init(rawValue: 1) }
    }
    public let id: ID, kind: Kind, frame: CGRect, margins: EdgeInsets, isActive: Bool
}
extension GeometryProxy {
    public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = [], layoutDirectionBehavior: LayoutDirectionBehavior = .mirrors) -> [ReservedRegion] { [] }
}
