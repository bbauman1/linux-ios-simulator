// Uses the macros of a built module. scripts/embedded-check.sh runs it.
import SwiftUI

extension EnvironmentValues {
    @Entry var speed = 1.5
    @Entry public var name: String = "none"
    @Entry var note: String?
    @Entry var action: (Int) -> Int = { $0 + 1 }
}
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
@main struct Check {
    static func main() {
        var values = EnvironmentValues()
        precondition(values.speed == 1.5 && values.name == "none" && values.note == nil && values.action(1) == 2)
        (values.speed, values.name, values.note) = (2, "x", "y")
        precondition(values.speed == 2 && values.name == "x" && values.note == "y")
        var transaction = Transaction()
        transaction.source = "test"
        precondition(transaction.source == "test" && Transaction().source == "app")
        print("macros work")
    }
}
