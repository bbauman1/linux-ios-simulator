import FoundationAdditions
import Foundation

// Sets of characters are combined at random and compared with Swift's own Set.
struct R: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s ^ (s >> 29) } }
nonisolated(unsafe) let names: [(String, CharacterSet)] = [("digits", .decimalDigits), ("letters", .letters), ("alnum", .alphanumerics), ("ws", .whitespacesAndNewlines), ("punct", .punctuationCharacters), ("symbols", .symbols), ("url", .urlQueryAllowed), ("upper", .uppercaseLetters)]
let probe: [Unicode.Scalar] = Array("aAzZb019 \n-_.,é漢😀😃𝒜+/?&€ß".unicodeScalars)
typealias M = Set<Unicode.Scalar>
nonisolated(unsafe) let base = names.map { n in (n.0, n.1, M(probe.filter { n.1.contains($0) })) }
func picks(_ r: inout R) -> [Unicode.Scalar] { (0..<Int.random(in: 1...6, using: &r)).map { _ in probe.randomElement(using: &r)! } }
func make(_ r: inout R, _ log: inout String) -> (CharacterSet, M) {
  switch Int.random(in: 0..<4, using: &r) {
  case 0: let b = base.randomElement(using: &r)!; log += "." + b.0; return (b.1, b.2)
  case 1: let p = picks(&r); let s = String(String.UnicodeScalarView(p)); log += "(\(s.debugDescription))"; return (CharacterSet(charactersIn: s), M(p))
  case 2: let p = picks(&r); let lo = p.min()!, hi = p.max()!; log += "(\(lo)...\(hi))"; return (CharacterSet(charactersIn: lo...hi), M(probe.filter { (lo...hi).contains($0) }))
  default: log += "()"; return (CharacterSet(), [])
  }
}

@main struct Main {
  static func main() {
    let all = M(probe)
    for seed in UInt64(0)..<3000 { 
      var r = R(s: seed &* 7919 &+ 13); _ = r.next(); var log = ""
      var (c, m) = make(&r, &log)
      for _ in 0..<Int.random(in: 1...5, using: &r) {
        switch Int.random(in: 0..<9, using: &r) {
        case 0: log += " |"; let o = make(&r, &log); c.formUnion(o.0); m.formUnion(o.1)
        case 1: log += " |="; let o = make(&r, &log); c = c.union(o.0); m.formUnion(o.1)
        case 2: log += " &"; let o = make(&r, &log); c = c.intersection(o.0); m.formIntersection(o.1)
        case 3: log += " inv"; c = c.inverted; m = all.subtracting(m)
        case 4: log += " invert"; c.invert(); m = all.subtracting(m)
        case 5: let p = picks(&r); let s = String(String.UnicodeScalarView(p)); log += " +\(s.debugDescription)"; c.insert(charactersIn: s); m.formUnion(p)
        case 6: let p = probe.randomElement(using: &r)!; log += " +\(p)"; c.insert(p); m.insert(p)
        case 7: let p = picks(&r); let s = String(String.UnicodeScalarView(p)); log += " -\(s.debugDescription)"; c.remove(charactersIn: s); m.subtract(p)
        default: log += " \\"; let o = make(&r, &log); c = c.subtracting(o.0); m.subtract(o.1)
        }
      }
      let bad = probe.filter { c.contains($0) != m.contains($0) }
      let o = make(&r, &log)
      let probeSet = CharacterSet(charactersIn: String(String.UnicodeScalarView(probe)))
      if (c.intersection(probeSet) == o.0.intersection(probeSet)) != (m == o.1) { check(false, "\(log): equal") }
      if c.intersection(probeSet).isSuperset(of: o.0.intersection(probeSet)) != m.isSuperset(of: o.1) { check(false, "\(log): superset") }
      if !bad.isEmpty { check(false, "\(log): \(String(String.UnicodeScalarView(bad)).debugDescription)") }
    }
    check(true, "3,000 random combinations")
    changeable(); finish("Character sets")
  }

  static func changeable() {
    let a = NSMutableCharacterSet(); a.addCharacters(in: "abc"); a.formUnion(with: .decimalDigits); a.addCharacters(in: NSRange(location: 0x1F600, length: 3))
    same("a7x😀".trimmingCharacters(in: a as CharacterSet), "x", "made empty, then filled")
    let b = NSMutableCharacterSet(charactersIn: "xy"); b.removeCharacters(in: "x"); b.invert(); check(b.characterIsMember(120) && !b.characterIsMember(121), "inverted")
    let c = CharacterSet.letters as NSCharacterSet, m = c.mutableCopy() as! NSMutableCharacterSet; m.addCharacters(in: "-"); m.formUnion(with: .decimalDigits)
    same("a-b.c9".components(separatedBy: (m as CharacterSet).inverted), ["a-b", "c9"], "a copy that changes"); check(!c.characterIsMember(45), "the original stays")
    let n = NSMutableCharacterSet.alphanumeric(); n.formUnion(with: CharacterSet(charactersIn: "😀")); check(n.longCharacterIsMember(0x1F600) && n.characterIsMember(97), "a built-in one")
    let r = NSMutableCharacterSet(range: NSRange(location: 65, length: 3)), frozen = r as CharacterSet; r.removeCharacters(in: NSRange(location: 66, length: 1)); r.formIntersection(with: CharacterSet(charactersIn: "AB😀"))
    check(r.characterIsMember(65) && !r.characterIsMember(66) && !r.characterIsMember(67) && frozen.contains("B"), "a range")
    let d = NSMutableCharacterSet(bitmapRepresentation: (a as CharacterSet).bitmapRepresentation); check(d.isEqual(a), "from bits"); d.addCharacters(in: "z"); check(!d.isEqual(a) && d.isSuperset(of: a as CharacterSet), "more than before")
    var dense = Data(count: 8192); for i in 0..<8192 { dense[i] = 0x55 }; let s = CharacterSet(bitmapRepresentation: dense).union(.letters); check(s.contains("@") && s.contains("a") && !s.contains("!") , "every second character")
    same("ü a/b😀".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed.subtracting(CharacterSet(charactersIn: "/"))), "%C3%BC%20a%2Fb%F0%9F%98%80", "percent")
    same(Scanner(string: "😀😀ab").scanCharacters(from: CharacterSet(charactersIn: "a😀")), "😀😀a", "scanned")
  }
}
