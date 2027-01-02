import CoreML

/// Writes the fields of a model file.
private func field(_ n: Int, _ bytes: [UInt8]) -> [UInt8] { whole(n << 3 | 2) + whole(bytes.count) + bytes }
private func field(_ n: Int, _ text: String) -> [UInt8] { field(n, Array(text.utf8)) }
private func field(_ n: Int, _ value: Int) -> [UInt8] { whole(n << 3) + whole(value) }
private func field(_ n: Int, _ value: Double) -> [UInt8] { whole(n << 3 | 1) + withUnsafeBytes(of: value.bitPattern) { Array($0) } }
private func list(_ n: Int, _ values: [Int]) -> [UInt8] { field(n, values.flatMap(whole)) }
private func floats(_ n: Int, _ values: [Float]) -> [UInt8] { field(n, values.flatMap { v in withUnsafeBytes(of: v.bitPattern) { Array($0) } }) }
private func whole(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : [UInt8(n & 127 | 128)] + whole(n >> 7) }

private func array(_ name: String, _ shape: [Int]) -> [UInt8] { field(1, name) + field(3, field(5, list(1, shape) + field(2, 65568))) }
private func feature(_ name: String, _ type: Int) -> [UInt8] { field(1, name) + field(3, field(type, [UInt8]())) }
private func layer(_ name: String, _ from: String, _ to: String, learns: Bool = false, _ kind: Int, _ body: [UInt8]) -> [UInt8] { field(1, field(1, name) + field(2, from) + field(3, to) + (learns ? field(10, 1) : []) + field(kind, body)) }
private func flat(_ w: [Float], _ b: [Float], from: Int) -> [UInt8] { field(1, from) + field(2, b.count) + field(10, 1) + field(20, floats(1, w) + field(50, 1)) + field(21, floats(1, b) + field(50, 1)) }
private func number(_ v: Int) -> [UInt8] { field(1, v) + field(10, field(1, 1) + field(2, 1000)) }
private func real(_ v: Double) -> [UInt8] { field(1, v) + field(10, field(1, 0.0) + field(2, 10.0)) }
private func training(loss: Int, _ from: String, _ to: String, _ optimizer: [UInt8], epochs: Int) -> [UInt8] { field(10, field(1, field(1, "mistake") + field(loss, field(1, from) + field(2, to))) + field(2, optimizer) + field(3, number(epochs)) + field(10, field(1, 0)) + field(20, number(7))) }

private func compiled(_ bytes: [UInt8]) throws -> URL {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("Learner.mlmodel"); try Data(bytes).write(to: file)
    return try MLModel.compileModel(at: file)
}
private final class Notes: @unchecked Sendable { let lock = NSLock(); var events: [Int] = [], losses: [Double] = []; func add(_ e: Int, _ l: Double?) { lock.withLock { events.append(e); if let l { losses.append(l) } } } }
private struct Result: @unchecked Sendable { let context: MLUpdateContext }
private func train(_ url: URL, _ data: [[String: Any]], _ parameters: [MLParameterKey: Any] = [:], _ events: MLUpdateProgressEvent = [], _ progress: (@Sendable (MLUpdateContext) -> Void)? = nil) async throws -> MLUpdateContext {
    let configuration = MLModelConfiguration(); configuration.parameters = parameters
    let batch = MLArrayBatchProvider(array: try data.map { try MLDictionaryFeatureProvider(dictionary: $0) })
    let result: Result = try await withCheckedThrowingContinuation { done in
        do {
            let task = try MLUpdateTask(forModelAt: url, trainingData: batch, configuration: configuration, progressHandlers: MLUpdateProgressHandlers(forEvents: events, progressHandler: progress) { done.resume(returning: Result(context: $0)) })
            same(task.state, .suspended, "waits to be started"); task.resume()
        } catch { done.resume(throwing: error) }
    }
    return result.context
}
private func numbers(_ values: [Float], _ shape: [Int]? = nil) throws -> MLMultiArray { let a = try MLMultiArray(shape: (shape ?? [values.count]).map { NSNumber(value: $0) }, dataType: .float32); for (i, v) in values.enumerated() { a[i] = NSNumber(value: v) }; return a }
private func random(_ n: Int, _ seed: Int) -> [Float] { var s = UInt32(seed); return (0..<n).map { _ in s = s &* 1_664_525 &+ 1_013_904_223; return Float(s >> 8) / Float(1 << 24) * 1.6 - 0.8 } }

/// Steps of training have to go against the slope that small changes of each weight show.
private func compare(_ weights: [String: [Float]], _ rate: Double, _ make: ([String: [Float]]) throws -> URL, _ data: [[String: Any]], _ loss: (MLModel) throws -> Double, _ name: String) async throws {
    let after = try await train(make(weights), data); check(after.task.error == nil, "\(name): \(String(describing: after.task.error))"); guard after.task.error == nil else { return }
    let before = try loss(MLModel(contentsOf: make(weights))); check(abs((after.metrics[.lossValue] as? Double ?? 0) - before) < 1e-4, "\(name): says how wrong it was, \(before)")
    var worst = 0.0, most = 0.0
    for (key, values) in weights {
        let parts = key.split(separator: "/"), parameter = (parts[1] == "w" ? MLParameterKey.weights : .biases).scoped(to: String(parts[0])), new = try after.model.parameterValue(for: parameter) as! MLMultiArray
        same(new.count, values.count, "\(name): numbers of \(key)")
        for i in stride(from: 0, to: values.count, by: max(values.count / 7, 1)) {
            func changed(_ by: Float) throws -> Double { var all = weights; all[key]![i] += by; return try loss(MLModel(contentsOf: make(all))) }
            let slope = try (changed(0.005) - changed(-0.005)) / 0.01, step = (Double(values[i]) - new[i].doubleValue) / rate
            worst = max(worst, abs(slope - step)); most = max(most, abs(slope))
        }
    }
    check(most > 0.01 && worst < max(0.004, most * 0.03), "\(name): goes down the slope, \(worst) off of up to \(most)")
}

private func networks() async throws {
    let sgd = field(10, field(1, real(0.5)) + field(2, number(8)) + field(3, real(0)))
    // Three classes from four numbers, older form of a file
    func classifier(_ w: [String: [Float]], _ optimizer: [UInt8], epochs: Int = 1) throws -> URL {
        let body = layer("a", "x", "1", learns: true, 140, flat(w["a/w"]!, w["a/b"]!, from: 4)) + layer("s", "1", "2", 130, field(40, [UInt8]())) + layer("b", "2", "3", learns: true, 140, flat(w["b/w"]!, w["b/b"]!, from: 5)) + layer("p", "3", "shares", 175, [])
        let about = field(1, array("x", [4])) + field(10, feature("label", 3)) + field(10, field(1, "shares") + field(3, field(6, field(2, [UInt8]())))) + field(11, "label") + field(12, "shares") + field(50, array("x", [4])) + field(50, feature("label", 3))
        return try compiled(field(1, 4) + field(2, about) + field(10, 1) + field(403, body + training(loss: 10, "shares", "shares_true", optimizer, epochs: epochs) + field(100, ["red", "green", "blue"].flatMap { field(1, $0) }) + field(200, "shares")))
    }
    let weights = ["a/w": random(20, 1), "a/b": random(5, 2), "b/w": random(15, 3), "b/b": random(3, 4)], names = ["red", "green", "blue"]
    let rows = (0..<8).map { random(4, 10 + $0) }, data = try rows.enumerated().map { ["x": try numbers($1), "label": names[$0 % 3]] as [String: Any] }
    func shares(_ m: MLModel, _ x: [Float]) throws -> [AnyHashable: NSNumber] { let out: any MLFeatureProvider = try m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": numbers(x)])); return out.featureValue(for: "shares")!.dictionaryValue }
    func wrong(_ m: MLModel) throws -> Double { var sum = 0.0; for (i, x) in rows.enumerated() { sum -= log(try shares(m, x)[names[i % 3]]!.doubleValue) }; return sum / 8 }
    try await compare(weights, 0.5, { try classifier($0, sgd) }, data, wrong, "classes")

    // Pictures: convolutions, the largest of four, the average, and numbers as the goal
    func pictures(_ w: [String: [Float]]) throws -> URL {
        func conv(_ out: Int, _ from: Int, _ key: String, _ more: [UInt8]) -> [UInt8] { field(1, out) + field(2, from) + field(10, 1) + list(20, [3, 3]) + more + field(70, 1) + field(90, floats(1, w[key + "/w"]!)) + field(91, floats(1, w[key + "/b"]!)) }
        let body = layer("c", "x", "1", learns: true, 100, conv(2, 1, "c", field(51, [UInt8]()))) + layer("r", "1", "2", 130, field(15, whole(1 << 3 | 5) + withUnsafeBytes(of: Float(0.1).bitPattern) { Array($0) })) + layer("m", "2", "3", 120, field(1, 0) + list(10, [2, 2]) + list(20, [2, 2]) + field(30, [UInt8]()))
            + layer("d", "3", "4", learns: true, 100, conv(4, 2, "d", list(30, [2, 2]) + field(50, field(1, field(10, field(1, 1) + field(2, 1)) + field(10, field(1, 1) + field(2, 1)))))) + layer("t", "4", "5", 130, field(30, [UInt8]())) + layer("v", "5", "6", 120, field(1, 1) + list(10, [2, 2]) + list(20, [1, 1]) + field(30, [UInt8]())) + layer("f", "6", "7", 301, []) + layer("e", "7", "y", learns: true, 140, flat(w["e/w"]!, w["e/b"]!, from: 4))
        let about = field(1, array("x", [1, 8, 8])) + field(10, array("y", [2])) + field(50, array("x", [1, 8, 8])) + field(50, array("goal", [2]))
        return try compiled(field(1, 4) + field(2, about) + field(10, 1) + field(500, body + training(loss: 11, "y", "goal", sgd, epochs: 1)))
    }
    let parts = ["c/w": random(18, 5), "c/b": random(2, 6), "d/w": random(72, 7), "d/b": random(4, 8), "e/w": random(8, 9), "e/b": random(2, 11)]
    let examples = (0..<3).map { (random(64, 30 + $0), random(2, 40 + $0)) }, given = try examples.map { ["x": try numbers($0.0, [1, 8, 8]), "goal": try numbers($0.1)] as [String: Any] }
    try await compare(parts, 0.5, pictures, given, { m in
        var sum = 0.0
        for (x, goal) in examples { let out: any MLFeatureProvider = try m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": numbers(x, [1, 8, 8])])), y = out.featureValue(for: "y")!.multiArrayValue!; for i in 0..<2 { sum += pow(y[i].doubleValue - Double(goal[i]), 2) / 2 } }
        return sum / 3
    }, "pictures")

    // A whole training, with what the app hears of it
    for (name, optimizer, rate) in [("momentum", field(10, field(1, real(0.1)) + field(2, number(3)) + field(3, real(0.9))), 0.3), ("Adam", field(11, field(1, real(0.001)) + field(2, number(3)) + field(3, real(0.9)) + field(4, real(0.999)) + field(5, real(1e-8))), 0.05)] {
        let url = try classifier(weights, optimizer, epochs: 2), notes = Notes()
        let end = try await train(url, data, [.learningRate: rate, .epochs: 60, .shuffle: true], [.trainingBegin, .epochEnd, .miniBatchEnd]) { c in
            notes.add(c.event.rawValue, c.event == .epochEnd ? c.metrics[.lossValue] as? Double : nil); if c.event == .epochEnd, c.metrics[.epochIndex] as? Int == 49 { c.task.resume(withParameters: [.learningRate: rate / 10]) }
        }
        same(end.task.state, .completed, "\(name): done"); same(Array(notes.events.prefix(5)), [1, 4, 4, 4, 2], "\(name): events"); same(notes.losses.count, 60, "\(name): rounds")
        check(notes.losses.last! < 0.2 && notes.losses[0] > 0.7, "\(name): learns, \(notes.losses[0]) to \(notes.losses.last!)"); same(end.parameters[.learningRate] as? Double, rate / 10, "\(name): the smaller steps")
        let place = url.deletingLastPathComponent().appendingPathComponent("Mine.mlmodelc"); try end.model.write(to: place); try end.model.write(to: place)
        let mine = try MLModel(contentsOf: place); var right = 0; for (i, x) in rows.enumerated() { let all = try shares(mine, x); if all.max(by: { $0.value.doubleValue < $1.value.doubleValue })!.key == AnyHashable(names[i % 3]) { right += 1 } }; same(right, 8, "\(name): saved and read again")
        check(mine.modelDescription.isUpdatable, "can learn on"); same(mine.modelDescription.trainingInputDescriptionsByName.keys.sorted(), ["label", "x"], "what it learns from")
        same(mine.modelDescription.parameterDescriptionsByKey[.epochs]?.defaultValue as? Int, 2, "as the file says"); same(mine.modelDescription.parameterDescriptionsByKey[.miniBatchSize]?.numericConstraint?.maxNumber, 1000, "its limits")
    }
    // Cancelled on the way
    let stopped = try await train(classifier(weights, sgd, epochs: 500), data, [:], [.epochEnd]) { if $0.metrics[.epochIndex] as? Int == 2 { $0.task.cancel() } }
    same(stopped.task.state, .failed, "cancelled"); same((stopped.task.error as? MLModelError)?.code, .update, "says so"); same(stopped.metrics[.epochIndex] as? Int, 2, "stops there")
    do { _ = try await train(classifier(weights, sgd), [["x": numbers(rows[0]), "label": "pink"]]).task.error.map { throw $0 }; check(false, "no such class") } catch { same((error as? MLModelError)?.code, .update, "no such class") }
    do { _ = try await train(classifier(weights, sgd), [["x": numbers(rows[0])]]); check(false, "no label") } catch { same((error as? MLModelError)?.code, .featureType, "no label") }
}

private func neighbors() async throws {
    // A step before it that doubles the numbers, as the part of a network that finds what matters in a drawing
    let about = field(1, array("x", [2])) + field(10, feature("label", 3)) + field(11, "label") + field(50, array("x", [2])) + field(50, feature("label", 3)), inside = field(1, array("z", [2])) + field(10, feature("label", 3)) + field(11, "label") + field(50, array("z", [2])) + field(50, feature("label", 3))
    let twice = field(1, 4) + field(2, field(1, array("x", [2])) + field(10, array("z", [2]))) + field(500, layer("l", "x", "z", 130, field(5, whole(1 << 3 | 5) + withUnsafeBytes(of: Float(2).bitPattern) { Array($0) })))
    let near = field(1, 4) + field(2, inside) + field(10, 1) + field(404, field(1, field(1, 2) + field(100, [UInt8]()) + field(200, [UInt8]())) + field(3, field(1, 1) + field(10, field(1, 1) + field(2, 9))) + field(100, [UInt8]()) + field(110, "nothing") + field(200, [UInt8]()))
    let url = try compiled(field(1, 4) + field(2, about) + field(10, 1) + field(200, field(1, field(1, twice) + field(1, near))))
    func ask(_ m: MLModel, _ x: [Float]) throws -> String { let out: any MLFeatureProvider = try m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["x": numbers(x)])); return out.featureValue(for: "label")!.stringValue }
    same(try ask(MLModel(contentsOf: url), [1, 1]), "nothing", "knows nothing yet")
    let first = try await train(url, [["x": numbers([1, 1]), "label": "sun"], ["x": numbers([-1, -1]), "label": "moon"]]); check(first.task.error == nil, "\(String(describing: first.task.error))")
    same(try ask(first.model, [0.8, 1]), "sun", "the nearest"); same(try ask(first.model, [-0.2, -1]), "moon", "the other")
    let place = url.deletingLastPathComponent().appendingPathComponent("Drawings.mlmodelc"); try first.model.write(to: place)
    let second = try await train(place, [["x": numbers([0.5, 0.5]), "label": "star"], ["x": numbers([1.2, 1.2]), "label": "star"]]); same(try ask(second.model, [0.95, 1]), "sun", "learns on")
    try second.model.write(to: place); let three = MLModelConfiguration(); three.parameters = [.numberOfNeighbors: 3]
    let asked = try MLModel(contentsOf: place, configuration: three); same(try ask(asked, [0.95, 1]), "star", "three neighbors"); same(try asked.parameterValue(for: .numberOfNeighbors) as? Int, 3, "three"); same(try MLModel(contentsOf: place).parameterValue(for: .numberOfNeighbors) as? Int, 1, "one")
    do { _ = try await train(compiled(field(1, 4) + field(2, about) + field(200, field(1, field(1, twice)))), [["x": numbers([1, 1]), "label": "sun"]]); check(false, "not updatable") } catch { same((error as? MLModelError)?.code, .update, "a model that can't learn") }
}

@main struct Main {
    static func main() async throws {
        try await neighbors(); try await networks(); finish("Core ML training")
    }
}
