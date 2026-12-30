import Dispatch
import Foundation
import Metal
@_exported import MetalPerformanceShaders

// A graph is a list of operations in the order they were made, so everything an operation needs comes before it.

public typealias MPSGraphCompilationCompletionHandler = (MPSGraphExecutable, (any Error)?) -> Void
public typealias MPSGraphCompletionHandler = ([MPSGraphTensor: MPSGraphTensorData], (any Error)?) -> Void
public typealias MPSGraphScheduledHandler = ([MPSGraphTensor: MPSGraphTensorData], (any Error)?) -> Void
public typealias MPSGraphExecutableCompletionHandler = ([MPSGraphTensorData], (any Error)?) -> Void
public typealias MPSGraphExecutableScheduledHandler = ([MPSGraphTensorData], (any Error)?) -> Void
public typealias MPSGraphControlFlowDependencyBlock = () -> [MPSGraphTensor]
public typealias MPSGraphIfThenElseBlock = () -> [MPSGraphTensor]
public typealias MPSGraphForLoopBodyBlock = (MPSGraphTensor, [MPSGraphTensor]) -> [MPSGraphTensor]
public typealias MPSGraphWhileBeforeBlock = ([MPSGraphTensor], NSMutableArray) -> MPSGraphTensor
public typealias MPSGraphWhileAfterBlock = ([MPSGraphTensor]) -> [MPSGraphTensor]

public final class MPSGraphTensor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public let operation: MPSGraphOperation, dataType: MPSDataType
  /// The lengths, with -1 for one that is only known when the graph runs; nil if not even their number is
  public let shape: [NSNumber]?
  /// The numbers, where they are few and don't depend on anything fed
  var known: Value?
  init(_ o: MPSGraphOperation, _ shape: [Int]?, _ t: MPSDataType) { operation = o; self.shape = shape.map { $0.map { NSNumber(value: $0) } }; dataType = t }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  var sizes: [Int]? { shape?.map(\.intValue) }
  /// The lengths, for operations that are put together from as many parts as a dimension is long
  func fixed(_ why: String) -> [Int] { guard let s = sizes, !s.contains(-1) else { fatalError("MPSGraph: \(why) needs a tensor whose shape is known") }; return s }
  public override var description: String { "<MPSGraphTensor \(operation.name) \(shape.map { "[" + $0.map(\.stringValue).joined(separator: ",") + "]" } ?? "?") \(dataType)>" }
}

typealias Work = ([Value], Frame?) -> [Value]
typealias Gradient = (_ g: MPSGraph, _ x: [MPSGraphTensor], _ y: [MPSGraphTensor], _ dy: [MPSGraphTensor?]) -> [MPSGraphTensor?]

public class MPSGraphOperation: MPSGraphObject, NSCopying, @unchecked Sendable {
  public internal(set) var inputTensors: [MPSGraphTensor], outputTensors: [MPSGraphTensor] = [], controlDependencies: [MPSGraphOperation] = []
  public let name: String
  public var graph: MPSGraph { owner! }
  private weak var owner: MPSGraph?
  let id: Int, scope: Scope, work: Work
  /// What blocks inside need from outside
  var captured: [MPSGraphTensor] = [], gradient: Gradient?
  /// Inputs whose numbers decide the result's shape, and whether the result only tells the input's shape
  var needs: [Int] = [], tellsShape = false
  init(_ g: MPSGraph, _ name: String, _ x: [MPSGraphTensor], _ work: @escaping Work) { owner = g; id = g.next; self.name = name; inputTensors = x; scope = g.scope; self.work = work }
  public func copy(with zone: NSZone? = nil) -> Any { self }
}
public final class MPSGraphVariableOp: MPSGraphOperation, @unchecked Sendable {
  var state: Value
  public var shape: [NSNumber] { state.shape.map { NSNumber(value: $0) } }
  public var dataType: MPSDataType { state.type }
  init(_ g: MPSGraph, _ name: String, _ v: Value) { state = v; super.init(g, name, []) { _, _ in [] } }
}
/// The graph itself, or a block inside it that runs again and again or not at all
final class Scope { let parent: Scope?; var effects: [MPSGraphOperation] = []; init(_ p: Scope?) { parent = p } }

/// The numbers of one run, or of one round of a block
class Frame {
  let parent: Frame?; var values: [ObjectIdentifier: Value] = [:]
  init(_ p: Frame?) { parent = p }
  func value(_ t: MPSGraphTensor) -> Value? { values[ObjectIdentifier(t)] ?? parent?.value(t) }
  func set(_ t: MPSGraphTensor, _ v: Value) { values[ObjectIdentifier(t)] = v }
}
/// Which operations a run needs, in order, and when each number was used for the last time
struct Plan {
  var ops: [MPSGraphOperation] = [], last: [[MPSGraphTensor]] = []
  init(_ targets: [MPSGraphTensor], _ operations: [MPSGraphOperation], _ scope: Scope, given: [MPSGraphTensor]) {
    let given = Set(given.map { ObjectIdentifier($0) }); var seen = Set<ObjectIdentifier>(), todo = targets.filter { !given.contains(ObjectIdentifier($0)) }.map(\.operation) + operations
    while let o = todo.popLast() {
      guard o.scope === scope, seen.insert(ObjectIdentifier(o)).inserted else { continue }
      ops.append(o); todo += o.controlDependencies; for t in o.inputTensors + o.captured where !given.contains(ObjectIdentifier(t)) { todo.append(t.operation) }
    }
    ops.sort { $0.id < $1.id }
    var kept = Set((targets + operations.flatMap(\.outputTensors)).map { ObjectIdentifier($0) }); last = ops.map { _ in [] }
    for k in ops.indices.reversed() { for t in ops[k].inputTensors + ops[k].captured + ops[k].outputTensors where t.operation.scope === scope && kept.insert(ObjectIdentifier(t)).inserted { last[k].append(t) } }
  }
  func run(_ frame: Frame, ghosts: Bool = false) {
    for (k, o) in ops.enumerated() {
      if o.outputTensors.isEmpty || !o.outputTensors.allSatisfy({ frame.values[ObjectIdentifier($0)] != nil }) {
        let x = o.inputTensors.map { t -> Value in guard let v = frame.value(t) else { fatalError("MPSGraph: nothing was fed for the placeholder \(t.operation.name)") }; return v }
        let y = (o as? MPSGraphVariableOp).map { [$0.state] } ?? o.work(x, frame)
        for (t, v) in zip(o.outputTensors, y) { frame.set(t, v) }
      }
      for t in last[k] { frame.values[ObjectIdentifier(t)] = nil }
    }
  }
}

open class MPSGraph: MPSGraphObject, @unchecked Sendable {
  open var options = MPSGraphOptions.default
  public private(set) var placeholderTensors: [MPSGraphTensor] = []
  private(set) var operations: [MPSGraphOperation] = []
  var scope = Scope(nil), waiting: [MPSGraphOperation] = []
  private let lock = NSRecursiveLock(); private var count = 0
  var next: Int { count += 1; return count }
  public override init() { super.init() }
  #if !SIM_OBJC_RUNTIME // where NSObject has it
  public class func new() -> MPSGraph { MPSGraph() }
  #endif
  deinit { for o in operations { o.outputTensors = []; o.inputTensors = []; o.captured = []; o.controlDependencies = []; o.gradient = nil } }

  // MARK: Adding operations

  /// Stand in for lengths that aren't known yet. What comes out differently for the two isn't known either.
  static let unknown = [7919, 7927]
  /// `needs` are inputs whose numbers decide the shape of the result.
  func add(_ title: String, _ x: [MPSGraphTensor], _ name: String?, needs: [Int] = [], outputs: Int = 1, types: [MPSDataType]? = nil, constant: Bool = true, gradient: Gradient? = nil, _ work: @escaping Work) -> [MPSGraphTensor] {
    let o = MPSGraphOperation(self, name ?? title, x, work); o.gradient = gradient; o.controlDependencies = waiting; o.needs = needs
    var shapes = [[Int]?](repeating: nil, count: outputs), kinds = types ?? .init(repeating: x.first?.dataType ?? .float32, count: outputs)
    if constant, x.allSatisfy({ $0.known != nil }), x.reduce(0, { $0 + $1.known!.count }) < 5000 {
      let y = work(x.map { $0.known! }, nil); if y.count == outputs { o.outputTensors = y.map { v in let t = MPSGraphTensor(o, v.shape, v.type); if v.count < 5000 { t.known = v }; return t }; operations.append(o); return o.outputTensors }
    }
    if x.allSatisfy({ $0.shape != nil }), needs.allSatisfy({ $0 >= x.count || x[$0].known != nil }) {
      let tries = Self.unknown.prefix(x.contains { $0.sizes!.contains(-1) } ? 2 : 1).map { u in work(x.map { t in t.known ?? Value(ghost: t.sizes!.map { $0 < 0 ? u : $0 }, t.dataType) }, nil) }
      if tries[0].count == outputs { for k in 0..<outputs { kinds[k] = tries[0][k].type; shapes[k] = tries.count == 1 ? tries[0][k].shape : tries[0][k].shape.count == tries[1][k].shape.count ? zip(tries[0][k].shape, tries[1][k].shape).map { $0 == $1 ? $0 : -1 } : nil } }
    }
    o.outputTensors = (0..<outputs).map { MPSGraphTensor(o, shapes[$0], kinds[$0]) }; operations.append(o); return o.outputTensors
  }
  func shapeTeller(_ x: MPSGraphTensor, _ name: String?, _ work: @escaping ([Value]) -> Value) -> MPSGraphTensor { let t = one("shapeOf", [x], name, type: .int32, nil, work); t.operation.tellsShape = true; return t }
  func one(_ title: String, _ x: [MPSGraphTensor], _ name: String?, needs: [Int] = [], type: MPSDataType? = nil, _ gradient: ((_ g: MPSGraph, _ x: [MPSGraphTensor], _ y: MPSGraphTensor, _ dy: MPSGraphTensor) -> [MPSGraphTensor?])? = nil, _ work: @escaping ([Value]) -> Value) -> MPSGraphTensor {
    add(title, x, name, needs: needs, types: type.map { [$0] }, gradient: gradient.map { go in { g, x, y, dy in go(g, x, y[0], dy[0]!) } }) { x, _ in [work(x)] }[0]
  }

  open func placeholder(shape: [NSNumber]?, dataType: MPSDataType, name: String?) -> MPSGraphTensor {
    let o = MPSGraphOperation(self, name ?? "placeholder", []) { _, _ in fatalError("MPSGraph: nothing was fed for the placeholder \(name ?? "without a name")") }
    let t = MPSGraphTensor(o, shape?.map(\.intValue), dataType); o.outputTensors = [t]; operations.append(o); if scope.parent == nil { placeholderTensors.append(t) }; return t
  }
  open func placeholder(shape: [NSNumber]?, name: String?) -> MPSGraphTensor { placeholder(shape: shape, dataType: .float32, name: name) }
  func constant(_ v: Value) -> MPSGraphTensor { let t = add("constant", [], nil, constant: false) { _, _ in [v] }[0]; if v.count < 5000 { t.known = v }; return t }
  open func constant(_ scalar: Double, dataType: MPSDataType) -> MPSGraphTensor { constant(Value(scalar, [1], dataType)) }
  open func constant(_ scalar: Double, shape: [NSNumber], dataType: MPSDataType) -> MPSGraphTensor { constant(Value(scalar, shape.map(\.intValue), dataType)) }
  open func constant(_ data: Data, shape: [NSNumber], dataType: MPSDataType) -> MPSGraphTensor { constant(Value(data, shape.map(\.intValue), dataType)) }
  open func complexConstant(realPart: Double, imaginaryPart: Double) -> MPSGraphTensor { complexConstant(realPart: realPart, imaginaryPart: imaginaryPart, dataType: .complexFloat32) }
  open func complexConstant(realPart: Double, imaginaryPart: Double, dataType: MPSDataType) -> MPSGraphTensor { complexConstant(realPart: realPart, imaginaryPart: imaginaryPart, shape: [1], dataType: dataType) }
  open func complexConstant(realPart: Double, imaginaryPart: Double, shape: [NSNumber], dataType: MPSDataType) -> MPSGraphTensor {
    let s = shape.map(\.intValue); return constant(Value(s, dataType, floats: (0..<s.product * 2).map { $0 & 1 == 0 ? Float(realPart) : Float(imaginaryPart) }))
  }

  // MARK: Variables

  private func variable(_ v: Value, _ name: String?) -> MPSGraphTensor {
    let o = MPSGraphVariableOp(self, name ?? "variable", v), t = MPSGraphTensor(o, v.shape, v.type); o.outputTensors = [t]; operations.append(o); return t
  }
  open func variable(with data: Data, shape: [NSNumber], dataType: MPSDataType, name: String?) -> MPSGraphTensor { variable(Value(data, shape.map(\.intValue), dataType), name) }
  open func variableFromTensor(_ tensor: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    guard let v = tensor.known ?? { let f = Frame(nil), p = Plan([tensor], [], tensor.operation.scope, given: []); p.run(f); return f.value(tensor) }() else { fatalError("MPSGraph: a variable needs numbers to start with") }; return variable(v, name)
  }
  open func read(_ variable: MPSGraphTensor, name: String?) -> MPSGraphTensor {
    guard let from = variable.operation as? MPSGraphVariableOp else { return identity(with: variable, name: name) }
    return add("read", [variable], name, constant: false, gradient: { _, _, _, dy in dy }) { x, frame in [frame == nil ? x[0] : from.state] }[0]
  }
  open func assign(_ variable: MPSGraphTensor, tensor: MPSGraphTensor, name: String?) -> MPSGraphOperation {
    guard let to = variable.operation as? MPSGraphVariableOp else { fatalError("MPSGraph: only a variable can be assigned to") }
    let o = MPSGraphOperation(self, name ?? "assign", [tensor]) { x, _ in to.state = x[0].cast(to.state.type).broadcast(x[0].count == to.state.count ? x[0].shape : to.state.shape).reshaped(to.state.shape); return [] }
    // What reads the variable directly sees it as it was before the run.
    o.captured = [variable]; o.controlDependencies = waiting; operations.append(o); scope.effects.append(o); return o
  }
  open func applyStochasticGradientDescent(learningRate: MPSGraphTensor, variable: MPSGraphVariableOp, gradient: MPSGraphTensor, name: String?) -> MPSGraphOperation {
    let v = variable.outputTensors[0]; return assign(v, tensor: stochasticGradientDescent(learningRate: learningRate, values: v, gradient: gradient, name: name), name: name)
  }

  // MARK: Blocks

  private func inside<T>(_ go: () -> T) -> (Scope, T) { let outer = scope, inner = Scope(outer), before = waiting; scope = inner; waiting = []; defer { scope = outer; waiting = before }; return (inner, go()) }
  /// The tensors from outside that a block reads
  private func outside(_ s: Scope, _ targets: [MPSGraphTensor]) -> [MPSGraphTensor] {
    var out: [ObjectIdentifier: MPSGraphTensor] = [:], seen = Set<ObjectIdentifier>(), todo = targets + s.effects.flatMap { $0.inputTensors + $0.captured }
    while let t = todo.popLast() {
      guard seen.insert(ObjectIdentifier(t)).inserted else { continue }
      if t.operation.scope === s { todo += t.operation.inputTensors + t.operation.captured + t.operation.controlDependencies.flatMap { $0.inputTensors + $0.outputTensors } } else { out[ObjectIdentifier(t)] = t }
    }
    return out.values.sorted { $0.operation.id < $1.operation.id }
  }
  /// What a block gets anew each round
  private func argument(_ like: MPSGraphTensor, loose: Bool = false) -> MPSGraphTensor { placeholder(shape: loose ? nil : like.shape, dataType: like.dataType, name: "argument") }
  private func control(_ title: String, _ x: [MPSGraphTensor], _ name: String?, _ captured: [MPSGraphTensor], _ like: [MPSGraphTensor], _ work: @escaping Work) -> [MPSGraphTensor] {
    let o = MPSGraphOperation(self, name ?? title, x, work); o.captured = captured; o.controlDependencies = waiting; o.outputTensors = like.map { MPSGraphTensor(o, $0.sizes, $0.dataType) }; operations.append(o); return o.outputTensors
  }
  open func controlDependency(with operations: [MPSGraphOperation], dependentBlock: @escaping MPSGraphControlFlowDependencyBlock, name: String?) -> [MPSGraphTensor] {
    let before = waiting; waiting += operations; defer { waiting = before }; return dependentBlock().map { identity(with: $0, name: name) }
  }
  open func `if`(_ predicate: MPSGraphTensor, then: @escaping MPSGraphIfThenElseBlock, else other: MPSGraphIfThenElseBlock?, name: String?) -> [MPSGraphTensor] {
    let (a, yes) = inside(then), (b, no) = inside { other?() ?? [] }
    let like = zip(yes, no.isEmpty ? yes : no).map { x, y in x.shape == y.shape ? x : MPSGraphTensor(x.operation, nil, x.dataType) }
    return control("if", [predicate], name, outside(a, yes) + outside(b, no), like) { x, frame in
      let on = x[0].floats[0] != 0, f = Frame(frame), s = on ? a : b, out = on ? yes : no; Plan(out, s.effects, s, given: []).run(f); return out.map { f.value($0)! }
    }
  }
  open func `while`(initialInputs: [MPSGraphTensor], before: @escaping MPSGraphWhileBeforeBlock, after: @escaping MPSGraphWhileAfterBlock, name: String?) -> [MPSGraphTensor] {
    let results = NSMutableArray(), (a, (inputs, test)) = inside { () -> ([MPSGraphTensor], MPSGraphTensor) in let i = initialInputs.map { argument($0) }; return (i, before(i, results)) }
    let passed = results.map { $0 as! MPSGraphTensor }, (b, (arguments, again)) = inside { () -> ([MPSGraphTensor], [MPSGraphTensor]) in let i = passed.map { argument($0) }; return (i, after(i)) }
    let first = Plan([test] + passed, a.effects, a, given: inputs), second = Plan(again, b.effects, b, given: arguments)
    return control("while", initialInputs, name, outside(a, [test] + passed) + outside(b, again), passed) { x, frame in
      var now = x
      while true {
        let f = Frame(frame); for (t, v) in zip(inputs, now) { f.set(t, v) }; first.run(f); let out = passed.map { f.value($0)! }
        if f.value(test)!.floats[0] == 0 { return out }
        let g = Frame(frame); for (t, v) in zip(arguments, out) { g.set(t, v) }; second.run(g); now = again.map { g.value($0)! }
      }
    }
  }
  open func `for`(lowerBound: MPSGraphTensor, upperBound: MPSGraphTensor, step: MPSGraphTensor, initialBodyArguments: [MPSGraphTensor], body: @escaping MPSGraphForLoopBodyBlock, name: String?) -> [MPSGraphTensor] {
    let (s, (index, arguments, out)) = inside { () -> (MPSGraphTensor, [MPSGraphTensor], [MPSGraphTensor]) in let i = argument(lowerBound), a = initialBodyArguments.map { argument($0) }; return (i, a, body(i, a)) }
    let plan = Plan(out, s.effects, s, given: [index] + arguments)
    return control("for", [lowerBound, upperBound, step] + initialBodyArguments, name, outside(s, out), initialBodyArguments) { x, frame in
      var now = Array(x.dropFirst(3)), i = x[0].ints[0]; let end = x[1].ints[0], by = x[2].ints[0]
      while by > 0 ? i < end : i > end { let f = Frame(frame); f.set(index, Value(x[0].shape, x[0].type, ints: [i])); for (t, v) in zip(arguments, now) { f.set(t, v) }; plan.run(f); now = out.map { f.value($0)! }; i += by; if by == 0 { break } }
      return now
    }
  }
  open func `for`(numberOfIterations n: MPSGraphTensor, initialBodyArguments: [MPSGraphTensor], body: @escaping MPSGraphForLoopBodyBlock, name: String?) -> [MPSGraphTensor] {
    self.for(lowerBound: constant(0, dataType: n.dataType), upperBound: n, step: constant(1, dataType: n.dataType), initialBodyArguments: initialBodyArguments, body: body, name: name)
  }
  open func call(symbolName: String, inputTensors: [MPSGraphTensor], outputTypes: [MPSGraphType], name: String?) -> [MPSGraphTensor] {
    let types = outputTypes.map { $0 as? MPSGraphShapedType ?? MPSGraphShapedType(shape: nil, dataType: .float32) }, o = MPSGraphOperation(self, name ?? symbolName, inputTensors) { x, frame in
      var f = frame; while let up = f?.parent { f = up }
      guard let to = (f as? RootFrame)?.callables?[symbolName] else { fatalError("MPSGraph: nothing named \(symbolName) can be called") }; return to.values(x)
    }
    o.outputTensors = types.map { MPSGraphTensor(o, $0.shape?.map(\.intValue), $0.dataType) }; o.controlDependencies = waiting; operations.append(o); return o.outputTensors
  }

  // MARK: Gradients

  open func gradients(of primary: MPSGraphTensor, with tensors: [MPSGraphTensor], name: String?) -> [MPSGraphTensor: MPSGraphTensor] { gradients(of: [primary: like(primary, 1)], with: tensors) }
  /// From the results' own gradients
  func gradients(of start: [MPSGraphTensor: MPSGraphTensor], with tensors: [MPSGraphTensor]) -> [MPSGraphTensor: MPSGraphTensor] {
    let plan = Plan(Array(start.keys), [], scope, given: tensors).ops; var matters = Set(tensors.map { ObjectIdentifier($0) }), d = [ObjectIdentifier: MPSGraphTensor]()
    for o in plan where (o.inputTensors + o.captured).contains(where: { matters.contains(ObjectIdentifier($0)) }) { for t in o.outputTensors { matters.insert(ObjectIdentifier(t)) } }
    for (t, v) in start { d[ObjectIdentifier(t)] = v }
    for o in plan.reversed() where o.outputTensors.contains(where: { matters.contains(ObjectIdentifier($0)) && d[ObjectIdentifier($0)] != nil }) && o.inputTensors.contains(where: { matters.contains(ObjectIdentifier($0)) }) {
      guard let go = o.gradient else { if !Self.flat.contains(where: { o.name.hasPrefix($0) }) { NSLog("tapsim: MPSGraph has no gradient for %@", o.name) }; continue }
      for (x, dx) in zip(o.inputTensors, go(self, o.inputTensors, o.outputTensors, o.outputTensors.map { d[ObjectIdentifier($0)] })) {
        guard let dx, matters.contains(ObjectIdentifier(x)), x.dataType.isFloat else { continue }
        let id = ObjectIdentifier(x); d[id] = d[id].map { addition($0, dx, name: nil) } ?? dx
      }
    }
    var out: [MPSGraphTensor: MPSGraphTensor] = [:]; for t in tensors { out[t] = d[ObjectIdentifier(t)] ?? like(t, 0) }; return out
  }
  /// Steps have no slope, which needs no word.
  private static let flat = ["equal", "notEqual", "less", "greater", "logical", "is", "shapeOf", "sign", "floor", "ceil", "round", "rint", "truncate", "argSort", "reductionArg", "like", "coordinate", "random", "assign", "nonZero"]
  /// As many of one number as there are in another tensor
  func like(_ t: MPSGraphTensor, _ v: Double) -> MPSGraphTensor { if let s = t.sizes, !s.contains(-1) { return constant(v, shape: t.shape!, dataType: t.dataType) }; return one("like", [t], nil) { $0[0].ghost ? $0[0] : Value(v, $0[0].shape, $0[0].type) } }

  // MARK: Running

  private func frame(_ feeds: [MPSGraphTensor: MPSGraphTensorData]) -> RootFrame { let f = RootFrame(nil); for (t, d) in feeds { f.set(t, d.value) }; return f }
  func evaluate(_ frame: Frame, _ targets: [MPSGraphTensor], _ ops: [MPSGraphOperation], _ given: [MPSGraphTensor]) -> [Value] {
    lock.withLock { Plan(targets, ops, targets.first?.operation.scope ?? ops.first?.scope ?? scope, given: given).run(frame); return targets.map { frame.value($0)! } }
  }
  /// Places for the results of a run that hasn't happened, if their shapes can be told
  func places(_ given: [MPSGraphTensor: [Int]], _ targets: [MPSGraphTensor], _ device: any MTLDevice) -> [MPSGraphTensorData]? {
    var shapes = targets.map(\.sizes); if shapes.contains(where: { $0 == nil || $0!.contains(-1) }) { guard let s = shapesOf(targets, given) else { return nil }; shapes = s }
    return zip(targets, shapes).map { t, s in MPSGraphTensorData(MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: t.dataType, shape: s!.map { NSNumber(value: $0) }))) }
  }
  /// The shapes that results get from inputs of these shapes, unless they depend on numbers that aren't there yet
  func shapesOf(_ targets: [MPSGraphTensor], _ given: [MPSGraphTensor: [Int]]) -> [[Int]]? {
    lock.withLock {
      guard let scope = targets.first?.operation.scope else { return [] }
      var v: [ObjectIdentifier: Value] = [:]; for (t, s) in given { v[ObjectIdentifier(t)] = Value(ghost: s, t.dataType) }
      for o in Plan(targets, [], scope, given: Array(given.keys)).ops where !o.outputTensors.allSatisfy({ v[ObjectIdentifier($0)] != nil }) {
        if o.outputTensors.allSatisfy({ $0.known != nil }) { for t in o.outputTensors { v[ObjectIdentifier(t)] = t.known! }; continue }
        if !o.captured.isEmpty || o is MPSGraphVariableOp || o.outputTensors.allSatisfy({ $0.sizes.map { !$0.contains(-1) } ?? false }) && !o.outputTensors.contains(where: { $0.dataType == .int32 || $0.dataType == .int64 }) {
          for t in o.outputTensors { guard let s = t.sizes, !s.contains(-1) else { return nil }; v[ObjectIdentifier(t)] = Value(ghost: s, t.dataType) }; continue
        }
        let x = o.inputTensors.compactMap { v[ObjectIdentifier($0)] }; guard x.count == o.inputTensors.count, !x.isEmpty, !o.needs.contains(where: { $0 < x.count && x[$0].ghost }) else { return nil }
        for (t, r) in zip(o.outputTensors, o.work(o.tellsShape ? x.map { Value($0.shape, .float32, floats: []) } : x, nil)) { v[ObjectIdentifier(t)] = r }
      }
      let r = targets.compactMap { v[ObjectIdentifier($0)]?.shape }; return r.count == targets.count ? r : nil
    }
  }
  private func device(_ feeds: [MPSGraphTensor: MPSGraphTensorData]) -> any MTLDevice { feeds.values.first?.device.metalDevice ?? MTLCreateSystemDefaultDevice()! }

  open func run(feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?) -> [MPSGraphTensor: MPSGraphTensorData] {
    let out = evaluate(frame(feeds), targetTensors, targetOperations ?? [], Array(feeds.keys)), d = device(feeds)
    return Dictionary(zip(targetTensors, out.map { MPSGraphTensorData(d, $0) })) { a, _ in a }
  }
  open func run(with queue: any MTLCommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?) -> [MPSGraphTensor: MPSGraphTensorData] { run(feeds: feeds, targetTensors: targetTensors, targetOperations: targetOperations) }
  open func run(with queue: any MTLCommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetOperations: [MPSGraphOperation]?, resultsDictionary: [MPSGraphTensor: MPSGraphTensorData]) {
    let targets = Array(resultsDictionary.keys); for (t, v) in zip(targets, evaluate(frame(feeds), targets, targetOperations ?? [], Array(feeds.keys))) { resultsDictionary[t]!.fill(v) }
  }
  open func runAsync(feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?, executionDescriptor e: MPSGraphExecutionDescriptor?) -> [MPSGraphTensor: MPSGraphTensorData] {
    guard let e, !e.signals.waits.isEmpty, let to = places(feeds.mapValues { $0.shape.map(\.intValue) }, targetTensors, device(feeds)) else { let r = run(feeds: feeds, targetTensors: targetTensors, targetOperations: targetOperations); e?.tell(r); return r }
    let r = Dictionary(zip(targetTensors, to)) { a, _ in a }; runAsync(feeds, targetOperations, r, e); return r
  }
  private func runAsync(_ feeds: [MPSGraphTensor: MPSGraphTensorData], _ ops: [MPSGraphOperation]?, _ results: [MPSGraphTensor: MPSGraphTensorData], _ e: MPSGraphExecutionDescriptor?) {
    let q = MTLCreateSystemDefaultDevice()!.makeCommandQueue()!
    let go = { [self] in e?.signals.wait(); run(with: q, feeds: feeds, targetOperations: ops, resultsDictionary: results); e?.tell(results) }
    if e?.signals.waits.isEmpty == false { nonisolated(unsafe) let go = go; DispatchQueue.global().async { go() } } else { go() }
  }
  open func runAsync(with queue: any MTLCommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?, executionDescriptor: MPSGraphExecutionDescriptor?) -> [MPSGraphTensor: MPSGraphTensorData] { runAsync(feeds: feeds, targetTensors: targetTensors, targetOperations: targetOperations, executionDescriptor: executionDescriptor) }
  open func runAsync(with queue: any MTLCommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetOperations: [MPSGraphOperation]?, resultsDictionary: [MPSGraphTensor: MPSGraphTensorData], executionDescriptor: MPSGraphExecutionDescriptor?) { runAsync(feeds, targetOperations, resultsDictionary, executionDescriptor) }
  open func runAsync(on queue: any MTL4CommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?, executionDescriptor: MPSGraphExecutionDescriptor?) -> [MPSGraphTensor: MPSGraphTensorData] { runAsync(feeds: feeds, targetTensors: targetTensors, targetOperations: targetOperations, executionDescriptor: executionDescriptor) }
  open func runAsync(on queue: any MTL4CommandQueue, feeds: [MPSGraphTensor: MPSGraphTensorData], targetOperations: [MPSGraphOperation]?, resultsDictionary: [MPSGraphTensor: MPSGraphTensorData], executionDescriptor: MPSGraphExecutionDescriptor?) { runAsync(feeds, targetOperations, resultsDictionary, executionDescriptor) }

  /// Runs in its place among the buffer's commands. Only where a result's shape depends on the numbers fed does it run at once, after the commands before it.
  open func encode(to commandBuffer: MPSCommandBuffer, feeds: [MPSGraphTensor: MPSGraphTensorData], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?, executionDescriptor e: MPSGraphExecutionDescriptor?) -> [MPSGraphTensor: MPSGraphTensorData] {
    guard let to = places(feeds.mapValues { $0.shape.map(\.intValue) }, targetTensors, device(feeds)) else { commandBuffer.finishFirst(); e?.signals.wait(); let r = run(feeds: feeds, targetTensors: targetTensors, targetOperations: targetOperations); e?.tell(r); return r }
    let r = Dictionary(zip(targetTensors, to)) { a, _ in a }; encode(to: commandBuffer, feeds: feeds, targetOperations: targetOperations, resultsDictionary: r, executionDescriptor: e); return r
  }
  open func encode(to commandBuffer: MPSCommandBuffer, feeds: [MPSGraphTensor: MPSGraphTensorData], targetOperations: [MPSGraphOperation]?, resultsDictionary: [MPSGraphTensor: MPSGraphTensorData], executionDescriptor e: MPSGraphExecutionDescriptor?) {
    nonisolated(unsafe) let feeds = feeds, results = resultsDictionary, e = e, ops = targetOperations
    // The wait belongs to the buffer, so what comes after the graph also comes after the event.
    for (event, value) in e?.signals.waits ?? [] { commandBuffer.encodeWaitForEvent(event, value: value) }
    _simRun(commandBuffer) { [self] in run(with: MTLCreateSystemDefaultDevice()!.makeCommandQueue()!, feeds: feeds, targetOperations: ops, resultsDictionary: results); e?.tell(results) }
  }
  open func compile(with device: MPSGraphDevice?, feeds: [MPSGraphTensor: MPSGraphShapedType], targetTensors: [MPSGraphTensor], targetOperations: [MPSGraphOperation]?, compilationDescriptor d: MPSGraphCompilationDescriptor?) -> MPSGraphExecutable {
    let e = MPSGraphExecutable(self, feeds.keys.sorted { $0.operation.id < $1.operation.id }, targetTensors, targetOperations ?? [], d?.callables)
    if let d { nonisolated(unsafe) let d = d; d.dispatchQueue.async { d.compilationCompletionHandler(e, nil) } }
    return e
  }
}
final class RootFrame: Frame { var callables: [String: MPSGraphExecutable]? }
extension Signals {
  func wait() { for (e, v) in waits { _ = e.wait(untilSignaledValue: v, timeoutMS: 60_000) } }
  func send() { for (e, v) in sends { e.signaledValue = v } }
}
extension MPSGraphExecutionDescriptor { func tell(_ r: [MPSGraphTensor: MPSGraphTensorData]) { scheduledHandler(r, nil); signals.send(); completionHandler(r, nil) } }

public final class MPSGraphExecutable: MPSGraphObject, @unchecked Sendable {
  public var options = MPSGraphOptions.default
  public private(set) var feedTensors: [MPSGraphTensor]?, targetTensors: [MPSGraphTensor]?
  private let graph: MPSGraph, operations: [MPSGraphOperation], callables: [String: MPSGraphExecutable]?
  init(_ g: MPSGraph, _ feeds: [MPSGraphTensor], _ targets: [MPSGraphTensor], _ ops: [MPSGraphOperation], _ c: [String: MPSGraphExecutable]?) { graph = g; feedTensors = feeds; targetTensors = targets; operations = ops; callables = c }
  /// Packages hold Apple's own compiled form, which can't be read here.
  public convenience init(package url: URL, descriptor: MPSGraphCompilationDescriptor?) { NSLog("tapsim: MPSGraph can't read the package %@", url.lastPathComponent); self.init(MPSGraph(), [], [], [], nil) }
  public convenience init(MPSGraphPackageAtURL url: URL, compilationDescriptor: MPSGraphCompilationDescriptor?) { self.init(package: url, descriptor: compilationDescriptor) }
  public convenience init(coreMLPackageAtURL url: URL, descriptor: MPSGraphCompilationDescriptor?) { self.init(package: url, descriptor: descriptor) }
  public convenience init(coreMLPackageAtURL url: URL, compilationDescriptor: MPSGraphCompilationDescriptor?) { self.init(package: url, descriptor: compilationDescriptor) }
  public func serialize(package url: URL, descriptor: MPSGraphExecutableSerializationDescriptor?) { NSLog("tapsim: MPSGraph can't write packages") }
  public func specialize(with device: MPSGraphDevice?, inputTypes: [MPSGraphType], compilationDescriptor: MPSGraphCompilationDescriptor?) {}
  public func getOutputTypes(with device: MPSGraphDevice?, inputTypes: [MPSGraphType], compilationDescriptor: MPSGraphCompilationDescriptor?) -> [MPSGraphShapedType]? { targetTensors?.map { MPSGraphShapedType(shape: $0.shape, dataType: $0.dataType) } }
  func values(_ x: [Value]) -> [Value] {
    let f = RootFrame(nil), feeds = feedTensors ?? []; f.callables = callables; precondition(x.count == feeds.count, "MPSGraph: \(feeds.count) inputs are needed, and there are \(x.count)")
    for (t, v) in zip(feeds, x) { f.set(t, v) }; return graph.evaluate(f, targetTensors ?? [], operations, feeds)
  }
  public func run(with queue: any MTLCommandQueue, inputs: [MPSGraphTensorData], results: [MPSGraphTensorData]?, executionDescriptor e: MPSGraphExecutableExecutionDescriptor?) -> [MPSGraphTensorData] {
    e?.signals.wait(); let out = values(inputs.map(\.value)), device = inputs.first?.device.metalDevice ?? queue.device
    let r = results ?? out.map { MPSGraphTensorData(device, $0) }; if results != nil { for (d, v) in zip(r, out) { d.fill(v) } }
    if let e { e.scheduledHandler(r, nil); e.signals.send(); e.completionHandler(r, nil) }; return r
  }
  public func run(on queue: any MTL4CommandQueue, inputs: [MPSGraphTensorData], results: [MPSGraphTensorData]?, executionDescriptor: MPSGraphExecutableExecutionDescriptor?) -> [MPSGraphTensorData] { run(with: queue.device.makeCommandQueue()!, inputs: inputs, results: results, executionDescriptor: executionDescriptor) }
  public func runAsync(on queue: any MTL4CommandQueue, inputs: [MPSGraphTensorData], results: [MPSGraphTensorData]?, executionDescriptor: MPSGraphExecutableExecutionDescriptor?) -> [MPSGraphTensorData] { runAsync(with: queue.device.makeCommandQueue()!, inputs: inputs, results: results, executionDescriptor: executionDescriptor) }
  public func runAsync(with queue: any MTLCommandQueue, inputs: [MPSGraphTensorData], results: [MPSGraphTensorData]?, executionDescriptor e: MPSGraphExecutableExecutionDescriptor?) -> [MPSGraphTensorData] {
    guard e?.signals.waits.isEmpty == false, let r = results ?? graph.places(shapes(inputs), targetTensors ?? [], queue.device) else { return run(with: queue, inputs: inputs, results: results, executionDescriptor: e) }
    nonisolated(unsafe) let e = e, to = r, inputs = inputs, queue = queue; DispatchQueue.global().async { _ = self.run(with: queue, inputs: inputs, results: to, executionDescriptor: e) }; return r
  }
  private func shapes(_ x: [MPSGraphTensorData]) -> [MPSGraphTensor: [Int]] { Dictionary(zip(feedTensors ?? [], x.map { $0.shape.map(\.intValue) })) { a, _ in a } }
  public func encode(to commandBuffer: MPSCommandBuffer, inputs: [MPSGraphTensorData], results: [MPSGraphTensorData]?, executionDescriptor e: MPSGraphExecutableExecutionDescriptor?) -> [MPSGraphTensorData] {
    let queue = commandBuffer.commandQueue; guard let r = results ?? graph.places(shapes(inputs), targetTensors ?? [], queue.device) else { commandBuffer.finishFirst(); return run(with: queue, inputs: inputs, results: nil, executionDescriptor: e) }
    nonisolated(unsafe) let e = e, to = r, inputs = inputs, q = queue; _simRun(commandBuffer) { _ = self.run(with: q, inputs: inputs, results: to, executionDescriptor: e) }; return r
  }
}

// MARK: Numbers in and out

extension Value {
  init(_ data: Data, _ shape: [Int], _ t: MPSDataType) {
    precondition(data.count >= (shape.product * t.bits + 7) / 8, "MPSGraph: \(data.count) bytes are too few for \(shape)"); self = data.withUnsafeBytes { Value(raw: $0, shape, t) }
  }
  init(raw p: UnsafeRawBufferPointer, _ s: [Int], _ t: MPSDataType) {
    let n = s.product
    func ints<I: BinaryInteger>(_: I.Type) -> Value { Value(s, t, ints: (0..<n).map { Int(truncatingIfNeeded: p.loadUnaligned(fromByteOffset: $0 * MemoryLayout<I>.size, as: I.self)) }) }
    func floats(_ n: Int) -> [Float] { made(n) { UnsafeMutableRawPointer($0).copyMemory(from: p.baseAddress!, byteCount: n * 4) } }
    func halves(_ n: Int) -> [Float] { (0..<n).map { small(p.loadUnaligned(fromByteOffset: $0 * 2, as: UInt16.self)) } }
    switch t {
    case .float32: self.init(s, t, floats: floats(n)); case .complexFloat32: self.init(s, t, floats: floats(n * 2))
    case .float16: self.init(s, t, floats: halves(n)); case .complexFloat16: self.init(s, t, floats: halves(n * 2))
    case .bFloat16: self.init(s, t, floats: (0..<n).map { Float(bitPattern: UInt32(p.loadUnaligned(fromByteOffset: $0 * 2, as: UInt16.self)) << 16) })
    case .int8: self = ints(Int8.self); case .uInt8, .bool: self = ints(UInt8.self); case .int16: self = ints(Int16.self); case .uInt16: self = ints(UInt16.self)
    case .int32: self = ints(Int32.self); case .uInt32: self = ints(UInt32.self); case .int64: self = ints(Int64.self); case .uInt64: self = ints(UInt64.self)
    case .int4, .uInt4: self.init(s, t, ints: (0..<n).map { i -> Int in let both = Int(p[i / 2]); return i % 2 == 0 ? both & 15 : both >> 4 })
    default: fatalError("MPSGraph: numbers of type \(t) aren't supported")
    }
  }
  var bytes: [UInt8] {
    func all<I: FixedWidthInteger>(_: I.Type) -> [UInt8] { i.map { I(truncatingIfNeeded: $0) }.withUnsafeBytes(Array.init) }
    switch type {
    case .float32, .complexFloat32: return f.withUnsafeBytes(Array.init)
    case .float16, .complexFloat16: return f.map(half).withUnsafeBytes(Array.init)
    case .bFloat16: return f.map { UInt16(($0.bitPattern &+ 0x8000) >> 16) }.withUnsafeBytes(Array.init)
    default: switch type.bits { case 16: return all(UInt16.self); case 32: return all(UInt32.self); case 64: return all(UInt64.self); default: return all(UInt8.self) }
    }
  }
}
private func small(_ h: UInt16) -> Float {
  let e = Int(h >> 10 & 31), m = Float(h & 1023), v = e == 0 ? m * 0x1p-24 : e == 31 ? (m == 0 ? .infinity : .nan) : Float(sign: .plus, exponent: e - 15, significand: 1 + m / 1024); return h >> 15 == 0 ? v : -v
}
private func half(_ v: Float) -> UInt16 {
  let sign: UInt16 = v.sign == .minus ? 0x8000 : 0, a = abs(v); if v.isNaN { return 0x7e00 }; if a >= 65520 { return sign | 0x7c00 }
  if a < 0x1p-14 { return sign | UInt16((a * 0x1p24).rounded(.toNearestOrEven)) }
  let e = Int(a.exponent); return sign | (UInt16(e + 14) << 10 &+ UInt16((a / Float(sign: .plus, exponent: e, significand: 1) * 1024).rounded(.toNearestOrEven)))
}

public final class MPSGraphTensorData: MPSGraphObject, @unchecked Sendable {
  private let array: MPSNDArray
  public let shape: [NSNumber], device: MPSGraphDevice
  public var dataType: MPSDataType { array.dataType }
  init(_ a: MPSNDArray, _ s: [NSNumber]?) { array = a; device = MPSGraphDevice(a.device); shape = s ?? a.descriptor().getShape() }
  convenience init(_ d: any MTLDevice, _ v: Value) { let s = v.shape.map { NSNumber(value: $0) }; self.init(MPSNDArray(device: d, descriptor: MPSNDArrayDescriptor(dataType: v.type, shape: s)), s); fill(v) }
  func fill(_ v: Value) { var b = v.cast(dataType).bytes; if !b.isEmpty { array.writeBytes(&b, strideBytes: nil) } }
  /// The numbers as they are now
  var value: Value {
    let s = shape.map(\.intValue), n = max(1, (s.product * dataType.bits + 7) / 8); return withUnsafeTemporaryAllocation(byteCount: n, alignment: 16) { array.readBytes($0.baseAddress!, strideBytes: nil); return Value(raw: UnsafeRawBufferPointer($0), s, dataType) }
  }
  public func mpsndarray() -> MPSNDArray { array }
  public convenience init(MPSNDArray a: MPSNDArray) { self.init(a, nil) }
  public convenience init(_ a: MPSNDArray) { self.init(a, nil) }
  public convenience init(device: MPSGraphDevice, data: Data, shape: [NSNumber], dataType: MPSDataType) { self.init(device.metalDevice!, Value(data, shape.map(\.intValue), dataType)) }
  public convenience init(_ b: any MTLBuffer, shape: [NSNumber], dataType: MPSDataType) { let d = MPSNDArrayDescriptor(dataType: dataType, shape: shape); d.preferPackedRows = true; self.init(MetalPerformanceShaders.MPSNDArray(buffer: b, offset: 0, descriptor: d), shape) }
  public convenience init(_ b: any MTLBuffer, shape: [NSNumber], dataType: MPSDataType, rowBytes: Int) { self.init(b, 0, shape, dataType, [rowBytes]) }
  public convenience init(MTLBuffer b: any MTLBuffer, shape: [NSNumber], dataType: MPSDataType) { self.init(b, shape: shape, dataType: dataType) }
  public convenience init(MTLBuffer b: any MTLBuffer, shape: [NSNumber], dataType: MPSDataType, rowBytes: Int) { self.init(b, shape: shape, dataType: dataType, rowBytes: rowBytes) }
  public convenience init(_ t: any MTLTensor) { self.init(MTLTensor: t) }
  /// The numbers of a tensor, in place. Its dimensions have the innermost first, and a shape has it last.
  public convenience init(MTLTensor t: any MTLTensor) {
    let types: [MTLTensorDataType: MPSDataType] = [.float32: .float32, .float16: .float16, .bfloat16: .bFloat16, .int8: .int8, .uint8: .uInt8, .int16: .int16, .uint16: .uInt16, .int32: .int32, .uint32: .uInt32]
    guard let type = types[t.dataType] else { fatalError("MPSGraphTensorData: a tensor of \(t.dataType) can't be used by a graph") }
    let m = _simMemory(t); self.init(m.buffer, m.offset, t.dimensions.extents.reversed().map { NSNumber(value: $0) }, type, m.strides.dropFirst().map { $0 * type.bits / 8 })
  }
  /// `steps` are the bytes between rows, and between whatever is larger; packed where there are none
  private convenience init(_ b: any MTLBuffer, _ offset: Int, _ shape: [NSNumber], _ t: MPSDataType, _ steps: [Int]) {
    let size = t.bits / 8, n = shape.map(\.intValue); var all = [size]; for k in 1..<max(n.count, 1) { all.append(k <= steps.count ? steps[k - 1] : all[k - 1] * n[n.count - k]) }
    let whole = MPSNDArrayDescriptor(dataType: t, shape: [NSNumber(value: (b.length - offset) / size)]); whole.preferPackedRows = true
    self.init(MetalPerformanceShaders.MPSNDArray(buffer: b, offset: offset, descriptor: whole).arrayView(withShape: shape, strides: all.reversed().map { NSNumber(value: $0) })!, shape)
  }
  public convenience init(_ m: MPSMatrix) { self.init(MPSMatrix: m, rank: m.matrices > 1 ? 3 : 2) }
  public convenience init(MPSMatrix m: MPSMatrix) { self.init(m) }
  public convenience init(MPSMatrix m: MPSMatrix, rank: Int) { let s = [m.matrices, m.rows, m.columns]; self.init(m.data, m.offset, (Array(repeating: 1, count: max(0, rank - 3)) + s.suffix(max(2, min(rank, 3)))).map { NSNumber(value: $0) }, m.dataType, [m.rowBytes, m.matrixBytes]) }
  public convenience init(_ v: MPSVector, rank: Int) { let s = [v.vectors, v.length]; self.init(v.data, v.offset, (Array(repeating: 1, count: max(0, rank - 2)) + s.suffix(max(1, min(rank, 2)))).map { NSNumber(value: $0) }, v.dataType, [v.vectorBytes]) }
  public convenience init(_ v: MPSVector) { self.init(MPSVector: v) }
  public convenience init(MPSVector v: MPSVector) { self.init(v, rank: v.vectors > 1 ? 2 : 1) }
  public convenience init(MPSVector v: MPSVector, rank: Int) { self.init(v, rank: rank) }
  /// A copy, as images keep their channels in another order: [images, height, width, channels]
  public convenience init(MPSImageBatch images: [MPSImage]) { self.init(images) }
  public convenience init(_ images: [MPSImage]) {
    let one = images[0], s = [images.count, one.height, one.width, one.featureChannels], n = s.dropFirst().reduce(1, *); var all = [Float](repeating: 0, count: s.product)
    all.withUnsafeMutableBytes { p in for (k, i) in images.enumerated() {
      if i.featureChannelFormat == .float32 { i.readBytes(p.baseAddress! + k * n * 4, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); continue }
      let v = i.floats(n); v.withUnsafeBytes { (p.baseAddress! + k * n * 4).copyMemory(from: $0.baseAddress!, byteCount: n * 4) }
    } }
    self.init(one.device, Value(s, .float32, floats: all))
  }
}
extension MPSImage {
  fileprivate func floats(_ n: Int) -> [Float] {
    if featureChannelFormat == .float16 { var h = [UInt16](repeating: 0, count: n); readBytes(&h, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return h.map(small) }
    if featureChannelFormat == .unorm8 { var h = [UInt8](repeating: 0, count: n); readBytes(&h, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return h.map { Float($0) / 255 } }
    var h = [UInt16](repeating: 0, count: n); readBytes(&h, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return h.map { Float($0) / 65535 }
  }
}
extension MPSCommandBuffer {
  /// Runs what the buffer holds so far, for a graph whose results get their shapes from numbers that these commands make
  fileprivate func finishFirst() { let b = rootCommandBuffer; commitAndContinue(); b.waitUntilCompleted() }
}
