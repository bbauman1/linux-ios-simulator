import SwiftUI

/// Dots that move in several steps: phase animators, keyframes, and animations that are sent elsewhere, delayed, repeated or sped up on the way.
/// `-trace YES` writes every frame's positions to Documents.
struct StepsPage: View {
    @State private var runs = 0
    @State private var target = 0.0
    @State private var late = 0.0
    @State private var trace = Trace(name: "steps.trace.json", seconds: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepLane("phases") { dot in
                dot.phaseAnimator([0, 0.5, 1], trigger: runs) { view, phase in
                    view.modifier(Travel(fraction: phase, lane: "phases", trace: trace))
                } animation: { _ in .easeInOut(duration: 0.4) }
            }
            StepLane("phases-default") { dot in
                dot.phaseAnimator([0, 1, 0.5], trigger: runs) { view, phase in
                    view.modifier(Travel(fraction: phase, lane: "phases-default", trace: trace))
                }
            }
            StepLane("phases-bouncy") { dot in
                dot.phaseAnimator([0, 1, 0.5], trigger: runs) { view, phase in
                    view.modifier(Travel(fraction: phase, lane: "phases-bouncy", trace: trace))
                } animation: { _ in .spring(duration: 0.5, bounce: 0.4) }
            }
            StepLane("keys-cubic") { dot in
                dot.keyframeAnimator(initialValue: 0.0, trigger: runs) { view, value in
                    let _ = trace.add(value, lane: "keys-cubic")
                    view.offset(x: value * 280)
                } keyframes: { _ in
                    CubicKeyframe(0.8, duration: 0.5)
                    CubicKeyframe(0.3, duration: 0.4)
                    CubicKeyframe(1, duration: 0.6)
                }
            }
            StepLane("keys-spring") { dot in
                dot.keyframeAnimator(initialValue: 0.0, trigger: runs) { view, value in
                    let _ = trace.add(value, lane: "keys-spring")
                    view.offset(x: value * 280)
                } keyframes: { _ in
                    SpringKeyframe(1, duration: 0.4, spring: .bouncy)
                    SpringKeyframe(0.4, spring: .smooth)
                }
            }
            StepLane("keys-mixed") { dot in
                dot.keyframeAnimator(initialValue: 0.0, trigger: runs) { view, value in
                    let _ = trace.add(value, lane: "keys-mixed")
                    view.offset(x: value * 280)
                } keyframes: { _ in
                    LinearKeyframe(0.5, duration: 0.3)
                    CubicKeyframe(0.9, duration: 0.3)
                    LinearKeyframe(0.6, duration: 0.3, timingCurve: .easeIn)
                    MoveKeyframe(0.1)
                    SpringKeyframe(1, duration: 0.5)
                }
            }
            // Sent to another place after 0.25 seconds, while they still move.
            StepLane("turned-spring") { $0.modifier(Travel(fraction: target, lane: "turned-spring", trace: trace)).animation(.spring(duration: 0.6, bounce: 0.2), value: target) }
            StepLane("turned-ease") { $0.modifier(Travel(fraction: target, lane: "turned-ease", trace: trace)).animation(.easeInOut(duration: 0.6), value: target) }
            StepLane("delayed") { $0.modifier(Travel(fraction: late, lane: "delayed", trace: trace)).animation(.easeOut(duration: 0.5).delay(0.3), value: late) }
            StepLane("repeated") { $0.modifier(Travel(fraction: late, lane: "repeated", trace: trace)).animation(.easeInOut(duration: 0.4).repeatCount(3, autoreverses: true), value: late) }
            StepLane("fast") { $0.modifier(Travel(fraction: late, lane: "fast", trace: trace)).animation(.spring(duration: 1, bounce: 0.3).speed(2), value: late) }
            PageButton(title: "Play", id: "play") {
                trace.start()
                runs += 1
                (target, late) = (1, 1)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { target = 0.3 }
            }
            .padding(.top, 20)
        }
        .padding(.leading, 16)
        .padding(.top, 70)
    }
}

/// A name above a dot on its rail.
private struct StepLane<Dot: View>: View {
    let name: String
    let dot: (AnyView) -> Dot

    init(_ name: String, @ViewBuilder dot: @escaping (AnyView) -> Dot) { (self.name, self.dot) = (name, dot) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.system(size: 13)).frame(height: 16).accessibilityIdentifier("lane-\(name)")
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.secondarySystemFill)).frame(width: 304)
                dot(AnyView(Circle().fill(.blue).frame(width: 20)))
            }
            .frame(height: 20)
        }
        .frame(height: 56, alignment: .top)
    }
}
