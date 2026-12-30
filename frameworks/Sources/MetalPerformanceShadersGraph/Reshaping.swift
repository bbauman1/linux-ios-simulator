import Foundation
import MetalPerformanceShaders

private typealias T = MPSGraphTensor

// Everything that only moves numbers: shapes, slices, gathering and scattering

extension Value {
  /// 0, 1, 2 and so on, to find out where an operation takes its numbers from
  static func places(_ s: [Int]) -> Value { Value(s, .int64, ints: Array(0..<s.product)) }
  /// Adds up what goes to the same place. Negative places go nowhere.
  func gathered(at: [Int], in s: [Int]) -> Value { Value(0, s, type).scattered(self, at: at, .add) }
  func scattered(_ v: Value, at: [Int], _ mode: MPSGraphScatterMode) -> Value {
    var out = self; let v = v.cast(type)
    if type.isComplex { for (k, p) in at.enumerated() where p >= 0 { for c in 0..<2 { out.f[p * 2 + c] = mode == .set ? v.f[k * 2 + c] : mode == .sub ? out.f[p * 2 + c] - v.f[k * 2 + c] : out.f[p * 2 + c] + v.f[k * 2 + c] } }; return out }
    func all<E>(_ to: WritableKeyPath<Value, [E]>, _ go: (E, E) -> E) { v[keyPath: to].withUnsafeBufferPointer { v in out[keyPath: to].withUnsafeMutableBufferPointer { o in for k in 0..<at.count where at[k] >= 0 { o[at[k]] = go(o[at[k]], v[k]) } } } }
    if type.isFloat {
      switch mode { case .add: all(\.f) { $0 + $1 }; case .sub: all(\.f) { $0 - $1 }; case .mul: all(\.f) { $0 * $1 }; case .div: all(\.f) { $0 / $1 }; case .min: all(\.f) { min($0, $1) }; case .max: all(\.f) { max($0, $1) }; case .set: all(\.f) { $1 } }
    } else {
      switch mode { case .add: all(\.i) { $0 &+ $1 }; case .sub: all(\.i) { $0 &- $1 }; case .mul: all(\.i) { $0 &* $1 }; case .div: all(\.i) { $1 == 0 ? 0 : $0 / $1 }; case .min: all(\.i) { min($0, $1) }; case .max: all(\.i) { max($0, $1) }; case .set: all(\.i) { $1 } }
      if mode.rawValue < 4 { out = Value(shape, type, ints: out.i) }
    }
    return out
  }
  /// What scattering starts from when there is no data
  static func start(_ s: [Int], _ t: MPSDataType, _ mode: MPSGraphScatterMode) -> Value {
    switch mode {
    case .add, .sub, .set: return Value(0, s, t); case .mul, .div: return Value(1, s, t)
    case .min: return t.isFloat ? Value(.infinity, s, t) : Value(s, t, ints: .init(repeating: t.isSigned ? 1 << (t.bits - 1) &- 1 : t.bits >= 64 ? .max : 1 << t.bits - 1, count: s.product))
    case .max: return t.isFloat ? Value(-.infinity, s, t) : Value(s, t, ints: .init(repeating: t.isSigned ? -1 << (t.bits - 1) : 0, count: s.product))
    }
  }
}
/// Places in a shape from a list for every dimension; one negative makes the place negative
func crossed(_ lists: [[Int]], _ shape: [Int]) -> [Int] {
  var out = [0]; let steps = shape.steps
  for (l, s) in zip(lists, steps) { var next = [Int](); next.reserveCapacity(out.count * l.count); for o in out { for x in l { next.append(o < 0 || x < 0 ? -1 : o + x * s) } }; out = next }; return out
}
/// Where to read when a place lies outside: nil for a constant
func inside(_ k: Int, _ n: Int, _ mode: MPSGraphPaddingMode) -> Int? {
  if k >= 0 && k < n { return k }; func turn(_ p: Int) -> Int { let r = k % p; return r < 0 ? r + p : r }
  switch mode {
  case .constant, .zero: return nil
  case .clampToEdge: return Swift.min(Swift.max(k, 0), n - 1)
  case .reflect: if n == 1 { return 0 }; let r = turn(2 * n - 2); return r < n ? r : 2 * n - 2 - r
  case .symmetric: let r = turn(2 * n); return r < n ? r : 2 * n - 1 - r
  case .periodic, .antiPeriodic: return turn(n)
  }
}

private func whereAlong(_ i: Value, _ axis: Int, _ s: [Int]) -> [Int] {
  let steps = s.steps, own = i.shape.steps, n = s[axis], v = i.ints
  return v.indices.map { k in var x = v[k]; if x < 0 { x += n }; if x < 0 || x >= n { return -1 }; var p = x * steps[axis]; for d in s.indices where d != axis { p += k / own[d] % i.shape[d] * steps[d] }; return p }
}
/// Gathers whole slices along an axis: the shape of what comes out, and from where it comes
private func whereSlices(_ i: Value, _ axis: Int, _ batch: Int, _ s: [Int]) -> ([Int], [Int]) {
  let to = Array(s[..<axis] + i.shape[batch...] + s[(axis + 1)...]); if i.ghost { return (to, []) }
  let nb = s[..<batch].reduce(1, *), nm = batch < axis ? s[batch..<axis].reduce(1, *) : 1, na = s[axis], nr = s[(axis + 1)...].reduce(1, *), v = i.ints, ni = i.shape[batch...].reduce(1, *); var at = [Int](); at.reserveCapacity(to.product)
  for b in 0..<nb { for m in 0..<nm { for k in 0..<ni { var x = v[b * ni + k]; if x < 0 { x += na }; let from = ((b * nm + m) * na + x) * nr; if x < 0 || x >= na { at += repeatElement(-1, count: nr) } else { at += from..<from + nr } } } }
  return (to, at)
}
private func whereND(_ i: Value, _ batch: Int, _ s: [Int]) -> ([Int], [Int]) {
  let k = i.shape.last!, to = Array(i.shape.dropLast() + s[(batch + k)...]); if i.ghost { return (to, []) }
  let nb = s[..<batch].reduce(1, *), steps = s.steps, nr = s[(batch + k)...].reduce(1, *), v = i.ints, rows = v.count / max(1, k), per = rows / max(1, nb); var at = [Int](); at.reserveCapacity(to.product)
  for r in 0..<rows {
    var p = nb == 1 ? 0 : r / per * s[batch...].reduce(1, *), good = true
    for d in 0..<k { let x = v[r * k + d], n = s[batch + d], y = x < 0 ? x + n : x; if y < 0 || y >= n { good = false; break }; p += y * steps[batch + d] }
    if good { at += p..<p + nr } else { at += repeatElement(-1, count: nr) }
  }
  return (to, at)
}

extension MPSGraph {
  func list(_ n: [NSNumber]) -> MPSGraphTensor { constant(Value([n.count], .int32, ints: n.map(\.intValue))) }
  func list(_ n: [Int]) -> MPSGraphTensor { constant(Value([n.count], .int32, ints: n)) }
  func number(_ n: Int) -> MPSGraphTensor { constant(Value([1], .int32, ints: [n])) }

  /// An operation that puts the first input's numbers elsewhere, once, several times or not at all. Its gradient goes the same way back.
  func move(_ title: String, _ x: MPSGraphTensor, _ others: [MPSGraphTensor], _ name: String?, needs: [Int] = [], fill: Double = 0, _ go: @escaping (_ x: Value, _ others: [Value], _ fill: Double) -> Value) -> MPSGraphTensor {
    one(title, [x] + others, name, needs: needs, type: x.dataType, { g, x, _, dy in [g.moveBack(title, dy, like: x[0], others, needs: needs, go)] + others.map { _ in nil } }) { go($0[0], Array($0.dropFirst()), fill) }
  }
  private func moveBack(_ title: String, _ d: MPSGraphTensor, like: MPSGraphTensor, _ others: [MPSGraphTensor], needs: [Int], _ go: @escaping (Value, [Value], Double) -> Value) -> MPSGraphTensor {
    one(title + "Gradient", [d, like] + others, nil, { g, x, _, dy in [g.move(title, dy, others, nil, needs: needs, go), nil] + others.map { _ in nil } }) { v in
      v.contains(where: \.ghost) ? Value(ghost: v[1].shape, v[0].type) : v[0].gathered(at: go(.places(v[1].shape), Array(v.dropFirst(2)), -1).i, in: v[1].shape)
    }
  }
  /// The same, when only the shape is there
  private func placed(_ title: String, _ d: MPSGraphTensor, _ shape: MPSGraphTensor, _ others: [MPSGraphTensor], _ name: String?, _ go: @escaping (Value, [Value], Double) -> Value) -> MPSGraphTensor {
    one(title + "Gradient", [d, shape] + others, name, needs: [1]) { v in
      let s = v[1].ints; return v.contains(where: \.ghost) ? Value(ghost: s, v[0].type) : v[0].gathered(at: go(.places(s), Array(v.dropFirst(2)), -1).i, in: s)
    }
  }

  // MARK: Shapes

  open func reshape(_ t: MPSGraphTensor, shapeTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("reshape", [t, shapeTensor], name, needs: [1], type: t.dataType, { g, x, _, dy in [g.reshapeLike(dy, x[0]), nil] }) { x in
      var s = x[1].ints; if let k = s.firstIndex(where: { $0 < 0 }) { s[k] = 1; s[k] = x[0].count / max(1, s.product) }
      precondition(x[0].ghost || s.product == x[0].count, "MPSGraph: \(x[0].shape) can't become \(s)"); return x[0].reshaped(s)
    }
  }
  func reshapeLike(_ t: MPSGraphTensor, _ like: MPSGraphTensor) -> MPSGraphTensor { one("reshapeLike", [t, like], nil, { g, x, _, dy in [g.reshapeLike(dy, x[0]), nil] }) { $0[1].ghost ? Value(ghost: $0[1].shape, $0[0].type) : $0[0].reshaped($0[1].shape) } }
  open func reshape(_ t: MPSGraphTensor, shape: [NSNumber], name: String?) -> MPSGraphTensor { reshape(t, shapeTensor: list(shape), name: name) }
  private func reshaping(_ title: String, _ t: MPSGraphTensor, _ others: [MPSGraphTensor], _ name: String?, _ go: @escaping ([Int], [Value]) -> [Int]) -> MPSGraphTensor {
    one(title, [t] + others, name, needs: Array(others.indices.map { $0 + 1 }), type: t.dataType, { g, x, _, dy in [g.reshapeLike(dy, x[0])] + others.map { _ in nil } }) { $0[0].reshaped(go($0[0].shape, Array($0.dropFirst()))) }
  }
  open func flatten2D(_ t: MPSGraphTensor, axisTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { reshaping("flatten2D", t, [axisTensor], name) { s, o in let a = o[0].ints[0], k = a < 0 ? a + s.count : a; return [s[..<k].reduce(1, *), s[k...].reduce(1, *)] } }
  open func flatten2D(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { flatten2D(t, axisTensor: number(axis), name: name) }
  open func expandDims(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    reshaping("expandDims", t, [axesTensor], name) { s, o in let a = o[0].ints, n = s.count + a.count, at = Set(a.map { $0 < 0 ? $0 + n : $0 }); var rest = s[...]; return (0..<n).map { at.contains($0) ? 1 : rest.popFirst() ?? 1 } }
  }
  open func expandDims(_ t: MPSGraphTensor, axes: [NSNumber], name: String?) -> MPSGraphTensor { expandDims(t, axesTensor: list(axes), name: name) }
  open func expandDims(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { expandDims(t, axesTensor: number(axis), name: name) }
  open func squeeze(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    reshaping("squeeze", t, [axesTensor], name) { s, o in let at = Set(o[0].ints.map { $0 < 0 ? $0 + s.count : $0 }); return s.enumerated().filter { !at.contains($0.offset) }.map(\.element) }
  }
  open func squeeze(_ t: MPSGraphTensor, axes: [NSNumber], name: String?) -> MPSGraphTensor { squeeze(t, axesTensor: list(axes), name: name) }
  open func squeeze(_ t: MPSGraphTensor, axis: Int, name: String?) -> MPSGraphTensor { squeeze(t, axesTensor: number(axis), name: name) }
  open func squeeze(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { reshaping("squeeze", t, [], name) { s, _ in s.filter { $0 != 1 } } }
  open func shapeOf(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    if let s = t.sizes, !s.contains(-1) { return list(s) }; return one("shapeOf", [t], name, type: .int32) { $0[0].ghost ? Value(ghost: [$0[0].shape.count], .int32) : Value([$0[0].shape.count], .int32, ints: $0[0].shape) }
  }
  open func broadcast(_ t: MPSGraphTensor, shapeTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("broadcast", [t, shapeTensor], name, needs: [1], type: t.dataType, { g, x, _, dy in [g.back(dy, to: x[0]), nil] }) { $0[0].broadcast(common($0[0].shape, $0[1].ints.map { $0 < 0 ? 1 : $0 })) } }
  open func broadcast(_ t: MPSGraphTensor, shape: [NSNumber], name: String?) -> MPSGraphTensor { broadcast(t, shapeTensor: list(shape), name: name) }

  // MARK: Order

  open func transpose(_ t: MPSGraphTensor, permutation: [NSNumber], name: String?) -> MPSGraphTensor {
    let p = permutation.map { $0.intValue < 0 ? $0.intValue + permutation.count : $0.intValue }; return one("transpose", [t], name, { g, _, _, dy in [g.transpose(dy, permutation: p.indices.map { NSNumber(value: p.firstIndex(of: $0)!) }, name: nil)] }) { $0[0].transposed(p) }
  }
  open func transposeTensor(_ t: MPSGraphTensor, dimension a: Int, withDimension b: Int, name: String?) -> MPSGraphTensor {
    one("transpose", [t], name, { g, _, _, dy in [g.transposeTensor(dy, dimension: a, withDimension: b, name: nil)] }) { x in var p = Array(x[0].shape.indices); p.swapAt(x[0].axis(a), x[0].axis(b)); return x[0].transposed(p) }
  }
  open func reverse(_ t: MPSGraphTensor, axesTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("reverse", [t, axesTensor], name, type: t.dataType, { g, x, _, dy in [g.reverse(dy, axesTensor: x[1], name: nil), nil] }) { $0[0].ghost ? $0[0] : $0[0].reversed($0[1].ints) } }
  open func reverse(_ t: MPSGraphTensor, axes: [NSNumber], name: String?) -> MPSGraphTensor { reverse(t, axesTensor: list(axes), name: name) }
  open func reverse(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor { one("reverse", [t], name, { g, _, _, dy in [g.reverse(dy, name: nil)] }) { $0[0].reversed(Array($0[0].shape.indices)) } }
  open func tileTensor(_ t: MPSGraphTensor, withMultiplier m: [NSNumber], name: String?) -> MPSGraphTensor {
    let m = m.map(\.intValue); return move("tile", t, [], name) { x, _, fill in let to = zip(x.shape, m).map(*); return x.picked(to, crossed(zip(x.shape, to).map { n, k in (0..<k).map { $0 % n } }, x.shape), other: fill) }
  }
  private func through(_ d: MPSGraphTensor, _ x: MPSGraphTensor, _ name: String?, _ go: (MPSGraphTensor) -> MPSGraphTensor) -> MPSGraphTensor { identity(with: gradients(of: [go(x): d], with: [x])[x]!, name: name) }
  open func tileGradient(withIncomingGradientTensor d: MPSGraphTensor, sourceTensor: MPSGraphTensor, withMultiplier m: [NSNumber], name: String?) -> MPSGraphTensor { through(d, sourceTensor, name) { tileTensor($0, withMultiplier: m, name: nil) } }
  open func padTensor(_ t: MPSGraphTensor, with mode: MPSGraphPaddingMode, leftPadding: [NSNumber], rightPadding: [NSNumber], constantValue: Double, name: String?) -> MPSGraphTensor {
    let l = leftPadding.map(\.intValue), r = rightPadding.map(\.intValue)
    let y = move("pad", t, [], name, fill: mode == .zero ? 0 : constantValue) { x, _, fill in
      let to = zip(x.shape, zip(l, r)).map { $0 + $1.0 + $1.1 }; return x.picked(to, crossed(x.shape.indices.map { d in (0..<to[d]).map { inside($0 - l[d], x.shape[d], mode) ?? -1 } }, x.shape), other: fill)
    }
    if mode != .antiPeriodic { return y }
    // Every other repetition counts negative.
    return multiplication(y, one("likePadding", [t], nil) { x in
      let s = x[0].shape, to = zip(s, zip(l, r)).map { $0 + $1.0 + $1.1 }, own = to.steps; if x[0].ghost { return Value(ghost: to, x[0].type) }
      return Value(to, x[0].type, floats: (0..<to.product).map { p in s.indices.reduce(0) { $0 + abs(Int((Double(p / own[$1] % to[$1] - l[$1]) / Double(s[$1])).rounded(.down))) } & 1 == 0 ? 1 : -1 })
    }, name: name)
  }
  open func padGradient(withIncomingGradientTensor d: MPSGraphTensor, sourceTensor: MPSGraphTensor, paddingMode: MPSGraphPaddingMode, leftPadding: [NSNumber], rightPadding: [NSNumber], name: String?) -> MPSGraphTensor { through(d, sourceTensor, name) { padTensor($0, with: paddingMode, leftPadding: leftPadding, rightPadding: rightPadding, constantValue: 0, name: nil) } }

  // MARK: Together and apart

  open func concatTensors(_ t: [MPSGraphTensor], dimension: Int, name: String?) -> MPSGraphTensor {
    if t.count == 1 { return identity(with: t[0], name: name) }
    return one("concat", t, name, { g, x, _, dy in x.indices.map { k in
      g.back(g.one("concatPart", [dy] + x, nil) { v in
        let a = v[1].axis(dimension), from = v[1..<k + 1].reduce(0) { $0 + $1.shape[a] }; var start = v[0].shape.map { _ in 0 }, size = v[0].shape; start[a] = from; size[a] = v[k + 1].shape[a]; return v.contains(where: \.ghost) ? Value(ghost: size, v[0].type) : v[0].cut(start, size, size.map { _ in 1 })
      }, to: x[k])
    } }) { v in
      let a = v[0].axis(dimension); var s = v[0].shape; for x in v { var o = x.shape; o[a] = 1; s[a] = 1; s = common(s, o) }; return Value.joined(v.map { x in var to = s; to[a] = x.shape[a]; return x.broadcast(to) }, a)
    }
  }
  open func concatTensor(_ t: MPSGraphTensor, with other: MPSGraphTensor, dimension: Int, name: String?) -> MPSGraphTensor { concatTensors([t, other], dimension: dimension, name: name) }
  open func concatTensors(_ t: [MPSGraphTensor], dimension d: Int, interleave: Bool, name: String?) -> MPSGraphTensor {
    if !interleave { return concatTensors(t, dimension: d, name: name) }
    var s: [MPSGraphTensor] = t; if let shapes = Optional(t.compactMap(\.sizes)), shapes.count == t.count { let all = shapes.reduce([1], common); s = t.map { $0.sizes! == all || all.contains(-1) ? $0 : broadcast($0, shape: all.map { NSNumber(value: $0) }, name: nil) } }
    return reshaping("interleave", stack(s, axis: d < 0 ? d : d + 1, name: nil), [], name) { s, _ in let k = d < 0 ? s.count - 1 + d : d; return Array(s[..<k]) + [s[k] * s[k + 1]] + s[(k + 2)...] }
  }
  open func stack(_ t: [MPSGraphTensor], axis: Int, name: String?) -> MPSGraphTensor { concatTensors(t.map { expandDims($0, axis: axis, name: nil) }, dimension: axis, name: name) }
  private func split(_ t: MPSGraphTensor, _ others: [MPSGraphTensor], _ n: Int, _ axis: Int, _ name: String?, _ sizes: @escaping (Int, [Value]) -> [Int]) -> [MPSGraphTensor] {
    add("split", [t] + others, name, needs: others.isEmpty ? [] : [1], outputs: n, types: .init(repeating: t.dataType, count: n), gradient: { g, x, y, dy in [g.concatTensors(zip(y, dy).map { $1 ?? g.like($0, 0) }, dimension: axis, name: nil)] + others.map { _ in nil } }) { x, _ in
      let v = x[0], a = v.axis(axis); var from = 0
      return sizes(v.shape[a], Array(x.dropFirst())).map { k in var start = v.shape.map { _ in 0 }, size = v.shape; start[a] = from; size[a] = k; from += k; return v.cut(start, size, size.map { _ in 1 }) }
    }
  }
  open func split(_ t: MPSGraphTensor, numSplits n: Int, axis: Int, name: String?) -> [MPSGraphTensor] { split(t, [], n, axis, name) { l, _ in .init(repeating: l / n, count: n) } }
  open func split(_ t: MPSGraphTensor, splitSizes: [NSNumber], axis: Int, name: String?) -> [MPSGraphTensor] { let s = splitSizes.map(\.intValue); return split(t, [], s.count, axis, name) { _, _ in s } }
  open func split(_ t: MPSGraphTensor, splitSizesTensor s: MPSGraphTensor, axis: Int, name: String?) -> [MPSGraphTensor] { split(t, [s], s.fixed("splitting")[0], axis, name) { _, o in o[0].ints } }

  // MARK: Slices

  /// Starts, sizes and steps for all dimensions, and the shape that is left, after TensorFlow's strided_slice
  private func slicing(_ s: [Int], _ starts: [Int], _ ends: [Int], _ strides: [Int], _ startMask: UInt32, _ endMask: UInt32, _ squeeze: UInt32) -> ([Int], [Int], [Int], [Int]) {
    var from = [Int](), size = [Int](), step = [Int](), left = [Int]()
    for (d, n) in s.enumerated() {
      let by = d < strides.count ? strides[d] : 1, bit = UInt32(1) << UInt32(d); func clamped(_ k: Int) -> Int { let x = k < 0 ? k + n : k; return by > 0 ? min(max(x, 0), n) : min(max(x, -1), n - 1) }
      let a = startMask & bit != 0 || d >= starts.count ? (by > 0 ? 0 : n - 1) : clamped(starts[d]), b = endMask & bit != 0 || d >= ends.count ? (by > 0 ? n : -1) : clamped(ends[d])
      from.append(a); step.append(by); if squeeze & bit != 0 { size.append(1); continue }; let k = max(0, (b - a + (by > 0 ? by - 1 : by + 1)) / by); size.append(k); left.append(k)
    }
    return (from, size, step, left)
  }
  private func slicer(_ a: UInt32, _ b: UInt32, _ c: UInt32) -> (Value, [Value], Double) -> Value { { [self] x, o, _ in let (f, n, s, left) = slicing(x.shape, o[0].ints, o[1].ints, o.count > 2 ? o[2].ints : [], a, b, c); return x.cut(f, n, s).reshaped(left) } }
  /// From a start with a size
  private func sizer(_ squeeze: UInt32) -> (Value, [Value], Double) -> Value {
    { [self] x, o, _ in let a = o[0].ints, n = o[1].ints, start = zip(a, x.shape).map { $0 < 0 ? $0 + $1 : $0 }, (f, m, s, left) = slicing(x.shape, start, zip(start, zip(n, x.shape)).map { $1.0 < 0 ? $1.1 : $0 + $1.0 }, [], 0, 0, squeeze); return x.cut(f, m, s).reshaped(left) }
  }
  open func sliceTensor(_ t: MPSGraphTensor, start: MPSGraphTensor, end: MPSGraphTensor, strideTensor: MPSGraphTensor, startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { move("slice", t, [start, end, strideTensor], name, needs: [1, 2, 3], slicer(startMask, endMask, squeezeMask)) }
  open func sliceTensor(_ t: MPSGraphTensor, start: MPSGraphTensor, sizeTensor: MPSGraphTensor, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { move("slice", t, [start, sizeTensor], name, needs: [1, 2], sizer(squeezeMask)) }
  open func sliceTensor(_ t: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { sliceTensor(t, start: list(starts), end: list(ends), strideTensor: list(strides), startMask: startMask, endMask: endMask, squeezeMask: squeezeMask, name: name) }
  open func sliceTensor(_ t: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], name: String?) -> MPSGraphTensor { sliceTensor(t, starts: starts, ends: ends, strides: strides, startMask: 0, endMask: 0, squeezeMask: 0, name: name) }
  open func sliceTensor(_ t: MPSGraphTensor, dimension: Int, start: Int, length: Int, name: String?) -> MPSGraphTensor {
    move("slice", t, [], name) { x, _, _ in var from = x.shape.map { _ in 0 }, size = x.shape; let a = x.axis(dimension); from[a] = start < 0 ? start + size[a] : start; size[a] = length; return x.cut(from, size, size.map { _ in 1 }) }
  }
  open func sliceGradientTensor(_ d: MPSGraphTensor, fwdInShapeTensor s: MPSGraphTensor, start: MPSGraphTensor, end: MPSGraphTensor, strideTensor: MPSGraphTensor, startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { placed("slice", d, s, [start, end, strideTensor], name, slicer(startMask, endMask, squeezeMask)) }
  open func sliceGradientTensor(_ d: MPSGraphTensor, fwdInShapeTensor s: MPSGraphTensor, start: MPSGraphTensor, sizeTensor: MPSGraphTensor, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { placed("slice", d, s, [start, sizeTensor], name, sizer(squeezeMask)) }
  open func sliceGradientTensor(_ d: MPSGraphTensor, fwdInShapeTensor s: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { sliceGradientTensor(d, fwdInShapeTensor: s, start: list(starts), end: list(ends), strideTensor: list(strides), startMask: startMask, endMask: endMask, squeezeMask: squeezeMask, name: name) }
  open func sliceGradientTensor(_ d: MPSGraphTensor, fwdInShapeTensor s: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], name: String?) -> MPSGraphTensor { sliceGradientTensor(d, fwdInShapeTensor: s, starts: starts, ends: ends, strides: strides, startMask: 0, endMask: 0, squeezeMask: 0, name: name) }
  open func sliceUpdateDataTensor(_ data: MPSGraphTensor, update: MPSGraphTensor, startsTensor a: MPSGraphTensor, endsTensor b: MPSGraphTensor, stridesTensor c: MPSGraphTensor, startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor {
    let go = slicer(startMask, endMask, squeezeMask)
    return one("sliceUpdate", [data, update, a, b, c], name, type: data.dataType, { g, x, _, dy in
      [g.sliceUpdateDataTensor(dy, update: g.like(x[1], 0), startsTensor: a, endsTensor: b, stridesTensor: c, startMask: startMask, endMask: endMask, squeezeMask: squeezeMask, name: nil), g.back(g.move("slice", dy, [a, b, c], nil, needs: [1, 2, 3], go), to: x[1]), nil, nil, nil]
    }) { x in if x.contains(where: \.ghost) { return Value(ghost: x[0].shape, x[0].type) }; let at = go(.places(x[0].shape), Array(x[2...]), -1); return x[0].scattered(x[1].broadcast(x[1].count == at.count ? x[1].shape : at.shape), at: at.i, .set) }
  }
  open func sliceUpdateDataTensor(_ data: MPSGraphTensor, update: MPSGraphTensor, startsTensor: MPSGraphTensor, endsTensor: MPSGraphTensor, stridesTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { sliceUpdateDataTensor(data, update: update, startsTensor: startsTensor, endsTensor: endsTensor, stridesTensor: stridesTensor, startMask: 0, endMask: 0, squeezeMask: 0, name: name) }
  open func sliceUpdateDataTensor(_ data: MPSGraphTensor, update: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], startMask: UInt32, endMask: UInt32, squeezeMask: UInt32, name: String?) -> MPSGraphTensor { sliceUpdateDataTensor(data, update: update, startsTensor: list(starts), endsTensor: list(ends), stridesTensor: list(strides), startMask: startMask, endMask: endMask, squeezeMask: squeezeMask, name: name) }
  open func sliceUpdateDataTensor(_ data: MPSGraphTensor, update: MPSGraphTensor, starts: [NSNumber], ends: [NSNumber], strides: [NSNumber], name: String?) -> MPSGraphTensor { sliceUpdateDataTensor(data, update: update, starts: starts, ends: ends, strides: strides, startMask: 0, endMask: 0, squeezeMask: 0, name: name) }

  // MARK: Gathering and scattering

  open func gatherAlongAxisTensor(_ axis: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, name: String?) -> MPSGraphTensor { move("gatherAlongAxis", updates, [indices, axis], name) { x, o, fill in x.ghost || o[0].ghost ? Value(ghost: o[0].shape, x.type) : x.picked(o[0].shape, whereAlong(o[0], x.axis(o[1].ints[0]), x.shape), other: fill) } }
  open func gatherAlongAxis(_ axis: Int, updates: MPSGraphTensor, indices: MPSGraphTensor, name: String?) -> MPSGraphTensor { gatherAlongAxisTensor(number(axis), updates: updates, indices: indices, name: name) }
  open func gather(withUpdatesTensor updates: MPSGraphTensor, indicesTensor: MPSGraphTensor, axis: Int, batchDimensions: Int, name: String?) -> MPSGraphTensor { move("gather", updates, [indicesTensor], name) { x, o, fill in let (s, at) = whereSlices(o[0], x.axis(axis), batchDimensions, x.shape); return x.ghost || o[0].ghost ? Value(ghost: s, x.type) : x.picked(s, at, other: fill) } }
  open func gatherND(withUpdatesTensor updates: MPSGraphTensor, indicesTensor: MPSGraphTensor, batchDimensions: Int, name: String?) -> MPSGraphTensor { move("gatherND", updates, [indicesTensor], name) { x, o, fill in let (s, at) = whereND(o[0], batchDimensions, x.shape); return x.ghost || o[0].ghost ? Value(ghost: s, x.type) : x.picked(s, at, other: fill) } }

  private func scatter(_ title: String, _ data: MPSGraphTensor?, _ shape: [NSNumber]?, _ updates: MPSGraphTensor, _ others: [MPSGraphTensor], _ mode: MPSGraphScatterMode, _ name: String?, _ go: @escaping (_ others: [Value], _ shape: [Int]) -> ([Int], [Int])) -> MPSGraphTensor {
    let s = shape?.map(\.intValue) ?? []
    let data = data ?? one("scatterStart", [], nil, type: updates.dataType) { _ in .start(s, updates.dataType, mode) }
    return one(title, [data, updates] + others, name, type: data.dataType, { g, x, _, dy in
      let taken = g.move(title + "Back", dy, others, nil) { x, o, fill in let (s, at) = go(o, x.shape); return x.ghost || o[0].ghost ? Value(ghost: s, x.type) : x.picked(s, at, other: fill) }, none = others.map { _ in nil as MPSGraphTensor? }
      switch mode {
      case .add: return [dy, taken] + none
      case .sub: return [dy, g.negative(with: taken, name: nil)] + none
      case .set: return [g.scatter(title, dy, nil, g.like(x[1], 0), others, .set, nil, go), taken] + none
      default: NSLog("tapsim: MPSGraph has no gradient for scattering in this mode"); return [nil, nil] + none
      }
    }) { x in x.contains(where: \.ghost) ? Value(ghost: x[0].shape, x[0].type) : x[0].scattered(x[1], at: go(Array(x[2...]), x[0].shape).1, mode) }
  }
  private func slices(_ axis: Int) -> ([Value], [Int]) -> ([Int], [Int]) { { o, s in whereSlices(o[0], axis < 0 ? axis + s.count : axis, 0, s) } }
  private func corners(_ batch: Int) -> ([Value], [Int]) -> ([Int], [Int]) { { o, s in whereND(o[0], batch, s) } }
  private func along(_ o: [Value], _ s: [Int]) -> ([Int], [Int]) { (o[0].shape, o[0].ghost ? [] : whereAlong(o[0], o[1].ints[0] < 0 ? o[1].ints[0] + s.count : o[1].ints[0], s)) }
  open func scatter(_ updates: MPSGraphTensor, indices: MPSGraphTensor, shape: [NSNumber], axis: Int, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatter", nil, shape, updates, [indices], mode, name, slices(axis)) }
  open func scatterWithData(_ data: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, axis: Int, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatter", data, nil, updates, [indices], mode, name, slices(axis)) }
  open func scatterND(withUpdatesTensor updates: MPSGraphTensor, indicesTensor: MPSGraphTensor, shape: [NSNumber], batchDimensions: Int, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatterND", nil, shape, updates, [indicesTensor], mode, name, corners(batchDimensions)) }
  open func scatterND(withUpdatesTensor updates: MPSGraphTensor, indicesTensor: MPSGraphTensor, shape: [NSNumber], batchDimensions: Int, name: String?) -> MPSGraphTensor { scatterND(withUpdatesTensor: updates, indicesTensor: indicesTensor, shape: shape, batchDimensions: batchDimensions, mode: .add, name: name) }
  open func scatterNDWithData(_ data: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, batchDimensions: Int, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatterND", data, nil, updates, [indices], mode, name, corners(batchDimensions)) }
  open func scatterAlongAxisTensor(_ axis: MPSGraphTensor, data: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatterAlongAxis", data, nil, updates, [indices, axis], mode, name, along) }
  open func scatterAlongAxisTensor(_ axis: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, shape: [NSNumber], mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatter("scatterAlongAxis", nil, shape, updates, [indices, axis], mode, name, along) }
  open func scatterAlongAxis(_ axis: Int, data: MPSGraphTensor, updates: MPSGraphTensor, indices: MPSGraphTensor, mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatterAlongAxisTensor(number(axis), data: data, updates: updates, indices: indices, mode: mode, name: name) }
  open func scatterAlongAxis(_ axis: Int, updates: MPSGraphTensor, indices: MPSGraphTensor, shape: [NSNumber], mode: MPSGraphScatterMode, name: String?) -> MPSGraphTensor { scatterAlongAxisTensor(number(axis), updates: updates, indices: indices, shape: shape, mode: mode, name: name) }

  // MARK: Blocks of space

  /// Blocks go into another dimension, the first of the given dimensions slowest. In pixel shuffle order the places of a block stay together.
  private func blocks(_ x: Value, _ axes: [Int], _ to: Int, _ b: [Int], _ shuffle: Bool) -> Value {
    let axes = axes.map(x.axis), to = x.axis(to); var fine = [Int](), outer = [Int](), inner = [Int: Int]()
    for d in x.shape.indices { outer.append(fine.count); if let k = axes.firstIndex(of: d) { fine += [x.shape[d] / b[k], b[k]]; inner[k] = fine.count - 1 } else { fine.append(x.shape[d]) } }
    let parts = b.indices.map { inner[$0]! }; var order = [Int](), out = [Int]()
    for d in x.shape.indices { order += d == to ? (shuffle ? [outer[d]] + parts : parts + [outer[d]]) : [outer[d]]; out.append(d == to ? x.shape[d] * b.product : fine[outer[d]]) }
    return x.reshaped(fine).transposed(order).reshaped(out)
  }
  private func unblocked(_ x: Value, _ axes: [Int], _ from: Int, _ b: [Int], _ shuffle: Bool) -> Value {
    let axes = axes.map(x.axis), from = x.axis(from); var fine = [Int](), at = [Int](), parts = [Int]()
    for d in x.shape.indices { if d == from { let n = x.shape[d] / b.product; if shuffle { at.append(fine.count); fine += [n] + b; parts = b.indices.map { at[d] + 1 + $0 } } else { parts = b.indices.map { fine.count + $0 }; fine += b + [n]; at.append(fine.count - 1) } } else { at.append(fine.count); fine.append(x.shape[d]) } }
    var order = [Int](), out = [Int](); for d in x.shape.indices { if let k = axes.firstIndex(of: d) { order += [at[d], parts[k]]; out.append(x.shape[d] * b[k]) } else { order.append(at[d]); out.append(fine[at[d]]) } }
    return x.reshaped(fine).transposed(order).reshaped(out)
  }
  open func spaceToBatch(_ t: MPSGraphTensor, spatialAxesTensor a: MPSGraphTensor, batchAxisTensor c: MPSGraphTensor, blockDimensionsTensor b: MPSGraphTensor, usePixelShuffleOrder p: Bool, name: String?) -> MPSGraphTensor { one("spaceToBatch", [t, a, c, b], name, needs: [1, 2, 3], type: t.dataType, { g, _, _, dy in [g.batchToSpace(dy, spatialAxesTensor: a, batchAxisTensor: c, blockDimensionsTensor: b, usePixelShuffleOrder: p, name: nil), nil, nil, nil] }) { [unowned self] x in blocks(x[0], x[1].ints, x[2].ints[0], x[3].ints, p) } }
  open func batchToSpace(_ t: MPSGraphTensor, spatialAxesTensor a: MPSGraphTensor, batchAxisTensor c: MPSGraphTensor, blockDimensionsTensor b: MPSGraphTensor, usePixelShuffleOrder p: Bool, name: String?) -> MPSGraphTensor { one("batchToSpace", [t, a, c, b], name, needs: [1, 2, 3], type: t.dataType, { g, _, _, dy in [g.spaceToBatch(dy, spatialAxesTensor: a, batchAxisTensor: c, blockDimensionsTensor: b, usePixelShuffleOrder: p, name: nil), nil, nil, nil] }) { [unowned self] x in unblocked(x[0], x[1].ints, x[2].ints[0], x[3].ints, p) } }
  open func spaceToBatch(_ t: MPSGraphTensor, spatialAxes: [NSNumber], batchAxis: Int, blockDimensions: [NSNumber], usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { spaceToBatch(t, spatialAxesTensor: list(spatialAxes), batchAxisTensor: number(batchAxis), blockDimensionsTensor: list(blockDimensions), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }
  open func batchToSpace(_ t: MPSGraphTensor, spatialAxes: [NSNumber], batchAxis: Int, blockDimensions: [NSNumber], usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { batchToSpace(t, spatialAxesTensor: list(spatialAxes), batchAxisTensor: number(batchAxis), blockDimensionsTensor: list(blockDimensions), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }
  open func space(toDepth2DTensor t: MPSGraphTensor, widthAxis w: Int, heightAxis h: Int, depthAxis: Int, blockSize: Int, usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { spaceToBatch(t, spatialAxesTensor: list([h, w]), batchAxisTensor: number(depthAxis), blockDimensionsTensor: list([blockSize, blockSize]), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }
  open func depth(toSpace2DTensor t: MPSGraphTensor, widthAxis w: Int, heightAxis h: Int, depthAxis: Int, blockSize: Int, usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { batchToSpace(t, spatialAxesTensor: list([h, w]), batchAxisTensor: number(depthAxis), blockDimensionsTensor: list([blockSize, blockSize]), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }
  private func pair(_ h: MPSGraphTensor, _ w: MPSGraphTensor) -> MPSGraphTensor { one("pair", [h, w], nil, type: .int32) { $0.contains(where: \.ghost) ? Value(ghost: [2], .int32) : Value([2], .int32, ints: [$0[0].ints[0], $0[1].ints[0]]) } }
  open func space(toDepth2DTensor t: MPSGraphTensor, widthAxisTensor w: MPSGraphTensor, heightAxisTensor h: MPSGraphTensor, depthAxisTensor d: MPSGraphTensor, blockSize: Int, usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { spaceToBatch(t, spatialAxesTensor: pair(h, w), batchAxisTensor: d, blockDimensionsTensor: list([blockSize, blockSize]), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }
  open func depth(toSpace2DTensor t: MPSGraphTensor, widthAxisTensor w: MPSGraphTensor, heightAxisTensor h: MPSGraphTensor, depthAxisTensor d: MPSGraphTensor, blockSize: Int, usePixelShuffleOrder: Bool, name: String?) -> MPSGraphTensor { batchToSpace(t, spatialAxesTensor: pair(h, w), batchAxisTensor: d, blockDimensionsTensor: list([blockSize, blockSize]), usePixelShuffleOrder: usePixelShuffleOrder, name: name) }

  // MARK: Made from places

  open func coordinate(alongAxisTensor axis: MPSGraphTensor, withShapeTensor shape: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("coordinate", [axis, shape], name, needs: [1], type: .int32) { x in
      let s = x[1].ints; if x.contains(where: \.ghost) { return Value(ghost: s, .int32) }; let a = x[0].ints[0] < 0 ? x[0].ints[0] + s.count : x[0].ints[0], step = s.steps[a]; return Value(s, .int32, ints: (0..<s.product).map { $0 / step % s[a] })
    }
  }
  open func coordinate(alongAxis axis: Int, withShapeTensor shape: MPSGraphTensor, name: String?) -> MPSGraphTensor { coordinate(alongAxisTensor: number(axis), withShapeTensor: shape, name: name) }
  open func coordinate(alongAxisTensor axis: MPSGraphTensor, withShape shape: [NSNumber], name: String?) -> MPSGraphTensor { coordinate(alongAxisTensor: axis, withShapeTensor: list(shape), name: name) }
  open func coordinate(alongAxis axis: Int, withShape shape: [NSNumber], name: String?) -> MPSGraphTensor { coordinate(alongAxisTensor: number(axis), withShapeTensor: list(shape), name: name) }
  open func nonZeroIndices(_ t: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    one("nonZeroIndices", [t], name, needs: [0], type: .int32) { x in let s = x[0].shape, steps = s.steps, at = x[0].cast(.bool).i.enumerated().filter { $0.element != 0 }.map(\.offset); return Value([at.count, s.count], .int32, ints: at.flatMap { p in s.indices.map { p / steps[$0] % s[$0] } }) }
  }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, axis: Int, dataType: MPSDataType, onValue: Double, offValue: Double, name: String?) -> MPSGraphTensor {
    one("oneHot", [t], name, type: dataType) { x in
      let a = axis < 0 ? axis + x[0].shape.count + 1 : axis; var s = x[0].shape; s.insert(depth, at: a); if x[0].ghost { return Value(ghost: s, dataType) }
      let inner = s[(a + 1)...].reduce(1, *); return Value(offValue, s, dataType).scattered(Value(onValue, x[0].shape, dataType), at: x[0].ints.enumerated().map { k, v in v < 0 || v >= depth ? -1 : (k / inner * depth + v) * inner + k % inner }, .set)
    }
  }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, dataType: MPSDataType, onValue: Double, offValue: Double, name: String?) -> MPSGraphTensor { oneHot(withIndicesTensor: t, depth: depth, axis: -1, dataType: dataType, onValue: onValue, offValue: offValue, name: name) }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, axis: Int, dataType: MPSDataType, name: String?) -> MPSGraphTensor { oneHot(withIndicesTensor: t, depth: depth, axis: axis, dataType: dataType, onValue: 1, offValue: 0, name: name) }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, axis: Int, name: String?) -> MPSGraphTensor { oneHot(withIndicesTensor: t, depth: depth, axis: axis, dataType: .float32, name: name) }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, dataType: MPSDataType, name: String?) -> MPSGraphTensor { oneHot(withIndicesTensor: t, depth: depth, axis: -1, dataType: dataType, name: name) }
  open func oneHot(withIndicesTensor t: MPSGraphTensor, depth: Int, name: String?) -> MPSGraphTensor { oneHot(withIndicesTensor: t, depth: depth, axis: -1, name: name) }
}
