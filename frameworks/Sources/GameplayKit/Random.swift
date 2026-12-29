import Foundation

public protocol GKRandom: AnyObject {
    func nextInt() -> Int
    func nextInt(upperBound: Int) -> Int
    func nextUniform() -> Float
    func nextBool() -> Bool
}

/// The numbers of a seed are the same in every run, but not the ones that Apple's sources give for it.
open class GKRandomSource: NSObject, GKRandom, NSCopying {
    private static let shared = GKRandomSource()
    open class func sharedRandom() -> GKRandomSource { shared }
    public override init() {}

    /// 64 new random bits. Subclasses in this module replace it.
    func next() -> UInt64 { UInt64.random(in: .min ... .max) }

    open func nextInt() -> Int { Int(Int32(truncatingIfNeeded: next() >> 32)) }
    open func nextInt(upperBound: Int) -> Int {
        guard upperBound > 1 else { return 0 }
        // Leaves out the few numbers at the end that would make small results more likely.
        let bound = UInt64(upperBound), limit = UInt64.max - UInt64.max % bound
        while true { let value = next(); if value < limit { return Int(value % bound) } }
    }
    open func nextUniform() -> Float { Float(next() >> 40) / Float(1 << 24 - 1) }
    open func nextBool() -> Bool { next() >> 63 == 1 }
    open func arrayByShufflingObjects(in array: [Any]) -> [Any] {
        var result = array
        for i in stride(from: result.count - 1, to: 0, by: -1) { result.swapAt(i, nextInt(upperBound: i + 1)) }
        return result
    }
    open func copy(with zone: NSZone? = nil) -> Any { self }
}

/// The 64-bit Mersenne Twister of Matsumoto and Nishimura (MT19937-64).
open class GKMersenneTwisterRandomSource: GKRandomSource {
    open var seed: UInt64 { didSet { restart() } }
    private var state = [UInt64](repeating: 0, count: 312), index = 312

    public override convenience init() { self.init(seed: .random(in: .min ... .max)) }
    public init(seed: UInt64) { self.seed = seed; super.init(); restart() }
    private func restart() {
        state[0] = seed
        for i in 1..<312 { state[i] = 6_364_136_223_846_793_005 &* (state[i - 1] ^ (state[i - 1] >> 62)) &+ UInt64(i) }
        index = 312
    }
    override func next() -> UInt64 {
        if index == 312 {
            for i in 0..<312 {
                let x = (state[i] & 0xFFFF_FFFF_8000_0000) | (state[(i + 1) % 312] & 0x7FFF_FFFF)
                state[i] = state[(i + 156) % 312] ^ (x >> 1) ^ (x & 1 == 0 ? 0 : 0xB502_6F5A_A966_19E9)
            }
            index = 0
        }
        var x = state[index]; index += 1
        x ^= (x >> 29) & 0x5555_5555_5555_5555
        x ^= (x << 17) & 0x71D6_7FFF_EDA6_0000
        x ^= (x << 37) & 0xFFF7_EEE0_0000_0000
        return x ^ (x >> 43)
    }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let copy = GKMersenneTwisterRandomSource(seed: seed); copy.state = state; copy.index = index
        return copy
    }
}

open class GKLinearCongruentialRandomSource: GKRandomSource {
    open var seed: UInt64
    public override convenience init() { self.init(seed: .random(in: .min ... .max)) }
    public init(seed: UInt64) { self.seed = seed }
    override func next() -> UInt64 {
        func step() -> UInt64 { seed = seed &* 0x5DEECE66D &+ 11; return (seed >> 16) & 0xFFFF_FFFF }
        return step() << 32 | step()
    }
    open override func copy(with zone: NSZone? = nil) -> Any { GKLinearCongruentialRandomSource(seed: seed) }
}

open class GKARC4RandomSource: GKRandomSource {
    open var seed: Data { didSet { restart() } }
    private var box = [UInt8](0...255), i: UInt8 = 0, j: UInt8 = 0

    public override convenience init() { self.init(seed: Data((0..<32).map { _ in UInt8.random(in: 0...255) })) }
    public init(seed: Data) { self.seed = seed; super.init(); restart() }
    private func restart() {
        box = [UInt8](0...255); i = 0; j = 0
        let key = seed.isEmpty ? [0] : [UInt8](seed)
        for k in 0..<256 { j = j &+ box[k] &+ key[k % key.count]; box.swapAt(k, Int(j)) }
        j = 0
    }
    private func byte() -> UInt8 {
        i &+= 1; j = j &+ box[Int(i)]; box.swapAt(Int(i), Int(j))
        return box[Int(box[Int(i)] &+ box[Int(j)])]
    }
    override func next() -> UInt64 { (0..<8).reduce(0) { value, _ in value << 8 | UInt64(byte()) } }
    open func dropValues(_ count: Int) { for _ in 0..<count { _ = byte() } }
    open override func copy(with zone: NSZone? = nil) -> Any {
        let copy = GKARC4RandomSource(seed: seed); (copy.box, copy.i, copy.j) = (box, i, j)
        return copy
    }
}

open class GKRandomDistribution: NSObject, GKRandom {
    let source: any GKRandom
    public let lowestValue, highestValue: Int
    open var numberOfPossibleOutcomes: Int { highestValue - lowestValue + 1 }

    public required init(randomSource source: any GKRandom, lowestValue: Int, highestValue: Int) {
        self.source = source; self.lowestValue = lowestValue; self.highestValue = highestValue
    }
    public convenience init(lowestValue: Int, highestValue: Int) { self.init(randomSource: GKRandomSource(), lowestValue: lowestValue, highestValue: highestValue) }
    public convenience init(forDieWithSideCount sides: Int) { self.init(lowestValue: 1, highestValue: sides) }
    open class func d6() -> Self { Self(randomSource: GKRandomSource(), lowestValue: 1, highestValue: 6) }
    open class func d20() -> Self { Self(randomSource: GKRandomSource(), lowestValue: 1, highestValue: 20) }

    open func nextInt() -> Int { lowestValue + source.nextInt(upperBound: numberOfPossibleOutcomes) }
    open func nextInt(upperBound: Int) -> Int {
        guard upperBound > lowestValue else { return lowestValue }
        while true { let value = nextInt(); if value < upperBound { return value } }
    }
    open func nextUniform() -> Float { numberOfPossibleOutcomes < 2 ? 0 : Float(nextInt() - lowestValue) / Float(numberOfPossibleOutcomes - 1) }
    open func nextBool() -> Bool { nextUniform() >= 0.5 }
}

/// Every value comes up once before any comes up again.
open class GKShuffledDistribution: GKRandomDistribution {
    private var left: [Int] = [], last: Int?
    open override func nextInt() -> Int {
        if left.isEmpty {
            left = Array(lowestValue...highestValue)
            for i in stride(from: left.count - 1, to: 0, by: -1) { left.swapAt(i, source.nextInt(upperBound: i + 1)) }
            if left.count > 1, left.last == last { left.swapAt(0, left.count - 1) }
        }
        last = left.removeLast()
        return last!
    }
}

open class GKGaussianDistribution: GKRandomDistribution {
    public let mean, deviation: Float
    public required init(randomSource source: any GKRandom, lowestValue: Int, highestValue: Int) {
        mean = Float(lowestValue + highestValue) / 2; deviation = Float(highestValue - lowestValue) / 6
        super.init(randomSource: source, lowestValue: lowestValue, highestValue: highestValue)
    }
    public init(randomSource source: any GKRandom, mean: Float, deviation: Float) {
        self.mean = mean; self.deviation = deviation
        super.init(randomSource: source, lowestValue: Int((mean - 3 * deviation).rounded()), highestValue: Int((mean + 3 * deviation).rounded()))
    }
    open override func nextInt() -> Int {
        guard deviation > 0 else { return lowestValue }
        while true {
            let u = max(source.nextUniform(), .leastNonzeroMagnitude), v = source.nextUniform()
            let value = Int((mean + deviation * (-2 * Foundation.log(u)).squareRoot() * Foundation.cos(2 * .pi * v)).rounded())
            if (lowestValue...highestValue).contains(value) { return value }
        }
    }
}
