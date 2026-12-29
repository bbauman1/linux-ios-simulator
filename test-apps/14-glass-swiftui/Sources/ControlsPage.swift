import SwiftUI

/// Glass button styles and the standard controls over stripes.
struct ControlsPage: View {
    @State private var status = "Ready"
    @State private var level = 0.4
    @State private var isOn = true
    @State private var period = "Day"
    @State private var steps = 0

    var body: some View {
        StripedPage {
            Text(status).accessibilityIdentifier("status").frame(height: 40).offset(x: 200, y: 90)
            Button { status = "Tapped glass" } label: { label("Glass") }
                .buttonStyle(.glass).accessibilityIdentifier("glass").offset(x: 24, y: 150)
            Button { status = "Tapped prominent" } label: { label("Prominent") }
                .buttonStyle(.glassProminent).accessibilityIdentifier("prominent").offset(x: 24, y: 210)
            Button { status = "Tapped clear" } label: { label("Clear") }
                .buttonStyle(.glass(.clear)).accessibilityIdentifier("clear").offset(x: 24, y: 270)
            Button("Heart", systemImage: "heart") { status = "Tapped heart" }
                .labelStyle(.iconOnly).buttonStyle(.glass).accessibilityIdentifier("heart").offset(x: 24, y: 330)
            Slider(value: $level).accessibilityIdentifier("slider").frame(width: 340, height: 40).offset(x: 24, y: 410)
            Toggle("Switch", isOn: $isOn).labelsHidden().accessibilityIdentifier("switch").offset(x: 24, y: 480)
            Picker("Period", selection: $period) {
                ForEach(["Day", "Week", "Month"], id: \.self) { Text($0) }
            }
            .pickerStyle(.segmented).accessibilityIdentifier("segments").frame(width: 340).offset(x: 24, y: 545)
            Stepper("Steps", value: $steps).labelsHidden().accessibilityIdentifier("stepper").offset(x: 24, y: 610)
        }
    }

    private func label(_ title: String) -> some View { Text(title).frame(width: 116, height: 30) }
}
