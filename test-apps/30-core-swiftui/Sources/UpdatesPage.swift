import Combine
import SwiftUI

@Observable private final class Modern { var used = 0; var unused = 0 }
private final class Classic: ObservableObject { @Published var used = 0; @Published var unused = 0 }
private struct Level: EnvironmentKey { static let defaultValue = 0 }
private extension EnvironmentValues { var level: Int { get { self[Level.self] } set { self[Level.self] = newValue } } }

private struct ReadsModern: View { let model: Modern; var body: some View { let _ = Notes.body("modern"); Text("\(model.used)") } }
private struct ReadsClassic: View { @ObservedObject var model: Classic; var body: some View { let _ = Notes.body("classic"); Text("\(model.used)") } }
private struct HoldsClassic: View { let model: Classic; var body: some View { let _ = Notes.body("holds"); Text("holds") } }
private struct TakesValue: View { let value: Int; var body: some View { let _ = Notes.body("value"); Text("\(value)") } }
private struct TakesClosure: View { let action: () -> Void; var body: some View { let _ = Notes.body("closure"); Text("closure") } }
private struct TakesBinding: View { @Binding var value: Int; var body: some View { let _ = Notes.body("binding"); Text("\(value)") } }
private struct Passes: View { @Binding var value: Int; var body: some View { let _ = Notes.body("passes"); TakesBinding(value: $value) } }
private struct ReadsLevel: View { @Environment(\.level) private var level; var body: some View { let _ = Notes.body("level"); Text("\(level)") } }
private struct ReadsScheme: View { @Environment(\.colorScheme) private var scheme; var body: some View { let _ = Notes.body("scheme"); Text(scheme == .dark ? "dark" : "light") } }
private struct Same: View, Equatable {
    let value: Int
    nonisolated static func == (a: Self, b: Self) -> Bool { a.value / 10 == b.value / 10 }
    var body: some View { let _ = Notes.body("equal"); Text("\(value)") }
}

/// Buttons change one thing each. The notes say which bodies ran for it, and when the changes were told.
struct UpdatesPage: View {
    @State private var modern = Modern()
    @StateObject private var classic = Classic()
    var body: some View {
        let _ = Notes.body("page")
        VStack(alignment: .leading, spacing: 4) {
            Parts(modern: modern, classic: classic)
            NotesView()
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
private struct Parts: View {
    let modern: Modern
    let classic: Classic
    @State private var bound = 0
    @State private var level = 0
    @State private var value = 0
    @State private var same = 0

    private func step(_ name: String, _ action: @escaping () -> Void) -> some View { Button(name) { Notes.shared.add("-- \(name)"); action() } }

    var body: some View {
        let _ = Notes.body("parts")
        HStack(spacing: 10) {
            ReadsModern(model: modern)
            ReadsClassic(model: classic)
            HoldsClassic(model: classic)
            TakesValue(value: value)
            TakesClosure { value += 1 }
        }
        HStack(spacing: 10) {
            Passes(value: $bound)
            ReadsLevel()
            ReadsScheme()
            Same(value: value)
            Same(value: value).equatable()
        }
        .environment(\.level, level)
        .onChange(of: value) { Notes.shared.add("value \($0) > \($1)") }
        .onChange(of: bound) { Notes.shared.add("bound \($0) > \($1)") }
        .task(id: value) { Notes.shared.add("task \(value)") }
        HStack(spacing: 14) {
            step("m1") { modern.used += 1 }
            step("m2") { modern.unused += 1 }
            step("c1") { classic.unused += 1 }
            step("b1") { bound += 1 }
            step("l1") { level += 1 }
            step("v1") { value += 1 }
            step("v2") { value += 1; value += 1; bound += 1 }
            step("s1") { same += 1 }
            step("v0") { value = value }
        }
        .font(.system(size: 15))
    }
}
