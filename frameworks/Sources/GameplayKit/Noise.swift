import Foundation
@_exported import simd

// Procedural noise: sources make a field of numbers in space, noises change and join fields, maps sample a flat part.
// The numbers for a seed are ours: they look like GameplayKit's but aren't the same.

open class GKNoiseSource: NSObject, @unchecked Sendable {
    public override init() { super.init() }
    func value(_ p: SIMD3<Double>) -> Double { 0 }
}

/// A number from -1 to 1 for a corner of a grid
private func scatter(_ x: Int, _ y: Int, _ z: Int, _ seed: Int32) -> Double { Double(mixed(x, y, z, seed) >> 11) / Double(1 << 52) - 1 }
private func mixed(_ x: Int, _ y: Int, _ z: Int, _ seed: Int32) -> UInt64 {
    var h = UInt64(bitPattern: Int64(x)) &* 0x9E37_79B9_7F4A_7C15 ^ UInt64(bitPattern: Int64(y)) &* 0xC2B2_AE3D_27D4_EB4F
    h ^= UInt64(bitPattern: Int64(z)) &* 0x1656_67B1_9E37_79F9 ^ UInt64(bitPattern: Int64(seed)) &* 0xD6E8_FEB8_6659_FD93
    h = (h ^ h >> 30) &* 0xBF58_476D_1CE4_E5B9; h = (h ^ h >> 27) &* 0x94D0_49BB_1331_11EB
    return h ^ h >> 31
}
private func whole(_ v: Double) -> Int { Int(max(min(v.rounded(.down), 1e15), -1e15)) }
/// Smooth noise: slopes at the corners of a grid, and what lies between them
private func smoothNoise(_ p: SIMD3<Double>, _ seed: Int32) -> Double {
    let x = whole(p.x), y = whole(p.y), z = whole(p.z), t = SIMD3(p.x - Double(x), p.y - Double(y), p.z - Double(z)), s = t * t * t * (t * (t * 6 - 15) + 10)
    func corner(_ i: Int, _ j: Int, _ k: Int) -> Double {
        let h = mixed(x + i, y + j, z + k, seed), d = t - SIMD3(Double(i), Double(j), Double(k))
        // One of twelve directions, from the middle of a cube to its edges
        let a = h & 1 == 0 ? 1.0 : -1, b = h & 2 == 0 ? 1.0 : -1
        switch (h >> 2) % 3 { case 0: return a * d.x + b * d.y; case 1: return a * d.x + b * d.z; default: return a * d.y + b * d.z }
    }
    func along(_ j: Int, _ k: Int) -> Double { let a = corner(0, j, k); return a + (corner(1, j, k) - a) * s.x }
    let low = along(0, 0), high = along(0, 1), front = low + (along(1, 0) - low) * s.y, back = high + (along(1, 1) - high) * s.y
    return front + (back - front) * s.z
}

open class GKCoherentNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var frequency: Double, octaveCount: Int, lacunarity: Double, seed: Int32
    init(_ frequency: Double, _ octaves: Int, _ lacunarity: Double, _ seed: Int32) { self.frequency = frequency; octaveCount = octaves; self.lacunarity = lacunarity; self.seed = seed; super.init() }
    /// Adds finer and finer noise. `make` gets the noise of each octave and its number.
    func octaves(_ p: SIMD3<Double>, _ each: (Double, Int) -> Void) {
        var q = p * frequency
        for i in 0..<max(octaveCount, 0) { each(smoothNoise(q, seed &+ Int32(i)), i); q *= lacunarity }
    }
}
open class GKPerlinNoiseSource: GKCoherentNoiseSource, @unchecked Sendable {
    open var persistence: Double
    public convenience init() { self.init(frequency: 1, octaveCount: 6, persistence: 0.5, lacunarity: 2, seed: 0) }
    public init(frequency: Double, octaveCount: Int, persistence: Double, lacunarity: Double, seed: Int32) { self.persistence = persistence; super.init(frequency, octaveCount, lacunarity, seed) }
    override func value(_ p: SIMD3<Double>) -> Double { var sum = 0.0, share = 1.0; octaves(p) { v, _ in sum += v * share; share *= persistence }; return sum }
}
open class GKBillowNoiseSource: GKCoherentNoiseSource, @unchecked Sendable {
    open var persistence: Double
    public convenience init() { self.init(frequency: 1, octaveCount: 6, persistence: 0.5, lacunarity: 2, seed: 0) }
    public init(frequency: Double, octaveCount: Int, persistence: Double, lacunarity: Double, seed: Int32) { self.persistence = persistence; super.init(frequency, octaveCount, lacunarity, seed) }
    override func value(_ p: SIMD3<Double>) -> Double { var sum = 0.5, share = 1.0; octaves(p) { v, _ in sum += (2 * abs(v) - 1) * share; share *= persistence }; return sum }
}
open class GKRidgedNoiseSource: GKCoherentNoiseSource, @unchecked Sendable {
    public convenience init() { self.init(frequency: 1, octaveCount: 6, lacunarity: 2, seed: 0) }
    public init(frequency: Double, octaveCount: Int, lacunarity: Double, seed: Int32) { super.init(frequency, octaveCount, lacunarity, seed) }
    /// Sharp where the noise crosses zero. Finer noise counts most on the ridges.
    override func value(_ p: SIMD3<Double>) -> Double {
        var sum = 0.0, weight = 1.0, share = 1.0
        octaves(p) { v, _ in let ridge = (1 - abs(v)) * (1 - abs(v)) * weight; weight = min(max(ridge * 2, 0), 1); sum += ridge * share; share /= max(lacunarity, 1e-6) }
        return sum * 1.25 - 1
    }
}
open class GKVoronoiNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var frequency: Double, displacement: Double, isDistanceEnabled: Bool, seed: Int32
    public override convenience init() { self.init(frequency: 1, displacement: 1, distanceEnabled: false, seed: 0) }
    public required init(frequency: Double, displacement: Double, distanceEnabled: Bool, seed: Int32) { self.frequency = frequency; self.displacement = displacement; isDistanceEnabled = distanceEnabled; self.seed = seed; super.init() }
    open class func voronoiNoise(withFrequency frequency: Double, displacement: Double, distanceEnabled: Bool, seed: Int32) -> Self { self.init(frequency: frequency, displacement: displacement, distanceEnabled: distanceEnabled, seed: seed) }
    override func value(_ p: SIMD3<Double>) -> Double {
        let q = p * frequency, x = whole(q.x), y = whole(q.y), z = whole(q.z); var near = Double.infinity, cell = (0, 0, 0)
        for k in (z - 2)...(z + 2) { for j in (y - 2)...(y + 2) { for i in (x - 2)...(x + 2) {
            let point = SIMD3(Double(i) + (scatter(i, j, k, seed) + 1) / 2, Double(j) + (scatter(i, j, k, seed &+ 1) + 1) / 2, Double(k) + (scatter(i, j, k, seed &+ 2) + 1) / 2), far = simd_length_squared(point - q)
            if far < near { near = far; cell = (i, j, k) }
        } } }
        return (isDistanceEnabled ? near.squareRoot() * 3.0.squareRoot() - 1 : 0) + displacement * scatter(cell.0, cell.1, cell.2, seed &+ 3)
    }
}
open class GKConstantNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var value: Double
    public override convenience init() { self.init(value: 0) }
    public required init(value: Double) { self.value = value; super.init() }
    open class func constantNoise(withValue value: Double) -> Self { self.init(value: value) }
    override func value(_ p: SIMD3<Double>) -> Double { value }
}
open class GKCheckerboardNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var squareSize: Double
    public override convenience init() { self.init(squareSize: 1) }
    public required init(squareSize: Double) { self.squareSize = squareSize; super.init() }
    open class func checkerboardNoise(withSquareSize squareSize: Double) -> Self { self.init(squareSize: squareSize) }
    override func value(_ p: SIMD3<Double>) -> Double { let q = p / max(squareSize, 1e-9); return (whole(q.x) ^ whole(q.y) ^ whole(q.z)) & 1 == 0 ? 1 : -1 }
}
/// 1 on every shell and -1 halfway to the next
private func shells(_ far: Double) -> Double { let t = far - far.rounded(.down); return 1 - min(t, 1 - t) * 4 }
open class GKCylindersNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var frequency: Double
    public override convenience init() { self.init(frequency: 1) }
    public required init(frequency: Double) { self.frequency = frequency; super.init() }
    open class func cylindersNoise(withFrequency frequency: Double) -> Self { self.init(frequency: frequency) }
    override func value(_ p: SIMD3<Double>) -> Double { shells(hypot(p.x, p.y) * frequency) }
}
open class GKSpheresNoiseSource: GKNoiseSource, @unchecked Sendable {
    open var frequency: Double
    public override convenience init() { self.init(frequency: 1) }
    public required init(frequency: Double) { self.frequency = frequency; super.init() }
    open class func spheresNoise(withFrequency frequency: Double) -> Self { self.init(frequency: frequency) }
    override func value(_ p: SIMD3<Double>) -> Double { shells(simd_length(p) * frequency) }
}

open class GKNoise: NSObject, @unchecked Sendable {
    typealias Field = (SIMD3<Double>) -> Double
    private(set) var field: Field
    /// Colors for noise from -1 to 1 as red, green, blue and alpha.
    var _gradient: [(at: Double, color: SIMD4<Double>)] = [(-1, .init(0, 0, 0, 1)), (1, .init(1, 1, 1, 1))]

    public init(_ noiseSource: GKNoiseSource) { field = { noiseSource.value($0) }; super.init() }
    /*@nonobjc*/ public convenience init(noiseSource: GKNoiseSource) { self.init(noiseSource) }
    public override convenience init() { self.init(GKNoiseSource()) }
    /// Chooses among noises by the value of another: the range from -1 to 1 is shared equally, or cut at the boundaries, with a soft change around each.
    public convenience init(componentNoises noises: [GKNoise], selectionNoise: GKNoise) {
        let count = max(noises.count, 1); self.init(componentNoises: noises, selectionNoise: selectionNoise, componentBoundaries: (1..<max(count, 1)).map { NSNumber(value: -1 + 2 * Double($0) / Double(count)) }, boundaryBlendDistances: [])
    }
    public convenience init(componentNoises noises: [GKNoise], selectionNoise: GKNoise, componentBoundaries: [NSNumber], boundaryBlendDistances: [NSNumber]) {
        self.init()
        let fields = noises.map(\.field), pick = selectionNoise.field, edges = componentBoundaries.map(\.doubleValue), soft = boundaryBlendDistances.map(\.doubleValue)
        guard let first = fields.first else { return }
        field = { p in
            let v = pick(p); var out = first(p)
            for (i, edge) in edges.enumerated() where i + 1 < fields.count {
                let reach = i < soft.count ? soft[i] : 0; if v < edge - reach { break }
                if v >= edge + reach { out = fields[i + 1](p) } else { let t = (v - edge + reach) / (2 * reach), s = t * t * (3 - 2 * t); out += (fields[i + 1](p) - out) * s }
            }
            return out
        }
    }

    private func change(_ make: @escaping (Double) -> Double) { let old = field; field = { make(old($0)) } }
    private func join(_ other: GKNoise, _ make: @escaping (Double, Double) -> Double) { let old = field, more = other.field; field = { make(old($0), more($0)) } }
    private func place(_ make: @escaping (SIMD3<Double>) -> SIMD3<Double>) { let old = field; field = { old(make($0)) } }

    open func applyAbsoluteValue() { change(abs) }
    open func invert() { change(-) }
    open func raiseToPower(_ power: Double) { change { pow(abs(($0 + 1) / 2), power) * 2 - 1 } }
    open func clamp(lowerBound: Double, upperBound: Double) { change { min(max($0, lowerBound), upperBound) } }
    /// A smooth curve through the points
    open func remapValues(toCurveWithControlPoints controlPoints: [NSNumber: NSNumber]) {
        let p = controlPoints.map { ($0.key.doubleValue, $0.value.doubleValue) }.sorted { $0.0 < $1.0 }; guard p.count > 1 else { return }
        change { v in
            if v <= p[0].0 { return p[0].1 }; if v >= p[p.count - 1].0 { return p[p.count - 1].1 }
            let i = p.firstIndex { $0.0 > v }! - 1, t = (v - p[i].0) / (p[i + 1].0 - p[i].0), a = p[max(i - 1, 0)].1, b = p[i].1, c = p[i + 1].1, d = p[min(i + 2, p.count - 1)].1, k = d - c - a + b
            return k * t * t * t + (a - b - k) * t * t + (c - a) * t + b
        }
    }
    /// Steps whose edges are the peaks, flat on one side and steep on the other
    open func remapValues(toTerracesWithPeaks peakInputValues: [NSNumber], terracesInverted inverted: Bool) {
        let p = peakInputValues.map(\.doubleValue).sorted(); guard p.count > 1 else { return }
        change { v in
            if v <= p[0] { return p[0] }; if v >= p[p.count - 1] { return p[p.count - 1] }
            let i = p.firstIndex { $0 > v }! - 1, t = (v - p[i]) / (p[i + 1] - p[i])
            return p[i] + (p[i + 1] - p[i]) * (inverted ? 1 - (1 - t) * (1 - t) : t * t)
        }
    }
    open func add(_ noise: GKNoise) { join(noise, +) }
    open func multiply(_ noise: GKNoise) { join(noise, *) }
    open func raiseToPower(_ noise: GKNoise) { join(noise) { let v = pow($0, $1); return v.isFinite ? v : 0 } }
    open func maximum(_ noise: GKNoise) { join(noise, max) }
    open func minimum(_ noise: GKNoise) { join(noise, min) }
    open func displaceWithNoises(x: GKNoise, y: GKNoise, z: GKNoise) { let a = x.field, b = y.field, c = z.field; place { $0 + SIMD3(a($0), b($0), c($0)) } }
    /*@nonobjc*/ open func displaceXWithNoise(_ x: GKNoise, yWithNoise y: GKNoise, zWithNoise z: GKNoise) { displaceWithNoises(x: x, y: y, z: z) }
    open func applyTurbulence(frequency: Double, power: Double, roughness: Int32, seed: Int32) {
        let push = (0..<3).map { GKPerlinNoiseSource(frequency: frequency, octaveCount: Int(roughness), persistence: 0.5, lacunarity: 2, seed: seed &+ Int32($0) &* 101) }
        place { p in let q = p + SIMD3(0.193, 0.402, 0.776); return p + SIMD3(push[0].value(q), push[1].value(q), push[2].value(q)) * power }
    }
    open func move(by delta: vector_double3) { place { $0 + delta } }
    open func scale(by factor: vector_double3) { place { $0 * factor } }
    /// Around the axes x, y and z, in radians
    open func rotate(by radians: vector_double3) {
        let (sx, cx, sy, cy, sz, cz) = (sin(radians.x), cos(radians.x), sin(radians.y), cos(radians.y), sin(radians.z), cos(radians.z))
        place { p in
            let a = SIMD3(p.x, p.y * cx - p.z * sx, p.y * sx + p.z * cx), b = SIMD3(a.x * cy + a.z * sy, a.y, a.z * cy - a.x * sy)
            return SIMD3(b.x * cz - b.y * sz, b.x * sz + b.y * cz, b.z)
        }
    }
    open func value(atPosition position: vector_float2) -> Float { Float(field(SIMD3(Double(position.x), Double(position.y), 0))) }

    /// The color for a value
    func _color(_ value: Double) -> SIMD4<Double> {
        guard let first = _gradient.first, let last = _gradient.last else { return .init(0, 0, 0, 1) }
        if value <= first.at { return first.color }; if value >= last.at { return last.color }
        let i = _gradient.firstIndex { $0.at > value }! - 1, a = _gradient[i], b = _gradient[i + 1]
        return a.color + (b.color - a.color) * ((value - a.at) / (b.at - a.at))
    }
}

open class GKNoiseMap: NSObject, @unchecked Sendable {
    public let size: vector_double2, origin: vector_double2, sampleCount: vector_int2, isSeamless: Bool
    /// The noise that it was made from, for its colors
    let _noise: GKNoise
    private var values: [Float]

    public override convenience init() { self.init(GKNoise()) }
    public convenience init(_ noise: GKNoise) { self.init(noise, size: .init(1, 1), origin: .init(0, 0), sampleCount: .init(100, 100), seamless: false) }
    /*@nonobjc*/ public convenience init(noise: GKNoise) { self.init(noise) }
    /*@nonobjc*/ public convenience init(noise: GKNoise, size: vector_double2, origin: vector_double2, sampleCount: vector_int2, seamless: Bool) { self.init(noise, size: size, origin: origin, sampleCount: sampleCount, seamless: seamless) }
    /// Seamless maps can be laid side by side: near the edges they turn into the noise on the other side.
    public init(_ noise: GKNoise, size: vector_double2, origin: vector_double2, sampleCount: vector_int2, seamless: Bool) {
        self.size = size; self.origin = origin; self.sampleCount = .init(max(sampleCount.x, 1), max(sampleCount.y, 1)); isSeamless = seamless; _noise = noise
        let w = Int(self.sampleCount.x), h = Int(self.sampleCount.y), field = noise.field
        nonisolated(unsafe) let make = { (i: Int, j: Int) -> Float in
            let u = Double(i) / Double(w), v = Double(j) / Double(h), p = SIMD3(origin.x + u * size.x, origin.y + v * size.y, 0)
            guard seamless else { return Float(field(p)) }
            let right = field(p + SIMD3(size.x, 0, 0)), top = field(p + SIMD3(0, size.y, 0)), far = field(p + SIMD3(size.x, size.y, 0)), here = field(p)
            let low = right + (here - right) * u, high = far + (top - far) * u
            return Float(high + (low - high) * v)
        }
        var all = [Float](repeating: 0, count: w * h)
        all.withUnsafeMutableBufferPointer { all in nonisolated(unsafe) let all = all; DispatchQueue.concurrentPerform(iterations: h) { j in for i in 0..<w { all[j * w + i] = make(i, j) } } }
        values = all; super.init()
    }
    private func index(_ x: Int, _ y: Int) -> Int { min(max(y, 0), Int(sampleCount.y) - 1) * Int(sampleCount.x) + min(max(x, 0), Int(sampleCount.x) - 1) }
    open func value(at position: vector_int2) -> Float { values[index(Int(position.x), Int(position.y))] }
    open func setValue(_ value: Float, at position: vector_int2) { guard position.x >= 0, position.y >= 0, position.x < sampleCount.x, position.y < sampleCount.y else { return }; values[index(Int(position.x), Int(position.y))] = value }
    open func interpolatedValue(at position: vector_float2) -> Float {
        let x = position.x.rounded(.down), y = position.y.rounded(.down), s = position.x - x, t = position.y - y, i = Int(x), j = Int(y)
        let low = values[index(i, j)] * (1 - s) + values[index(i + 1, j)] * s, high = values[index(i, j + 1)] * (1 - s) + values[index(i + 1, j + 1)] * s
        return low * (1 - t) + high * t
    }
}
