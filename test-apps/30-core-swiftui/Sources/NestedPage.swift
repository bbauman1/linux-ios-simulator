import SwiftUI

/// Buttons inside buttons and rows, and what the accessibility tree says about them.
struct NestedPage: View {
    @State private var last = "nothing"
    var body: some View {
        NavigationStack {
            List {
                Section("Last: \(last)") {
                    Button { last = "outer" } label: { HStack { Text("Outer"); Spacer(); Button { last = "inner" } label: { Image(systemName: "star").accessibilityLabel("Inner") } } }
                    HStack { Text("Row"); Spacer(); Button("First") { last = "first" }.buttonStyle(.borderless); Button("Second") { last = "second" }.buttonStyle(.borderless) }
                    HStack { Text("Plain row"); Spacer(); Button("Third") { last = "third" }; Button("Fourth") { last = "fourth" } }
                    NavigationLink { Text("Page") } label: { HStack { Text("Link"); Spacer(); Button("Fifth") { last = "fifth" }.buttonStyle(.borderless) } }
                    HStack { Text("Tapped row"); Spacer(); Button("Sixth") { last = "sixth" }.buttonStyle(.plain) }.contentShape(.rect).onTapGesture { last = "row" }
                    Toggle(isOn: .constant(true)) { HStack { Text("Switch"); Button("Seventh") { last = "seventh" }.buttonStyle(.borderless) } }
                }
            }
            .navigationTitle("Nested")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
