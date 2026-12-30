import Foundation

/// Views and modifiers with animatable data of their own: their body runs again for every frame,
/// with data between the old and the new. Like in `Animator`, every change adds the distance that
/// is still to go.
@MainActor
class AnimatedValue {
    static func make(for value: Any) -> AnimatedValue? {
        func open<A: Animatable>(_ value: A) -> AnimatedValue? { A.AnimatableData.self == EmptyAnimatableData.self ? nil : AnimatedData<A>() }
        return (value as? any Animatable).flatMap { open($0) }
    }
    func change(from old: Any, to new: Any, _ animation: Animation?) {}
    /// The value to show instead of the final one.
    func current(_ target: Any) -> Any { target }
    /// Changes start when the first frame that knows the time shows them.
    func advance(to time: Double) {}
    func start(at time: Double) {}
    var isOver: Bool { true }
}
private final class AnimatedData<A: Animatable>: AnimatedValue {
    private struct Motion { let delta: A.AnimatableData, animation: Animation; var start: Double? }
    private var motions: [Motion] = [], time = 0.0

    override func change(from old: Any, to new: Any, _ animation: Animation?) {
        let delta = (old as! A).animatableData - (new as! A).animatableData
        guard delta != .zero else { return }
        // Any change ends what repeats forever.
        motions.removeAll { $0.animation.duration == .infinity }
        guard let animation, animation.duration > 0 else { return }
        motions.append(Motion(delta: delta, animation: animation))
    }
    override func current(_ target: Any) -> Any {
        var value = target as! A, data = value.animatableData
        for motion in motions {
            var rest = motion.delta
            rest.scale(by: 1 - (motion.start.map { motion.animation.progress(at: time - $0) } ?? 0))
            data += rest
        }
        value.animatableData = data
        return value
    }
    override func advance(to time: Double) {
        start(at: time)
        self.time = time
        motions.removeAll { time - $0.start! >= $0.animation.duration }
    }
    override func start(at time: Double) { for index in motions.indices where motions[index].start == nil { motions[index].start = time } }
    override var isOver: Bool { motions.isEmpty }
}
/// A view that stands for something else that may be animatable.
@MainActor
protocol AnimatableContainer { var animatable: Any { get set } }
