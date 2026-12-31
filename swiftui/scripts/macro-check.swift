// Uses the macros of a built module. scripts/embedded-check.sh runs it.
import SwiftUI

extension EnvironmentValues {
    @Entry var speed = 1.5
    @Entry public var name: String = "none"
    @Entry var note: String?
    @Entry var action: (Int) -> Int = { $0 + 1 }
    @Entry var paint = Paint()
    @Entry var mixed: Paint = Paint()
}
@MainActor final class Paint { var name = "red" }
extension Transaction { @Entry var source = "app" }
struct Page: View {
    @Environment(\.speed) var speed
    var body: some View { Text("\(speed)") }
}
#Preview { Page() }
#Preview("Named", traits: .sizeThatFitsLayout) {
    @Previewable @State var isOn = false
    Toggle("Switch", isOn: $isOn)
    Page()
}
@Animatable struct Wave: Shape {
    var height: CGFloat, angle: Angle
    var speed = 2.0
    @AnimatableIgnored var isOpen: Bool
    let name = "wave"
    func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: rect.width, height: height)) }
}
@Animatable public struct Counter: View {
    var number: Double
    public var body: some View { Text(verbatim: "\(Int(number))") }
}
@main struct Check {
    static func main() {
        var values = EnvironmentValues()
        precondition(values.speed == 1.5 && values.name == "none" && values.note == nil && values.action(1) == 2)
        (values.speed, values.name, values.note) = (2, "x", "y")
        precondition(values.speed == 2 && values.name == "x" && values.note == "y")
        var transaction = Transaction()
        transaction.source = "test"
        precondition(transaction.source == "test" && Transaction().source == "app")
        var a = Wave(height: 10, angle: .radians(1), isOpen: false)
        var step = Wave(height: 20, angle: .radians(3), speed: 4, isOpen: true).animatableData - a.animatableData
        step.scale(by: 0.5)
        a.animatableData += step
        precondition(a.height == 15 && a.angle.radians == 2 && a.speed == 3 && !a.isOpen && a.animatableData.magnitudeSquared == 225 + 4 + 9)
        precondition((Counter(number: 3) as Any) is any Animatable)
        print("macros work")
    }
}
