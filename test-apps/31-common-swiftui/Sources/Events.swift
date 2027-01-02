import SwiftUI

@MainActor private final class Log {
    static let shared = Log()
    var lines: [String] = []
    func add(_ s: String) { if lines.count < 60 { lines.append(s) } }
}

private final class Model: ObservableObject { @Published var count = 0 }

/// A property of an app's own that hears before each body.
@propertyWrapper
private struct Counted: DynamicProperty {
    let name: String
    @State private var value = 0
    var wrappedValue: Int { get { value } nonmutating set { value = newValue } }
    func update() { MainActor.assumeIsolated { Log.shared.add("update \(name)") } }
}

private struct Child: View {
    @EnvironmentObject private var model: Model
    @Counted(name: "child") private var own
    var body: some View {
        let _ = Log.shared.add("child body \(model.count) \(own)")
        Button("Own \(own)") { own += 1 }
    }
}

private struct Steady: View {
    let text: String
    var body: some View { let _ = Log.shared.add("steady body"); Text(text) }
}

struct EventsPage: View {
    @StateObject private var model = Model()
    @State private var value = 0
    @State private var shown: [String] = []
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Button("Count") { model.count += 1 }
                Button("Value") { value += 1; value += 1 }
                Button("Animated") {
                    var t = Transaction(animation: .linear(duration: 0.1)); t.disablesAnimations = false
                    withTransaction(t) { value += 1 }
                }
                Button("Same") { value = value }
                Button("Show") { shown = Log.shared.lines }
            }
            Child().environmentObject(model)
            Steady(text: "steady")
            Text("value \(value)")
                .transaction { Log.shared.add("transaction \($0.animation == nil ? "none" : "animated")") }
                .onChange(of: value) { old, new in Log.shared.add("change \(old) \(new)") }
                .onChange(of: value, initial: true) { Log.shared.add("change initial \(value)") }
                .onReceive(model.$count) { Log.shared.add("receive \($0)") }
            ForEach(Array(shown.enumerated()), id: \.offset) { Text("\($0.offset + 1) \($0.element)").font(.system(size: 9)).frame(height: 10) }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
