/// A part of a view that something else covers or divides, such as a hinge or a camera. Only a folding iPhone that is open has any.
/// Its camera inside is missing here, because we don't know its place.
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
    public func reservedRegions(kind: ReservedRegion.Kind, options: ReservedRegion.QueryOptions = [], layoutDirectionBehavior: LayoutDirectionBehavior = .mirrors) -> [ReservedRegion] {
        guard let fold else { return [] }
        let isDivision = kind == .division, isActive = !isDivision || fold.isPartlyOpen
        guard let area = isDivision ? fold.division : fold.statusArea, isActive || options.contains(.includeInactive) else { return [] }
        let place = frame(in: .global), isUpright = area.height > area.width
        guard area.intersects(place) else { return [] }
        var frame = area.offsetBy(dx: -place.minX, dy: -place.minY)
        if isRightToLeft, layoutDirectionBehavior != .fixed { frame.origin.x = size.width - frame.maxX }
        let margins = !isDivision ? EdgeInsets() : isUpright ? EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20) : EdgeInsets(top: 20, leading: 0, bottom: 20, trailing: 0)
        return [ReservedRegion(id: .init(number: isDivision ? 0 : 1), kind: kind, frame: frame, margins: margins, isActive: isActive)]
    }
}
