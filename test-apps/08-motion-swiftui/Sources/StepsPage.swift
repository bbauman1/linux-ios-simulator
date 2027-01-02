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

/// One phase animator at a time, chosen with `-lane`, to see how long it rests between its phases when nothing else moves.
struct PhasesPage: View {
    private let lane = UserDefaults.standard.string(forKey: "lane") ?? "ease"
    @State private var runs = 0
    @State private var far = 0.0
    @State private var trace = Trace(name: "phases-\(UserDefaults.standard.string(forKey: "lane") ?? "ease").trace.json", seconds: 6)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StepLane(lane) { dot in
                switch lane {
                case "short": phases(dot, .easeInOut(duration: 0.2))
                case "long": phases(dot, .easeInOut(duration: 0.8))
                case "linear": phases(dot, .linear(duration: 0.4))
                case "default": phases(dot, .default)
                case "bouncy": phases(dot, .spring(duration: 0.5, bounce: 0.4))
                case "none": phases(dot, nil)
                case "endless":
                    dot.phaseAnimator([0, 0.5, 1]) { $0.modifier(Travel(fraction: $1, lane: lane, trace: trace)) } animation: { _ in .easeInOut(duration: 0.4) }
                case "two": dot.phaseAnimator([0, 1], trigger: runs) { $0.modifier(Travel(fraction: $1, lane: lane, trace: trace)) } animation: { _ in .easeInOut(duration: 0.4) }
                case "plain": plain(dot, [0, 0.5, 1], .easeInOut(duration: 0.4))
                case "plain-two": plain(dot, [0, 1], .easeInOut(duration: 0.4))
                case "plain-five": plain(dot, [0, 0.25, 0.5, 0.75, 1], .easeInOut(duration: 0.4))
                case "plain-default": plain(dot, [0, 0.5, 1], .default)
                case "plain-none": plain(dot, [0, 0.5, 1], nil)
                case "plain-endless":
                    dot.phaseAnimator([0, 1]) { view, phase in
                        let _ = trace.add(phase, lane: lane)
                        view.offset(x: phase * 280)
                    } animation: { _ in .easeInOut(duration: 0.4) }
                default: phases(dot, .easeInOut(duration: 0.4))
                }
            }
            // Moves for two seconds in "beside", from the same tap.
            StepLane("other") { $0.modifier(Travel(fraction: far, lane: "other", trace: trace)).animation(.linear(duration: 2), value: far) }
            PageButton(title: "Play", id: "play") {
                trace.start()
                runs += 1
                if lane == "beside" { far = 1 }
            }
            .padding(.top, 20)
        }
        .padding(.leading, 16)
        .padding(.top, 70)
    }

    /// Without a modifier of our own. The trace has the moment of every new phase.
    private func plain(_ dot: AnyView, _ all: [Double], _ animation: Animation?) -> some View {
        dot.phaseAnimator(all, trigger: runs) { view, phase in
            let _ = trace.add(phase, lane: lane)
            view.offset(x: phase * 280)
        } animation: { _ in animation }
    }
    private func phases(_ dot: AnyView, _ animation: Animation?) -> some View {
        dot.phaseAnimator([0, 0.5, 1], trigger: runs) { $0.modifier(Travel(fraction: $1, lane: lane, trace: trace)) } animation: { _ in animation }
    }
}
