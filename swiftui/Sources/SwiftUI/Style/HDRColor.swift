import Foundation

// Colors brighter than white. The screen here shows none of them: such a part of a color ends at 1.

extension Color {
    public struct ResolvedHDR: Hashable, Sendable {
        private var color: Resolved
        /// How much brighter than white the content gets, or nil if nobody said.
        public var headroom: Float?
        public init(_ color: Resolved, headroom: Float? = nil) { (self.color, self.headroom) = (color, headroom) }
        public var red: Float { get { color.red } set { color.red = newValue } }
        public var green: Float { get { color.green } set { color.green = newValue } }
        public var blue: Float { get { color.blue } set { color.blue = newValue } }
        public var opacity: Float { get { color.opacity } set { color.opacity = newValue } }
        public var linearRed: Float { get { color.linearRed } set { color.linearRed = newValue } }
        public var linearGreen: Float { get { color.linearGreen } set { color.linearGreen = newValue } }
        public var linearBlue: Float { get { color.linearBlue } set { color.linearBlue = newValue } }
    }
    public func resolveHDR(in environment: EnvironmentValues) -> ResolvedHDR { ResolvedHDR(resolve(in: environment), headroom: headroomValue.map { Float($0) }) }
    public func headroom(_ headroom: Double?) -> Color { Color(.headroom(self, headroom)) }
    /// Each stop doubles the light, and the headroom with it.
    public func exposureAdjust(_ stops: Double) -> Color { Color(.exposed(self, stops: stops)) }
    private var headroomValue: Double? {
        switch provider {
        case .headroom(_, let value): value
        case .exposed(let base, let stops): max((base.headroomValue ?? 1) * pow(2, stops), 1)
        case .opacity(let base, _), .steady(let base), .system(let base): base.headroomValue
        default: nil
        }
    }
}
extension ShapeStyle where Self == AngularGradient {
    public static func conicGradient(stops: [Gradient.Stop], center: UnitPoint, angle: Angle = .zero) -> AngularGradient { .init(stops: stops, center: center, angle: angle) }
}
