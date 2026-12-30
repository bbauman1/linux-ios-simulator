import SwiftUI

// -page waves | ring. -time 1.5 stops the clock there, for screenshots.
@main
struct MetalApp: App {
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if UserDefaults.standard.string(forKey: "page") == "ring" { RingPage() } else { WavesPage() }
            }
        }
    }
}

/// A continuous MTKView under SwiftUI's own controls, which change what it draws
struct WavesPage: View {
    @State private var height = 0.5
    @State private var warm = false

    var body: some View {
        VStack(spacing: 20) {
            WavesView(height: Float(height), warm: warm)
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .overlay(alignment: .topLeading) {
                    Text("Waves").font(.title.bold()).foregroundStyle(.white).padding()
                }
                .shadow(radius: 12, y: 6)
            Slider(value: $height).accessibilityIdentifier("height")
            Toggle("Warm colors", isOn: $warm).accessibilityIdentifier("warm")
            // SwiftUI's own use of the same shader library
            Text("Shaded by the same file")
                .font(.title2.bold())
                .colorEffect(ShaderLibrary.default.stripes(.float(8)))
            Spacer()
        }
        .padding()
        .navigationTitle("Metal")
    }
}

/// A view that draws only when its value changes
struct RingPage: View {
    @State private var progress = 0.25

    var body: some View {
        VStack(spacing: 32) {
            RingView(progress: Float(progress)).frame(width: 240, height: 240)
                .overlay { Text(progress, format: .percent.precision(.fractionLength(0))).font(.largeTitle.bold()) }
            Button("Add 25%") { progress = progress < 1 ? progress + 0.25 : 0 }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("add")
        }
        .navigationTitle("Ring")
    }
}
