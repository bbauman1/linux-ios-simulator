import Foundation

/// SHA-256 as FIPS 180-4 describes it.
func sha256(_ data: Data) -> Data {
    func right(_ word: UInt32, _ count: UInt32) -> UInt32 { word >> count | word << (32 - count) }
    let keys = shaConstants.keys
    var state = shaConstants.state
    var bytes = [UInt8](data) + [0x80]
    while bytes.count % 64 != 56 { bytes.append(0) }
    bytes += withUnsafeBytes(of: UInt64(data.count * 8).bigEndian, Array.init)
    var words = [UInt32](repeating: 0, count: 64)
    for block in stride(from: 0, to: bytes.count, by: 64) {
        for index in 0..<16 {
            let at = block + index * 4
            words[index] = UInt32(bytes[at]) << 24 | UInt32(bytes[at + 1]) << 16 | UInt32(bytes[at + 2]) << 8 | UInt32(bytes[at + 3])
        }
        for index in 16..<64 {
            let early = words[index - 15], late = words[index - 2]
            let first = right(early, 7) ^ right(early, 18) ^ early >> 3, second = right(late, 17) ^ right(late, 19) ^ late >> 10
            words[index] = words[index - 16] &+ first &+ words[index - 7] &+ second
        }
        var (a, b, c, d, e, f, g, h) = (state[0], state[1], state[2], state[3], state[4], state[5], state[6], state[7])
        for index in 0..<64 {
            let choice = (e & f) ^ (~e & g), majority = (a & b) ^ (a & c) ^ (b & c)
            let first = h &+ (right(e, 6) ^ right(e, 11) ^ right(e, 25)) &+ choice &+ keys[index] &+ words[index]
            let second = (right(a, 2) ^ right(a, 13) ^ right(a, 22)) &+ majority
            (h, g, f, e, d, c, b, a) = (g, f, e, d &+ first, c, b, a, first &+ second)
        }
        for (index, value) in [a, b, c, d, e, f, g, h].enumerated() { state[index] &+= value }
    }
    return Data(state.flatMap { word in withUnsafeBytes(of: word.bigEndian, Array.init) })
}

private let shaConstants: (keys: [UInt32], state: [UInt32]) = {
    // The first 32 bits of the fractional parts of square and cube roots of the first primes.
    var primes: [UInt32] = [], candidate: UInt32 = 2
    while primes.count < 64 { if !primes.contains(where: { candidate % $0 == 0 }) { primes.append(candidate) }; candidate += 1 }
    /// The root's 32 bits after the point, found bit by bit in whole numbers.
    func fraction(_ prime: UInt32, cube: Bool) -> UInt32 {
        var low: UInt64 = 0, high: UInt64 = 1 << 36
        while high - low > 1 {
            let middle = (low + high) / 2, square = middle.multipliedFullWidth(by: middle)
            let small: Bool
            if cube {
                // middle^3 <= prime * 2^96
                let bottom = square.low.multipliedFullWidth(by: middle), top = square.high * middle + bottom.high
                small = top < UInt64(prime) << 32 || top == UInt64(prime) << 32 && bottom.low == 0
            } else { small = square.high < UInt64(prime) || square.high == UInt64(prime) && square.low == 0 }
            if small { low = middle } else { high = middle }
        }
        return UInt32(truncatingIfNeeded: low)
    }
    return (primes.map { fraction($0, cube: true) }, primes.prefix(8).map { fraction($0, cube: false) })
}()
