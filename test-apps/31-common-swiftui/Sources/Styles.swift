import SwiftUI

private struct Stacked: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 2) { configuration.icon.foregroundStyle(.red); configuration.title.font(.caption) }
    }
}

private struct Bar: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            configuration.label
            ZStack(alignment: .leading) {
                Capsule().fill(.gray.opacity(0.3))
                Capsule().fill(.green).frame(width: 200 * (configuration.fractionCompleted ?? 0))
            }
            .frame(width: 200, height: 10)
            configuration.currentValueLabel
        }
    }
}

private struct Boxed: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack { configuration.label.bold(); configuration.content }.padding(8).border(.blue)
    }
}

/// Labels, progress and groups, in the system's styles and in an app's own.
struct StylesPage: View {
    @State private var name = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 18) {
                Label("Star", systemImage: "star").labelStyle(.titleAndIcon)
                Label("Star", systemImage: "star").labelStyle(.iconOnly)
                Label("Star", systemImage: "star").labelStyle(.titleOnly)
                Label("Star", systemImage: "star").labelStyle(Stacked())
            }
            Label { Text("Two lines\nof a title") } icon: { Circle().fill(.orange).frame(width: 30, height: 30) }
            Label("Large", systemImage: "star").font(.title)
            ProgressView(value: 0.4)
            ProgressView("Loading", value: 30, total: 50)
            ProgressView(value: 0.7) { Text("Files") } currentValueLabel: { Text("7 of 10") }.tint(.red)
            ProgressView("Own", value: 0.6).progressViewStyle(Bar())
            HStack(spacing: 24) {
                ProgressView().progressViewStyle(.circular)
                ProgressView(value: 0.3).progressViewStyle(.circular)
                ProgressView("Waiting").controlSize(.large)
                ProgressView().tint(.red)
            }
            GroupBox("Title") { Text("Inside") }
            GroupBox { Text("No title") }
            GroupBox("Own") { Text("content") }.groupBoxStyle(Boxed())
            TextField("Name", text: $name).textFieldStyle(RoundedBorderTextFieldStyle())
            TextField("Plain", text: $name).textFieldStyle(PlainTextFieldStyle())
        }
        .padding()
    }
}

private struct Check: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
                configuration.label
                if configuration.isMixed { Text("mixed") }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Switches, pickers and steppers.
struct TogglesPage: View {
    @State private var on = true
    @State private var flags = [true, false]
    @State private var choice = 1
    @State private var count = 3
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle("Switch", isOn: $on)
            Toggle("Red", isOn: $on).tint(.red)
            Toggle("No label", isOn: $on).labelsHidden()
            Toggle("Own style", isOn: $on).toggleStyle(Check())
            Toggle("Several", sources: $flags, isOn: \.self).toggleStyle(Check())
            Toggle("As a button", isOn: $on).toggleStyle(ButtonToggleStyle())
            Toggle("Not available", isOn: $on).disabled(true)
            Picker("Size", selection: $choice) { Text("Small").tag(0); Text("Medium").tag(1); Text("Large").tag(2) }.pickerStyle(SegmentedPickerStyle())
            Picker("Icons", selection: $choice) { Image(systemName: "star").tag(0); Image(systemName: "heart").tag(1) }.pickerStyle(.segmented).frame(width: 140)
            Picker("Menu", selection: $choice) { Text("Small").tag(0); Text("Medium").tag(1) }
            Stepper("Count: \(count)", value: $count, in: 0...3)
            Stepper { Text("Own\ntwo lines") } onIncrement: { count += 1 } onDecrement: { count -= 1 }
            Slider(value: .constant(0.3)) { Text("Volume") } minimumValueLabel: { Text("0") } maximumValueLabel: { Text("10") }
            Text("on \(on ? "yes" : "no"), flags \(flags.map { $0 ? "1" : "0" }.joined()), count \(count)")
        }
        .padding()
    }
}
