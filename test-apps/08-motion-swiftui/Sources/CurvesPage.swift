import SwiftUI

struct Lane: Identifiable {
    let id: String
    let animation: Animation
    /// The same timing as a function of seconds, used to draw one still moment.
    let value: (Double) -> Double

    static let all: [Lane] = [
        Lane(id: "linear", animation: .linear(duration: 1)) { UnitCurve.linear.value(at: $0) },
        Lane(id: "easeIn", animation: .easeIn(duration: 1)) { UnitCurve.easeIn.value(at: $0) },
        Lane(id: "easeOut", animation: .easeOut(duration: 1)) { UnitCurve.easeOut.value(at: $0) },
        Lane(id: "easeInOut", animation: .easeInOut(duration: 1)) { UnitCurve.easeInOut.value(at: $0) },
        Lane(id: "smooth", animation: .spring(duration: 1, bounce: 0)) { Spring(duration: 1, bounce: 0).value(target: 1, time: $0) },
        Lane(id: "bouncy", animation: .spring(duration: 1, bounce: 0.3)) { Spring(duration: 1, bounce: 0.3).value(target: 1, time: $0) },
    ]
}

/// Six dots cross the same 280 points in one second, each with its own timing.
/// `-progress 0.5` draws the dots as they are at that many seconds. `-trace YES` writes every frame's positions to Documents.
struct CurvesPage: View {
    @State private var isAtEnd = false
    @State private var trace = Trace()
    private let progress = UserDefaults.standard.object(forKey: "progress") == nil ? nil : UserDefaults.standard.double(forKey: "progress")

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Lane.all) { lane in
                VStack(alignment: .leading, spacing: 6) {
                    Text(lane.id)
                        .font(.system(size: 15))
                        .frame(height: 20)
                        .accessibilityIdentifier("lane-\(lane.id)")
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.secondarySystemFill)).frame(width: 304)
                        Circle().fill(.blue).frame(width: 24)
                            .modifier(Travel(fraction: progress.map(lane.value) ?? (isAtEnd ? 1 : 0), lane: lane.id, trace: trace))
                            .animation(lane.animation, value: isAtEnd)
                    }
                    .frame(height: 24)
                }
                .frame(height: 72, alignment: .top)
            }
            HStack(spacing: 16) {
                Button {
                    trace.start()
                    isAtEnd.toggle()
                } label: {
                    Text("Play").frame(width: 76, height: 30)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("play")
                Text(isAtEnd || progress != nil ? "At end" : "At start").accessibilityIdentifier("state")
            }
            .frame(height: 44)
            .padding(.top, 28)
        }
        .padding(.leading, 16)
        .padding(.top, 80)
    }
}

/// Moves the dot. SwiftUI sets `animatableData` once per frame, which is where the trace reads it.
struct Travel: ViewModifier, Animatable {
    var fraction: Double
    let lane: String
    let trace: Trace

    var animatableData: Double {
        get { fraction }
        set {
            fraction = newValue
            trace.add(newValue, lane: lane)
        }
    }

    func body(content: Content) -> some View { content.offset(x: fraction * 280) }
}

final class Trace {
    private let name: String, seconds: Double
    init(name: String = "curves.trace.json", seconds: Double = 2.5) { (self.name, self.seconds) = (name, seconds) }

    private var began: CFTimeInterval?
    private var samples: [String: [[Double]]] = [:]

    func start() {
        guard UserDefaults.standard.bool(forKey: "trace") else { return }
        samples = [:]
        began = CACurrentMediaTime()
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { self.write() }
    }

    func add(_ value: Double, lane: String) {
        guard let began else { return }
        samples[lane, default: []].append([CACurrentMediaTime() - began, value])
    }

    private func write() {
        began = nil
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        do {
            try encoder.encode(samples).write(to: folder.appendingPathComponent(name))
        } catch {
            assertionFailure("Could not write the trace: \(error)")
        }
    }
}
