// Effects for symbols in image views. How the parts of a symbol move is in symbols/src/effects.c, measured from Apple's simulator;
// uikit/src/SIMSymbolMotions.m plays it.
@_exported import Symbols

public struct UISymbolEffectCompletionContext {
    public let isFinished: Bool
    public private(set) weak var sender: AnyObject?
    public let effect: (any SymbolEffect)?
    public let contentTransition: (any SymbolEffect & ContentTransitionSymbolEffect)?
}
public typealias UISymbolEffectCompletion = @MainActor (UISymbolEffectCompletionContext) -> Void

extension SymbolEffectConfiguration {
    /// The numbers of SimSymbolEffectKind in symbols/.
    fileprivate var number: Int {
        switch kind {
        case .appear, .automatic, .replace: 0
        case .disappear: 1
        case .bounce: 2
        case .breathe: 3
        case .pulse: 4
        case .rotate: 5
        case .scale: 6
        case .wiggle: 7
        case .variableColor: 8
        case .drawOn: 9
        case .drawOff: 10
        }
    }
    /// What `simAddSymbolEffect` takes. `lasts`: it goes on until it is removed, if the options don't say how often it plays.
    fileprivate func numbers(_ options: SymbolEffectOptions, lasts: Bool) -> [NSNumber] {
        var way = 0, angle = 0.0
        switch direction {
        case .up: way = 1
        case .down: way = 2
        case .left, .backward: way = 3
        case .right, .forward: way = 4
        case .clockwise: way = 5
        case .counterClockwise: way = 6
        case .angle(let degrees): way = 7; angle = degrees
        case nil: break
        }
        let scope = layers == .wholeSymbol ? 1 : layers == .individually ? 2 : 0
        var count = lasts || options.repeats == true ? 0 : 1, delay = -1.0
        if let behavior = options.behavior {
            count = behavior.count ?? 0
            // Without a pause, except that a turn has its own way to go on.
            delay = behavior.delay ?? (behavior.isPeriodic || kind == .rotate ? -1 : 0)
        }
        if options.repeats == false { count = 1 }
        let flags = [style == .plain, style == .cumulative, reverses == true, hidesInactive == true].map { $0 ? 1.0 : 0 }
        let values: [Double] = [Double(way), Double(scope), angle, max(options.speed, 0.01), Double(count), delay] + flags
        return values.map { NSNumber(value: $0) }
    }
}

extension UIImageView {
    private func play(_ effect: any SymbolEffect, _ options: SymbolEffectOptions, lasts: Bool, _ animated: Bool, _ completion: UISymbolEffectCompletion?) {
        let e = effect.configuration
        simAddSymbolEffect(e.number, numbers: e.numbers(options, lasts: lasts), animated: animated, completion: told(completion, effect))
    }
    private func told(_ completion: UISymbolEffectCompletion?, _ effect: (any SymbolEffect)?, _ transition: (any SymbolEffect & ContentTransitionSymbolEffect)? = nil) -> ((Bool) -> Void)? {
        guard let completion else { return nil }
        return { [weak self] finished in MainActor.assumeIsolated { completion(.init(isFinished: finished, sender: self, effect: effect, contentTransition: transition)) } }
    }

    public func addSymbolEffect<T: DiscreteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        play(effect, options, lasts: false, animated, completion)
    }
    public func addSymbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        play(effect, options, lasts: true, animated, completion)
    }
    /// Effects of both kinds go on until they are removed, but a bounce and a wiggle play once unless told to repeat.
    public func addSymbolEffect<T: DiscreteSymbolEffect & IndefiniteSymbolEffect & SymbolEffect>(_ effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) {
        let kind = effect.configuration.kind
        play(effect, options, lasts: kind != .bounce && kind != .wiggle, animated, completion)
    }
    private func remove(_ effect: any SymbolEffect, _ animated: Bool, _ completion: UISymbolEffectCompletion?) {
        simRemoveSymbolEffect(effect.configuration.number, animated: animated, completion: told(completion, effect))
    }
    public func removeSymbolEffect<T: DiscreteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeSymbolEffect<T: IndefiniteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeSymbolEffect<T: DiscreteSymbolEffect & IndefiniteSymbolEffect & SymbolEffect>(ofType effect: T, options: SymbolEffectOptions = .default, animated: Bool = true, completion: UISymbolEffectCompletion? = nil) { remove(effect, animated, completion) }
    public func removeAllSymbolEffects(options: SymbolEffectOptions = .default, animated: Bool = true) {
        simRemoveSymbolEffect(-1, animated: animated, completion: nil)
    }
    /// The new symbol comes in where the old one was. What two symbols such as `bell` and `bell.slash` have in common stays.
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ image: UIImage, contentTransition: T, options: SymbolEffectOptions = .default, completion: UISymbolEffectCompletion? = nil) {
        let e = contentTransition.configuration
        // Asking for a direction asks for all of the symbol to change.
        let magic = e.isMagic == true || (e.style == nil && e.layers != .wholeSymbol)
        simReplaceSymbol(with: image, style: e.style == .upUp ? 1 : e.style == .offUp ? 2 : 0, magic: magic, speed: max(options.speed, 0.01), completion: told(completion, nil, contentTransition))
    }
}

extension UIBarButtonItem {
    /// The new symbol is there at once: bars don't animate it yet.
    public func setSymbolImage<T: ContentTransitionSymbolEffect & SymbolEffect>(_ image: UIImage, contentTransition: T, options: SymbolEffectOptions = .default) { self.image = image }
}
