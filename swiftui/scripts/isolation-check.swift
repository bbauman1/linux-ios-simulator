// What an app in Swift 6 whose own code belongs to the main actor writes without `nonisolated`, as in new Xcode projects. scripts/embedded-check.sh compiles it.
import SwiftUI

struct Drop: Shape {
    var height = 1.0
    var top: Double { height / 2 }
    var animatableData: Double { get { height } set { height = newValue } }
    func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: top, width: rect.width, height: height)) }
}
struct Inset: InsettableShape {
    var amount = 0.0
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: amount, dy: amount)) }
    func inset(by more: CGFloat) -> Inset { Inset(amount: amount + more) }
}
@Animatable struct Turned: Shape {
    var angle: Angle
    @AnimatableIgnored var isOpen: Bool
    func path(in rect: CGRect) -> Path { Path { $0.addArc(center: .zero, radius: rect.width, startAngle: .zero, endAngle: angle, clockwise: isOpen) } }
}
struct Shake: GeometryEffect {
    var count: Double
    var animatableData: Double { get { count } set { count = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: count, y: 0)) }
}
struct Counting: AnimatableModifier {
    var number: Double
    var animatableData: Double { get { number } set { number = newValue } }
    func body(content: Content) -> some View { content.overlay(Text("\(Int(number))")) }
}
struct Number: View, Animatable {
    var number: Double
    var animatableData: Double { get { number } set { number = newValue } }
    var body: some View { Text("\(Int(number))") }
}
struct Rows: Layout {
    var spacing = 8.0
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { CGSize(width: spacing, height: spacing) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for view in subviews { view.place(at: bounds.origin, proposal: proposal) } }
}
struct Height: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
struct Loud: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var loud: Bool { get { self[Loud.self] } set { self[Loud.self] = newValue } } }
struct Pressed: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.5 : 1) } }
struct Page: View {
    @State private var isOn = false
    @Environment(\.loud) private var loud
    var body: some View {
        Rows {
            Drop(height: isOn ? 2 : 1).fill(.red).clipShape(Inset(amount: 2))
            Turned(angle: .degrees(20), isOpen: loud).stroke(.green)
            Button("Press") { withAnimation { isOn.toggle() } }.buttonStyle(Pressed()).modifier(Shake(count: 2)).modifier(Counting(number: 3))
            Number(number: 1).preference(key: Height.self, value: 2).environment(\.loud, true)
        }
        .onPreferenceChange(Height.self) { _ in }
    }
}
