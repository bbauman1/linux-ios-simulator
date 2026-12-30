// Effects for symbols in image views. They move the whole symbol, whichever of its layers they ask for.
// How far and how fast are estimates, the same as in SwiftUI here.
@_exported import Symbols

public struct UISymbolEffectCompletionContext {
    public let isFinished: Bool
    public private(set) weak var sender: AnyObject?
    public let effect: (any SymbolEffect)?
    public let contentTransition: (any SymbolEffect & ContentTransitionSymbolEffect)?
}
public typealias UISymbolEffectCompletion = @MainActor (UISymbolEffectCompletionContext) -> Void

extension UIImageView {
    private func key(_ kind: SymbolEffectConfiguration.Kind) -> String { "symbol.\(kind)" }
    private func animate(_ path: String, _ name: String, duration: Double, count: Float, value: (Double) -> Double) {
        let steps = 24, animation = CAKeyframeAnimation(keyPath: path)
        animation.values = (0...steps).map { NSNumber(value: value(Double($0) / Double(steps))) }
        animation.duration = duration
        animation.repeatCount = count
        layer.add(animation, forKey: name + "." + path)
    }
    /// Goes to a look and keeps it for as long as the effect stays.
    private func hold(_ path: String, _ name: String, from: Double, to: Double, animated: Bool) {
        let animation = CABasicAnimation(keyPath: path)
        animation.fromValue = NSNumber(value: from); animation.toValue = NSNumber(value: to)
        animation.duration = animated ? 0.35 : 0.001
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.fillMode = .forwards
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: name + "." + path)
    }
    private func drop(_ name: String) { for path in ["transform.scale", "transform.rotation.z", "transform.translation.x", "transform.translation.y", "opacity"] { layer.removeAnimation(forKey: name + "." + path) } }

    private func play(_ effect: any SymbolEffect, _ options: SymbolEffectOptions, lasts: Bool, animated: Bool, _ completion: UISymbolEffectCompletion?) {
        let e = effect.configuration, name = key(e.kind), pi = Double.pi
        CATransaction.begin()
        if let completion {
            CATransaction.setCompletionBlock { [weak self] in MainActor.assumeIsolated { completion(.init(isFinished: true, sender: self, effect: effect, contentTransition: nil)) } }
        }
        defer { CATransaction.commit() }
        drop(name)
        let speed = max(options.speed, 0.01)
        let times: Float = options.repeats == false ? 1 : options.behavior.map { $0.count.map(Float.init) ?? .infinity } ?? (lasts || options.repeats == true ? .infinity : 1)
        switch e.kind {
        case .appear, .drawOn:
            drop(key(.disappear)); drop(key(.drawOff))
            hold("transform.scale", name, from: 0.5, to: 1, animated: animated); hold("opacity", name, from: 0, to: Double(layer.opacity), animated: animated)
        case .disappear, .drawOff:
            drop(key(.appear)); drop(key(.drawOn))
            hold("transform.scale", name, from: 1, to: 0.5, animated: animated); hold("opacity", name, from: Double(layer.opacity), to: 0, animated: animated)
        case .scale: hold("transform.scale", name, from: 1, to: e.direction == .down ? 0.8 : 1.2, animated: animated)
        case _ where !animated: break
        case .bounce: animate("transform.scale", name, duration: 0.6 / speed, count: times) { 1 + (e.direction == .down ? -0.15 : 0.2) * sin($0 * 2 * pi) * (1 - $0) }
        case .breathe:
            animate("transform.scale", name, duration: 1.4 / speed, count: times) { 1 + 0.1 * sin($0 * pi) }
            if e.style == .pulse { animate("opacity", name, duration: 1.4 / speed, count: times) { 1 - 0.4 * sin($0 * pi) } }
        case .pulse, .variableColor: animate("opacity", name, duration: 1.4 / speed, count: times) { 1 - 0.65 * sin($0 * pi) }
        case .rotate: animate("transform.rotation.z", name, duration: 1.2 / speed, count: times) { 2 * pi * $0 * (e.direction == .counterClockwise ? -1 : 1) }
        case .wiggle:
            let swing = { (t: Double) in sin(t * 4 * pi) * (1 - t) }
            switch e.direction {
            case .up, .down: animate("transform.translation.y", name, duration: 0.6 / speed, count: times) { 3 * swing($0) }
            case .left, .right, .forward, .backward: animate("transform.translation.x", name, duration: 0.6 / speed, count: times) { 3 * swing($0) }
            default: animate("transform.rotation.z", name, duration: 0.6 / speed, count: times) { 12 * pi / 180 * swing($0) }
            }
        case .replace, .automatic: break
        }
    }

    public func addSymbolEffect<T: DiscreteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        play(effect, options, lasts: false, animated: animated, completion)
    }
    public func addSymbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        play(effect, options, lasts: true, animated: animated, completion)
    }
    /// Effects of both kinds go on until they are removed, but a bounce, a wiggle and a turn play once unless told to repeat.
    public func addSymbolEffect<T: DiscreteSymbolEffect & IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        let kind = effect.configuration.kind
        play(effect, options, lasts: kind != .bounce && kind != .wiggle && kind != .rotate, animated: animated, completion)
    }
    private func remove(_ effect: any SymbolEffect, _ animated: Bool, _ completion: UISymbolEffectCompletion?) {
        let kind = effect.configuration.kind, name = key(kind)
        let held = layer.animation(forKey: name + ".transform.scale") != nil
        drop(name)
        if animated, held, kind == .disappear || kind == .drawOff || kind == .scale {
            let small = kind == .scale ? (effect.configuration.direction == .down ? 0.8 : 1.2) : 0.5
            animate("transform.scale", name, duration: 0.35, count: 1) { small + (1 - small) * $0 }
            if kind != .scale { animate("opacity", name, duration: 0.35, count: 1) { $0 } }
        }
        completion?(.init(isFinished: true, sender: self, effect: effect, contentTransition: nil))
    }
    public func removeSymbolEffect<T: DiscreteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeSymbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeSymbolEffect<T: DiscreteSymbolEffect & IndefiniteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) {
        for kind: SymbolEffectConfiguration.Kind in [.appear, .disappear, .bounce, .breathe, .pulse, .rotate, .scale, .wiggle, .variableColor, .drawOn, .drawOff] { drop(key(kind)) }
    }
    /// The new symbol fades and grows in where the old one was.
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ image: UIImage, contentTransition: T, options: SymbolEffectOptions = .default, completion: UISymbolEffectCompletion? = nil) {
        self.image = image
        CATransaction.begin()
        if let completion {
            CATransaction.setCompletionBlock { [weak self] in MainActor.assumeIsolated { completion(.init(isFinished: true, sender: self, effect: nil, contentTransition: contentTransition)) } }
        }
        let duration = 0.3 / max(options.speed, 0.01)
        animate("transform.scale", key(.replace), duration: duration, count: 1) { 0.6 + 0.4 * $0 }
        animate("opacity", key(.replace), duration: duration, count: 1) { $0 }
        CATransaction.commit()
    }
}
