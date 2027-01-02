import SwiftUI

/// How far colors reach while the keyboard is up. On iOS 27 it is see-through, so it shows what goes on below it.
/// Needs the on-screen keyboard.
struct KeyboardFillsPage: View {
    let mode: String
    @State private var text = ""

    private var field: some View {
        VStack(spacing: 20) {
            TextField("Name", text: $text).textFieldStyle(.roundedBorder).accessibilityIdentifier("name")
            Text(mode)
            Spacer()
            Text("End").frame(maxWidth: .infinity).background(.white)
        }
        .padding()
    }

    var body: some View {
        switch mode {
        case "style": field.background(Color.orange)
        case "view": field.background { Color.orange }
        case "ignoring": field.background { Color.orange.ignoresSafeArea() }
        case "container": field.background { Color.orange.ignoresSafeArea(.container) }
        case "bar-view": field.safeAreaInset(edge: .bottom) { Text("Bar").frame(maxWidth: .infinity).background { Color.orange.ignoresSafeArea() } }
        default: field.safeAreaInset(edge: .bottom) { Text("Bar").frame(maxWidth: .infinity).background(.orange, ignoresSafeAreaEdges: .bottom) }
        }
    }
}
